module alu(

    // declaring inputs
    input [31:0] A,B,
    input [3:0] ALUControl,

    // Declaring outputs
    output [31:0] Result,
    output Z,N,V,C);//z=zero,n=negative,v=overflow,c=carry

    // declaring interim wires
    wire [31:0] a_and_b;
    wire [31:0] a_or_b;
    wire [31:0] not_b;
    wire [31:0] a_xor_b;

    wire [31:0] mux_1;

    wire [31:0] sum;

    wire [31:0] mux_2;

    wire [31:0] slt;

    wire cout;
    wire is_sub;
    wire is_addsub;
     wire [31:0] sltu;

    wire [31:0] sll;
    wire [31:0] srl;
    wire [31:0] sra;

    // Logic design
     assign is_sub =
    (ALUControl == 4'b0001) |
    (ALUControl == 4'b0101);

assign is_addsub =
    (ALUControl == 4'b0000) |
    (ALUControl == 4'b0001) |
    (ALUControl == 4'b0101);
    // AND Operation
    assign a_and_b = A & B;

    // OR Operation
    assign a_or_b = A | B;
    //xor op
    assign a_xor_b = A ^ B;

    // NOT Operation on B
    assign not_b = ~B;

    // 

    
    

    // Addition/subtraction operation
    assign mux_1 = is_sub ? not_b : B;
assign {cout,sum} = A + mux_1 + is_sub;
     // Shift operations
    assign sll = A << B[4:0];
    assign srl = A >> B[4:0];
    assign sra = $signed(A) >>> B[4:0];
//zero extension
assign slt = {31'b0, (sum[31] ^ V)};
assign sltu = {31'b0, (A < B)};

    // Designing 4by1 Mux
assign mux_2 =
        (ALUControl == 4'b0000) ? sum :
        (ALUControl == 4'b0001) ? sum :
        (ALUControl == 4'b0010) ? a_and_b :
        (ALUControl == 4'b0011) ? a_or_b :
        (ALUControl == 4'b0100) ? a_xor_b :
        (ALUControl == 4'b0101) ? slt :
        (ALUControl == 4'b0110) ? sltu :
        (ALUControl == 4'b0111) ? sll :
        (ALUControl == 4'b1000) ? srl :
        (ALUControl == 4'b1001) ? sra :
        32'b0;


assign Result = mux_2;
//Flags assigment
assign Z = &(~Result);//Zero flag

assign N = Result[31];//Negative flag

assign C = is_addsub & cout;//carry flag

assign V = is_addsub &
           (~(A[31] ^ B[31] ^ is_sub)) &
           (A[31] ^ sum[31]);
endmodule