`timescale 1ns/1ps
 
// soc_top.v  the complete SoC (Lab Exercises 10 and 11)
//
// memory map                 region
//   0x0000_0000 - 0x0000_3FFF  RAM (program and data)
//   0x1000_0000                GPIO      (LED, switches)
//   0x1000_1000                TIMER     (count, compare, status)
//   0x1000_2000                UART TX   (data, status)
//   0x1000_3000                POPCOUNT  (operand, result)
//   0x1000_4000 - 0x1000_4FFF  Topic 05 APB Timer/PWM
//   0x1000_F000                SIMCTRL   (simulation only: a write ends the test)
module soc_top #(parameter INIT = "firmware.hex", parameter CPB = 868)
  (input clk, reset, key_pressed, input [15:0] sw, output [15:0] led, output uart_txd, output timer_irq, output [31:0] instret, output [3:0] pwm);
  // ------------------------------------------------ bus master: the processor
  wire        valid; wire [31:0] addr, wdata; wire [3:0] wstrb;
  reg         ready; reg  [31:0] rdata;
  rv32_core cpu (clk, reset, valid, addr, wdata, wstrb, ready, rdata, instret);
 
  // ------------------------------------------------ address decoder: one select signal per slave
  wire sel_ram   = (addr[31:28] == 4'h0);
  wire sel_io    = (addr[31:28] == 4'h1);
  wire sel_gpio  = sel_io && addr[15:12] == 4'h0;
  wire sel_timer = sel_io && addr[15:12] == 4'h1;
  wire sel_uart  = sel_io && addr[15:12] == 4'h2;
  wire sel_pop   = sel_io && addr[15:12] == 4'h3;
  wire sel_topic = addr[31:12] == 20'h10004;
  wire sel_none  = !(sel_ram | sel_gpio | sel_timer | sel_uart | sel_pop | sel_topic);
 
  // ------------------------------------------------ slaves
  wire r_ram, r_gpio, r_timer, r_uart, r_pop; wire [31:0] d_ram, d_gpio, d_timer, d_uart, d_pop;
  ram #(.WORDS(4096), .INIT(INIT)) mem (clk, valid & sel_ram, addr, wdata, wstrb, r_ram, d_ram);
  gpio     io   (clk, reset, valid & sel_gpio,  addr[3:0], wdata, wstrb, r_gpio, d_gpio, led, sw);
  timer    tim  (clk, reset, valid & sel_timer, addr[3:0], wdata, wstrb, r_timer, d_timer, timer_irq);
  uart_tx #(.CPB(CPB)) uart (clk, reset, valid & sel_uart, addr[3:0], wdata, wstrb, r_uart, d_uart, uart_txd);
  popcount pop  (clk, reset, valid & sel_pop,   addr[3:0], wdata, wstrb, r_pop, d_pop);
 
  wire r_topic, apb_error;
  wire [31:0] d_topic;
  wire psel, penable, pwrite, pready, pslverr;
  wire [11:0] paddr;
  wire [31:0] pwdata, prdata;
  wire [3:0] pstrb;
  wire [2:0] pprot;
  // The CPU holds valid through the response edge. Suppress reissue on that edge.
  apb_master bridge (
    .clk(clk), .rst_n(~reset), .cmd_valid(valid && sel_topic && !r_topic),
    .cmd_ready(), .cmd_write(|wstrb), .cmd_addr(addr[11:0]), .cmd_wdata(wdata),
    .cmd_strb(wstrb), .rsp_valid(r_topic), .rsp_rdata(d_topic), .rsp_err(apb_error),
    .PSEL(psel), .PENABLE(penable), .PWRITE(pwrite), .PADDR(paddr), .PWDATA(pwdata),
    .PSTRB(pstrb), .PPROT(pprot), .PRDATA(prdata), .PREADY(pready), .PSLVERR(pslverr)
  );
  apb_timer topic05 (
    .PCLK(clk), .PRESETn(~reset), .PSEL(psel), .PENABLE(penable), .PWRITE(pwrite),
    .PADDR(paddr), .PWDATA(pwdata), .PSTRB(pstrb), .PPROT(pprot), .PRDATA(prdata),
    .PREADY(pready), .PSLVERR(pslverr), .ext({2'b00, key_pressed}), .pwm(pwm), .tout(), .irq()
  );

  // unmapped addresses (and SIMCTRL) answer with ready and data 0, so that the processor never hangs
  reg r_none = 1'b0;
  always @(posedge clk) if (r_none) r_none <= 1'b0; else if (valid && sel_none) r_none <= 1'b1;
 
  // ------------------------------------------------ read-data multiplexer
  always @(*) begin
    ready = r_ram | r_gpio | r_timer | r_uart | r_pop | r_topic | r_none;
    rdata = sel_ram ? d_ram : sel_gpio ? d_gpio : sel_timer ? d_timer : sel_uart ? d_uart : sel_pop ? d_pop : (sel_topic && !apb_error) ? d_topic : 32'b0;
  end
endmodule
