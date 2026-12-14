`timescale 1ns/1ps
// imm_gen.v  immediate generator: extracts and sign-extends the immediate of every RV32I format
module imm_gen (input [31:0] ir, output reg [31:0] imm);
  always @(*)
    case (ir[6:0])
      7'b0010011, 7'b0000011, 7'b1100111:                                    // I: op-imm, load, jalr
                imm = {{20{ir[31]}}, ir[31:20]};
      7'b0100011: imm = {{20{ir[31]}}, ir[31:25], ir[11:7]};                 // S: store
      7'b1100011: imm = {{19{ir[31]}}, ir[31], ir[7], ir[30:25], ir[11:8], 1'b0};   // B: branch
      7'b0110111, 7'b0010111: imm = {ir[31:12], 12'b0};                      // U: lui, auipc
      7'b1101111: imm = {{11{ir[31]}}, ir[31], ir[19:12], ir[20], ir[30:21], 1'b0}; // J: jal
      default:    imm = 32'b0;                                               // R-type: no immediate
    endcase
endmodule
