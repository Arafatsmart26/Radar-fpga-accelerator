"""Block-level testbench for rtl/common/axis_skid_buffer.sv.

Tests
-----
full_throughput      sink never stalls: one beat per clock, latency 1.
random_backpressure  random valid gaps and ready stalls, scoreboard check.
reset_mid_stream     reset while full, then traffic resumes cleanly.

Run with ``make sim`` (pytest + cocotb runner on Verilator).
"""

from __future__ import annotations

import os
import random
import sys
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, RisingEdge

TB_DIR = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(TB_DIR))

from lib.axis import AxisSink, AxisSource, Scoreboard  # noqa: E402

REPO = TB_DIR.parent
SEED = int(os.environ.get("TB_SEED", "1234"))


async def setup(dut, idle_prob=0.0, stall_prob=0.0, seed=SEED,
                start_clock=True):
    """Start the clock (once per test), build the agents and apply reset."""
    rng = random.Random(seed)
    if start_clock:
        cocotb.start_soon(Clock(dut.clk_i, 5, unit="ns").start())  # 200 MHz
    src = AxisSource(dut, "s", dut.clk_i, idle_prob, rng)
    sink = AxisSink(dut, "m", dut.clk_i, stall_prob, rng)
    dut.rst_ni.value = 0
    await ClockCycles(dut.clk_i, 3)
    dut.rst_ni.value = 1
    await RisingEdge(dut.clk_i)
    return rng, src, sink


def width(dut) -> int:
    return len(dut.s_data_i)


@cocotb.test()
async def full_throughput(dut):
    """With no stalls the buffer must pass one beat per clock."""
    _, src, sink = await setup(dut)
    cocotb.start_soon(sink.run())
    beats = [(i * 37) % (1 << width(dut)) for i in range(256)]

    start = cocotb.utils.get_sim_time("ns")
    await src.send(beats)
    cycles = (cocotb.utils.get_sim_time("ns") - start) / 5
    await ClockCycles(dut.clk_i, 4)

    assert sink.received == beats
    assert cycles == len(beats), f"took {cycles} cycles for {len(beats)} beats"
    assert sink.protocol_errors == 0


@cocotb.test()
async def random_backpressure(dut):
    """Random valid gaps and ready stalls; nothing lost, duplicated, reordered."""
    profiles = [(0.0, 0.5), (0.5, 0.0), (0.3, 0.3), (0.1, 0.9)]
    for n, (idle, stall) in enumerate(profiles):
        dut._log.info("idle_prob=%.1f stall_prob=%.1f", idle, stall)
        rng, src, sink = await setup(dut, idle, stall, seed=SEED + n,
                                     start_clock=(n == 0))
        sink_task = cocotb.start_soon(sink.run())
        sb = Scoreboard()
        beats = [rng.getrandbits(width(dut)) for _ in range(2000)]
        sb.push_expected(beats)
        await src.send(beats)
        while len(sink.received) < len(beats):
            await RisingEdge(dut.clk_i)
        sink_task.cancel()
        sb.check(sink.received)
        assert not sb.mismatches, sb.mismatches[:5]
        assert sb.matched == len(beats)
        assert sink.protocol_errors == 0


@cocotb.test()
async def reset_mid_stream(dut):
    """Reset while both slots are full; buffer must come back empty."""
    _, src, sink = await setup(dut)
    dut.m_ready_i.value = 0
    dut.s_valid_i.value = 1
    dut.s_data_i.value = 0x5A
    await ClockCycles(dut.clk_i, 4)
    assert int(dut.s_ready_o.value) == 0, "buffer should be full"
    dut.rst_ni.value = 0
    dut.s_valid_i.value = 0
    await RisingEdge(dut.clk_i)
    dut.rst_ni.value = 1
    await RisingEdge(dut.clk_i)
    assert int(dut.m_valid_o.value) == 0
    assert int(dut.s_ready_o.value) == 1


# -----------------------------------------------------------------------------
# pytest entry point: builds the DUT with Verilator and runs the tests above.
# -----------------------------------------------------------------------------
def _run(data_width: int):
    from cocotb_tools.runner import get_runner

    sim = os.environ.get("SIM", "verilator")
    build_dir = REPO / "build" / "sim" / f"axis_skid_buffer_w{data_width}"
    runner = get_runner(sim)
    runner.build(
        sources=[REPO / "rtl/common/axis_skid_buffer.sv"],
        hdl_toplevel="axis_skid_buffer",
        parameters={"DataWidth": data_width},
        build_dir=build_dir,
        waves=bool(int(os.environ.get("WAVES", "0"))),
        always=True,
    )
    runner.test(
        hdl_toplevel="axis_skid_buffer",
        test_module="test_axis_skid_buffer",
        test_dir=Path(__file__).parent,
        build_dir=build_dir,
        waves=bool(int(os.environ.get("WAVES", "0"))),
    )


import pytest  # noqa: E402


@pytest.mark.parametrize("data_width", [8, 32])
def test_axis_skid_buffer(data_width):
    _run(data_width)
