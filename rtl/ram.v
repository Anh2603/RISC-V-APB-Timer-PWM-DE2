`timescale 1ns/1ps
// ram.v  on-chip memory with byte enables: synchronous read, one wait state (maps to block RAM)
module ram #(parameter WORDS = 4096, parameter INIT = "firmware.hex")
  (input clk, input valid, input [31:0] addr, input [31:0] wdata, input [3:0] wstrb,
   output reg ready, output reg [31:0] rdata);
  reg [31:0] mem [0:WORDS-1];
  initial $readmemh(INIT, mem);
  initial begin ready = 1'b0; rdata = 32'b0; end      // FPGA flip-flops also start at 0; the processor requests at once after reset
  wire [$clog2(WORDS)-1:0] wa = addr[$clog2(WORDS)+1:2];
  always @(posedge clk) begin
    if (ready) ready <= 1'b0; else if (valid) ready <= 1'b1;   // ready one cycle after valid (if-form: no X before reset)
    if (valid & ~ready) begin
      if (wstrb[0]) mem[wa][7:0]   <= wdata[7:0];
      if (wstrb[1]) mem[wa][15:8]  <= wdata[15:8];
      if (wstrb[2]) mem[wa][23:16] <= wdata[23:16];
      if (wstrb[3]) mem[wa][31:24] <= wdata[31:24];
      rdata <= mem[wa];
    end
  end
endmodule
