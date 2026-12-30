module cpu
    import types::*;
(
    input logic reset,
    input logic clk
);

    parameter ADDR_WIDTH = 10;
    // parameter BITS = 8;

    // Control bus
    ctrl_signal_t ctrl;

    // Component outputs
    logic [31:0] pc_out;
    logic [31:0] rg1_out;
    logic [31:0] rg2_out;
    logic [31:0] ins_out;
    logic [31:0] ram_out;
    logic [31:0] alu_out;
    logic [31:0] pca_out;
    logic [31:0] shf_out;

    // Selected inputs
    logic [31:0] alu1_in;
    logic [31:0] alu2_in;
    logic [31:0] reg_in;
    logic [31:0] pc_add1_in;
    logic [31:0] pc_add2_in;

    // Register addresses
    logic [4:0] rd;
    logic [4:0] rs1;
    logic [4:0] rs2;
    assign rd = ins_out[11:7];
    assign rs1 = ins_out[19:15];
    assign rs2 = ins_out[24:20];

    // Multiplexers
    always_comb begin 
        case(ctrl.alu1_in) 
            A1_RG1: alu1_in = rg1_out;
            A1_PC: alu1_in = pc_out;
            default: alu1_in = 0;
        endcase
    end

    always_comb begin 
        case(ctrl.alu2_in) 
            A2_RG2: alu2_in = rg2_out;
            A2_IMM: alu2_in = ctrl.imm;
            A2_4: alu2_in = 4;
            A2_12BS: alu2_in = shf_out;
            default: alu2_in = 0;
        endcase
    end

    always_comb begin 
        case(ctrl.reg_in) 
            REG_ALU: reg_in = alu_out;
            REG_RAM: reg_in = ram_out;
            REG_12BS: reg_in = shf_out;
            default: reg_in = 0;
        endcase
    end

    always_comb begin 
        case(ctrl.pc_add1_in) 
            PCA1_PC: pc_add1_in = pc_out;
            PCA1_RG1: pc_add1_in = rg1_out;
            default: pc_add1_in = 0;
        endcase
    end

    always_comb begin 
        case(ctrl.pc_add2_in) 
            PCA2_IMM: pc_add2_in = ctrl.imm;
            PCA2_4: pc_add2_in = 4;
            default: pc_add2_in = 0;
        endcase
    end


    we_reg pc(
        .reset(reset),
        .clk(clk),
        .write_enable(ctrl.we.pc),
        .in(ctrl.clr_zero ? pca_out & ~1 : pca_out),
        .out(pc_out)
    );

    regfile rg(
        .reset(reset),
        .clk(clk),
        .write_enable(ctrl.we.rg),
        .write_data(reg_in),
        .write_reg(rd),
        .read_reg1(rs1),
        .read_reg2(rs2),
        .out_reg1(rg1_out),
        .out_reg2(rg2_out)
    );

    // INS is 1 so it reads data
    memory #(ADDR_WIDTH, 1) ins_mem
    (
        .reset(reset),
        .clk(clk),
        .write_enable(1'b0),                // no we for ins mem yet
        .write_data(32'b0),
        .write_loc({ADDR_WIDTH{1'b0}}),
        .write_lanes(4'b0),
        .read_loc(pc_out[ADDR_WIDTH-1:0]),
        .read_lanes(4'b1111),               // always read entire word
        .se(1'b0),
        .out(ins_out)
    );

    memory #(ADDR_WIDTH) ram
    (
        .reset(reset),
        .clk(clk),
        .write_enable(ctrl.we.ram),
        .write_data(rg2_out),
        .write_loc(alu_out[ADDR_WIDTH-1:0]),
        .write_lanes(ctrl.ram_wlanes),
        .read_loc(alu_out[ADDR_WIDTH-1:0]), 
        .read_lanes(ctrl.ram_rlanes),
        .se(ctrl.ram_se),
        .out(ram_out)
    );

    alu alu1(
        .a1(alu1_in),
        .a2(alu2_in),
        .mode(ctrl.alu_mode),
        .result(alu_out)
    );

    decoder dec(
        .instruction(ins_out),
        .alu_out(alu_out),
        .ctrl(ctrl)
    );

    adder pc_adder(
        .a1(pc_add1_in),
        .a2(pc_add2_in),
        .result(pca_out)
    );

    shift12 shifter(
        .in(ctrl.imm),
        .result(shf_out)
    );

endmodule
