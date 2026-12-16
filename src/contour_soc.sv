// Copyright (c) 2026 Meinhard Kissich
// SPDX-License-Identifier: MIT
// -----------------------------------------------------------------------------
// File  :  contour_soc.sv
// Usage :  FazyRV contour SoC
//
// Ports
//  - clk_i               System clock
//  - rst_in              System reset (low active)
//  - en_frv1_i           Enable FazyRV 1-bit (asynchronous)
//  - en_frv4ccx_i        Enable FazyRV 4-bit with CCX interface (asynchronous)
//  - en_frv8_i           Enable FazyRV 8-bit (asynchronous)
//  - en_frv1csr_i        Enable FazyRV 1-bit with CSRs (asynchronous)
//  - ext_irq_i           External interrupt (asynchronous, rising edge)
//  - trap_o              FazyRV 1-bit CSR is entering a trap
//  - xip_cs_on           XIP chip select
//  - xip_sck_o           XIP serial clock
//  - xip_sd_i            XIP data in
//  - xip_sd_o            XIP data out
//  - xip_oen_o           XIP output enable (high active)
//  - psram_cs_on         PSRAM chip select
//  - psram_sck_o         PSRAM serial clock
//  - psram_sd_i          PSRAM data in
//  - psram_sd_o          PSRAM data out
//  - psram_oen_o         PSRAM output enable (high active)
//  - ccx4_rs_a_o         CCX operand a chunk
//  - ccx4_rs_b_o         CCX operand b chunk
//  - ccx4_res_i          CCX result
//  - ccx4_sel_o          CCX select
//  - ccx4_req_o          CCX request
//  - ccx4_resp_i         CCX response
//  - uart_tx_o           UART transmit
//  - uart_rx_i           UART receive
//  - gpi_i               GPIO: input (asynchronous)
//  - gpo_o               GPIO: output
//  - gpeo_o              GPIO: output enable
//  - gpcs_o              GPIO: cmos buffer / schmidt trigger
//  - gpsl_o              GPIO: slew rate
//  - gppu_o              GPIO: pull up
//  - gppd_o              GPIO: pull down
//  - spi_cs_o            SPI chip select
//  - spi_sck_o           SPI serial clock
//  - spi_sdo_o           SPI data out
//  - spi_sdi_i           SPI data in
// -----------------------------------------------------------------------------

`timescale 1ns/1ps
`default_nettype none

module contour_soc (
  `ifdef USE_POWER_PINS
  inout  wire         VDD,
  inout  wire         VSS,
  `endif
  input  logic        clk_i,
  input  logic        rst_in,
  // Enables
  input  logic        en_frv1_i,
  input  logic        en_frv4ccx_i,
  input  logic        en_frv8_i,
  input  logic        en_frv1csr_i,
  // Interrupt / trap
  input  logic        ext_irq_i,
  output logic        trap_o,
  // QSPI XIP flash
  output logic        xip_cs_on,
  output logic        xip_sck_o,
  input  logic [ 3:0] xip_sd_i,
  output logic [ 3:0] xip_sd_o,
  output logic [ 3:0] xip_oen_o,
  // QSPI PSRAM
  output logic        psram_cs_on,
  output logic        psram_sck_o,
  input  logic [ 3:0] psram_sd_i,
  output logic [ 3:0] psram_sd_o,
  output logic [ 3:0] psram_oen_o,
  // FazyRV CCX
  output logic [ 3:0] ccx4_rs_a_o,
  output logic [ 3:0] ccx4_rs_b_o,
  input  logic [ 3:0] ccx4_res_i,
  output logic [ 1:0] ccx4_sel_o,
  output logic        ccx4_req_o,
  input  logic        ccx4_resp_i,
  // UART
  output logic        uart_tx_o,
  input  logic        uart_rx_i,
  // GPIO
  input  logic [ 9:0] gpi_i,
  output logic [ 9:0] gpo_o,
  output logic [ 9:0] gpeo_o,
  output logic [ 9:0] gpcs_o,
  output logic [ 9:0] gpsl_o,
  output logic [ 9:0] gppu_o,
  output logic [ 9:0] gppd_o,
  // SPI
  output logic        spi_cs_o,
  output logic        spi_sck_o,
  output logic        spi_sdo_o,
  input  logic        spi_sdi_i
);


// mmmmm    mm   mmmmm    mm   m    m
// #   "#   ##   #   "#   ##   ##  ##
// #mmm#"  #  #  #mmmm"  #  #  # ## #
// #       #mm#  #   "m  #mm#  # "" #
// #      #    # #    " #    # #    #
//
//####################################

localparam N_CORES   = 4;
localparam RAM_DEPTH = 1024; // words -> 4 KiB

// Clocks
logic clk_p;
logic clk_wb;
logic clk_c_frv_1;
logic clk_c_frv_4ccx;
logic clk_c_frv_8;
logic clk_c_frv_1csr;

// Resets
logic rst_p_n;
logic rst_wb_n;
logic rst_c_frv_1_n;
logic rst_c_frv_4ccx_n;
logic rst_c_frv_8_n;
logic rst_c_frv_1csr_n;

// Sync clock gating such that one controller cannot block the bus
logic en_frv1_sync_r;
logic en_frv4ccx_sync_r;
logic en_frv8_sync_r;
logic en_frv1csr_sync_r;

//  m     m   "
//  #  #  # mmm     m mm   mmm    mmm
//  " #"# #   #     #"  " #"  #  #   "
//   ## ##"   #     #     #""""   """m
//   #   #  mm#mm   #     "#mm"  "mmm"
//
//####################################

// FazyRV 1-bit
logic        wb_c_frv_1_imem_stb;
logic        wb_c_frv_1_imem_cyc;
logic        wb_c_frv_1_imem_ack;
logic [31:0] wb_c_frv_1_imem_adr;
logic [31:0] wb_c_frv_1_imem_rdat;

logic        wb_c_frv_1_dmem_cyc;
logic        wb_c_frv_1_dmem_stb;
logic        wb_c_frv_1_dmem_we;
logic        wb_c_frv_1_dmem_ack;
logic [ 3:0] wb_c_frv_1_dmem_be;
logic [31:0] wb_c_frv_1_dmem_adr;
logic [31:0] wb_c_frv_1_dmem_rdat;
logic [31:0] wb_c_frv_1_dmem_wdat;

logic        wb_c_frv_1_cyc;
logic        wb_c_frv_1_stb;
logic        wb_c_frv_1_we;
logic        wb_c_frv_1_ack;
logic [ 3:0] wb_c_frv_1_be;
logic [31:0] wb_c_frv_1_adr;
logic [31:0] wb_c_frv_1_rdat;
logic [31:0] wb_c_frv_1_wdat;

