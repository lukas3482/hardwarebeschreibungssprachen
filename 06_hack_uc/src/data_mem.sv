module data_mem
#(
    parameter int AW = 15,
    parameter int DW = 16
)
(
    input logic             rst_n,
    input logic             clk50m,
    // internal bus to the cpu
    input logic             we,
    input logic [DW-1:0]    data_in,
    input logic [AW-1:0]    addr,
    output logic [DW-1:0]   data_out,
    // IO to the FPGA pins
    input logic [DW-1:0] reg0x7400,
    input logic [DW-1:0] reg0x7401,
    input logic [DW-1:0] reg0x7402,
    output logic [DW-1:0] reg0x7000,
    output logic [DW-1:0] reg0x7001,
    output logic [DW-1:0] reg0x7002,

    output logic          pwm,
    // UART
    input  logic          uart_rx,
    output logic          uart_tx
);

localparam RAM_START    = 15'h0000;
localparam RAM_END      = 15'h3FFF;
// Outputs
localparam LEDG         = 15'h7000;
localparam LEDR         = 15'h7001;
localparam SEVENSEG     = 15'h7002;
// PWM
localparam PWM_START    = 15'h7200;
localparam PWM_END      = 15'h7203;
// UART (TX: 0x7100..0x7102, RX: 0x7110..0x7113)
localparam UART_START   = 15'h7100;
localparam UART_END     = 15'h7113;
// Inputs
localparam SW0          = 15'h7400;
localparam SW1          = 15'h7401;
localparam KEY          = 15'h7402;


logic we_ram16k;
logic [DW-1:0] data_out_ram16k;
logic [DW-1:0] data_out_ledg;
logic [DW-1:0] data_out_ledr;
logic [DW-1:0] data_out_sevenseg;
logic [DW-1:0] data_out_counter_pwm;
logic [DW-1:0] data_out_uart;

assign we_ram16k = we && (addr <= RAM_END ) && (addr >= RAM_START);

ram16k ram16k_u0(
	.aclr           (~rst_n),       // async clear
	.address        (addr[13:0]),   // address
	.clock          (clk50m),       // clk
	.data           (data_in),      // data auf data_in
	.wren           (we_ram16k),    // write enable fuer den ram wird nur gesetzt wenn addr <= RAM_END AND addr >= RAM_START
	.q              (data_out_ram16k)
);

// LED gruen
mem_slice
#(
    .ADDRESS        (LEDG)
)
mem_slice_ledg
(
    .rst_n          (rst_n),  
    .clk50m         (clk50m), 
    .addr           (addr),   
    .data_in        (data_in),
    .we             (we),     
    .data_out       (data_out_ledg)
);

// LED Rot
mem_slice
#(
    .ADDRESS        (LEDR)
)
mem_slice_ledr
(
    .rst_n          (rst_n),  
    .clk50m         (clk50m), 
    .addr           (addr),   
    .data_in        (data_in),
    .we             (we),     
    .data_out       (data_out_ledr)
);

// Sieben segment anzeige
mem_slice
#(
    .ADDRESS        (SEVENSEG)
)
mem_slice_sevenseg
(
    .rst_n          (rst_n),  
    .clk50m         (clk50m), 
    .addr           (addr),   
    .data_in        (data_in),
    .we             (we),     
    .data_out       (data_out_sevenseg)
);

// pwm
counter_pwm_wrapper 
#(
    .DW          (DW),
    .AW          (AW),
    .ADDR_OFFSET (PWM_START)
)
counter_pwm_wrapper_u0
(
    .rst_n          (rst_n),
    .clk_i          (clk50m),

    .we_i           (we),           // data bus write enable
    .data_in_i      (data_in),             // data bus from to mem
    .addr_i         (addr),             // data bus address line
    .data_out_o     (data_out_counter_pwm),             // data bus from mem to cpu

    .pwm_o          (pwm)              // output to pin
);

// uart
uart_wrapper
#(
    .DW             (DW),
    .AW             (AW),
    .ADDR_OFFSET    (UART_START),
    .FCLK           (50000000),
    .BAUD           (115200)
)
uart_wrapper_u0
(
    .rst_ni         (rst_n),
    .clk_i          (clk50m),

    .we_i           (we),               // data bus write enable
    .data_in_i      (data_in),          // data bus from cpu to mem
    .addr_i         (addr),             // data bus address line
    .data_out_o     (data_out_uart),    // data bus from mem to cpu

    .rx_i           (uart_rx),          // UART RX line from pin
    .tx_o           (uart_tx)           // UART TX line to pin
);

// output muxer for data_out
always_comb begin
    if ((addr >= RAM_START) && (addr <= RAM_END)) data_out = data_out_ram16k;
    else if(addr == LEDG)       data_out = data_out_ledg;
    else if(addr == LEDR)       data_out = data_out_ledr;
    else if(addr == SEVENSEG)   data_out = data_out_sevenseg;
    else if(addr == SW0)        data_out = reg0x7400;
    else if(addr == SW1)        data_out = reg0x7401;
    else if(addr == KEY)        data_out = reg0x7402;
    else if((addr >= PWM_START) && (addr <= PWM_END)) data_out = data_out_counter_pwm;
    else if((addr >= UART_START) && (addr <= UART_END)) data_out = data_out_uart;
    else                        data_out = '0;
end

assign reg0x7000 = data_out_ledg;
assign reg0x7001 = data_out_ledr;
assign reg0x7002 = data_out_sevenseg;

endmodule