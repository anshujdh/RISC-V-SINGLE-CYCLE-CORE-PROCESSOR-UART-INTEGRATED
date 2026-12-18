
`timescale 1ns/1ps

module tb_Unsupported_Instructions;

    reg clk;
    reg rst;

    integer passed;
    integer failed;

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

    task test_unsupported;
        input [31:0] instruction;
        input [255:0] test_name;
        begin
            // Reset processor
            rst = 0;
            @(posedge clk);
            #1;

            // Place instruction at address 0
            dut.instructionMem.Mem[0] = instruction;

            // Release reset
            rst = 1;
            #2;

            $display("\n--- Testing %0s ---", test_name);

            check(dut.main_decode_valid == 0,
                  "Instruction rejected by main decoder");

            check(dut.instruction_valid == 0,
                  "Instruction marked invalid");

            check(dut.RegWrite == 0,
                  "Register write disabled");

            check(dut.MemWrite == 0,
                  "Memory write disabled");

            // PC must remain at zero after the clock edge
            @(posedge clk);
            #1;

            check(dut.pc_top == 32'd0,
                  "PC held at invalid instruction");
        end
    endtask

    initial begin
        clk = 0;
        rst = 0;
        passed = 0;
        failed = 0;

        $dumpfile("Unsupported_Instructions.vcd");
        $dumpvars(0, tb_Unsupported_Instructions);

        // FENCE: valid RV32I instruction, not implemented in this core
        // test_unsupported(32'h0000000F, "FENCE");

        // ECALL: valid instruction, exception handling not implemented
        test_unsupported(32'h00000073, "ECALL");

        // EBREAK: valid instruction, breakpoint handling not implemented
        test_unsupported(32'h00100073, "EBREAK");

        // CSRRW x1, mstatus, x2: CSR extension not implemented
        // test_unsupported(32'h300110F3, "CSRRW");

        // Reserved/unsupported opcode
        test_unsupported(32'h0000007F, "Unknown opcode");

        $display("\n========================================");
        $display("   UNSUPPORTED INSTRUCTION TEST SUMMARY");
        $display("========================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("========================================");

        $finish;
    end

endmodule
