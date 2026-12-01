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

// (3) DUT stimuli
logic run_sim = 1'b1;
int   errors  = 0;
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
    $readmemb("../asm/test_jmp.mem", tb_digtop.dut.uc_u0.rom32k_u0.altsyncram_component.mem_data);

    #89ns;
    CPU_RESET_n = 1'b1;

    // Programm test_jmp: liest KEY (0x7402)
    //   KEY != 0 -> LEDG = 1, LEDR = 0,      7seg (0x7002) = 0AFE
    //   KEY == 0 -> LEDG = 0, LEDR[8] = 1,   7seg (0x7002) = 0CAF
    check_key(4'h0, 8'h00, 10'h100, 16'h0CAF);
    check_key(4'h1, 8'h01, 10'h000, 16'h0AFE);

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

endmodule
