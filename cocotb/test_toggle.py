
import os
import math
import random
import logging
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import Timer, Edge, RisingEdge, FallingEdge, ClockCycles

from contour_defaults import *

TEST_MODULE = "test_toggle"
FIRMWARE = '../firmware/test_toggle/build/firmware.hex'


@cocotb.parametrize(core=CORES)
async def test_toggle(dut, core):
    logger = logging.getLogger(TEST_MODULE)
    logger.setLevel(logging.INFO)
    logger.info("Startup sequence...")
    await start_up(dut, core)
    logger.info("Running the test...")

    # GPIOs are inputs after reset
    gpio_val = str(dut.gpio.value)
    assert all(bit in "zZ" for bit in gpio_val), f"GPIOs driven after reset: {gpio_val}"

    counts = await count_toggles(dut, scale(15000, core))

    logger.info("[RESULT] gpio[0] toggled {}, gpio[9] toggled {} times.".format(counts[0], counts[9]))
    assert counts[0] > 10
    assert counts[9] > 10

if __name__ == "__main__":
    sim_setup(TEST_MODULE, FIRMWARE)
