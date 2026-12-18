
`timescale 1ns/1ps

module tb_Sign_Extend;

    reg [31:0] In;
    reg [2:0] Immsrc;
    wire [31:0] Imm_ext;

    integer passed = 0;
    integer failed = 0;

    Sign_Extend dut (
        .In(In),
        .Immsrc(Immsrc),
        .Imm_ext(Imm_ext)
    );

    task check;
        input [31:0] instruction;
        input [2:0] format;
        input [31:0] expected;
        input [8*55:1] test_name;

        begin
            In = instruction;
            Immsrc = format;
            #1;

            if (Imm_ext === expected) begin
                passed = passed + 1;
                $display("PASS: %0s | Imm = %08h",
                         test_name, Imm_ext);
            end
            else begin
                failed = failed + 1;
                $display("FAIL: %0s", test_name);
                $display("Expected: %08h", expected);
                $display("Actual:   %08h", Imm_ext);
            end
        end
    endtask

    initial begin

        $dumpfile("Sign_Extend.vcd");
        $dumpvars(0, tb_Sign_Extend);

        $display("\n====== SIGN EXTENSION EDGE TESTS ======");

        // =====================================
        // I-TYPE: 12-bit signed immediate
        // Range: -2048 to +2047
        // =====================================

        check(32'h00000000, 3'b000, 0,
              "I-type zero");

        check(32'h7FF00000, 3'b000, 32'h000007FF,
              "I-type maximum positive");

        check(32'h80000000, 3'b000, 32'hFFFFF800,
              "I-type minimum negative");

        check(32'hFFF00000, 3'b000, 32'hFFFFFFFF,
              "I-type minus one");

        check(32'h00100000, 3'b000, 32'h00000001,
              "I-type positive one");

        // =====================================
        // S-TYPE: 12-bit signed immediate
        // =====================================

        check(32'h00000000, 3'b001, 0,
              "S-type zero");

        check(32'h78000000, 3'b001, 32'h00000780,
      "S-type positive immediate");

        check(32'h80000000, 3'b001, 32'hFFFFF800,
              "S-type minimum negative");

        check(32'hFE000FE0, 3'b001, 32'hFFFFFFFF,
              "S-type minus one");

        check(32'h7E000F80, 3'b001, 32'h000007FF,
              "S-type maximum positive");

        // =====================================
        // B-TYPE: 13-bit signed branch offset
        // Range: -4096 to +4094, even offsets
        // =====================================

        check(32'h00000000, 3'b010, 0,
              "B-type zero");

        check(32'h00000100, 3'b010, 32'h00000002,
              "B-type positive two");

        check(32'h00000700, 3'b010, 32'h0000000E,
              "B-type positive offset");

        check(32'h7E000F80, 3'b010, 32'h00000FFE,
              "B-type maximum positive");

        check(32'h80000000, 3'b010, 32'hFFFFF000,
              "B-type minimum negative");

        check(32'hFE000F80, 3'b010, 32'hFFFFFFFE,
      "B-type minus two");

        check(32'hFE000EE3, 3'b010, 32'hFFFFFFFC,
              "B-type negative four");

        // =====================================
        // U-TYPE: upper 20-bit immediate
        // =====================================

        check(32'h00000000, 3'b011, 0,
              "U-type zero");

        check(32'h12345000, 3'b011, 32'h12345000,
              "U-type positive value");

        check(32'hFFFFF000, 3'b011, 32'hFFFFF000,
              "U-type all upper bits set");

        check(32'h80000000, 3'b011, 32'h80000000,
              "U-type highest bit set");

        check(32'h7FFFF000, 3'b011, 32'h7FFFF000,
              "U-type maximum positive pattern");

        // =====================================
        // J-TYPE: 21-bit signed jump offset
        // Range: -1048576 to +1048574
        // =====================================

        check(32'h00000000, 3'b100, 0,
              "J-type zero");

        check(32'h00200000, 3'b100, 32'h00000002,
      "J-type positive two");

        check(32'h7FFFF000, 3'b100, 32'h000FFFFE,
              "J-type maximum positive");

        check(32'h80000000, 3'b100, 32'hFFF00000,
              "J-type minimum negative");

        check(32'hFFFFF000, 3'b100, 32'hFFFFFFFE,
      "J-type minus two");


        check(32'h801FF000, 3'b100, 32'hFFFFF800,
      "J-type negative 2048");

        // =====================================
        // Invalid immediate formats
        // =====================================

        check(32'hFFFFFFFF, 3'b101, 0,
              "Invalid format 101");

        check(32'hFFFFFFFF, 3'b110, 0,
              "Invalid format 110");

        check(32'hFFFFFFFF, 3'b111, 0,
              "Invalid format 111");

        // =====================================
        // Final summary
        // =====================================

        $display("\n======================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("======================================");

        if (failed == 0)
            $display("ALL SIGN EXTENSION TESTS PASSED!");
        else
            $display("SIGN EXTENSION TESTS FAILED!");

        $finish;

    end

endmodule
