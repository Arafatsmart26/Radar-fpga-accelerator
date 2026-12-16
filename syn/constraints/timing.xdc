## -----------------------------------------------------------------------------
## timing.xdc  -  timing constraints
##
## Rule: every path is constrained or explicitly excepted with a reason.
## Sign-off requires zero unconstrained endpoints in report_timing_summary and
## a clean report_cdc / report_methodology (see docs/signoff/timing_signoff.md).
## -----------------------------------------------------------------------------

## Primary clock: 100 MHz board oscillator
create_clock -name clk_board -period 10.000 [get_ports clk]

## Generated clocks (added with the MMCM in milestone M2):
##   clk_dsp 200 MHz datapath, clk_pix 25 MHz VGA. Vivado derives them from
##   the MMCM automatically; name them here for readable reports, e.g.
## create_generated_clock -name clk_dsp [get_pins u_clkgen/u_mmcm/CLKOUT0]

## Asynchronous inputs: switches, button and UART RX are synchronized with
## sync_2ff / reset_sync, so there is no meaningful input delay to time.
set_false_path -from [get_ports {sw[*] btnC RsRx}]

## Slow, quasi-static outputs (LEDs, seven-segment, UART TX). VGA outputs will
## get a proper output delay once the pixel pipeline exists.
set_false_path -to [get_ports {led[*] seg[*] dp an[*] RsTx}]
set_false_path -to [get_ports {vgaRed[*] vgaGreen[*] vgaBlue[*] Hsync Vsync}]
