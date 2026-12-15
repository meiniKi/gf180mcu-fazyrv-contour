import os
import math
import logging

import cocotb
from cocotb.triggers import Timer, RisingEdge, ClockCycles

from contour_defaults import *

TEST_MODULE = "test_exec"
FIRMWARE = '../firmware/test_exec/build/firmware.hex'

SINGLE_BITS = {
    0: "routine in flash",
    1: "on-chip RAM",
    2: "PSRAM (SPI), buffer in RAM",
    3: "PSRAM (SPI), buffer in PSRAM",
    4: "PSRAM (QPI), buffer in PSRAM",
}


async def start_mode(dut, core, all_cores):
    """Start up with gpio[9] selecting the firmware mode."""
    await start_up(dut, core, from_reset=False)
    dut.gpio_drv.value = (1 << 9) if all_cores else 0
    dut.gpio_drv_en.value = 1 << 9
    await reset(dut.rst_n)


@cocotb.parametrize(core=CORES)
async def test_exec(dut, core):
    """Code execution from on-chip RAM and PSRAM (SPI and QPI)"""
    logger = logging.getLogger(TEST_MODULE)
    logger.setLevel(logging.INFO)
    await start_mode(dut, core, all_cores=False)

    # GPO[6] done, GPO[4:0] one bit per case
    val = await wait_gpio(dut, [0x40 | v for v in range(32)], mask=0x7F,
                          timeout=scale(2000000, core))
    assert val is not None, f"timeout, gpio = {gpio(dut):#05x}"
    for b, name in SINGLE_BITS.items():
        logger.info(f"{name}: {'ok' if val >> b & 1 else 'FAIL'}")
    assert val == 0x5F, f"GPO = {val:#04x}"


@cocotb.test()
async def test_exec_all(dut):
    """All four cores execute from on-chip RAM at the same time"""
    logger = logging.getLogger(TEST_MODULE)
    logger.setLevel(logging.INFO)
    await start_mode(dut, "1", all_cores=True)

    # frv_1 clears the mailboxes, then the other cores are started
    val = await wait_gpio(dut, 0x80, mask=0xFF, timeout=1000000)
    assert val == 0x80, f"frv_1 not ready, gpio = {gpio(dut):#05x}"
    for c in CORES[1:]:
        getattr(dut, f"en_frv{c}").value = 1
    logger.info("all cores enabled")

    # GPO[6] done, GPO[3:0] one bit per core
    val = await wait_gpio(dut, [0x40 | v for v in range(16)], mask=0xFF,
                          timeout=3000000)
    assert val is not None, f"timeout, gpio = {gpio(dut):#05x}"
    for i, c in enumerate(CORES):
        logger.info(f"frv_{c}: {'ok' if val >> i & 1 else 'FAIL'}")
    assert val == 0x4F, f"GPO = {val:#04x}"


if __name__ == "__main__":
    sim_setup(TEST_MODULE, FIRMWARE)
