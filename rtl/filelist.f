// Compile order for the synthesizable RTL. Used by lint, simulation and
// synthesis so that every tool sees the same sources.
rtl/pkg/radar_pkg.sv
rtl/common/sync_2ff.sv
rtl/common/reset_sync.sv
rtl/common/axis_skid_buffer.sv
rtl/top/basys3_top.sv
