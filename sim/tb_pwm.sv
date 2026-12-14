`timescale 1ns/1ps
module tb_pwm;
    reg clk = 0, reset = 1;
    reg [15:0] sw = 0;
    wire [15:0] led;
    wire [3:0] pwm;
    always #10 clk = ~clk;
    soc_top #(.INIT("firmware/topic05.hex")) dut
        (.clk(clk), .reset(reset), .sw(sw), .key_pressed(1'b0), .led(led), .pwm(pwm),
         .uart_txd(), .timer_irq(), .instret());

    integer writes = 0;
    always @(posedge clk) if (dut.psel && dut.penable && dut.pready) begin
        if (dut.pslverr) $fatal(1, "APB error");
        if (dut.pwrite && dut.paddr == 'h34) begin
            writes = writes + 1;
            $display("APB DUTY0 write = %0d", dut.pwdata);
        end
    end

    task check_duty(input integer expected);
        integer n, high_count;
        begin
            wait (led === expected[15:0]); // CPU wrote back its APB read result
            repeat (210) @(negedge clk);   // allow the PWM shadow register to update
            high_count = 0;
            for (n = 0; n < 100; n = n + 1) begin
                @(negedge clk);
                if (pwm[0] === 1'b1) high_count = high_count + 1;
                else if (pwm[0] !== 1'b0) $fatal(1, "Unknown PWM output");
            end
            if (high_count != expected) $fatal(1, "PWM high count = %0d", high_count);
            $display("PASS SW0=%b DUTY0=%0d PWM0 high=%0d/100 clocks", sw[0], led, high_count);
        end
    endtask

    initial begin
        $dumpfile("sim/topic05.vcd");
        $dumpvars(0, tb_pwm);
        repeat (5) @(negedge clk);
        reset = 0;
        check_duty(25);
        sw = 1;
        check_duty(75);
        sw = 0;
        check_duty(25);
        if (writes != 3) $fatal(1, "Expected 3 DUTY0 writes, got %0d", writes);
        $display("PASS tb_pwm");
        $finish;
    end
    initial #1000000 $fatal(1, "CPU/PWM timeout");
endmodule
