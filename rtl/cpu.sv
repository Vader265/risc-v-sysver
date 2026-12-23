module cpu
    import types::*;
(
    input logic reset,
    input logic clk
);

    // Define buses and reset/clock signals
    logic [31:0] data;
    logic [31:0] addr;
    ctrl_signal ctrl;

    // Define component outputs
    logic [31:0] alu_out;
    logic [31:0] x_out1;
    logic [31:0] x_out2;
    logic [31:0] pc;
    logic [31:0] mar;
    logic [31:0] mdr;
    logic [31:0] imm_out;
    logic [31:0] writeback_data;

    // Intermediate
    logic w_components_not_regfile;
    assign w_components_not_regfile = ctrl.rd[5];

    // Define memory output and register/RAM write enable
    logic [31:0] ram_out;
    bit mem_write;
    bit reg_write;
    assign mem_write = w_components_not_regfile & ctrl.write_enable;
    assign reg_write = !w_components_not_regfile & ctrl.write_enable;

    // Define destination and sources
    logic [31:0] rd;
    logic [31:0] rs1;
    logic [31:0] rs2;

    // Wire up components
    alu alu1(.a1(rs1), .a2(rs2), .mode(ctrl.alu_mode), .result(alu_out));
    control control1(.reset(reset), .clk(clk), .data(data), .ctrl(ctrl), .imm_out(imm_out));
    regfile x(
        .reset(reset),
        .clk(clk),
        .write_enable(reg_write),
        .write_data(data),
        .write_reg(rd),
        .read_reg1(rs1),
        .read_reg2(rs2),
        .out_reg1(x_out1),
        .out_reg2(x_out2)
    );
    memory ram(
        .reset(reset),
        .clk(clk),
        .write_enable(mem_write),
        .write_data(data),
        .write_reg(rsd),
        .read_reg(addr),
        .out_reg(ram_out)
    );

    // Define selected component outputs
    logic [31:0] comp1;
    logic [31:0] comp2;

    // Choose component based on control signal
    always_comb begin
        case(ctrl.rs1)
            ALU: comp1 = alu_out;
            PC: comp1 = pc;
            MAR: comp1 = mar;
            MDR: comp1 = mdr;
            RAM: comp1 = ram_out;
            IMM: comp1 = imm_out;
        endcase
        case(ctrl.rs2)
            ALU: comp2 = alu_out;
            PC: comp2 = pc;
            MAR: comp2 = mar;
            MDR: comp2 = mdr;
            RAM: comp2 = ram_out;
            IMM: comp2 = imm_out;
        endcase
    end

    // Choose sources based on whether components or registers chosen
    assign rs1 = ctrl.rs1[5] ? comp1 : x_out1;
    assign rs2 = ctrl.rs2[5] ? comp2 : x_out2;


endmodule