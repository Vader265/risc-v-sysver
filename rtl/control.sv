module control
    import types::*;
(
    input logic reset,
    input logic clk,
    input logic [31:0] data,
    // input logic [31:0] addr,
    output ctrl_signal ctrl,
    output logic[31:0] imm_out
);

    fde_mode_enum state;
    logic [7:0] step;
    logic [31:0] internal_cir;

    task fetch();
        case(step)
            1: ctrl <= {1, 1, MAR, PC, 0, 0};
            2: ctrl <= {1, 1, MDR, RAM, 0, 0};
            3: ctrl <= {0, 1, 0, MDR, 0, 0};    // get MDR on data bus
            4: internal_cir <= data;            // read instruction into internal CIR
            5: begin
                step <= 0;
                state <= DECODE;
            end
        endcase

        step = step + 1;
    endtask

    task R_type();
    endtask

    task I_type(instruction i);
        static i_type ins = i_type'(internal_cir);
        case(i)
            ARITHMETIC: begin
                case(step)
                    1: begin 
                        imm_out <= ins.imm;
                        ctrl <= 0;  // do nothing
                    end
                    2: begin
                        ctrl <= {1, ins.rd, ins.rs1, IMM, mode};
                    end
                endcase
            end
        endcase

        step = step + 1;
    endtask

    task S_type();
    endtask

    task B_type();
    endtask

    task J_type();
    endtask

    task U_type();
    endtask

    task decode();
        casez(internal_cir)
            {{25{1'b?}}, 7'b0110011}: R_type;
            {{25{1'b?}}, 7'b0010011}: I_type(ARITHMETIC);   // i arithmetic
            {{25{1'b?}}, 7'b0000011}: I_type(MEMORY);       // i mem
            {{25{1'b?}}, 7'b0100011}: S_type;               // s mem
            {{25{1'b?}}, 7'b1100011}: B_type;               // b control
            {{25{1'b?}}, 7'b1101111}: U_type;               // j control
            {{25{1'b?}}, 7'b1100111}: I_type(CONTROL);      // i control
            {{25{1'b?}}, 7'b0010111}: U_type;               // add upper immediate to PC
            {{25{1'b?}}, 7'b0110111}: U_type;               // load upper immediate
            {{25{1'b?}}, 7'b1110011}: I_type(OTHER);        // environment (i type)
        endcase
    endtask

    task execute();
    endtask

    always_ff @(posedge clk or negedge reset) begin
        if (!reset) begin
            ctrl <= 0;
            state <= FETCH;
            step <= 1;
        end else begin
            case(state)
                FETCH: fetch;
                DECODE: decode;
                EXECUTE: execute;
            endcase     
        end
    end

endmodule