`timescale 1ns/1ps

module tb_Interrupt_Integration;
    reg clk;
    reg rst;
    reg ext_irq;

    integer passed;
    integer failed;
    reg [31:0] expected_mepc;
    reg [31:0] resume_pc;
    integer timeout_count;

    Single_Cycle_top dut (
        .clk(clk),
        .rst(rst),
        .ext_irq(ext_irq)
    );

    always #5 clk = ~clk;

    task check;
        input condition;
        input [8*100:1] test_name;
        begin
            if (condition === 1'b1) begin
                $display("PASS: %0s", test_name);
                passed = passed + 1;
            end else begin
                $display("FAIL: %0s", test_name);
                failed = failed + 1;
            end
        end
    endtask

    initial begin
        clk = 1'b0;
        rst = 1'b0;
        ext_irq = 1'b0;
        passed = 0;
        failed = 0;
        expected_mepc = 32'hxxxxxxxx;
        resume_pc = 32'hxxxxxxxx;
        timeout_count = 0;

        $dumpfile("Interrupt_Integration.vcd");
        $dumpvars(0, tb_Interrupt_Integration);

        // Main program: configure machine external interrupts.
        dut.instructionMem.Mem[0] = 32'h10000093; // ADDI x1,x0,0x100
        dut.instructionMem.Mem[1] = 32'h30509073; // CSRRW x0,mtvec,x1
        dut.instructionMem.Mem[2] = 32'h80000093; // ADDI x1,x0,0x800 (MEIE)
        dut.instructionMem.Mem[3] = 32'h30409073; // CSRRW x0,mie,x1
        dut.instructionMem.Mem[4] = 32'h00800093; // ADDI x1,x0,8 (MIE)
        dut.instructionMem.Mem[5] = 32'h30009073; // CSRRW x0,mstatus,x1
        dut.instructionMem.Mem[6] = 32'h02A00293; // ADDI x5,x0,42
        dut.instructionMem.Mem[7] = 32'h06300313; // ADDI x6,x0,99
        dut.instructionMem.Mem[8] = 32'h00700393; // ADDI x7,x0,7
        dut.instructionMem.Mem[9] = 32'h0000006F; // JAL x0,0 (park)

        // Machine external interrupt handler at mtvec = 0x100.
        dut.instructionMem.Mem[64] = 32'h30200073; // MRET

        repeat (2) @(posedge clk);
        #1 rst = 1'b1;

        // Wait until the first post-enable instruction is at the PC.
        timeout_count = 0;
        while (dut.pc_top !== 32'h00000018 && timeout_count < 30) begin
            @(negedge clk);
            timeout_count = timeout_count + 1;
        end
        check(dut.pc_top == 32'h00000018, "CPU reached instruction after interrupt enable");
        check(dut.mtvec_value == 32'h00000100, "mtvec configured to handler address");
        check(dut.ext_irq_enabled == 1'b0, "Interrupt is not enabled before external request");

        // Assert the asynchronous pin; the DUT synchronizes it internally.
        ext_irq = 1'b1;

        // Observe the actual trap decision and the PC selected for saving.
        timeout_count = 0;
        while (dut.trap_enter !== 1'b1 && timeout_count < 20) begin
            @(negedge clk);
            timeout_count = timeout_count + 1;
        end
        check(dut.trap_enter == 1'b1, "Synchronized external IRQ causes trap request");
        expected_mepc = dut.trap_pc;
        check(expected_mepc == 32'h00000020,
              "Interrupt is taken at the expected instruction boundary");

        @(posedge clk);
        #1;
        check(dut.mepc_value == expected_mepc, "Trap saves interrupted PC in mepc");
        check(dut.mcause_value == 32'h8000000B, "Trap records machine external interrupt cause");
        check(dut.pc_top == 32'h00000100, "PC redirects to mtvec on interrupt entry");
        check(dut.ext_irq_enabled == 1'b0, "Trap entry clears global MIE");

        // Model the peripheral clearing its interrupt request.
        @(negedge clk);
        ext_irq = 1'b0;

        // Wait until the handler reaches MRET.
        timeout_count = 0;
        while (dut.mret_out !== 1'b1 && timeout_count < 20) begin
            @(negedge clk);
            timeout_count = timeout_count + 1;
        end
        check(dut.mret_out == 1'b1, "Handler executes MRET");
        resume_pc = dut.mepc_value;

        @(posedge clk);
        #1;
        check(dut.pc_top == resume_pc, "MRET redirects PC to saved mepc");
        check(dut.ext_irq_enabled == 1'b1, "MRET restores global MIE");

        // The instruction at the interrupted PC must now execute.
        timeout_count = 0;
        while (dut.register_file.reg_file[7] !== 32'd7 && timeout_count < 20) begin
            @(negedge clk);
            timeout_count = timeout_count + 1;
        end
        check(dut.register_file.reg_file[5] == 32'd42,
              "Program instruction before interrupted boundary completed");
        check(dut.register_file.reg_file[6] == 32'd99,
              "Program instruction before interrupted boundary completed");
        check(dut.register_file.reg_file[7] == 32'd7,
              "Instruction at saved mepc executes after MRET");

        // The request is low, so the CPU must not immediately re-enter the ISR.
        repeat (3) @(posedge clk);
        #1;
        check(dut.pc_top != 32'h00000100,
              "CPU does not immediately re-enter handler after request clears");

        $display("----------------------------------------");
        $display("Interrupt integration: PASSED=%0d FAILED=%0d", passed, failed);
        if (failed == 0) $display("RESULT: ALL INTERRUPT INTEGRATION CHECKS PASSED");
        else $display("RESULT: INTERRUPT INTEGRATION TEST FAILED");
        $finish;
    end

    initial begin
        #2000;
        $display("FAIL: Global timeout");
        $finish;
    end
endmodule
