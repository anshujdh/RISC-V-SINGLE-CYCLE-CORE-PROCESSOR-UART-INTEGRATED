`timescale 1ns/1ps
module tb_CSR;
    reg clk=0, rst=0;
    always #5 clk=~clk;
    reg [11:0] csr_addr;
    reg [2:0] csr_funct3;
    reg [31:0] csr_wdata;
    wire [31:0] csr_rdata;
    wire csr_valid;
    reg trap_enter, mret, ext_irq;
    reg [31:0] trap_pc, trap_cause, trap_tval;
    wire ext_irq_pending, ext_irq_enabled;
    wire [31:0] mtvec_value, mepc_value, mcause_value, mtval_value;
    integer passed=0, failed=0;

    CSR dut (
            .clk(clk),
            .rst(rst),
            .csr_addr(csr_addr),
            .csr_funct3(csr_funct3),
            .csr_wdata(csr_wdata),
            .csr_rdata(csr_rdata),
            .csr_valid(csr_valid),
            .trap_enter(trap_enter),
            .trap_pc(trap_pc),
            .trap_cause(trap_cause),
            .trap_tval(trap_tval),
            .mret(mret),
            .ext_irq(ext_irq),
            .ext_irq_pending(ext_irq_pending),
            .ext_irq_enabled(ext_irq_enabled),
            .mtvec_value(mtvec_value),
            .mepc_value(mepc_value),
            .mcause_value(mcause_value),
            .mtval_value(mtval_value)
        );


    task check(input [255:0] name, input condition);
    begin
        if (condition) begin $display("PASS: %0s", name); passed=passed+1; end
        else begin $display("FAIL: %0s", name); failed=failed+1; end
    end
    endtask

    task write_csr(input [11:0] addr, input [2:0] f3, input [31:0] data);
    begin
        @(negedge clk); csr_addr=addr; csr_funct3=f3; csr_wdata=data;
        @(posedge clk); #1;
    end
    endtask

    initial begin
        csr_addr=0; csr_funct3=0; csr_wdata=0;
        trap_enter=0; mret=0; ext_irq=0;
        trap_pc=0; trap_cause=0; trap_tval=0;
        repeat(2) @(posedge clk); #1; rst=1;

        write_csr(12'h305,3'b001,32'h00000101);
        check("mtvec direct mode alignment", mtvec_value==32'h00000100);

        write_csr(12'h340,3'b001,32'h12345678);
        csr_addr=12'h340; #1;
        check("MSCRATCH write/read", csr_rdata==32'h12345678);

        write_csr(12'h340,3'b010,32'h0000000F);
        csr_addr=12'h340; #1;
        check("CSRRS sets selected bits", csr_rdata==32'h1234567F);

        write_csr(12'h340,3'b011,32'h0000000F);
        csr_addr=12'h340; #1;
        check("CSRRC clears selected bits", csr_rdata==32'h12345670);

        csr_addr=12'h777; #1;
        check("Unsupported CSR address rejected", !csr_valid);

        write_csr(12'h304,3'b001,32'h00000800);
        write_csr(12'h300,3'b001,32'h00000008);
        ext_irq=1; #1;
        check("External interrupt pending", ext_irq_pending);
        check("External interrupt enabled", ext_irq_enabled);

        @(negedge clk);
        trap_enter=1; trap_pc=32'h00000023;
        trap_cause=32'h8000000B; trap_tval=0;
        @(posedge clk); #1; trap_enter=0;
        check("Trap saves aligned PC", mepc_value==32'h00000020);
        check("Trap saves interrupt cause", mcause_value==32'h8000000B);
        check("Trap disables global interrupts", !ext_irq_enabled);

        @(negedge clk); mret=1;
        @(posedge clk); #1; mret=0;
        check("MRET restores global interrupt enable", ext_irq_enabled);

        $display("--------------------------------");
        $display("PASSED: %0d",passed);
        $display("FAILED: %0d",failed);
        $finish;
    end
endmodule
