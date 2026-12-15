
import os
import math
import logging

import cocotb
from cocotb.triggers import Timer, RisingEdge, ClockCycles

from contour_defaults import *

TEST_MODULE = "test_gpio"
FIRMWARE = '../firmware/test_gpio/build/firmware.hex'


@cocotb.parametrize(core=CORES)
async def test_gpio(dut, core):
    """gpio[9:8] inputs with pull-ups are mirrored to gpio[1:0]; gpio[4] alive"""
    logger = logging.getLogger(TEST_MODULE)
    logger.setLevel(logging.INFO)
    logger.info("Startup sequence...")
    await start_up(dut, core)
    logger.info("Running the test...")

    # released inputs: pull-ups -> 0b11
    val = await wait_gpio(dut, 0x13, mask=0x13, timeout=scale(60000, core))
    assert val == 0x13, f"pull-ups: gpio = {gpio(dut):#05x}"

    for drv in [0b01, 0b10, 0b00]:
        dut.gpio_drv.value = drv << 8
        dut.gpio_drv_en.value = 0x300
        val = await wait_gpio(dut, 0x10 | drv, mask=0x13, timeout=scale(20000, core))
        assert val == 0x10 | drv, f"drive {drv:02b}: gpio = {gpio(dut):#05x}"

    # release again
    dut.gpio_drv_en.value = 0
    val = await wait_gpio(dut, 0x13, mask=0x13, timeout=scale(20000, core))
    assert val == 0x13, f"pull-ups: gpio = {gpio(dut):#05x}"


if __name__ == "__main__":
    sim_setup(TEST_MODULE, FIRMWARE)
