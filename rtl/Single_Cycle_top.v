module Single_Cycle_top(
    input clk,
    input rst,
    input ext_irq,
    input uart_rx,
    output uart_tx
);
//declare wires
wire [31:0] pc_top,PCnext,rd_inst,rd1_top,rd2_top,wr_data_top,imme_ext_top,ALU_B, ALU_Result,rd_data_top,PC_plus4;
wire [31:0] AUIPC_Result;
wire PCSrc,RegWrite, MemWrite, ResultSrc, ALUSrc,zero,N, C, V;
wire Link, JALR, LUI, AUIPC;
wire [2:0] ImmSrc;
wire [3:0] ALUControl;
wire [1:0] ALUOp;
wire alu_decode_valid;
wire RegWrite_dec;
wire [31:0] PCnext_dec;
wire main_decode_valid;
wire instruction_valid;
wire MemWrite_dec;
wire is_load;
wire is_store;
wire mem_aligned;
wire alignment_valid;
wire target_alignment_valid;
wire target_misaligned;
wire memory_range_valid;
wire fence_encoding_valid;
// CSR signals
wire [11:0] csr_addr;
wire [2:0] csr_funct3;
wire [31:0] csr_wdata, csr_rdata;
wire csr_valid;
// UART 
wire [31:0] ram_rd_data;
wire [31:0] uart_rd_data;
wire is_uart_addr;
wire uart_read_en;
wire uart_write_en;

wire is_system;
wire is_csr;
wire is_mret;
wire system_valid;
wire csr_regwrite;

// Interrupt synchronization
reg ext_irq_meta;
reg ext_irq_sync;

wire ext_irq_pending;
wire ext_irq_enabled;

// Trap signals
wire trap_enter;
wire [31:0] trap_pc, trap_cause, trap_tval;
wire redirect_en;
wire [31:0] redirect_pc;
wire mret_out;

wire [31:0] mtvec_value;
wire [31:0] mepc_value;
wire [31:0] mcause_value;
wire [31:0] mtval_value;


