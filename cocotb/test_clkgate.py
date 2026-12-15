
import os
import math
import logging

import cocotb
from cocotb.triggers import Timer, RisingEdge, ClockCycles

from contour_defaults import *

TEST_MODULE = "test_clkgate"
FIRMWARE = '../firmware/test_toggle/build/firmware.hex'


@cocotb.test()
async def test_clkgate(dut):
    """Switch cores on and off without reset (toggle firmware)."""
    logger = logging.getLogger(TEST_MODULE)
    logger.setLevel(logging.INFO)
    await start_up(dut, "1")

    # frv_1 runs
    counts = await count_toggles(dut, scale(15000, "1"))
    logger.info(f"frv_1 on: {counts[0]} toggles")
    assert counts[0] > 10

    # frv_1 off: its clock stops after the pending bus transfer
    dut.en_frv1.value = 0
    await ClockCycles(dut.clk, 200)
    counts = await count_toggles(dut, 3000)
    logger.info(f"all off: {counts[0]} toggles")
    assert counts[0] == 0

    # frv_8 on: was gated since reset and starts at its boot address
    dut.en_frv8.value = 1
    counts = await count_toggles(dut, scale(15000, "8"))
    logger.info(f"frv_8 on: {counts[0]} toggles")
    assert counts[0] > 10

    # frv_1 on again: resumes where it stopped, both share the bus
    dut.en_frv1.value = 1
    dut.en_frv8.value = 0
    await ClockCycles(dut.clk, 200)
    counts = await count_toggles(dut, 3000)
    logger.info(f"frv_1 resumed: {counts[0]} toggles")
    assert counts[0] > 10
    dut.en_frv8.value = 1
    counts = await count_toggles(dut, 3000)
    logger.info(f"frv_1 + frv_8: {counts[0]} toggles")
    assert counts[0] > 10

    # remaining cores on, then everything off
    dut.en_frv4ccx.value = 1
    dut.en_frv1csr.value = 1
    counts = await count_toggles(dut, scale(15000, "1"))
    logger.info(f"all on: {counts[0]} toggles")
    assert counts[0] > 10

    for c in CORES:
        getattr(dut, f"en_frv{c}").value = 0
    await ClockCycles(dut.clk, 200)
    counts = await count_toggles(dut, 3000)
    logger.info(f"all off: {counts[0]} toggles")
    assert counts[0] == 0


if __name__ == "__main__":
    sim_setup(TEST_MODULE, FIRMWARE)
