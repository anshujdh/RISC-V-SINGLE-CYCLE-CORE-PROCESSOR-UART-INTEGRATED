
`timescale 1ns/1ps

module tb_Main_Decoder_Validity;

    reg zero, N, C, V;
    reg [6:0] op;
    reg [2:0] funct3;

    wire Link, JALR, LUI, AUIPC;
    wire RegWrite, MemWrite, ResultSrc, ALUSrc, PCSrc;
    wire [2:0] ImmSrc;
    wire [1:0] ALUOp;
    wire valid;

    integer passed = 0;
    integer failed = 0;

    main_decoder dut (
        .zero(zero), .N(N), .C(C), .V(V),
        .op(op), .funct3(funct3),
        .Link(Link), .JALR(JALR), .LUI(LUI),
        .AUIPC(AUIPC), .RegWrite(RegWrite),
        .MemWrite(MemWrite), .ResultSrc(ResultSrc),
        .ALUSrc(ALUSrc), .PCSrc(PCSrc),
        .ImmSrc(ImmSrc), .ALUOp(ALUOp),
        .valid(valid)
    );

    task check;
        input [6:0] opcode;
        input [2:0] f3;
        input expected;
        input [160*8:1] name;
        begin
            op = opcode;
            funct3 = f3;
            #5;

            if (valid === expected) begin
                $display("PASS: %0s", name);
                passed = passed + 1;
            end else begin
                $display("FAIL: %0s | valid=%b expected=%b",
                         name, valid, expected);
                failed = failed + 1;
            end
        end
    endtask

    initial begin
        zero = 0; N = 0; C = 0; V = 0;

        // Loads
        check(7'b0000011, 3'b000, 1, "LB");
        check(7'b0000011, 3'b001, 1, "LH");
        check(7'b0000011, 3'b010, 1, "LW");
        check(7'b0000011, 3'b100, 1, "LBU");
        check(7'b0000011, 3'b101, 1, "LHU");
        check(7'b0000011, 3'b011, 0, "Invalid load");

        // Stores
        check(7'b0100011, 3'b000, 1, "SB");
        check(7'b0100011, 3'b001, 1, "SH");
        check(7'b0100011, 3'b010, 1, "SW");
        check(7'b0100011, 3'b011, 0, "Invalid store");

        // Branches
        check(7'b1100011, 3'b000, 1, "BEQ");
        check(7'b1100011, 3'b001, 1, "BNE");
        check(7'b1100011, 3'b100, 1, "BLT");
        check(7'b1100011, 3'b101, 1, "BGE");
        check(7'b1100011, 3'b110, 1, "BLTU");
        check(7'b1100011, 3'b111, 1, "BGEU");
        check(7'b1100011, 3'b010, 0, "Invalid branch");

        // JALR
        check(7'b1100111, 3'b000, 1, "JALR");
        check(7'b1100111, 3'b001, 0, "Invalid JALR");

        // Unsupported opcode
        check(7'b1111111, 3'b000, 0, "Unsupported opcode");

        $display("\nPASSED: %0d", passed);
        $display("FAILED: %0d", failed);

        $finish;
    end

endmodule
