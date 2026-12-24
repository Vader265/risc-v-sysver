module we_reg
(
    input   logic           reset,
    input   logic           clk,
    input   logic           write_enable,
    input   logic [31:0]    in,
    output  logic [31:0]    out
);

always_ff @(posedge clk or negedge reset) begin 
    if (!reset) out <= 0;
    else begin 
        if (write_enable) out <= in;
    end
end

endmodule
