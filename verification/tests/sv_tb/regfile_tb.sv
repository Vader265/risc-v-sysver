module regfile_tb
    import types::*;
();
    logic           reset;
    logic           clk;
    logic           write_enable;
    logic [31:0]    write_data;
    logic [4:0]     write_reg;
    logic [4:0]     read_reg1;
    logic [4:0]     read_reg2;
    logic [31:0]    out_reg1;
    logic [31:0]    out_reg2;

    regfile regfile1(
        .reset(reset), 
        .clk(clk), 
        .write_enable(write_enable), 
        .write_data(write_data), 
        .write_reg(write_reg), 
        .read_reg1(read_reg1), 
        .read_reg2(read_reg2), 
        .out_reg1(out_reg1), 
        .out_reg2(out_reg2));

    parameter DISPLAY_SUCCESS = 0;

    task run_test(
        input string        name,
        input logic         in_write_enable,
        input logic [31:0]  in_write_data,
        input logic [4:0]   in_write_reg,
        input logic [4:0]   in_read_reg1,
        input logic [4:0]   in_read_reg2,
        input logic [31:0]  expected_out_reg1,
        input logic [31:0]  expected_out_reg2, 
        inout int           pass, 
        inout int           total
        );

        total = total + 2;
        pass = pass + 2;

        write_enable = in_write_enable;
        write_data = in_write_data;
        write_reg = in_write_reg;
        read_reg1 = in_read_reg1;
        read_reg2 = in_read_reg2;

        clk = 0;
        #10;
        clk = 1;
        #10;
        clk = 0;

        assert (expected_out_reg1 == out_reg1);
        else begin
            $display("%s failed: got %0d, expected %0d", name, out_reg1, expected_out_reg1);
            pass = pass - 1;
        end

        assert (expected_out_reg2 == out_reg2);
        else begin
            $display("%s failed: got %0d, expected %0d", name, out_reg2, expected_out_reg2);
            pass = pass - 1;
        end

        if (DISPLAY_SUCCESS == 1)
            $display("%s succeeded", name);
    endtask

    initial begin
        integer pass, total;
        pass = 0;
        total = 0;

        clk = 0;
        reset = 1;
        #5;

        reset = 0;
        #10;
        reset = 1;
        #10;
        // Initial state
        run_test("INITIAL 1", 0, 0, 0, 0, 0, 0, 0, pass, total);

        // Write enable cannot overwrite 0
        run_test("CANNOT OVERWRITE 0", 1, 1, 0, 0, 0, 0, 0, pass, total);

        // Write 1 to x1
        run_test("WRITE 1", 1, 1, 1, 0, 0, 0, 0, pass, total);

        // Read 1 from x1
        run_test("READ WRITTEN 1", 0, 0, 0, 1, 0, 1, 0, pass, total);

        // Independent registers
        run_test("WRITE 2", 1, 32'h12345678, 2, 0, 0, 0, 0, pass, total);
        run_test("WRITE 3", 1, 32'hABCDEF01, 3, 0, 0, 0, 0, pass, total);

        // Read from both ports simultaneously
        run_test("READ 2 AND 3", 0, 0, 0, 2, 3,
                 32'h12345678, 32'hABCDEF01, pass, total);

        // Reverse the read ports
        run_test("READ 3 AND 2", 0, 0, 0, 3, 2,
                 32'hABCDEF01, 32'h12345678, pass, total);

        // Read the same register from both ports
        run_test("READ SAME REG", 0, 0, 0, 2, 2,
                 32'h12345678, 32'h12345678, pass, total);

        // Overwrite an existing register
        run_test("OVERWRITE 2", 1, 32'hFFFFFFFF, 2, 0, 0, 0, 0, pass, total);
        run_test("READ OVERWRITTEN", 0, 0, 0, 2, 3,
                 32'hFFFFFFFF, 32'hABCDEF01, pass, total);

        // Check that overwriting one register doesn't affect another
        run_test("WRITE 4", 1, 32'h80000000, 4, 0, 0, 0, 0, pass, total);
        run_test("READ 3 AND 4", 0, 0, 0, 3, 4,
                 32'hABCDEF01, 32'h80000000, pass, total);

        // Test upper register boundary
        run_test("WRITE 31", 1, 32'hDEADBEEF, 31, 0, 0, 0, 0, pass, total);
        run_test("READ 31", 0, 0, 0, 31, 31,
                 32'hDEADBEEF, 32'hDEADBEEF, pass, total);

        // Test writing while reading another register
        run_test("WRITE 5 READ 31", 1, 32'hCAFEBABE, 5, 31, 5,
                 32'hDEADBEEF, 32'hCAFEBABE, pass, total);

        // Check that previously stored values persist
        run_test("PERSISTENCE", 0, 0, 0, 2, 5,
                 32'hFFFFFFFF, 32'hCAFEBABE, pass, total);

        $display("%0d / %0d passed.", pass, total);
    end


endmodule
