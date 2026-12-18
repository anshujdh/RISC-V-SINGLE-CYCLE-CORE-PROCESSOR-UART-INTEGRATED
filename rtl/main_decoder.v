
module main_decoder(
    input zero, N, C, V,
    input [6:0] op,
    input [2:0] funct3,

    output Link, JALR, LUI, AUIPC,
    output RegWrite, MemWrite, ResultSrc, ALUSrc, PCSrc,
    output [2:0] ImmSrc,
    output [1:0] ALUOp,
    output reg valid
);

    wire jal;
    wire jalr;
    wire branch;

    reg branch_condition;

    assign jal    = (op == 7'b1101111);
    assign jalr   = (op == 7'b1100111);
    assign LUI    = (op == 7'b0110111);
    assign AUIPC  = (op == 7'b0010111);
    assign branch = (op == 7'b1100011);

    // Validate supported instruction encodings
    always @(*) begin
        valid = 1'b0;

        case (op)

            // Loads: LB, LH, LW, LBU, LHU
            7'b0000011:
                valid = (funct3 == 3'b000) ||
                        (funct3 == 3'b001) ||
                        (funct3 == 3'b010) ||
                        (funct3 == 3'b100) ||
                        (funct3 == 3'b101);

            // Stores: SB, SH, SW
            7'b0100011:
                valid = (funct3 == 3'b000) ||
                        (funct3 == 3'b001) ||
                        (funct3 == 3'b010);

            // Branches: BEQ, BNE, BLT, BGE, BLTU, BGEU
            7'b1100011:
                valid = (funct3 == 3'b000) ||
                        (funct3 == 3'b001) ||
                        (funct3 == 3'b100) ||
                        (funct3 == 3'b101) ||
                        (funct3 == 3'b110) ||
                        (funct3 == 3'b111);

            // JALR requires funct3 = 000
            7'b1100111:
                valid = (funct3 == 3'b000);

            // These opcodes have no funct3 restrictions here.
            // Their detailed encoding validation is handled elsewhere.
            7'b0110011, // R-type
            7'b0010011, // I-type
            7'b1101111, // JAL
            7'b0110111, // LUI
            7'b0010111: valid = 1'b1;                // AUIPC
                
            // FENCE: supported as a no-op in this single-hart core
            7'b0001111: valid = (funct3 == 3'b000) &&
                        (op == 7'b0001111) &&
                        (/* rd */ 1'b1);
                
            default:
                valid = 1'b0;
        endcase
    end

    // Register write
    assign RegWrite =
        (op == 7'b0000011) |
        (op == 7'b0110011) |
        (op == 7'b0010011) |
        jal | jalr | LUI | AUIPC;

    assign MemWrite = (op == 7'b0100011);

    assign Link = jal | jalr;

    assign ResultSrc = (op == 7'b0000011);

    assign ALUSrc =
        (op == 7'b0000011) |
        (op == 7'b0100011) |
        (op == 7'b0010011) |
        jalr;

    assign JALR = jalr;

    assign ImmSrc =
        (op == 7'b0100011) ? 3'b001 :
        branch             ? 3'b010 :
        (LUI | AUIPC)      ? 3'b011 :
        jal                ? 3'b100 :
                             3'b000;

    assign ALUOp =
        (op == 7'b1100011) ? 2'b01 :
        (op == 7'b0110011) ? 2'b10 :
                             2'b00;

    // Branch condition
    always @(*) begin
        case (funct3)
            3'b000: branch_condition = zero;
            3'b001: branch_condition = ~zero;
            3'b100: branch_condition = N ^ V;
            3'b101: branch_condition = ~(N ^ V);
            3'b110: branch_condition = ~C;
            3'b111: branch_condition = C;
            default: branch_condition = 1'b0;
        endcase
    end

    assign PCSrc = (branch & branch_condition) | jal;

endmodule
