module PC_Adder(
    input [31:0] PC,
    input [31:0] Imm_Ext,
    input [31:0] ALU_Result,
    input PCSrc,
    input JALR,
    output [31:0] PCnext
);
wire [31:0] PC_plus4;
wire [31:0] PC_branch;
wire [31:0] PC_jalr;

assign PC_plus4 = PC + 32'd4;
assign PC_branch = PC + Imm_Ext;

// Clear bit 0 as required by RISC-V JALR
assign PC_jalr = {ALU_Result[31:1], 1'b0};



// Priority: JALR > branch/JAL > sequential
assign PCnext = JALR  ? PC_jalr  :
                PCSrc ? PC_branch :
                        PC_plus4;

endmodule
