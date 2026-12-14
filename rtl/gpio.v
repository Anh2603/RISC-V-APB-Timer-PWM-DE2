`timescale 1ns/1ps
// gpio.v  memory-mapped GPIO: offset 0x0 LED output register (R/W), 0x4 switch inputs (R)
module gpio (input clk, reset, input valid, input [3:0] addr, input [31:0] wdata, input [3:0] wstrb,
             output reg ready, output reg [31:0] rdata,
             output reg [15:0] led, input [15:0] sw);
  reg [15:0] sw_s1, sw_s2;                         // two-flip-flop synchronizer for the switches
  always @(posedge clk) begin sw_s1 <= sw; sw_s2 <= sw_s1; end
  always @(posedge clk or posedge reset)
    if (reset) begin led <= 0; ready <= 0; rdata <= 0; end
    else begin
      ready <= valid & ~ready;
      if (valid & ~ready) begin
        if (|wstrb && addr == 4'h0) led <= wdata[15:0];
        rdata <= (addr == 4'h0) ? {16'b0, led} : (addr == 4'h4) ? {16'b0, sw_s2} : 32'b0;
      end
    end
endmodule
