# RTL coding style

Short and enforced by `make lint` (Verible + Verilator `-Wall`) where possible.
Based on the lowRISC SystemVerilog style guide.

## Naming

| Item | Convention | Example |
|------|------------|---------|
| Module, file | `lower_snake_case`, one module per file, file named after module | `axis_skid_buffer.sv` |
| Input / output ports | suffix `_i` / `_o` | `s_valid_i`, `m_data_o` |
| Active-low | suffix `_n` (before `_i`/`_o`) | `rst_ni` |
| Registers (flop outputs) | suffix `_q` | `out_valid_q` |
| Parameters, localparams | `UpperCamelCase` | `DataWidth` |
| Clocks | `clk_<domain>_i` (`clk_i` if one) | `clk_dsp_i` |
| Stream ports | `s_` upstream, `m_` downstream | `s_ready_o` |
| Generate blocks | `g_<name>` | `g_sw_sync` |
| Instances | `u_<name>` | `u_reset_sync` |

Board-level ports in `basys3_top.sv` keep the Digilent XDC names (`led`,
`vgaRed`, `RsRx`) so the constraints match the board documentation.

## Rules

- `always_ff` for flops, `always_comb` for logic; no latches.
- Synchronous active-low reset (`rst_ni`) for control state; datapath
  registers are not reset unless a reason is documented.
- Separate control (reset) and datapath (no reset) `always_ff` blocks.
- Every multi-bit crossing goes through an approved CDC structure and is
  listed in `docs/spec/cdc_table.md`.
- No vendor primitives outside `rtl/fpga/` wrappers, so blocks stay portable
  to the ASIC flow.
- Width-explicit constants (`1'b0`, `'0`) and no implicit truncation
  (Verilator `WIDTH` warnings are errors).
- Formal properties live in `formal/<block>/<block>_props.svh` and are
  included under `` `ifdef FORMAL `` only.
