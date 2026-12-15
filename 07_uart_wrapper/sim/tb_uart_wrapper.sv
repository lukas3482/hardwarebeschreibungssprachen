module tb_uart_wrapper ();

// (1) DUT signals
    localparam int      DW          = 16;
    localparam int      AW          = 15;
    localparam int      ADDR_OFFSET = 'h7100;
    localparam int      FCLK_TB     = 50000000;
    localparam int      BAUD_TB     =  1000000;     // fast baud rate to keep the simulation short
    localparam time     T_BIT       = 1s / BAUD_TB; // duration of one UART bit

    localparam int      ADDR_UART_TX_DATA  = ADDR_OFFSET + 0;
    localparam int      ADDR_UART_TX_CTRL  = ADDR_OFFSET + 1;
    localparam int      ADDR_UART_TX_STAT  = ADDR_OFFSET + 2;
    localparam int      ADDR_UART_RX_DATA  = ADDR_OFFSET + 'h10;
    localparam int      ADDR_UART_RX_RDY   = ADDR_OFFSET + 'h11;
    localparam int      ADDR_UART_RX_ERROR = ADDR_OFFSET + 'h12;
    localparam int      ADDR_UART_RX_IDLE  = ADDR_OFFSET + 'h13;

    logic               rst_ni;         // active low async reset
    logic               clk_i;          // clock
    logic               we_i;           // data bus write enable
    logic [DW-1:0]      data_in_i;      // data bus from cpu to mem
    logic [AW-1:0]      addr_i;         // data bus address line
    logic [DW-1:0]      data_out_o;     // data bus from mem to cpu
    logic               rx_i;           // UART RX line (loopback from tx_o)
    logic               tx_o;           // UART TX line

    // message to be sent
    localparam string   MSG = "hello world";
    string              rx_msg = "";    // message decoded by the UART monitor
    string              rx_reg_msg = "";// message read back from the UART_RX registers
    int                 err_cnt = 0;

// (2) DUT instance
    uart_wrapper #(
        .DW(DW), .AW(AW), .ADDR_OFFSET(ADDR_OFFSET),
        .FCLK(FCLK_TB), .BAUD(BAUD_TB)
    ) dut (.*);

    assign rx_i = tx_o;                 // loopback: uart_rx receives what uart_tx sends

// (3) DUT stimuli
logic run_sim = 1'b1;
initial begin
    clk_i = 1'b0;
    while (run_sim) begin
        #10ns;
        clk_i = ~clk_i;
    end
end

initial begin
    rst_ni      = 1'b0;
    we_i        = 1'b0;
    addr_i      = '0;
    data_in_i   = '0;
    #90ns;
    $display("POR ends");
    rst_ni      = 1'b1;
    #1000ns;

    foreach (MSG[i]) begin
        task_send_byte(MSG[i]);
    end
    #(2*T_BIT);

    // check result
    $display("Sent:     \"%s\"", MSG);
    $display("Received: \"%s\" (monitor)", rx_msg);
    $display("Received: \"%s\" (UART_RX registers)", rx_reg_msg);
    if (rx_msg == MSG && rx_reg_msg == MSG && err_cnt == 0) $display("TEST PASSED");
    else                               $display("TEST FAILED (%0d errors)", err_cnt);

    run_sim = 1'b0;
    $display("TB stops.");
end

// write one word to the data bus (like the cpu does)
task task_bus_write (input logic [AW-1:0] addr, input logic [DW-1:0] data);
    @(negedge clk_i);
    addr_i    = addr;
    data_in_i = data;
    we_i      = 1'b1;
    @(negedge clk_i);
    we_i      = 1'b0;
endtask

// read one word from the data bus (data_out_o is combinatorial)
task task_bus_read (input logic [AW-1:0] addr, output logic [DW-1:0] data);
    @(negedge clk_i);
    addr_i = addr;
    #1ns;
    data   = data_out_o;
endtask

// send one byte via the register interface
task task_send_byte (input logic [7:0] tx_data);
    logic [DW-1:0] stat;
    $display("Send '%c' (0x%h)", tx_data, tx_data);
    task_bus_write(ADDR_UART_TX_DATA, {8'h00, tx_data});
    task_bus_write(ADDR_UART_TX_CTRL, 16'h0001);       // TX_START = 1 --> posedge starts transmission
    task_bus_write(ADDR_UART_TX_CTRL, 16'h0000);       // TX_START = 0 --> ready for next posedge
    // poll UART_TX_STAT until TX_IDLE = 1
    do begin
        task_bus_read(ADDR_UART_TX_STAT, stat);
    end while (stat[0] == 1'b0);
    task_receive_byte();
endtask

// read one byte via the UART_RX registers (loopback)
task task_receive_byte ();
    logic [DW-1:0] rdy, data, error, idle;
    // poll UART_RX_RDY until a new byte is available
    do begin
        task_bus_read(ADDR_UART_RX_RDY, rdy);
    end while (rdy[0] == 1'b0);
    task_bus_read(ADDR_UART_RX_DATA,  data);
    task_bus_read(ADDR_UART_RX_ERROR, error);
    task_bus_read(ADDR_UART_RX_IDLE,  idle);
    task_bus_write(ADDR_UART_RX_RDY, 16'h0000);     // clear RX_RDY
    $display("UART_RX_DATA = '%c' (0x%h), RX_ERROR = %b, RX_IDLE = %b", data[7:0], data[7:0], error[0], idle[0]);
    if (error[0]) err_cnt++;
    rx_reg_msg = {rx_reg_msg, string'(data[7:0])};
    // RX_RDY must be cleared now
    task_bus_read(ADDR_UART_RX_RDY, rdy);
    if (rdy[0] !== 1'b0) begin
        $display("ERROR: RX_RDY not cleared");
        err_cnt++;
    end
endtask

// UART monitor: decodes the bytes on tx_o
initial begin
    logic [7:0] rx_byte;
    forever begin
        @(negedge tx_o);                // start bit
        #(T_BIT/2);
        if (tx_o !== 1'b0) begin
            $display("ERROR: invalid start bit @ %t", $time);
            err_cnt++;
        end
        for (int b = 0; b < 8; b++) begin
            #(T_BIT);
            rx_byte[b] = tx_o;          // LSB first
        end
        #(T_BIT);
        if (tx_o !== 1'b1) begin
            $display("ERROR: invalid stop bit @ %t", $time);
            err_cnt++;
        end
        $display("Received '%c' (0x%h) @ %t", rx_byte, rx_byte, $time);
        rx_msg = {rx_msg, string'(rx_byte)};
    end
end

endmodule
