
`timescale 1ns/1ps

module tb_Alu_decoder;

    reg [1:0] ALUOp;
    reg [6:0] op;
    reg [6:0] funct7;
    reg [2:0] funct3;

    wire [3:0] ALUControl;
    wire valid;

    integer passed = 0;
    integer failed = 0;

    alu_decoder dut (
        .ALUOp(ALUOp),
        .op(op),
        .funct7(funct7),
        .funct3(funct3),
        .ALUControl(ALUControl),
        .valid(valid)
    );

    task check;
        input [1:0] aluop;
        input [6:0] opcode;
        input [6:0] f7;
        input [2:0] f3;
        input [3:0] expected_control;
        input expected_valid;
        input [200*8:1] label;
        begin
            ALUOp = aluop;
            op = opcode;
            funct7 = f7;
            funct3 = f3;
            #5;

            if (ALUControl === expected_control &&
                valid === expected_valid) begin
                $display("PASS: %0s", label);
                passed = passed + 1;
            end else begin
                $display("FAIL: %0s | control=%b valid=%b",
                         label, ALUControl, valid);
                failed = failed + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("ALU_decoder.vcd");
        $dumpvars(0, tb_Alu_decoder);

        // R-type valid encodings
        check(2'b10, 7'b0110011, 7'b0000000, 3'b000, 4'b0000, 1, "ADD");
        check(2'b10, 7'b0110011, 7'b0100000, 3'b000, 4'b0001, 1, "SUB");
        check(2'b10, 7'b0110011, 7'b0000000, 3'b001, 4'b0111, 1, "SLL");
        check(2'b10, 7'b0110011, 7'b0000000, 3'b010, 4'b0101, 1, "SLT");
        check(2'b10, 7'b0110011, 7'b0000000, 3'b011, 4'b0110, 1, "SLTU");
        check(2'b10, 7'b0110011, 7'b0000000, 3'b100, 4'b0100, 1, "XOR");
        check(2'b10, 7'b0110011, 7'b0000000, 3'b101, 4'b1000, 1, "SRL");
        check(2'b10, 7'b0110011, 7'b0100000, 3'b101, 4'b1001, 1, "SRA");
        check(2'b10, 7'b0110011, 7'b0000000, 3'b110, 4'b0011, 1, "OR");
        check(2'b10, 7'b0110011, 7'b0000000, 3'b111, 4'b0010, 1, "AND");

        // Invalid R-type funct7 encodings
        check(2'b10, 7'b0110011, 7'b0000001, 3'b000, 4'b0000, 0, "Invalid ADD funct7");
        check(2'b10, 7'b0110011, 7'b0100001, 3'b000, 4'b0000, 0, "Invalid SUB funct7");
        check(2'b10, 7'b0110011, 7'b0100000, 3'b001, 4'b0000, 0, "Invalid SLL funct7");
        check(2'b10, 7'b0110011, 7'b0000001, 3'b010, 4'b0000, 0, "Invalid SLT funct7");

        // I-type shifts
        check(2'b00, 7'b0010011, 7'b0000000, 3'b001, 4'b0111, 1, "SLLI");
        check(2'b00, 7'b0010011, 7'b0000000, 3'b101, 4'b1000, 1, "SRLI");
        check(2'b00, 7'b0010011, 7'b0100000, 3'b101, 4'b1001, 1, "SRAI");

        // Invalid I-type shifts
        check(2'b00, 7'b0010011, 7'b0000001, 3'b001, 4'b0000, 0, "Invalid SLLI");
        check(2'b00, 7'b0010011, 7'b0000001, 3'b101, 4'b0000, 0, "Invalid SRLI");
        check(2'b00, 7'b0010011, 7'b0100001, 3'b101, 4'b0000, 0, "Invalid SRAI");

        // Other I-type operations
        check(2'b00, 7'b0010011, 7'b1111111, 3'b000, 4'b0000, 1, "ADDI");
        check(2'b00, 7'b0010011, 7'b1111111, 3'b010, 4'b0101, 1, "SLTI");
        check(2'b00, 7'b0010011, 7'b1111111, 3'b011, 4'b0110, 1, "SLTIU");
        check(2'b00, 7'b0010011, 7'b1111111, 3'b100, 4'b0100, 1, "XORI");
        check(2'b00, 7'b0010011, 7'b1111111, 3'b110, 4'b0011, 1, "ORI");
        check(2'b00, 7'b0010011, 7'b1111111, 3'b111, 4'b0010, 1, "ANDI");

        $display("\n==============================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("==============================");

        $finish;
    end

endmodule
