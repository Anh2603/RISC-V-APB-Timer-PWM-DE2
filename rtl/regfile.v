`timescale 1ns/1ps
// regfile.v  32 x 32-bit register file: two asynchronous read ports, one synchronous write port
// x0 always reads 0. No reset on the array, so that synthesis can use distributed RAM (LUTRAM).
module regfile (input clk, input we, input [4:0] ra1, ra2, wa, input [31:0] wd,
                output [31:0] rd1, rd2);
  reg [31:0] x [0:31];
  integer i;
  initial for (i = 0; i < 32; i = i + 1) x[i] = 32'b0;     // simulation start value only
  always @(posedge clk) if (we && wa != 5'd0) x[wa] <= wd;
  assign rd1 = (ra1 == 5'd0) ? 32'b0 : x[ra1];
  assign rd2 = (ra2 == 5'd0) ? 32'b0 : x[ra2];
endmodule
