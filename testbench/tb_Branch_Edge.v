
`timescale 1ns/1ps

module tb_Branch_Edge;

    reg [31:0] A, B;
    reg [2:0] funct3;
    reg [31:0] Imm_Ext;
    reg [31:0] PC;

    wire [31:0] ALU_Result;
    wire Z, N, C, V;
    wire PCSrc;
    wire [31:0] PCnext;
wire unused_JALR;
    reg [3:0] ALUControl;

    integer passed = 0;
    integer failed = 0;

    // ALU performs subtraction for branch comparison
    alu alu_dut (
        .A(A),
        .B(B),
        .Result(ALU_Result),
        .ALUControl(ALUControl),
        .Z(Z),
        .N(N),
        .C(C),
        .V(V)
    );

    // Main decoder evaluates branch conditions
   wire unused_Link, unused_LUI, unused_AUIPC;
wire unused_RegWrite, unused_MemWrite, unused_ResultSrc;
wire unused_ALUSrc;
wire [2:0] unused_ImmSrc;
wire [1:0] unused_ALUOp;

main_decoder decoder_dut (
    .zero(Z),
    .N(N),
    .C(C),
    .V(V),
    .funct3(funct3),
    .op(7'b1100011),
    .JALR(unused_JALR),
    .Link(unused_Link),
    .LUI(unused_LUI),
    .AUIPC(unused_AUIPC),
    .RegWrite(unused_RegWrite),
    .MemWrite(unused_MemWrite),
    .ResultSrc(unused_ResultSrc),
    .ALUSrc(unused_ALUSrc),
    .PCSrc(PCSrc),
    .ImmSrc(unused_ImmSrc),
    .ALUOp(unused_ALUOp)
);

    // Selects sequential or branch target PC
    PC_Adder pc_adder_dut (
        .PC(PC),
        .Imm_Ext(Imm_Ext),
        .PCSrc(PCSrc),
        .JALR(1'b0),
        .ALU_Result(ALU_Result),
        .PCnext(PCnext)
    );

    task check_branch;
        input [8*64:1] test_name;
        input [31:0] operand_a;
        input [31:0] operand_b;
        input [2:0] branch_funct3;
        input expected_taken;
        input [31:0] branch_offset;

        reg [31:0] expected_pc;

        begin
            A = operand_a;
            B = operand_b;
            funct3 = branch_funct3;
            Imm_Ext = branch_offset;
            PC = 32'h00000100;

            #2;

            expected_pc = expected_taken
                        ? (PC + branch_offset)
                        : (PC + 32'd4);

            if ((PCSrc === expected_taken) &&
                (PCnext === expected_pc)) begin

                $display("PASS: %0s | Taken=%b | PC=%h",
                         test_name, PCSrc, PCnext);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: %0s | Expected Taken=%b PC=%h | Got Taken=%b PC=%h",
                         test_name, expected_taken,
                         expected_pc, PCSrc, PCnext);
                failed = failed + 1;
            end
        end
    endtask

    initial begin

        $dumpfile("Branch_Edge.vcd");
        $dumpvars(0, tb_Branch_Edge);

        ALUControl = 4'b0001; // SUB

        $display("\n======================================");
        $display(" BRANCH EDGE CASE VERIFICATION");
        $display("======================================\n");

        // --------------------------------
        // BEQ - funct3 = 000
        // --------------------------------

        check_branch("BEQ equal",
                     32'd10, 32'd10, 3'b000, 1'b1, 32'd8);

        check_branch("BEQ unequal",
                     32'd10, 32'd20, 3'b000, 1'b0, 32'd8);

        check_branch("BEQ negative offset",
                     32'd0, 32'd0, 3'b000, 1'b1, -32'd8);

        // --------------------------------
        // BNE - funct3 = 001
        // --------------------------------

        check_branch("BNE unequal",
                     32'd10, 32'd20, 3'b001, 1'b1, 32'd8);

        check_branch("BNE equal",
                     32'd10, 32'd10, 3'b001, 1'b0, 32'd8);

        // --------------------------------
        // BLT - funct3 = 100
        // Signed comparison
        // --------------------------------

        check_branch("BLT negative < positive",
                     32'hFFFFFFFF, 32'd1,
                     3'b100, 1'b1, 32'd8);

        check_branch("BLT positive < negative",
                     32'd1, 32'hFFFFFFFF,
                     3'b100, 1'b0, 32'd8);

        check_branch("BLT minimum signed < maximum signed",
                     32'h80000000, 32'h7FFFFFFF,
                     3'b100, 1'b1, 32'd8);

        check_branch("BLT maximum signed < minimum signed",
                     32'h7FFFFFFF, 32'h80000000,
                     3'b100, 1'b0, 32'd8);

        // --------------------------------
        // BGE - funct3 = 101
        // Signed comparison
        // --------------------------------

        check_branch("BGE positive >= negative",
                     32'h7FFFFFFF, 32'h80000000,
                     3'b101, 1'b1, 32'd8);

        check_branch("BGE negative >= positive",
                     32'h80000000, 32'h7FFFFFFF,
                     3'b101, 1'b0, 32'd8);

        check_branch("BGE equal operands",
                     32'd25, 32'd25,
                     3'b101, 1'b1, 32'd8);

        // --------------------------------
        // BLTU - funct3 = 110
        // Unsigned comparison
        // --------------------------------

        check_branch("BLTU 1 < FFFFFFFF",
                     32'd1, 32'hFFFFFFFF,
                     3'b110, 1'b1, 32'd8);

        check_branch("BLTU FFFFFFFF < 1",
                     32'hFFFFFFFF, 32'd1,
                     3'b110, 1'b0, 32'd8);

        check_branch("BLTU zero < maximum",
                     32'd0, 32'hFFFFFFFF,
                     3'b110, 1'b1, 32'd8);

        // --------------------------------
        // BGEU - funct3 = 111
        // Unsigned comparison
        // --------------------------------

        check_branch("BGEU FFFFFFFF >= 1",
                     32'hFFFFFFFF, 32'd1,
                     3'b111, 1'b1, 32'd8);

        check_branch("BGEU 1 >= FFFFFFFF",
                     32'd1, 32'hFFFFFFFF,
                     3'b111, 1'b0, 32'd8);

        check_branch("BGEU equal operands",
                     32'd100, 32'd100,
                     3'b111, 1'b1, -32'd8);

        // --------------------------------
        // Signed vs unsigned distinction
        // --------------------------------

        check_branch("BLT -1 < 1 signed",
                     32'hFFFFFFFF, 32'd1,
                     3'b100, 1'b1, -32'd12);

        check_branch("BLTU -1 < 1 unsigned",
                     32'hFFFFFFFF, 32'd1,
                     3'b110, 1'b0, 32'd12);

        check_branch("BGE -1 >= 1 signed",
                     32'hFFFFFFFF, 32'd1,
                     3'b101, 1'b0, 32'd12);

        check_branch("BGEU -1 >= 1 unsigned",
                     32'hFFFFFFFF, 32'd1,
                     3'b111, 1'b1, -32'd12);

        // --------------------------------
        // Final result
        // --------------------------------

        $display("\n======================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("======================================");

        if (failed == 0)
            $display("ALL BRANCH EDGE TESTS PASSED!");
        else
            $display("BRANCH EDGE TESTS FAILED!");

        $finish;
    end

endmodule
