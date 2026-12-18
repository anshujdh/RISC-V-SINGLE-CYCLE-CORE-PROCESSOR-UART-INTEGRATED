
`timescale 1ns/1ps

module tb_ADDI;

    reg clk, rst;

    Single_Cycle_top dut(
        .clk(clk),
        .rst(rst),
    .ext_irq(1'b0)
);

    always #5 clk = ~clk;

    
initial begin
    clk = 0;
    rst = 0;

    // ADDI x5, x1, 10
    dut.instructionMem.Mem[0] = 32'h00A08293;

    // Hold reset
    #12;

    // Initialize x1 AFTER reset
    dut.register_file.reg_file[1] = 32'd15;

    // Release reset
    rst = 1;

    // Execute one instruction
    @(posedge clk);
    #1;

    $display("\n====== ADDI TEST ======");
    $display("x1 = %0d",
             dut.register_file.reg_file[1]);
    $display("x5 = %0d",
             dut.register_file.reg_file[5]);

    if (dut.register_file.reg_file[5] === 32'd25)
        $display("PASS: ADDI");
    else
        $display("FAIL: ADDI");

    $display("=======================");
    $finish;
end

endmodule
