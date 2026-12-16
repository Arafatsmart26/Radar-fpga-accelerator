# Clock-domain crossing table

Every signal that crosses a clock domain is listed here with its
synchronizer and the constraint that covers it. `report_cdc` must agree with
this table at sign-off.

| # | Signal | From | To | Width | Synchronizer | Constraint | Status |
|---|--------|------|----|-------|--------------|------------|--------|
| 1 | `sw[15:0]` | async (pins) | `clk_board` | 16 x 1 | `sync_2ff` per bit (independent bits) | `set_false_path -from sw[*]` | done |
| 2 | `btnC` | async (pin) | `clk_board` | 1 | `reset_sync` | `set_false_path -from btnC` | done |
| 3 | `RsRx` | async (pin) | `clk_board` | 1 | `sync_2ff` (reset 1) | `set_false_path -from RsRx` | done |
| 4 | Config registers | `clk_board` | `clk_dsp` | n | Planned: handshake or quasi-static + `sync_2ff` on update strobe | `set_max_delay -datapath_only` | planned |
| 5 | Power map pixels | `clk_dsp` | `clk_pix` | 8 | Planned: dual-clock BRAM frame buffer | clock groups / `-datapath_only` | planned |
| 6 | Detection list | `clk_dsp` | `clk_board` | n | Planned: async FIFO, Gray pointers | `set_max_delay -datapath_only` | planned |
| 7 | Performance counters | `clk_dsp` | `clk_board` | 32 | Planned: snapshot + handshake | `set_max_delay -datapath_only` | planned |
