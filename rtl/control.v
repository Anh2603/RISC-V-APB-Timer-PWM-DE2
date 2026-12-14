`timescale 1ns/1ps
// control.v  control unit of the multicycle RV32I processor: a five-state FSM
//   FETCH   : request the instruction at pc; wait for mem_ready; load IR
//   DECODE  : read rs1 and rs2 into registers A and B
//   EXECUTE : ALU / jumps / branches complete here; loads and stores compute the address
//   MEM     : one bus transfer for a load or a store; wait for mem_ready
//   WB      : write the loaded value into rd
module control (input clk, reset,
                input  [6:0] opcode, input [2:0] f3, input f7b5,   // from the instruction register
                input        taken,                                 // from the branch comparator
                input        mem_ready,                             // from the bus
                output [2:0] state,
                output       mem_valid, mem_fetch, mem_write,       // bus control
                output       ir_we, ab_we, maddr_we, mdr_we,        // register enables
                output       reg_we, output reg [2:0] wd_sel,       // register-file write
                output       pc_we,  output reg [1:0] pc_sel,       // program counter
                output       alu_bsel, output [3:0] alu_op);        // ALU
  localparam FETCH = 3'd0, DECODE = 3'd1, EXECUTE = 3'd2, MEM = 3'd3, WB = 3'd4;
  localparam OP = 7'b0110011, OPIMM = 7'b0010011, LOAD = 7'b0000011, STORE = 7'b0100011, BRANCH = 7'b1100011,
             JAL = 7'b1101111, JALR = 7'b1100111, LUI = 7'b0110111, AUIPC = 7'b0010111;
  // write-data select and pc select codes (used by rv32_core.v)
  localparam WD_ALU = 3'd0, WD_IMM = 3'd1, WD_PCIMM = 3'd2, WD_PC4 = 3'd3, WD_LOAD = 3'd4;
  localparam PC_PLUS4 = 2'd0, PC_PLUSIMM = 2'd1, PC_JALR = 2'd2;
 
  reg [2:0] s = FETCH, ns;           // initial value: defined state even before the first reset edge
  assign state = s;
  wire ldst = (opcode == LOAD) | (opcode == STORE);
 
  // ---------------------------------------------------------------- state register
  always @(posedge clk or posedge reset)
    if (reset) s <= FETCH; else s <= ns;
 
  // ---------------------------------------------------------------- next-state logic
  always @(*)
    case (s)
      FETCH:   ns = mem_ready ? DECODE : FETCH;
      DECODE:  ns = EXECUTE;
      EXECUTE: ns = ldst ? MEM : FETCH;
      MEM:     ns = !mem_ready ? MEM : (opcode == LOAD) ? WB : FETCH;
      WB:      ns = FETCH;
      default: ns = FETCH;
    endcase
 
  // ---------------------------------------------------------------- output logic
  wire writes_rd = (opcode == OP) | (opcode == OPIMM) | (opcode == LUI) | (opcode == AUIPC) | (opcode == JAL) | (opcode == JALR);
  assign mem_valid = (s == FETCH) | (s == MEM);
  assign mem_fetch = (s == FETCH);
  assign mem_write = (s == MEM) & (opcode == STORE);
  assign ir_we     = (s == FETCH) & mem_ready;
  assign ab_we     = (s == DECODE);
  assign maddr_we  = (s == EXECUTE) & ldst;
  assign mdr_we    = (s == MEM) & mem_ready;
  assign reg_we    = ((s == EXECUTE) & writes_rd) | (s == WB);
  assign pc_we     = ((s == EXECUTE) & !ldst) | ((s == MEM) & mem_ready & (opcode == STORE)) | (s == WB);
  assign alu_bsel  = (opcode != OP);                                  // 1: immediate, 0: rs2
  assign alu_op    = {f7b5 & ((opcode == OP) | (opcode == OPIMM && f3 == 3'b101)), f3};   // addi never subtracts
  always @(*) begin
    if (s == WB) wd_sel = WD_LOAD;
    else case (opcode)
      LUI:       wd_sel = WD_IMM;
      AUIPC:     wd_sel = WD_PCIMM;
      JAL, JALR: wd_sel = WD_PC4;
      default:   wd_sel = WD_ALU;
    endcase
    if (s == EXECUTE && (opcode == JAL || (opcode == BRANCH && taken))) pc_sel = PC_PLUSIMM;
    else if (s == EXECUTE && opcode == JALR)                            pc_sel = PC_JALR;
    else                                                                pc_sel = PC_PLUS4;
  end
endmodule
