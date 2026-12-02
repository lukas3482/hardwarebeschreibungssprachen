//-------------------------------
// Project  EIT HDL
// Purpose  Implement a universal counter and PWM module
// Author   ANM
// Version  1.0
//-------------------------------

module counter_pwm
#(
    parameter int BITS = 10             // width of the counter
)
(
    input   logic             rst_ni,   //active low reset
    input   logic             clk_i,    //clock
    input   logic             en_i,     //enables the counter
    input   logic [BITS-1:0]  period_i, //period of the counter
    input   logic [BITS-1:0]  thr_i,    //threshold: if counter < thr --> pwm = 1   
    output  logic [BITS-1:0]  count_o,  //counter value
    output  logic             pwm_o     //pwm output
);

// Double buffering for thr value to ensure that the duty cycle changes only when 
// a period is completed
logic [BITS-1:0]            thr_ff;
always_ff @( negedge rst_ni or posedge clk_i ) begin
    if (~rst_ni) begin
        thr_ff <= '0;
    end
    else if (count_o >= period_i) begin
        thr_ff <= thr_i;
    end
end

// Counter
always_ff @( negedge rst_ni or posedge clk_i ) begin
    if (~rst_ni) begin
        count_o <= '0;
    end
    else if (~en_i) begin
        count_o <= count_o; 
    end
    else if (count_o >= period_i) begin
        count_o <= '0;
    end
    else begin
        count_o <= count_o + 1'b1;
    end
end

// PWM output
always_ff @( negedge rst_ni or posedge clk_i ) begin
    if(~rst_ni) begin
        pwm_o <= 1'b0;
    end
    else if (~en_i) begin
        pwm_o <= 1'b0;
    end
    else if (count_o < thr_ff) begin
        pwm_o <= 1'b1;
    end
    else begin
        pwm_o <= 1'b0;
    end
end

endmodule
