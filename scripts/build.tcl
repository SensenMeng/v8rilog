set root [file normalize [file join [file dirname [info script]] ..]]
set build_dir [file join $root build]
file mkdir $build_dir

foreach module {ps2_host ps2_mouse game8r top_8r} {
    read_verilog -sv [file join $root rtl ${module}.sv]
}
read_xdc [file join $root constraints ego1_8r.xdc]

synth_design -top top_8r -part xc7a35tcsg324-1
opt_design
place_design
route_design

report_utilization -file [file join $build_dir utilization.rpt]
report_timing_summary -delay_type min_max -file [file join $build_dir timing_summary.rpt]

foreach {delay_type check} {max Setup min Hold} {
    set worst_path [get_timing_paths -delay_type $delay_type -max_paths 1]
    if {[llength $worst_path] == 0} {
        error "No constrained $check timing paths found"
    }
    set slack [get_property SLACK $worst_path]
    puts "$check worst slack: $slack ns"
    if {$slack < 0} {
        error "$check timing failed with $slack ns slack"
    }
}

write_bitstream -force [file join $build_dir top_8r.bit]
