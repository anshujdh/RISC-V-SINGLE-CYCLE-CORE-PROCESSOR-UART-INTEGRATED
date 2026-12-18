
`timescale 1ns/1ps

module tb_Load_Store_Ext;

    reg clk, rst;
    integer passed = 0;
    integer failed = 0;
    reg [31:0] mem_after_sb;

    Single_Cycle_top dut(
        .clk(clk),
        .rst(rst),
    .ext_irq(1'b0)
);

    always #5 clk = ~clk;

    // I-type instruction encoder
    function [31:0] encI;
        input integer imm;
        input [4:0] rs1;
        input [2:0] funct3;
        input [4:0] rd;
        input [6:0] opcode;
        begin
            encI = {imm[11:0], rs1, funct3, rd, opcode};
        end
    endfunction

    // S-type instruction encoder
    function [31:0] encS;
        input integer imm;
        input [4:0] rs1;
        input [4:0] rs2;
        input [2:0] funct3;
        begin
            encS = {imm[11:5], rs2, rs1, funct3,
                    imm[4:0], 7'b0100011};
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

        // --------------------------------
        // Program initialization
        // --------------------------------

        // 0: SW x2, 0(x1)
        dut.instructionMem.Mem[0] =
            encS(0, 5'd1, 5'd2, 3'b010);

        // 1: LB x3, 0(x1)
        dut.instructionMem.Mem[1] =
            encI(0, 5'd1, 3'b000, 5'd3, 7'b0000011);

        // 2: LB x4, 2(x1)
        dut.instructionMem.Mem[2] =
            encI(2, 5'd1, 3'b000, 5'd4, 7'b0000011);

        // 3: LB x5, 3(x1)
        dut.instructionMem.Mem[3] =
            encI(3, 5'd1, 3'b000, 5'd5, 7'b0000011);

        // 4: LBU x6, 3(x1)
        dut.instructionMem.Mem[4] =
            encI(3, 5'd1, 3'b100, 5'd6, 7'b0000011);

        // 5: LH x7, 0(x1)
        dut.instructionMem.Mem[5] =
            encI(0, 5'd1, 3'b001, 5'd7, 7'b0000011);

        // 6: LH x8, 2(x1)
        dut.instructionMem.Mem[6] =
            encI(2, 5'd1, 3'b001, 5'd8, 7'b0000011);

        // 7: LHU x9, 2(x1)
        dut.instructionMem.Mem[7] =
            encI(2, 5'd1, 3'b101, 5'd9, 7'b0000011);

        // 8: SB x10, 1(x1)
        dut.instructionMem.Mem[8] =
            encS(1, 5'd1, 5'd10, 3'b000);

        // 9: LW x11, 0(x1)
        dut.instructionMem.Mem[9] =
            encI(0, 5'd1, 3'b010, 5'd11, 7'b0000011);

        // 10: SH x15, 2(x1)
        dut.instructionMem.Mem[10] =
            encS(2, 5'd1, 5'd15, 3'b001);

        // 11: LW x12, 0(x1)
        dut.instructionMem.Mem[11] =
            encI(0, 5'd1, 3'b010, 5'd12, 7'b0000011);

        // 12: SW x2, 4(x1)
        dut.instructionMem.Mem[12] =
            encS(4, 5'd1, 5'd2, 3'b010);

        // 13: LW x14, 4(x1)
        dut.instructionMem.Mem[13] =
            encI(4, 5'd1, 3'b010, 5'd14, 7'b0000011);

        // --------------------------------
        // Reset register file and PC
        // --------------------------------

        #2;
        rst = 0;

        #8;
        dut.register_file.reg_file[1] = 32'h00000100;
        dut.register_file.reg_file[2] = 32'h80FF7F01;
        dut.register_file.reg_file[10] = 32'h000000AA;
        dut.register_file.reg_file[15] = 32'h00001234;

        rst = 1;

        // Execute all 14 instructions
        // Execute through SB (instruction 8)
repeat (9) @(posedge clk);
#1;

// Capture memory immediately after SB
mem_after_sb = dut.data_memory.Data_mem[64];

// Execute remaining 5 instructions
repeat (5) @(posedge clk);
#1;

        // --------------------------------
        // Verify results
        // --------------------------------

        $display("\n====== LOAD/STORE PROCESSOR TESTS ======\n");

        check(dut.register_file.reg_file[3],
              32'h00000001, "LB positive byte");

        check(dut.register_file.reg_file[4],
              32'hFFFFFFFF, "LB negative byte");

        check(dut.register_file.reg_file[5],
              32'hFFFFFF80, "LB sign extension");

        check(dut.register_file.reg_file[6],
              32'h00000080, "LBU zero extension");

        check(dut.register_file.reg_file[7],
              32'h00007F01, "LH lower half");

        check(dut.register_file.reg_file[8],
              32'hFFFF80FF, "LH sign extension");

        check(dut.register_file.reg_file[9],
              32'h000080FF, "LHU zero extension");

        check(mem_after_sb,
            32'h80FFAA01, "SB partial write");

        check(dut.register_file.reg_file[11],
              32'h80FFAA01, "LW after SB");

        check(dut.data_memory.Data_mem[64],
              32'h1234AA01, "SH partial write");

        check(dut.register_file.reg_file[12],
              32'h1234AA01, "LW after SH");

        check(dut.data_memory.Data_mem[65],
              32'h80FF7F01, "SW second word");

        check(dut.register_file.reg_file[14],
              32'h80FF7F01, "LW second word");

        check(dut.pc_top,
              32'd56, "PC after 14 instructions");

        $display("\n========================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("========================================");

        if (failed == 0)
            $display("ALL LOAD/STORE PROCESSOR TESTS PASSED!");

        $finish;
    end

endmodule
