# System specification

Status: **draft, to be frozen at milestone M1.** Every number here is a
contract: the sign-off reports in `docs/signoff/` must show measured values
against these targets.

## 1. Purpose

A streaming FMCW radar receive chain on a Digilent Basys 3 (AMD Artix-7
XC7A35T-1CPG236C). It turns beat-signal samples into a live range-Doppler map
and a CFAR detection list, shown on a VGA monitor and streamed over USB-UART.

The board has no processor, no external RAM and only a USB-UART link to the
PC, so the whole system is RTL: an on-chip radar scene generator feeds the
chain at full clock rate.

## 2. Functional requirements

| ID | Requirement | Baseline | Stretch |
|----|-------------|----------|---------|
| F1 | Receive channels | 2 | 4 |
| F2 | Samples per chirp | 256 real, 12-bit | 512 |
| F3 | Range bins kept | 128 (positive half of real FFT) | 256 |
| F4 | Chirps per frame (Doppler FFT size) | 64 | 128 |
| F5 | Detector | 2D CA-CFAR | OS-CFAR plus 2-channel angle estimate |
| F6 | Display | VGA range-Doppler heat map with detections, >= 30 fps | 60 fps |
| F7 | Host link | Detection list and register access over USB-UART | |
| F8 | Inputs | On-chip scene generator; frames loaded over UART | XADC live IF input |

## 3. Performance requirements

| ID | Requirement | Baseline | Stretch |
|----|-------------|----------|---------|
| P1 | Datapath clock | 200 MHz from MMCM | 250 MHz |
| P2 | Throughput | 1 sample per clock, no stalls | 2 samples per clock |
| P3 | Timing | Positive WNS/WHS, no unconstrained paths, clean CDC report | |
| P4 | End-to-end SQNR vs float model | >= 60 dB | |

## 4. Resource budget (XC7A35T)

Fill "Measured" from `build/vivado/reports/utilization.rpt` after each milestone.

| Resource | Available | Budget | Measured |
|----------|-----------|--------|----------|
| LUTs | 20,800 | 70 % | |
| Flip-flops | 41,600 | 50 % | |
| DSP48E1 | 90 | 60 % | |
| BRAM (36 Kb) | 50 | 75 % | |

The corner-turn memory sets the frame size:
2 ch x 128 range bins x 64 chirps x 32-bit complex = 524 Kbit (29 % of BRAM).
Double-buffered it would be 58 %, so an in-place transpose that needs one
buffer is a headline optimisation.

## 5. Processing chain

```mermaid
flowchart LR
  SG[Scene generator<br/>DDS + LFSR noise] --> W[Window<br/>Hann ROM, 1 DSP]
  UL[UART frame loader] -.-> W
  W --> RF[Range FFT<br/>R2²SDF, N=256]
  RF --> BR[Bit-reverse<br/>reorder]
  BR --> CT[Corner turn<br/>in-place BRAM]
  CT --> DF[Doppler FFT<br/>R2²SDF, N=64]
  DF --> MG[Magnitude²<br/>sum over RX]
  MG --> CF[2D CA-CFAR]
  MG --> VGA[VGA heat map<br/>25 MHz]
  CF --> VGA
  CF --> UART[UART detection<br/>stream]
  REG[UART register bridge] -.-> SG & W & CF
```

All blocks use AXI4-Stream style valid/ready handshakes with a skid buffer at
each block boundary, so they can be verified alone and swapped for variants
during design-space exploration.

## 6. Clocks and resets

| Domain | Frequency | Source | Used by |
|--------|-----------|--------|---------|
| `clk_board` | 100 MHz | W5 oscillator | MMCM input, control, UART |
| `clk_dsp` | 200 MHz | MMCM | Whole processing chain |
| `clk_pix` | 25 MHz | MMCM | VGA timing and frame buffer read |

* Reset: asynchronous assert, synchronous de-assert per domain
  (`rtl/common/reset_sync.sv`), released only after MMCM lock.
* Datapath registers are left un-reset where it saves routing; control
  (valid, state, counters) is always reset.
* Every crossing is listed in [cdc_table.md](cdc_table.md).

## 7. Interfaces

| Interface | Pins | Notes |
|-----------|------|-------|
| VGA | 12-bit RGB, Hsync, Vsync | 640x480 @ 60 Hz |
| USB-UART | RsRx B18, RsTx A18 | Target 2-3 Mbaud, 8N1 |
| Switches | sw[15:0] | Scene select, display mode |
| LEDs | led[15:0] | Status, heartbeat |
| Seven-segment | seg, dp, an | Frame rate or target count |
| XADC (stretch) | JXADC Pmod | Live IF input, up to 1 MSPS |

## 8. Open questions (resolve by M1)

- Block floating point or fixed scaling per FFT stage? Decide from the SQNR study.
- UART baud rate the Basys 3 FTDI bridge sustains reliably.
- Detection list format and maximum detections per frame.
