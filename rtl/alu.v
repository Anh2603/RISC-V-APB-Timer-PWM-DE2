`timescale 1ns/1ps
// alu.v  32-bit ALU of the RV32I processor
// op = {funct7[5], funct3}: the encoding of the R-type instructions, so the decoder needs almost no logic
//   0000 ADD  1000 SUB  0001 SLL  0010 SLT  0011 SLTU  0100 XOR  0101 SRL  1101 SRA  0110 OR  0111 AND
module alu (input      [31:0] a, b,
            input      [3:0]  op,
            output reg [31:0] y);
  wire [31:0] sra = $signed(a) >>> b[4:0];   // own signal: inside ?: with unsigned operands >>> would be logical
  always @(*)
    case (op)
      4'b0000: y = a + b;
      4'b1000: y = a - b;
      4'b0001: y = a << b[4:0];
      4'b0010: y = {31'b0, $signed(a) < $signed(b)};
      4'b0011: y = {31'b0, a < b};
      4'b0100: y = a ^ b;
      4'b0101: y = a >> b[4:0];
      4'b1101: y = sra;
      4'b0110: y = a | b;
      4'b0111: y = a & b;
      default: y = a + b;
    endcase
endmodule
