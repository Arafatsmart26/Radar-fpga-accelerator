# Verification plan and sign-off

The goal is a sign-off report that says what was verified, how, and with
what coverage. Update the **Status** column as features close.

## Strategy

1. **Golden model** (`model/`): float reference plus bit-accurate fixed-point
   model. Every RTL output is compared sample for sample.
2. **Block-level cocotb testbenches** (`tb/blocks/`) on Verilator, UVM style:
   driver, monitor, scoreboard (`tb/lib/`).
3. **Protocol stress**: random valid gaps and ready stalls in every test;
   AXI4-Stream hold-rule checks in the sink monitor.
4. **Functional coverage**: cocotb-coverage covergroups on FFT size,
   scaling mode, CFAR parameters, stall patterns, overflow events.
5. **Formal** (`formal/`): SymbiYosys on control-heavy blocks (skid buffer,
   async FIFO, register file, CFAR window counters).
6. **System test**: full frames with known targets; detection positions and
   false-alarm rate checked.
7. **Hardware-in-the-loop**: same vectors loaded over UART, processed at full
   rate, read back and compared by a Python script.
8. **CI**: lint, model tests, simulation and formal on every push and PR.

## Test plan

| ID | Block | Feature | Method | Status |
|----|-------|---------|--------|--------|
| V1 | skid buffer | 1 beat/clock with no stalls | cocotb `full_throughput` | pass |
| V2 | skid buffer | No loss, duplication, reorder under random stalls | cocotb `random_backpressure` | pass |
| V3 | skid buffer | Same, all reachable states (unbounded) | SymbiYosys prove | pass |
| V4 | skid buffer | AXI4-Stream output stability | SymbiYosys prove + cocotb monitor | pass |
| V5 | skid buffer | Clean recovery from reset while full | cocotb `reset_mid_stream` | pass |
| V6 | model | Python params match `radar_pkg.sv` | pytest | pass |
| V7 | model | Targets detected at the right range/Doppler cells | pytest | pass |
| V8 | FFT | Impulse, single tone on every bin, full-scale, noise | cocotb vs model | planned |
| V9 | FFT | Bit-exact vs fixed-point model | cocotb vs model | planned |
| V10 | corner turn | Transpose correctness, back-to-back frames | cocotb + formal addressing | planned |
| V11 | CFAR | Detection mask matches model | cocotb vs model | planned |
| V12 | system | Full frame, known targets, false-alarm rate | cocotb | planned |
| V13 | system | Hardware-in-the-loop on Basys 3 | Python over UART | planned |

## Bug log

Record real bugs the testbench or proof caught. These are the most
convincing material for a DV interview.

| # | Date | Block | Found by | Symptom | Root cause | Fix |
|---|------|-------|----------|---------|------------|-----|
| | | | | | | |
