module alu
    import types::*;
(
    input   logic [31:0]    a1,
    input   logic [31:0]    a2,
    mode_enum               mode,
    output  logic [31:0]    result
);

    always_comb begin : awc
        case(mode)
            ADD: result = a1 + a2;
            SUB: result = a1 - a2;
            AND: result = a1 & a2;
            OR: result = a1 | a2;
            XOR: result = a1 ^ a2;
            LEF: result = a1 << a2[4:0];
            RSE: result = $signed(a1) >>> a2[4:0];
            RZE: result = a1 >> a2[4:0];
            LTS: result = $signed(a1) < $signed(a2);
            LTU: result = a1 < a2;
        endcase
    end

endmodule