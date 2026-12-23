package types;
    typedef enum logic [3:0] { 
        ADD,    // 000 
        LEF,    // 001 
        LTS,    // 010 
        LTU,    // 011 
        XOR,    // 100 
        RSE,    // 101 
        OR,     // 110 
        AND,     // 111 
        SUB,    // 000, check funct7 = 010 0000
        RZE    // 101, check funct7 = 010 0000
        } alu_mode_enum;
    typedef enum logic [1:0] { FETCH, DECODE, EXECUTE } fde_mode_enum;
    // extra byte long to allow non regfile to be selected
    typedef enum logic [5:0] { ALU = 6'b100000, PC, MAR, MDR, RAM, IMM } reg_addr_t;
    typedef enum logic [2:0] { ARITHMETIC, MEMORY, CONTROL, OTHER } instruction;

    typedef struct packed {
        logic write_enable;
        reg_addr_t rd;     
        reg_addr_t rs1;
        reg_addr_t rs2;
        alu_mode_enum alu_mode;
    } ctrl_signal;

    typedef struct packed {
        logic [6:0] funct7;
        logic [4:0] rs2;
        logic [4:0] rs1;
        logic [2:0] funct3;
        logic [4:0] rd;
        logic [6:0] opcode;
    } r_type;

    typedef struct packed {
        logic [11:0] imm;
        logic [4:0] rs1;
        logic [2:0] funct3;
        logic [4:0] rd;
        logic [6:0] opcode;
    } i_type;

    typedef struct packed {
        logic [6:0] imm_11_5;
        logic [4:0] rs2;
        logic [4:0] rs1;
        logic [2:0] funct3;
        logic [4:0] imm_4_0;
        logic [6:0] opcode;
    } s_type;

    typedef struct packed {
        logic [6:0] imm_12__10_5;
        logic [4:0] rs2;
        logic [4:0] rs1;
        logic [2:0] funct3;
        logic [4:0] imm_4_1__11;
        logic [6:0] opcode;
    } b_type;

    typedef struct packed {
        logic [19:0] imm_20__10_1__11__19_12;
        logic [4:0] rd;
        logic [6:0] opcode;
    } j_type;

    typedef struct packed {
        logic [19:0] imm_31_12;
        logic [4:0] rd;
        logic [6:0] opcode;
    } u_type;

endpackage












