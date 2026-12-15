// SPDX-License-Identifier: MIT
// -----------------------------------------------------------------------------
// File  :  ccx_coproc.sv
// Usage :  Testbench model of a chunked custom-instruction coprocessor for the
//          4-bit CCX interface. Responds immediately: the result chunk is
//          combinational to the operand chunks and resp is high with the
//          last (8th) chunk.
//            sel 0: xor, 1: and, 2: or, 3: add (carry across chunks)
// -----------------------------------------------------------------------------

`timescale 1ns/1ps
`default_nettype none

module ccx_coproc (
  input  wire       clk_i,
  input  wire [3:0] rs_a_i,
  input  wire [3:0] rs_b_i,
  input  wire [1:0] sel_i,
  input  wire       req_i,
  output reg  [3:0] res_o,
  output wire       resp_o
);

reg       act_r   = 1'b0;
reg [2:0] k_r     = 3'd0;
reg       carry_r = 1'b0;
integer   n_req   = 0;

wire       first    = (req_i === 1'b1);
wire [2:0] k        = first ? 3'd0 : k_r;
wire       carry_in = first ? 1'b0 : carry_r;
wire [4:0] sum      = rs_a_i + rs_b_i + carry_in;
wire       active   = first | act_r;

always @(*) begin
  case (sel_i)
    2'd0:    res_o = rs_a_i ^ rs_b_i;
    2'd1:    res_o = rs_a_i & rs_b_i;
    2'd2:    res_o = rs_a_i | rs_b_i;
    default: res_o = sum[3:0];
  endcase
end

assign resp_o = active & (k == 3'd7);

always @(posedge clk_i) begin
  if (active) begin
    k_r     <= k + 3'd1;
    carry_r <= sum[4];
    act_r   <= (k != 3'd7);
  end
  if (first) n_req <= n_req + 1;
end

endmodule

`default_nettype wire
