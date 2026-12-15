import logging

import cocotb
from cocotb.triggers import RisingEdge, ClockCycles

from contour_defaults import *

TEST_MODULE = "test_time"
FIRMWARE = '../firmware/test_time/build/firmware.hex'

DIV = 3000                  # TIME_DIV in firmware/test_time
PRESET = 0x1_FFFF_C000      # 16384 cycles before a carry from LO to HI


def soc(dut):
    return dut.i_chip_top.i_chip_core.i_contour_soc if FULL_CHIP else dut.i_contour_soc


@cocotb.parametrize(core=CORES)
async def test_time(dut, core):
    """64-bit counter (LO/HI read, carry) and the divider tick (flags, period)"""
    logger = logging.getLogger(TEST_MODULE)
    logger.setLevel(logging.INFO)
    await start_up(dut, core)

    if gl:
        # The counter has no reset and is X in the netlist: skip the value checks
        dut.gpio_drv.value = 0x200
        dut.gpio_drv_en.value = 0x300
    else:
        dut.gpio_drv.value = 0x000
        dut.gpio_drv_en.value = 0x300
        val = await wait_gpio(dut, [0x20], mask=0xA0, timeout=scale(60000, core))
        assert val == 0x20, f"counter check failed: gpio = {gpio(dut):#05x}"
        soc(dut).time_r.value = PRESET
        await ClockCycles(dut.clk, 2)
        dut.gpio_drv.value = 0x100
        logger.info(f"Counter preset to {PRESET:#x}")

    val = await wait_gpio(dut, [0x10, 0x80], mask=0x90, timeout=scale(120000, core))
    assert val is not None, f"timeout: gpio = {gpio(dut):#05x}"
    assert val == 0x10, f"firmware error {(gpio(dut) >> 1) & 7}"

    if not gl:
        # exact period of the tick pulse
        ticks = []
        cycle = 0
        while len(ticks) < 3 and cycle < 4 * DIV:
            await RisingEdge(dut.clk)
            cycle += 1
            if soc(dut).time_tick.value == 1:
                ticks.append(cycle)
        assert len(ticks) == 3, f"only {len(ticks)} tick pulses seen"
        assert ticks[1] - ticks[0] == DIV and ticks[2] - ticks[1] == DIV, \
            f"tick pulses at {ticks}, expected a period of {DIV}"

    # gpio[0] toggles once per tick (firmware polls): the average period must be TIME_DIV
    edges = []
    prev = gpio(dut, 1)
    cycle = 0
    while len(edges) < 6 and cycle < 10 * DIV:
        await RisingEdge(dut.clk)
        cycle += 1
        cur = gpio(dut, 1)
        if cur != prev:
            edges.append(cycle)
        prev = cur
    assert len(edges) == 6, f"only {len(edges)} ticks seen"
    period = (edges[-1] - edges[0]) / (len(edges) - 1)
    logger.info(f"[RESULT] tick period {period:.0f} cycles (TIME_DIV = {DIV})")
    assert abs(period - DIV) < 0.05 * DIV


if __name__ == "__main__":
    sim_setup(TEST_MODULE, FIRMWARE)
