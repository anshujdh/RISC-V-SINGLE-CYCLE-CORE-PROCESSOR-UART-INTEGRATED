
`timescale 1ns/1ps

module tb_Jump_Edge;

    reg [31:0] PC;
    reg [31:0] Imm_Ext;
    reg [31:0] ALU_Result;

    reg PCSrc_test;
    reg JALR_test;

    wire [31:0] PCnext;

    integer passed = 0;
    integer failed = 0;

    // Decoder inputs
    reg [6:0] op;
    reg [2:0] funct3;
    reg zero, N, C, V;

    // Decoder outputs
    wire decoded_JALR, decoded_Link, decoded_LUI;
    wire decoded_AUIPC, decoded_RegWrite, decoded_MemWrite;
    wire decoded_ResultSrc, decoded_ALUSrc, decoded_PCSrc;
    wire [2:0] decoded_ImmSrc;
    wire [1:0] decoded_ALUOp;

    // PC Adder
    PC_Adder pc_adder_dut (
        .PC(PC),
        .Imm_Ext(Imm_Ext),
        .PCSrc(PCSrc_test),
        .JALR(JALR_test),
        .ALU_Result(ALU_Result),
        .PCnext(PCnext)
    );

    // Main Decoder
    main_decoder decoder_dut (
        .zero(zero),
        .N(N),
        .C(C),
        .V(V),
        .funct3(funct3),
        .op(op),
        .JALR(decoded_JALR),
        .Link(decoded_Link),
        .LUI(decoded_LUI),
        .AUIPC(decoded_AUIPC),
        .RegWrite(decoded_RegWrite),
        .MemWrite(decoded_MemWrite),
        .ResultSrc(decoded_ResultSrc),
        .ALUSrc(decoded_ALUSrc),
        .PCSrc(decoded_PCSrc),
        .ImmSrc(decoded_ImmSrc),
        .ALUOp(decoded_ALUOp)
    );

    task check_pc;
        input [8*64:1] test_name;
        input [31:0] pc_value;
        input [31:0] immediate;
        input [31:0] alu_value;
        input pcsrc_value;
        input jalr_value;
        input [31:0] expected_pc;

        begin
            PC = pc_value;
            Imm_Ext = immediate;
            ALU_Result = alu_value;
            PCSrc_test = pcsrc_value;
            JALR_test = jalr_value;

            #2;

            if (PCnext === expected_pc) begin
                $display("PASS: %0s | PCnext=%h",
                         test_name, PCnext);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: %0s | Expected=%h Got=%h",
                         test_name, expected_pc, PCnext);
                failed = failed + 1;
            end
        end
    endtask

    task check_decode;
        input [8*64:1] test_name;
        input [6:0] opcode;
        input expected_jalr;
        input expected_link;
        input expected_regwrite;
        input expected_pcsrc;

        begin
            op = opcode;
            #2;

            if ((decoded_JALR === expected_jalr) &&
                (decoded_Link === expected_link) &&
                (decoded_RegWrite === expected_regwrite) &&
                (decoded_PCSrc === expected_pcsrc)) begin

                $display("PASS: %0s | JALR=%b Link=%b RegWrite=%b PCSrc=%b",
                         test_name, decoded_JALR,
                         decoded_Link, decoded_RegWrite, decoded_PCSrc);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: %0s | Expected JALR=%b Link=%b RegWrite=%b PCSrc=%b | Got JALR=%b Link=%b RegWrite=%b PCSrc=%b",
                         test_name,
                         expected_jalr, expected_link,
                         expected_regwrite, expected_pcsrc,
                         decoded_JALR, decoded_Link,
                         decoded_RegWrite, decoded_PCSrc);
                failed = failed + 1;
            end
        end
    endtask

    initial begin

        $dumpfile("Jump_Edge.vcd");
        $dumpvars(0, tb_Jump_Edge);

        zero = 0;
        N = 0;
        C = 0;
        V = 0;
        funct3 = 3'b000;
        op = 7'b0000011;

        $display("\n======================================");
        $display(" JUMP EDGE CASE VERIFICATION");
        $display("======================================\n");

        // --------------------------------
        // Sequential PC operation
        // --------------------------------

        check_pc("Sequential PC",
                 32'h00000100, 32'd0, 32'd0,
                 1'b0, 1'b0, 32'h00000104);

        check_pc("Sequential PC near boundary",
                 32'hFFFFFFFC, 32'd0, 32'd0,
                 1'b0, 1'b0, 32'h00000000);

        // --------------------------------
        // JAL: PC + immediate
        // --------------------------------

        check_pc("JAL positive offset",
                 32'h00000100, 32'h00000020, 32'd0,
                 1'b1, 1'b0, 32'h00000120);

        check_pc("JAL negative offset",
                 32'h00000100, -32'd16, 32'd0,
                 1'b1, 1'b0, 32'h000000F0);

        check_pc("JAL zero offset",
                 32'h00000100, 32'd0, 32'd0,
                 1'b1, 1'b0, 32'h00000100);

        check_pc("JAL address wraparound",
                 32'hFFFFFFFC, 32'd8, 32'd0,
                 1'b1, 1'b0, 32'h00000004);

        // --------------------------------
        // JALR: ALU_Result with bit 0 cleared
        // --------------------------------

        check_pc("JALR odd target clears bit 0",
                 32'h00000100, 32'd0, 32'h00000205,
                 1'b0, 1'b1, 32'h00000204);

        check_pc("JALR even target unchanged",
                 32'h00000100, 32'd0, 32'h00000204,
                 1'b0, 1'b1, 32'h00000204);

        check_pc("JALR negative target",
                 32'h00000100, 32'd0, 32'hFFFFFFFD,
                 1'b0, 1'b1, 32'hFFFFFFFC);

        check_pc("JALR zero target",
                 32'h00000100, 32'd0, 32'h00000001,
                 1'b0, 1'b1, 32'h00000000);

        check_pc("JALR ignores immediate",
                 32'h00000100, 32'h00001000, 32'h00000301,
                 1'b0, 1'b1, 32'h00000300);

        // --------------------------------
        // Priority: JALR over PCSrc
        // --------------------------------

        check_pc("JALR priority over PCSrc",
                 32'h00000100, 32'h00000020, 32'h00000405,
                 1'b1, 1'b1, 32'h00000404);

        // --------------------------------
        // Decoder control verification
        // --------------------------------

        check_decode("JAL decoder control",
                     7'b1101111,
                     1'b0, 1'b1, 1'b1, 1'b1);

        check_decode("JALR decoder control",
                     7'b1100111,
                     1'b1, 1'b1, 1'b1, 1'b0);

        check_decode("Normal ADDI has no jump",
                     7'b0010011,
                     1'b0, 1'b0, 1'b1, 1'b0);

        check_decode("Normal branch does not assert JALR",
                     7'b1100011,
                     1'b0, 1'b0, 1'b0, 1'b0);

        // --------------------------------
        // Final result
        // --------------------------------

        $display("\n======================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("======================================");

        if (failed == 0)
            $display("ALL JUMP EDGE TESTS PASSED!");
        else
            $display("JUMP EDGE TESTS FAILED!");

        $finish;
    end

endmodule
