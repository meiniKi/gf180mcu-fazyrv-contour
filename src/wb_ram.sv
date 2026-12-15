// Copyright (c) 2026 Meinhard Kissich
// SPDX-License-Identifier: MIT
// -----------------------------------------------------------------------------
// File  :  wb_ram.sv
// Usage :  Wishbone wrapper for RAM primitives
//
// Param
//  - DEPTH     Number of 32-bit words; multiple of 1024 (one ram1024x32 bank
//              per 1024 words, i.e., per 4 KiB).
//
// Ports
//  - clk_i     Clock input
//  - rst_in    Reset low active
//
//  - wb_stb_i  Wishbone interface
//  - wb_cyc_i
//  - wb_we_i
//  - wb_ack_o
//  - wb_sel_i
//  - wb_dat_i
//  - wb_adr_i  <- word address
//  - wb_dat_o
// -----------------------------------------------------------------------------

`timescale 1ns/1ps
`default_nettype none

module wb_ram #(
  parameter DEPTH=1024
) (
  `ifdef USE_POWER_PINS
  inout  wire                           VDD,
  inout  wire                           VSS,
  `endif
  input  logic                          clk_i,
  input  logic                          rst_in,
  // wishbone
  input  logic                          wb_stb_i,
  input  logic                          wb_cyc_i,
  input  logic                          wb_we_i,
  output logic                          wb_ack_o,
  input  logic [3:0]                    wb_sel_i,
  input  logic [31:0]                   wb_dat_i,
  input  logic [$clog2(DEPTH)-1:0]      wb_adr_i, // word address
  output logic [31:0]                   wb_dat_o
);

localparam int NR_INSTANCES  = (DEPTH + 1023) / 1024;
localparam int BANK_SEL_BITS = (NR_INSTANCES > 1) ? $clog2(NR_INSTANCES) : 1;

logic [31:0]              wb_rdat_bank [0:NR_INSTANCES-1];
logic [NR_INSTANCES-1:0]  wb_we_bank;
logic [BANK_SEL_BITS-1:0] bank_sel;
logic [BANK_SEL_BITS-1:0] bank_sel_r;
logic                     wb_ack_r;

generate
  if (NR_INSTANCES > 1) begin : gen_bank_sel
    assign bank_sel = wb_adr_i[10 +: BANK_SEL_BITS];
  end else begin : gen_no_bank_sel
    assign bank_sel = '0;
  end
endgenerate

// Write only once per transfer (not again in the ack cycle)
logic wb_we;
assign wb_we = wb_cyc_i & wb_stb_i & wb_we_i & ~wb_ack_r;

// The macro output belongs to the address sampled at the last edge,
// so select the bank with the registered select as well.
always_ff @(posedge clk_i) begin
  bank_sel_r <= bank_sel;
end

assign wb_dat_o = wb_rdat_bank[bank_sel_r];

// Memory macros
genvar i;
generate
  for (i = 0; i < NR_INSTANCES; i++) begin : gen_ram_bank
    assign wb_we_bank[i] = wb_we & (bank_sel == i);

    ram1024x32 i_ram1024x32 (
      `ifdef USE_POWER_PINS
      .VDD   ( VDD ),
      .VSS   ( VSS ),
      `endif
      .clk_i ( clk_i            ),
      .cen_i ( ~rst_in          ),
      .wen_i ( wb_we_bank[i]    ),
      .sel_i ( wb_sel_i         ),
      .adr_i ( wb_adr_i[9:0]    ),
      .dat_i ( wb_dat_i         ),
      .dat_o ( wb_rdat_bank[i]  )
    );
  end
endgenerate

// Wishbone logic
// Classic single-cycle ack: do not re-acknowledge the still asserted
// request in the cycle in which the master samples the ack.
always_ff @(posedge clk_i) begin
  if (~rst_in) begin
    wb_ack_r <= 1'b0;
  end else begin
    wb_ack_r <= wb_cyc_i & wb_stb_i & ~wb_ack_r;
  end
end

assign wb_ack_o = wb_ack_r;

endmodule
