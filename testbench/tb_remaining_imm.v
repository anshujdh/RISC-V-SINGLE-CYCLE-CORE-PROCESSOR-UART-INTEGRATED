
`timescale 1ns/1ps

module tb_remaining_imm;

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
        input [8*30:1] test_name;
        begin
            if (actual === expected) begin
                $display("PASS: %0s | Result = %h",
                         test_name, actual);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: %0s | Expected = %h, Got = %h",
                         test_name, expected, actual);
                failed = failed + 1;
            end
        end
    endtask

    initial begin
        clk = 0;
        rst = 0;

        // SLTIU x10, x1, 10
        dut.instructionMem.Mem[0] = 32'h00A0B513;

        // SLLI x11, x1, 2
        dut.instructionMem.Mem[1] = 32'h00209593;

        // SRLI x12, x1, 2
        dut.instructionMem.Mem[2] = 32'h0020D613;

        // SRAI x13, x1, 2
        dut.instructionMem.Mem[3] = 32'h4020D693;

        // SRLI x15, x2, 2
        dut.instructionMem.Mem[4] = 32'h00215793;

        // SRAI x14, x2, 2
        dut.instructionMem.Mem[5] = 32'h40215713;

        #12;

        // Initialize registers after reset
        dut.register_file.reg_file[1] = 32'd15;
        dut.register_file.reg_file[2] = 32'hFFFFFFF0;

        rst = 1;
        #1;

$display("\n--- SLTIU DEBUG (before first clock) ---");
$display("PC          = %h", dut.pc_top);
$display("Instruction = %h", dut.rd_inst);
$display("Opcode      = %b", dut.rd_inst[6:0]);
$display("funct3      = %b", dut.rd_inst[14:12]);
$display("ALUOp       = %b", dut.ALUOp);
$display("ALUControl  = %b", dut.ALUControl);
$display("A           = %h", dut.rd1_top);
$display("B           = %h", dut.ALU_B);

        repeat (6) begin
            @(posedge clk);
            #1;
                $display("PC=%h | Instruction=%h | ALUControl=%b | A=%h | B=%h",
                dut.pc_top,
                dut.rd_inst,
                dut.ALUControl,
                dut.rd1_top,
                dut.ALU_B);
        end

        $display("\n====== REMAINING I-TYPE TESTS ======\n");

        check(dut.register_file.reg_file[10], 32'd0,
              "SLTIU");

        check(dut.register_file.reg_file[11], 32'd60,
              "SLLI");

        check(dut.register_file.reg_file[12], 32'd3,
              "SRLI positive");

        check(dut.register_file.reg_file[13], 32'd3,
              "SRAI positive");

        check(dut.register_file.reg_file[15], 32'h3FFFFFFC,
              "SRLI negative");

        check(dut.register_file.reg_file[14], 32'hFFFFFFFC,
              "SRAI negative");
              $display("ALUControl = %b", dut.ALUControl);

        $display("\nPASSED: %0d", passed);
        $display("FAILED: %0d", failed);

        if (failed == 0)
            $display("ALL REMAINING I-TYPE TESTS PASSED!");

        $finish;
    end

endmodule
