# Roadmap

Indicative plan. Each phase ends with its thesis chapter drafted.

| Milestone | Content | Exit criteria |
|-----------|---------|---------------|
| **M0 Repository and flow** | Repo layout, CI (lint, model, sim, formal), Basys 3 constraints, bring-up top, skid buffer | CI green; heartbeat bitstream runs on the board |
| **M1 Specification** | Freeze `docs/spec/system_spec.md`; fixed-point SQNR study in the model | Spec reviewed; word lengths chosen |
| **M2 Infrastructure** | MMCM clocking, reset tree, UART register bridge, scene generator, async FIFO (formal) | Registers readable from PC; scene visible in sim |
| **M3 FFT** | Window, R2²SDF FFT, bit-reversal; IP-core baseline; first DSE sweep (`make dse`) | Bit-exact vs model; 200 MHz closed for the FFT alone |
| **M4 Range-Doppler and CFAR** | Corner turn (single buffer), Doppler FFT, magnitude, 2D CA-CFAR | Full-frame system test passes |
| **M5 Display and sign-off** | VGA heat map, detection stream, HIL test, timing/power sign-off | Live demo on board; sign-off checklists complete |
| **M6 Stretch and thesis** | OS-CFAR, angle estimate, XADC input, one block through OpenLane | Thesis submitted |
