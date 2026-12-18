
module alu_decoder(
    input [1:0] ALUOp,
    input [6:0] op,
    input [6:0] funct7,
    input [2:0] funct3,
    output reg [3:0] ALUControl,
    output reg valid
);

always @(*) begin
    ALUControl = 4'b0000;
    valid = 1'b1;

    // I-type arithmetic instructions
    if (op == 7'b0010011) begin
        case (funct3)
            3'b000: ALUControl = 4'b0000; // ADDI
            3'b001: begin                 // SLLI
                if (funct7 == 7'b0000000)
                    ALUControl = 4'b0111;
                else
                    valid = 1'b0;
            end

            3'b010: ALUControl = 4'b0101; // SLTI
            3'b011: ALUControl = 4'b0110; // SLTIU
            3'b100: ALUControl = 4'b0100; // XORI

            3'b101: begin                 // SRLI / SRAI
                if (funct7 == 7'b0000000)
                    ALUControl = 4'b1000; // SRLI
                else if (funct7 == 7'b0100000)
                    ALUControl = 4'b1001; // SRAI
                else
                    valid = 1'b0;
            end

            3'b110: ALUControl = 4'b0011; // ORI
            3'b111: ALUControl = 4'b0010; // ANDI
        endcase
    end

    // R-type instructions
    else if (op == 7'b0110011 && ALUOp == 2'b10) begin
        case (funct3)

            3'b000: begin
                if (funct7 == 7'b0000000)
                    ALUControl = 4'b0000; // ADD
                else if (funct7 == 7'b0100000)
                    ALUControl = 4'b0001; // SUB
                else
                    valid = 1'b0;
            end

            3'b001: begin
                if (funct7 == 7'b0000000)
                    ALUControl = 4'b0111; // SLL
                else
                    valid = 1'b0;
            end

            3'b010: begin
                if (funct7 == 7'b0000000)
                    ALUControl = 4'b0101; // SLT
                else
                    valid = 1'b0;
            end

            3'b011: begin
                if (funct7 == 7'b0000000)
                    ALUControl = 4'b0110; // SLTU
                else
                    valid = 1'b0;
            end

            3'b100: begin
                if (funct7 == 7'b0000000)
                    ALUControl = 4'b0100; // XOR
                else
                    valid = 1'b0;
            end

            3'b101: begin
                if (funct7 == 7'b0000000)
                    ALUControl = 4'b1000; // SRL
                else if (funct7 == 7'b0100000)
                    ALUControl = 4'b1001; // SRA
                else
                    valid = 1'b0;
            end

            3'b110: begin
                if (funct7 == 7'b0000000)
                    ALUControl = 4'b0011; // OR
                else
                    valid = 1'b0;
            end

            3'b111: begin
                if (funct7 == 7'b0000000)
                    ALUControl = 4'b0010; // AND
                else
                    valid = 1'b0;
            end
        endcase
    end

    // Loads, stores, branches and other ALU operations
    else begin
        case (ALUOp)
            2'b00: ALUControl = 4'b0000; // ADD
            2'b01: ALUControl = 4'b0001; // SUB
            default: begin
                ALUControl = 4'b0000;
                valid = 1'b0;
            end
        endcase
    end
end

endmodule
