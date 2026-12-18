`timescale 1ns/1ps

module tb_branch;

    reg clk, rst;
    integer passed = 0;
    integer failed = 0;

    Single_Cycle_top dut(
        .clk(clk),
        .rst(rst),
    .ext_irq(1'b0)
);

    always #5 clk = ~clk;

    // Encode a B-type instruction
    function [31:0] branch_inst;
        input [12:0] imm;
        input [4:0] rs2;
        input [4:0] rs1;
        input [2:0] funct3;

        begin
            branch_inst = {
                imm[12],
                imm[10:5],
                rs2,
                rs1,
                funct3,
                imm[4:1],
                imm[11],
                7'b1100011
            };
        end
    endfunction

    task check;
        input [31:0] actual;
        input [31:0] expected;
        input [200:0] test_name;

        begin
            if (actual === expected) begin
                $display("PASS: %0s", test_name);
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

        // Initialize registers
        #12;

        dut.register_file.reg_file[1] = 32'd5;
        dut.register_file.reg_file[2] = 32'd5;
        dut.register_file.reg_file[3] = 32'd7;
        dut.register_file.reg_file[4] = 32'hFFFFFFFD;
        dut.register_file.reg_file[5] = 32'd3;

        // BEQ x1, x2, +8
        dut.instructionMem.Mem[0] = branch_inst(13'd8, 2, 1, 3'b000);
        dut.instructionMem.Mem[1] = 32'h00100533; // skipped
        dut.instructionMem.Mem[2] = 32'h00300533; // ADD x10,x0,x3

        // BNE x1, x3, +8
        dut.instructionMem.Mem[3] = branch_inst(13'd8, 3, 1, 3'b001);
        dut.instructionMem.Mem[4] = 32'h001005B3; // skipped
        dut.instructionMem.Mem[5] = 32'h003005B3; // ADD x11,x0,x3

        // BLT x4, x5, +8 (-3 < 3 signed)
        dut.instructionMem.Mem[6] = branch_inst(13'd8, 5, 4, 3'b100);
        dut.instructionMem.Mem[7] = 32'h00100633; // skipped
        dut.instructionMem.Mem[8] = 32'h00300633; // ADD x12,x0,x3

        // BGE x3, x5, +8 (7 >= 3 signed)
        dut.instructionMem.Mem[9] = branch_inst(13'd8, 5, 3, 3'b101);
        dut.instructionMem.Mem[10] = 32'h001006B3; // skipped
        dut.instructionMem.Mem[11] = 32'h003006B3; // ADD x13,x0,x3

        // BLTU x5, x4, +8 (3 < 0xFFFFFFFD unsigned)
        dut.instructionMem.Mem[12] = branch_inst(13'd8, 4, 5, 3'b110);
        dut.instructionMem.Mem[13] = 32'h00100733; // skipped
        dut.instructionMem.Mem[14] = 32'h00300733; // ADD x14,x0,x3

        // BGEU x4, x5, +8 (0xFFFFFFFD >= 3 unsigned)
        dut.instructionMem.Mem[15] = branch_inst(13'd8, 5, 4, 3'b111);
        dut.instructionMem.Mem[16] = 32'h001007B3; // skipped
        dut.instructionMem.Mem[17] = 32'h003007B3; // ADD x15,x0,x3
                // BNE x1, x2, +8 (5 != 5 is false)
        dut.instructionMem.Mem[18] = branch_inst(13'd8, 2, 1, 3'b001);
        dut.instructionMem.Mem[19] = 32'h00300833; // ADD x16,x0,x3

        // BEQ x1, x3, +8 (5 == 7 is false)
        dut.instructionMem.Mem[20] = branch_inst(13'd8, 3, 1, 3'b000);
        dut.instructionMem.Mem[21] = 32'h003008B3; // ADD x17,x0,x3

        // BLT x3, x5, +8 (7 < 3 is false)
        dut.instructionMem.Mem[22] = branch_inst(13'd8, 5, 3, 3'b100);
        dut.instructionMem.Mem[23] = 32'h00300933; // ADD x18,x0,x3

        // BGE x4, x5, +8 (-3 >= 3 signed is false)
        dut.instructionMem.Mem[24] = branch_inst(13'd8, 5, 4, 3'b101);
        dut.instructionMem.Mem[25] = 32'h003009B3; // ADD x19,x0,x3

        // BLTU x4, x5, +8 (0xFFFFFFFD < 3 unsigned is false)
        dut.instructionMem.Mem[26] = branch_inst(13'd8, 5, 4, 3'b110);
        dut.instructionMem.Mem[27] = 32'h00300A33; // ADD x20,x0,x3

        // BGEU x5, x4, +8 (3 >= 0xFFFFFFFD unsigned is false)
        dut.instructionMem.Mem[28] = branch_inst(13'd8, 4, 5, 3'b111);
        dut.instructionMem.Mem[29] = 32'h00300AB3; // ADD x21,x0,x3

        rst = 1;

        // 6 branches + 6 target instructions
        repeat (24) @(posedge clk);

        #1;

        $display("\n====== BRANCH TEST RESULTS ======\n");

        check(dut.register_file.reg_file[10],
              32'd7, "BEQ");

        check(dut.register_file.reg_file[11],
              32'd7, "BNE");

        check(dut.register_file.reg_file[12],
              32'd7, "BLT");

        check(dut.register_file.reg_file[13],
              32'd7, "BGE");

        check(dut.register_file.reg_file[14],
              32'd7, "BLTU");

        check(dut.register_file.reg_file[15],
              32'd7, "BGEU");

        check(dut.pc_top,
              32'd120, "Final PC");
                      check(dut.register_file.reg_file[16], 32'd7, "BNE not taken");
        check(dut.register_file.reg_file[17], 32'd7, "BEQ not taken");
        check(dut.register_file.reg_file[18], 32'd7, "BLT not taken");
        check(dut.register_file.reg_file[19], 32'd7, "BGE not taken");
        check(dut.register_file.reg_file[20], 32'd7, "BLTU not taken");
        check(dut.register_file.reg_file[21], 32'd7, "BGEU not taken");
              

        $display("\nPASSED: %0d", passed);
        $display("FAILED: %0d", failed);

        $finish;
    end

endmodule