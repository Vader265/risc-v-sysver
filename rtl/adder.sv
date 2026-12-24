module adder
    import types::*;
(
    input   logic [31:0]    a1,
    input   logic [31:0]    a2,
    output  logic [31:0]    result
);

    assign result = a1 + a2;

endmodule
