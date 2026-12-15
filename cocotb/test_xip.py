
import os
import math
import random
import logging
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import Timer, Edge, RisingEdge, FallingEdge, ClockCycles

from contour_defaults import *

TEST_MODULE = "test_xip"
FIRMWARE = '../firmware/test_xip/build/firmware.hex'


@cocotb.parametrize(core=CORES)
async def test_xip(dut, core):
    """Data reads from the flash through the XIP cache"""
    logger = logging.getLogger(TEST_MODULE)
    logger.setLevel(logging.INFO)
    logger.info("Startup sequence...")
    await start_up(dut, core)
    logger.info("Running the test...")

    val = await wait_gpio(dut, [4, 5], timeout=scale(60000, core))

    assert val == 5, f"GPO = {val} (4: mismatch, None: timeout)"

if __name__ == "__main__":
    sim_setup(TEST_MODULE, FIRMWARE)
