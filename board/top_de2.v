`timescale 1ns/1ps
module top_de2 #(parameter FILTER_BITS = 19) (input CLOCK_50, input [1:0] KEY, input [15:0] SW,
  output [17:0] LEDR, output [8:0] LEDG, output UART_TXD);
  // Asynchronous assertion from active-low KEY0, synchronous release.
  reg [1:0] reset_pipe = 2'b11;
  always @(posedge CLOCK_50 or negedge KEY[0])
    if (!KEY[0]) reset_pipe <= 2'b11;
    else reset_pipe <= {reset_pipe[0],1'b0};
  wire reset = reset_pipe[1];
  // Debounce KEY1 before the peripheral converts its press into a sticky event.
  reg [1:0] key_sync;
  reg key_pressed;
  reg [FILTER_BITS-1:0] stable_count;
  always @(posedge CLOCK_50) begin
    if (reset) begin
      key_sync <= 0;
      key_pressed <= 0;
      stable_count <= 0;
    end else begin
      key_sync <= {key_sync[0], ~KEY[1]};
      if (key_sync[1] == key_pressed)
        stable_count <= 0;
      else if (&stable_count) begin
        key_pressed <= key_sync[1];
        stable_count <= 0;
      end else
        stable_count <= stable_count + 1'b1;
    end
  end
  wire [15:0] led;
  wire [3:0] pwm;
  wire irq;
  wire [31:0] instret;
  soc_top #(.INIT("firmware/topic05.hex"), .CPB(434)) soc (
    .clk(CLOCK_50), .reset(reset), .sw(SW), .key_pressed(key_pressed), .led(led), .uart_txd(UART_TXD),
    .timer_irq(irq), .instret(instret), .pwm(pwm)
  );
  assign LEDR = {2'b0, led};
  assign LEDG = {5'b0, pwm};
endmodule
