
`timescale 1ns/1ps

module tb_Memory_Boundary;

    reg clk, rst, WE;
    reg [31:0] A, WD;
    reg [2:0] funct3;
    wire [31:0] RD;

    integer passed = 0;
    integer failed = 0;

    Data_Memory dut(
        .clk(clk),
        .rst(rst),
        .WE(WE),
        .A(A),
        .WD(WD),
        .funct3(funct3),
        .RD(RD)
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
        rst = 1;
        WE = 0;
        A = 0;
        WD = 0;
        funct3 = 3'b010;

        // Initialize two boundary words
        dut.Data_mem[0] = 32'h12345678;
        dut.Data_mem[1023] = 32'hAABBCCDD;

        #2;

        $display("\n===== MEMORY BOUNDARY TESTS =====");

        // Lowest valid address
        A = 32'h00000000;
        #2;
        check(RD == 32'h12345678, "Read at address 0x000");

        // Highest valid word address
        A = 32'h00000FFC;
        #2;
        check(RD == 32'hAABBCCDD, "Read at address 0xFFC");

        // Highest valid byte address
        A = 32'h00000FFF;
        funct3 = 3'b000;
        #2;
        check(RD == 32'hFFFFFFAA, "Byte read at address 0xFFF");

        // First invalid address
        A = 32'h00001000;
        funct3 = 3'b010;
        #2;
        check(RD == 0, "Read outside memory range");

        // Higher invalid address
        A = 32'h12345000;
        #2;
        check(RD == 0, "Read at distant invalid address");

        // Attempt invalid word write
        A = 32'h00001000;
        WD = 32'hDEADBEEF;
        WE = 1;
        funct3 = 3'b010;

        @(posedge clk);
        #1;

        check(dut.Data_mem[0] == 32'h12345678,
              "Out-of-range write did not alias address zero");

        // Attempt invalid byte write
        A = 32'h00001003;
        WD = 32'h000000FF;
        funct3 = 3'b000;

        @(posedge clk);
        #1;

        check(dut.Data_mem[0] == 32'h12345678,
              "Out-of-range byte write blocked");

        // Valid final word write
        A = 32'h00000FFC;
        WD = 32'hCAFEBABE;
        funct3 = 3'b010;

        @(posedge clk);
        #1;

        check(dut.Data_mem[1023] == 32'hCAFEBABE,
              "Valid final word write accepted");

        // Out-of-range address validity
        A = 32'h00001000;
        #1;
        check(dut.address_valid == 0,
              "Address validity detects out-of-range");

        $display("\n================================");
        $display("MEMORY BOUNDARY TEST SUMMARY");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("================================");

        $finish;
    end

endmodule
