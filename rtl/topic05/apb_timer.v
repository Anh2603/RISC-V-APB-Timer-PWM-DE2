// ============================================================================
// apb_timer.v - APB4 peripheral: 2 timers, 4 PWM channels,
//               8-source interrupt controller
// T5 APB timer/PWM/INTC | Step 4: full peripheral
//
//  offset name         access  description
//  0x00   T0_CTRL      RW      [0] EN [1] ONESHOT [2] CLEAR
//  0x04   T0_PSC       RW      [15:0] prescaler
//  0x08   T0_LOAD      RW      timer load value
//  0x0C   T0_CMP       RW      compare value
//  0x10   T0_COUNT     RO      current count
//  0x14..0x24                  equivalent registers for timer 1
//  0x28   PWM_CTRL     RW      [3:0] EN, [7:4] POL
//  0x2C   PWM_PSC      RW      [15:0]
//  0x30   PWM_PERIOD   RW      [15:0]
//  0x34..0x40 PWM_DUTY0..3 RW  [15:0]
//  0x44   INT_ENABLE   RW      [7:0]
//  0x48   INT_PENDING  RW1C    [7:0]
//  0x4C   INT_PRIO     RW      4 bits per source
//  0x50   INT_ID       RO      [2:0] source ID, [7] VALID
//  0x54   ID           RO      0x54494D31 ("TIM1")
// ============================================================================

