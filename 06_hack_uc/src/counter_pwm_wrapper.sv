module counter_pwm_wrapper
#(
    parameter int DW = 16,
    parameter int AW = 15,
    parameter int ADDR_OFFSET = 'h7200
)
(
    input logic             rst_n,
    input logic             clk_i,

    input logic             we_i,           // data bus write enable
    input logic [DW-1:0]    data_in_i,      // data bus from to mem
    input logic [AW-1:0]    addr_i,         // data bus address line
    output logic [DW-1:0]   data_out_o,     // data bus from mem to cpu

    output logic            pwm_o           // output to pin
);

// define the internal register addresses
localparam int ADDR_PWM_PER  = ADDR_OFFSET + 0;
localparam int ADDR_PWM_THR  = ADDR_OFFSET + 1;
localparam int ADDR_PWM_CNT  = ADDR_OFFSET + 2;
localparam int ADDR_PWM_CTRL = ADDR_OFFSET + 3;

logic [DW-1:0]      reg_pwm_per;
logic [DW-1:0]      reg_pwm_thr;
logic [DW-1:0]      reg_pwm_cnt;
logic [DW-1:0]      reg_pwm_ctrl;

// wires to the counter_pwm core
logic [DW-1:0]      pwm_per;
logic [DW-1:0]      pwm_thr;
logic [DW-1:0]      pwm_cnt;
logic               pwm_en;

// PWM per register
always_ff @( posedge clk_i or negedge rst_n ) begin
    if (~rst_n) begin
        reg_pwm_per <= '0;
    end
    else if(we_i && (addr_i == ADDR_PWM_PER)) begin
        reg_pwm_per <= data_in_i;
    end
end

assign pwm_per = reg_pwm_per;

// PWM thr register
always_ff @( posedge clk_i or negedge rst_n ) begin
    if (~rst_n) begin
        reg_pwm_thr <= '0;
    end
    else if(we_i && (addr_i == ADDR_PWM_THR)) begin
        reg_pwm_thr <= data_in_i;
    end
end

assign pwm_thr = reg_pwm_thr;

// PWM cnt register (read only) - captures the counter value of the core
always_ff @( posedge clk_i or negedge rst_n ) begin
    if (~rst_n) begin
        reg_pwm_cnt <= '0;
    end
    else begin
        reg_pwm_cnt <= pwm_cnt;
    end
end

// PWM ctrl register (bit 0 = enable)
always_ff @( posedge clk_i or negedge rst_n ) begin
    if (~rst_n) begin
        reg_pwm_ctrl <= '0;
    end
    else if(we_i && (addr_i == ADDR_PWM_CTRL)) begin
        reg_pwm_ctrl <= data_in_i;
    end
end

assign pwm_en = reg_pwm_ctrl[0];

// read back mux
always_comb begin
    case (addr_i)
        ADDR_PWM_PER:  data_out_o = reg_pwm_per;
        ADDR_PWM_THR:  data_out_o = reg_pwm_thr;
        ADDR_PWM_CNT:  data_out_o = reg_pwm_cnt;
        ADDR_PWM_CTRL: data_out_o = reg_pwm_ctrl;
        default:       data_out_o = '0;
    endcase
end

// counter_pwm core
counter_pwm #(
    .BITS       (DW)
) counter_pwm_u0 (
    .rst_ni     (rst_n),
    .clk_i      (clk_i),
    .en_i       (pwm_en),
    .period_i   (pwm_per),
    .thr_i      (pwm_thr),
    .count_o    (pwm_cnt),
    .pwm_o      (pwm_o)
);


endmodule