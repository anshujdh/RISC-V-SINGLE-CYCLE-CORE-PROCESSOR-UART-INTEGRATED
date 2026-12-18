
`timescale 1ns/1ps

module tb_main_decoder;

    reg zero, N, C, V;
    reg [6:0] op;
    reg [2:0] funct3;

    wire Link, JALR, LUI, AUIPC;
    wire RegWrite, MemWrite, ResultSrc, ALUSrc, PCSrc;
    wire [2:0] ImmSrc;
    wire [1:0] ALUOp;

    wire [13:0] actual = {
        Link, JALR, LUI, AUIPC,
        RegWrite, MemWrite, ResultSrc, ALUSrc, PCSrc,
        ImmSrc, ALUOp
    };

    integer passed = 0;
    integer failed = 0;

    localparam [13:0] DEFAULT_OUT =
        {9'b000000000, 3'b000, 2'b00};

    localparam [13:0] LOAD_OUT =
        {9'b000010110, 3'b000, 2'b00};

    localparam [13:0] STORE_OUT =
        {9'b000001010, 3'b001, 2'b00};

    localparam [13:0] ITYPE_OUT =
        {9'b000010010, 3'b000, 2'b00};

    localparam [13:0] RTYPE_OUT =
        {9'b000010000, 3'b000, 2'b10};

    localparam [13:0] BRANCH_NOT_TAKEN =
        {9'b000000000, 3'b010, 2'b01};

    localparam [13:0] BRANCH_TAKEN =
        {9'b000000001, 3'b010, 2'b01};

    localparam [13:0] JAL_OUT =
        {9'b100010001, 3'b100, 2'b00};

    localparam [13:0] JALR_OUT =
        {9'b110010010, 3'b000, 2'b00};

    localparam [13:0] LUI_OUT =
        {9'b001010000, 3'b011, 2'b00};

    localparam [13:0] AUIPC_OUT =
        {9'b000110000, 3'b011, 2'b00};

    main_decoder dut (
        .zero(zero),
        .N(N),
        .C(C),
        .V(V),
        .op(op),
        .funct3(funct3),
        .Link(Link),
        .JALR(JALR),
        .LUI(LUI),
        .AUIPC(AUIPC),
        .RegWrite(RegWrite),
        .MemWrite(MemWrite),
        .ResultSrc(ResultSrc),
        .ALUSrc(ALUSrc),
        .PCSrc(PCSrc),
        .ImmSrc(ImmSrc),
        .ALUOp(ALUOp)
    );

    task check;
        input [6:0] opcode;
        input [2:0] f3;
        input z, n, c, v;
        input [13:0] expected;
        input [200*8:1] label;

        begin
            op = opcode;
            funct3 = f3;
            zero = z;
            N = n;
            C = c;
            V = v;

            #5;

            if (actual === expected) begin
                $display("PASS: %0s", label);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: %0s", label);
                $display(" Expected: %014b", expected);
                $display(" Actual:   %014b", actual);
                failed = failed + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("main_decoder.vcd");
        $dumpvars(0, tb_main_decoder);

        $display("\n====== MAIN DECODER EDGE TESTS ======");

        // Load
        check(7'b0000011, 3'b010, 0,0,0,0,
              LOAD_OUT, "LW");

        // Store
        check(7'b0100011, 3'b010, 0,0,0,0,
              STORE_OUT, "SW");

        // I-type arithmetic
        check(7'b0010011, 3'b000, 0,0,0,0,
              ITYPE_OUT, "ADDI");

        // R-type
        check(7'b0110011, 3'b000, 0,0,0,0,
              RTYPE_OUT, "R-type");

        // Branch: BEQ
        check(7'b1100011, 3'b000, 1,0,0,0,
              BRANCH_TAKEN, "BEQ taken");
        check(7'b1100011, 3'b000, 0,0,0,0,
              BRANCH_NOT_TAKEN, "BEQ not taken");

        // Branch: BNE
        check(7'b1100011, 3'b001, 0,0,0,0,
              BRANCH_TAKEN, "BNE taken");
        check(7'b1100011, 3'b001, 1,0,0,0,
              BRANCH_NOT_TAKEN, "BNE not taken");

        // Branch: BLT (N XOR V)
        check(7'b1100011, 3'b100, 0,1,0,0,
              BRANCH_TAKEN, "BLT N=1 V=0");
        check(7'b1100011, 3'b100, 0,0,0,0,
              BRANCH_NOT_TAKEN, "BLT N=0 V=0");
        check(7'b1100011, 3'b100, 0,0,0,1,
              BRANCH_TAKEN, "BLT N=0 V=1");
        check(7'b1100011, 3'b100, 0,1,0,1,
              BRANCH_NOT_TAKEN, "BLT N=1 V=1");

        // Branch: BGE (~(N XOR V))
        check(7'b1100011, 3'b101, 0,0,0,0,
              BRANCH_TAKEN, "BGE N=0 V=0");
        check(7'b1100011, 3'b101, 0,1,0,0,
              BRANCH_NOT_TAKEN, "BGE N=1 V=0");
        check(7'b1100011, 3'b101, 0,1,0,1,
              BRANCH_TAKEN, "BGE N=1 V=1");

        // Branch: BLTU (~C)
        check(7'b1100011, 3'b110, 0,0,0,0,
              BRANCH_TAKEN, "BLTU C=0");
        check(7'b1100011, 3'b110, 0,0,1,0,
              BRANCH_NOT_TAKEN, "BLTU C=1");

        // Branch: BGEU (C)
        check(7'b1100011, 3'b111, 0,0,1,0,
              BRANCH_TAKEN, "BGEU C=1");
        check(7'b1100011, 3'b111, 0,0,0,0,
              BRANCH_NOT_TAKEN, "BGEU C=0");

        // Invalid branch funct3
        check(7'b1100011, 3'b010, 1,1,1,1,
              BRANCH_NOT_TAKEN, "Invalid branch funct3");

        // Jumps
        check(7'b1101111, 3'b000, 0,0,0,0,
              JAL_OUT, "JAL");
        check(7'b1100111, 3'b000, 0,0,0,0,
              JALR_OUT, "JALR");

        // Upper immediate instructions
        check(7'b0110111, 3'b000, 0,0,0,0,
              LUI_OUT, "LUI");
        check(7'b0010111, 3'b000, 0,0,0,0,
              AUIPC_OUT, "AUIPC");

        // Unsupported opcode
        check(7'b1111111, 3'b000, 0,0,0,0,
              DEFAULT_OUT, "Unsupported opcode");

        // Ensure branch flags do not affect non-branch instructions
        check(7'b0110011, 3'b000, 1,1,1,1,
              RTYPE_OUT, "R-type ignores branch flags");

        check(7'b0000011, 3'b000, 1,1,1,1,
              LOAD_OUT, "Load ignores branch flags");

        $display("\n====================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("====================================");

        if (failed == 0)
            $display("ALL MAIN DECODER TESTS PASSED!");

        $finish;
    end

endmodule
