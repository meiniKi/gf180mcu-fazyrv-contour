
import os
import math
import random
import logging
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import Timer, Edge, RisingEdge, FallingEdge, ClockCycles

from contour_defaults import *

TEST_MODULE = "test_sram"
FIRMWARE = '../firmware/test_sram/build/firmware.hex'


@cocotb.parametrize(core=CORES)
async def test_sram(dut, core):
    """PSRAM in QPI mode (pattern and byte/half-word lanes) and on-chip RAM"""
    logger = logging.getLogger(TEST_MODULE)
    logger.setLevel(logging.INFO)
    logger.info("Startup sequence...")
    await start_up(dut, core)
    logger.info("Running the test...")

    # GPO[0] done, GPO[1] PSRAM ok, GPO[2] RAM ok, GPO[3] PSRAM byte/half ok,
    # GPO[5] result valid
    val = await wait_gpio(dut, [0x20 | v for v in range(32)], mask=0x3F,
                          timeout=scale(600000, core))

    assert val == 0x2F, f"GPO = {val}"

if __name__ == "__main__":
    sim_setup(TEST_MODULE, FIRMWARE)
