# -----------------------------------------------------------------------------
# build.tcl  -  Vivado non-project batch flow for the Basys 3
#
# Usage (from the repository root):
#   vivado -mode batch -source syn/tcl/build.tcl -tclargs [options]
# Options:
#   -top <name>        top module            (default basys3_top)
#   -part <part>       FPGA part             (default xc7a35tcpg236-1)
#   -out <dir>         output directory      (default build/vivado)
#   -generic K=V       top-level parameter, may repeat (used by DSE sweeps)
#   -synth_only        stop after synthesis
#
# Writes checkpoints, the bitstream and sign-off reports to <out>/.
# -----------------------------------------------------------------------------

set top        basys3_top
set part       xc7a35tcpg236-1
set out_dir    build/vivado
set generics   {}
set synth_only 0

for {set i 0} {$i < [llength $argv]} {incr i} {
    set arg [lindex $argv $i]
    switch -- $arg {
        -top        { incr i; set top     [lindex $argv $i] }
        -part       { incr i; set part    [lindex $argv $i] }
        -out        { incr i; set out_dir [lindex $argv $i] }
        -generic    { incr i; lappend generics [lindex $argv $i] }
        -synth_only { set synth_only 1 }
        default     { error "unknown argument: $arg" }
    }
}

set repo_root [file normalize [file join [file dirname [info script]] .. ..]]
cd $repo_root
file mkdir $out_dir
set rpt $out_dir/reports
file mkdir $rpt

set_part $part
set_param general.maxThreads 8

# ---- Sources: one file list shared with lint and simulation ----------------
set fh [open rtl/filelist.f r]
foreach line [split [read $fh] "\n"] {
    set line [string trim $line]
    if {$line eq "" || [string match "//*" $line] || [string match "#*" $line]} {
        continue
    }
    read_verilog -sv $line
}
close $fh
read_xdc syn/constraints/basys3_pins.xdc
read_xdc syn/constraints/timing.xdc

# ---- Synthesis --------------------------------------------------------------
set synth_args [list -top $top -part $part -flatten_hierarchy rebuilt]
foreach g $generics { lappend synth_args -generic $g }
synth_design {*}$synth_args
write_checkpoint -force $out_dir/post_synth.dcp
report_utilization       -file $rpt/post_synth_utilization.rpt
report_timing_summary    -file $rpt/post_synth_timing_summary.rpt
if {$synth_only} { return }

# ---- Implementation ---------------------------------------------------------
opt_design
place_design
phys_opt_design
route_design
write_checkpoint -force $out_dir/post_route.dcp

# ---- Sign-off reports -------------------------------------------------------
report_timing_summary -max_paths 20 -report_unconstrained \
                                     -file $rpt/timing_summary.rpt
report_utilization -hierarchical     -file $rpt/utilization_hier.rpt
report_utilization                   -file $rpt/utilization.rpt
report_cdc -details                  -file $rpt/cdc.rpt
report_methodology                   -file $rpt/methodology.rpt
report_clock_interaction             -file $rpt/clock_interaction.rpt
report_design_analysis -logic_level_distribution \
                                     -file $rpt/design_analysis.rpt
report_power                         -file $rpt/power.rpt
report_drc                           -file $rpt/drc.rpt

# Fail loudly if timing is not met, so scripts and DSE sweeps notice.
set wns [get_property SLACK [get_timing_paths -max_paths 1 -setup]]
set whs [get_property SLACK [get_timing_paths -max_paths 1 -hold]]
puts "SUMMARY: WNS=$wns ns WHS=$whs ns"
set fh [open $rpt/summary.txt w]
puts $fh "top=$top part=$part generics=$generics"
puts $fh "wns_ns=$wns"
puts $fh "whs_ns=$whs"
close $fh

write_bitstream -force $out_dir/$top.bit
if {$wns < 0 || $whs < 0} {
    error "Timing not met: WNS=$wns WHS=$whs (bitstream written for debug only)"
}
