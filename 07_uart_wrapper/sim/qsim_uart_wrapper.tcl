# (1) Create the simulation environment
vlib work

# (2) Compile source files
vlog ../src/uart_tx.sv
vlog ../src/uart_rx.sv
vlog ../src/uart_wrapper.sv

# (3) Compile tb files
vlog tb_uart_wrapper.sv

# (4) Init simulation
vsim -voptargs=+acc work.tb_uart_wrapper

# (5) Log all signals and run simulation
log -r *
do wave_uart_wrapper.do
run -all

# (6) Bring up the wave window
view wave
wave zoomfull
