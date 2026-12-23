module memory
    import types::*;
(
    input   logic           reset,
    input   logic           clk,
    input   logic           write_enable,
    input   logic [31:0]    write_data,
    input   logic [4:0]     write_reg,
    input   logic [4:0]     read_reg,
    output  logic [31:0]    out_reg
);

    parameter SIZE = {32{1'b1}};

    logic [31:0] mem [SIZE:0];

    initial begin
        $readmemh("program.hex", mem);
    end

    always_ff @(posedge clk or negedge reset) begin
        if (!reset) begin
            integer i;
            for (i = 0; i <= SIZE; i = i + 1) register[i] <= 32'b0;
        end else begin
            if (write_enable && (write_reg !== 0)) register[write_reg] <= write_data;
        end
    end

    assign out_reg = register[read_reg];

endmodule