
`timescale 1ns/1ps

module tb_Processor_Memory_Boundary;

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

    task prepare;
        input [31:0] instruction;
        begin
            rst = 0;
            @(posedge clk);
            #1;

            dut.instructionMem.Mem[0] = instruction;

            // x1 = 0x1000 (first invalid address)
            dut.register_file.reg_file[1] = 32'h00002000;

            // Store data
            dut.register_file.reg_file[2] = 32'hDEADBEEF;

            // Destination register sentinel
            dut.register_file.reg_file[3] = 32'h12345678;

            // Memory word zero sentinel
            dut.data_memory.Data_mem[0] = 32'hAABBCCDD;

            rst = 1;
            #2;
        end
    endtask

    initial begin
        clk = 0;
        rst = 0;

        $dumpfile("Processor_Memory_Boundary.vcd");
        $dumpvars(0, tb_Processor_Memory_Boundary);

        $display("\n===== PROCESSOR MEMORY BOUNDARY TESTS =====");

        // LW x3, 0(x1), where x1 = 0x1000
        prepare(32'h0000A183);

        check(dut.ALU_Result == 32'h00002000,
              "Load effective address is 0x1000");

        check(dut.memory_range_valid == 0,
              "Out-of-range load detected");

        check(dut.instruction_valid == 0,
              "Out-of-range load rejected");

        check(dut.RegWrite == 0,
              "Load register write blocked");

        @(posedge clk);
        #1;

        check(dut.pc_top == 0,
              "PC held for out-of-range load");

        check(dut.register_file.reg_file[3] == 32'h12345678,
              "Destination register unchanged");

        // SW x2, 0(x1), where x1 = 0x1000
        prepare(32'h0020A023);

        check(dut.ALU_Result == 32'h00002000,
              "Store effective address is 0x1000");

        check(dut.memory_range_valid == 0,
              "Out-of-range store detected");

        check(dut.instruction_valid == 0,
              "Out-of-range store rejected");

        check(dut.MemWrite == 0,
              "Memory write blocked");

        @(posedge clk);
        #1;

        check(dut.pc_top == 0,
              "PC held for out-of-range store");

        check(dut.data_memory.Data_mem[0] == 32'hAABBCCDD,
              "Memory contents unchanged");

        $display("\n==========================================");
        $display("PROCESSOR MEMORY BOUNDARY TEST SUMMARY");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("==========================================");

        $finish;
    end

endmodule
