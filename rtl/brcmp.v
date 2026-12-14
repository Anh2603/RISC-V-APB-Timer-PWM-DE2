`timescale 1ns/1ps
// brcmp.v  branch comparator: taken = 1 when the condition selected by funct3 holds
//   000 beq  001 bne  100 blt  101 bge  110 bltu  111 bgeu
module brcmp (input [31:0] a, b, input [2:0] f3, output reg taken);
  always @(*)
    case (f3)
      3'b000: taken = (a == b);
      3'b001: taken = (a != b);
      3'b100: taken = ($signed(a) <  $signed(b));
      3'b101: taken = ($signed(a) >= $signed(b));
      3'b110: taken = (a <  b);
      3'b111: taken = (a >= b);
      default: taken = 1'b0;
    endcase
endmodule
