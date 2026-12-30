package types;
    typedef enum logic [3:0] { 
        ADD,    // 000 
        LEF,    // 001 
        LTS,    // 010 
        LTU,    // 011 
        XOR,    // 100 
        RZE,    // 101 
        OR,     // 110 
        AND,     // 111 
        SUB,    // 000, check funct7 = 010 0000
        RSE    // 101, check funct7 = 010 0000
    } alu_mode_t;

    typedef enum logic      {A1_RG1, A1_PC} alu1_in_t;
    typedef enum logic[1:0] {A2_RG2, A2_IMM, A2_4, A2_12BS} alu2_in_t;
    typedef enum logic[1:0] {REG_ALU, REG_RAM, REG_12BS} reg_in_t;
    typedef enum logic      {PCA1_PC, PCA1_RG1} pc_add1_in_t;
    typedef enum logic      {PCA2_IMM, PCA2_4} pc_add2_in_t;

    typedef struct packed {
        logic rg;
        logic pc;
        logic ram;
    } write_enable_t;

    typedef struct packed {
        logic [31:0]    imm;
        write_enable_t  we;
        alu1_in_t       alu1_in;
        alu2_in_t       alu2_in;
        reg_in_t        reg_in;
        pc_add1_in_t    pc_add1_in;
        pc_add2_in_t    pc_add2_in;
        alu_mode_t      alu_mode;
        logic           clr_zero;       // for JALR
        logic [3:0]     ram_wlanes; 
        logic [3:0]     ram_rlanes; 
        logic           ram_se; 
    } ctrl_signal_t;

    typedef struct packed {
        logic [6:0] funct7;
        logic [4:0] rs2;
        logic [4:0] rs1;
        logic [2:0] funct3;
        logic [4:0] rd;
        logic [6:0] opcode;
    } r_type_t;

    typedef struct packed {
        logic [11:0] imm;
        logic [4:0] rs1;
        logic [2:0] funct3;
        logic [4:0] rd;
        logic [6:0] opcode;
    } i_type_t;

    typedef struct packed {
        logic [6:0] imm_11_5;
        logic [4:0] rs2;
        logic [4:0] rs1;
        logic [2:0] funct3;
        logic [4:0] imm_4_0;
        logic [6:0] opcode;
    } s_type_t;

    typedef struct packed {
        logic [6:0] imm_12__10_5;
        logic [4:0] rs2;
        logic [4:0] rs1;
        logic [2:0] funct3;
        logic [4:0] imm_4_1__11;
        logic [6:0] opcode;
    } b_type_t;

    typedef struct packed {
        logic [19:0] imm_20__10_1__11__19_12;
        logic [4:0] rd;
        logic [6:0] opcode;
    } j_type_t;

    typedef struct packed {
        logic [19:0] imm_31_12;
        logic [4:0] rd;
        logic [6:0] opcode;
    } u_type_t;

endpackage
