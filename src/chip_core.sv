// SPDX-FileCopyrightText: © 2026 Project Contributors
// SPDX-License-Identifier: Apache-2.0

`timescale 1ns/1ps
`default_nettype none

module chip_core #(
  parameter NUM_INPUT_PADS,
  parameter NUM_BIDIR_PADS,
  parameter NUM_ANALOG_PADS
  )(
  `ifdef USE_POWER_PINS
  inout  wire VDD,
  inout  wire VSS,
  `endif

  input  wire clk,       // clock
  input  wire rst_n,     // reset (active low)

  input  wire [NUM_INPUT_PADS-1:0] input_in,   // Input value
  output wire [NUM_INPUT_PADS-1:0] input_pu,   // Pull-up
  output wire [NUM_INPUT_PADS-1:0] input_pd,   // Pull-down

  input  wire [NUM_BIDIR_PADS-1:0] bidir_in,   // Input value
  output wire [NUM_BIDIR_PADS-1:0] bidir_out,  // Output value
  output wire [NUM_BIDIR_PADS-1:0] bidir_oe,   // Output enable
  output wire [NUM_BIDIR_PADS-1:0] bidir_cs,   // Input type (0=CMOS Buffer, 1=Schmitt Trigger)
  output wire [NUM_BIDIR_PADS-1:0] bidir_sl,   // Slew rate (0=fast, 1=slow)
  output wire [NUM_BIDIR_PADS-1:0] bidir_ie,   // Input enable
  output wire [NUM_BIDIR_PADS-1:0] bidir_pu,   // Pull-up
  output wire [NUM_BIDIR_PADS-1:0] bidir_pd,   // Pull-down

  inout  wire [NUM_ANALOG_PADS-1:0] analog  // Analog
);

// See here for usage: https://gf180mcu-pdk.readthedocs.io/en/latest/IPs/IO/gf180mcu_fd_io/digital.html

//  m     m   "
//  #  #  # mmm     m mm   mmm    mmm
//  " #"# #   #     #"  " #"  #  #   "
//   ## ##"   #     #     #""""   """m
//   #   #  mm#mm   #     "#mm"  "mmm"

logic         en_frv1;
logic         en_frv4ccx;
logic         en_frv8;
logic         en_frv1csr;

logic         ext_irq;
logic         trap;

logic         xip_cs_n;
logic         xip_sck;
logic [ 3:0]  xip_sdi;
logic [ 3:0]  xip_sdo;
logic [ 3:0]  xip_oen;

logic         psram_cs_n;
logic         psram_sck;
logic [ 3:0]  psram_sdi;
logic [ 3:0]  psram_sdo;
logic [ 3:0]  psram_oen;

logic         uart_tx;
logic         uart_rx;

logic [ 9:0]  gpi;
logic [ 9:0]  gpo;
logic [ 9:0]  gpeo;
logic [ 9:0]  gpcs;
logic [ 9:0]  gpsl;
logic [ 9:0]  gppu;
logic [ 9:0]  gppd;

logic         spi_cs;
logic         spi_sck;
logic         spi_sdo;
logic         spi_sdi;

logic [ 3:0]  ccx4_rs_a;
logic [ 3:0]  ccx4_rs_b;
logic [ 3:0]  ccx4_res;
logic [ 1:0]  ccx4_sel;
logic         ccx4_req;
logic         ccx4_resp;

//  m    m
//  ##  ##  mmm   mmmm
//  # ## # "   #  #" "#
//  # "" # m"""#  #   #
//  #    # "mm"#  ##m#"
//                #
//                "


// ### Enables: bidir_PAD[3:0], interrupt: bidir_PAD[4], trap: bidir_PAD[5]
// ########################################
 
//  - en_frv1, en_frv4ccx, en_frv8, en_frv1csr, int
assign bidir_oe[4:0]    = '0;                   // input
assign bidir_cs[4:0]    = '1;                   // schmitt trigger (async inputs)
assign bidir_sl[4:0]    = '0;                   // dont care
assign bidir_ie[4:0]    = '1;                   // input enable
assign bidir_pu[4:0]    = '0;                   // no pull up
assign bidir_pd[4:0]    = '1;                   // default: disabled / no interrupt
assign bidir_out[4:0]   = '0;
assign {ext_irq, en_frv1csr, en_frv8, en_frv4ccx, en_frv1} = bidir_in[4:0];
 
