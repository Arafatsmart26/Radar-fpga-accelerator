# Timing and PPA sign-off

## Checklist (all must hold for sign-off)

- [ ] `report_timing_summary`: WNS >= 0, WHS >= 0, no failing endpoints
- [ ] No unconstrained paths (`-report_unconstrained`)
- [ ] `report_cdc`: every crossing matches `docs/spec/cdc_table.md`, no unsafe paths
- [ ] `report_methodology`: no critical warnings, each warning explained
- [ ] `report_power` with SAIF activity from a realistic simulation
- [ ] Resource use within the budget in `docs/spec/system_spec.md`

## Results per milestone

| Milestone | Top | Clock | WNS (ns) | WHS (ns) | LUT | FF | DSP | BRAM | Power (W) |
|-----------|-----|-------|----------|----------|-----|----|-----|------|-----------|
| M0 | `basys3_top` bring-up | 100 MHz | | | | | | | |

## Timing log

One row per failing path you fixed. Five well-explained entries make a
strong thesis section and a strong interview answer.

| # | Path (from -> to) | Slack before | Root cause | Fix | Slack after |
|---|-------------------|--------------|------------|-----|-------------|
| | | | | | |

Typical fixes, in order of cost: fully register DSP48E1 (A/B/M/P) and BRAM
outputs; rebalance pipeline stages; limit fanout on enables and resets;
enable retiming; floorplan with Pblocks.
