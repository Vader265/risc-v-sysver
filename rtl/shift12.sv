module shift12
    import types::*;
(
    input   logic [31:0]    in,
    output  logic [31:0]    result
);

    assign result = in << 12;

endmodule
