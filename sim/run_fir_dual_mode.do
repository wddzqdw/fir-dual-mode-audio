# 在本文件所在的 sim 目录中运行
onerror {quit -code 1}
if {![file isdirectory work]} {vlib work}
vmap work work
vlog ../rtl/fir_dual_mode.v ../tb/fir_dual_mode_tb.v
vsim -onfinish stop -voptargs=+acc -wlf ../evidence/modelsim/fir_dual_mode.wlf work.fir_dual_mode_tb
log -r sim:/fir_dual_mode_tb/*
run -all
if {[examine -radix unsigned sim:/fir_dual_mode_tb/passed] ne "1"} {quit -code 1}
quit -code 0