assign wb_c_frv_1_cyc  = en_frv1_sync_r & (wb_c_frv_1_imem_cyc | wb_c_frv_1_dmem_cyc);
assign wb_c_frv_1_stb  = en_frv1_sync_r & (wb_c_frv_1_imem_stb | wb_c_frv_1_dmem_stb);
assign wb_c_frv_1_be   = wb_c_frv_1_imem_stb ? 4'b1111 : wb_c_frv_1_dmem_be;
assign wb_c_frv_1_adr  = wb_c_frv_1_imem_stb ? wb_c_frv_1_imem_adr : wb_c_frv_1_dmem_adr;
assign wb_c_frv_1_we   = wb_c_frv_1_dmem_stb & wb_c_frv_1_dmem_we;
assign wb_c_frv_1_wdat = wb_c_frv_1_dmem_wdat;

assign wb_c_frv_1_imem_ack  = wb_c_frv_1_ack & wb_c_frv_1_imem_stb;
assign wb_c_frv_1_dmem_ack  = wb_c_frv_1_ack & wb_c_frv_1_dmem_stb;
assign wb_c_frv_1_imem_rdat = wb_c_frv_1_rdat;
assign wb_c_frv_1_dmem_rdat = wb_c_frv_1_rdat;


// FazyRV 4-bit CCX
logic        wb_c_frv_4ccx_imem_stb;
logic        wb_c_frv_4ccx_imem_cyc;
logic        wb_c_frv_4ccx_imem_ack;
logic [31:0] wb_c_frv_4ccx_imem_adr;
logic [31:0] wb_c_frv_4ccx_imem_rdat;

logic        wb_c_frv_4ccx_dmem_cyc;
logic        wb_c_frv_4ccx_dmem_stb;
logic        wb_c_frv_4ccx_dmem_we;
logic        wb_c_frv_4ccx_dmem_ack;
logic [ 3:0] wb_c_frv_4ccx_dmem_be;
logic [31:0] wb_c_frv_4ccx_dmem_adr;
logic [31:0] wb_c_frv_4ccx_dmem_rdat;
logic [31:0] wb_c_frv_4ccx_dmem_wdat;

logic        wb_c_frv_4ccx_cyc;
logic        wb_c_frv_4ccx_stb;
logic        wb_c_frv_4ccx_we;
logic        wb_c_frv_4ccx_ack;
logic [ 3:0] wb_c_frv_4ccx_be;
logic [31:0] wb_c_frv_4ccx_adr;
logic [31:0] wb_c_frv_4ccx_rdat;
logic [31:0] wb_c_frv_4ccx_wdat;

assign wb_c_frv_4ccx_cyc  = en_frv4ccx_sync_r & (wb_c_frv_4ccx_imem_cyc | wb_c_frv_4ccx_dmem_cyc);
assign wb_c_frv_4ccx_stb  = en_frv4ccx_sync_r & (wb_c_frv_4ccx_imem_stb | wb_c_frv_4ccx_dmem_stb);
assign wb_c_frv_4ccx_be   = wb_c_frv_4ccx_imem_stb ? 4'b1111 : wb_c_frv_4ccx_dmem_be;
assign wb_c_frv_4ccx_adr  = wb_c_frv_4ccx_imem_stb ? wb_c_frv_4ccx_imem_adr : wb_c_frv_4ccx_dmem_adr;
assign wb_c_frv_4ccx_we   = wb_c_frv_4ccx_dmem_stb & wb_c_frv_4ccx_dmem_we;
assign wb_c_frv_4ccx_wdat = wb_c_frv_4ccx_dmem_wdat;

assign wb_c_frv_4ccx_imem_ack  = wb_c_frv_4ccx_ack & wb_c_frv_4ccx_imem_stb;
assign wb_c_frv_4ccx_dmem_ack  = wb_c_frv_4ccx_ack & wb_c_frv_4ccx_dmem_stb;
assign wb_c_frv_4ccx_imem_rdat = wb_c_frv_4ccx_rdat;
assign wb_c_frv_4ccx_dmem_rdat = wb_c_frv_4ccx_rdat;


// FazyRV 8-bit
logic        wb_c_frv_8_imem_stb;
logic        wb_c_frv_8_imem_cyc;
logic        wb_c_frv_8_imem_ack;
logic [31:0] wb_c_frv_8_imem_adr;
logic [31:0] wb_c_frv_8_imem_rdat;

logic        wb_c_frv_8_dmem_cyc;
logic        wb_c_frv_8_dmem_stb;
logic        wb_c_frv_8_dmem_we;
logic        wb_c_frv_8_dmem_ack;
logic [ 3:0] wb_c_frv_8_dmem_be;
logic [31:0] wb_c_frv_8_dmem_adr;
logic [31:0] wb_c_frv_8_dmem_rdat;
logic [31:0] wb_c_frv_8_dmem_wdat;

logic        wb_c_frv_8_cyc;
logic        wb_c_frv_8_stb;
logic        wb_c_frv_8_we;
logic        wb_c_frv_8_ack;
logic [ 3:0] wb_c_frv_8_be;
logic [31:0] wb_c_frv_8_adr;
logic [31:0] wb_c_frv_8_rdat;
logic [31:0] wb_c_frv_8_wdat;

assign wb_c_frv_8_cyc  = en_frv8_sync_r & (wb_c_frv_8_imem_cyc | wb_c_frv_8_dmem_cyc);
assign wb_c_frv_8_stb  = en_frv8_sync_r & (wb_c_frv_8_imem_stb | wb_c_frv_8_dmem_stb);
assign wb_c_frv_8_be   = wb_c_frv_8_imem_stb ? 4'b1111 : wb_c_frv_8_dmem_be;
assign wb_c_frv_8_adr  = wb_c_frv_8_imem_stb ? wb_c_frv_8_imem_adr : wb_c_frv_8_dmem_adr;
assign wb_c_frv_8_we   = wb_c_frv_8_dmem_stb & wb_c_frv_8_dmem_we;
assign wb_c_frv_8_wdat = wb_c_frv_8_dmem_wdat;

assign wb_c_frv_8_imem_ack  = wb_c_frv_8_ack & wb_c_frv_8_imem_stb;
assign wb_c_frv_8_dmem_ack  = wb_c_frv_8_ack & wb_c_frv_8_dmem_stb;
assign wb_c_frv_8_imem_rdat = wb_c_frv_8_rdat;
assign wb_c_frv_8_dmem_rdat = wb_c_frv_8_rdat;


// FazyRV 1-bit CSR
logic        wb_c_frv_1csr_imem_stb;
logic        wb_c_frv_1csr_imem_cyc;
logic        wb_c_frv_1csr_imem_ack;
logic [31:0] wb_c_frv_1csr_imem_adr;
logic [31:0] wb_c_frv_1csr_imem_rdat;

