
module Instr_Mem (
    input  wire [31:0] A,
    input  wire        rst,
    output wire [31:0] RD
);

    reg [31:0] Mem [0:1023];

    initial begin
        $readmemh("program.hex", Mem);
    end

    assign RD = (!rst) ? 32'h00000000 : Mem[A[11:2]];

endmodule
