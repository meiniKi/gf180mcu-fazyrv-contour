# SPDX-FileCopyrightText: © 2025 Project Template Contributors
# SPDX-FileCopyrightText: © 2026 Project Contributors
# SPDX-License-Identifier: Apache-2.0

import os
import sys
import math
import logging
from pathlib import Path

import cocotb
from cocotb.clock import Clock
from cocotb.triggers import Timer, Edge, RisingEdge, FallingEdge, ClockCycles
from cocotb_tools.runner import get_runner, get_results


def _flag(name, default="0"):
    return os.getenv(name, default).strip().lower() not in ("", "0", "false", "no")


sim = os.getenv("SIM", "icarus")
gl = _flag("GL")
waves = _flag("WAVES")
pdk_root = Path(os.getenv("PDK_ROOT", Path(__file__).resolve().parent / "../gf180mcu"))
pdk = os.getenv("PDK", "gf180mcuD")
scl = os.getenv("SCL", "gf180mcu_as_sc_mcu7t3v3")
pad = os.getenv("PAD", "gf180mcu_ocd_io")
sram = os.getenv("SRAM", "gf180mcu_ocd_ip_sram")
slot = os.getenv("SLOT", "1x0p5")

# The gate-level netlist only exists for the full chip
FULL_CHIP = gl or os.getenv("SIM_FULL_CHIP", "1") == "1"

hdl_toplevel = "chip_top_tb" if FULL_CHIP else "contour_tb"

CORES  = ["1", "4ccx", "8", "1csr"]
MACROS = ["frv_1", "frv_4ccx", "frv_8", "frv_1csr"]

# firmware/test_uart assumes F_CPU = 100 MHz
CLK_MHZ = 100


def scale(cycles, core):
    """Scale a cycle budget by the data path width of the core."""
    return cycles // int(math.log2(1 + int(core[0])))


async def set_defaults(dut, core):
    assert core in CORES, f"Unknown core {core}"
    for c in CORES:
        getattr(dut, f"en_frv{c}").value = 1 if c == core else 0
    dut.ext_int.value = 0
    dut.uart_rx.value = 1
    dut.spi_sdi.value = 0
    dut.gpio_drv.value = 0
    dut.gpio_drv_en.value = 0


async def enable_power(dut):
    # chip_top_tb ties VDD high and VSS low when USE_POWER_PINS is set
    cocotb.log.info("Power pins are tied in chip_top_tb.")


async def start_clock(clock, freq=CLK_MHZ):
    """Start the clock @ freq MHz"""
    c = Clock(clock, 1 / freq * 1000, "ns")
    cocotb.start_soon(c.start())


async def reset(reset, active_low=True, time_ns=1000):
    """Reset dut"""
    cocotb.log.info("Reset asserted...")

    reset.value = not active_low
    await Timer(time_ns, "ns")
    reset.value = active_low

    cocotb.log.info("Reset deasserted.")


async def start_up(dut, core, from_reset=True):
    """Startup sequence: enable only `core`, start the clock, and reset."""
    await set_defaults(dut, core)
    if gl:
        await enable_power(dut)
    await start_clock(dut.clk)
    if from_reset:
        await reset(dut.rst_n)


def value_of(sig):
    """Return (value, unknown_mask) of a signal; X/Z bits are set in unknown_mask."""
    s = str(sig.value)
    val = 0
    unk = 0
    for i, ch in enumerate(reversed(s)):
        if ch == "1":
            val |= 1 << i
        elif ch != "0":
            unk |= 1 << i
    return val, unk


def gpio(dut, mask=0x3FF):
    """GPIO pad values, X/Z read as 0."""
    val, _ = value_of(dut.gpio)
    return val & mask


async def wait_gpio(dut, values, mask=0x3FF, timeout=100000, poll=50):
    """Wait until (gpio & mask) is one of `values` (all bits resolved).
    Returns the matching value or None on timeout."""
    if isinstance(values, int):
        values = [values]
    for _ in range(0, timeout, poll):
        await ClockCycles(dut.clk, poll)
        val, unk = value_of(dut.gpio)
        if (unk & mask) == 0 and (val & mask) in values:
            return val & mask
    return None


async def count_toggles(dut, cycles, bits=(0, 9)):
    """Count toggles of the given GPIO bits (X/Z read as 0)."""
    counts = {b: 0 for b in bits}
    prev = gpio(dut)
    for _ in range(cycles):
        await RisingEdge(dut.clk)
        curr = gpio(dut)
        for b in bits:
            if ((curr ^ prev) >> b) & 1:
                counts[b] += 1
        prev = curr
    return counts


