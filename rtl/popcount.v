`timescale 1ns/1ps
// popcount.v  hardware accelerator: 0x0 OPERAND (W), 0x4 RESULT (R) = number of 1 bits in OPERAND
module popcount (input clk, reset, input valid, input [3:0] addr, input [31:0] wdata, input [3:0] wstrb,
                 output reg ready, output reg [31:0] rdata);
  reg [31:0] op;
  integer k; reg [5:0] cnt;
  always @(*) begin cnt = 0; for (k = 0; k < 32; k = k + 1) cnt = cnt + op[k]; end
  always @(posedge clk or posedge reset)
    if (reset) begin op <= 0; ready <= 0; rdata <= 0; end
    else begin
      ready <= valid & ~ready;
      if (valid & ~ready) begin
        if (|wstrb && addr == 4'h0) op <= wdata;
        rdata <= (addr == 4'h4) ? {26'b0, cnt} : op;
      end
    end
endmodule
