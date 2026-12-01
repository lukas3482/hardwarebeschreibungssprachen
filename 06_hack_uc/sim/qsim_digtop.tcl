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
run -all

# (6) Bring up the wave window
view wave
wave zoomfull
