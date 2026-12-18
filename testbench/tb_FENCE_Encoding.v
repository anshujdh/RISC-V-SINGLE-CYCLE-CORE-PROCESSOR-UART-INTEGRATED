
`timescale 1ns/1ps

module tb_FENCE_Encoding;

    reg clk, rst;
    integer passed = 0;
    integer failed = 0;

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

    task test_fence;
        input [31:0] instruction;
        input expected_valid;
        input [255:0] test_name;

        begin
            rst = 0;
            @(posedge clk);
            #1;

            dut.instructionMem.Mem[0] = instruction;

            rst = 1;
            #2;

            $display("\n--- %0s ---", test_name);

            check(dut.fence_encoding_valid == expected_valid,
                  "FENCE encoding validation");

            check(dut.instruction_valid == expected_valid,
                  "Overall instruction validity");

            check(dut.RegWrite == 0,
                  "No register write");

            check(dut.MemWrite == 0,
                  "No memory write");

            @(posedge clk);
            #1;

            if (expected_valid)
                check(dut.pc_top == 4,
                      "Valid FENCE advances PC");
            else
                check(dut.pc_top == 0,
                      "Invalid FENCE holds PC");
        end
    endtask

    initial begin
        clk = 0;
        rst = 0;

        $dumpfile("FENCE_Encoding.vcd");
        $dumpvars(0, tb_FENCE_Encoding);

        $display("\n===== FENCE ENCODING TESTS =====");

        // Legal FENCE
        test_fence(32'h0000000F, 1'b1, "Legal FENCE");

        // Nonzero rd
        test_fence(32'h0000100F, 1'b0, "FENCE with nonzero rd");

        // Nonzero rs1
        test_fence(32'h0000800F, 1'b0, "FENCE with nonzero rs1");

        // Nonzero fm
        test_fence(32'h1000000F, 1'b0, "FENCE with nonzero fm");

        // FENCE.I is not supported
        test_fence(32'h0000100F | 32'h00000000,
                   1'b0, "Unsupported FENCE.I encoding");

        $display("\n================================");
        $display("FENCE ENCODING TEST SUMMARY");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("================================");

        $finish;
    end

endmodule

