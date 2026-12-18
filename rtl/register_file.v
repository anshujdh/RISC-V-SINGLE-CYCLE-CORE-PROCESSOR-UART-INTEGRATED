`timescale 1ns/1ps
module reg_file(input clk, wr_enb,rst,
                input [4:0] rd_addr1,rd_addr2, wr_addr,
                input [31:0] wr_dataIn,
                output  [31:0] rd_out1,rd_out2);
  reg [31:0] reg_file [31:0];
  integer i;
  always @(posedge clk or negedge rst) begin
    if(!rst) begin
      for ( i = 0; i < 32; i=i+1) begin
        reg_file[i] <= 32'h0;
      end
    end else
    if (wr_enb && (wr_addr != 5'd0)) 
      
        reg_file[wr_addr] <= wr_dataIn;
    
  end

  // Asynchronous Read Block (Combinational)

 assign rd_out1 = (rd_addr1 == 0) ? 32'b0 : reg_file[rd_addr1];
 assign rd_out2 = (rd_addr2 == 0) ? 32'b0 : reg_file[rd_addr2];


endmodule