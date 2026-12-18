
`timescale 1ns/1ps

module tb_RV32I_Immediate_Edge;

    reg clk, rst;

    integer passed = 0;
    integer failed = 0;

    Single_Cycle_top dut (
        .clk(clk),
        .rst(rst),
    .ext_irq(1'b0)
);

    always #5 clk = ~clk;

    // Generate I-type instruction
    function [31:0] enc_i;
        input [11:0] imm;
        input [4:0] rs1;
        input [2:0] funct3;
        input [4:0] rd;
        input [6:0] opcode;

        begin
            enc_i = {imm, rs1, funct3, rd, opcode};
        end
    endfunction

    task check;
        input [31:0] actual;
        input [31:0] expected;
        input [8*64:1] test_name;

        begin
            if (actual === expected) begin
                $display("PASS: %0s | Got = %08h",
                         test_name, actual);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: %0s", test_name);
                $display("Expected = %08h | Got = %08h",
                         expected, actual);
                failed = failed + 1;
            end
        end
    endtask

    initial begin

        clk = 0;
        rst = 0;

        $dumpfile("RV32I_Immediate_Edge.vcd");
        $dumpvars(0, tb_RV32I_Immediate_Edge);

        // =========================================
        // PROGRAM
        // =========================================

        // 0: LUI x1, 0x80000
        // x1 = 80000000
        dut.instructionMem.Mem[0] = 32'h800000B7;

        // 1: ADDI x1, x1, 1
        // x1 = 80000001
        dut.instructionMem.Mem[1] =
            enc_i(12'h001, 5'd1, 3'b000, 5'd1, 7'b0010011);

        // 2: ADDI x2, x0, -2048
        dut.instructionMem.Mem[2] =
            enc_i(12'h800, 5'd0, 3'b000, 5'd2, 7'b0010011);

        // 3: ADDI x3, x0, 2047
        dut.instructionMem.Mem[3] =
            enc_i(12'h7FF, 5'd0, 3'b000, 5'd3, 7'b0010011);

        // 4: SLTI x4, x1, 0
        dut.instructionMem.Mem[4] =
            enc_i(12'h000, 5'd1, 3'b010, 5'd4, 7'b0010011);

        // 5: SLTIU x5, x1, -1
        dut.instructionMem.Mem[5] =
            enc_i(12'hFFF, 5'd1, 3'b011, 5'd5, 7'b0010011);

        // 6: XORI x6, x1, -1
        dut.instructionMem.Mem[6] =
            enc_i(12'hFFF, 5'd1, 3'b100, 5'd6, 7'b0010011);

        // 7: ORI x7, x0, -2048
        dut.instructionMem.Mem[7] =
            enc_i(12'h800, 5'd0, 3'b110, 5'd7, 7'b0010011);

        // 8: ANDI x8, x1, 2047
        dut.instructionMem.Mem[8] =
            enc_i(12'h7FF, 5'd1, 3'b111, 5'd8, 7'b0010011);

        // 9: SLLI x9, x3, 31
        dut.instructionMem.Mem[9] =
            enc_i(12'h01F, 5'd3, 3'b001, 5'd9, 7'b0010011);

        // 10: SRLI x10, x1, 31
        dut.instructionMem.Mem[10] =
            enc_i(12'h01F, 5'd1, 3'b101, 5'd10, 7'b0010011);

        // 11: SRAI x11, x1, 31
        dut.instructionMem.Mem[11] =
            enc_i(12'h41F, 5'd1, 3'b101, 5'd11, 7'b0010011);

        // 12: SLLI x12, x1, 0
        dut.instructionMem.Mem[12] =
            enc_i(12'h000, 5'd1, 3'b001, 5'd12, 7'b0010011);

        // 13: SRLI x13, x1, 0
        dut.instructionMem.Mem[13] =
            enc_i(12'h000, 5'd1, 3'b101, 5'd13, 7'b0010011);

        // 14: SLTI x14, x1, -2048
        dut.instructionMem.Mem[14] =
            enc_i(12'h800, 5'd1, 3'b010, 5'd14, 7'b0010011);

        // 15: SLTIU x15, x1, 1
        dut.instructionMem.Mem[15] =
            enc_i(12'h001, 5'd1, 3'b011, 5'd15, 7'b0010011);

        // =========================================
        // EXECUTION
        // =========================================

        #12;
        rst = 1;

        repeat (16) @(posedge clk);
        #1;

        $display("\n======================================");
        $display(" RV32I IMMEDIATE EDGE TEST RESULTS");
        $display("======================================");

        check(dut.register_file.reg_file[1],
              32'h80000001, "Negative source operand");

        check(dut.register_file.reg_file[2],
              32'hFFFFF800, "ADDI minimum immediate -2048");

        check(dut.register_file.reg_file[3],
              32'h000007FF, "ADDI maximum immediate +2047");

        check(dut.register_file.reg_file[4],
              32'h00000001, "SLTI negative signed comparison");

        check(dut.register_file.reg_file[5],
              32'h00000001, "SLTIU unsigned comparison with -1");

        check(dut.register_file.reg_file[6],
              32'h7FFFFFFE, "XORI negative immediate");

        check(dut.register_file.reg_file[7],
              32'hFFFFF800, "ORI minimum immediate");

        check(dut.register_file.reg_file[8],
              32'h00000001, "ANDI maximum immediate");

        check(dut.register_file.reg_file[9],
              32'h80000000, "SLLI shift amount 31");

        check(dut.register_file.reg_file[10],
              32'h00000001, "SRLI shift amount 31");

        check(dut.register_file.reg_file[11],
              32'hFFFFFFFF, "SRAI shift amount 31");

        check(dut.register_file.reg_file[12],
              32'h80000001, "SLLI shift amount zero");

        check(dut.register_file.reg_file[13],
              32'h80000001, "SRLI shift amount zero");

        check(dut.register_file.reg_file[14],
              32'h00000001, "SLTI negative immediate boundary");

        check(dut.register_file.reg_file[15],
              32'h00000000, "SLTIU unsigned comparison boundary");

        check(dut.pc_top,
              32'h00000040, "PC after 16 instructions");

        // =========================================
        // SUMMARY
        // =========================================

        $display("\n======================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("======================================");

        if (failed == 0)
            $display("ALL IMMEDIATE EDGE TESTS PASSED!");
        else
            $display("IMMEDIATE EDGE TESTS FAILED!");

        $finish;

    end

endmodule
