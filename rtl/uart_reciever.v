`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 27.06.2026 17:51:03
// Design Name: 
// Module Name: uart_reciever
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module uart_receiver(
    input clk,
    input rst,
    input rx,
    input rdy_clr,
    input clk_en,
    output reg rdy,
    output reg [7:0] data_out
);

parameter start_state = 2'b00;
parameter data_state  = 2'b01;
parameter stop_state  = 2'b10;

reg [1:0] state = start_state;
reg [3:0] sample = 0;
reg [3:0] index = 0;
reg [7:0] temp_register = 8'b0;

always @(posedge clk)
begin
    if (rst)
    begin
        rdy <= 1'b0;
        data_out <= 8'b0;
        state <= start_state;
        sample <= 4'b0;
        index <= 4'b0;
        temp_register <= 8'b0;
    end
    else
    begin
        if (rdy_clr)
            rdy <= 1'b0;

        if (clk_en)
        begin
            case (state)

                start_state:
                begin
                    if (rx == 0)
                        sample <= sample + 1'b1;

                    if (sample == 15)
                    begin
                        state <= data_state;
                        sample <= 0;
                        index <= 0;
                    end
                end

                data_state:
                begin
                    sample <= sample + 1'b1;

                    if (sample == 4'h8)
                    begin
                        temp_register[index] <= rx;
                        index <= index + 1'b1;
                    end

                    if (index == 8 && sample == 15)
                        state <= stop_state;

                    if (sample == 15)
                        sample <= 0;
                end

                stop_state:
                begin
                    if (sample == 15)
                    begin
                        state <= start_state;
                        data_out <= temp_register;
                        rdy <= 1'b1;
                        sample <= 0;
                    end
                    else
                        sample <= sample + 1'b1;
                end

                default:
                begin
                    state <= start_state;
                end

            endcase
        end
    end
end

endmodule
