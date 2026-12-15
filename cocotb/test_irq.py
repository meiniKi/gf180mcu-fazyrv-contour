
import os
import math
import logging

import cocotb
from cocotb.triggers import Timer, RisingEdge, ClockCycles

from contour_defaults import *

TEST_MODULE = "test_irq"
FIRMWARE = '../firmware/test_irq/build/firmware.hex'


@cocotb.test()
async def test_irq(dut):
    """Edge-triggered interrupt of i_frv_1csr: ext pin and UART source, W1C flag"""
    logger = logging.getLogger(TEST_MODULE)
    logger.setLevel(logging.INFO)
    core = "1csr"
    await start_up(dut, core)

    trap_cnt = 0
    async def trap_mon():
        nonlocal trap_cnt
        while True:
            await RisingEdge(dut.trap)
            trap_cnt += 1
    cocotb.start_soon(trap_mon())

    # GPO[8]: interrupts enabled
    val = await wait_gpio(dut, 0x100, mask=0x100, timeout=scale(200000, core))
    assert val == 0x100, "firmware did not get ready"

    for k in range(1, 4):
        await ClockCycles(dut.clk, 200)
        dut.ext_int.value = 1
        if k < 3:
            # short pulse
            await ClockCycles(dut.clk, 50)
            dut.ext_int.value = 0
            val = await wait_gpio(dut, k, mask=0xF, timeout=scale(100000, core))
            assert val == k, f"ISR count after pulse {k}: {gpio(dut, 0xF)}"
        else:
            # level stays high: must count once
            val = await wait_gpio(dut, k, mask=0xF, timeout=scale(100000, core))
            assert val == k, f"ISR count after pulse {k}: {gpio(dut, 0xF)}"
            await ClockCycles(dut.clk, 20000)
            assert gpio(dut, 0xF) == k, "a held level triggered again"
            dut.ext_int.value = 0
        logger.info(f"pulse {k}: ISR count {k}")

    # 4th interrupt from the UART (TX empty), then GPO[9] = done
    val = await wait_gpio(dut, 0x200, mask=0x200, timeout=scale(200000, core))
    assert val == 0x200, f"not done, gpio = {gpio(dut):#05x}"

    g = gpio(dut)
    logger.info(f"gpio = {g:#05x}, trap pulses = {trap_cnt}")
    assert (g & 0xF) == 4, "expected 4 ISR entries"
    assert g & (1 << 4), "UART source not seen"
    assert g & (1 << 6), "pending flag not seen in ISR"
    assert g & (1 << 7), "ext source not seen during the held pulse"
    assert trap_cnt == 4, f"trap pin pulsed {trap_cnt} times"


if __name__ == "__main__":
    sim_setup(TEST_MODULE, FIRMWARE)
