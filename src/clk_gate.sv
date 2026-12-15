// clk_gate.sv
// Generated.

`include "generated_defines.svh"

`default_nettype none

module clk_gate (
`ifdef USE_POWER_PINS
  inout  wire VDD,
  inout  wire VSS,
`endif
  input  wire clk_i,
  input  wire en_i,
  output wire gclk_o
);

`ifdef SCL_gf180mcu_fd_sc_mcu7t5v0

  gf180mcu_fd_sc_mcu7t5v0__icgtp_4 i_icg (
`ifdef USE_POWER_PINS
    .VDD (VDD), .VSS (VSS), .VNW (VDD), .VPW (VSS),
`endif
    .TE  (1'b0),
    .E   (en_i),
    .CLK (clk_i),
    .Q   (gclk_o)
  );

`elsif SCL_gf180mcu_as_sc_mcu7t3v3

  wire en_latched;

  // Latch is transparent while ENA (= clk_i) is low, holds while clk_i is high.
  gf180mcu_as_sc_mcu7t3v3__dlxtn_2 i_lat (
`ifdef USE_POWER_PINS
    .VDD (VDD), .VSS (VSS), .VNW (VDD), .VPW (VSS),
`endif
    .ENA (clk_i),
    .D   (en_i),
    .Q   (en_latched)
  );

  gf180mcu_as_sc_mcu7t3v3__and2_4 i_and (
`ifdef USE_POWER_PINS
    .VDD (VDD), .VSS (VSS), .VNW (VDD), .VPW (VSS),
`endif
    .A   (clk_i),
    .B   (en_latched),
    .Y   (gclk_o)
  );

`else

  // Behavioral fallback for RTL simulation only. Do not synthesize this branch.
  reg en_latched;
  always @(clk_i or en_i) if (!clk_i) en_latched = en_i;
  assign gclk_o = clk_i & en_latched;

`endif

endmodule

`default_nettype wire