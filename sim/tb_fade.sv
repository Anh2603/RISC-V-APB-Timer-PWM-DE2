`timescale 1ns/1ps
module tb_fade;
    reg clk = 0;
    reg [1:0] keys = 2'b10;
    reg [15:0] switches = 0;
    wire [17:0] red;
    wire [8:0] green;
    always #10 clk = ~clk;
    top_de2 #(.FILTER_BITS(3)) board(.CLOCK_50(clk), .KEY(keys), .SW(switches),
        .LEDR(red), .LEDG(green), .UART_TXD());
    task wait_pwm(input integer duty);
        integer i, high_count;
        begin
            wait(red === (32768 + duty));
            repeat (205) @(negedge clk);
            high_count = 0;
            for (i=0; i<100; i=i+1) begin
                @(negedge clk);
                if (green[0] === 1'b1) high_count = high_count + 1;
                else if (green[0] !== 1'b0) $fatal(1,"unknown LEDG0");
            end
            if (high_count != duty) $fatal(1,"PWM mismatch");
        end
    endtask
    integer duty;
    initial begin
        $dumpfile("sim/fade.vcd");
        $dumpvars(1,tb_fade);
        repeat (8) @(negedge clk);
        keys[0] = 1;
        wait(red === 25);
        wait(board.soc.topic05.t_psc[0] === 16'd1999 && board.soc.topic05.t_load[0] === 32'd999);
        // Accelerate only the timer prescaler and button filter for this regression.
        force board.soc.topic05.u_t0.psc = 16'd1;
        @(negedge clk); keys[1] = 0;
        repeat(2) @(negedge clk); keys[1] = 1;
        repeat(500) @(negedge clk);
        if(red !== 25) $fatal(1,"bounce toggled mode");
        keys[1] = 0;
        wait_pwm(0);
        for (duty=5; duty<=100; duty=duty+5) wait_pwm(duty);
        $display("PASS held KEY1: automatic ramp 0 to 100");
        keys[1] = 1;
        switches = 1;
        for (duty=95; duty>=0; duty=duty-5) wait_pwm(duty);
        wait_pwm(5);
        $display("PASS automatic ramp 100 to 0 and reversal");
        keys[1] = 0;
        wait(red === 75);
        keys[1] = 1;
        repeat (4000) @(negedge clk);
        if(red !== 75) $fatal(1,"manual mode did not persist");
        switches = 0;
        wait(red === 25);
        $display("PASS return to manual; SW0 selects 75 and 25");
        $finish;
    end
    initial #4000000 $fatal(1,"board test timeout");
endmodule
