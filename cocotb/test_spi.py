
import os
import math
import random
import logging
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import Timer, Edge, RisingEdge, FallingEdge, ClockCycles, ReadOnly
from cocotb.triggers import First
from cocotb.queue import Queue

from contour_defaults import *

TEST_MODULE = "test_spi"
FIRMWARE = '../firmware/test_spi/build/firmware.hex'


class SpiDevice:
    """
    Minimal SPI slave device:
      * CPOL=0, CPHA=0 (sample MOSI on rising SCLK)
      * Loopback = drive same bits on MISO
      * Collect bits MSB-first
      * On rising edge of CS -> end of frame -> assertion/logging
    """

    def __init__(self, dut):
        self.dut = dut
        self.bit_buffer = []
        self.frame_done = Queue()

    async def run(self):
        """Main coroutine to handle SPI traffic."""
        dut = self.dut
     
        cocotb.start_soon(self._monitor_cs())
        cocotb.start_soon(self._monitor_sclk())
        cocotb.start_soon(self._loopback())
        
    async def _loopback(self):
        dut = self.dut
        while True:
            await First(Edge(dut.spi_sck), Edge(dut.spi_cs))
            await RisingEdge(dut.clk)
            await RisingEdge(dut.clk)
            dut.spi_sdi.value = dut.spi_sdo.value
    
    
    async def _monitor_sclk(self):
        dut = self.dut
        while True:
            await RisingEdge(dut.spi_sck)
            
            if dut.spi_cs.value == 0:  # active low
                bit = int(dut.spi_sdo.value)
                self.bit_buffer.append(bit)


    async def _monitor_cs(self):
        dut = self.dut

        while True:
            await RisingEdge(dut.spi_cs)

            if self.bit_buffer:
                # Convert list of bits to integer (MSB-first)
                value = 0
                for b in self.bit_buffer:
                    value = (value << 1) | b

                dut._log.info(f"SPI frame received: {len(self.bit_buffer)} bits -> 0x{value:X}")
                await self.frame_done.put(value)

                self.bit_buffer = []


@cocotb.parametrize(core=CORES)
async def test_spi(dut, core):
    """EF_SPI: frame on the pins and loop-back read"""
    logger = logging.getLogger(TEST_MODULE)
    logger.setLevel(logging.INFO)
    logger.info("Startup sequence...")
    await start_up(dut, core)
    spi = SpiDevice(dut)
    cocotb.start_soon(spi.run())
    
    logger.info("Running the test...")
    
    received_value = await spi.frame_done.get()

    assert received_value == 0x1D

    # firmware compares the looped-back byte: 1 ok, 2 mismatch
    val = await wait_gpio(dut, [1, 2], timeout=scale(30000, core))

    assert val == 1, f"GPO = {val}"

        
if __name__ == "__main__":
    sim_setup(TEST_MODULE, FIRMWARE)
