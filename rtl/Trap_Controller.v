// Trap controller for a minimal RV32I machine-mode core.
// Synchronous exceptions have priority over machine external interrupts.
// The external interrupt input must already be synchronized to clk.
module Trap_Controller (
    input  wire        clk,
    input  wire        rst,                 // active-low reset
    input  wire [31:0] current_pc,
    input  wire [31:0] instruction,

    input  wire        ecall,
    input  wire        ebreak,
    input  wire        illegal_instr,
    input  wire        instr_misaligned,
    input  wire        instr_access_fault,
    input  wire        load_misaligned,
    input  wire        load_access_fault,
    input  wire        store_misaligned,
    input  wire        store_access_fault,
    input  wire [31:0] badaddr,

    input  wire        ext_irq_enabled,
    input  wire        mret,

    input  wire [31:0] mtvec_value,
    input  wire [31:0] mepc_value,

    output reg         trap_enter,
    output reg  [31:0] trap_pc,
    output reg  [31:0] trap_cause,
    output reg  [31:0] trap_tval,

    output reg         redirect_en,
    output reg  [31:0] redirect_pc,
    output reg         mret_out
);

    // RV32 machine-mode synchronous exception causes.
    localparam [31:0] CAUSE_INSTR_MISALIGNED = 32'd0;
    localparam [31:0] CAUSE_INSTR_ACCESS    = 32'd1;
    localparam [31:0] CAUSE_ILLEGAL_INSTR   = 32'd2;
    localparam [31:0] CAUSE_BREAKPOINT      = 32'd3;
    localparam [31:0] CAUSE_LOAD_MISALIGNED = 32'd4;
    localparam [31:0] CAUSE_LOAD_ACCESS    = 32'd5;
    localparam [31:0] CAUSE_STORE_MISALIGNED=32'd6;
    localparam [31:0] CAUSE_STORE_ACCESS   = 32'd7;
    localparam [31:0] CAUSE_ECALL_M_MODE   = 32'd11;

    // RV32 machine external interrupt: interrupt bit 31 plus cause code 11.
    localparam [31:0] CAUSE_M_EXT_INTERRUPT = 32'h8000000B;

    always @(*) begin
        trap_enter  = 1'b0;
        trap_pc     = current_pc;
        trap_cause  = 32'b0;
        trap_tval   = 32'b0;
        redirect_en = 1'b0;
        redirect_pc = 32'b0;
        mret_out    = 1'b0;

        // Synchronous exceptions are checked before asynchronous interrupts.
        if (instr_misaligned) begin
            trap_enter = 1'b1;
            trap_cause = CAUSE_INSTR_MISALIGNED;
            trap_tval  = current_pc;
        end
        else if (instr_access_fault) begin
            trap_enter = 1'b1;
            trap_cause = CAUSE_INSTR_ACCESS;
            trap_tval  = current_pc;
        end
        else if (illegal_instr) begin
            trap_enter = 1'b1;
            trap_cause = CAUSE_ILLEGAL_INSTR;
            trap_tval  = instruction;
        end
        else if (ebreak) begin
            trap_enter = 1'b1;
            trap_cause = CAUSE_BREAKPOINT;
        end
        else if (load_misaligned) begin
            trap_enter = 1'b1;
            trap_cause = CAUSE_LOAD_MISALIGNED;
            trap_tval  = badaddr;
        end
        else if (load_access_fault) begin
            trap_enter = 1'b1;
            trap_cause = CAUSE_LOAD_ACCESS;
            trap_tval  = badaddr;
        end
        else if (store_misaligned) begin
            trap_enter = 1'b1;
            trap_cause = CAUSE_STORE_MISALIGNED;
            trap_tval  = badaddr;
        end
        else if (store_access_fault) begin
            trap_enter = 1'b1;
            trap_cause = CAUSE_STORE_ACCESS;
            trap_tval  = badaddr;
        end
        else if (ecall) begin
            trap_enter = 1'b1;
            trap_cause = CAUSE_ECALL_M_MODE;
        end
        else if (ext_irq_enabled) begin
            trap_enter = 1'b1;
            trap_cause = CAUSE_M_EXT_INTERRUPT;
        end

        if (trap_enter) begin
            redirect_en = 1'b1;
            redirect_pc = {mtvec_value[31:2], 2'b00};
        end
        else if (mret) begin
            redirect_en = 1'b1;
            redirect_pc = {mepc_value[31:2], 2'b00};
            mret_out    = 1'b1;
        end
    end

endmodule
