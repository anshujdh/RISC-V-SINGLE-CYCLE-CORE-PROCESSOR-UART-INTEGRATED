
`timescale 1ns/1ps

module tb_ProgramCounter;

    reg clk;
    reg rst;
    reg [31:0] PCnext;
    wire [31:0] PC;

    integer passed = 0;
    integer failed = 0;

    ProgramCounter dut (
        .clk(clk),
        .rst(rst),
        .PCnext(PCnext),
        .PC(PC)
    );

    always #5 clk = ~clk;

    task check;
        input [31:0] expected;
        input [8*50:1] test_name;
        begin
            #1;
            if (PC === expected) begin
                $display("PASS: %0s | PC = %08h",
                         test_name, PC);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: %0s", test_name);
                $display("Expected: %08h", expected);
                $display("Actual:   %08h", PC);
                failed = failed + 1;
            end
        end
    endtask

    task apply_cycle;
        input reset_n;
        input [31:0] next_pc;
        input [31:0] expected;
        input [8*50:1] test_name;
        begin
            @(negedge clk);
            rst = reset_n;
            PCnext = next_pc;

            @(posedge clk);
            check(expected, test_name);
        end
    endtask

    initial begin
        clk = 0;
        rst = 0;
        PCnext = 0;

        $dumpfile("ProgramCounter.vcd");
        $dumpvars(0, tb_ProgramCounter);

        $display("\n====== PROGRAM COUNTER EDGE TESTS ======");

        // 1. Initial synchronous reset
        apply_cycle(0, 32'h12345678, 32'h00000000,
                    "Reset clears PC");

        // 2. Normal PC updates
        apply_cycle(1, 32'h00000004, 32'h00000004,
                    "First PC update");

        apply_cycle(1, 32'h00000008, 32'h00000008,
                    "Second PC update");

        // 3. Arbitrary target values
        apply_cycle(1, 32'h12345678, 32'h12345678,
                    "Arbitrary PC value");

        apply_cycle(1, 32'h80000000, 32'h80000000,
                    "High address");

        // 4. All-zero and all-one values
        apply_cycle(1, 32'h00000000, 32'h00000000,
                    "Load zero address");

        apply_cycle(1, 32'hFFFFFFFF, 32'hFFFFFFFF,
                    "Load maximum address");

        // 5. Reset must override PCnext
        apply_cycle(0, 32'hFFFFFFFF, 32'h00000000,
                    "Reset overrides PCnext");

        // 6. Reset remains asserted
        apply_cycle(0, 32'h12345678, 32'h00000000,
                    "Consecutive reset cycle");

        // 7. Deassert reset and resume operation
        apply_cycle(1, 32'h00000100, 32'h00000100,
                    "Resume after reset");

        // 8. Reset asserted between clock edges:
        // synchronous reset must NOT change PC immediately
        @(negedge clk);
        rst = 0;
        #1;
        if (PC === 32'h00000100) begin
            $display("PASS: Reset is synchronous");
            passed = passed + 1;
        end
        else begin
            $display("FAIL: Reset changed PC before clock edge");
            failed = failed + 1;
        end

        // Reset takes effect at next rising edge
        @(posedge clk);
        check(32'h00000000, "Reset takes effect at rising edge");

        // 9. Reset deassertion and normal operation
        apply_cycle(1, 32'hFFFFFFFC, 32'hFFFFFFFC,
                    "Load address near boundary");

        // 10. Consecutive updates
        apply_cycle(1, 32'h00000004, 32'h00000004,
                    "Update after boundary address");

        $display("\n======================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("======================================");

        if (failed == 0)
            $display("ALL PROGRAM COUNTER TESTS PASSED!");
        else
            $display("PROGRAM COUNTER TESTS FAILED!");

        $finish;
    end

endmodule
