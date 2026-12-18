
`timescale 1ns/1ps

module tb_Instruction_Alignment;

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

    task run_test;
        input [31:0] instruction;
        input [31:0] rs1_value;
        input [31:0] rs2_value;
        input expected_valid;
        input [31:0] expected_pc;
        input [255:0] test_name;

        begin
            rst = 0;
            @(posedge clk);
            #1;

            dut.instructionMem.Mem[0] = instruction;

            dut.register_file.reg_file[1] = rs1_value;
            dut.register_file.reg_file[2] = rs2_value;

            rst = 1;
            #2;

            $display("\n--- %0s ---", test_name);

            check(dut.target_alignment_valid == expected_valid,
                  "Target alignment validation");

            check(dut.instruction_valid == expected_valid,
                  "Instruction validity");

            if (!expected_valid) begin
                check(dut.RegWrite == 0,
                      "Register write blocked");

                check(dut.MemWrite == 0,
                      "Memory write blocked");
            end

            @(posedge clk);
            #1;

            check(dut.pc_top == expected_pc,
                  "PC has expected value");
        end
    endtask

    initial begin
        clk = 0;
        rst = 0;
        passed = 0;
        failed = 0;

        $dumpfile("Instruction_Alignment.vcd");
        $dumpvars(0, tb_Instruction_Alignment);

        // BEQ x1, x2, +2: misaligned target
        run_test(
            32'h00208163,
            32'd5, 32'd5,
            1'b0, 32'd0,
            "Misaligned BEQ"
        );

        // BEQ x1, x2, +4: aligned target
        run_test(
            32'h00208263,
            32'd5, 32'd5,
            1'b1, 32'd4,
            "Aligned BEQ"
        );

        // JAL x0, +2: misaligned target
        run_test(
            32'h0020006F,
            32'd0, 32'd0,
            1'b0, 32'd0,
            "Misaligned JAL"
        );

        // JAL x0, +4: aligned target
        run_test(
            32'h0040006F,
            32'd0, 32'd0,
            1'b1, 32'd4,
            "Aligned JAL"
        );

        // JALR x5, 0(x1): x1=2, bit 0 cleared, target=2
        run_test(
            32'h000082E7,
            32'd2, 32'd0,
            1'b0, 32'd0,
            "Misaligned JALR"
        );

        // JALR x5, 0(x1): x1=4, target=4
        run_test(
            32'h000082E7,
            32'd4, 32'd0,
            1'b1, 32'd4,
            "Aligned JALR"
        );

        $display("\n====================================");
        $display(" INSTRUCTION ALIGNMENT TEST SUMMARY");
        $display("====================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("====================================");

        $finish;
    end

endmodule