//  - trap
assign bidir_oe[5]      = pad_oe_en;            // output; high-Z in reset
assign bidir_cs[5]      = '0;                   // dont care; cmos buffer
assign bidir_sl[5]      = '1;                   // slow slew rate (not timing critical)
assign bidir_ie[5]      = '0;                   // input disable
assign bidir_pu[5]      = '0;                   // no pull up
assign bidir_pd[5]      = '1;                   // pull down: no trap while in reset
//assign bidir_in[5] dont care
assign bidir_out[5]     = trap;
 
 
// ### GPIO: bidir_PAD[13:6] (gpio[7:0]), bidir_PAD[25:24] (gpio[9:8])
// ########################################
assign bidir_oe[13:6]   = gpeo[7:0];            // prog. output enable
assign bidir_cs[13:6]   = gpcs[7:0];            // prog. type
assign bidir_sl[13:6]   = gpsl[7:0];            // prog. slew rate
assign bidir_ie[13:6]   = ~bidir_oe[13:6];      // input when not driving
assign bidir_pu[13:6]   = gppu[7:0];            // prog. pull up
assign bidir_pd[13:6]   = gppd[7:0];            // prog. pull down
assign bidir_out[13:6]  = gpo[7:0];
 
assign bidir_oe[25:24]  = gpeo[9:8];            // prog. output enable
assign bidir_cs[25:24]  = gpcs[9:8];            // prog. type
assign bidir_sl[25:24]  = gpsl[9:8];            // prog. slew rate
assign bidir_ie[25:24]  = ~bidir_oe[25:24];     // input when not driving
assign bidir_pu[25:24]  = gppu[9:8];            // prog. pull up
assign bidir_pd[25:24]  = gppd[9:8];            // prog. pull down
assign bidir_out[25:24] = gpo[9:8];
 
assign gpi = {bidir_in[25:24], bidir_in[13:6]};
 
 
// ### SPI: bidir_PAD[17:14]
// ########################################
 
// - cs [14], sck [15], sdo [16]
assign bidir_oe[16:14]  = {3{pad_oe_en}};       // output; high-Z in reset
assign bidir_cs[16:14]  = '0;                   // dont care; cmos buffer
assign bidir_sl[16:14]  = 3'b001;               // cs: slow; sck, sdo: fast
assign bidir_ie[16:14]  = '0;                   // input disable
assign bidir_pu[16:14]  = 3'b001;               // cs: pull up (deselected when undriven)
assign bidir_pd[16:14]  = 3'b010;               // sck: pull down (idle low)
//assign bidir_in[16:14] dont care
assign bidir_out[16:14] = {spi_sdo, spi_sck, spi_cs};
 
// - sdi
assign bidir_oe[17]     = '0;                   // input
assign bidir_cs[17]     = '0;                   // cmos buffer (timing critical)
assign bidir_sl[17]     = '0;                   // dont care
assign bidir_ie[17]     = '1;                   // input enable
assign bidir_pu[17]     = '1;                   // pull up: MISO is high-Z when not selected
assign bidir_pd[17]     = '0;                   // no pull down
assign bidir_out[17]    = '0;
assign spi_sdi          = bidir_in[17];
 
 
// ### XIP: bidir_PAD[23:18]
// ########################################
 
//  - xip_cs_n [18], xip_sck [19]
assign bidir_oe[19:18]  = '1;                   // output TODO: check ifhigh-z ok; & {2{pad_oe_en}};
assign bidir_cs[19:18]  = '0;                   // dont care; cmos buffer
assign bidir_sl[19:18]  = '0;                   // fast slew rate
assign bidir_ie[19:18]  = '0;                   // input disable
assign bidir_pu[19:18]  = '0; // TODO 2'b01;                // cs_n: pull up (deselected when undriven)
assign bidir_pd[19:18]  = '0; // TODO 2'b10;                // sck: pull down (idle low, mode 0)
//assign bidir_in[19:18] dont care
assign bidir_out[19:18] = {xip_sck, xip_cs_n};
 
//  - xip_sd i/o
assign bidir_cs[23:20]  = '0;                   // cmos buffer (timing critical)
assign bidir_sl[23:20]  = '0;                   // fast slew rate
assign bidir_pu[23:20]  = '1;                   // pull up
assign bidir_pd[23:20]  = '0;                   // no pull down
 
