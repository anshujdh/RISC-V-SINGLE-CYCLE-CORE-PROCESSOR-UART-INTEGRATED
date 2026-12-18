module transmitter(
    input clk,
    input rst,
    input wr_enb,
    input tx_clk_en,
    input [7:0] data_in,
    output reg tx,
    output reg busy,
    output reg baud_rst,
    output reg tx_done
);

parameter idle_state  = 2'b00;
parameter start_state = 2'b01;
parameter data_state  = 2'b10;
parameter stop_state  = 2'b11;

reg [7:0] data;
reg [2:0] index;
reg [1:0] state;

initial begin
    tx = 1'b1;
    busy = 1'b0;
    baud_rst = 1'b0;
    tx_done = 1'b0;
    data = 8'd0;
    index = 3'd0;
    state = idle_state;
end

always @(posedge clk) begin
    baud_rst <= 1'b0;
    tx_done <= 1'b0;

    if (rst) begin
        tx <= 1'b1;
        busy <= 1'b0;
        baud_rst <= 1'b0;
        tx_done <= 1'b0;
        state <= idle_state;
        index <= 3'd0;
        data <= 8'd0;
    end
    else begin
        case (state)

            idle_state: begin
                tx <= 1'b1;
                busy <= 1'b0;
                index <= 3'd0;

                if (wr_enb) begin
                    state <= start_state;
                    data <= data_in;
                    busy <= 1'b1;
                    baud_rst <= 1'b1;
                end
            end

            start_state: begin
                tx <= 1'b0;

                if (tx_clk_en)
                    state <= data_state;
            end

            data_state: begin
                tx <= data[index];

                if (tx_clk_en) begin
                    if (index == 3'd7)
                        state <= stop_state;
                    else
                        index <= index + 3'd1;
                end
            end

            stop_state: begin
                tx <= 1'b1;
                busy <= 1'b1;

                if (tx_clk_en) begin
                    tx_done <= 1'b1;
                    state <= idle_state;
                end
            end

            default: begin
                tx <= 1'b1;
                busy <= 1'b0;
                state <= idle_state;
            end

        endcase
    end
end

endmodule