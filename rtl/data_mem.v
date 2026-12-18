
module Data_Memory(
    input clk, rst, WE,
    input [31:0] A, WD,
    input [2:0] funct3,
    output reg [31:0] RD
);

    // 1024 words = 4096 bytes
    reg [31:0] Data_mem [1023:0];

    wire [9:0] word_addr;
    wire address_valid;
    assign address_valid = (A[31:12] == 20'b0);
    assign word_addr = A[11:2];

    // Read logic
    always @(*) begin
        RD = 32'b0;

        if (rst && address_valid) begin
            case (funct3)

                // LB: signed byte
                3'b000:
                    RD = {{24{Data_mem[word_addr][8*A[1:0]+7]}},
                           Data_mem[word_addr][8*A[1:0] +: 8]};

                // LH: signed halfword
                3'b001:
                    RD = {{16{Data_mem[word_addr][16*A[1]+15]}},
                           Data_mem[word_addr][16*A[1] +: 16]};

                // LW
                3'b010:
                    RD = Data_mem[word_addr];

                // LBU: unsigned byte
                3'b100:
                    RD = {24'b0,
                           Data_mem[word_addr][8*A[1:0] +: 8]};

                // LHU: unsigned halfword
                3'b101:
                    RD = {16'b0,
                           Data_mem[word_addr][16*A[1] +: 16]};

                default:
                    RD = 32'b0;
            endcase
        end
    end

    // Write logic
    always @(posedge clk) begin
        if (rst && WE && address_valid) begin
            case (funct3)

                // SB: write one byte
                3'b000:
                    Data_mem[word_addr][8*A[1:0] +: 8] <= WD[7:0];

                // SH: write two bytes
                3'b001:
                    Data_mem[word_addr][16*A[1] +: 16] <= WD[15:0];

                // SW: write complete word
                3'b010:
                    Data_mem[word_addr] <= WD;

                default: ;
            endcase
        end
    end

endmodule
