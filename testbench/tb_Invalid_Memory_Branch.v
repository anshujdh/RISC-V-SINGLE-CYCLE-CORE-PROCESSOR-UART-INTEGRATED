
`timescale 1ns/1ps

module tb_Invalid_Memory_Branch;

    reg clk;
    reg rst;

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
        input [200*8:1] name;
        begin
            if (condition === 1'b1) begin
                $display("PASS: %0s", name);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: %0s", name);
                failed = failed + 1;
            end
        end
    endtask

    task reset_processor;
        begin
            @(negedge clk);
            rst = 0;

            repeat (3) @(posedge clk);
            #1;

            if (dut.pc_top !== 32'b0)
                $display("WARNING: PC reset failed, PC=%h", dut.pc_top);

            @(negedge clk);
        end
    endtask

    initial begin
        clk = 0;
        rst = 0;

        $dumpfile("Invalid_Memory_Branch.vcd");
        $dumpvars(0, tb_Invalid_Memory_Branch);

        // Initial reset
        repeat (3) @(posedge clk);
        #1;

        // =========================================
        // TEST 1: INVALID SW
        // =========================================

        // Invalid SW: funct3 = 011
        // rs1 = x0, rs2 = x1, immediate = 0
        // Expected memory location = address 0
        dut.instructionMem.Mem[0] = 32'h00103023;

        // Sentinel memory value
        dut.data_memory.Data_mem[0] = 32'hDEADBEEF;

        @(negedge clk);
        rst = 1;

        // Allow instruction to settle
        #1;

        $display("\n===== INVALID STORE TEST =====");

        check(dut.main_decode_valid === 1'b0,
              "Invalid store detected");

        check(dut.instruction_valid === 1'b0,
              "Complete instruction validity is low");

        check(dut.MemWrite === 1'b0,
              "Memory write disabled");

        // Observe the PC before the active clock edge
        check(dut.pc_top === 32'b0,
              "PC starts at invalid store");

        // Allow several clock cycles
        repeat (2) @(posedge clk);
        #1;

        if (dut.pc_top !== 32'b0) begin
            $display("DEBUG STORE: PC=%h PCnext=%h PCnext_dec=%h",
                     dut.pc_top, dut.PCnext, dut.PCnext_dec);
        end

        check(dut.data_memory.Data_mem[0] === 32'hDEADBEEF,
              "Memory contents unchanged");

        check(dut.pc_top === 32'b0,
              "PC remains at invalid store");

        // =========================================
        // TEST 2: INVALID BRANCH
        // =========================================

        reset_processor();

        // Invalid branch: funct3 = 010
        // Opcode = 1100011
        dut.instructionMem.Mem[0] = 32'h00002063;

        @(negedge clk);
        rst = 1;

        #1;

        $display("\n===== INVALID BRANCH TEST =====");

        check(dut.main_decode_valid === 1'b0,
              "Invalid branch detected");

        check(dut.instruction_valid === 1'b0,
              "Complete branch validity is low");

        check(dut.PCnext === dut.pc_top,
              "Invalid branch does not redirect PC");

        repeat (2) @(posedge clk);
        #1;

        if (dut.pc_top !== 32'b0) begin
            $display("DEBUG BRANCH: PC=%h PCnext=%h PCnext_dec=%h",
                     dut.pc_top, dut.PCnext, dut.PCnext_dec);
        end

        check(dut.pc_top === 32'b0,
              "PC remains at invalid branch");

        // =========================================
        // SUMMARY
        // =========================================

        $display("\n========================================");
        $display("       INVALID INSTRUCTION TESTS");
        $display("========================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("========================================");

        $finish;
    end

endmodule
