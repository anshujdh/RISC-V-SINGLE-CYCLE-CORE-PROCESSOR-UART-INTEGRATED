
`timescale 1ns/1ps

module tb_Single_Cycle_top;

    reg clk, rst;

    integer passed = 0;
    integer failed = 0;

    Single_Cycle_top dut(
        .clk(clk),
        .rst(rst),
    .ext_irq(1'b0)
);

    always #5 clk = ~clk;

    task check;
        input [31:0] actual;
        input [31:0] expected;
        input [200:0] test_name;
        begin
            if (actual === expected) begin
                $display("PASS: %0s | Got = %h",
                         test_name, actual);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: %0s", test_name);
                $display("Expected = %h | Got = %h",
                         expected, actual);
                failed = failed + 1;
            end
        end
    endtask

    initial begin
        clk = 0;
        rst = 0;

        // --------------------------------
        // Load instructions into memory
        // --------------------------------

        // ADD x3, x1, x2
        dut.instructionMem.Mem[0] = 32'h002081B3;

        // SW x3, 0(x4)
        dut.instructionMem.Mem[1] = 32'h00322023;

        // LW x5, 0(x4)
        dut.instructionMem.Mem[2] = 32'h00022283;

        // SUB x6, x5, x1
        dut.instructionMem.Mem[3] = 32'h40128333;

        // BEQ x6, x2, +8
        dut.instructionMem.Mem[4] = 32'h00230463;

        // This instruction should be skipped
        // ADD x7, x1, x1
        dut.instructionMem.Mem[5] = 32'h001083B3;

        // OR x8, x5, x2
        dut.instructionMem.Mem[6] = 32'h0022E433;
                // ADD x18, x1, x2
        dut.instructionMem.Mem[7] = 32'h00208933;

        // SUB x19, x1, x2
        dut.instructionMem.Mem[8] = 32'h402089B3;

        // SLL x10, x1, x2
        dut.instructionMem.Mem[9] = 32'h00209533;

        // SLT x11, x9, x2
        dut.instructionMem.Mem[10] = 32'h0024A5B3;

        // SLTU x12, x9, x2
        dut.instructionMem.Mem[11] = 32'h0024B633;

        // XOR x13, x1, x2
        dut.instructionMem.Mem[12] = 32'h0020C6B3;

        // SRL x14, x9, x2
        dut.instructionMem.Mem[13] = 32'h0024D733;

        // SRA x15, x9, x2
        dut.instructionMem.Mem[14] = 32'h4024D7B3;

        // OR x16, x1, x2
        dut.instructionMem.Mem[15] = 32'h0020E833;

        // AND x17, x1, x2
        dut.instructionMem.Mem[16] = 32'h0020F8B3;
        

        // --------------------------------
        // Reset and initialize registers
        // --------------------------------

        #12;

        // Initialize registers for this test
        dut.register_file.reg_file[1] = 32'd10;
        dut.register_file.reg_file[2] = 32'd7;
        dut.register_file.reg_file[4] = 32'h00000100;
                dut.register_file.reg_file[9] = 32'hFFFFFFF0;

        rst = 1;

        // Execute six instructions:
        // ADD, SW, LW, SUB, BEQ, OR
        repeat (16) @(posedge clk);

        #1;

        // --------------------------------
        // Check processor results
        // --------------------------------

        $display("\n====== PROCESSOR TEST RESULTS ======\n");

        check(dut.register_file.reg_file[3],
              32'd17, "ADD: x3 = x1 + x2");

        check(dut.data_memory.Data_mem[64],
              32'd17, "SW: Memory[0x100] = x3");

        check(dut.register_file.reg_file[5],
              32'd17, "LW: x5 = Memory[0x100]");

        check(dut.register_file.reg_file[6],
              32'd7, "SUB: x6 = x5 - x1");

        check(dut.register_file.reg_file[7],
              32'd0, "BEQ: Skipped instruction");

        check(dut.register_file.reg_file[8],
              32'd23, "OR: x8 = x5 | x2");

       check(dut.pc_top,
      32'd68, "PC after branch and OR");
                      check(dut.register_file.reg_file[18],
              32'd17, "R-type ADD");

        check(dut.register_file.reg_file[19],
              32'd3, "R-type SUB");

        check(dut.register_file.reg_file[10],
              32'd1280, "R-type SLL");

        check(dut.register_file.reg_file[11],
              32'd1, "R-type SLT");

        check(dut.register_file.reg_file[12],
              32'd0, "R-type SLTU");

        check(dut.register_file.reg_file[13],
              32'd13, "R-type XOR");

        check(dut.register_file.reg_file[14],
              32'h01FFFFFF, "R-type SRL");

        check(dut.register_file.reg_file[15],
              32'hFFFFFFFF, "R-type SRA");

        check(dut.register_file.reg_file[16],
              32'd15, "R-type OR");

        check(dut.register_file.reg_file[17],
              32'd2, "R-type AND");

        check(dut.pc_top,
              32'd68, "PC after all instructions");

        $display("\n==================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("==================================\n");

        if (failed == 0)
            $display("ALL PROCESSOR TESTS PASSED!");
        else
            $display("PROCESSOR TEST FAILED!");

        $finish;
    end

endmodule
