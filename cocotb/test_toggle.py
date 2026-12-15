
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

    val, unk = value_of(dut.gpio)
    assert unk == 0 and val == 0, f"GPIOs not pulled low after reset: {dut.gpio.value}"
    # ... and the chip does not drive them: a strong external 1 wins without X
    dut.gpio_drv.value = 0x3FF
    dut.gpio_drv_en.value = 0x3FF
    await ClockCycles(dut.clk, 2)
    val, unk = value_of(dut.gpio)
    dut.gpio_drv_en.value = 0
    assert unk == 0 and val == 0x3FF, f"GPIOs driven by the chip after reset: {dut.gpio.value}"

    counts = await count_toggles(dut, scale(30000, core))

    logger.info("[RESULT] gpio[0] toggled {}, gpio[9] toggled {} times.".format(counts[0], counts[9]))
    assert counts[0] > 10
    assert counts[9] > 10

if __name__ == "__main__":
    sim_setup(TEST_MODULE, FIRMWARE)