module apb_timer (
    input  wire        PCLK,
    input  wire        PRESETn,

    input  wire        PSEL,
    input  wire        PENABLE,
    input  wire        PWRITE,
    input  wire [11:0] PADDR,
    input  wire [31:0] PWDATA,
    input  wire [3:0]  PSTRB,
    input  wire [2:0]  PPROT,

    output reg  [31:0] PRDATA,
    output wire        PREADY,
    output wire        PSLVERR,

    input  wire [2:0]  ext,
    output wire [3:0]  pwm,
    output wire [1:0]  tout,
    output wire        irq
);

    assign PREADY = 1'b1;

    wire [4:0] idx =
        PADDR[6:2];

    wire mapped =
        (PADDR[11:7] == 5'd0) &&
        (PADDR[1:0] == 2'b00) &&
        (idx <= 5'd21);

    wire ro =
        (idx == 5'd4)  ||
        (idx == 5'd9)  ||
        (idx == 5'd20) ||
        (idx == 5'd21);

    wire access = PSEL && PENABLE;
    wire err    = !mapped || (PWRITE && ro);

    assign PSLVERR = access && err;

    wire wr = access && PWRITE && !err;

    wire [31:0] smask = {
        {8{PSTRB[3]}},
        {8{PSTRB[2]}},
        {8{PSTRB[1]}},
        {8{PSTRB[0]}}
    };

    // ------------------------------------------------------------------------
    // Registers
    // ------------------------------------------------------------------------

    reg [1:0]  t_ctrl [0:1];
    reg [15:0] t_psc  [0:1];
    reg [31:0] t_load [0:1];
    reg [31:0] t_cmp  [0:1];

    reg [7:0]  pwm_ctrl;
    reg [15:0] pwm_psc;
    reg [15:0] pwm_per;
    reg [15:0] duty [0:3];

    reg [7:0]  ien;
    reg [31:0] iprio;

    wire [1:0]  t_stop;
    wire [31:0] t_count [0:1];

    // Current register value, used for APB byte strobes.
    reg [31:0] old_val;

    always @(*) begin
        case (idx)
            5'd0 : old_val = {30'd0, t_ctrl[0]};
            5'd1 : old_val = {16'd0, t_psc[0]};
            5'd2 : old_val = t_load[0];
            5'd3 : old_val = t_cmp[0];

            5'd5 : old_val = {30'd0, t_ctrl[1]};
            5'd6 : old_val = {16'd0, t_psc[1]};
            5'd7 : old_val = t_load[1];
            5'd8 : old_val = t_cmp[1];

            5'd10: old_val = {24'd0, pwm_ctrl};
            5'd11: old_val = {16'd0, pwm_psc};
            5'd12: old_val = {16'd0, pwm_per};
            5'd13: old_val = {16'd0, duty[0]};
            5'd14: old_val = {16'd0, duty[1]};
            5'd15: old_val = {16'd0, duty[2]};
            5'd16: old_val = {16'd0, duty[3]};

            5'd17: old_val = {24'd0, ien};
            5'd19: old_val = iprio;

            default: old_val = 32'd0;
        endcase
    end

    wire [31:0] nv =
        (old_val & ~smask) |
        (PWDATA  &  smask);

    integer k;

    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            for (k = 0; k < 2; k = k + 1) begin
                t_ctrl[k] <= 2'b00;
                t_psc[k]  <= 16'd0;
                t_load[k] <= 32'hFFFF_FFFF;
                t_cmp[k]  <= 32'd0;
            end

            pwm_ctrl <= 8'd0;
            pwm_psc  <= 16'd0;
            pwm_per  <= 16'd256;

            for (k = 0; k < 4; k = k + 1)
                duty[k] <= 16'd0;

            ien   <= 8'd0;
            iprio <= 32'h1111_1111;
        end else begin
            // Disable a timer after completing one-shot mode.
            for (k = 0; k < 2; k = k + 1)
                if (t_stop[k])
                    t_ctrl[k][0] <= 1'b0;

            if (wr) begin
                case (idx)
                    // Timer 0
                    5'd0 : t_ctrl[0] <= nv[1:0];
                    5'd1 : t_psc[0]  <= nv[15:0];
                    5'd2 : t_load[0] <= nv;
                    5'd3 : t_cmp[0]  <= nv;

                    // Timer 1
                    5'd5 : t_ctrl[1] <= nv[1:0];
                    5'd6 : t_psc[1]  <= nv[15:0];
                    5'd7 : t_load[1] <= nv;
                    5'd8 : t_cmp[1]  <= nv;

                    // PWM
                    5'd10: pwm_ctrl <= nv[7:0];
                    5'd11: pwm_psc  <= nv[15:0];
                    5'd12: pwm_per  <= nv[15:0];
                    5'd13: duty[0]  <= nv[15:0];
                    5'd14: duty[1]  <= nv[15:0];
                    5'd15: duty[2]  <= nv[15:0];
                    5'd16: duty[3]  <= nv[15:0];

                    // Interrupt controller registers
                    5'd17: ien   <= nv[7:0];
                    5'd19: iprio <= nv;

                    // INT_PENDING is cleared separately using W1C.
                    default: ;
                endcase
            end
        end
    end

    wire [1:0] t_clear = {
        wr && (idx == 5'd5) && PSTRB[0] && PWDATA[2],
        wr && (idx == 5'd0) && PSTRB[0] && PWDATA[2]
    };

    // ------------------------------------------------------------------------
    // Timers
    // ------------------------------------------------------------------------

    wire [1:0] ovf;
    wire [1:0] match;

    timer32 u_t0 (
        .clk     (PCLK),
        .rst_n   (PRESETn),
        .en      (t_ctrl[0][0]),
        .oneshot (t_ctrl[0][1]),
        .clear   (t_clear[0]),
        .psc     (t_psc[0]),
        .load    (t_load[0]),
        .cmp     (t_cmp[0]),
        .count   (t_count[0]),
        .ovf     (ovf[0]),
        .match   (match[0]),
        .stop    (t_stop[0]),
        .tout    (tout[0])
    );

    timer32 u_t1 (
        .clk     (PCLK),
        .rst_n   (PRESETn),
        .en      (t_ctrl[1][0]),
        .oneshot (t_ctrl[1][1]),
        .clear   (t_clear[1]),
        .psc     (t_psc[1]),
        .load    (t_load[1]),
        .cmp     (t_cmp[1]),
        .count   (t_count[1]),
        .ovf     (ovf[1]),
        .match   (match[1]),
        .stop    (t_stop[1]),
        .tout    (tout[1])
    );

    // ------------------------------------------------------------------------
    // PWM
    // ------------------------------------------------------------------------

    wire        pstart;
    wire [15:0] pcnt;

    pwm4 u_pwm (
        .clk    (PCLK),
        .rst_n  (PRESETn),
        .en     (pwm_ctrl[3:0]),
        .pol    (pwm_ctrl[7:4]),
        .psc    (pwm_psc),
        .period (pwm_per),
        .duty   ({duty[3], duty[2], duty[1], duty[0]}),
        .out    (pwm),
        .pstart (pstart),
        .cnt    (pcnt)
    );

    // ------------------------------------------------------------------------
    // External interrupt synchronization and rising-edge detection
    // ------------------------------------------------------------------------

    wire [2:0] ext_s;
    reg  [2:0] ext_q;

    sync_2ff #(.N(3)) u_sync (
        .clk     (PCLK),
        .rst_n   (PRESETn),
        .d_async (ext),
        .q_sync  (ext_s)
    );

    always @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn)
            ext_q <= 3'd0;
        else
            ext_q <= ext_s;
    end

    wire [2:0] ext_rise = ext_s & ~ext_q;

    // Interrupt-source order:
    // [0] T0 overflow
    // [1] T0 match
    // [2] T1 overflow
    // [3] T1 match
    // [4] PWM period start
    // [7:5] external input rising edges
    wire [7:0] src = {
        ext_rise,
        pstart,
        match[1],
        ovf[1],
        match[0],
        ovf[0]
    };

    // ------------------------------------------------------------------------
    // Interrupt controller
    // ------------------------------------------------------------------------

    wire [7:0] pending;
    wire [2:0] iid;
    wire       ivalid;

    intc8 u_intc (
        .clk      (PCLK),
        .rst_n    (PRESETn),
        .src      (src),
        .enable   (ien),
        .prio     (iprio),
        .clr_we   (wr && (idx == 5'd18) && PSTRB[0]),
        .clr_mask (PWDATA[7:0]),
        .pending  (pending),
        .id       (iid),
        .valid    (ivalid)
    );

    assign irq = ivalid;

    // ------------------------------------------------------------------------
    // APB read multiplexer
    // ------------------------------------------------------------------------

    always @(*) begin
        PRDATA = 32'd0;

        if (access && !PWRITE && mapped) begin
            case (idx)
                5'd0 : PRDATA = {30'd0, t_ctrl[0]};
                5'd1 : PRDATA = {16'd0, t_psc[0]};
                5'd2 : PRDATA = t_load[0];
                5'd3 : PRDATA = t_cmp[0];
                5'd4 : PRDATA = t_count[0];

                5'd5 : PRDATA = {30'd0, t_ctrl[1]};
                5'd6 : PRDATA = {16'd0, t_psc[1]};
                5'd7 : PRDATA = t_load[1];
                5'd8 : PRDATA = t_cmp[1];
                5'd9 : PRDATA = t_count[1];

                5'd10: PRDATA = {24'd0, pwm_ctrl};
                5'd11: PRDATA = {16'd0, pwm_psc};
                5'd12: PRDATA = {16'd0, pwm_per};
                5'd13: PRDATA = {16'd0, duty[0]};
                5'd14: PRDATA = {16'd0, duty[1]};
                5'd15: PRDATA = {16'd0, duty[2]};
                5'd16: PRDATA = {16'd0, duty[3]};

                5'd17: PRDATA = {24'd0, ien};
                5'd18: PRDATA = {24'd0, pending};
                5'd19: PRDATA = iprio;
                5'd20: PRDATA = {24'd0, ivalid, 4'd0, iid};
                5'd21: PRDATA = 32'h5449_4D31;

                default: PRDATA = 32'd0;
            endcase
        end
    end

    // Prevent unused-input warnings.
    wire unused = &{1'b0, PPROT, pcnt};

endmodule