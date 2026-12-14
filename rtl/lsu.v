`timescale 1ns/1ps
// lsu.v  load/store unit: aligns store data and byte enables, extracts and extends load data
//   funct3: 000 byte (signed)  001 half (signed)  010 word  100 byte unsigned  101 half unsigned
module lsu (input [2:0] f3, input [1:0] off,                 // off = address bits [1:0]
            input [31:0] rs2,                                 // store: register value
            output reg [31:0] wdata, output reg [3:0] wstrb,  // store: bus data and byte enables
            input [31:0] rdata,                               // load: word read from the bus
            output reg [31:0] ldata);                         // load: value for the register file
  wire [31:0] sh = rdata >> {off, 3'b000};                    // move the addressed byte/half to bit 0
  always @(*) begin
    case (f3[1:0])
      2'b00:   begin wdata = {4{rs2[7:0]}};  wstrb = 4'b0001 << off; end
      2'b01:   begin wdata = {2{rs2[15:0]}}; wstrb = off[1] ? 4'b1100 : 4'b0011; end
      default: begin wdata = rs2;            wstrb = 4'b1111; end
    endcase
    case (f3)
      3'b000:  ldata = {{24{sh[7]}},  sh[7:0]};
      3'b001:  ldata = {{16{sh[15]}}, sh[15:0]};
      3'b100:  ldata = {24'b0, sh[7:0]};
      3'b101:  ldata = {16'b0, sh[15:0]};
      default: ldata = rdata;
    endcase
  end
endmodule
