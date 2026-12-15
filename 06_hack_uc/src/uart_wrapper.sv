module uart_wrapper
#(
    parameter int DW = 16,
    parameter int AW = 15,
    parameter int ADDR_OFFSET = 'h7100,
    parameter int FCLK = 50000000,
    parameter int BAUD = 115200
)
(
    input logic             rst_ni,         // active low async reset
    input logic             clk_i,          // clock

    input logic             we_i,           // data bus write enable
    input logic [DW-1:0]    data_in_i,      // data bus from cpu to mem
    input logic [AW-1:0]    addr_i,         // data bus address line
    output logic [DW-1:0]   data_out_o,     // data bus from mem to cpu

    input logic             rx_i,           // UART RX line from pin
    output logic            tx_o            // UART TX line to pin
);

localparam int ADDR_UART_TX_DATA  = ADDR_OFFSET + 0;
localparam int ADDR_UART_TX_CTRL  = ADDR_OFFSET + 1;
localparam int ADDR_UART_TX_STAT  = ADDR_OFFSET + 2;

localparam int ADDR_UART_RX_DATA  = ADDR_OFFSET + 'h10;
localparam int ADDR_UART_RX_RDY   = ADDR_OFFSET + 'h11;
localparam int ADDR_UART_RX_ERROR = ADDR_OFFSET + 'h12;
localparam int ADDR_UART_RX_IDLE  = ADDR_OFFSET + 'h13;

logic [DW-1:0]      reg_uart_tx_data;
logic [DW-1:0]      reg_uart_tx_ctrl;
logic [DW-1:0]      reg_uart_tx_stat;

// wires to the uart_tx core
logic [7:0]         tx_data;
logic               tx_start;
logic               tx_idle;
logic               tx_done;

logic [DW-1:0]      reg_uart_rx_data;
logic [DW-1:0]      reg_uart_rx_rdy;
logic [DW-1:0]      reg_uart_rx_error;
logic [DW-1:0]      reg_uart_rx_idle;

// wires to the uart_rx core
logic [7:0]         rx_data;
logic               rx_ready;
logic               rx_ready_old;
logic               rx_ready_posedge;
logic               rx_error;
logic               rx_idle;

always_ff @( posedge clk_i or negedge rst_ni ) begin
    if (~rst_ni) begin
        reg_uart_tx_data <= '0;
    end
    else if(we_i && (addr_i == ADDR_UART_TX_DATA)) begin
        reg_uart_tx_data <= data_in_i[7:0];
    end
end

assign tx_data = reg_uart_tx_data[7:0];

always_ff @( posedge clk_i or negedge rst_ni ) begin
    if (~rst_ni) begin
        reg_uart_tx_ctrl <= '0;
    end
    else if(tx_done) begin
        reg_uart_tx_ctrl <= '0;
    end 
    else if(we_i && (addr_i == ADDR_UART_TX_CTRL)) begin
        reg_uart_tx_ctrl <= data_in_i[0];
    end
end

assign tx_start = reg_uart_tx_ctrl[0];

always_ff @( posedge clk_i or negedge rst_ni ) begin
    if (~rst_ni) begin
        reg_uart_tx_stat <= '0;
    end
    else begin
        reg_uart_tx_stat <= tx_idle;
    end
end

always_ff @( posedge clk_i or negedge rst_ni ) begin
    if (~rst_ni) begin
        reg_uart_rx_data  <= '0;
        reg_uart_rx_error <= '0;
        reg_uart_rx_idle  <= '0;
    end
    else begin
        reg_uart_rx_data  <= rx_data;
        reg_uart_rx_error <= rx_error;
        reg_uart_rx_idle  <= rx_idle;
    end
end

always_ff @( posedge clk_i or negedge rst_ni ) begin
    if (~rst_ni) begin
        rx_ready_old <= 1'b0;
    end
    else begin
        rx_ready_old <= rx_ready;
    end
end
assign rx_ready_posedge = rx_ready & ~rx_ready_old;


always_ff @( posedge clk_i or negedge rst_ni ) begin
    if (~rst_ni) begin
        reg_uart_rx_rdy <= '0;
    end
    else if (rx_ready_posedge) begin
        reg_uart_rx_rdy <= {{(DW-1){1'b0}}, 1'b1};
    end
    else if (we_i && (addr_i == ADDR_UART_RX_RDY)) begin
        reg_uart_rx_rdy <= '0;
    end
end

always_comb begin
    case (addr_i)
        ADDR_UART_TX_DATA:  data_out_o = reg_uart_tx_data;
        ADDR_UART_TX_CTRL:  data_out_o = reg_uart_tx_ctrl;
        ADDR_UART_TX_STAT:  data_out_o = reg_uart_tx_stat;
        ADDR_UART_RX_DATA:  data_out_o = reg_uart_rx_data;
        ADDR_UART_RX_RDY:   data_out_o = reg_uart_rx_rdy;
        ADDR_UART_RX_ERROR: data_out_o = reg_uart_rx_error;
        ADDR_UART_RX_IDLE:  data_out_o = reg_uart_rx_idle;
        default:            data_out_o = '0;
    endcase
end

uart_tx #(
    .FCLK       (FCLK),
    .BAUD       (BAUD)
) uart_tx_u0 (
    .rst_ni     (rst_ni),
    .clk_i      (clk_i),
    .tx_en_i    (1'b1),        
    .tx_start_i (rx_ready),     // fuers erste: jedes empfangene Byte startet eine Antwort
    .tx_data_i  (8'h61),        // fuers erste: Antwort ist immer 'a'
    .tx_o       (tx_o),
    .tx_idle_o  (tx_idle),
    .tx_done_o  (tx_done)     
);

uart_rx #(
    .fclk       (FCLK),
    .fbaud      (BAUD)
) uart_rx_u0 (
    .rst_n      (rst_ni),
    .clk50m     (clk_i),
    .rx         (rx_i),
    .rx_data    (rx_data),
    .rx_ready   (rx_ready),
    .rx_error   (rx_error),
    .rx_idle    (rx_idle)
);


endmodule
