
`timescale 1ns/1ps

module tb_Misaligned_Memory;

    reg clk, rst;

    integer passed = 0;
    integer failed = 0;

    reg [31:0] instruction;
    reg [31:0] expected_mem;

    Single_Cycle_top dut (
        .clk(clk),
        .rst(rst),
    .ext_irq(1'b0)
);

    always #5 clk = ~clk;

    // I-type instruction encoder
    function [31:0] make_load;
        input [2:0] funct3;
        input [4:0] rd;
        input [4:0] rs1;
        input [11:0] imm;
        begin
            make_load = {imm, rs1, funct3, rd, 7'b0000011};
        end
    endfunction

    // S-type instruction encoder
    function [31:0] make_store;
        input [2:0] funct3;
        input [4:0] rs1;
        input [4:0] rs2;
        input [11:0] imm;
        begin
            make_store = {
                imm[11:5], rs2, rs1, funct3,
                imm[4:0], 7'b0100011
            };
        end
    endfunction

    task check;
        input condition;
        input [200*8:1] name;
        begin
            if (condition === 1'b1) begin
                $display("PASS: %0s", name);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: %0s", name);
                failed = failed + 1;
            end
        end
    endtask

    // Reset and prepare one instruction
    task prepare_instruction;
        input [31:0] instr;
        begin
            @(negedge clk);
            rst = 0;

            repeat (2) @(posedge clk);
            #1;

            // Initialize source registers
            dut.register_file.reg_file[1] = 32'h00000100;
            dut.register_file.reg_file[2] = 32'hAABBCCDD;
            dut.register_file.reg_file[3] = 32'h12345678;

            // Initialize memory word at address 0x100
            dut.data_memory.Data_mem[64] = 32'hDEADBEEF;

            // Install instruction
            dut.instructionMem.Mem[0] = instr;

            @(negedge clk);
            rst = 1;

            // Check combinational signals before next rising edge
            #1;
        end
    endtask

    task test_misaligned_load;
        input [31:0] instr;
        input [200*8:1] name;
        begin
            prepare_instruction(instr);

            check(dut.alignment_valid === 1'b0, name);
            check(dut.instruction_valid === 1'b0,
                  "Misaligned load rejected");

            check(dut.RegWrite === 1'b0,
                  "Misaligned load register write blocked");

            check(dut.pc_top === 32'b0,
                  "PC held for misaligned load");

            check(dut.register_file.reg_file[3] === 32'h12345678,
                  "Destination register unchanged");
        end
    endtask

    task test_misaligned_store;
        input [31:0] instr;
        input [200*8:1] name;
        begin
            prepare_instruction(instr);

            check(dut.alignment_valid === 1'b0, name);
            check(dut.instruction_valid === 1'b0,
                  "Misaligned store rejected");

            check(dut.MemWrite === 1'b0,
                  "Misaligned store write blocked");

            check(dut.pc_top === 32'b0,
                  "PC held for misaligned store");

            check(dut.data_memory.Data_mem[64] === 32'hDEADBEEF,
                  "Memory contents unchanged");
        end
    endtask

    task test_aligned_access;
        input [31:0] instr;
        input [200*8:1] name;
        begin
            prepare_instruction(instr);

            check(dut.alignment_valid === 1'b1, name);
            check(dut.instruction_valid === 1'b1,
                  "Aligned instruction accepted");
        end
    endtask

    initial begin
        clk = 0;
        rst = 0;

        $dumpfile("Misaligned_Memory.vcd");
        $dumpvars(0, tb_Misaligned_Memory);

        // =========================================
        // MISALIGNED LOAD TESTS
        // =========================================

        $display("\n===== MISALIGNED LOAD TESTS =====");

        // LH x3, 1(x1): address 0x101
        test_misaligned_load(
            make_load(3'b001, 5'd3, 5'd1, 12'd1),
            "Misaligned LH detected"
        );

        // LHU x3, 1(x1): address 0x101
        test_misaligned_load(
            make_load(3'b101, 5'd3, 5'd1, 12'd1),
            "Misaligned LHU detected"
        );

        // LW x3, 2(x1): address 0x102
        test_misaligned_load(
            make_load(3'b010, 5'd3, 5'd1, 12'd2),
            "Misaligned LW detected"
        );

        // =========================================
        // MISALIGNED STORE TESTS
        // =========================================

        $display("\n===== MISALIGNED STORE TESTS =====");

        // SH x2, 1(x1): address 0x101
        test_misaligned_store(
            make_store(3'b001, 5'd1, 5'd2, 12'd1),
            "Misaligned SH detected"
        );

        // SW x2, 2(x1): address 0x102
        test_misaligned_store(
            make_store(3'b010, 5'd1, 5'd2, 12'd2),
            "Misaligned SW detected"
        );

        // =========================================
        // ALIGNED ACCESS TESTS
        // =========================================

        $display("\n===== ALIGNED ACCESS TESTS =====");

        // Byte accesses at every offset
        test_aligned_access(
            make_load(3'b000, 5'd3, 5'd1, 12'd0),
            "Aligned LB offset 0"
        );

        test_aligned_access(
            make_load(3'b000, 5'd3, 5'd1, 12'd1),
            "Aligned LB offset 1"
        );

        test_aligned_access(
            make_load(3'b000, 5'd3, 5'd1, 12'd2),
            "Aligned LB offset 2"
        );

        test_aligned_access(
            make_load(3'b000, 5'd3, 5'd1, 12'd3),
            "Aligned LB offset 3"
        );

        // Aligned halfword and word
        test_aligned_access(
            make_load(3'b001, 5'd3, 5'd1, 12'd2),
            "Aligned LH"
        );

        test_aligned_access(
            make_load(3'b101, 5'd3, 5'd1, 12'd2),
            "Aligned LHU"
        );

        test_aligned_access(
            make_load(3'b010, 5'd3, 5'd1, 12'd4),
            "Aligned LW"
        );

        test_aligned_access(
            make_store(3'b010, 5'd1, 5'd2, 12'd4),
            "Aligned SW"
        );

        // =========================================
        // SUMMARY
        // =========================================

        $display("\n========================================");
        $display("       MEMORY ALIGNMENT TEST SUMMARY");
        $display("========================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("========================================");

        $finish;
    end

endmodule
