
`timescale 1ns/1ps

module tb_ALU;

    reg [31:0] A, B;
    reg [3:0] ALUControl;

    wire [31:0] Result;
    wire Z, N, V, C;

    integer passed = 0;
    integer failed = 0;

    alu dut (
        .A(A),
        .B(B),
        .ALUControl(ALUControl),
        .Result(Result),
        .Z(Z),
        .N(N),
        .V(V),
        .C(C)
    );

    task check_result;
        input [31:0] a, b;
        input [3:0] control;
        input [31:0] expected;
        input [8*55:1] test_name;

        begin
            A = a;
            B = b;
            ALUControl = control;
            #2;

            if (Result === expected) begin
                passed = passed + 1;
                $display("PASS: %0s | Result=%08h",
                         test_name, Result);
            end
            else begin
                failed = failed + 1;
                $display("FAIL: %0s", test_name);
                $display("Expected: %08h", expected);
                $display("Actual:   %08h", Result);
            end
        end
    endtask

    initial begin

        $dumpfile("ALU.vcd");
        $dumpvars(0, tb_ALU);

        $display("\n====== ALU RESULT EDGE TESTS ======");

        // =====================================
        // ADD
        // =====================================

        check_result(5, 3, 4'b0000, 8,
                     "ADD normal");

        check_result(0, 0, 4'b0000, 0,
                     "ADD zero");

        check_result(32'hFFFFFFFF, 1, 4'b0000, 0,
                     "ADD unsigned carry");

        check_result(32'h7FFFFFFF, 1, 4'b0000,
                     32'h80000000, "ADD positive overflow");

        check_result(32'h80000000, 32'hFFFFFFFF,
                     4'b0000, 32'h7FFFFFFF,
                     "ADD negative overflow");

        check_result(32'hFFFFFFFF, 32'hFFFFFFFF,
                     4'b0000, 32'hFFFFFFFE,
                     "ADD two maximum unsigned values");

        // =====================================
        // SUB
        // =====================================

        check_result(9, 4, 4'b0001, 5,
                     "SUB normal");

        check_result(5, 5, 4'b0001, 0,
                     "SUB equal operands");

        check_result(0, 1, 4'b0001, 32'hFFFFFFFF,
                     "SUB unsigned borrow");

        check_result(32'h80000000, 1, 4'b0001,
                     32'h7FFFFFFF, "SUB signed overflow");

        check_result(32'h7FFFFFFF, 32'hFFFFFFFF,
                     4'b0001, 32'h80000000,
                     "SUB positive minus negative");

        check_result(32'hFFFFFFFF, 32'hFFFFFFFF,
                     4'b0001, 0,
                     "SUB maximum equal operands");

        // =====================================
        // AND
        // =====================================

        check_result(32'hF0F0F0F0, 32'h0FF00FF0,
                     4'b0010, 32'h00F000F0,
                     "AND normal");

        check_result(32'hFFFFFFFF, 32'hFFFFFFFF,
                     4'b0010, 32'hFFFFFFFF,
                     "AND all ones");

        check_result(32'hAAAAAAAA, 32'h55555555,
                     4'b0010, 0,
                     "AND complementary patterns");

        check_result(32'hFFFFFFFF, 0, 4'b0010, 0,
                     "AND with zero");

        // =====================================
        // OR
        // =====================================

        check_result(32'hF0000000, 32'h0000000F,
                     4'b0011, 32'hF000000F,
                     "OR normal");

        check_result(0, 0, 4'b0011, 0,
                     "OR zero");

        check_result(32'hAAAAAAAA, 32'h55555555,
                     4'b0011, 32'hFFFFFFFF,
                     "OR complementary patterns");

        // =====================================
        // XOR
        // =====================================

        check_result(32'hAAAAAAAA, 32'h55555555,
                     4'b0100, 32'hFFFFFFFF,
                     "XOR complementary patterns");

        check_result(32'hFFFFFFFF, 32'hFFFFFFFF,
                     4'b0100, 0,
                     "XOR identical operands");

        check_result(32'h12345678, 0,
                     4'b0100, 32'h12345678,
                     "XOR with zero");

        // =====================================
        // SLT: signed comparison
        // =====================================

        check_result(5, 8, 4'b0101, 1,
                     "SLT positive true");

        check_result(8, 5, 4'b0101, 0,
                     "SLT positive false");

        check_result(32'hFFFFFFFF, 0, 4'b0101, 1,
                     "SLT negative versus zero");

        check_result(0, 32'hFFFFFFFF, 4'b0101, 0,
                     "SLT zero versus negative");

        check_result(32'h80000000, 1, 4'b0101, 1,
                     "SLT minimum signed value");

        check_result(32'h7FFFFFFF, 32'hFFFFFFFF,
                     4'b0101, 0,
                     "SLT maximum signed value");

        check_result(32'h80000000, 32'h7FFFFFFF,
                     4'b0101, 1,
                     "SLT negative versus maximum positive");

        check_result(7, 7, 4'b0101, 0,
                     "SLT equal operands");

        // =====================================
        // SLTU: unsigned comparison
        // =====================================

        check_result(5, 8, 4'b0110, 1,
                     "SLTU normal true");

        check_result(8, 5, 4'b0110, 0,
                     "SLTU normal false");

        check_result(0, 32'hFFFFFFFF, 4'b0110, 1,
                     "SLTU zero versus maximum");

        check_result(32'hFFFFFFFF, 0, 4'b0110, 0,
                     "SLTU maximum versus zero");

        check_result(32'h80000000, 32'h7FFFFFFF,
                     4'b0110, 0,
                     "SLTU high bit set comparison");

        check_result(32'h7FFFFFFF, 32'h80000000,
                     4'b0110, 1,
                     "SLTU lower unsigned value");

        check_result(32'hFFFFFFFF, 32'hFFFFFFFF,
                     4'b0110, 0,
                     "SLTU equal maximum values");

        // =====================================
        // SLL: logical left shift
        // =====================================

        check_result(1, 0, 4'b0111, 1,
                     "SLL shift zero");

        check_result(1, 1, 4'b0111, 2,
                     "SLL shift one");

        check_result(1, 31, 4'b0111, 32'h80000000,
                     "SLL shift 31");

        check_result(32'hFFFFFFFF, 1, 4'b0111,
                     32'hFFFFFFFE, "SLL overflow bits");

        check_result(32'h12345678, 32'h20,
                     4'b0111, 32'h12345678,
                     "SLL shift amount 32 masks to zero");

        // =====================================
        // SRL: logical right shift
        // =====================================

        check_result(32'h80000000, 0, 4'b1000,
                     32'h80000000, "SRL shift zero");

        check_result(32'h80000000, 1, 4'b1000,
                     32'h40000000, "SRL shift one");

        check_result(32'h80000000, 31, 4'b1000,
                     1, "SRL shift 31");

        check_result(32'hFFFFFFFF, 4, 4'b1000,
                     32'h0FFFFFFF, "SRL logical zero fill");

        // =====================================
        // SRA: arithmetic right shift
        // =====================================

        check_result(32'h80000000, 0, 4'b1001,
                     32'h80000000, "SRA shift zero");

        check_result(32'h80000000, 1, 4'b1001,
                     32'hC0000000, "SRA negative shift one");

        check_result(32'h80000000, 31, 4'b1001,
                     32'hFFFFFFFF, "SRA negative shift 31");

        check_result(32'h7FFFFFFF, 4, 4'b1001,
                     32'h07FFFFFF, "SRA positive shift");

        check_result(32'hFFFFFFFF, 31, 4'b1001,
                     32'hFFFFFFFF, "SRA all ones");

        // =====================================
        // Invalid control
        // =====================================

        check_result(32'hFFFFFFFF, 32'hFFFFFFFF,
                     4'b1010, 0, "Invalid control 1010");

        check_result(32'h12345678, 32'h87654321,
                     4'b1111, 0, "Invalid control 1111");

        // =====================================
        // Final summary
        // =====================================

        $display("\n======================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("======================================");

        if (failed == 0)
            $display("ALL ALU RESULT TESTS PASSED!");
        else
            $display("ALU RESULT TESTS FAILED!");

        $finish;

    end

endmodule
