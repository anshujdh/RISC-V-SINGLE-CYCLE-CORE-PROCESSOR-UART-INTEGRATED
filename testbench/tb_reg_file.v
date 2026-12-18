
`timescale 1ns/1ps

module tb_reg_file;

    reg clk, wr_enb, rst;
    reg [4:0] rd_addr1, rd_addr2, wr_addr;
    reg [31:0] wr_dataIn;

    wire [31:0] rd_out1, rd_out2;

    integer passed = 0;
    integer failed = 0;
    integer i;

    reg [31:0] expected;

    reg_file dut (
        .clk(clk),
        .wr_enb(wr_enb),
        .rst(rst),
        .rd_addr1(rd_addr1),
        .rd_addr2(rd_addr2),
        .wr_addr(wr_addr),
        .wr_dataIn(wr_dataIn),
        .rd_out1(rd_out1),
        .rd_out2(rd_out2)
    );

    always #5 clk = ~clk;

    task check_read;
        input [4:0] addr1;
        input [4:0] addr2;
        input [31:0] exp1;
        input [31:0] exp2;
        input [8*55:1] test_name;

        begin
            rd_addr1 = addr1;
            rd_addr2 = addr2;
            #1;

            if ((rd_out1 === exp1) &&
                (rd_out2 === exp2)) begin
                passed = passed + 1;
                $display("PASS: %0s", test_name);
            end
            else begin
                failed = failed + 1;
                $display("FAIL: %0s", test_name);
                $display("RD1 Expected=%08h Actual=%08h",
                         exp1, rd_out1);
                $display("RD2 Expected=%08h Actual=%08h",
                         exp2, rd_out2);
            end
        end
    endtask

    task write_register;
        input [4:0] address;
        input [31:0] data;

        begin
            @(negedge clk);
            wr_enb = 1;
            wr_addr = address;
            wr_dataIn = data;

            @(posedge clk);
            #1;

            wr_enb = 0;
        end
    endtask

    initial begin

        clk = 0;
        rst = 1;
        wr_enb = 0;
        wr_addr = 0;
        wr_dataIn = 0;
        rd_addr1 = 0;
        rd_addr2 = 0;

        $dumpfile("reg_file.vcd");
        $dumpvars(0, tb_reg_file);

        $display("\n====== REGISTER FILE EDGE TESTS ======");

        // =====================================
        // 1. Asynchronous reset
        // =====================================

        #2 rst = 0;
        #1;

        check_read(0, 1, 0, 0,
                   "Reset clears x0 and x1");

        rst = 1;

        // =====================================
        // 2. Basic write and read
        // =====================================

        write_register(5, 32'h12345678);

        check_read(5, 5, 32'h12345678,
                   32'h12345678,
                   "Write and read x5");

        // =====================================
        // 3. Two independent read ports
        // =====================================

        write_register(6, 32'hABCDEF12);

        check_read(5, 6,
                   32'h12345678,
                   32'hABCDEF12,
                   "Simultaneous independent reads");

        // =====================================
        // 4. Same address on both read ports
        // =====================================

        check_read(6, 6,
                   32'hABCDEF12,
                   32'hABCDEF12,
                   "Both ports read same register");

        // =====================================
        // 5. x0 protection
        // =====================================

        write_register(0, 32'hFFFFFFFF);

        check_read(0, 0, 0, 0,
                   "Attempted write to x0");

        // =====================================
        // 6. Write enable disabled
        // =====================================

        @(negedge clk);
        wr_enb = 0;
        wr_addr = 7;
        wr_dataIn = 32'hFFFFFFFF;

        @(posedge clk);
        #1;

        check_read(7, 7, 0, 0,
                   "Disabled write does not modify register");

        // =====================================
        // 7. Overwrite existing register
        // =====================================

        write_register(5, 32'hFFFFFFFF);

        check_read(5, 5,
                   32'hFFFFFFFF,
                   32'hFFFFFFFF,
                   "Overwrite existing register");

        write_register(5, 32'h00000000);

        check_read(5, 5, 0, 0,
                   "Write zero into register");

        // =====================================
        // 8. Back-to-back writes
        // =====================================

        write_register(8, 32'h11111111);
        write_register(9, 32'h22222222);

        check_read(8, 9,
                   32'h11111111,
                   32'h22222222,
                   "Back-to-back writes");

        // =====================================
        // 9. Read before and after write edge
        // =====================================

        write_register(10, 32'hAAAAAAAA);

        @(negedge clk);
        wr_enb = 1;
        wr_addr = 10;
        wr_dataIn = 32'h55555555;
        rd_addr1 = 10;

        #1;

        if (rd_out1 === 32'hAAAAAAAA) begin
            passed = passed + 1;
            $display("PASS: Read old value before write edge");
        end
        else begin
            failed = failed + 1;
            $display("FAIL: Read old value before write edge");
        end

        @(posedge clk);
        #1;
        wr_enb = 0;

        if (rd_out1 === 32'h55555555) begin
            passed = passed + 1;
            $display("PASS: Read new value after write edge");
        end
        else begin
            failed = failed + 1;
            $display("FAIL: Read new value after write edge");
        end

        // =====================================
        // 10. All 31 writable registers
        // =====================================

        $display("\n--- ALL REGISTER ADDRESS TEST ---");

        for (i = 1; i < 32; i = i + 1) begin

            write_register(i, 32'hA5000000 | i);

        end

        for (i = 1; i < 32; i = i + 1) begin

            expected = 32'hA5000000 | i;

            check_read(i, i, expected, expected,
                       "Full register address walk");

        end

        // =====================================
        // 11. Asynchronous reset during operation
        // =====================================

        // Assert reset away from the rising clock edge.
        @(negedge clk);
        #2 rst = 0;
        #1;

        check_read(1, 31, 0, 0,
                   "Asynchronous reset clears registers");

        rst = 1;

        // Reset must not leave old data behind.
        check_read(5, 10, 0, 0,
                   "Registers remain zero after reset");

        // =====================================
        // 12. x0 after reset and attempted write
        // =====================================

        write_register(0, 32'hDEADBEEF);

        check_read(0, 0, 0, 0,
                   "x0 remains zero after reset");

        // =====================================
        // Final summary
        // =====================================

        $display("\n======================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("======================================");

        if (failed == 0)
            $display("ALL REGISTER FILE TESTS PASSED!");
        else
            $display("REGISTER FILE TESTS FAILED!");

        $finish;

    end

endmodule
