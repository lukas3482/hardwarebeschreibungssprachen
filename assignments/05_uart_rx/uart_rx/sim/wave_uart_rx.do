onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate -divider TB
add wave -noupdate /tb_uart_rx/tb_clk50m
add wave -noupdate /tb_uart_rx/tb_rst_n
add wave -noupdate -radix hexadecimal /tb_uart_rx/tb_tx_data
add wave -noupdate /tb_uart_rx/tb_tx_start
add wave -noupdate /tb_uart_rx/tb_tx
add wave -noupdate /tb_uart_rx/tb_rx_force_low
add wave -noupdate /tb_uart_rx/tb_rx
add wave -noupdate -radix decimal /tb_uart_rx/errors
add wave -noupdate -divider DUT
add wave -noupdate /tb_uart_rx/dut/rx
add wave -noupdate /tb_uart_rx/dut/state
add wave -noupdate -radix unsigned /tb_uart_rx/dut/cnt
add wave -noupdate -radix unsigned /tb_uart_rx/dut/bit_nr
add wave -noupdate -radix hexadecimal /tb_uart_rx/dut/rx_data
add wave -noupdate /tb_uart_rx/dut/rx_idle
add wave -noupdate /tb_uart_rx/dut/rx_ready
add wave -noupdate /tb_uart_rx/dut/rx_error
TreeUpdate [SetDefaultTree]
configure wave -namecolwidth 200
configure wave -valuecolwidth 100
configure wave -timelineunits us
update