def sim_setup(test_module, firmware):

    proj_path = Path(__file__).resolve().parent
    root = proj_path / ".."
    libs = pdk_root / pdk / "libs.ref"

    sources = []
    defines = {
        f"SLOT_{slot.upper()}": True,
        f"PDK_{pdk.replace('-', '_')}": True,
        f"SCL_{scl}": True,
        f"PAD_{pad}": True,
        f"SRAM_{sram}": True,
        "SCL_gf180mcu_as_sc_mcu7t3v3": True,
        "SIM": True
    }
    includes = [
        root / "src",
        root / "ip/rggen-verilog-rtl",
    ]

    # generated_defines.svh is written by `make defines`
    if not (root / "src/generated_defines.svh").exists():
        gen_dir = proj_path / "sim_build_defines"
        gen_dir.mkdir(exist_ok=True)
        (gen_dir / "generated_defines.svh").write_text(
            f"`define SLOT_{slot.upper()}\n`define SRAM_{sram}\n")
        includes.append(gen_dir)

    # SCL models (clock gates in RTL, all cells in GL)
    if scl != "gf180mcu_as_sc_mcu7t3v3":
        sources.append(libs / scl / "verilog" / "primitives.v")
    sources.append(libs / scl / "verilog" / f"{scl}.v")

    if gl:
        # We use the powered netlists
        sources.append(root / "final/pnl/chip_top.pnl.v")
        for m in MACROS:
            sources.append(root / f"macros/{m}/final/pnl/{m}.pnl.v")

        defines.update({"FUNCTIONAL": True, "USE_POWER_PINS": True})
    else:
        # Netlists of the core macros (make macro-nl)
        for m in MACROS:
            sources.append(root / f"macros/{m}/{m}_nl.sv")

        if FULL_CHIP:
            sources += [root / "src/chip_top.sv",
                        root / "src/chip_core.sv"]

        sources += [
            root / "ip/rggen-verilog-rtl/rggen_mux.v",
            root / "ip/rggen-verilog-rtl/rggen_bit_field.v",
            root / "ip/rggen-verilog-rtl/rggen_default_register.v",
            root / "ip/rggen-verilog-rtl/rggen_adapter_common.v",
            root / "ip/rggen-verilog-rtl/rggen_register_common.v",
            root / "ip/rggen-verilog-rtl/rggen_wishbone_adapter.v",
            root / "ip/rggen-verilog-rtl/rggen_address_decoder.v",
            root / "ip/rggen-verilog-rtl/rggen_or_reducer.v",
            root / "src/reset_sync.sv",
            root / "src/gen/CSR.v",
            root / "ip/verilog-arbiter/src/arbiter.v",
            root / "ip/wb_intercon/rtl/verilog/wb_arbiter.v",
            root / "ip/wb_intercon/rtl/verilog/wb_mux.v",
            root / "src/gen/wb_intercon.v",
            root / "src/ram1024x8.sv",
            root / "src/ram1024x32.sv",
            root / "src/wb_ram.sv",
            root / "src/clk_gate.sv",
            root / "src/wb_ahbl_bridge.sv",
            root / "src/contour_soc.sv",
            # Peripherals
            root / "ip/EF_IP_UTIL/hdl/ef_util_lib.v",
            root / "ip/EF_UART/hdl/rtl/EF_UART.v",
            root / "ip/EF_UART/hdl/rtl/bus_wrappers/EF_UART_WB.v",
            root / "ip/EF_SPI/hdl/rtl/spi_master.v",
            root / "ip/EF_SPI/hdl/rtl/EF_SPI.v",
            root / "ip/EF_SPI/hdl/rtl/bus_wrappers/EF_SPI_WB.v",
            root / "ip/MS_QSPI_XIP_CACHE/hdl/rtl/MS_QSPI_XIP_CACHE.v",
            root / "ip/MS_QSPI_XIP_CACHE/hdl/rtl/bus_wrappers/MS_QSPI_XIP_CACHE_ahbl.v",
            root / "ip/EF_PSRAM_CTRL/hdl/rtl/EF_PSRAM_CTRL.v",
            root / "ip/EF_PSRAM_CTRL/hdl/rtl/bus_wrapper/EF_PSRAM_CTRL_AHBL.v",
            root / "ip/ahb3lite_wb_bridge/wb_to_ahb3lite.v"
        ]

    # IO pad models
    sources.append(libs / pad / "verilog" / f"{pad}.v")

    # SRAM macro model
    sram_model = libs / sram / "verilog" / f"{sram}__sram1024x8m8wm1.v"
    if not sram_model.exists():
        logging.getLogger("contour").warning(f"{sram_model} not found, using the behavioural stand-in.")
        sram_model = proj_path / "gf180mcu_ocd_ip_sram__sram1024x8m8wm1_sim.v"
    sources.append(sram_model)

    # Chip ID and logo
    for ip in ["logo", "marker", "qrcode_id", "shuttle_id", "project_id"]:
        sources.append(root / f"ip/gf180mcu_ws_ip__{ip}/vh/gf180mcu_ws_ip__{ip}.v")
    sources.append(root / "ip/gf180mcu_fazyrv_ip__logo/vh/gf180mcu_fazyrv_ip__logo.v")

    # Testbench and helpers
    sources += [
        proj_path / "spiflash.v",
        proj_path / "qspi_psram.sv",
        proj_path / "ccx_coproc.sv",
        proj_path / ("chip_top_tb.sv" if FULL_CHIP else "contour_tb.sv"),
    ]

    missing = [str(s) for s in sources if not Path(s).exists()]
    assert not missing, "Missing source files:\n  " + "\n  ".join(missing)

    build_args = []

    if sim == "icarus":
        # For debugging
        # build_args = ["-Winfloop", "-pfileline=1"]
        pass

    if sim == "verilator":
        build_args = ["--timing", "--trace", "--trace-fst", "--trace-structs"]

    suffix = "_gl" if gl else ("" if FULL_CHIP else "_soc")
    build_dir = proj_path / ("sim_build_" + test_module + suffix)

    runner = get_runner(sim)
    runner.build(
        sources=sources,
        build_dir=build_dir,
        hdl_toplevel=hdl_toplevel,
        defines=defines,
        always=True,
        includes=includes,
        build_args=build_args,
        waves=waves,
    )

    assert Path(firmware).exists(), "Firmware file not found."

    plusargs = ['+firmware={}'.format(os.path.abspath(firmware))]
    if waves:
        plusargs.append('-fst')

    results = runner.test(
        hdl_toplevel=hdl_toplevel,
        test_module=test_module,
        build_dir=build_dir,
        results_xml=test_module.lower() + "_results.xml",
        plusargs=plusargs,
        waves=waves,
    )

    num_tests, num_failed = get_results(results)
    sys.exit(1 if num_failed else 0)
