
`timescale 1ns/1ps

module tb_Invalid_ALU_Instruction;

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
        input condition;
        input [200*8:1] test_name;
        begin
            if (condition === 1'b1) begin
                $display("PASS: %0s", test_name);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: %0s", test_name);
                failed = failed + 1;
            end
        end
    endtask

    initial begin
        clk = 0;
        rst = 0;

        $dumpfile("Invalid_ALU_Instruction.vcd");
        $dumpvars(0, tb_Invalid_ALU_Instruction);

        // Invalid ADD:
        // opcode = 0110011 (R-type)
        // funct3 = 000
        // funct7 = 0000001 (INVALID)
        // rd = x5
        // rs1 = x1
        // rs2 = x1
        dut.instructionMem.Mem[0] = 32'h021082B3;

        #12;
        rst = 1;

        // Let the invalid instruction be encountered.
        repeat (3) @(posedge clk);
        #1;

        $display("\n===== INVALID R-TYPE INSTRUCTION TEST =====");

        check(dut.alu_decode_valid === 1'b0,
              "Invalid ADD encoding detected");

        check(dut.RegWrite === 1'b0,
              "Register write disabled");

        check(dut.register_file.reg_file[5] === 32'b0,
              "Destination x5 unchanged");

        check(dut.pc_top === 32'b0,
              "PC remains at invalid instruction");

        $display("\n========================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("========================================");

        if (failed == 0)
            $display("ALL INVALID INSTRUCTION TESTS PASSED!");
        else
            $display("INVALID INSTRUCTION TEST FAILED!");

        $finish;
    end

endmodule
