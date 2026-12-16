# AXI4-Stream skid buffer

## Function
A two-entry register slice placed at every block boundary. It registers the
forward path (data, valid) **and** the backward path (ready), so no
combinational path runs through a block from `m_ready_i` to `s_ready_o`. This
is what lets independent blocks be chained without long timing paths.

## Interface
| Port | Dir | Width | Description |
|------|-----|-------|-------------|
| `clk_i` | in | 1 | Clock |
| `rst_ni` | in | 1 | Synchronous active-low reset |
| `s_data_i` | in | `DataWidth` | Upstream data |
| `s_valid_i` | in | 1 | Upstream valid |
| `s_ready_o` | out | 1 | Upstream ready (registered) |
| `m_data_o` | out | `DataWidth` | Downstream data (registered) |
| `m_valid_o` | out | 1 | Downstream valid (registered) |
| `m_ready_i` | in | 1 | Downstream ready |

## Parameters
| Name | Default | Description |
|------|---------|-------------|
| `DataWidth` | 32 | Payload width in bits |

## Pipeline and latency
- Latency: 1 cycle.
- Throughput: 1 beat per clock when `m_ready_i` stays high.
- Under backpressure: the output register holds its beat; one more beat
  is parked in the skid register; `s_ready_o` drops only when both are full.

```
            out_load = !out_valid | m_ready
s_data ─┬──────────────────────► mux ─► out_q ─► m_data
        └─► skid_q (when !out_load && s_fire) ─┘
s_ready = !skid_valid
```

## Storage
2 x `DataWidth` flip-flops plus 2 valid flags. Data registers have no reset.

## Verification
- cocotb (`tb/blocks/axis_skid_buffer`): full-throughput check (exactly N
  cycles for N beats), 4 random valid-gap / ready-stall profiles x 2000
  beats with an in-order scoreboard and AXI hold-rule monitor, reset while
  full. Runs for `DataWidth` 8 and 32.
- Formal (`formal/axis_skid_buffer`): unbounded proof (k-induction) of no
  loss, duplication or reordering, occupancy <= 2, no bubbles, full
  throughput, and AXI4-Stream output stability. Cover traces reach the full
  state and back-to-back streaming.
- Mutation check: replacing the skid mux with a direct path is caught by
  both the testbench and the proof.

## Resource and timing estimate
About `2*DataWidth + 2` FFs and `DataWidth` LUTs (mux). Critical path is one
LUT level; not expected to limit Fmax.
