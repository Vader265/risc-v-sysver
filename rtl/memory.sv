module memory
    import types::*;
    #(
        parameter ADDR_WIDTH = 10,
        parameter INS = 0
    )
(
    input   logic                       reset,
    input   logic                       clk,
    input   logic                       write_enable,
    input   logic [31:0]                write_data,
    input   logic [ADDR_WIDTH-1:0]      write_loc,
    input   logic [3:0]                 write_lanes,
    input   logic [ADDR_WIDTH-1:0]      read_loc,
    input   logic [3:0]                 read_lanes,
    input   logic                       se,
    output  logic [31:0]                out
);

    localparam SIZE = 2 ** ADDR_WIDTH;
    logic [7:0] mem [SIZE-1:0];

    // ADDR_WIDTH without -1 to allow extra bit to detect access outside memory bounds
    function logic[ADDR_WIDTH:0] sum_write_width (
        input logic[ADDR_WIDTH-1 : 0]   addr, 
        input logic[2:0]                i
    );
        sum_write_width = (ADDR_WIDTH+1)'(addr) + (ADDR_WIDTH+1)'(i);
    endfunction

    initial begin
        if (INS) $readmemh("programs/program.hex", mem);
    end

    always_ff @(posedge clk or negedge reset) begin
        if (!reset & !INS) begin
            integer i;
            for (i = 0; i < SIZE; i = i + 1) mem[i] <= {8'h00};
        end else if (write_enable & !INS) begin
            integer i;
            logic [ADDR_WIDTH:0] w_target;
            w_target = 0;
            for (i = 0; i < 4; i = i + 1) begin 
                if (write_lanes[i]) begin
                    w_target = sum_write_width(write_loc, 3'(i));
                    if (!w_target[ADDR_WIDTH]) mem[w_target[ADDR_WIDTH-1:0]] <= write_data[i*8 +: 8];
                end
            end
        end
    end

    always_comb begin 
        integer                 i;
        logic [ADDR_WIDTH:0]    r_target;
        logic [31:0]            out_before_se;
        logic                   sign;
        logic [1:0]             sign_idx;

        casez (read_lanes)
            4'b1??? : sign_idx = 2'd3;
            4'b01?? : sign_idx = 2'd2;
            4'b001? : sign_idx = 2'd1;
            default : sign_idx = 2'd0;
        endcase

        out = 0;
        out_before_se = 0;
        r_target = 0;
        for (i = 0; i < 4; i = i + 1) begin 
            if (read_lanes[i]) begin 
                r_target = sum_write_width(read_loc, 3'(i));
                if (!r_target[ADDR_WIDTH]) out_before_se[i*8 +: 8] = mem[r_target[ADDR_WIDTH-1:0]];
                else out_before_se[i*8 +: 8] = 8'hxx;
            end
        end

        sign = out_before_se[sign_idx * 8 + 7];
        if (!se) out = out_before_se;
        else begin 
            for (i = 0; i < 32; i = i + 1) begin 
                if (i > sign_idx * 8 + 7) out[i] = sign;
                else out[i] = out_before_se[i];
            end
        end
    end

endmodule
