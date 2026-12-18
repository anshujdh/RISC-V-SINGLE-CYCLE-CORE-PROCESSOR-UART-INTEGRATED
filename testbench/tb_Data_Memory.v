
`timescale 1ns/1ps

module tb_Data_Memory;

    reg clk, rst, WE;
    reg [31:0] A, WD;
    reg [2:0] funct3;
    wire [31:0] RD;

    integer passed = 0;
    integer failed = 0;

    Data_Memory dut (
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
        input [31:0] expected;
        input [200*8:1] label;
        begin
            #1;
            if (RD === expected) begin
                $display("PASS: %0s | RD=%08h", label, RD);
                passed = passed + 1;
            end
            else begin
                $display("FAIL: %0s | Expected=%08h Got=%08h",
                         label, expected, RD);
                failed = failed + 1;
            end
        end
    endtask

    task write_mem;
        input [31:0] addr;
        input [31:0] data;
        input [2:0] size;
        begin
            @(negedge clk);
            A = addr;
            WD = data;
            funct3 = size;
            WE = 1;
            @(posedge clk);
            #1;
            WE = 0;
        end
    endtask

    task read_mem;
        input [31:0] addr;
        input [2:0] size;
        input [31:0] expected;
        input [200*8:1] label;
        begin
            A = addr;
            funct3 = size;
            check(expected, label);
        end
    endtask

    initial begin
        clk = 0;
        rst = 0;
        WE = 0;
        A = 0;
        WD = 0;
        funct3 = 0;

        $dumpfile("Data_Memory.vcd");
        $dumpvars(0, tb_Data_Memory);

        $display("\n====== DATA MEMORY EDGE TESTS ======");

        // Enable memory
        #12;
        rst = 1;

        // Initialize test words
        write_mem(32'h00000000, 32'h80FF7F01, 3'b010);
        write_mem(32'h00000004, 32'h12345678, 3'b010);
        write_mem(32'h00000008, 32'hAABBCCDD, 3'b010);

        // ---------------------------------
        // BASIC LOAD TESTS
        // ---------------------------------

        read_mem(0, 3'b010, 32'h80FF7F01, "LW word 0");
        read_mem(4, 3'b010, 32'h12345678, "LW word 1");
        read_mem(8, 3'b010, 32'hAABBCCDD, "LW word 2");

        // LB: all four byte positions
        read_mem(0, 3'b000, 32'h00000001, "LB byte 0");
        read_mem(1, 3'b000, 32'h0000007F, "LB byte 1");
        read_mem(2, 3'b000, 32'hFFFFFFFF, "LB byte 2 negative");
        read_mem(3, 3'b000, 32'hFFFFFF80, "LB byte 3 negative");

        // LBU: all four byte positions
        read_mem(0, 3'b100, 32'h00000001, "LBU byte 0");
        read_mem(1, 3'b100, 32'h0000007F, "LBU byte 1");
        read_mem(2, 3'b100, 32'h000000FF, "LBU byte 2");
        read_mem(3, 3'b100, 32'h00000080, "LBU byte 3");

        // LH and LHU
        read_mem(0, 3'b001, 32'h00007F01, "LH lower half");
        read_mem(2, 3'b001, 32'hFFFF80FF, "LH upper half negative");
        read_mem(0, 3'b101, 32'h00007F01, "LHU lower half");
        read_mem(2, 3'b101, 32'h000080FF, "LHU upper half");

        // Positive sign-extension boundaries
        write_mem(32'h0000000C, 32'h00007F80, 3'b010);
        read_mem(12, 3'b000, 32'hFFFFFF80, "LB negative 0x80");
        read_mem(13, 3'b000, 32'h0000007F, "LB positive 0x7F");
        read_mem(12, 3'b001, 32'h00007F80, "LH positive boundary");

        write_mem(32'h00000010, 32'h00008000, 3'b010);
        read_mem(16, 3'b001, 32'hFFFF8000, "LH negative 0x8000");
        read_mem(16, 3'b101, 32'h00008000, "LHU 0x8000");

        // ---------------------------------
        // BYTE STORE TESTS
        // ---------------------------------

        write_mem(0, 32'h000000AA, 3'b000);
        read_mem(0, 3'b010, 32'h80FF7FAA, "SB byte 0");
        write_mem(1, 32'h000000BB, 3'b000);
        read_mem(0, 3'b010, 32'h80FFBBAA, "SB byte 1");
        write_mem(2, 32'h000000CC, 3'b000);
        read_mem(0, 3'b010, 32'h80CCBBAA, "SB byte 2");
        write_mem(3, 32'h000000DD, 3'b000);
        read_mem(0, 3'b010, 32'hDDCCBBAA, "SB byte 3");

        // SB only uses WD[7:0]
        write_mem(0, 32'h123456EF, 3'b000);
        read_mem(0, 3'b010, 32'hDDCCBBEF, "SB ignores upper WD bits");

        // ---------------------------------
        // HALFWORD STORE TESTS
        // ---------------------------------

        write_mem(0, 32'h00001234, 3'b010);
        write_mem(0, 32'h0000ABCD, 3'b001);
        read_mem(0, 3'b010, 32'h0000ABCD, "SH lower half");

        write_mem(2, 32'h00005678, 3'b001);
        read_mem(0, 3'b010, 32'h5678ABCD, "SH upper half");

        // SH only uses WD[15:0]
        write_mem(0, 32'hFFFF1357, 3'b001);
        read_mem(0, 3'b010, 32'h56781357, "SH ignores upper WD bits");

        // ---------------------------------
        // WORD STORE TESTS
        // ---------------------------------

        write_mem(0, 32'hDEADBEEF, 3'b010);
        read_mem(0, 3'b010, 32'hDEADBEEF, "SW complete word");

        write_mem(0, 32'h00000000, 3'b010);
        read_mem(0, 3'b010, 32'h00000000, "SW all zero");

        write_mem(0, 32'hFFFFFFFF, 3'b010);
        read_mem(0, 3'b010, 32'hFFFFFFFF, "SW all ones");

        // ---------------------------------
        // WRITE ENABLE TESTS
        // ---------------------------------

        write_mem(4, 32'hCAFEBABE, 3'b010);
        @(negedge clk);
        A = 4;
        WD = 32'h11111111;
        funct3 = 3'b010;
        WE = 0;
        @(posedge clk);
        #1;
        WE = 0;
        read_mem(4, 3'b010, 32'hCAFEBABE, "WE=0 prevents write");

        // Unsupported write funct3 must not modify memory
        @(negedge clk);
        A = 4;
        WD = 32'hAAAAAAAA;
        funct3 = 3'b011;
        WE = 1;
        @(posedge clk);
        #1;
        WE = 0;
        read_mem(4, 3'b010, 32'hCAFEBABE, "Invalid store funct3");

        // ---------------------------------
        // RESET TESTS
        // ---------------------------------

        rst = 0;
        WE = 0;
        read_mem(4, 3'b010, 32'h00000000, "Reset masks LW");
        read_mem(4, 3'b000, 32'h00000000, "Reset masks LB");
        read_mem(4, 3'b100, 32'h00000000, "Reset masks LBU");

        // Attempt write while reset is active
        @(negedge clk);
        A = 4;
        WD = 32'h11111111;
        funct3 = 3'b010;
        WE = 1;
        @(posedge clk);
        #1;
        WE = 0;

        // Reset release must restore old data
        @(negedge clk);
        rst = 1;
        read_mem(4, 3'b010, 32'hCAFEBABE, "Reset preserves stored data");

        // ---------------------------------
        // ADDRESSING AND ALIASING
        // ---------------------------------

        write_mem(32'h00000014, 32'h12345678, 3'b010);

        // Low two address bits are ignored for word index
        read_mem(32'h00000015, 3'b010, 32'h12345678, "Unaligned LW alias");
        read_mem(32'h00000016, 3'b010, 32'h12345678, "Address offset 2 alias");
        read_mem(32'h00000017, 3'b010, 32'h12345678, "Address offset 3 alias");

        // Upper address bits are ignored
        read_mem(32'h00001014, 3'b010, 32'h00000000, "4 KiB alias");
        read_mem(32'h12345014, 3'b010, 32'h00000000, "High address alias");

        // Unaligned halfword: implementation selects by A[1]
        read_mem(32'h00000015, 3'b001, 32'h00005678, "Unaligned LH lower lane");
        read_mem(32'h00000017, 3'b001, 32'h00001234, "Unaligned LH upper lane");

        // ---------------------------------
        // MEMORY BOUNDARY
        // ---------------------------------

        write_mem(32'h00000FFC, 32'hFEDCBA98, 3'b010);
        read_mem(32'h00000FFC, 3'b010, 32'hFEDCBA98, "Last memory word");

        // Address wraps due to A[11:2] indexing
        read_mem(32'h00001000, 3'b010, 32'h00000000,
         "Address 4 KiB wraps to word 0");

        // ---------------------------------
        // BACK-TO-BACK WRITES
        // ---------------------------------

        write_mem(32'h00000020, 32'h11111111, 3'b010);
        write_mem(32'h00000024, 32'h22222222, 3'b010);
        write_mem(32'h00000028, 32'h33333333, 3'b010);

        read_mem(32'h00000020, 3'b010, 32'h11111111, "Back-to-back write 1");
        read_mem(32'h00000024, 3'b010, 32'h22222222, "Back-to-back write 2");
        read_mem(32'h00000028, 3'b010, 32'h33333333, "Back-to-back write 3");

        // ---------------------------------
        // INVALID LOAD FUNCT3
        // ---------------------------------

        read_mem(0, 3'b011, 32'h00000000, "Invalid load funct3 011");
        read_mem(0, 3'b110, 32'h00000000, "Invalid load funct3 110");
        read_mem(0, 3'b111, 32'h00000000, "Invalid load funct3 111");

        $display("\n====================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("====================================");

        if (failed == 0)
            $display("ALL DATA MEMORY TESTS PASSED!");

        $finish;
    end

endmodule
