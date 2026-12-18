`timescale 1ns / 1ps

// Minimal polling-based UART peripheral for the RISC-V single-cycle core.
// Address offsets (selected by addr[4:2]):
//   0x00 TXDATA : write [7:0] to start transmission
//   0x04 RXDATA : read [7:0]; reading clears RX ready
//   0x08 STATUS : bit 0 = TX ready, bit 1 = RX data available
//
// CPU reset is active-low. The existing UART transmitter/receiver use
// active-high reset, so reset_n is inverted internally.
module UART_MMIO (
    input  wire        clk,
    input  wire        reset_n,
    input  wire [31:0] addr,
    input  wire        read_en,
    input  wire        write_en,
    input  wire [31:0] write_data,
    output reg  [31:0] read_data,
    input  wire        uart_rx,
    output wire        uart_tx
);

    wire tx_clk_en;
    wire rx_clk_en;
    wire baud_rst;
    wire tx_busy;
    wire tx_done;
    wire rx_ready;
    wire [7:0] rx_data;
    reg uart_rx_meta;
    reg uart_rx_sync;

    // Synchronize the asynchronous serial input into the CPU clock domain.
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            uart_rx_meta <= 1'b1;
            uart_rx_sync <= 1'b1;
        end else begin
            uart_rx_meta <= uart_rx;
            uart_rx_sync <= uart_rx_meta;
        end
    end

    wire txdata_select = (addr[4:2] == 3'b000);
    wire rxdata_select = (addr[4:2] == 3'b001);
    wire status_select = (addr[4:2] == 3'b010);

    // A write to TXDATA is accepted only while the transmitter is idle.
    wire tx_write = write_en && txdata_select && !tx_busy;

    // Reading RXDATA acknowledges/clears the receiver's ready flag.
    wire rx_read_clear = read_en && rxdata_select;

    baud_rate_generator baud_gen (
        .clk(clk),
        .baud_rst(baud_rst),
        .tx_enb(tx_clk_en),
        .rx_enb(rx_clk_en)
    );

    transmitter uart_tx_unit (
        .clk(clk),
        .rst(~reset_n),
        .wr_enb(tx_write),
        .tx_clk_en(tx_clk_en),
        .data_in(write_data[7:0]),
        .tx(uart_tx),
        .busy(tx_busy),
        .baud_rst(baud_rst),
        .tx_done(tx_done)
    );

    uart_receiver uart_rx_unit (
        .clk(clk),
        .rst(~reset_n),
        .rx(uart_rx_sync),
        .rdy_clr(rx_read_clear),
        .clk_en(rx_clk_en),
        .rdy(rx_ready),
        .data_out(rx_data)
    );

    // Combinational register read path. RXDATA is held by the receiver
    // until software reads it and clears rx_ready.
    always @(*) begin
        read_data = 32'b0;
        if (reset_n) begin
            case (addr[4:2])
                3'b000: read_data = 32'b0; // TXDATA is write-only
                3'b001: read_data = {24'b0, rx_data};
                3'b010: read_data = {30'b0, rx_ready, !tx_busy};
                default: read_data = 32'b0;
            endcase
        end
    end

endmodule
