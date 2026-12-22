module alu_tb
    import types::*;
();
    logic [31:0]    a1;
    logic [31:0]    a2;
    alu_mode_enum       mode;
    logic [31:0]    result;

    alu alu1(.a1(a1), .a2(a2), .mode(mode), .result(result));

    parameter DISPLAY_SUCCESS = 0;

    task run_test(input string name, input int in1, input int in2, input alu_mode_enum test_mode, input int expected, inout int pass, inout int total);
        total = total + 1;
        pass = pass + 1;
        a1 = in1;
        a2 = in2;
        mode = test_mode;
        #10;
        assert (result == expected);
        else begin
            $display("%s failed: got %0d, expected %0d", name, result, expected);
            pass = pass - 1;
        end
        if (DISPLAY_SUCCESS == 1)
            $display("%s succeeded", name);
    endtask

    initial begin
        integer total, pass;
        total = 0;
        pass = 0;

        // ADD
        run_test("ADD 1", 0, 0, ADD, 0, pass, total);
        run_test("ADD 2", 1, 0, ADD, 1, pass, total);
        run_test("ADD 3", 0, 1, ADD, 1, pass, total);
        run_test("ADD 4", 3, 4, ADD, 7, pass, total);
        run_test("ADD 5", -3, 4, ADD, 1, pass, total);
        run_test("ADD 6", -3, -4, ADD, -7, pass, total);
        run_test("ADD 7", {32{1'b1}}, 1, ADD, 0, pass, total);
        run_test("ADD 8", -1, 0, ADD, {32{1'b1}}, pass, total);

        // SUB
        run_test("SUB 1", 0, 0, SUB, 0, pass, total);
        run_test("SUB 2", 1, 0, SUB, 1, pass, total);
        run_test("SUB 3", 0, -1, SUB, 1, pass, total);
        run_test("SUB 4", 3, -4, SUB, 7, pass, total);
        run_test("SUB 5", -3, -4, SUB, 1, pass, total);
        run_test("SUB 6", -3, 4, SUB, -7, pass, total);
        run_test("SUB 7", {32{1'b1}}, -1, SUB, 0, pass, total);
        run_test("SUB 8", -1, 0, SUB, {32{1'b1}}, pass, total);

        // AND
        run_test("AND 1", 0, 0, AND, 0, pass, total);
        run_test("AND 2", -1, -1, AND, -1, pass, total);
        run_test("AND 3", -1, 0, AND, 0, pass, total);
        run_test("AND 4", 32'hAAAAAAAA, 32'h55555555, AND, 0, pass, total);
        run_test("AND 5", 32'hAAAAAAAA, 32'hFFFFFFFF, AND, 32'hAAAAAAAA, pass, total);
        run_test("AND 6", 32'h12345678, 32'hFFFF0000, AND, 32'h12340000, pass, total);
        run_test("AND 7", 32'h0000FFFF, 32'hFFFF0000, AND, 0, pass, total);
        run_test("AND 8", 32'h80000001, 32'h80000000, AND, 32'h80000000, pass, total);

        // OR
        run_test("OR 1", 0, 0, OR, 0, pass, total);
        run_test("OR 2", -1, -1, OR, -1, pass, total);
        run_test("OR 3", -1, 0, OR, -1, pass, total);
        run_test("OR 4", 32'hAAAAAAAA, 32'h55555555, OR, 32'hFFFFFFFF, pass, total);
        run_test("OR 5", 32'hAAAAAAAA, 32'hFFFFFFFF, OR, 32'hFFFFFFFF, pass, total);
        run_test("OR 6", 32'h12340000, 32'h00005678, OR, 32'h12345678, pass, total);
        run_test("OR 7", 32'h0000FFFF, 32'hFFFF0000, OR, 32'hFFFFFFFF, pass, total);
        run_test("OR 8", 32'h80000000, 32'h00000001, OR, 32'h80000001, pass, total);

        // XOR
        run_test("XOR 1", 0, 0, XOR, 0, pass, total);
        run_test("XOR 2", -1, -1, XOR, 0, pass, total);
        run_test("XOR 3", -1, 0, XOR, -1, pass, total);
        run_test("XOR 4", 32'hAAAAAAAA, 32'h55555555, XOR, 32'hFFFFFFFF, pass, total);
        run_test("XOR 5", 32'hAAAAAAAA, 32'hFFFFFFFF, XOR, 32'h55555555, pass, total);
        run_test("XOR 6", 32'h12345678, 32'hFFFF0000, XOR, 32'hEDCB5678, pass, total);
        run_test("XOR 7", 32'h0000FFFF, 32'hFFFF0000, XOR, 32'hFFFFFFFF, pass, total);
        run_test("XOR 8", 32'h80000001, 32'h80000000, XOR, 1, pass, total);

        // LEF (logical left shift)
        run_test("LEF 1", 1, 0, LEF, 1, pass, total);
        run_test("LEF 2", 1, 1, LEF, 2, pass, total);
        run_test("LEF 3", 1, 31, LEF, 32'h80000000, pass, total);
        run_test("LEF 4", 32'h80000000, 1, LEF, 0, pass, total);
        run_test("LEF 5", 32'hFFFFFFFF, 4, LEF, 32'hFFFFFFF0, pass, total);
        run_test("LEF 6", 32'h12345678, 8, LEF, 32'h34567800, pass, total);
        run_test("LEF 7", 32'h00000001, 32, LEF, 1, pass, total);
        run_test("LEF 8", 32'h00000001, 33, LEF, 2, pass, total);

        // RSE (arithmetic right shift)
        run_test("RSE 1", 0, 0, RSE, 0, pass, total);
        run_test("RSE 2", -1, 1, RSE, -1, pass, total);
        run_test("RSE 3", -2, 1, RSE, -1, pass, total);
        run_test("RSE 4", -8, 2, RSE, -2, pass, total);
        run_test("RSE 5", 32'h80000000, 1, RSE, 32'hC0000000, pass, total);
        run_test("RSE 6", 32'h80000000, 31, RSE, -1, pass, total);
        run_test("RSE 7", 32'h7FFFFFFF, 1, RSE, 32'h3FFFFFFF, pass, total);
        run_test("RSE 8", 32'h80000000, 32, RSE, 32'h80000000, pass, total);

        // RZE (logical right shift)
        run_test("RZE 1", 0, 0, RZE, 0, pass, total);
        run_test("RZE 2", -1, 1, RZE, 32'h7FFFFFFF, pass, total);
        run_test("RZE 3", -1, 31, RZE, 1, pass, total);
        run_test("RZE 4", 32'h80000000, 1, RZE, 32'h40000000, pass, total);
        run_test("RZE 5", 32'h80000000, 31, RZE, 1, pass, total);
        run_test("RZE 6", 32'h12345678, 4, RZE, 32'h01234567, pass, total);
        run_test("RZE 7", 32'hFFFFFFFF, 32, RZE, 32'hFFFFFFFF, pass, total);
        run_test("RZE 8", 32'h80000001, 33, RZE, 32'h40000000, pass, total);

        // LTS (signed less than)
        run_test("LTS 1", 0, 0, LTS, 0, pass, total);
        run_test("LTS 2", 1, 2, LTS, 1, pass, total);
        run_test("LTS 3", 2, 1, LTS, 0, pass, total);
        run_test("LTS 4", -1, 0, LTS, 1, pass, total);
        run_test("LTS 5", 0, -1, LTS, 0, pass, total);
        run_test("LTS 6", -2, -1, LTS, 1, pass, total);
        run_test("LTS 7", 32'h80000000, 32'h7FFFFFFF, LTS, 1, pass, total);
        run_test("LTS 8", 32'h7FFFFFFF, 32'h80000000, LTS, 0, pass, total);

        // LTU (unsigned less than)
        run_test("LTU 1", 0, 0, LTU, 0, pass, total);
        run_test("LTU 2", 1, 2, LTU, 1, pass, total);
        run_test("LTU 3", 2, 1, LTU, 0, pass, total);
        run_test("LTU 4", -1, 0, LTU, 0, pass, total);
        run_test("LTU 5", 0, -1, LTU, 1, pass, total);
        run_test("LTU 6", -2, -1, LTU, 1, pass, total);
        run_test("LTU 7", 32'h80000000, 32'h7FFFFFFF, LTU, 0, pass, total);
        run_test("LTU 8", 32'h7FFFFFFF, 32'h80000000, LTU, 1, pass, total);

        $display("%0d / %0d passed.", pass, total);
    end

endmodule