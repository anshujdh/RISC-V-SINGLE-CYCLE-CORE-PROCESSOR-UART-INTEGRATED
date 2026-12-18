`timescale 1ns/1ps

module tb_UART_MMIO;
    localparam integer CLK_PERIOD = 10;
    localparam integer BIT_CYCLES = 5209;
    localparam integer BIT_PERIOD = CLK_PERIOD * BIT_CYCLES;

    reg clk = 1'b0;
    reg reset_n = 1'b0;
    reg [31:0] addr = 32'h00001008;
    reg read_en = 1'b0;
    reg write_en = 1'b0;
    reg [31:0] write_data = 32'b0;
    reg uart_rx = 1'b1;
    wire [31:0] read_data;
    wire uart_tx;

    integer errors = 0;
    integer i;
    reg [7:0] received_tx;

    always #(CLK_PERIOD/2) clk = ~clk;

    UART_MMIO dut (
        .clk(clk),
        .reset_n(reset_n),
        .addr(addr),
        .read_en(read_en),
        .write_en(write_en),
        .write_data(write_data),
        .read_data(read_data),
        .uart_rx(uart_rx),
        .uart_tx(uart_tx)
    );

    task check;
        input condition;
        input [8*100-1:0] message;
        begin
            if (condition) $display("PASS: %0s", message);
            else begin
                $display("FAIL: %0s", message);
                errors = errors + 1;
            end
        end
    endtask

    task write_txdata;
        input [7:0] value;
        begin
            @(negedge clk);
            addr = 32'h00001000;
            write_data = {24'b0, value};
            write_en = 1'b1;
            @(negedge clk);
            write_en = 1'b0;
        end
    endtask

    task send_rx_byte;
        input [7:0] value;
        integer b;
        begin
            // UART 8-N-1: start, eight LSB-first data bits, stop.
            uart_rx = 1'b0;
            #(BIT_PERIOD);
            for (b = 0; b < 8; b = b + 1) begin
                uart_rx = value[b];
                #(BIT_PERIOD);
            end
            uart_rx = 1'b1;
            #(BIT_PERIOD);
        end
    endtask

    initial begin
        $dumpfile("UART_MMIO.vcd");
        $dumpvars(0, tb_UART_MMIO);

        repeat (5) @(negedge clk);
        reset_n = 1'b1;
        repeat (5) @(negedge clk);

        // STATUS bit 0 must indicate transmitter idle/ready.
        addr = 32'h00001008;
        #1;
        check(read_data[0] === 1'b1, "TX ready after reset");
        check(read_data[1] === 1'b0, "RX empty after reset");

        // Write ASCII 'A' (0x41) and verify the transmitted 8-N-1 frame.
        write_txdata(8'h41);
        @(posedge clk);
#1;
        check(uart_tx === 1'b0, "TX start bit begins after TXDATA write");
        check(dut.tx_busy === 1'b1, "TX busy asserted during transmission");

        // Sample in the middle of each data bit.
        #(BIT_PERIOD + BIT_PERIOD/2);
        for (i = 0; i < 8; i = i + 1) begin
            received_tx[i] = uart_tx;
            #(BIT_PERIOD);
        end
        check(received_tx === 8'h41, "TX serial data matches 0x41");
        check(uart_tx === 1'b1, "TX stop bit is high");

        wait (dut.tx_busy === 1'b0);
        addr = 32'h00001008;
        #1;
        check(read_data[0] === 1'b1, "TX ready after transmission completes");

        // Send external byte 'B' (0x42) into RX.
        send_rx_byte(8'h42);
        wait (dut.rx_ready === 1'b1);
        addr = 32'h00001008;
        #1;
        check(read_data[1] === 1'b1, "RX available after receiving a byte");

        // RXDATA returns the byte while read_en is asserted.
        @(negedge clk);
        addr = 32'h00001004;
        read_en = 1'b1;
        #1;
        check(read_data[7:0] === 8'h42, "RXDATA returns received byte 0x42");
        @(negedge clk);
        read_en = 1'b0;
        addr = 32'h00001008;
        #1;
        check(read_data[1] === 1'b0, "Reading RXDATA clears RX available");

        $display("----------------------------------------");
        $display("UART MMIO TEST: PASSED=%0d FAILED=%0d", 10-errors, errors);
        if (errors == 0) $display("RESULT: ALL UART MMIO CHECKS PASSED");
        else $display("RESULT: UART MMIO TEST FAILED");
        $finish;
    end

    initial begin
        #(BIT_PERIOD * 25);
        $display("FAIL: Testbench timeout");
        $finish;
    end
endmodule
