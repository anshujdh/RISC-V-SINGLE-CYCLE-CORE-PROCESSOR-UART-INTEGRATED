module Sign_Extend(input [31:0] In,
input [2:0] Immsrc,
output reg [31:0] Imm_ext);

always @(*) begin
    case (Immsrc)
    3'b000:Imm_ext = {{20{In[31]}}, In[31:20]};
	3'b001:Imm_ext={{20{In[31]}}, In[31:25], In[11:7]};
    3'b010:Imm_ext={{19{In[31]}}, In[31], In[7], In[30:25], In[11:8], 1'b0};
    3'b011:Imm_ext={In[31:12], 12'b0};
    3'b100:Imm_ext={{11{In[31]}}, In[31], In[19:12], In[20], In[30:21], 1'b0};
     default: Imm_ext = 32'b0;
    endcase
end
endmodule                     