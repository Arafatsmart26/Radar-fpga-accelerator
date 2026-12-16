"""AXI4-Stream style driver, sink and scoreboard for cocotb testbenches.

Signals are found by prefix, e.g. prefix "s" uses s_data_i, s_valid_i and
s_ready_o (the RTL naming convention in docs/guides/coding_style.md).
"""

from __future__ import annotations

import random
from collections import deque

from cocotb.handle import HierarchyObject
from cocotb.triggers import ReadOnly, RisingEdge


class AxisSource:
    """Drives beats into a DUT slave port with optional random valid gaps."""

    def __init__(self, dut: HierarchyObject, prefix: str, clk, idle_prob=0.0,
                 rng: random.Random | None = None):
        self.data = getattr(dut, f"{prefix}_data_i")
        self.valid = getattr(dut, f"{prefix}_valid_i")
        self.ready = getattr(dut, f"{prefix}_ready_o")
        self.clk = clk
        self.idle_prob = idle_prob
        self.rng = rng or random.Random()
        self.sent = 0
        self.valid.value = 0

    async def send(self, beats):
        for beat in beats:
            while self.rng.random() < self.idle_prob:
                self.valid.value = 0
                await RisingEdge(self.clk)
            self.data.value = beat
            self.valid.value = 1
            # Hold valid and data until the beat is accepted (AXI rule).
            while True:
                await RisingEdge(self.clk)
                if int(self.ready.value):
                    break
            self.sent += 1
        self.valid.value = 0


class AxisSink:
    """Accepts beats from a DUT master port with optional random stalls.

    Also checks the AXI4-Stream rule that valid and data hold while stalled.
    """

    def __init__(self, dut: HierarchyObject, prefix: str, clk, stall_prob=0.0,
                 rng: random.Random | None = None):
        self.data = getattr(dut, f"{prefix}_data_o")
        self.valid = getattr(dut, f"{prefix}_valid_o")
        self.ready = getattr(dut, f"{prefix}_ready_i")
        self.clk = clk
        self.stall_prob = stall_prob
        self.rng = rng or random.Random()
        self.received: list[int] = []
        self.protocol_errors = 0
        self.ready.value = 0

    async def run(self):
        held = None  # (data) of a beat that was valid but not accepted
        while True:
            self.ready.value = 0 if self.rng.random() < self.stall_prob else 1
            await ReadOnly()
            valid = int(self.valid.value)
            ready = int(self.ready.value)
            data = int(self.data.value) if valid else None
            if held is not None and (not valid or data != held):
                self.protocol_errors += 1
            if valid and ready:
                self.received.append(data)
                held = None
            elif valid:
                held = data
            await RisingEdge(self.clk)


class Scoreboard:
    """In-order scoreboard comparing expected and observed beats."""

    def __init__(self):
        self.expected: deque[int] = deque()
        self.mismatches: list[tuple[int, int, int]] = []
        self.matched = 0

    def push_expected(self, beats):
        self.expected.extend(beats)

    def check(self, observed: list[int]):
        for idx, got in enumerate(observed):
            if not self.expected:
                self.mismatches.append((idx, -1, got))
                continue
            exp = self.expected.popleft()
            if exp != got:
                self.mismatches.append((idx, exp, got))
            else:
                self.matched += 1
