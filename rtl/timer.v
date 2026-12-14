`timescale 1ns/1ps
// timer.v  0x0 COUNT (R, free-running clock cycles), 0x4 COMPARE (R/W), 0x8 STATUS (bit 0 = match, write 1 to clear)
module timer (input clk, reset, input valid, input [3:0] addr, input [31:0] wdata, input [3:0] wstrb,
              output reg ready, output reg [31:0] rdata, output irq);
  reg [31:0] count, compare; reg match;
  always @(posedge clk or posedge reset)
    if (reset) begin count <= 0; compare <= 32'hFFFF_FFFF; match <= 0; ready <= 0; rdata <= 0; end
    else begin
      count <= count + 1;
      if (count == compare) match <= 1'b1;
      ready <= valid & ~ready;
      if (valid & ~ready) begin
        if (|wstrb && addr == 4'h4) compare <= wdata;
        if (|wstrb && addr == 4'h8 && wdata[0]) match <= 1'b0;
        rdata <= (addr == 4'h0) ? count : (addr == 4'h4) ? compare : (addr == 4'h8) ? {31'b0, match} : 32'b0;
      end
    end
  assign irq = match;                              // interrupt request line (level)
endmodule
