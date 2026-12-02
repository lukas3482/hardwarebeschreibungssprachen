// ---------------------------------------------------------
// test_pwm: configure the counter_pwm peripheral (0x7200..0x7203)
//   0x7200 (29184) PWM_PER   period          (r/w)
//   0x7201 (29185) PWM_THR   threshold       (r/w)
//   0x7202 (29186) PWM_CNT   counter value   (read only)
//   0x7203 (29187) PWM_CTRL  bit0 = enable   (r/w)
// LEDR[9:8] = reg0x7001[1:0] & pwm -> the LEDs blink with the PWM
// ---------------------------------------------------------

// SET PWM_PER = 1000
@1000
D=A
@29184      // PWM_PER
M=D
// SET PWM_THR = 500  (50% duty cycle)
@500
D=A
@29185      // PWM_THR
M=D
// Enable the PWM
@29187      // PWM_CTRL
M=1
// LEDR[9:8] = 11 -> PWM is visible on LEDR[9:8]
@3
D=A
@28673      // LEDR
M=D

(LOOP)
// copy the current counter value to the 7seg display
@29186      // PWM_CNT
D=M
@28674      // 7seg
M=D
@LOOP       // Prepare for jmp to loop
0;JMP
