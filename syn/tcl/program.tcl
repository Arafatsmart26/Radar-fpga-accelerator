# Program the Basys 3 over JTAG with the last built bitstream.
# Usage: vivado -mode batch -source syn/tcl/program.tcl -tclargs build/vivado/basys3_top.bit
set bit [lindex $argv 0]
open_hw_manager
connect_hw_server
open_hw_target
set dev [lindex [get_hw_devices xc7a35t*] 0]
current_hw_device $dev
set_property PROGRAM.FILE $bit $dev
program_hw_devices $dev
close_hw_manager
