(LOOP)
@29698      // Load A with the address to SW
D=M         // Load M(A) into register D
@HIGH       // Load the program line for (HIGH) into A
D;JGT       // ALU looks at D
// we did not jump, so SW == 0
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

