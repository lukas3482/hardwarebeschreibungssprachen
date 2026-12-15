# (1) Create the simulation environment
vlib work

# (2) Compile source files
vlog ../fpga/ram16k.v
vlog ../fpga/rom32k.v

vlog ../src/alu.sv
vlog ../src/dreg.sv
vlog ../src/instr_demux.sv
vlog ../src/jmp_ctrl.sv
vlog ../src/pcount.sv
vlog ../src/cpu.sv
vlog ../src/mem_slice.sv
vlog ../src/data_mem.sv
vlog ../src/uc.sv
vlog ../src/sevenseg.sv
vlog ../src/counter_pwm.sv
vlog ../src/counter_pwm_wrapper.sv
vlog ../src/uart_tx.sv
vlog ../src/uart_rx.sv
vlog ../src/uart_wrapper.sv

vlog ../fpga/toplevel_c5g_hex4_uart.sv

# (3) Compile tb files
vlog tb_digtop.sv

# ROM-Inhalt muss im Simulationsverzeichnis liegen
# (Programm wird in tb_digtop.sv per $readmemb geladen)
file copy -force ../fpga/rom32k_init.mif .

# (4) Init simulation (altsyncram kommt aus der Altera-Library)
vsim -voptargs=+acc -L altera_mf_ver work.tb_digtop

# (5) Log all signals and run simulation
log -r *
add wave /tb_digtop/*
add wave -divider CPU
add wave -radix unsigned /tb_digtop/dut/uc_u0/pc
add wave -divider 7SEG
add wave -radix hexadecimal /tb_digtop/dut/reg0x7002
add wave -divider PWM
add wave -radix unsigned /tb_digtop/dut/uc_u0/data_mem_u0/counter_pwm_wrapper_u0/reg_pwm_per
add wave -radix unsigned /tb_digtop/dut/uc_u0/data_mem_u0/counter_pwm_wrapper_u0/reg_pwm_thr
add wave -radix unsigned /tb_digtop/dut/uc_u0/data_mem_u0/counter_pwm_wrapper_u0/reg_pwm_cnt
add wave /tb_digtop/dut/uc_u0/data_mem_u0/counter_pwm_wrapper_u0/pwm_en
add wave /tb_digtop/dut/pwm
run -all

# (6) Bring up the wave window
view wave
wave zoomfull
