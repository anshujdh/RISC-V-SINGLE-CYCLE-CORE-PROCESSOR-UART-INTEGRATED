
`timescale 1ns/1ps

module tb_Jump;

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
        input [200:0] test_name;
        begin
            if (actual === expected) begin
                $display("PASS: %0s | Got = %h", test_name, actual);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: %0s", test_name);
                $display("Expected = %h | Got = %h", expected, actual);
                failed = failed + 1;
            end
        end
    endtask

    initial begin
        clk = 0;
        rst = 0;

        // JAL x1, +12
        // At PC=0: jump to PC=12, x1 gets 4
        dut.instructionMem.Mem[0] = 32'h00C000EF;

        // Should be skipped
        // ADDI x5, x0, 99
        dut.instructionMem.Mem[1] = 32'h06300293;

        // Should be skipped
        dut.instructionMem.Mem[2] = 32'h06300313;

        // At PC=12: JALR x2, 0(x3)
        // x3 = 25, target = 24 (bit 0 cleared)
        dut.instructionMem.Mem[3] = 32'h00018167;

        // Should be skipped
        dut.instructionMem.Mem[4] = 32'h06300393;

        // At PC=20: skipped by JALR
        dut.instructionMem.Mem[5] = 32'h06300413;

        // At PC=24: ADDI x6, x0, 42
        dut.instructionMem.Mem[6] = 32'h02A00313;

        #12;

        // Initialize source register for JALR
        dut.register_file.reg_file[3] = 32'd25;

        rst = 1;

        repeat (3) @(posedge clk);
        #1;

        $display("\n====== JUMP TEST RESULTS ======\n");

        check(dut.register_file.reg_file[1],
              32'd4, "JAL: x1 receives PC+4");

        check(dut.register_file.reg_file[2],
              32'd16, "JALR: x2 receives PC+4");

        check(dut.register_file.reg_file[5],
              32'd0, "JAL: first skipped instruction");

        check(dut.register_file.reg_file[6],
              32'd42, "Execution resumes at JALR target");

        check(dut.register_file.reg_file[7],
              32'd0, "JALR: skipped instruction");

        check(dut.register_file.reg_file[8],
              32'd0, "JALR: second skipped instruction");

        check(dut.pc_top,
                32'd28, "PC after jump sequence");
        $display("\nPASSED: %0d", passed);
        $display("FAILED: %0d", failed);

        if (failed == 0)
            $display("ALL JUMP TESTS PASSED!");

        $finish;
    end

endmodule
