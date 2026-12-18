`timescale 1ns/1ps

module tb_Trap_Controller;

    reg clk, rst;
    reg [31:0] current_pc, instruction, badaddr;
    reg ecall, ebreak, illegal_instr;
    reg instr_misaligned, instr_access_fault;
    reg load_misaligned, load_access_fault;
    reg store_misaligned, store_access_fault;
    reg ext_irq_enabled, mret;
    reg [31:0] mtvec_value, mepc_value;

    wire trap_enter;
    wire [31:0] trap_pc, trap_cause, trap_tval;
    wire redirect_en;
    wire [31:0] redirect_pc;
    wire mret_out;

    integer passed = 0;
    integer failed = 0;

    Trap_Controller dut (
        .clk(clk), .rst(rst),
        .current_pc(current_pc), .instruction(instruction),
        .ecall(ecall), .ebreak(ebreak), .illegal_instr(illegal_instr),
        .instr_misaligned(instr_misaligned),
        .instr_access_fault(instr_access_fault),
        .load_misaligned(load_misaligned),
        .load_access_fault(load_access_fault),
        .store_misaligned(store_misaligned),
        .store_access_fault(store_access_fault),
        .badaddr(badaddr),
        .ext_irq_enabled(ext_irq_enabled), .mret(mret),
        .mtvec_value(mtvec_value), .mepc_value(mepc_value),
        .trap_enter(trap_enter), .trap_pc(trap_pc),
        .trap_cause(trap_cause), .trap_tval(trap_tval),
        .redirect_en(redirect_en), .redirect_pc(redirect_pc),
        .mret_out(mret_out)
    );

    task check;
        input condition;
        input [8*80-1:0] test_name;
        begin
            if (condition) begin
                $display("PASS: %0s", test_name);
                passed = passed + 1;
            end else begin
                $display("FAIL: %0s", test_name);
                failed = failed + 1;
            end
        end
    endtask

    initial begin
        clk = 0; rst = 0;
        current_pc = 32'h00000104;
        instruction = 32'h00000073;
        badaddr = 32'h00002003;
        ecall = 0; ebreak = 0; illegal_instr = 0;
        instr_misaligned = 0; instr_access_fault = 0;
        load_misaligned = 0; load_access_fault = 0;
        store_misaligned = 0; store_access_fault = 0;
        ext_irq_enabled = 0; mret = 0;
        mtvec_value = 32'h00000123;
        mepc_value = 32'h00000207;
        #5 rst = 1;

        // ECALL from M-mode.
        ecall = 1; #1;
        check(trap_enter && trap_cause == 32'd11 &&
              trap_tval == 0 && trap_pc == current_pc,
              "ECALL cause and saved PC");
        check(redirect_en && redirect_pc == 32'h00000120,
              "Trap redirects to aligned mtvec");
        ecall = 0; #1;

        // EBREAK.
        ebreak = 1; #1;
        check(trap_enter && trap_cause == 32'd3 && trap_tval == 0,
              "EBREAK cause");
        ebreak = 0; #1;

        // Illegal instruction reports the instruction bits in mtval.
        illegal_instr = 1; instruction = 32'hFFFFFFFF; #1;
        check(trap_enter && trap_cause == 32'd2 &&
              trap_tval == 32'hFFFFFFFF, "Illegal instruction cause and mtval");
        illegal_instr = 0; #1;

        // Load/store address misalignment.
        load_misaligned = 1; #1;
        check(trap_enter && trap_cause == 32'd4 &&
              trap_tval == badaddr, "Load address misaligned");
        load_misaligned = 0; store_misaligned = 1; #1;
        check(trap_enter && trap_cause == 32'd6 &&
              trap_tval == badaddr, "Store address misaligned");
        store_misaligned = 0; #1;

        // Instruction address misalignment and access fault.
        instr_misaligned = 1; #1;
        check(trap_enter && trap_cause == 32'd0 &&
              trap_tval == current_pc, "Instruction address misaligned");
        instr_misaligned = 0; instr_access_fault = 1; #1;
        check(trap_enter && trap_cause == 32'd1,
              "Instruction access fault");
        instr_access_fault = 0; #1;

        // Load/store access faults.
        load_access_fault = 1; #1;
        check(trap_enter && trap_cause == 32'd5 &&
              trap_tval == badaddr, "Load access fault");
        load_access_fault = 0; store_access_fault = 1; #1;
        check(trap_enter && trap_cause == 32'd7 &&
              trap_tval == badaddr, "Store access fault");
        store_access_fault = 0; #1;

        // Synchronous exception takes priority over external interrupt.
        ecall = 1; ext_irq_enabled = 1; #1;
        check(trap_enter && trap_cause == 32'd11,
              "Synchronous exception priority over interrupt");
        ecall = 0; #1;
        check(trap_enter && trap_cause == 32'h8000000B,
              "Machine external interrupt cause");
        check(redirect_en && redirect_pc == 32'h00000120,
              "Interrupt redirects to mtvec");
        ext_irq_enabled = 0; #1;

        // MRET redirects to aligned mepc and asserts mret_out.
        mret = 1; #1;
        check(!trap_enter && redirect_en && mret_out &&
              redirect_pc == 32'h00000204, "MRET redirects to aligned mepc");
        mret = 0; #1;
        check(!trap_enter && !redirect_en && !mret_out,
              "No trap or redirect when idle");

        $display("--------------------------------");
        $display("PASSED: %0d", passed);
        $display("FAILED: %0d", failed);
        $finish;
    end

endmodule