logic        wb_c_frv_1csr_dmem_cyc;
logic        wb_c_frv_1csr_dmem_stb;
logic        wb_c_frv_1csr_dmem_we;
logic        wb_c_frv_1csr_dmem_ack;
logic [ 3:0] wb_c_frv_1csr_dmem_be;
logic [31:0] wb_c_frv_1csr_dmem_adr;
logic [31:0] wb_c_frv_1csr_dmem_rdat;
logic [31:0] wb_c_frv_1csr_dmem_wdat;

logic        wb_c_frv_1csr_cyc;
logic        wb_c_frv_1csr_stb;
logic        wb_c_frv_1csr_we;
logic        wb_c_frv_1csr_ack;
logic [ 3:0] wb_c_frv_1csr_be;
logic [31:0] wb_c_frv_1csr_adr;
logic [31:0] wb_c_frv_1csr_rdat;
logic [31:0] wb_c_frv_1csr_wdat;

assign wb_c_frv_1csr_cyc  = en_frv1csr_sync_r & (wb_c_frv_1csr_imem_cyc | wb_c_frv_1csr_dmem_cyc);
assign wb_c_frv_1csr_stb  = en_frv1csr_sync_r & (wb_c_frv_1csr_imem_stb | wb_c_frv_1csr_dmem_stb);
assign wb_c_frv_1csr_be   = wb_c_frv_1csr_imem_stb ? 4'b1111 : wb_c_frv_1csr_dmem_be;
assign wb_c_frv_1csr_adr  = wb_c_frv_1csr_imem_stb ? wb_c_frv_1csr_imem_adr : wb_c_frv_1csr_dmem_adr;
assign wb_c_frv_1csr_we   = wb_c_frv_1csr_dmem_stb & wb_c_frv_1csr_dmem_we;
assign wb_c_frv_1csr_wdat = wb_c_frv_1csr_dmem_wdat;

assign wb_c_frv_1csr_imem_ack  = wb_c_frv_1csr_ack & wb_c_frv_1csr_imem_stb;
assign wb_c_frv_1csr_dmem_ack  = wb_c_frv_1csr_ack & wb_c_frv_1csr_dmem_stb;
assign wb_c_frv_1csr_imem_rdat = wb_c_frv_1csr_rdat;
assign wb_c_frv_1csr_dmem_rdat = wb_c_frv_1csr_rdat;

// Wishbone CSR
logic        wb_p_csr_cyc;
logic        wb_p_csr_stb;
logic        wb_p_csr_ack;
logic        wb_p_csr_we;
logic [31:0] wb_p_csr_adr;
logic [31:0] wb_p_csr_wdat;
logic [31:0] wb_p_csr_rdat;
logic [ 3:0] wb_p_csr_sel;

// Wishbone SPI (EF_SPI)
logic        wb_p_spi_cyc;
logic        wb_p_spi_stb;
logic        wb_p_spi_ack;
logic        wb_p_spi_we;
logic [31:0] wb_p_spi_adr;
logic [31:0] wb_p_spi_wdat;
logic [31:0] wb_p_spi_rdat;
logic [ 3:0] wb_p_spi_sel;

logic        spi_irq;

// Wishbone RAM
logic        wb_p_ram_cyc;
logic        wb_p_ram_stb;
logic        wb_p_ram_ack;
logic        wb_p_ram_we;
logic [31:0] wb_p_ram_adr;
logic [31:0] wb_p_ram_wdat;
logic [31:0] wb_p_ram_rdat;
logic [ 3:0] wb_p_ram_sel;

// XIP (MS_QSPI_XIP_CACHE)
(* keep *) logic        wb_p_xip_cyc;
(* keep *) logic        wb_p_xip_stb;
(* keep *) logic        wb_p_xip_ack;
(* keep *) logic        wb_p_xip_we;
(* keep *) logic [31:0] wb_p_xip_adr;
(* keep *) logic [31:0] wb_p_xip_wdat;
(* keep *) logic [31:0] wb_p_xip_rdat;
(* keep *) logic [ 3:0] wb_p_xip_sel;

(* keep *) logic        xip_hsel;
(* keep *) logic [31:0] xip_haddr;
(* keep *) logic [ 1:0] xip_htrans;
(* keep *) logic        xip_hwrite;
(* keep *) logic        xip_hready;
(* keep *) logic        xip_hreadyout;
(* keep *) logic [31:0] xip_hrdata;

// PSRAM (EF_PSRAM_CTRL)
(* keep *) logic        wb_p_psram_cyc;
(* keep *) logic        wb_p_psram_stb;
(* keep *) logic        wb_p_psram_ack;
(* keep *) logic        wb_p_psram_we;
(* keep *) logic [31:0] wb_p_psram_adr;
(* keep *) logic [31:0] wb_p_psram_wdat;
(* keep *) logic [31:0] wb_p_psram_rdat;
(* keep *) logic [ 3:0] wb_p_psram_sel;

(* keep *) logic        psram_hsel;
(* keep *) logic [31:0] psram_haddr;
(* keep *) logic [ 1:0] psram_htrans;
(* keep *) logic        psram_hwrite;
(* keep *) logic [ 2:0] psram_hsize;
(* keep *) logic [31:0] psram_hwdata;
(* keep *) logic        psram_hready;
(* keep *) logic        psram_hreadyout;
(* keep *) logic [31:0] psram_hrdata;

// UART
(* keep *) logic        wb_p_uart_cyc;
(* keep *) logic        wb_p_uart_stb;
(* keep *) logic        wb_p_uart_ack;
(* keep *) logic        wb_p_uart_we;
(* keep *) logic [31:0] wb_p_uart_adr;
(* keep *) logic [31:0] wb_p_uart_wdat;
(* keep *) logic [31:0] wb_p_uart_rdat;
(* keep *) logic [ 3:0] wb_p_uart_sel;

logic uart_irq;

// Interrupts
logic        timer_irq;


//   mmmm
//  #"   " m   m  m mm    mmm
//  "#mmm  "m m"  #"  #  #"  "
//      "#  #m#   #   #  #
//  "mmm#"  "#    #   #  "#mm"
//          m"
//         ""
//##################################

logic [ 4:0] async_in;
logic [ 4:0] async_meta_r;
logic [ 4:0] async_sync_r;
logic [ 9:0] gpi_meta_r;
logic [ 9:0] gpi_sync_r;

logic        en_frv1_s;
logic        en_frv4ccx_s;
logic        en_frv8_s;
logic        en_frv1csr_s;
logic        ext_irq_s;

assign async_in = {ext_irq_i, en_frv1csr_i, en_frv8_i, en_frv4ccx_i, en_frv1_i};

always_ff @(posedge clk_i) begin
  async_meta_r  <= async_in;
  async_sync_r  <= async_meta_r;
  gpi_meta_r    <= gpi_i;
  gpi_sync_r    <= gpi_meta_r;
end

assign {ext_irq_s, en_frv1csr_s, en_frv8_s, en_frv4ccx_s, en_frv1_s} = async_sync_r;


