# 在 ModelSim 命令窗口中运行，仿真结束后保留波形
if {![file isdirectory work]} {vlib work}
vmap work work
vlog ../rtl/fir_dual_mode.v ../tb/fir_dual_mode_tb.v
vsim -onfinish stop -voptargs=+acc -wlf fir_wave_[pid].wlf work.fir_dual_mode_tb
view wave
add wave sim:/fir_dual_mode_tb/clk sim:/fir_dual_mode_tb/rst
add wave sim:/fir_dual_mode_tb/mode
add wave -radix decimal sim:/fir_dual_mode_tb/sample_number
add wave -radix decimal sim:/fir_dual_mode_tb/sample_in
add wave -radix decimal sim:/fir_dual_mode_tb/sample_out
add wave -radix decimal sim:/fir_dual_mode_tb/expected_sample
add wave sim:/fir_dual_mode_tb/passed
run -all
