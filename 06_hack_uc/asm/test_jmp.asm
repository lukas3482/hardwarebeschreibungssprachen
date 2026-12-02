(LOOP)
@29698      // Load A with the address to KEY (0x7402)
D=M         // Load M(A) into register D
@15         // KEYs are active low: 0xF = no key pressed
D=D-A       // D = KEY - 15  -> 0 if no key pressed, < 0 if any key pressed
@HIGH       // Load the program line for (HIGH) into A
D;JLT       // jump if any key is pressed
// no key pressed
// clear LEDG and set LEDR = 1
@28672      // Load A with the address to LEDG
M=0
@28673      // Load A with the address to LEDR
M=1
// 7seg: 0CAF
@3247       // 0x0CAF
D=A
@28674      // Load A with the address to 7seg
M=D
@LOOP       // Prepare for jmp to loop
0;JMP
(HIGH)
// clear LEDR and set LEDG = 1
@28672      // Load A with the address to LEDG
M=1
@28673      // Load A with the address to LEDR
M=0
// 7seg: 0AFE
@2814       // 0x0AFE
D=A
@28674      // Load A with the address to 7seg
M=D
@LOOP       // Prepare for jmp to loop
0;JMP