assign fence_encoding_valid =
    (rd_inst[6:0] != 7'b0001111) ||
    (
        (rd_inst[14:12] == 3'b000) &&
        (rd_inst[11:7] == 5'b00000) &&
        (rd_inst[19:15] == 5'b00000) &&
        (rd_inst[31:28] == 4'b0000)
    );
assign is_uart_addr = (ALU_Result[31:5] == 27'h80);
assign memory_range_valid =
    (!(is_load || is_store)) ||
    (ALU_Result[31:12] == 20'b0) ||
    is_uart_addr;
assign target_misaligned =
    (PCSrc || JALR) && (PCnext_dec[1:0] != 2'b00);
assign target_alignment_valid = ~target_misaligned;
assign is_load  = (rd_inst[6:0] == 7'b0000011);
assign is_store = (rd_inst[6:0] == 7'b0100011);
assign mem_aligned =
    (rd_inst[14:12] == 3'b000) ? 1'b1 :
    (rd_inst[14:12] == 3'b100) ? 1'b1 :
    (rd_inst[14:12] == 3'b001) ? ~ALU_Result[0] :
    (rd_inst[14:12] == 3'b101) ? ~ALU_Result[0] :
    (rd_inst[14:12] == 3'b010) ? (ALU_Result[1:0] == 2'b00) :
                                 1'b0;
assign alignment_valid =
    !((is_load || is_store) && !mem_aligned);
assign instruction_valid =
    is_system ? system_valid :
    (alu_decode_valid &
     main_decode_valid &
     alignment_valid &
     target_alignment_valid &
     memory_range_valid &
     fence_encoding_valid); 
assign RegWrite =
    (RegWrite_dec || csr_regwrite) &
    instruction_valid &
    !trap_enter;
assign MemWrite =
    MemWrite_dec &
    instruction_valid &
    !trap_enter &
    !is_uart_addr;
assign PCnext = redirect_en ? redirect_pc :
                instruction_valid ? PCnext_dec :
                pc_top;
    
assign AUIPC_Result = pc_top + imme_ext_top;
assign ALU_B = ALUSrc ? imme_ext_top : rd2_top;
assign PC_plus4 = pc_top + 32'd4;
assign wr_data_top =
    is_csr    ? csr_rdata :
    Link      ? PC_plus4 :
    ResultSrc ? rd_data_top :
    LUI       ? imme_ext_top :
    AUIPC     ? AUIPC_Result :
                ALU_Result;
assign is_system = (rd_inst[6:0] == 7'b1110011);
assign is_csr = is_system &&
                (rd_inst[14:12] != 3'b000);
assign is_mret = (rd_inst == 32'h30200073);
assign csr_addr = rd_inst[31:20];
assign csr_funct3 = is_csr ? rd_inst[14:12] : 3'b000;
assign csr_wdata = rd_inst[14] ?
                   {27'b0, rd_inst[19:15]} :
                   rd1_top;
assign system_valid = is_mret || (is_csr && csr_valid);
assign csr_regwrite = is_csr && csr_valid;
assign uart_read_en =
    is_load &
    instruction_valid &
    is_uart_addr &
    !trap_enter;
assign uart_write_en =
    is_store &
    instruction_valid &
    is_uart_addr &
    !trap_enter;
assign rd_data_top =is_uart_addr ? uart_rd_data : ram_rd_data;
    
                
always @(posedge clk or negedge rst) begin
    if (!rst) begin
        ext_irq_meta <= 1'b0;
        ext_irq_sync <= 1'b0;
    end
    else begin
        ext_irq_meta <= ext_irq;
        ext_irq_sync <= ext_irq_meta;
    end
end
//instantiation
//PC
ProgramCounter PC(.rst(rst),.clk(clk),.PCnext(PCnext),.PC(pc_top));
PC_Adder pc_adder(.PC(pc_top),.Imm_Ext(imme_ext_top),.PCSrc(PCSrc),.JALR(JALR),.ALU_Result(ALU_Result),.PCnext(PCnext_dec));
//instruction memory
Instr_Mem instructionMem(.rst(rst),.A(pc_top),.RD(rd_inst));
//reg file
reg_file register_file(.clk(clk),.rst(rst),.wr_enb(RegWrite),.wr_dataIn(wr_data_top),.rd_addr1(rd_inst[19:15]),.rd_addr2(rd_inst[24:20]),.wr_addr(rd_inst[11:7]),.rd_out1(rd1_top),.rd_out2(rd2_top));
//sign extend
Sign_Extend Sign_Extend(.In(rd_inst),.Immsrc(ImmSrc),.Imm_ext(imme_ext_top));
//alu
alu alu(.A(rd1_top),.B(ALU_B),.Result(ALU_Result),.ALUControl(ALUControl),.Z(zero),.N(N),.C(C),.V(V));
alu_decoder alu_dec(
    .ALUOp(ALUOp),
    .op(rd_inst[6:0]),
    .funct7(rd_inst[31:25]),
    .valid(alu_decode_valid),
    .funct3(rd_inst[14:12]),
    .ALUControl(ALUControl)
);
// main decoder
main_decoder main_dec(.zero(zero),.N(N),.C(C),.V(V),.funct3(rd_inst[14:12]),.op(rd_inst[6:0]),.JALR(JALR),.Link(Link),.LUI(LUI),
    .AUIPC(AUIPC),.RegWrite(RegWrite_dec),.MemWrite(MemWrite_dec),.valid(main_decode_valid),.ResultSrc(ResultSrc),.ALUSrc(ALUSrc),.PCSrc(PCSrc),.ImmSrc(ImmSrc),.ALUOp(ALUOp));

// Data Memory
Data_Memory data_memory(
    .clk(clk),
    .rst(rst),
    .WE(MemWrite),
    .A(ALU_Result),
    .WD(rd2_top),
    .funct3(rd_inst[14:12]),
    .RD(ram_rd_data)
);
CSR csr_bank (
    .clk(clk),
    .rst(rst),

    .csr_addr(csr_addr),
    .csr_funct3(csr_funct3),
    .csr_wdata(csr_wdata),
    .csr_rdata(csr_rdata),
    .csr_valid(csr_valid),

    .trap_enter(trap_enter),
    .trap_pc(trap_pc),
    .trap_cause(trap_cause),
    .trap_tval(trap_tval),

    .mret(mret_out),

    .ext_irq(ext_irq_sync),
    .ext_irq_pending(ext_irq_pending),
    .ext_irq_enabled(ext_irq_enabled),

    .mtvec_value(mtvec_value),
    .mepc_value(mepc_value),
    .mcause_value(mcause_value),
    .mtval_value(mtval_value)
);
Trap_Controller trap_controller (
    .clk(clk),
    .rst(rst),

    .current_pc(pc_top),
    .instruction(rd_inst),

    .ecall(1'b0),
    .ebreak(1'b0),
    .illegal_instr(1'b0),

    .instr_misaligned(1'b0),
    .instr_access_fault(1'b0),
    .load_misaligned(1'b0),
    .load_access_fault(1'b0),
    .store_misaligned(1'b0),
    .store_access_fault(1'b0),
    .badaddr(32'b0),

    .ext_irq_enabled(ext_irq_enabled),
    .mret(is_mret && instruction_valid),

    .mtvec_value(mtvec_value),
    .mepc_value(mepc_value),

    .trap_enter(trap_enter),
    .trap_pc(trap_pc),
    .trap_cause(trap_cause),
    .trap_tval(trap_tval),

    .redirect_en(redirect_en),
    .redirect_pc(redirect_pc),
    .mret_out(mret_out)
);
UART_MMIO uart_peripheral (
    .clk(clk),
    .reset_n(rst),

    .addr(ALU_Result),

    .read_en(uart_read_en),
    .write_en(uart_write_en),

    .write_data(rd2_top),
    .read_data(uart_rd_data),

    .uart_rx(uart_rx),
    .uart_tx(uart_tx)
);
endmodule