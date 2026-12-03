`timescale 1ns / 1ps

module tb_interrupt_generator;

    reg sys_clk;
    reg sys_rst;
    reg int_en;
    reg int_clr;
    reg sig_in;

    wire int_out;

    interrupt_generator dut (
        .sys_clk(sys_clk),
        .sys_rst(sys_rst),
        .int_en(int_en),
        .int_clr(int_clr),
        .sig_in(sig_in),
        .int_out(int_out)
    );

    always #5 sys_clk = ~sys_clk;

    initial begin
        sys_clk = 1'b0;
        sys_rst = 1'b1;
        int_en  = 1'b0;
        int_clr = 1'b0;
        sig_in  = 1'b0;

        // Hold reset for five clock cycles
        repeat (5) @(posedge sys_clk);
        sys_rst = 1'b0;

        // Test 1: enabled interrupt
        int_en = 1'b1;
        sig_in = 1'b1;

        repeat (5) @(posedge sys_clk);
        #1;

        if (int_out == 1'b1)
            $display("TEST 1 PASSED: Interrupt generated once");
        else
            $display("TEST 1 FAILED");

        // Test 2: interrupt remains high
        sig_in = 1'b0;
        repeat (3) @(posedge sys_clk);
        #1;

        if (int_out == 1'b1)
            $display("TEST 2 PASSED: Interrupt remains asserted");
        else
            $display("TEST 2 FAILED");

        // Clear the interrupt
        int_clr = 1'b1;
        @(posedge sys_clk);
        #1;
        int_clr = 1'b0;

        if (int_out == 1'b0)
            $display("TEST 3 PASSED: Interrupt cleared");
        else
            $display("TEST 3 FAILED");

        // Test 4: disabled interrupt
        int_en  = 1'b0;
        sig_in  = 1'b1;

        repeat (5) @(posedge sys_clk);
        #1;

        if (int_out == 1'b0)
            $display("TEST 4 PASSED: Disabled interrupt ignored");
        else
            $display("TEST 4 FAILED");

        sig_in = 1'b0;

        $display("ALL INTERRUPT GENERATOR TESTS COMPLETE");
        $finish;
    end

endmodule