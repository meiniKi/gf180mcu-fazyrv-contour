// SPDX-License-Identifier: MIT
// -----------------------------------------------------------------------------
// File  :  wb_ahbl_bridge.sv
// Usage :  Classic (non-pipelined) Wishbone subordinate to AHB-Lite manager
//          bridge for exactly one AHB-Lite subordinate.
// Note  :  Created by generative AI.
//
//          - Exactly one NONSEQ address phase per Wishbone cycle, followed by
//            IDLE until the data phase completes (no spurious transfers).
//          - HSIZE and HADDR[1:0] are derived from wb_sel_i, so byte and
//            half-word stores reach the subordinate as such.
//          - HADDR, HWRITE, HSIZE, and HWDATA are held stable for the whole
//            Wishbone cycle (some subordinates sample HADDR late).
//          - HREADY is driven from the subordinate's HREADYOUT, as required
//            for a single-subordinate AHB-Lite bus.
//          - wb_ack_o is a single-cycle pulse in the cycle that completes
//            the AHB data phase.
//
// Ports
//  - clk_i       Clock input
//  - rst_in      Reset, low active
//
//  - wb_*        Wishbone subordinate interface (byte address in wb_adr_i)
//
//  - HSEL ..     AHB-Lite manager interface; HREADY is the bus HREADY towards
//                the subordinate, HREADYOUT its ready output.
// -----------------------------------------------------------------------------

`timescale 1ns/1ps
`default_nettype none

module wb_ahbl_bridge (
  input  logic        clk_i,
  input  logic        rst_in,
  // Wishbone
  input  logic        wb_cyc_i,
  input  logic        wb_stb_i,
  input  logic        wb_we_i,
  input  logic [ 3:0] wb_sel_i,
  input  logic [31:0] wb_adr_i,
  input  logic [31:0] wb_dat_i,
  output logic [31:0] wb_dat_o,
  output logic        wb_ack_o,
  // AHB-Lite
  output logic        HSEL,
  output logic [31:0] HADDR,
  output logic [ 1:0] HTRANS,
  output logic        HWRITE,
  output logic [ 2:0] HSIZE,
  output logic [31:0] HWDATA,
  output logic        HREADY,
  input  logic        HREADYOUT,
  input  logic [31:0] HRDATA
);

localparam logic [1:0] HTRANS_IDLE   = 2'b00;
localparam logic [1:0] HTRANS_NONSEQ = 2'b10;

logic       req;
logic       data_phase_r;
logic [1:0] byte_off;

assign req = wb_cyc_i & wb_stb_i;

// Size and byte offset from byte enables
always_comb begin
  case (wb_sel_i)
    4'b0001: begin HSIZE = 3'b000; byte_off = 2'd0; end
    4'b0010: begin HSIZE = 3'b000; byte_off = 2'd1; end
    4'b0100: begin HSIZE = 3'b000; byte_off = 2'd2; end
    4'b1000: begin HSIZE = 3'b000; byte_off = 2'd3; end
    4'b0011: begin HSIZE = 3'b001; byte_off = 2'd0; end
    4'b1100: begin HSIZE = 3'b001; byte_off = 2'd2; end
    default: begin HSIZE = 3'b010; byte_off = 2'd0; end
  endcase
end

assign HADDR  = {wb_adr_i[31:2], byte_off};
assign HWRITE = wb_we_i;
assign HWDATA = wb_dat_i;
assign HREADY = HREADYOUT;

// Address phase only while not waiting for a data phase
assign HSEL   = req & ~data_phase_r;
assign HTRANS = (req & ~data_phase_r) ? HTRANS_NONSEQ : HTRANS_IDLE;

always_ff @(posedge clk_i or negedge rst_in) begin
  if (~rst_in) begin
    data_phase_r <= 1'b0;
  end else begin
    if (~data_phase_r) begin
      // address phase is accepted when HREADY is high
      if (req & HREADYOUT) data_phase_r <= 1'b1;
    end else begin
      // data phase completes when HREADY is high
      if (HREADYOUT) data_phase_r <= 1'b0;
    end
  end
end

assign wb_ack_o = data_phase_r & HREADYOUT;
assign wb_dat_o = HRDATA;

endmodule

`default_nettype wire
