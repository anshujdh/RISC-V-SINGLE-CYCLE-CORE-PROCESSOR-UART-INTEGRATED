 module ProgramCounter(input clk,rst,
 input [31:0] PCnext,
 output reg[31:0] PC);
 always @(posedge clk)begin
 if(!rst)begin
    PC<=32'b0; 
 end
 else begin
    PC<=PCnext;
 end
 end 
 endmodule