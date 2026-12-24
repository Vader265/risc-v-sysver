module memory
    import types::*;
    #(
        parameter ADDR_WIDTH = 10,
        parameter BITS = 8,
        parameter INS = 0
    )
(
    input   logic                       reset,
    input   logic                       clk,
    input   logic                       write_enable,
    input   logic [BITS-1:0]            write_data,
    input   logic [ADDR_WIDTH-1:0]      write_loc,
    input   logic [ADDR_WIDTH-1:0]      read_loc,
    output  logic [BITS-1:0]            out
);

    parameter SIZE = 2 ** ADDR_WIDTH;
    logic [BITS-1:0] mem [SIZE-1:0];

    initial begin
        if (INS) $readmemh("program.hex", mem);
    end

    always_ff @(posedge clk or negedge reset) begin
        if (!reset & !INS) begin
            integer i;
            for (i = 0; i < SIZE; i = i + 1) mem[i] <= {BITS{1'b0}};
        end else begin
            if (write_enable) mem[write_loc] <= write_data;
        end
    end

    assign out = mem[read_loc];

endmodule
