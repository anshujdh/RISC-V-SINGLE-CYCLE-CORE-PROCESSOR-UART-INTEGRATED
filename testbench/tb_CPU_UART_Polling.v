`timescale 1ns/1ps

module tb_CPU_UART_Polling;
    localparam integer CLK_PERIOD = 10;
    localparam integer TX_BIT_CYCLES = 5209;
    localparam integer RX_BIT_CYCLES = 5209;
    localparam integer BIT_PERIOD = CLK_PERIOD * TX_BIT_CYCLES;

    reg clk = 1'b0;
    reg rst = 1'b0;
    reg ext_irq = 1'b0;
    reg uart_rx = 1'b1;
    wire uart_tx;

    integer errors = 0;
    integer i;
    reg [7:0] tx_capture;

    always #(CLK_PERIOD/2) clk = ~clk;

    Single_Cycle_top dut (
        .clk(clk),
        .rst(rst),
        .ext_irq(ext_irq),
        .uart_rx(uart_rx),
        .uart_tx(uart_tx)
    );

    task check;
        input condition;
        input [8*120-1:0] message;
        begin
            if (condition) $display("PASS: %0s", message);
            else begin
                $display("FAIL: %0s", message);
                errors = errors + 1;
            end
        end
    endtask

    task send_rx_byte;
        input [7:0] value;
        integer b;
        begin
            // UART 8-N-1, LSB first. Keep the line high between frames.
            uart_rx = 1'b0;
            #(RX_BIT_CYCLES * CLK_PERIOD);
            for (b = 0; b < 8; b = b + 1) begin
                uart_rx = value[b];
                #(RX_BIT_CYCLES * CLK_PERIOD);
            end
            uart_rx = 1'b1;
            #(RX_BIT_CYCLES * CLK_PERIOD);
        end
    endtask

    initial begin
        $dumpfile("CPU_UART_Polling.vcd");
        $dumpvars(0, tb_CPU_UART_Polling);

        // Program:
        // 0: LUI  x1, 0x1          ; x1 = UART base 0x1000
        // 1: LW   x2, 8(x1)        ; read STATUS
        // 2: ANDI x3, x2, 1        ; test TX ready
        // 3: BEQ  x3, x0, -8       ; poll until TX ready
        // 4: ADDI x4, x0, 0x41     ; ASCII 'A'
        // 5: SW   x4, 0(x1)        ; write TXDATA
        // 6: LW   x2, 8(x1)        ; read STATUS
        // 7: ANDI x3, x2, 2        ; test RX available
        // 8: BEQ  x3, x0, -8       ; poll until RX available
        // 9: LW   x5, 4(x1)        ; read RXDATA (also clears RX ready)
        //10: JAL  x0, 0           ; stop here
        dut.instructionMem.Mem[0]  = 32'h000010B7;
        dut.instructionMem.Mem[1]  = 32'h0080A103;
        dut.instructionMem.Mem[2]  = 32'h00117193;
        dut.instructionMem.Mem[3]  = 32'hFE018CE3;
        dut.instructionMem.Mem[4]  = 32'h04100213;
        dut.instructionMem.Mem[5]  = 32'h0040A023;
        dut.instructionMem.Mem[6]  = 32'h0080A103;
        dut.instructionMem.Mem[7]  = 32'h00217193;
        dut.instructionMem.Mem[8]  = 32'hFE018CE3;
        dut.instructionMem.Mem[9]  = 32'h0040A283;
        dut.instructionMem.Mem[10] = 32'h0000006F;

        // Apply active-low reset, then begin execution.
        repeat (5) @(negedge clk);
        rst = 1'b1;

        // Wait for the CPU to launch TXDATA='A'.
        fork
            begin
                @(negedge uart_tx);
                check(dut.uart_peripheral.tx_busy === 1'b1,
                      "CPU store to TXDATA starts UART transmission");
                // Sample the eight data bits at their centers.
                #(BIT_PERIOD + BIT_PERIOD/2);
                for (i = 0; i < 8; i = i + 1) begin
                    tx_capture[i] = uart_tx;
                    #(BIT_PERIOD);
                end
                check(tx_capture === 8'h41,
                      "CPU-written TXDATA appears as serial byte 0x41");
                check(uart_tx === 1'b1, "UART TX stop bit is high");
            end
            begin
                #(BIT_PERIOD * 15);
                $display("FAIL: timeout waiting for CPU UART TX");
                errors = errors + 1;
            end
        join_any
        disable fork;

        // CPU should now be polling RX STATUS. Send byte 'B'.
        wait (dut.pc_top == 32'd24 || dut.pc_top == 32'd28 || dut.pc_top == 32'd32);
        wait (dut.uart_peripheral.tx_busy === 1'b0);
        send_rx_byte(8'h42);

        // Wait for the CPU's LW RXDATA to commit into x5.
        fork
            begin
                wait (dut.register_file.reg_file[5] === 32'h00000042);
                check(1'b1, "CPU polls RX STATUS and reads RXDATA=0x42");
                #1;
                check(dut.uart_peripheral.rx_ready === 1'b0,
                      "CPU RXDATA read clears RX available status");
            end
            begin
                #(BIT_PERIOD * 15);
                $display("FAIL: timeout waiting for CPU RXDATA read");
                errors = errors + 1;
            end
        join_any
        disable fork;

        $display("----------------------------------------");
        $display("CPU UART POLLING TEST: FAILED=%0d", errors);
        if (errors == 0) $display("RESULT: CPU UART POLLING PASSED");
        else $display("RESULT: CPU UART POLLING FAILED");
        $finish;
    end
endmodule
