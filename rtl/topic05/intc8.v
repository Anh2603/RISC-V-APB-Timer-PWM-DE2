// ============================================================================
// intc8.v - 8-source interrupt controller with enable, pending and priority
// T5 APB timer/PWM/INTC | Step 3: building blocks
//
// pending[i] : set by a source pulse, cleared by writing 1 (W1C); set wins
// prio[i]    : 4 bits, 0 = masked, 15 = most urgent
// id         : enabled pending source with the highest priority
//              equal priorities: lower source number wins
// valid      : asserted when a valid interrupt source is selected
// ============================================================================

module intc8 (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [7:0]  src,       // One-clock event pulses
    input  wire [7:0]  enable,
    input  wire [31:0] prio,      // Eight priorities, four bits each
    input  wire        clr_we,
    input  wire [7:0]  clr_mask,

    output reg  [7:0]  pending,
    output reg  [2:0]  id,
    output reg         valid
);

    // ------------------------------------------------------------------------
    // Pending register
    //
    // New source pulses set their corresponding pending bits.
    // When clr_we is asserted, clr_mask uses write-one-to-clear semantics.
    // The OR with src is applied last, so a new event wins over a simultaneous
    // clear of the same bit.
    // ------------------------------------------------------------------------

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pending <= 8'd0;
        end else begin
            if (clr_we)
                pending <= (pending & ~clr_mask) | src;
            else
                pending <= pending | src;
        end
    end

    // ------------------------------------------------------------------------
    // Priority encoder
    //
    // Scan sources from 0 to 7. A source is selected only when:
    //   1. It is pending.
    //   2. It is enabled.
    //   3. Its priority is strictly greater than the best priority found.
    //
    // Priority zero is masked because best begins at zero.
    // Strict comparison preserves the lower source number when priorities tie.
    // ------------------------------------------------------------------------

    integer i;
    reg [3:0] best;

    always @(*) begin
        id    = 3'd0;
        valid = 1'b0;
        best  = 4'd0;

        for (i = 0; i < 8; i = i + 1) begin
            if (pending[i] &&
                enable[i] &&
                (prio[4*i +: 4] > best)) begin

                best  = prio[4*i +: 4];
                id    = i;
                valid = 1'b1;
            end
        end
    end

endmodule