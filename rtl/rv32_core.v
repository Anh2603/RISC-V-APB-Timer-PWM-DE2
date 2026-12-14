`timescale 1ns/1ps
// rv32_core.v  multicycle RV32I processor = control FSM + datapath
// Bus: valid/ready. mem_wstrb = 0 for a read, byte enables for a write.
module rv32_core #(parameter RESET_PC = 32'h0000_0000)
  (input clk, reset,
   output        mem_valid, output [31:0] mem_addr, output [31:0] mem_wdata, output [3:0] mem_wstrb,
   input         mem_ready, input  [31:0] mem_rdata,
   output reg [31:0] instret);                                  // completed instructions
  // ---------------------------------------------------------------- datapath registers
  reg  [31:0] pc, ir, a, b, maddr, mdr;
  // ---------------------------------------------------------------- control unit
  wire [2:0] state, wd_sel; wire [1:0] pc_sel; wire [3:0] alu_op;
  wire mem_fetch, mem_write, ir_we, ab_we, maddr_we, mdr_we, reg_we, pc_we, alu_bsel, taken;
  control cu (clk, reset, ir[6:0], ir[14:12], ir[30], taken, mem_ready, state,
              mem_valid, mem_fetch, mem_write, ir_we, ab_we, maddr_we, mdr_we, reg_we, wd_sel, pc_we, pc_sel, alu_bsel, alu_op);
  // ---------------------------------------------------------------- datapath blocks
  wire [31:0] imm, rd1, rd2, alu_y, ldata, st_data; wire [3:0] st_strb;
  reg  [31:0] wd, pc_next;
  imm_gen ig  (ir, imm);
  regfile rf  (clk, reg_we, ir[19:15], ir[24:20], ir[11:7], wd, rd1, rd2);
  alu     alu0 (a, alu_bsel ? imm : b, alu_op, alu_y);
  brcmp   bc  (a, b, ir[14:12], taken);
  lsu     ls  (ir[14:12], maddr[1:0], b, st_data, st_strb, mdr, ldata);
  wire [31:0] pc4 = pc + 32'd4, pcimm = pc + imm, addr = a + imm;
  always @(*) begin
    case (wd_sel)
      3'd1: wd = imm;          // lui
      3'd2: wd = pcimm;        // auipc
      3'd3: wd = pc4;          // jal, jalr: link address
      3'd4: wd = ldata;        // loads
      default: wd = alu_y;
    endcase
    case (pc_sel)
      2'd1: pc_next = pcimm;                 // jal, taken branch
      2'd2: pc_next = addr & ~32'd1;         // jalr
      default: pc_next = pc4;
    endcase
  end
  // ---------------------------------------------------------------- bus outputs
  assign mem_addr  = mem_fetch ? pc : {maddr[31:2], 2'b00};
  assign mem_wdata = st_data;
  assign mem_wstrb = mem_write ? st_strb : 4'b0000;
  // ---------------------------------------------------------------- register updates
  always @(posedge clk or posedge reset)
    if (reset) begin pc <= RESET_PC; ir <= 32'h00000013; a <= 0; b <= 0; maddr <= 0; mdr <= 0; instret <= 0; end
    else begin
      if (ir_we)    ir <= mem_rdata;
      if (ab_we)    begin a <= rd1; b <= rd2; end
      if (maddr_we) maddr <= addr;
      if (mdr_we)   mdr <= mem_rdata;
      if (pc_we)    begin pc <= pc_next; instret <= instret + 1; end
    end
endmodule
