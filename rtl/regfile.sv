module regfile
    import types::*;
(
    input   logic           reset,
    input   logic           clk,
    input   logic           write_enable,
    input   logic [31:0]    write_data,
    input   logic [4:0]     write_reg,
    input   logic [4:0]     read_reg1,
    input   logic [4:0]     read_reg2,
    output  logic [31:0]    out_reg1,
    output  logic [31:0]    out_reg2
);

    logic [31:0] register [31:0];

    always_ff @(posedge clk or negedge reset) begin
        if (!reset) begin
            integer i;
            for (i = 0; i < 32; i = i + 1) register[i] <= 32'b0;
        end else begin
            if (write_enable && (write_reg !== 0)) register[write_reg] <= write_data;
        end
        register[0] <= 0;
    end

    assign out_reg1 = register[read_reg1];
    assign out_reg2 = register[read_reg2];

endmodule
