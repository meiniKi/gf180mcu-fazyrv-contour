// Copyright (c) 2026 Meinhard Kissich
// SPDX-License-Identifier: MIT
// -----------------------------------------------------------------------------
// File  : contour_tb.sv
// Usage : Testbench for the contour SoC without pads.
// -----------------------------------------------------------------------------

`timescale 1ns/1ps
`default_nettype none

module contour_tb;

localparam RAMSIZE = 1024*1024*8;

logic clk;
logic rst_n;

// Enables
//
logic en_frv1;
logic en_frv4ccx;
logic en_frv8;
logic en_frv1csr;

// Interrupt / trap
//
logic ext_int;
wire  trap;

// UART
//
wire  uart_tx;
logic uart_rx;

// GPIO
//
wire  [ 9:0] gpio;
logic [ 9:0] gpio_drv;
logic [ 9:0] gpio_drv_en;

logic [ 9:0] gpo;
logic [ 9:0] gpoen;
logic [ 9:0] gpcs;
logic [ 9:0] gpsl;
logic [ 9:0] gppu;
logic [ 9:0] gppd;

// SPI
//
wire  spi_cs;
wire  spi_sck;
wire  spi_sdo;
logic spi_sdi;

// CCX
wire  [ 3:0] ccx4_rs_a;
wire  [ 3:0] ccx4_rs_b;
wire  [ 3:0] ccx4_res;
wire  [ 1:0] ccx4_sel;
wire         ccx4_req;
wire         ccx4_resp;

// XIP
wire         xip_cs_n;
wire         xip_sck;
wire  [ 3:0] xip_sdo;
wire  [ 3:0] xip_oen;
wire  [ 3:0] xip_sdio;

// PSRAM
wire         psram_cs_n;
wire         psram_sck;
wire  [ 3:0] psram_sdo;
wire  [ 3:0] psram_oen;
wire  [ 3:0] psram_sdio;

//  mmmm           mmm
// #"   "  mmm   m"   "
// "#mmm  #" "#  #
//     "# #   #  #
// "mmm#" "#m#"   "mmm"

contour_soc i_contour_soc (
  .clk_i              ( clk             ),
  .rst_in             ( rst_n           ),
  // Enables
  .en_frv1_i          ( en_frv1         ),
  .en_frv4ccx_i       ( en_frv4ccx      ),
  .en_frv8_i          ( en_frv8         ),
  .en_frv1csr_i       ( en_frv1csr      ),
  // Interrupt / trap
  .ext_irq_i          ( ext_int         ),
  .trap_o             ( trap            ),
  // XIP
  .xip_cs_on          ( xip_cs_n        ),
  .xip_sck_o          ( xip_sck         ),
  .xip_sd_i           ( xip_sdio        ),
  .xip_sd_o           ( xip_sdo         ),
  .xip_oen_o          ( xip_oen         ),
  // PSRAM
  .psram_cs_on        ( psram_cs_n      ),
  .psram_sck_o        ( psram_sck       ),
  .psram_sd_i         ( psram_sdio      ),
  .psram_sd_o         ( psram_sdo       ),
  .psram_oen_o        ( psram_oen       ),
  // FazyRV CCX
  .ccx4_rs_a_o        ( ccx4_rs_a       ),
  .ccx4_rs_b_o        ( ccx4_rs_b       ),
  .ccx4_res_i         ( ccx4_res        ),
  .ccx4_sel_o         ( ccx4_sel        ),
  .ccx4_req_o         ( ccx4_req        ),
  .ccx4_resp_i        ( ccx4_resp       ),
  // UART
  .uart_tx_o          ( uart_tx         ),
  .uart_rx_i          ( uart_rx         ),
  // GPIO
  .gpi_i              ( gpio            ),
  .gpo_o              ( gpo             ),
  .gpeo_o             ( gpoen           ),
  .gpcs_o             ( gpcs            ),
  .gpsl_o             ( gpsl            ),
  .gppu_o             ( gppu            ),
  .gppd_o             ( gppd            ),
  // SPI
  .spi_cs_o           ( spi_cs          ),
  .spi_sck_o          ( spi_sck         ),
  .spi_sdo_o          ( spi_sdo         ),
  .spi_sdi_i          ( spi_sdi         )
);

// Behavioural pads (as configured in chip_core)
genvar i;
generate
  for (i = 0; i < 10; i = i + 1) begin : gen_gpio
    assign gpio[i] = gpoen[i] ? gpo[i] : 1'bz;
    assign gpio[i] = gpio_drv_en[i] ? gpio_drv[i] : 1'bz;
    assign (weak1, weak0) gpio[i] = (~gpoen[i] & gppu[i]) ? 1'b1 :
                                    (~gpoen[i] & gppd[i]) ? 1'b0 : 1'bz;
  end
  for (i = 0; i < 4; i = i + 1) begin : gen_qspi
    assign xip_sdio[i]   = xip_oen[i]   ? xip_sdo[i]   : 1'bz;
    assign psram_sdio[i] = psram_oen[i] ? psram_sdo[i] : 1'bz;
    assign (weak1, weak0) psram_sdio[i] = 1'b1;
  end
endgenerate


// mmmmmm ""#                  #
// #        #     mmm    mmm   # mm
// #mmmmm   #    "   #  #   "  #"  #
// #        #    m"""#   """m  #   #
// #        "mm  "mm"#  "mmm"  #   #

spiflash i_spiflash (
  .csb ( xip_cs_n     ),
  .clk ( xip_sck      ),
  .io0 ( xip_sdio[0]  ),
  .io1 ( xip_sdio[1]  ),
  .io2 ( xip_sdio[2]  ),
  .io3 ( xip_sdio[3]  )
);

// mmmmm   mmmm  mmmmm    mm   m    m
// #   "# #"   " #   "#   ##   ##  ##
// #mmm#" "#mmm  #mmmm"  #  #  # ## #
// #          "# #   "m  #mm#  # "" #
// #      "mmm#" #    " #    # #    #

qspi_psram #( .DEPTH(RAMSIZE) ) i_qspi_psram (
  .sck_i    ( psram_sck     ),
  .cs_in    ( psram_cs_n    ),
  .io0_io   ( psram_sdio[0] ),
  .io1_io   ( psram_sdio[1] ),
  .io2_io   ( psram_sdio[2] ),
  .io3_io   ( psram_sdio[3] )
);

//   mmm    mmm  m    m
// m"   " m"   "  #  #
// #      #        ##
// #      #       m""m
//  "mmm"  "mmm" m"  "m

ccx_coproc i_ccx_coproc (
  .clk_i    ( clk         ),
  .rs_a_i   ( ccx4_rs_a   ),
  .rs_b_i   ( ccx4_rs_b   ),
  .sel_i    ( ccx4_sel    ),
  .req_i    ( ccx4_req    ),
  .res_o    ( ccx4_res    ),
  .resp_o   ( ccx4_resp   )
);

endmodule

`default_nettype wire
