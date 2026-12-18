
`timescale 1ns/1ps

module tb_Instr_Mem;

    reg [31:0] A;
    reg rst;
    wire [31:0] RD;

    integer passed = 0;
    integer failed = 0;
    integer i;

    reg [31:0] expected;

    Instr_Mem dut (
        .A(A),
        .rst(rst),
        .RD(RD)
    );

    task check;
        input [31:0] address;
        input [31:0] exp;
        input [8*55:1] test_name;

        begin
            A = address;
            #1;

            if (RD === exp) begin
                passed = passed + 1;
                $display("PASS: %0s | RD = %08h",
                         test_name, RD);
            end
            else begin
                failed = failed + 1;
                $display("FAIL: %0s", test_name);
                $display("Address:  %08h", address);
                $display("Expected: %08h", exp);
                $display("Actual:   %08h", RD);
            end
        end
    endtask

    initial begin

        $dumpfile("Instr_Mem.vcd");
        $dumpvars(0, tb_Instr_Mem);

        $display("\n====== INSTRUCTION MEMORY EDGE TESTS ======");

        // Initialize every memory location with a unique pattern.
        for (i = 0; i < 1024; i = i + 1)
            dut.Mem[i] = 32'hA5000000 ^ i;

        rst = 1;

        // =====================================
        // 1. Basic read tests
        // =====================================

        check(32'h00000000, 32'hA5000000,
              "Read first instruction");

        check(32'h00000004, 32'hA5000001,
              "Read second instruction");

        check(32'h00000008, 32'hA5000002,
              "Read third instruction");

        check(32'h0000000C, 32'hA5000003,
              "Read fourth instruction");

        // =====================================
        // 2. Address alignment behavior
        // =====================================

        check(32'h00000001, 32'hA5000000,
              "Unaligned address offset 1");

        check(32'h00000002, 32'hA5000000,
              "Unaligned address offset 2");

        check(32'h00000003, 32'hA5000000,
              "Unaligned address offset 3");

        check(32'h00000005, 32'hA5000001,
              "Unaligned address aliases next word");

        // =====================================
        // 3. First and last memory locations
        // =====================================

        check(32'h00000FF8, 32'hA50003FE,
              "Third-last memory word");

        check(32'h00000FFC, 32'hA50003FF,
              "Last memory word");

        // =====================================
        // 4. Address aliasing
        // =====================================

        check(32'h00001000, 32'hA5000000,
              "Address 4KB aliases first word");

        check(32'h00002004, 32'hA5000001,
              "Address 8KB aliases second word");

        check(32'hFFFFF000, 32'hA5000000,
              "High address aliases first word");

        check(32'hFFFFFFFC, 32'hA50003FF,
              "Maximum address aliases last word");

        // =====================================
        // 5. Reset behavior
        // =====================================

        rst = 0;

        check(32'h00000000, 32'h00000000,
              "Reset masks first word");

        check(32'h00000FFC, 32'h00000000,
              "Reset masks last word");

        check(32'hFFFFFFFF, 32'h00000000,
              "Reset masks maximum address");

        // Deassert reset: output must immediately return.
        rst = 1;

        check(32'h00000000, 32'hA5000000,
              "Read resumes after reset");

        check(32'h00000FFC, 32'hA50003FF,
              "Last word resumes after reset");

        // =====================================
        // 6. Verify all 1024 memory locations
        // =====================================

        $display("\n--- FULL MEMORY WALK TEST ---");

        for (i = 0; i < 1024; i = i + 1) begin

            A = i * 4;
            expected = 32'hA5000000 ^ i;

            #1;

            if (RD === expected) begin
                passed = passed + 1;
            end
            else begin
                failed = failed + 1;
                $display("FAIL: Memory index %0d", i);
                $display("Expected: %08h", expected);
                $display("Actual:   %08h", RD);
            end

        end

        $display("Full memory walk completed: 1024 locations");

        // =====================================
        // Final summary
        // =====================================

        $display("\n========================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("========================================");

        if (failed == 0)
            $display("ALL INSTRUCTION MEMORY TESTS PASSED!");
        else
            $display("INSTRUCTION MEMORY TESTS FAILED!");

        $finish;

    end

endmodule
