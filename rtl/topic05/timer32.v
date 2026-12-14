// ============================================================================
// timer32.v  -  32-bit timer with prescaler, periodic / one-shot mode and compare
// T5 APB timer/PWM/INTC  |  Step 1 : basic circuits
//   tick      : every (psc + 1) clocks while enabled
//   count     : 0, 1, ..., load, 0, ...   -> period = (psc + 1) (load + 1) clocks
//   ovf       : 1-clock pulse when count wraps from load to 0
//   match     : 1-clock pulse when count steps onto cmp
//   one-shot  : after the first wrap the timer stops (done pulse clears EN outside)
//   tout      : toggles at every overflow (square wave of half the overflow rate)
// ============================================================================
module timer32 (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        en,
    input  wire        oneshot,
    input  wire        clear,             // 1-clock pulse: count = 0, prescaler = 0
    input  wire [15:0] psc,
    input  wire [31:0] load,
    input  wire [31:0] cmp,
    output reg  [31:0] count,
    output reg         ovf,
    output reg         match,
    output reg         stop,              // 1-clock pulse in one-shot mode: clear EN
    output reg         tout
);
    reg [15:0] pcnt;
    reg        shot;                      // one-shot finished: no more ticks until en is cleared
    wire tick = en && !shot && (pcnt >= psc);
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pcnt <= 16'd0; count <= 32'd0; ovf <= 1'b0; match <= 1'b0; stop <= 1'b0; tout <= 1'b0; shot <= 1'b0;
        end else begin
            ovf <= 1'b0;  match <= 1'b0;  stop <= 1'b0;
            if (!en) shot <= 1'b0;
            if (clear) begin pcnt <= 16'd0; count <= 32'd0; end
            else if (en && !shot) begin
                pcnt <= tick ? 16'd0 : pcnt + 16'd1;
                if (tick) begin
                    if (count >= load) begin
                        count <= 32'd0;
                        ovf <= 1'b1;
                        tout <= ~tout;
                        // Compare against the new count, including a wrap to zero.
                        match <= (cmp == 32'd0);
                        if (oneshot) begin
                            stop <= 1'b1;
                            // Block further ticks while APB clears EN next cycle.
                            shot <= 1'b1;
                        end
                    end else begin
                        count <= count + 32'd1;
                        match <= (count + 32'd1 == cmp);
                    end
                end
            end
        end
    end
endmodule
