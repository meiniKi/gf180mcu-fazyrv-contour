// -----------------------------------------------------------------------------
// File  :  gf180mcu_ocd_ip_sram__sram1024x8m8wm1_sim.v
// Usage :  Behavioural stand-in for the 1024x8 SRAM macro.
// -----------------------------------------------------------------------------

`timescale 1ns/1ps

module gf180mcu_ocd_ip_sram__sram1024x8m8wm1 (
  input  wire       CLK,
  input  wire       CEN,
  input  wire       GWEN,
  input  wire [7:0] WEN,
  input  wire [9:0] A,
  input  wire [7:0] D,
  output reg  [7:0] Q,
  inout  wire       VDD,
  inout  wire       VSS
);

reg [7:0] mem [0:1023];
integer i;

always @(posedge CLK) begin
  if (CEN === 1'b0) begin
    if (GWEN === 1'b0) begin
      for (i = 0; i < 8; i = i + 1)
        if (WEN[i] === 1'b0) mem[A][i] <= D[i];
    end else begin
      Q <= mem[A];
    end
  end
end

endmodule
