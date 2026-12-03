onerror {resume}
quietly WaveActivateNextPane {} 0
add wave -noupdate /tb_cpu_8b/clk
add wave -noupdate /tb_cpu_8b/rst
add wave -noupdate -radix unsigned /tb_cpu_8b/acc_out
add wave -noupdate -radix unsigned /tb_cpu_8b/pc_out
add wave -noupdate /tb_cpu_8b/state_out
TreeUpdate [SetDefaultTree]
WaveRestoreCursors {{Cursor 1} {0 ps} 0}
quietly wave cursor active 0
configure wave -namecolwidth 173
configure wave -valuecolwidth 100
configure wave -justifyvalue left
configure wave -signalnamewidth 0
configure wave -snapdistance 10
configure wave -datasetprefix 0
configure wave -rowmargin 4
configure wave -childrowmargin 2
configure wave -gridoffset 0
configure wave -gridperiod 1
configure wave -griddelta 40
configure wave -timeline 0
configure wave -timelineunits ps
update
WaveRestoreZoom {0 ps} {149100 ps}
