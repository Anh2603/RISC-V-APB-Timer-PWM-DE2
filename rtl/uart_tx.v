`timescale 1ns/1ps
// uart_tx.v  UART transmitter peripheral: 0x0 TXDATA (W starts a frame), 0x4 STATUS (bit 0 = busy)
// The transmitter is an FSM: IDLE -> START -> DATA (8 bits, lsb first) -> STOP -> IDLE
module uart_tx #(parameter CPB = 868)          // clock cycles per bit: 100 MHz / 115200 baud
  (input clk, reset, input valid, input [3:0] addr, input [31:0] wdata, input [3:0] wstrb,
   output reg ready, output reg [31:0] rdata, output reg tx);
  localparam IDLE = 2'd0, START = 2'd1, DATA = 2'd2, STOP = 2'd3;
  reg [1:0]  state;
  reg [15:0] t;          // bit timer
  reg [2:0]  n;          // data bit index
  reg [7:0]  sh;         // shift register
  wire busy = (state != IDLE);
  always @(posedge clk or posedge reset)
    if (reset) begin state <= IDLE; tx <= 1'b1; t <= 0; n <= 0; ready <= 0; rdata <= 0; end
    else begin
      // bus interface
      ready <= valid & ~ready;
      if (valid & ~ready) rdata <= (addr == 4'h4) ? {31'b0, busy} : 32'b0;
      // transmitter FSM
      case (state)
        IDLE:  begin tx <= 1'b1;
                 if (valid & ~ready & |wstrb & addr == 4'h0) begin sh <= wdata[7:0]; t <= 0; state <= START; end
               end
        START: begin tx <= 1'b0;
                 if (t == CPB - 1) begin t <= 0; n <= 0; state <= DATA; end else t <= t + 1'b1;
               end
        DATA:  begin tx <= sh[0];
                 if (t == CPB - 1) begin t <= 0; sh <= sh >> 1;
                   if (n == 3'd7) state <= STOP; else n <= n + 1'b1;
                 end else t <= t + 1'b1;
               end
        STOP:  begin tx <= 1'b1;
                 if (t == CPB - 1) begin t <= 0; state <= IDLE; end else t <= t + 1'b1;
               end
      endcase
    end
endmodule
