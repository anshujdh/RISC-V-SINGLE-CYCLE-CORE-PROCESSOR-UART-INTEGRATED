
`timescale 1ns/1ps

module tb_LUI_AUIPC;

    reg clk, rst;
    integer passed = 0;
    integer failed = 0;

    Single_Cycle_top dut(
        .clk(clk),
        .rst(rst),
    .ext_irq(1'b0)
);

    always #5 clk = ~clk;

    // U-type instruction encoder
    function [31:0] encU;
        input [19:0] imm;
        input [4:0] rd;
        input [6:0] opcode;
        begin
            encU = {imm, rd, opcode};
        end
    endfunction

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
        rst = 1;

        // PC = 0
        // LUI x5, 0x12345
        dut.instructionMem.Mem[0] =
            encU(20'h12345, 5'd5, 7'b0110111);

        // PC = 4
        // AUIPC x6, 0x00002
        dut.instructionMem.Mem[1] =
            encU(20'h00002, 5'd6, 7'b0010111);

        // PC = 8
        // LUI x7, 0xFFFFF
        dut.instructionMem.Mem[2] =
            encU(20'hFFFFF, 5'd7, 7'b0110111);

        // PC = 12
        // AUIPC x8, 0x00001
        dut.instructionMem.Mem[3] =
            encU(20'h00001, 5'd8, 7'b0010111);

        #12;
        rst = 0;
        #8;
        rst = 1;

        // Execute four instructions
        repeat (4) @(posedge clk);
        #1;

        $display("\n====== LUI/AUIPC TEST RESULTS ======\n");

        check(dut.register_file.reg_file[5],
              32'h12345000, "LUI positive immediate");

        check(dut.register_file.reg_file[6],
              32'h00002004, "AUIPC at PC=4");

        check(dut.register_file.reg_file[7],
              32'hFFFFF000, "LUI negative upper immediate");

        check(dut.register_file.reg_file[8],
              32'h0000100C, "AUIPC at PC=12");

        check(dut.pc_top,
              32'd16, "PC after four instructions");

        $display("\n====================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("====================================");

        if (failed == 0)
            $display("ALL LUI/AUIPC TESTS PASSED!");

        $finish;
    end

endmodule
