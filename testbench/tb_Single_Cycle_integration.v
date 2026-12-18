
`timescale 1ns/1ps

module tb_Single_Cycle_integration;

    reg clk, rst;
    integer passed = 0;
    integer failed = 0;

    Single_Cycle_top dut (
        .clk(clk),
        .rst(rst),
    .ext_irq(1'b0)
);

    always #5 clk = ~clk;

    task check;
        input [31:0] actual;
        input [31:0] expected;
        input [200*8:1] test_name;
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

        $dumpfile("Single_Cycle_integration.vcd");
        $dumpvars(0, tb_Single_Cycle_integration);

        // =========================================
        // PROGRAM INITIALIZATION
        // =========================================

        // ADDI x1, x0, 5
        dut.instructionMem.Mem[0]  = 32'h00500093;

        // ADDI x2, x1, 7
        dut.instructionMem.Mem[1]  = 32'h00708113;

        // ADD x3, x1, x2
        dut.instructionMem.Mem[2]  = 32'h002081B3;

        // SW x3, 0(x0)
        dut.instructionMem.Mem[3]  = 32'h00302023;

        // ADDI x4, x0, 128
        dut.instructionMem.Mem[4]  = 32'h08000213;

        // SB x4, 1(x0)
        dut.instructionMem.Mem[5]  = 32'h004000A3;

        // LB x5, 1(x0)
        dut.instructionMem.Mem[6]  = 32'h00100283;

        // LBU x6, 1(x0)
        dut.instructionMem.Mem[7]  = 32'h00104303;

        // ADDI x7, x5, 1
        dut.instructionMem.Mem[8]  = 32'h00128393;

        // SLTI x8, x5, 0
        dut.instructionMem.Mem[9]  = 32'h0002A413;

        // XORI x9, x6, 0x55
        dut.instructionMem.Mem[10] = 32'h05534493;

        // LUI x10, 0x12345
        dut.instructionMem.Mem[11] = 32'h12345537;

        // AUIPC x11, 0x1
        dut.instructionMem.Mem[12] = 32'h00001597;

        // ADDI x12, x0, -1
        dut.instructionMem.Mem[13] = 32'hFFF00613;

        // ANDI x13, x12, 0xF
        dut.instructionMem.Mem[14] = 32'h00F67693;

        // SRAI x14, x12, 4
        dut.instructionMem.Mem[15] = 32'h40465713;

        // ADDI x0, x0, 99
        dut.instructionMem.Mem[16] = 32'h06300013;

        // ADDI x15, x0, 9
        dut.instructionMem.Mem[17] = 32'h00900793;

        // BEQ x15, x15, +8
        dut.instructionMem.Mem[18] = 32'h00F78463;

        // Must be skipped
        // ADDI x16, x0, 111
        dut.instructionMem.Mem[19] = 32'h06F00813;

        // ADDI x16, x0, 22
        dut.instructionMem.Mem[20] = 32'h01600813;

        // JAL x17, +8
        dut.instructionMem.Mem[21] = 32'h008008EF;

        // Must be skipped
        // ADDI x18, x0, 88
        dut.instructionMem.Mem[22] = 32'h05800913;

        // ADDI x18, x0, 33
        dut.instructionMem.Mem[23] = 32'h02100913;

        // ADDI x19, x0, 104
        dut.instructionMem.Mem[24] = 32'h06800993;

        // JALR x20, 1(x19)
        // Target = 105, bit 0 cleared -> 104
        dut.instructionMem.Mem[25] = 32'h00198A67;

        // ADDI x21, x0, 44
        dut.instructionMem.Mem[26] = 32'h02C00A93;

        // =========================================
        // RESET AND EXECUTION
        // =========================================

        #12;
        rst = 1;

        // 25 instructions execute.
        // Branch and jumps skip three instructions.
        repeat (25) @(posedge clk);

        #1;

        $display("\n========================================");
        $display(" SINGLE CYCLE PROCESSOR INTEGRATION TEST");
        $display("========================================\n");

        // =========================================
        // DATA DEPENDENCY TESTS
        // =========================================

        check(dut.register_file.reg_file[1],
              32'd5, "ADDI: Initialize x1");

        check(dut.register_file.reg_file[2],
              32'd12, "ADDI: x2 uses previous x1");

        check(dut.register_file.reg_file[3],
              32'd17, "ADD: Uses x1 and x2");

        // =========================================
        // STORE / LOAD INTERACTION
        // =========================================

        check(dut.data_memory.Data_mem[0],
              32'h00008011, "SB preserves other stored bytes");

        check(dut.register_file.reg_file[5],
              32'hFFFFFF80, "LB sign extension");

        check(dut.register_file.reg_file[6],
              32'h00000080, "LBU zero extension");

        check(dut.register_file.reg_file[7],
              32'hFFFFFF81, "ADDI uses signed LB result");

        // =========================================
        // IMMEDIATE ALU OPERATIONS
        // =========================================

        check(dut.register_file.reg_file[8],
              32'd1, "SLTI signed comparison");

        check(dut.register_file.reg_file[9],
              32'h000000D5, "XORI immediate");

        check(dut.register_file.reg_file[13],
              32'd15, "ANDI immediate");

        check(dut.register_file.reg_file[14],
              32'hFFFFFFFF, "SRAI negative value");

        // =========================================
        // U-TYPE INSTRUCTIONS
        // =========================================

        check(dut.register_file.reg_file[10],
              32'h12345000, "LUI result");

        check(dut.register_file.reg_file[11],
              32'h00001030, "AUIPC uses current PC");

        // =========================================
        // REGISTER ZERO PROTECTION
        // =========================================

        check(dut.register_file.reg_file[0],
              32'h00000000, "x0 remains zero");

        check(dut.register_file.reg_file[15],
              32'd9, "Instruction after x0 write");

        // =========================================
        // BRANCH AND JUMP INTERACTION
        // =========================================

        check(dut.register_file.reg_file[16],
              32'd22, "BEQ skips instruction");

        check(dut.register_file.reg_file[17],
              32'd88, "JAL writes PC+4");

        check(dut.register_file.reg_file[18],
              32'd33, "JAL target instruction executes");

        check(dut.register_file.reg_file[19],
              32'd104, "JALR base register");

        check(dut.register_file.reg_file[20],
              32'd104, "JALR writes PC+4");

        check(dut.register_file.reg_file[21],
              32'd44, "JALR target instruction executes");

        // =========================================
        // FINAL PROGRAM COUNTER
        // =========================================

        check(dut.pc_top,
              32'd108, "Final PC after complete program");

        // =========================================
        // SUMMARY
        // =========================================

        $display("\n========================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("========================================");

        if (failed == 0)
            $display("ALL INTEGRATION TESTS PASSED!");
        else
            $display("INTEGRATION TESTS FAILED!");

        $finish;
    end

endmodule
