
module cpu_tb;

    logic reset;
    logic clk;

    cpu cpu1 (
        .reset(reset),
        .clk(clk)
    );

    // 10 ns clock period
    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("cpu.vcd");
        $dumpvars(0, cpu_tb);
        
        reset = 0;

        // Hold reset for two clock edges
        repeat (2) @(posedge clk);
        #1 reset = 1;

        // Execute three instructions
        repeat (3) @(posedge clk);
        #1;

        // Check architectural state
        if (cpu1.rg.register[1] !== 32'd5)
            $fatal(1, "x1 incorrect: %h", cpu1.rg.register[1]);

        if (cpu1.rg.register[2] !== 32'd7)
            $fatal(1, "x2 incorrect: %h", cpu1.rg.register[2]);

        if (cpu1.rg.register[3] !== 32'd12)
            $fatal(1, "x3 incorrect: %h", cpu1.rg.register[3]);

        $display("CPU arithmetic test PASSED");
        $finish;    // won't stop otherwise
    end

endmodule
