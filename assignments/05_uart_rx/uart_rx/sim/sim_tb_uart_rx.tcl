# enviroment creation
vlib work

# compile SRC files
vlog ../src/uart_rx.sv
vlog ../../uart_tx/src/uart_tx.sv

# compile tb files
vlog tb_uart_rx.sv

# init simulation
vsim tb_uart_rx

# run simulation
do wave_uart_rx.do
run -all

# view waveform
view wave
wave zoomful
