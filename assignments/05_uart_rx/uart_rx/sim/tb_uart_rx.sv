module tb_uart_rx();

localparam int  FCLK  = 50000000;
localparam int  FBAUD = 115200;
localparam int  BIT   = FCLK/FBAUD;         // 434 Takte pro Bit
localparam time T_CLK = 20ns;               // 50 MHz

logic         tb_rst_n;
logic         tb_clk50m;
logic         tb_tx_start;
logic [7:0]   tb_tx_data;
logic         tb_tx;
logic         tb_tx_idle;
logic         tb_rx_force_low;
logic         tb_rx;
logic [7:0]   tb_rx_data;
logic         tb_rx_ready;
logic         tb_rx_error;
logic         tb_rx_idle;
int           errors = 0;

// Sender
uart_tx #(.FCLK(FCLK), .BAUD(FBAUD)) tx_inst (
    .rst_ni     (tb_rst_n),
    .clk_i      (tb_clk50m),
    .tx_en_i    (1'b1),
    .tx_start_i (tb_tx_start),
    .tx_data_i  (tb_tx_data),
    .tx_o       (tb_tx),
    .tx_idle_o  (tb_tx_idle),
    .tx_done_o  ()
);

// kombinatorischer Override fuer Rahmenfehler
assign tb_rx = tb_tx & ~tb_rx_force_low;

// DUT
uart_rx #(.fclk(FCLK), .fbaud(FBAUD)) dut (
    .rst_n    (tb_rst_n),
    .clk50m   (tb_clk50m),
    .rx       (tb_rx),
    .rx_data  (tb_rx_data),
    .rx_ready (tb_rx_ready),
    .rx_error (tb_rx_error),
    .rx_idle  (tb_rx_idle)
);

// Takt
initial tb_clk50m = 1'b0;
always #(T_CLK/2) tb_clk50m = ~tb_clk50m;

// Ausgaenge pruefen
task automatic check(input string name, input logic idle, input logic ready,
                     input logic error, input logic [7:0] data);
    if (tb_rx_idle !== idle || tb_rx_ready !== ready || tb_rx_error !== error || tb_rx_data !== data) begin
        errors++;
        $error("FAIL %-14s | idle=%b ready=%b error=%b data=0x%h | erwartet idle=%b ready=%b error=%b data=0x%h",
               name, tb_rx_idle, tb_rx_ready, tb_rx_error, tb_rx_data, idle, ready, error, data);
    end else
        $display("OK   %-14s | idle=%b ready=%b error=%b data=0x%h",
                 name, tb_rx_idle, tb_rx_ready, tb_rx_error, tb_rx_data);
endtask

// Byte senden, optional Rahmenfehler erzeugen, Ergebnis pruefen
task automatic send(input logic [7:0] data, input logic make_error);
    logic [7:0] old_data = tb_rx_data;

    wait (tb_tx_idle);
    @(negedge tb_clk50m);
    $display("---- sende 0x%h ----", data);
    tb_tx_data  = data;
    tb_tx_start = 1'b1;
    @(negedge tb_clk50m);
    tb_tx_start = 1'b0;

    #(BIT/2 * T_CLK);                       // Mitte START-Bit
    check("Rahmen laeuft", 1'b0, 1'b0, 1'b0, old_data);

    if (make_error) begin
        #(9 * BIT * T_CLK);                 // Mitte STOP-Bit
        @(negedge tb_clk50m);
        tb_rx_force_low = 1'b1;             // rx fuer einen Takt auf 0
        @(negedge tb_clk50m);
        tb_rx_force_low = 1'b0;
    end

    wait (tb_rx_ready);
    #1ns;
    check("Rahmen fertig", 1'b1, 1'b1, make_error, data);
endtask

initial begin
    tb_rst_n        = 1'b0;
    tb_tx_start     = 1'b0;
    tb_tx_data      = '0;
    tb_rx_force_low = 1'b0;
    #1ns;
    check("reset", 1'b1, 1'b0, 1'b0, 8'h00);
    #100ns;
    tb_rst_n = 1'b1;
    #1us;

    send(8'ha5, 1'b0);
    send(8'h5a, 1'b0);
    send(8'hff, 1'b0);
    send(8'h00, 1'b0);
    send(8'h3c, 1'b1);      // Rahmenfehler
    send(8'ha5, 1'b0);      // rx_error wird wieder geloescht

    #10us;
    if (errors == 0)
        $display("PASS: alle Tests bestanden");
    else
        $display("FAIL: %0d Fehler", errors);
    $stop;
end

endmodule
