# Microarchitecture specs

Write one page per block **before** writing its RTL, using the template
below. Keep it updated when the RTL changes; reviewers compare the two.

| Block | Spec | RTL | Testbench | Formal | Status |
|-------|------|-----|-----------|--------|--------|
| AXI4-Stream skid buffer | [axis_skid_buffer.md](axis_skid_buffer.md) | `rtl/common/axis_skid_buffer.sv` | `tb/blocks/axis_skid_buffer` | `formal/axis_skid_buffer` | done |
| Two-flop synchronizer | inline header | `rtl/common/sync_2ff.sv` | | | done |
| Reset bridge | inline header | `rtl/common/reset_sync.sv` | | | done |
| Clock generator (MMCM) | | | | | M2 |
| Scene generator | | | | | M2 |
| Window | | | | | M3 |
| R2²SDF FFT | | | | | M3 |
| Bit-reversal reorder | | | | | M3 |
| Corner turn | | | | | M4 |
| Magnitude and integration | | | | | M4 |
| 2D CA-CFAR | | | | | M4 |
| VGA display | | | | | M5 |
| UART bridge and registers | | | | | M2 |

## Template

```markdown
# <block name>

## Function
One paragraph: what it does and where it sits in the chain.

## Interface
| Port | Dir | Width | Description |

## Parameters
| Name | Default | Range | Description |

## Pipeline and latency
Stage diagram; latency in cycles; throughput (beats/clock); behaviour under
backpressure.

## Storage
Memories and their mapping (BRAM / LUTRAM / SRL), sizes.

## Arithmetic
Word lengths at each stage, rounding, saturation, link to the model function.

## Corner cases
Reset mid-frame, overflow, back-to-back frames, parameter limits.

## Verification
Test list, coverage points, formal properties.

## Resource and timing estimate
Expected LUT/FF/DSP/BRAM and critical path, updated with measured numbers.
```