assign bidir_oe[23:20]  = xip_oen; // TODO & {4{pad_oe_en}};     // output enable; high-Z in reset
assign bidir_ie[23:20]  = ~bidir_oe[23:20];     // input: ~output (IE=OE=1 disallowed)
assign bidir_out[23:20] = xip_sdo;              // output data
assign xip_sdi          = bidir_in[23:20];      // input data
 
 
// ### CCX: input_PAD[3:0], bidir_PAD[45:34]
// ########################################
 
//  - ccx4_res (bit order reversed on the pads)
assign input_pu[3:0]    = '0;                   // no pull up
assign input_pd[3:0]    = '1;                   // pull down: defined if coprocessor absent
assign ccx4_res         = {input_in[0], input_in[1], input_in[2], input_in[3]};
 
//  - ccx4_sel (bit order reversed on the pads)
assign bidir_oe[45:44]  = {2{pad_oe_en}};       // output; high-Z in reset
assign bidir_cs[45:44]  = '0;                   // dont care; cmos buffer
assign bidir_sl[45:44]  = '0;                   // fast slew rate
assign bidir_ie[45:44]  = '0;                   // input disable
assign bidir_pu[45:44]  = '0;                   // no pull (dont care while req inactive)
assign bidir_pd[45:44]  = '0;                   // no pull
//assign bidir_in[45:44] dont care
assign bidir_out[45:44] = {ccx4_sel[0], ccx4_sel[1]};
 
//  - ccx4_req
assign bidir_oe[43]     = pad_oe_en;            // output; high-Z in reset
assign bidir_cs[43]     = '0;                   // dont care; cmos buffer
assign bidir_sl[43]     = '0;                   // fast slew rate
assign bidir_ie[43]     = '0;                   // input disable
assign bidir_pu[43]     = '0;                   // no pull up
assign bidir_pd[43]     = '1;                   // pull down: no request while in reset (active high)
//assign bidir_in[43] dont care
assign bidir_out[43]    = ccx4_req;
 
//  - ccx4_resp
assign bidir_oe[42]     = '0;                   // input
assign bidir_cs[42]     = '0;                   // cmos buffer
assign bidir_sl[42]     = '0;                   // dont care
assign bidir_ie[42]     = '1;                   // input enable
assign bidir_pu[42]     = '0;                   // no pull up
assign bidir_pd[42]     = '1;                   // pull down: defined if coprocessor absent (active high)
assign bidir_out[42]    = '0;
assign ccx4_resp        = bidir_in[42];
 
//  - ccx4_rs_a, ccx4_rs_b (bit order reversed on the pads)
assign bidir_oe[41:34]  = {8{pad_oe_en}};       // output; high-Z in reset
assign bidir_cs[41:34]  = '0;                   // dont care; cmos buffer
assign bidir_sl[41:34]  = '0;                   // fast slew rate
assign bidir_ie[41:34]  = '0;                   // input disable
assign bidir_pu[41:34]  = '0;                   // no pull (dont care while req inactive)
assign bidir_pd[41:34]  = '0;                   // no pull
//assign bidir_in[41:34] dont care
assign bidir_out[41:34] = { ccx4_rs_a[0], ccx4_rs_a[1], ccx4_rs_a[2], ccx4_rs_a[3],
                            ccx4_rs_b[0], ccx4_rs_b[1], ccx4_rs_b[2], ccx4_rs_b[3] };
 
 
// ### UART: bidir_PAD[33:32]
// ########################################
 
// - rx
assign bidir_oe[33]     = '0;                   // input
assign bidir_cs[33]     = '1;                   // schmitt trigger (async, slow)
assign bidir_sl[33]     = '0;                   // dont care
assign bidir_ie[33]     = '1;                   // input enable
assign bidir_pu[33]     = '1;                   // pull up (idle high)
assign bidir_pd[33]     = '0;                   // no pull down
assign bidir_out[33]    = '0;
assign uart_rx          = bidir_in[33];
 
// - tx
assign bidir_oe[32]     = pad_oe_en;            // output; high-Z in reset
assign bidir_cs[32]     = '0;                   // dont care; cmos buffer
assign bidir_sl[32]     = '1;                   // slow slew rate
assign bidir_ie[32]     = '0;                   // input disable
assign bidir_pu[32]     = '1;                   // pull up: line idle while in reset
assign bidir_pd[32]     = '0;                   // no pull down
//assign bidir_in[32] dont care
assign bidir_out[32]    = uart_tx;
 
 
// ### PSRAM: bidir_PAD[31:26]
// ########################################
 