// mmmmm           m             mmm           mmm  ""#    #
// #   "#  mmm   mm#mm          #            m"   "   #    #   m
// #mmmm" #   "    #            ##           #        #    # m"
// #   "m  """m    #           #  #m#        #        #    #"#
// #    " "mmm"    "mm         "#mm#m         "mmm"   "mm  #  "m
//
//################################################################

logic [4:0] rst_delay_cnt;
logic       rst_dly_n;
logic       rst_sync_n;

reset_sync i_reset_sync (
  .clk_i          ( clk_i       ),
  .async_reset_on ( rst_in      ),
  .sync_reset_on  ( rst_sync_n  )
);

always_ff @(posedge clk_i or negedge rst_sync_n) begin
  if (!rst_sync_n) begin
    rst_delay_cnt <= '0;
    rst_dly_n     <= 1'b0;
  end else begin
    if (rst_delay_cnt != 5'd15)
      rst_delay_cnt <= rst_delay_cnt + 1'b1;
    else
      rst_dly_n <= 1'b1;
  end
end

assign rst_wb_n           = rst_sync_n;
assign rst_p_n            = rst_sync_n;
assign rst_c_frv_1_n      = rst_dly_n;
assign rst_c_frv_4ccx_n   = rst_dly_n;
assign rst_c_frv_8_n      = rst_dly_n;
assign rst_c_frv_1csr_n   = rst_dly_n;

// Bus and peripherals not gated
assign clk_wb = clk_i;
assign clk_p  = clk_i;

//  mmm    mmmm
// #"  "  #" "#
// #      #   #
// "#mm"  "#m"#
//         m  #
//          ""
//###############


always_ff @(posedge clk_i) begin
  if (~rst_sync_n) begin
    en_frv1_sync_r      <= 1'b1;
    en_frv4ccx_sync_r   <= 1'b1;
    en_frv8_sync_r      <= 1'b1;
    en_frv1csr_sync_r   <= 1'b1;
   end else begin
    if (en_frv1_s)    en_frv1_sync_r <= 1'b1;
    else              en_frv1_sync_r <= en_frv1_sync_r & wb_c_frv_1_stb;
    if (en_frv4ccx_s) en_frv4ccx_sync_r <= 1'b1;
    else              en_frv4ccx_sync_r <= en_frv4ccx_sync_r & wb_c_frv_4ccx_stb;
    if (en_frv8_s)    en_frv8_sync_r <= 1'b1;
    else              en_frv8_sync_r <= en_frv8_sync_r & wb_c_frv_8_stb;
    if (en_frv1csr_s) en_frv1csr_sync_r <= 1'b1;
    else              en_frv1csr_sync_r <= en_frv1csr_sync_r & wb_c_frv_1csr_stb;
  end
end

logic [N_CORES-1:0] cg_enables;
logic [N_CORES-1:0] cg_clks;

assign cg_enables = { en_frv1_sync_r,
                      en_frv4ccx_sync_r,
                      en_frv8_sync_r,
                      en_frv1csr_sync_r };

assign {  clk_c_frv_1,
          clk_c_frv_4ccx,
          clk_c_frv_8,
          clk_c_frv_1csr } = cg_clks;


genvar i;
generate
  for (i = 0; i < N_CORES; i = i + 1) begin : i_cg
    clk_gate i_clk_gate (
    `ifdef USE_POWER_PINS
      .VDD  ( VDD             ),
      .VSS  ( VSS             ),
    `endif
      .clk_i  ( clk_i         ),
      .en_i   ( cg_enables[i] ),
      .gclk_o ( cg_clks[i]    )
    );
  end
endgenerate


//   mmmmm
//     #    m mm   mmmm
//     #    #"  "  #   "
//     #    #       """m
//   mm#mm  #      "mmm#"
//
//##########################

// Pending flat set by rising clock edge. Firmware writes to clear it.

logic [2:0] irq_src;
logic [2:0] irq_src_d_r;
logic       irq_rise;

assign irq_src = {ext_irq_s, spi_irq, uart_irq};

always_ff @(posedge clk_p) begin
  if (~rst_p_n) begin
    irq_src_d_r <= '1;
  end else begin
    irq_src_d_r <= irq_src;
  end
end

assign irq_rise = |(irq_src & ~irq_src_d_r);

// 64-bit counter, increments every clk_p cycle. Firmware reads TIME_HI, TIME_LO, TIME_HI
// and retries if the two HI reads differ.

logic [63:0] time_r;

always_ff @(posedge clk_p) begin
  if (~rst_p_n) begin
    time_r <= '0;
  end else begin
    time_r <= time_r + 64'd1;
  end
end

// Divider: a tick every TIME_DIV cycles while TIME_DIV != 0. The tick
// sets Irqs.time_irq and the pending interrupt Irqs.timer_irq.

logic [31:0] time_div;
logic [31:0] time_cnt_r;
logic        time_run_r;
logic        time_tick;

always_ff @(posedge clk_p) begin
  if (~rst_p_n) begin
    time_run_r <= 1'b0;
    time_cnt_r <= '0;
  end else begin
    time_run_r <= (time_div != '0);
    if (~time_run_r || (time_cnt_r == 32'd1))
      time_cnt_r <= time_div;
    else
      time_cnt_r <= time_cnt_r - 32'd1;
  end
end

assign time_tick = time_run_r & (time_div != '0) & (time_cnt_r == 32'd1);


//
// mmmmm                  "           #                           ""#
// #   "#  mmm    m mm  mmm    mmmm   # mm    mmm    m mm   mmm     #     mmm
// #mmm#" #"  #   #"  "   #    #" "#  #"  #  #"  #   #"  " "   #    #    #   "
// #      #""""   #       #    #   #  #   #  #""""   #     m"""#    #     """m
// #      "#mm"   #     mm#mm  ##m#"  #   #  "#mm"   #     "mm"#    "mm  "mmm"
//                             #
//                             "
//##############################################################################



//   mmm   mmmm  mmmmm                  mmm           mmm  mmmmm  mmmmm   mmmm
// m"   " #"   " #   "#  mmm           #            m"   " #   "#   #    m"  "m
// #      "#mmm  #mmmm" #   "          ##           #   mm #mmm#"   #    #    #
// #          "# #   "m  """m         #  #m#        #    # #        #    #    #
//  "mmm" "mmm#" #    " "mmm"         "#mm#m         "mmm" #      mm#mm   #mm#

/* verilator lint_off PINCONNECTEMPTY */
CSR #(
  .USE_STALL ( 0 )
) i_CSR (
  .i_clk                          ( clk_p                 ),
  .i_rst_n                        ( rst_p_n               ),
  .i_wb_cyc                       ( wb_p_csr_cyc          ),
  .i_wb_stb                       ( wb_p_csr_stb          ),
  .o_wb_stall                     ( /* nc */              ),
  .i_wb_adr                       ( wb_p_csr_adr[5:0]     ),
  .i_wb_we                        ( wb_p_csr_we           ),
  .i_wb_dat                       ( wb_p_csr_wdat         ),
  .i_wb_sel                       ( wb_p_csr_sel          ),
  .o_wb_ack                       ( wb_p_csr_ack          ),
  .o_wb_err                       ( /* nc */              ),
  .o_wb_rty                       ( /* nc */              ),
  .o_wb_dat                       ( wb_p_csr_rdat         ),
  .i_GPI_gpi                      ( gpi_sync_r            ),
  .o_GPO_gpo                      ( gpo_o                 ),
  .o_GPOE_gpoe                    ( gpeo_o                ),
  .o_GPCS_gpcs                    ( gpcs_o                ),
  .o_GPSL_gpsl                    ( gpsl_o                ),
  .o_GPPU_gppu                    ( gppu_o                ),
  .o_GPPD_gppd                    ( gppd_o                ),
  .i_Irqs_uart_irq                ( uart_irq              ),
  .i_Irqs_spi_irq                 ( spi_irq               ),
  .i_Irqs_timer_irq_set           ( irq_rise | time_tick  ),
  .o_Irqs_timer_irq               ( timer_irq             ),
  .i_Irqs_ext_irq                 ( ext_irq_s             ),
  .i_Irqs_time_irq_set            ( time_tick             ),
  .o_Irqs_time_irq                ( /* nc */              ),
  .i_TIME_LO_time_lo              ( time_r[31:0]          ),
  .i_TIME_HI_time_hi              ( time_r[63:32]         ),
  .o_TIME_DIV_time_div            ( time_div              )
);

/* verilator lint_on PINCONNECTEMPTY */


//           mmmmmm mmmmmm         mmmm  mmmmm  mmmmm
//           #      #             #"   " #   "#   #
//           #mmmmm #mmmmm        "#mmm  #mmm#"   #
//           #      #                 "# #        #
//           #mmmmm #             "mmm#" #      mm#mm

EF_SPI_WB #(
  .CDW ( 8 ),
  .FAW ( 4 )
) i_EF_SPI_WB (
  `ifdef USE_POWER_PINS
  .vpwr   ( VDD             ),
  .vgnd   ( VSS             ),
  `endif
  .clk_i  ( clk_p           ),
  .rst_i  ( ~rst_p_n        ),
  .adr_i  ( wb_p_spi_adr    ),
  .dat_i  ( wb_p_spi_wdat   ),
  .dat_o  ( wb_p_spi_rdat   ),
  .sel_i  ( wb_p_spi_sel    ),
  .cyc_i  ( wb_p_spi_cyc    ),
  .stb_i  ( wb_p_spi_stb    ),
  .ack_o  ( wb_p_spi_ack    ),
  .we_i   ( wb_p_spi_we     ),
  .IRQ    ( spi_irq         ),
  .miso   ( spi_sdi_i       ),
  .mosi   ( spi_sdo_o       ),
  .csb    ( spi_cs_o        ),
  .sclk   ( spi_sck_o       )
);


//           m    m mmmmm  mmmmm          mmmm   mmmm  mmmmm  mmmmm
//            #  #    #    #   "#        m"  "m #"   " #   "#   #
//             ##     #    #mmm#"        #    # "#mmm  #mmm#"   #
//            m""m    #    #             #    #     "# #        #
//           m"  "m mm#mm  #              #mm#" "mmm#" #      mm#mm
//                                          #

/* verilator lint_off PINCONNECTEMPTY */
wb_to_ahb3lite i_wb_to_ahb3lite (
  .clk_i            ( clk_p           ),
  .rst_n_i          ( rst_p_n         ),
  // Wishbone; Note: suffix is invered in this ip
  .from_m_wb_adr_o  ( wb_p_xip_adr    ),
  .from_m_wb_sel_o  ( wb_p_xip_sel    ),
  .from_m_wb_we_o   ( wb_p_xip_we     ),
  .from_m_wb_dat_o  ( wb_p_xip_wdat   ),
  .from_m_wb_cyc_o  ( wb_p_xip_cyc    ),
  //.from_m_wb_stb_o  ( wb_p_xip_stb    ),
  .from_m_wb_stb_o  ( wb_p_xip_stb & wb_p_xip_cyc ), // arbiter does not gate stb with its grant
  .to_m_wb_ack_i    ( wb_p_xip_ack    ),
  .to_m_wb_err_i    ( /* nc */        ),
  .to_m_wb_dat_i    ( wb_p_xip_rdat   ),
  .from_m_wb_cti_o  ( 3'b0            ),
  .from_m_wb_bte_o  ( 2'b0            ),
  // to ahb3lite
  .mHSEL            ( xip_hsel        ),
  .mHSIZE           ( /* nc */        ),
  .mHRDATA          ( xip_hrdata      ),
  .mHRESP           ( 1'b0            ),
  .mHREADY          ( xip_hreadyout   ),
  .mHREADYOUT       ( xip_hready      ),
  .mHWRITE          ( xip_hwrite      ),
  .mHBURST          ( /* nc */        ),
  .mHADDR           ( xip_haddr       ),
  .mHTRANS          ( xip_htrans      ),
  .mHWDATA          ( /* nc */        ),
  .mHPROT           ( /* nc */        )
);

/* verilator lint_on PINCONNECTEMPTY */

MS_QSPI_XIP_CACHE_ahbl #(
  .NUM_LINES (  8 ),
  .LINE_SIZE ( 16 )
) i_MS_QSPI_XIP_CACHE_ahbl (
  // AHB-Lite Interface
  .HCLK       ( clk_p           ),
  .HRESETn    ( rst_p_n         ),
  .HSEL       ( xip_hsel        ),
  .HADDR      ( xip_haddr       ),
  .HTRANS     ( xip_htrans      ),
  .HWRITE     ( xip_hwrite      ),
  .HREADY     ( xip_hready      ),
  .HREADYOUT  ( xip_hreadyout   ),
  .HRDATA     ( xip_hrdata      ),
  // Quad I/O
  .sck        ( xip_sck_o       ),
  .ce_n       ( xip_cs_on       ),
  .din        ( xip_sd_i        ),
  .dout       ( xip_sd_o        ),
  .douten     ( xip_oen_o       )
);


//         mmmmm   mmmm  mmmmm    mm   m    m
//         #   "# #"   " #   "#   ##   ##  ##
//         #mmm#" "#mmm  #mmmm"  #  #  # ## #
//         #          "# #   "m  #mm#  # "" #
//         #      "mmm#" #    " #    # #    #

wb_ahbl_bridge i_psram_bridge (
  .clk_i      ( clk_p           ),
  .rst_in     ( rst_p_n         ),
  .wb_cyc_i   ( wb_p_psram_cyc  ),
  .wb_stb_i   ( wb_p_psram_stb  ),
  .wb_we_i    ( wb_p_psram_we   ),
  .wb_sel_i   ( wb_p_psram_sel  ),
  .wb_adr_i   ( wb_p_psram_adr  ),
  .wb_dat_i   ( wb_p_psram_wdat ),
  .wb_dat_o   ( wb_p_psram_rdat ),
  .wb_ack_o   ( wb_p_psram_ack  ),
  .HSEL       ( psram_hsel      ),
  .HADDR      ( psram_haddr     ),
  .HTRANS     ( psram_htrans    ),
  .HWRITE     ( psram_hwrite    ),
  .HSIZE      ( psram_hsize     ),
  .HWDATA     ( psram_hwdata    ),
  .HREADY     ( psram_hready    ),
  .HREADYOUT  ( psram_hreadyout ),
  .HRDATA     ( psram_hrdata    )
);

EF_PSRAM_CTRL_AHBL i_EF_PSRAM_CTRL_AHBL (
  .HCLK       ( clk_p           ),
  .HRESETn    ( rst_p_n         ),
  .HSEL       ( psram_hsel      ),
  .HADDR      ( psram_haddr     ),
  .HWDATA     ( psram_hwdata    ),
  .HTRANS     ( psram_htrans    ),
  .HSIZE      ( psram_hsize     ),
  .HWRITE     ( psram_hwrite    ),
  .HREADY     ( psram_hready    ),
  .HREADYOUT  ( psram_hreadyout ),
  .HRDATA     ( psram_hrdata    ),
  .sck        ( psram_sck_o     ),
  .ce_n       ( psram_cs_on     ),
  .din        ( psram_sd_i      ),
  .dout       ( psram_sd_o      ),
  .douten     ( psram_oen_o     )
);


//           m    m   mm   mmmmm mmmmmmm
//           #    #   ##   #   "#   #
//           #    #  #  #  #mmmm"   #
//           #    #  #mm#  #   "m   #
//           "mmmm" #    # #    "   #

EF_UART_WB #(
  .SC    ( 8 ),
  .MDW   ( 9 ),
  .GFLEN ( 8 ),
  .FAW   ( 4 )
) i_uart (
  `ifdef USE_POWER_PINS
  .vpwr   ( VDD             ),
  .vgnd   ( VSS             ),
  `endif
  .clk_i  ( clk_p           ),
  .rst_i  ( ~rst_p_n        ),
  .adr_i  ( wb_p_uart_adr   ),
  .dat_i  ( wb_p_uart_wdat  ),
  .dat_o  ( wb_p_uart_rdat  ),
  .sel_i  ( wb_p_uart_sel   ),
  .cyc_i  ( wb_p_uart_cyc   ),
  .stb_i  ( wb_p_uart_stb   ),
  .ack_o  ( wb_p_uart_ack   ),
  .we_i   ( wb_p_uart_we    ),
  .IRQ    ( uart_irq        ),
  .rx     ( uart_rx_i       ),
  .tx     ( uart_tx_o       )
);


//          mmmmm    mm   m    m
//          #   "#   ##   ##  ##
//          #mmmm"  #  #  # ## #
//          #   "m  #mm#  # "" #
//          #    " #    # #    #
//

wb_ram #( .DEPTH( RAM_DEPTH ) ) i_wb_ram (
  `ifdef USE_POWER_PINS
  .VDD      ( VDD           ),
  .VSS      ( VSS           ),
  `endif
  .clk_i    ( clk_p         ),
  .rst_in   ( rst_wb_n      ),
  // Wishbone
  .wb_stb_i ( wb_p_ram_stb  ),
  .wb_cyc_i ( wb_p_ram_cyc  ),
  .wb_we_i  ( wb_p_ram_we   ),
  .wb_ack_o ( wb_p_ram_ack  ),
  .wb_sel_i ( wb_p_ram_sel  ),
  .wb_dat_i ( wb_p_ram_wdat ),
  .wb_adr_i ( wb_p_ram_adr[$clog2(RAM_DEPTH)+1:2]), // word address
  .wb_dat_o ( wb_p_ram_rdat )
);

//
//   mmm                  m                  ""#    ""#
// m"   "  mmm   m mm   mm#mm   m mm   mmm     #      #     mmm    m mm
// #      #" "#  #"  #    #     #"  " #" "#    #      #    #"  #   #"  "
// #      #   #  #   #    #     #     #   #    #      #    #""""   #
//  "mmm" "#m#"  #   #    "mm   #     "#m#"    "mm    "mm  "#mm"   #
//
//########################################################################


frv_1 i_frv_1 (
  `ifdef USE_POWER_PINS
  .VDD           ( VDD                  ),
  .VSS           ( VSS                  ),
  `endif
  .clk_i         ( clk_c_frv_1          ),
  .rst_in        ( rst_c_frv_1_n        ),
  // imem
  .wb_imem_stb_o ( wb_c_frv_1_imem_stb  ),
  .wb_imem_cyc_o ( wb_c_frv_1_imem_cyc  ),
  .wb_imem_adr_o ( wb_c_frv_1_imem_adr  ),
  .wb_imem_dat_i ( wb_c_frv_1_imem_rdat ),
  .wb_imem_ack_i ( wb_c_frv_1_imem_ack  ),
  // dmem
  .wb_dmem_cyc_o ( wb_c_frv_1_dmem_cyc  ),
  .wb_dmem_stb_o ( wb_c_frv_1_dmem_stb  ),
  .wb_dmem_we_o  ( wb_c_frv_1_dmem_we   ),
  .wb_dmem_ack_i ( wb_c_frv_1_dmem_ack  ),
  .wb_dmem_be_o  ( wb_c_frv_1_dmem_be   ),
  .wb_dmem_dat_i ( wb_c_frv_1_dmem_rdat ),
  .wb_dmem_adr_o ( wb_c_frv_1_dmem_adr  ),
  .wb_dmem_dat_o ( wb_c_frv_1_dmem_wdat )
);

frv_4ccx i_frv_4ccx (
  `ifdef USE_POWER_PINS
  .VDD           ( VDD                     ),
  .VSS           ( VSS                     ),
  `endif
  .clk_i         ( clk_c_frv_4ccx          ),
  .rst_in        ( rst_c_frv_4ccx_n        ),
  // imem
  .wb_imem_stb_o ( wb_c_frv_4ccx_imem_stb  ),
  .wb_imem_cyc_o ( wb_c_frv_4ccx_imem_cyc  ),
  .wb_imem_adr_o ( wb_c_frv_4ccx_imem_adr  ),
  .wb_imem_dat_i ( wb_c_frv_4ccx_imem_rdat ),
  .wb_imem_ack_i ( wb_c_frv_4ccx_imem_ack  ),
  // dmem
  .wb_dmem_cyc_o ( wb_c_frv_4ccx_dmem_cyc  ),
  .wb_dmem_stb_o ( wb_c_frv_4ccx_dmem_stb  ),
  .wb_dmem_we_o  ( wb_c_frv_4ccx_dmem_we   ),
  .wb_dmem_ack_i ( wb_c_frv_4ccx_dmem_ack  ),
  .wb_dmem_be_o  ( wb_c_frv_4ccx_dmem_be   ),
  .wb_dmem_dat_i ( wb_c_frv_4ccx_dmem_rdat ),
  .wb_dmem_adr_o ( wb_c_frv_4ccx_dmem_adr  ),
  .wb_dmem_dat_o ( wb_c_frv_4ccx_dmem_wdat ),

  .ccx_rs_a_o    ( ccx4_rs_a_o             ),
  .ccx_rs_b_o    ( ccx4_rs_b_o             ),
  .ccx_res_i     ( ccx4_res_i              ),
  .ccx_sel_o     ( ccx4_sel_o              ),
  .ccx_req_o     ( ccx4_req_o              ),
  .ccx_resp_i    ( ccx4_resp_i             )
);

frv_8 i_frv_8 (
  `ifdef USE_POWER_PINS
  .VDD           ( VDD                  ),
  .VSS           ( VSS                  ),
  `endif
  .clk_i         ( clk_c_frv_8          ),
  .rst_in        ( rst_c_frv_8_n        ),
  // imem
  .wb_imem_stb_o ( wb_c_frv_8_imem_stb  ),
  .wb_imem_cyc_o ( wb_c_frv_8_imem_cyc  ),
  .wb_imem_adr_o ( wb_c_frv_8_imem_adr  ),
  .wb_imem_dat_i ( wb_c_frv_8_imem_rdat ),
  .wb_imem_ack_i ( wb_c_frv_8_imem_ack  ),
  // dmem
  .wb_dmem_cyc_o ( wb_c_frv_8_dmem_cyc  ),
  .wb_dmem_stb_o ( wb_c_frv_8_dmem_stb  ),
  .wb_dmem_we_o  ( wb_c_frv_8_dmem_we   ),
  .wb_dmem_ack_i ( wb_c_frv_8_dmem_ack  ),
  .wb_dmem_be_o  ( wb_c_frv_8_dmem_be   ),
  .wb_dmem_dat_i ( wb_c_frv_8_dmem_rdat ),
  .wb_dmem_adr_o ( wb_c_frv_8_dmem_adr  ),
  .wb_dmem_dat_o ( wb_c_frv_8_dmem_wdat )
);

frv_1csr i_frv_1csr (
  `ifdef USE_POWER_PINS
  .VDD           ( VDD                     ),
  .VSS           ( VSS                     ),
  `endif
  .clk_i         ( clk_c_frv_1csr          ),
  .rst_in        ( rst_c_frv_1csr_n        ),
  .tirq_i        ( timer_irq               ),
  .trap_o        ( trap_o                  ),
  // imem
  .wb_imem_stb_o ( wb_c_frv_1csr_imem_stb  ),
  .wb_imem_cyc_o ( wb_c_frv_1csr_imem_cyc  ),
  .wb_imem_adr_o ( wb_c_frv_1csr_imem_adr  ),
  .wb_imem_dat_i ( wb_c_frv_1csr_imem_rdat ),
  .wb_imem_ack_i ( wb_c_frv_1csr_imem_ack  ),
  // dmem
  .wb_dmem_cyc_o ( wb_c_frv_1csr_dmem_cyc  ),
  .wb_dmem_stb_o ( wb_c_frv_1csr_dmem_stb  ),
  .wb_dmem_we_o  ( wb_c_frv_1csr_dmem_we   ),
  .wb_dmem_ack_i ( wb_c_frv_1csr_dmem_ack  ),
  .wb_dmem_be_o  ( wb_c_frv_1csr_dmem_be   ),
  .wb_dmem_dat_i ( wb_c_frv_1csr_dmem_rdat ),
  .wb_dmem_adr_o ( wb_c_frv_1csr_dmem_adr  ),
  .wb_dmem_dat_o ( wb_c_frv_1csr_dmem_wdat )
);


// mmmmm           m
//   #    m mm   mm#mm   mmm    m mm   mmm    mmm   m mm
//   #    #"  #    #    #"  #   #"  " #"  "  #" "#  #"  #
//   #    #   #    #    #""""   #     #      #   #  #   #
// mm#mm  #   #    "mm  "#mm"   #     "#mm"  "#m#"  #   #
//
//#########################################################

/* verilator lint_off PINCONNECTEMPTY */
wb_intercon i_wb_intercon (
  .wb_clk_i             ( clk_wb              ),
  .wb_rst_i             ( ~rst_wb_n           ),
  //
  .wb_frv1_adr_i        ( wb_c_frv_1_adr      ),
  .wb_frv1_dat_i        ( wb_c_frv_1_wdat     ),
  .wb_frv1_sel_i        ( wb_c_frv_1_be       ),
  .wb_frv1_we_i         ( wb_c_frv_1_we       ),
  .wb_frv1_cyc_i        ( wb_c_frv_1_cyc      ),
  .wb_frv1_stb_i        ( wb_c_frv_1_stb      ),
  .wb_frv1_cti_i        ( 3'b0                ),
  .wb_frv1_bte_i        ( 2'b0                ),
  .wb_frv1_rdt_o        ( wb_c_frv_1_rdat     ),
  .wb_frv1_ack_o        ( wb_c_frv_1_ack      ),
  .wb_frv1_err_o        ( /* nc */            ),
  .wb_frv1_rty_o        ( /* nc */            ),
  //
  .wb_frv4ccx_adr_i     ( wb_c_frv_4ccx_adr   ),
  .wb_frv4ccx_dat_i     ( wb_c_frv_4ccx_wdat  ),
  .wb_frv4ccx_sel_i     ( wb_c_frv_4ccx_be    ),
  .wb_frv4ccx_we_i      ( wb_c_frv_4ccx_we    ),
  .wb_frv4ccx_cyc_i     ( wb_c_frv_4ccx_cyc   ),
  .wb_frv4ccx_stb_i     ( wb_c_frv_4ccx_stb   ),
  .wb_frv4ccx_cti_i     ( 3'b0                ),
  .wb_frv4ccx_bte_i     ( 2'b0                ),
  .wb_frv4ccx_rdt_o     ( wb_c_frv_4ccx_rdat  ),
  .wb_frv4ccx_ack_o     ( wb_c_frv_4ccx_ack   ),
  .wb_frv4ccx_err_o     ( /* nc */            ),
  .wb_frv4ccx_rty_o     ( /* nc */            ),
  //
  .wb_frv8_adr_i        ( wb_c_frv_8_adr      ),
  .wb_frv8_dat_i        ( wb_c_frv_8_wdat     ),
  .wb_frv8_sel_i        ( wb_c_frv_8_be       ),
  .wb_frv8_we_i         ( wb_c_frv_8_we       ),
  .wb_frv8_cyc_i        ( wb_c_frv_8_cyc      ),
  .wb_frv8_stb_i        ( wb_c_frv_8_stb      ),
  .wb_frv8_cti_i        ( 3'b0                ),
  .wb_frv8_bte_i        ( 2'b0                ),
  .wb_frv8_rdt_o        ( wb_c_frv_8_rdat     ),
  .wb_frv8_ack_o        ( wb_c_frv_8_ack      ),
  .wb_frv8_err_o        ( /* nc */            ),
  .wb_frv8_rty_o        ( /* nc */            ),
  //
  .wb_frv1csr_adr_i     ( wb_c_frv_1csr_adr   ),
  .wb_frv1csr_dat_i     ( wb_c_frv_1csr_wdat  ),
  .wb_frv1csr_sel_i     ( wb_c_frv_1csr_be    ),
  .wb_frv1csr_we_i      ( wb_c_frv_1csr_we    ),
  .wb_frv1csr_cyc_i     ( wb_c_frv_1csr_cyc   ),
  .wb_frv1csr_stb_i     ( wb_c_frv_1csr_stb   ),
  .wb_frv1csr_cti_i     ( 3'b0                ),
  .wb_frv1csr_bte_i     ( 2'b0                ),
  .wb_frv1csr_rdt_o     ( wb_c_frv_1csr_rdat  ),
  .wb_frv1csr_ack_o     ( wb_c_frv_1csr_ack   ),
  .wb_frv1csr_err_o     ( /* nc */            ),
  .wb_frv1csr_rty_o     ( /* nc */            ),
  //
  .wb_xip_adr_o         ( wb_p_xip_adr        ),
  .wb_xip_dat_o         ( wb_p_xip_wdat       ),
  .wb_xip_sel_o         ( wb_p_xip_sel        ),
  .wb_xip_we_o          ( wb_p_xip_we         ),
  .wb_xip_cyc_o         ( wb_p_xip_cyc        ),
  .wb_xip_stb_o         ( wb_p_xip_stb        ),
  .wb_xip_cti_o         ( /* nc */            ),
  .wb_xip_bte_o         ( /* nc */            ),
  .wb_xip_rdt_i         ( wb_p_xip_rdat       ),
  .wb_xip_ack_i         ( wb_p_xip_ack        ),
  .wb_xip_err_i         ( 1'b0                ),
  .wb_xip_rty_i         ( 1'b0                ),
  //
  .wb_psram_adr_o       ( wb_p_psram_adr      ),
  .wb_psram_dat_o       ( wb_p_psram_wdat     ),
  .wb_psram_sel_o       ( wb_p_psram_sel      ),
  .wb_psram_we_o        ( wb_p_psram_we       ),
  .wb_psram_cyc_o       ( wb_p_psram_cyc      ),
  .wb_psram_stb_o       ( wb_p_psram_stb      ),
  .wb_psram_cti_o       ( /* nc */            ),
  .wb_psram_bte_o       ( /* nc */            ),
  .wb_psram_rdt_i       ( wb_p_psram_rdat     ),
  .wb_psram_ack_i       ( wb_p_psram_ack      ),
  .wb_psram_err_i       ( 1'b0                ),
  .wb_psram_rty_i       ( 1'b0                ),
  //
  .wb_ram_adr_o         ( wb_p_ram_adr        ),
  .wb_ram_dat_o         ( wb_p_ram_wdat       ),
  .wb_ram_sel_o         ( wb_p_ram_sel        ),
  .wb_ram_we_o          ( wb_p_ram_we         ),
  .wb_ram_cyc_o         ( wb_p_ram_cyc        ),
  .wb_ram_stb_o         ( wb_p_ram_stb        ),
  .wb_ram_cti_o         ( /* nc */            ),
  .wb_ram_bte_o         ( /* nc */            ),
  .wb_ram_rdt_i         ( wb_p_ram_rdat       ),
  .wb_ram_ack_i         ( wb_p_ram_ack        ),
  .wb_ram_err_i         ( 1'b0                ),
  .wb_ram_rty_i         ( 1'b0                ),
  //
  .wb_uart_adr_o        ( wb_p_uart_adr       ),
  .wb_uart_dat_o        ( wb_p_uart_wdat      ),
  .wb_uart_sel_o        ( wb_p_uart_sel       ),
  .wb_uart_we_o         ( wb_p_uart_we        ),
  .wb_uart_cyc_o        ( wb_p_uart_cyc       ),
  .wb_uart_stb_o        ( wb_p_uart_stb       ),
  .wb_uart_cti_o        ( /* nc */            ),
  .wb_uart_bte_o        ( /* nc */            ),
  .wb_uart_rdt_i        ( wb_p_uart_rdat      ),
  .wb_uart_ack_i        ( wb_p_uart_ack       ),
  .wb_uart_err_i        ( 1'b0                ),
  .wb_uart_rty_i        ( 1'b0                ),
  //
  .wb_spi_adr_o         ( wb_p_spi_adr        ),
  .wb_spi_dat_o         ( wb_p_spi_wdat       ),
  .wb_spi_sel_o         ( wb_p_spi_sel        ),
  .wb_spi_we_o          ( wb_p_spi_we         ),
  .wb_spi_cyc_o         ( wb_p_spi_cyc        ),
  .wb_spi_stb_o         ( wb_p_spi_stb        ),
  .wb_spi_cti_o         ( /* nc */            ),
  .wb_spi_bte_o         ( /* nc */            ),
  .wb_spi_rdt_i         ( wb_p_spi_rdat       ),
  .wb_spi_ack_i         ( wb_p_spi_ack        ),
  .wb_spi_err_i         ( 1'b0                ),
  .wb_spi_rty_i         ( 1'b0                ),
  //
  .wb_csrs_adr_o        ( wb_p_csr_adr        ),
  .wb_csrs_dat_o        ( wb_p_csr_wdat       ),
  .wb_csrs_sel_o        ( wb_p_csr_sel        ),
  .wb_csrs_we_o         ( wb_p_csr_we         ),
  .wb_csrs_cyc_o        ( wb_p_csr_cyc        ),
  .wb_csrs_stb_o        ( wb_p_csr_stb        ),
  .wb_csrs_cti_o        ( /* nc */            ),
  .wb_csrs_bte_o        ( /* nc */            ),
  .wb_csrs_rdt_i        ( wb_p_csr_rdat       ),
  .wb_csrs_ack_i        ( wb_p_csr_ack        ),
  .wb_csrs_err_i        ( 1'b0                ),
  .wb_csrs_rty_i        ( 1'b0                )
);
/* verilator lint_on PINCONNECTEMPTY */

endmodule

`default_nettype wire
