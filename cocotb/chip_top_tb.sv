// Copyright (c) 2026 Meinhard Kissich
// SPDX-License-Identifier: MIT
// -----------------------------------------------------------------------------
// File  :  chip_top_tb.sv
// Usage :  Testbench for the contour SoC at top level
// -----------------------------------------------------------------------------

`timescale 1ns/1ps
`default_nettype none

module chip_top_tb;

localparam RAMSIZE = 1024*1024*8;

wire clk;
wire rst_n;

// Enables
//
wire en_frv1;
wire en_frv4ccx;
wire en_frv8;
wire en_frv1csr;

// Interrupt / trap
//
wire ext_int;
wire trap;

// UART
//
wire uart_tx;
wire uart_rx;

// GPIO
//
wire  [ 9:0] gpio;
logic [ 9:0] gpio_drv;
logic [ 9:0] gpio_drv_en;

// SPI
//
wire  spi_cs;
wire  spi_sck;
wire  spi_sdo;
logic spi_sdi;

// CCX
wire [ 3:0] ccx4_rs_a;
wire [ 3:0] ccx4_rs_b;
wire [ 3:0] ccx4_res;
wire [ 1:0] ccx4_sel;
wire        ccx4_req;
wire        ccx4_resp;

// XIP
wire         xip_cs_n;
wire         xip_sck;

// PSRAM
wire         psram_cs_n;
wire         psram_sck;

`ifdef USE_POWER_PINS
wire VDD = 1'b1;
wire VSS = 1'b0;
`endif

wire [ 3:0] input_PAD;
wire [45:0] bidir_PAD;
wire [ 3:0] analog_PAD;


//   mmm  #        "                 mmmmmmm
// m"   " # mm   mmm    mmmm            #     mmm   mmmm
// #      #"  #    #    #" "#           #    #" "#  #" "#
// #      #   #    #    #   #           #    #   #  #   #
//  "mmm" #   #  mm#mm  ##m#"           #    "#m#"  ##m#"
//                      #                           #
//                      "                           "

chip_top i_chip_top (
  `ifdef USE_POWER_PINS
  .VDD        ( VDD         ),
  .VSS        ( VSS         ),
  `endif
  .clk_PAD    ( clk         ),
  .rst_n_PAD  ( rst_n       ),
  .input_PAD  ( input_PAD   ),
  .bidir_PAD  ( bidir_PAD   ),
  .analog_PAD ( analog_PAD  )
);

assign bidir_PAD[0]  = en_frv1;
assign bidir_PAD[1]  = en_frv4ccx;
assign bidir_PAD[2]  = en_frv8;
assign bidir_PAD[3]  = en_frv1csr;
assign bidir_PAD[4]  = ext_int;
assign trap          = bidir_PAD[5];

assign gpio          = {bidir_PAD[25:24], bidir_PAD[13:6]};

assign bidir_PAD[6]  = gpio_drv_en[0] ? gpio_drv[0] : 1'bz;
assign bidir_PAD[7]  = gpio_drv_en[1] ? gpio_drv[1] : 1'bz;
assign bidir_PAD[8]  = gpio_drv_en[2] ? gpio_drv[2] : 1'bz;
assign bidir_PAD[9]  = gpio_drv_en[3] ? gpio_drv[3] : 1'bz;
assign bidir_PAD[10] = gpio_drv_en[4] ? gpio_drv[4] : 1'bz;
assign bidir_PAD[11] = gpio_drv_en[5] ? gpio_drv[5] : 1'bz;
assign bidir_PAD[12] = gpio_drv_en[6] ? gpio_drv[6] : 1'bz;
assign bidir_PAD[13] = gpio_drv_en[7] ? gpio_drv[7] : 1'bz;

assign bidir_PAD[24] = gpio_drv_en[8] ? gpio_drv[8] : 1'bz;
assign bidir_PAD[25] = gpio_drv_en[9] ? gpio_drv[9] : 1'bz;

assign spi_cs        = bidir_PAD[14];
assign spi_sck       = bidir_PAD[15];
assign spi_sdo       = bidir_PAD[16];
assign bidir_PAD[17] = spi_sdi;

assign xip_cs_n      = bidir_PAD[18];
assign xip_sck       = bidir_PAD[19];

assign input_PAD     = {ccx4_res[0], ccx4_res[1], ccx4_res[2], ccx4_res[3]};
assign ccx4_sel      = {bidir_PAD[44], bidir_PAD[45]};
assign ccx4_req      = bidir_PAD[43];
assign bidir_PAD[42] = ccx4_resp;
assign ccx4_rs_a     = {bidir_PAD[38], bidir_PAD[39], bidir_PAD[40], bidir_PAD[41]};
assign ccx4_rs_b     = {bidir_PAD[34], bidir_PAD[35], bidir_PAD[36], bidir_PAD[37]};

assign bidir_PAD[33] = uart_rx;
assign uart_tx       = bidir_PAD[32];

assign psram_cs_n    = bidir_PAD[31];
assign psram_sck     = bidir_PAD[30];


// mmmmmm ""#                  #
// #        #     mmm    mmm   # mm
// #mmmmm   #    "   #  #   "  #"  #
// #        #    m"""#   """m  #   #
// #        "mm  "mm"#  "mmm"  #   #

spiflash i_spiflash (
  .csb ( xip_cs_n      ),
  .clk ( xip_sck       ),
  .io0 ( bidir_PAD[20] ),
  .io1 ( bidir_PAD[21] ),
  .io2 ( bidir_PAD[22] ),
  .io3 ( bidir_PAD[23] )
);


// mmmmm   mmmm  mmmmm    mm   m    m
// #   "# #"   " #   "#   ##   ##  ##
// #mmm#" "#mmm  #mmmm"  #  #  # ## #
// #          "# #   "m  #mm#  # "" #
// #      "mmm#" #    " #    # #    #

qspi_psram #( .DEPTH(RAMSIZE) ) i_qspi_psram (
  .sck_i    ( psram_sck     ),
  .cs_in    ( psram_cs_n    ),
  .io0_io   ( bidir_PAD[29] ),
  .io1_io   ( bidir_PAD[28] ),
  .io2_io   ( bidir_PAD[27] ),
  .io3_io   ( bidir_PAD[26] )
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
