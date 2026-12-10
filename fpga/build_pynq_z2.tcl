set script_dir [file dirname [file normalize [info script]]]
set repo_root  [file normalize [file join $script_dir ..]]
set build_dir  [file join $script_dir build]

if {![info exists enable_vio]} {
    set enable_vio 0
}
if {[info exists argv]} {
    foreach arg $argv {
        if {$arg eq "--vio" || $arg eq "vio"} {
            set enable_vio 1
        }
    }
}

file mkdir $build_dir
create_project -in_memory -part xc7z020clg400-1

# Read Verilog RTL sources
read_verilog [list \
    [file join $repo_root accumulator_8b.v] \
    [file join $repo_root alu.v] \
    [file join $repo_root cpu_8b.v] \
    [file join $repo_root data_ram.v] \
    [file join $repo_root finite_state_machine.v] \
    [file join $repo_root program_counter_5b.v] \
    [file join $repo_root prog_rom.v] \
    [file join $script_dir btn_debounce.v] \
    [file join $script_dir pynq_z2_top.v] \
]

# Read ROM initialization memory file and board constraints
read_mem [file join $repo_root program.mem]
read_xdc [file join $script_dir pynq_z2.xdc]

# Optional Vivado VIO IP for live Data RAM & register inspection
if {$enable_vio} {
    set ip_dir [file join $build_dir ip]
    file mkdir $ip_dir
    file delete -force [file join $ip_dir vio_cpu_dbg]

    create_ip -name vio -vendor xilinx.com -library ip -module_name vio_cpu_dbg -dir $ip_dir
    set_property -dict [list \
        CONFIG.C_NUM_PROBE_IN      {4} \
        CONFIG.C_NUM_PROBE_OUT     {1} \
        CONFIG.C_PROBE_IN0_WIDTH   {8} \
        CONFIG.C_PROBE_IN1_WIDTH   {5} \
        CONFIG.C_PROBE_IN2_WIDTH   {2} \
        CONFIG.C_PROBE_IN3_WIDTH   {8} \
        CONFIG.C_PROBE_OUT0_WIDTH  {5} \
        CONFIG.C_PROBE_OUT0_INIT_VAL {0x0} \
    ] [get_ips vio_cpu_dbg]

    generate_target all [get_ips vio_cpu_dbg]
    synth_ip [get_ips vio_cpu_dbg]
}

# Synthesize, optimize, place, and route for PYNQ-Z2 (xc7z020clg400-1)
if {$enable_vio} {
    synth_design -top pynq_z2_top -part xc7z020clg400-1 -verilog_define ENABLE_VIO=1
} else {
    synth_design -top pynq_z2_top -part xc7z020clg400-1
}
opt_design
place_design
route_design

# Write timing, utilization, optional debug probes, and bitstream outputs
report_timing_summary -file [file join $build_dir timing_summary.rpt]
report_utilization    -file [file join $build_dir utilization.rpt]
if {$enable_vio} {
    write_debug_probes -force [file join $build_dir pynq_z2_cpu.ltx]
}
write_bitstream -force [file join $build_dir pynq_z2_cpu.bit]

if {$enable_vio} {
    puts "Build complete (VIO enabled): [file join $build_dir pynq_z2_cpu.bit] and [file join $build_dir pynq_z2_cpu.ltx]"
} else {
    puts "Build complete: [file join $build_dir pynq_z2_cpu.bit]"
}
