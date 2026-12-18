
`timescale 1ns/1ps

module tb_Jump_Link;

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

        $dumpfile("Jump_Link.vcd");
        $dumpvars(0, tb_Jump_Link);

        // =========================================
        // PROGRAM 1: Positive JAL and JALR
        // =========================================

        // JAL x1, +8
        // PC = 0 -> PC = 8
        // x1 = 4
        dut.instructionMem.Mem[0] = 32'h008000EF;

        // Skipped: ADDI x10, x0, 99
        dut.instructionMem.Mem[1] = 32'h06300513;

        // JALR x2, 0(x3)
        // x3 = 25, target = 24 (bit 0 cleared)
        // x2 = 12
        dut.instructionMem.Mem[2] = 32'h00018167;

        // Skipped
        dut.instructionMem.Mem[3] = 32'h05800593;

        // Skipped
        dut.instructionMem.Mem[4] = 32'h04D00613;

        // Skipped
        dut.instructionMem.Mem[5] = 32'h04200693;

        // Target of JALR: ADDI x6, x0, 42
        dut.instructionMem.Mem[6] = 32'h02A00313;

        #12;

        // Initialize JALR source register
        dut.register_file.reg_file[3] = 32'd25;

        rst = 1;

        // Execute JAL, JALR and target instruction
        repeat (3) @(posedge clk);
        #1;

        $display("\n======================================");
        $display(" PROGRAM 1: JAL AND JALR");
        $display("======================================");

        check(dut.register_file.reg_file[1],
              32'd4, "JAL writes PC+4 into x1");

        check(dut.register_file.reg_file[2],
              32'd12, "JALR writes PC+4 into x2");

        check(dut.register_file.reg_file[6],
              32'd42, "JALR target instruction executes");

        check(dut.register_file.reg_file[10],
              32'd0, "JAL skipped instruction");

        check(dut.register_file.reg_file[11],
              32'd0, "JALR skipped instruction");

        check(dut.register_file.reg_file[12],
              32'd0, "Instructions between target and jump skipped");

        check(dut.pc_top,
              32'd28, "PC after JAL and JALR sequence");


        // =========================================
        // PROGRAM 2: Negative JAL offset
        // =========================================

        // Assert reset at a falling edge
        @(negedge clk);
        rst = 0;

        @(posedge clk);
        #1;

        // Clear and load a new instruction program

        // ADDI x1, x0, 1
        dut.instructionMem.Mem[0] = 32'h00100093;

        // ADDI x2, x0, 2
        dut.instructionMem.Mem[1] = 32'h00200113;

        // ADDI x10, x0, 55
        dut.instructionMem.Mem[2] = 32'h03700513;

        // ADDI x4, x0, 4
        dut.instructionMem.Mem[3] = 32'h00400213;

        // JAL x9, -8
        // PC = 16 -> PC = 8
        // x9 = 20
        dut.instructionMem.Mem[4] = 32'hFF9FF4EF;

        // Deassert reset
        @(negedge clk);
        rst = 1;

        // Execute four ADDIs and one JAL
        repeat (5) @(posedge clk);
        #1;

        $display("\n======================================");
        $display(" PROGRAM 2: NEGATIVE JAL OFFSET");
        $display("======================================");

        check(dut.register_file.reg_file[1],
              32'd1, "Sequential ADDI x1");

        check(dut.register_file.reg_file[2],
              32'd2, "Sequential ADDI x2");

        check(dut.register_file.reg_file[4],
              32'd4, "Sequential ADDI x4");

        check(dut.register_file.reg_file[9],
              32'd20, "Backward JAL writes PC+4");

        check(dut.pc_top,
              32'd8, "Negative JAL reaches backward target");

        // Execute instruction at target PC = 8
        @(posedge clk);
        #1;

        check(dut.register_file.reg_file[10],
              32'd55, "Backward JAL target instruction executes");

        check(dut.pc_top,
              32'd12, "PC advances after backward jump target");

        // =========================================
        // FINAL RESULT
        // =========================================

        $display("\n======================================");
        $display(" JUMP LINK VERIFICATION SUMMARY");
        $display("======================================");

        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);

        if (failed == 0)
            $display("ALL JUMP LINK TESTS PASSED!");
        else
            $display("JUMP LINK TESTS FAILED!");

        $finish;

    end

endmodule
