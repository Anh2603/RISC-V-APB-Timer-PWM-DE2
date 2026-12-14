// ============================================================================
// pwm4.v  -  4-channel PWM with a shared period counter and shadow duty registers
// T5 APB timer/PWM/INTC  |  Step 2 : building blocks
//   cnt counts 0 .. period-1 at the prescaled rate;  out[i] = (cnt < duty[i]) ^ pol[i]
//   duty = 0 -> always inactive, duty >= period -> always active
//   The duty values are copied into shadow registers only when cnt wraps, so a
//   new duty takes effect at the next period: no glitch, no half-width pulse.
//   pstart: 1-clock pulse at the start of every period
// ============================================================================
module pwm4 (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [3:0]  en,
    input  wire [3:0]  pol,               // 1 = active low output
    input  wire [15:0] psc,
    input  wire [15:0] period,
    input  wire [63:0] duty,              // 4 x 16 bits
    output reg  [3:0]  out,
    output reg         pstart,
    output reg  [15:0] cnt
);
    reg [15:0] pcnt;
    reg [15:0] sh [0:3];                  // shadow duties
    wire tick = (|en) && (pcnt >= psc);
    wire last = (cnt >= period - 16'd1) || (period == 16'd0);
    integer i;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pcnt <= 16'd0; cnt <= 16'd0; pstart <= 1'b0; out <= 4'd0;
            for (i = 0; i < 4; i = i + 1) sh[i] <= 16'd0;
        end else begin
            pstart <= 1'b0;
            if (!(|en)) begin pcnt <= 16'd0; cnt <= 16'd0; end
            else begin
                pcnt <= tick ? 16'd0 : pcnt + 16'd1;
                if (tick) begin
                    if (last) begin
                        cnt <= 16'd0;
                        pstart <= 1'b1;
                        for (i = 0; i < 4; i = i + 1)
                            sh[i] <= duty[16*i +: 16];
                    end else begin
                        cnt <= cnt + 16'd1;
                    end
                end
            end
            // Registered outputs use the current count and shadow duties.
            // A newly loaded shadow duty reaches the output one clock later.
            for (i = 0; i < 4; i = i + 1)
                out[i] <= en[i] ? ((cnt < sh[i]) ^ pol[i]) : pol[i];
        end
    end
endmodule
