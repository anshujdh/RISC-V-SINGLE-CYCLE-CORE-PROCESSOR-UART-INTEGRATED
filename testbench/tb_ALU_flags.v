`timescale 1ns/1ps

module tb_ALU_flags;

reg [31:0] A, B;
    reg [3:0] ALUControl;

wire [31:0] Result;
    wire Z, N, V, C;

integer passed = 0;
    integer failed = 0;

alu dut (
        .A(A),
        .B(B),
        .ALUControl(ALUControl),
        .Result(Result),
        .Z(Z),
        .N(N),
        .V(V),
        .C(C)
    );

task check_flags;
        input [31:0] a, b;
        input [3:0] control;
        input expected_Z, expected_N, expected_V, expected_C;
        input [8*55:1] test_name;

begin
            A = a;
            B = b;
            ALUControl = control;
            #2;

if ({Z,N,V,C} === {expected_Z,expected_N,expected_V,expected_C}) begin
passed = passed + 1;
$display("PASS: %0s | Z=%b N=%b V=%b C=%b",
test_name, Z,N,V,C);
end
else begin
failed = failed + 1;
$display("FAIL: %0s", test_name);
$display("Expected: Z=%b N=%b V=%b C=%b",
expected_Z,expected_N,expected_V,expected_C);
$display("Actual:   Z=%b N=%b V=%b C=%b",
Z,N,V,C);
end
end
endtask

    initial begin

$dumpfile("ALU_flags.vcd");
        $dumpvars(0, tb_ALU_flags);

        $display("\n====== ALU FLAG EDGE TESTS ======");

// ADD
        check_flags(5,3,4'b0000, 0,0,0,0,
                    "Normal ADD");

check_flags(0,0,4'b0000, 1,0,0,0,
                    "ADD zero");

check_flags(32'hFFFFFFFF,1,4'b0000, 1,0,0,1,
                    "ADD carry and zero");

check_flags(32'h7FFFFFFF,1,4'b0000, 0,1,1,0,
                    "ADD positive signed overflow");

check_flags(32'h80000000,32'h80000000,
                    4'b0000, 1,0,1,1,
                    "ADD negative signed overflow");

check_flags(32'hFFFFFFFF,32'hFFFFFFFF,
                    4'b0000, 0,1,0,1,
                    "ADD maximum operands");

// SUB
        check_flags(5,5,4'b0001, 1,0,0,1,
                    "SUB zero");

check_flags(0,1,4'b0001, 0,1,0,0,
                    "SUB borrow");

check_flags(32'h80000000,1,4'b0001, 0,0,1,1,
                    "SUB signed overflow");

check_flags(32'h7FFFFFFF,32'hFFFFFFFF,
                    4'b0001, 0,1,1,0,
                    "SUB positive minus negative");

check_flags(32'hFFFFFFFF,32'hFFFFFFFF,
                    4'b0001, 1,0,0,1,
                    "SUB equal maximum operands");

// Logical operations
        check_flags(32'h80000000,32'hFFFFFFFF,
                    4'b0010, 0,1,0,0,
                    "AND negative result");

check_flags(0,0,4'b0011, 1,0,0,0,
                    "OR zero result");

check_flags(32'hAAAAAAAA,32'h55555555,
                    4'b0100, 0,1,0,0,
                    "XOR all ones");

check_flags(32'hFFFFFFFF,32'hFFFFFFFF,
                    4'b0100, 1,0,0,0,
                    "XOR zero result");

// SLT flags: flags reflect subtraction internally
        check_flags(5,8,4'b0101, 0,0,0,0,
                    "SLT true");

check_flags(8,5,4'b0101, 1,0,0,1,
                    "SLT false");

check_flags(32'h80000000,1,4'b0101, 0,0,1,1,
                    "SLT signed overflow true");

// SLTU flags: C and V are disabled
        check_flags(0,32'hFFFFFFFF,4'b0110, 0,0,0,0,
                    "SLTU true");

check_flags(32'hFFFFFFFF,0,4'b0110, 1,0,0,0,
                    "SLTU false");

// Shift operations
        check_flags(1,0,4'b0111, 0,0,0,0,
                    "SLL normal");

check_flags(32'h40000000,1,4'b0111,
                    0,1,0,0,
                    "SLL produces negative result");

check_flags(32'h80000000,1,4'b1000,
                    0,0,0,0,
                    "SRL positive result");

check_flags(32'hFFFFFFFF,1,4'b1000,
                    0,0,0,0,
                    "SRL logical zero fill");

check_flags(32'h80000000,1,4'b1001,
                    0,1,0,0,
                    "SRA negative result");

check_flags(32'h7FFFFFFF,31,4'b1001,
                    1,0,0,0,
                    "SRA shift to zero");

// Invalid control
        check_flags(32'hFFFFFFFF,32'hFFFFFFFF,
                    4'b1010, 1,0,0,0,
                    "Invalid control flags");

$display("\n======================================");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $display("======================================");

if (failed == 0)
            $display("ALL ALU FLAG TESTS PASSED!");
        else
            $display("ALU FLAG TESTS FAILED!");

        $finish;

    end

endmodule