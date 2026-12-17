module tb_digtop ();

// (1) DUT signals
    logic           CLOCK_125_p;
    logic           CLOCK_50_B5B;
    logic           CLOCK_50_B6A;
    logic           CLOCK_50_B7A;
    logic           CLOCK_50_B8A;
    logic [7:0]     LEDG;
    logic [9:0]     LEDR;
    logic           CPU_RESET_n;
    logic [3:0]     KEY;
    logic [9:0]     SW;
    logic [6:0]     HEX0;
    logic [6:0]     HEX1;
    logic [6:0]     HEX2;
    logic [6:0]     HEX3;
    logic           UART_RX;
    logic           UART_TX;

// (2) DUT instance
    toplevel_c5g_hex4_uart dut (.*);

// Abkuerzung auf den PWM-Wrapper im data_mem
`define pwm_wr dut.uc_u0.data_mem_u0.counter_pwm_wrapper_u0

// UART Bitdauer (115200 baud, wie im data_mem eingestellt)
localparam time T_BIT = 1s / 115200;

// (3) DUT stimuli
logic run_sim = 1'b1;
int   errors  = 0;
string test;
initial begin
    CLOCK_50_B5B = 1'b0;
    while (run_sim) begin
        #10ns;
        CLOCK_50_B5B = ~CLOCK_50_B5B;
    end
end

initial begin
    // unbenutzte Eingaenge
    CLOCK_125_p  = 1'b0;
    CLOCK_50_B6A = 1'b0;
    CLOCK_50_B7A = 1'b0;
    CLOCK_50_B8A = 1'b0;
    UART_RX      = 1'b1;

    CPU_RESET_n = 1'b0;
    SW          = 10'h000;
    KEY         = 4'hF;

    // Programm ins ROM laden (wie in 04_memory, aber $readmemb, da binaer).
    // #1ns warten, damit altsyncram zuerst seine MIF laedt und wir danach ueberschreiben.
    #1ns;
    // Testauswahl per Plusarg: vsim ... +TEST=jmp / +TEST=uart  (Default: pwm)
    if (!$value$plusargs("TEST=%s", test)) test = "uart";
    if (test == "jmp")
        $readmemb("../asm/test_jmp.mem", tb_digtop.dut.uc_u0.rom32k_u0.altsyncram_component.mem_data);
    else
        $readmemb("../asm/test_pwm.mem", tb_digtop.dut.uc_u0.rom32k_u0.altsyncram_component.mem_data);

    #89ns;
    CPU_RESET_n = 1'b1;

    if (test == "jmp") begin
        // Programm test_jmp: liest KEY (0x7402), KEYs sind active low
        //   KEY != F (Taste gedrueckt) -> LEDG = 1, LEDR = 0, 7seg (0x7002) = 0AFE
        //   KEY == F (keine Taste)     -> LEDG = 0, LEDR = 1, 7seg (0x7002) = 0CAF
        // LEDR[9:8] = reg0x7001 & pwm -> bleibt 0, da der PWM in diesem Test nicht aktiv ist
        check_key(4'hF, 8'h00, 10'h000, 16'h0CAF);
        check_key(4'hE, 8'h01, 10'h000, 16'h0AFE);
        check_key(4'hF, 8'h00, 10'h000, 16'h0CAF);
    end
    else if (test == "uart") begin
        // UART Echo (Hardware): jedes empfangene Byte wird zurueckgeschickt
        #1us;
        check_uart_echo("a");
        check_uart_echo("b");
        check_uart_echo("Z");
    end
    else begin
        // Programm test_pwm: PER = 1000, THR = 500, CTRL = 1, LEDR = 3,
        // danach Endlosschleife PWM_CNT -> 7seg
        check_pwm(16'd1000, 16'd500);
    end

    if (errors == 0) $display("ALL TESTS PASSED");
    else             $error("%0d TEST(S) FAILED", errors);

    run_sim = 1'b0;
    $display("TB stops.");
end

// KEY setzen, warten bis die Schleife (24 Befehle @ 25 MHz) sicher durch ist, LEDs und 7seg pruefen
task automatic check_key(input logic [3:0]  key_val,
                         input logic [7:0]  exp_ledg,
                         input logic [9:0]  exp_ledr,
                         input logic [15:0] exp_7seg);
    KEY = key_val;
    #2us;
    if (LEDG === exp_ledg && LEDR === exp_ledr && dut.reg0x7002 === exp_7seg)
        $display("PASS: KEY=%h -> LEDG=%h LEDR=%h 7seg=%h", key_val, LEDG, LEDR, dut.reg0x7002);
    else begin
        $error("FAIL: KEY=%h -> LEDG=%h LEDR=%h 7seg=%h (erwartet LEDG=%h LEDR=%h 7seg=%h)",
               key_val, LEDG, LEDR, dut.reg0x7002, exp_ledg, exp_ledr, exp_7seg);
        errors++;
    end
endtask

// PWM pruefen: Register, Periodendauer, High-Zeit, LEDR[9:8] und CNT auf der 7seg
// Der Core laeuft mit clk50m (20 ns): Periode = (PER+1) Takte, High-Zeit = THR Takte
task automatic check_pwm(input logic [15:0] exp_per,
                         input logic [15:0] exp_thr);
    realtime t_rise, t_fall, t_rise2;
    realtime exp_high, exp_period;
    logic [15:0] cnt_a, cnt_b;

    exp_high   = exp_thr * 20ns;
    exp_period = (exp_per + 1) * 20ns;

    // warten bis die Software den PWM aktiviert hat
    wait (`pwm_wr.pwm_en === 1'b1);
    #200ns;     // restliche Init-Befehle (LEDR = 3) abwarten

    // (1) Register-Inhalte
    check("PWM_PER",  `pwm_wr.reg_pwm_per,  exp_per);
    check("PWM_THR",  `pwm_wr.reg_pwm_thr,  exp_thr);
    check("PWM_CTRL", `pwm_wr.reg_pwm_ctrl, 16'h0001);
    check("LEDR reg", dut.reg0x7001,       16'h0003);

    // (2) Zeitverhalten des PWM-Ausgangs (1. Periode ueberspringen, thr ist doppelt gepuffert)
    @(posedge dut.pwm);
    t_rise = $realtime;
    @(negedge dut.pwm);
    t_fall = $realtime;
    @(posedge dut.pwm);
    t_rise2 = $realtime;
    check_time("PWM high time", t_fall  - t_rise, exp_high);
    check_time("PWM period",    t_rise2 - t_rise, exp_period);

    // (3) LEDR[9:8] folgen dem PWM (high- und low-Phase)
    #1us;
    check("LEDR[9:8] (pwm=1)", LEDR[9:8], 2'b11);
    @(negedge dut.pwm);
    #1us;
    check("LEDR[9:8] (pwm=0)", LEDR[9:8], 2'b00);

    // (4) CNT wird von der Software auf die 7seg kopiert: Wert <= PER und laeuft
    cnt_a = dut.reg0x7002;
    #1us;
    cnt_b = dut.reg0x7002;
    if (cnt_a <= exp_per && cnt_b <= exp_per && cnt_a != cnt_b)
        $display("PASS: 7seg zeigt PWM_CNT (%0d -> %0d)", cnt_a, cnt_b);
    else begin
        $error("FAIL: 7seg zeigt PWM_CNT nicht korrekt (%0d -> %0d)", cnt_a, cnt_b);
        errors++;
    end
endtask

// ein Byte an UART_RX senden (1 START, 8 DATA LSB first, 1 STOP)
task automatic uart_send(input logic [7:0] data);
    UART_RX = 1'b0;
    #(T_BIT);
    for (int i = 0; i < 8; i++) begin
        UART_RX = data[i];
        #(T_BIT);
    end
    UART_RX = 1'b1;
    #(T_BIT);
endtask

// ein Byte von UART_TX empfangen (Abtastung in der Bitmitte)
task automatic uart_receive(output logic [7:0] data);
    @(negedge UART_TX);
    #(T_BIT/2);
    for (int i = 0; i < 8; i++) begin
        #(T_BIT);
        data[i] = UART_TX;
    end
    #(T_BIT);
endtask

// Byte senden und pruefen, dass genau dieses Byte zurueckkommt
task automatic check_uart_echo(input logic [7:0] tx_byte);
    logic [7:0] rx_byte;
    fork
        uart_send(tx_byte);
        uart_receive(rx_byte);
    join
    if (rx_byte === tx_byte) $display("PASS: UART echo '%c' -> '%c'", tx_byte, rx_byte);
    else begin
        $error("FAIL: UART echo '%c' -> '%c' (0x%h)", tx_byte, rx_byte, rx_byte);
        errors++;
    end
endtask

task automatic check(input string name, input logic [15:0] act, input logic [15:0] exp);
    if (act === exp) $display("PASS: %s = %0d", name, act);
    else begin
        $error("FAIL: %s = %0d (erwartet %0d)", name, act, exp);
        errors++;
    end
endtask

task automatic check_time(input string name, input realtime act, input realtime exp);
    if (act == exp) $display("PASS: %s = %0t", name, act);
    else begin
        $error("FAIL: %s = %0t (erwartet %0t)", name, act, exp);
        errors++;
    end
endtask

endmodule
