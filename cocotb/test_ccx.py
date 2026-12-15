
import os
import math
import logging

import cocotb
from cocotb.triggers import Timer, RisingEdge, ClockCycles

from contour_defaults import *

TEST_MODULE = "test_ccx"
FIRMWARE = '../firmware/test_ccx/build/firmware.hex'


@cocotb.test()
async def test_ccx(dut):
    """Custom instructions of i_frv_4ccx with the coprocessor in the testbench"""
    logger = logging.getLogger(TEST_MODULE)
    logger.setLevel(logging.INFO)
    core = "4ccx"
    await start_up(dut, core)

    reqs = 0
    async def req_mon():
        nonlocal reqs
        while True:
            await RisingEdge(dut.clk)
            if str(dut.ccx4_req.value) == "1":
                reqs += 1
    cocotb.start_soon(req_mon())

    # GPO[0] done, GPO[4:1]: xor, and, or, add ok
    val = await wait_gpio(dut, [v for v in range(32) if v & 1], mask=0x1F,
                          timeout=scale(100000, core))
    logger.info(f"gpio = {gpio(dut):#05x}, {reqs} requests")
    assert val == 0x1F, f"GPO = {val}"
    assert reqs == 5, f"{reqs} CCX requests (expected 5)"


if __name__ == "__main__":
    sim_setup(TEST_MODULE, FIRMWARE)