//  - psram_cs_n [31], psram_sck [30]
assign bidir_oe[31:30]  = {2{pad_oe_en}};       // output; high-Z in reset
assign bidir_cs[31:30]  = '0;                   // dont care; cmos buffer
assign bidir_sl[31:30]  = '0;                   // fast slew rate
assign bidir_ie[31:30]  = '0;                   // input disable
assign bidir_pu[31:30]  = 2'b10;                // cs_n: pull up (deselected when undriven)
assign bidir_pd[31:30]  = 2'b01;                // sck: pull down (idle low)
//assign bidir_in[31:30] dont care
assign bidir_out[31:30] = {psram_cs_n, psram_sck};
 
//  - psram_sd i/o (bit order reversed on the pads)
//    Weak pull-ups: in SPI mode (reset default) the controller drives only
//    sio0, so sio2/sio3 (WP#/HOLD# of serial SRAMs) must not float.
assign bidir_cs[29:26]  = '0;                   // cmos buffer
assign bidir_sl[29:26]  = '0;                   // fast slew rate
assign bidir_pu[29:26]  = '1;                   // pull up
assign bidir_pd[29:26]  = '0;                   // no pull down
 
assign bidir_oe[29:26]  = {psram_oen[0], psram_oen[1], psram_oen[2], psram_oen[3]}
                          & {4{pad_oe_en}};     // output enable; high-Z in reset
assign bidir_ie[29:26]  = ~bidir_oe[29:26];     // input: ~output (IE=OE=1 disallowed)
assign bidir_out[29:26] = {psram_sdo[0], psram_sdo[1], psram_sdo[2], psram_sdo[3]};
assign psram_sdi        = {bidir_in[26], bidir_in[27], bidir_in[28], bidir_in[29]};

// ### Unused inputs
// ########################################

logic _unused;
assign _unused = &{ 1'b0,
                    bidir_in[5], bidir_in[16:14], bidir_in[19:18],
                    bidir_in[45:43], bidir_in[41:34], bidir_in[32],
                    bidir_in[31:30] };




contour_soc i_contour_soc (
  `ifdef USE_POWER_PINS
  .VDD                ( VDD               ),
  .VSS                ( VSS               ),
  `endif
  .clk_i              ( clk               ),
  .rst_in             ( rst_n             ),
  // Enables
  .en_frv1_i          ( en_frv1           ),
  .en_frv4ccx_i       ( en_frv4ccx        ),
  .en_frv8_i          ( en_frv8           ),
  .en_frv1csr_i       ( en_frv1csr        ),
  // Interrupt / trap
  .ext_irq_i          ( ext_irq           ),
  .trap_o             ( trap              ),
  // XIP
  .xip_cs_on          ( xip_cs_n          ),
  .xip_sck_o          ( xip_sck           ),
  .xip_sd_i           ( xip_sdi           ),
  .xip_sd_o           ( xip_sdo           ),
  .xip_oen_o          ( xip_oen           ),
  // PSRAM
  .psram_cs_on        ( psram_cs_n        ),
  .psram_sck_o        ( psram_sck         ),
  .psram_sd_i         ( psram_sdi         ),
  .psram_sd_o         ( psram_sdo         ),
  .psram_oen_o        ( psram_oen         ),
  // FazyRV CCX
  .ccx4_rs_a_o        ( ccx4_rs_a         ),
  .ccx4_rs_b_o        ( ccx4_rs_b         ),
  .ccx4_res_i         ( ccx4_res          ),
  .ccx4_sel_o         ( ccx4_sel          ),
  .ccx4_req_o         ( ccx4_req          ),
  .ccx4_resp_i        ( ccx4_resp         ),
  // UART
  .uart_tx_o          ( uart_tx           ),
  .uart_rx_i          ( uart_rx           ),
  // GPIO
  .gpi_i              ( gpi               ),
  .gpo_o              ( gpo               ),
  .gpeo_o             ( gpeo              ),
  .gpcs_o             ( gpcs              ),
  .gpsl_o             ( gpsl              ),
  .gppu_o             ( gppu              ),
  .gppd_o             ( gppd              ),
  // SPI
  .spi_cs_o           ( spi_cs            ),
  .spi_sck_o          ( spi_sck           ),
  .spi_sdo_o          ( spi_sdo           ),
  .spi_sdi_i          ( spi_sdi           )
);


endmodule

`default_nettype wire
