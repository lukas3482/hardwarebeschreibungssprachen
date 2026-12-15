/*---------------------------------------------
Project:    Hack Computer
Module:     uart_rx
Purpose:    UART receiver (1 START, 8 DATA LSB first, 1 STOP)
Author:     Lukas Wolf
Version:    v0
---------------------------------------------*/

module uart_rx
#(
    parameter int fclk  = 50000000,         //clock frequency [Hz]
    parameter int fbaud = 115200            //baud rate [bit/s]
)
(
    input   logic           rst_n,          //active low async reset
    input   logic           clk50m,         //clock
    input   logic           rx,             //UART RX line (idle high)
    output  logic [7:0]     rx_data,        //received byte
    output  logic           rx_ready,       //valid data available at rx_data
    output  logic           rx_error,       //framing error (rx low during STOP)
    output  logic           rx_idle         //low during an active frame
);

localparam int BIT = fclk/fbaud;            //clock cycles per bit

typedef enum logic [1:0] {IDLE, START, DATA, STOP} state_t;
state_t state;

logic [$clog2(BIT)-1:0] cnt;                //counter for the bit time
logic [2:0]             bit_nr;             //counter for the data bits

assign rx_idle = (state == IDLE);

always_ff @(posedge clk50m or negedge rst_n) begin
    if (~rst_n) begin
        state    <= IDLE;
        cnt      <= '0;
        bit_nr   <= '0;
        rx_data  <= '0;
        rx_ready <= 1'b0;
        rx_error <= 1'b0;
    end
    else begin
        // bit time: cnt counts 0 .. BIT-1
        if (cnt == BIT-1)
            cnt <= '0;
        else
            cnt <= cnt + 1'b1;

        case (state)
            IDLE : begin
                cnt <= 1;                   // 1st clock of START is over when rx = 0 is seen
                if (~rx) begin              // new frame
                    state    <= START;
                    rx_ready <= 1'b0;
                    rx_error <= 1'b0;
                end
            end
            START : begin
                if (cnt == BIT-1)
                    state <= DATA;
            end
            DATA : begin
                if (cnt == BIT/2)           // middle of the bit -> sample, LSB first
                    rx_data <= {rx, rx_data[7:1]};
                if (cnt == BIT-1) begin
                    bit_nr <= bit_nr + 1'b1;  // 7 -> 0 after the last bit
                    if (bit_nr == 3'd7)
                        state <= STOP;
                end
            end
            STOP : begin
                if (~rx)
                    rx_error <= 1'b1;       // framing error
                if (cnt == BIT-1) begin
                    state    <= IDLE;
                    rx_ready <= 1'b1;       // STOP bit is over
                end
            end
        endcase
    end
end

endmodule
