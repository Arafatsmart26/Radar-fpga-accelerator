# Radar range-Doppler accelerator on FPGA

[![CI](https://github.com/Arafatsmart26/Radar-fpga-accelerator/actions/workflows/ci.yml/badge.svg)](https://github.com/Arafatsmart26/Radar-fpga-accelerator/actions/workflows/ci.yml)

A streaming FMCW radar receive chain in hand-written SystemVerilog for the
**Digilent Basys 3 (AMD Artix-7 XC7A35T)**. It turns radar beat-signal
samples into a live **range-Doppler map** and a **CFAR detection list**, shown
on a VGA monitor in real time, at one sample per clock and 200 MHz.

The focus is engineering rather than the algorithm: a written spec before
RTL, pipelined and parameterized microarchitecture, industry-style
verification (golden model, cocotb scoreboards, formal proofs, CI), and
documented timing closure and resource optimisation under a hard budget of
90 DSP slices and 1.8 Mbit of block RAM.

## Architecture

```mermaid
flowchart LR
  SG[Scene generator] --> W[Window] --> RF[Range FFT<br/>R2²SDF] --> CT[Corner turn<br/>in-place BRAM]
  CT --> DF[Doppler FFT] --> MG["|X|² Σ RX"] --> CF[2D CA-CFAR]
  MG --> VGA[VGA heat map]
  CF --> VGA
  CF --> UART[UART detections]
```

| Target | Baseline | Stretch |
|--------|----------|---------|
| RX channels | 2 | 4 |
| Range bins x chirps | 128 x 64 | 256 x 128 |
| Datapath clock | 200 MHz | 250 MHz |
| Throughput | 1 sample/clock, no stalls | 2 samples/clock |
| Detector | 2D CA-CFAR | OS-CFAR + angle |
| Display | VGA, >= 30 fps | 60 fps |

Full requirements and resource budget: [docs/spec/system_spec.md](docs/spec/system_spec.md).

## Repository layout

```
rtl/         Synthesizable SystemVerilog (pkg/, common/, top/) + filelist.f
tb/          cocotb testbenches: lib/ (drivers, monitors, scoreboard), blocks/
model/       Python golden model: scene, range-Doppler, CFAR, fixed point
formal/      SymbiYosys proofs, one directory per block
syn/         Vivado non-project Tcl flow and Basys 3 constraints (XDC)
sw/          PC tools over USB-UART (register access, viewer, HIL)
docs/        Spec, microarchitecture, CDC table, sign-off reports, roadmap
scripts/     Toolchain installer and helpers
```

## Quick start

Open-source flow (Linux or WSL2, Ubuntu 24.04):

```bash
scripts/install_tools.sh all          # Verilator 5.040, Verible, Yosys/SBY, Python deps
export PATH="$HOME/.local/eda/bin:$PATH"

make lint      # Verible style lint + Verilator -Wall
make model     # golden-model unit tests
make sim       # cocotb testbenches on Verilator (WAVES=1 to dump traces)
make formal    # SymbiYosys proofs
make test      # all of the above, same as CI
```

FPGA flow (AMD Vivado, free edition covers the XC7A35T):

```bash
make bit       # synth, place, route, bitstream + timing/util/CDC/power reports
make program   # program the Basys 3 over USB-JTAG
```

Reports land in `build/vivado/reports/`; the build fails if timing is not met.

## Status

| Milestone | State |
|-----------|-------|
| M0 Repository, CI, constraints, bring-up top, skid buffer (sim + formal) | in progress |
| M1 Specification freeze and fixed-point study | planned |
| M2 Clocking, UART register bridge, scene generator | planned |
| M3 R2²SDF FFT + DSE sweep | planned |
| M4 Corner turn, Doppler FFT, CFAR | planned |
| M5 VGA display, HIL test, timing and power sign-off | planned |

See [docs/roadmap.md](docs/roadmap.md) for exit criteria and
[docs/signoff/verification_plan.md](docs/signoff/verification_plan.md) for
the live test plan.

## Toolchain

| Purpose | Tool |
|---------|------|
| RTL | SystemVerilog (synthesizable subset) |
| Synthesis, P&R, timing, power | AMD Vivado (non-project Tcl) |
| Simulation | Verilator |
| Testbench | cocotb (Python), UVM-style components |
| Formal | SymbiYosys (Yosys + SMT) |
| Lint | Verible, Verilator `--lint-only -Wall` |
| Golden model | Python, NumPy |
| CI | GitHub Actions |

## License

[MIT](LICENSE)
