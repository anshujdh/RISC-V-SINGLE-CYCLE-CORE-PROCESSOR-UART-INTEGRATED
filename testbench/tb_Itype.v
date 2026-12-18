
`timescale 1ns/1ps

module tb_Itype;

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
                $display("PASS: %0s | Result = %0d",
                         test_name, actual);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: %0s | Expected = %0d, Got = %0d",
                         test_name, expected, actual);
                failed = failed + 1;
            end
        end
    endtask

    initial begin
        clk = 0;
        rst = 0;

        // ADDI x5, x1, 10
        dut.instructionMem.Mem[0] = 32'h00A08293;

        // ANDI x6, x1, 10
        dut.instructionMem.Mem[1] = 32'h00A0F313;

        // ORI x7, x1, 10
        dut.instructionMem.Mem[2] = 32'h00A0E393;

        // XORI x8, x1, 10
        dut.instructionMem.Mem[3] = 32'h00A0C413;

        // SLTI x9, x1, 10
        dut.instructionMem.Mem[4] = 32'h00A0A493;

        #12;

        // Initialize x1 after reset
        dut.register_file.reg_file[1] = 32'd15;

        rst = 1;

        repeat (5) @(posedge clk);
        #1;

        $display("\n====== I-TYPE TEST RESULTS ======\n");

        check(dut.register_file.reg_file[5], 25, "ADDI");
        check(dut.register_file.reg_file[6], 10, "ANDI");
        check(dut.register_file.reg_file[7], 15, "ORI");
        check(dut.register_file.reg_file[8], 5,  "XORI");
        check(dut.register_file.reg_file[9], 0,  "SLTI");

        $display("\nPASSED: %0d", passed);
        $display("FAILED: %0d", failed);

        if (failed == 0)
            $display("ALL I-TYPE TESTS PASSED!");

        $finish;
    end

endmodule
