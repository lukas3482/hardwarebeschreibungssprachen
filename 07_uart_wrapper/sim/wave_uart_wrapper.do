onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate /tb_uart_wrapper/rst_ni
add wave -noupdate /tb_uart_wrapper/clk_i
add wave -noupdate -divider BUS
add wave -noupdate /tb_uart_wrapper/we_i
add wave -noupdate -radix hexadecimal /tb_uart_wrapper/addr_i
add wave -noupdate -radix hexadecimal /tb_uart_wrapper/data_in_i
add wave -noupdate -radix hexadecimal /tb_uart_wrapper/data_out_o
add wave -noupdate -divider REGISTERS
add wave -noupdate -radix ascii /tb_uart_wrapper/dut/reg_uart_tx_data
add wave -noupdate -radix hexadecimal /tb_uart_wrapper/dut/reg_uart_tx_ctrl
add wave -noupdate -radix hexadecimal /tb_uart_wrapper/dut/reg_uart_tx_stat
add wave -noupdate -divider UART
add wave -noupdate /tb_uart_wrapper/dut/uart_tx_u0/state
add wave -noupdate /tb_uart_wrapper/dut/tx_start
add wave -noupdate /tb_uart_wrapper/dut/tx_idle
add wave -noupdate /tb_uart_wrapper/dut/tx_done
add wave -noupdate -color Purple -itemcolor Purple /tb_uart_wrapper/tx_o
add wave -noupdate /tb_uart_wrapper/rx_msg
add wave -noupdate -divider UART_RX
add wave -noupdate /tb_uart_wrapper/rx_i
add wave -noupdate /tb_uart_wrapper/dut/uart_rx_u0/state
add wave -noupdate -radix ascii /tb_uart_wrapper/dut/reg_uart_rx_data
add wave -noupdate /tb_uart_wrapper/dut/rx_ready
add wave -noupdate /tb_uart_wrapper/dut/reg_uart_rx_rdy
add wave -noupdate /tb_uart_wrapper/dut/reg_uart_rx_error
add wave -noupdate /tb_uart_wrapper/dut/reg_uart_rx_idle
add wave -noupdate /tb_uart_wrapper/rx_reg_msg
TreeUpdate [SetDefaultTree]
configure wave -namecolwidth 150
configure wave -valuecolwidth 100
configure wave -timelineunits us
update
