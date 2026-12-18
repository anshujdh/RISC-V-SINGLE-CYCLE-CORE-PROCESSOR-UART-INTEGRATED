
`timescale 1ns/1ps

module tb_PC_Adder;

    reg [31:0] PC;
    reg [31:0] Imm_Ext;
    reg [31:0] ALU_Result;
    reg PCSrc, JALR;

    wire [31:0] PCnext;

    integer passed = 0;
    integer failed = 0;

    PC_Adder dut (
        .PC(PC),
        .Imm_Ext(Imm_Ext),
        .ALU_Result(ALU_Result),
        .PCSrc(PCSrc),
        .JALR(JALR),
        .PCnext(PCnext)
    );

    task check;
        input [31:0] pc_in, imm, alu_result;
        input pc_src, jalr;
        input [31:0] expected;
        input [8*50:1] test_name;
        begin
            PC = pc_in;
            Imm_Ext = imm;
            ALU_Result = alu_result;
            PCSrc = pc_src;
            JALR = jalr;
            #2;

            if (PCnext === expected) begin
                $display("PASS: %0s | PCnext = %08h",
                         test_name, PCnext);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: %0s", test_name);
                $display("Expected: %08h", expected);
                $display("Actual:   %08h", PCnext);
                failed = failed + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("PC_Adder.vcd");
        $dumpvars(0, tb_PC_Adder);

        $display("\n====== PC ADDER EDGE TESTS ======");

        // Sequential PC + 4
        check(0, 0, 0, 0, 0, 32'h00000004,
              "Sequential from zero");

        check(32'h20, 0, 0, 0, 0, 32'h24,
              "Sequential from 0x20");

        check(32'hFFFFFFFC, 0, 0, 0, 0, 0,
              "Sequential overflow");

        check(32'hFFFFFFFE, 0, 0, 0, 0, 2,
              "Sequential wraparound");

        // Forward branches
        check(32'h20, 32'h10, 0, 1, 0, 32'h30,
              "Forward branch +16");

        check(32'h20, 4, 0, 1, 0, 32'h24,
              "Forward branch +4");

        // Backward branches
        check(32'h20, 32'hFFFFFFFC, 0, 1, 0, 32'h1C,
              "Backward branch -4");

        check(32'h100, 32'hFFFFFFF0, 0, 1, 0, 32'hF0,
              "Backward branch -16");

        // Zero offset
        check(32'h40, 0, 0, 1, 0, 32'h40,
              "Zero branch offset");

        // Branch arithmetic boundaries
        check(32'hFFFFFFFC, 8, 0, 1, 0, 4,
              "Branch positive overflow");

        check(4, 32'hFFFFFFFC, 0, 1, 0, 0,
              "Branch negative offset");

        check(32'h80000000, 32'h80000000, 0, 1, 0, 0,
              "Branch extreme wraparound");

        check(32'h7FFFFFFF, 1, 0, 1, 0, 32'h80000000,
              "Branch across sign boundary");

        // JALR alignment
        check(32'h20, 0, 32'h101, 0, 1, 32'h100,
              "JALR clears bit zero");

        check(32'h20, 0, 32'h100, 0, 1, 32'h100,
              "JALR aligned target");

        check(32'h20, 0, 32'hFFFFFFFF, 0, 1, 32'hFFFFFFFE,
              "JALR maximum target");

        check(32'h20, 0, 1, 0, 1, 0,
              "JALR minimum target");

        // Control priority
        check(32'h20, 32'h10, 32'h203, 1, 1, 32'h202,
              "JALR priority over branch");

        check(32'h20, 32'h10, 32'h200, 1, 0, 32'h30,
              "Branch priority over PC+4");

        check(32'h20, 32'h10, 32'h200, 0, 0, 32'h24,
              "Sequential selection");

        $display("\n==================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("==================================");

        if (failed == 0)
            $display("ALL PC ADDER TESTS PASSED!");
        else
            $display("PC ADDER TESTS FAILED!");

        $finish;
    end

endmodule
