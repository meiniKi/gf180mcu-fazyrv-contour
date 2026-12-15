
import os
import math
import random
import logging
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import Timer, Edge, RisingEdge, FallingEdge, ClockCycles

from contour_defaults import *

from cocotbext.uart import UartSource, UartSink

TEST_MODULE = "test_uart"
FIRMWARE = '../firmware/test_uart/build/firmware.hex'


@cocotb.parametrize(core=CORES)
async def test_uart(dut, core):
    """UART echo"""
    logger = logging.getLogger(TEST_MODULE)
    logger.setLevel(logging.INFO)
    logger.info("Startup sequence...")
    await start_up(dut, core)
    logger.info("Running the test...")
    
    uart_source = UartSource(dut.uart_rx, baud=115200, bits=8)
    uart_sink = UartSink(dut.uart_tx, baud=115200, bits=8)

    await ClockCycles(dut.clk, scale(50000, core))
        
    await uart_source.write(b'C')
    
    await ClockCycles(dut.clk, 40000)
    
    data = await uart_sink.read(1)

    assert data == b'C'


if __name__ == "__main__":
    sim_setup(TEST_MODULE, FIRMWARE)
