module decoder
    import types::*;
(
    input   logic[31:0]     instruction,
    input   logic[31:0]     alu_out,
    output  ctrl_signal_t   ctrl
);

    r_type_t ins_r;
    i_type_t ins_i;
    // s_type_t ins_s;
    // b_type_t ins_b;
    // j_type_t ins_j;
    // u_type_t ins_u;
    assign ins_r = r_type_t'(instruction);
    assign ins_i = i_type_t'(instruction);
    // assign ins_s = s_type_t'(instruction);
    // assign ins_b = b_type_t'(instruction);
    // assign ins_j = j_type_t'(instruction);
    // assign ins_u = u_type_t'(instruction);

    typedef enum logic [1:0] { 
        ARITHMETIC,
        MEMORY,
        CONTROL,
        OTHER
    } ins_type_t;

    task automatic increment_pc();
        ctrl.pc_add1_in = PCA1_PC;
        ctrl.pc_add2_in = PCA2_4;
        ctrl.we.pc = 1;
    endtask

    task automatic R_type();
        ctrl.alu_mode = alu_mode_t'(ins_r.funct3);
        // manage duplicate funct3
        if (ins_r.funct7 == 7'b0100000) ctrl.alu_mode = alu_mode_t'(ins_r.funct3[0] ? RSE : SUB);
        ctrl.alu1_in = A1_RG1;
        ctrl.alu2_in = A2_RG2;
        ctrl.reg_in = REG_ALU;
        ctrl.we.rg = 1;
        increment_pc();
    endtask

    task automatic I_type(ins_type_t i);
        ctrl.alu_mode = alu_mode_t'({1'b0, ins_i.funct3});
        // manage duplicate funct3
        if (ins_i.funct3 == 3'b101 && instruction[31:25] == 7'b0100000) ctrl.alu_mode = RSE;
        case(i)
            ARITHMETIC: begin
                ctrl.alu1_in = A1_RG1;
                ctrl.alu2_in = A2_IMM;
                ctrl.imm = {{20{ins_i.imm[11]}}, ins_i.imm};    // sign-extended immediate
                ctrl.reg_in = REG_ALU;
                ctrl.we.rg = 1;
            end
            MEMORY: begin 
                ctrl.alu1_in = A1_RG1;
                ctrl.alu2_in = A2_IMM;
                ctrl.imm = {{20{ins_i.imm[11]}}, ins_i.imm};    // sign-extended immediate
                ctrl.reg_in = REG_RAM;
                ctrl.we.rg = 1;
                case(ins_i.funct3)
                    3'b000: begin 
                        ctrl.ram_rlanes = 4'b0001;
                        ctrl.ram_se     = 1;
                    end
                    3'b100: begin 
                        ctrl.ram_rlanes = 4'b0001; 
                    end
                    3'b001: begin 
                        ctrl.ram_rlanes = 4'b0011; 
                        ctrl.ram_se     = 1;
                    end
                    3'b101: begin 
                        ctrl.ram_rlanes = 4'b0011; 
                    end
                    3'b010: begin 
                        ctrl.ram_rlanes = 4'b1111; 
                    end
                    default: ctrl.ram_rlanes = 4'b0;
                endcase
            end
            CONTROL: begin 

            end
            OTHER: begin 

            end
        endcase
        increment_pc();
    endtask

    task automatic S_type();
    endtask

    task automatic B_type();
    endtask

    task automatic J_type();
        ctrl.we.rg = & alu_out; // use the pin to stop complaint
    endtask

    task automatic U_type();
    endtask

    always_comb begin
        ctrl = 0;
        casez(instruction)
            {{25{1'b?}}, 7'b0110011}: R_type();
            {{25{1'b?}}, 7'b0010011}: I_type(ARITHMETIC);   // i arithmetic
            {{25{1'b?}}, 7'b0000011}: I_type(MEMORY);       // i mem
            {{25{1'b?}}, 7'b0100011}: S_type();             // s mem
            {{25{1'b?}}, 7'b1100011}: B_type();             // b control
            {{25{1'b?}}, 7'b1101111}: U_type();             // j control
            {{25{1'b?}}, 7'b1100111}: I_type(CONTROL);      // i control
            {{25{1'b?}}, 7'b0010111}: U_type();             // add upper immediate to PC
            {{25{1'b?}}, 7'b0110111}: U_type();             // load upper immediate
            {{25{1'b?}}, 7'b1110011}: I_type(OTHER);        // environment (i type)
        endcase
    end
endmodule
