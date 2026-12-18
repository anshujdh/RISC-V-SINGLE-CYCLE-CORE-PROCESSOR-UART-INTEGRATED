
`timescale 1ns/1ps

module tb_ANDI;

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

        // ANDI x5, x1, 10
        dut.instructionMem.Mem[0] = 32'h00A0F293;

        #12;

        // Initialize x1 after reset
        dut.register_file.reg_file[1] = 32'd15;

        rst = 1;

        @(posedge clk);
        #1;

        $display("\n====== ANDI TEST ======");
        $display("x1 = %0d", dut.register_file.reg_file[1]);
        $display("x5 = %0d", dut.register_file.reg_file[5]);

        if (dut.register_file.reg_file[5] === 32'd10)
            $display("PASS: ANDI");
        else
            $display("FAIL: ANDI");

        $display("=======================");
        $finish;
    end

endmodule
