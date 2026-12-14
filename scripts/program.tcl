set root [file normalize [file join [file dirname [info script]] ..]]
set bitstream [file join $root build top_8r.bit]
if {![file isfile $bitstream]} {
    error "Bitstream missing: $bitstream. Run scripts/run_build.ps1 first."
}

open_hw
connect_hw_server
open_hw_target
set devices [get_hw_devices -quiet xc7a35t*]
if {[llength $devices] != 1} {
    error "Expected one xc7a35t device on the open hardware target. Found [llength $devices]."
}
set device [lindex $devices 0]
current_hw_device $device
set_property PROGRAM.FILE $bitstream $device
program_hw_devices $device
close_hw_target
disconnect_hw_server
close_hw
