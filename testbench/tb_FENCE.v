
`timescale 1ns/1ps

module tb_FENCE;

    reg clk, rst;
    integer passed, failed;

    Single_Cycle_top dut(.clk(clk), .rst(rst),
    .ext_irq(1'b0)
);

    always #5 clk = ~clk;

    task check;
        input condition;
        input [255:0] message;
        begin
            if (condition) begin
                $display("PASS: %0s", message);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: %0s", message);
                failed = failed + 1;
            end
        end
    endtask

    initial begin
        clk = 0;
        rst = 0;
        passed = 0;
        failed = 0;

        $dumpfile("FENCE.vcd");
        $dumpvars(0, tb_FENCE);

        @(posedge clk);
        #1;

        // FENCE: funct3=000, opcode=0001111
        dut.instructionMem.Mem[0] = 32'h0000000F;

        rst = 1;
        #2;

        check(dut.main_decode_valid == 1,
              "FENCE accepted by main decoder");

        check(dut.instruction_valid == 1,
              "FENCE marked valid");

        check(dut.RegWrite == 0,
              "FENCE does not write registers");

        check(dut.MemWrite == 0,
              "FENCE does not write memory");

        check(dut.PCSrc == 0,
              "FENCE does not redirect PC");

        @(posedge clk);
        #1;

        check(dut.pc_top == 32'd4,
              "PC advances to next instruction");

        // FENCE.I is not supported
        rst = 0;
        @(posedge clk);
        #1;

        dut.instructionMem.Mem[0] = 32'h0000100F;

        rst = 1;
        #2;

        check(dut.main_decode_valid == 0,
              "FENCE.I remains unsupported");

        check(dut.instruction_valid == 0,
              "FENCE.I rejected");

        $display("\n==============================");
        $display("FENCE TEST SUMMARY");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("==============================");

        $finish;
    end

endmodule
