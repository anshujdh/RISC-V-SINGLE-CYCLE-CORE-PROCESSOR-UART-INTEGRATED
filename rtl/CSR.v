// Minimal machine-mode CSR bank for an RV32I single-cycle core.
// Supports machine CSRs needed for synchronous traps and one machine external interrupt.
// mtvec is direct mode only. External interrupt input must be synchronized to clk upstream.
module CSR (
    input  wire        clk,
    input  wire        rst,              // active-low reset, consistent with reg_file
    input  wire [11:0] csr_addr,
    input  wire [2:0]  csr_funct3,
    input  wire [31:0] csr_wdata,        // rs1 value or zero-extended zimm
    output reg  [31:0] csr_rdata,
    output reg         csr_valid,

    input  wire        trap_enter,
    input  wire [31:0] trap_pc,
    input  wire [31:0] trap_cause,
    input  wire [31:0] trap_tval,
    input  wire        mret,

    input  wire        ext_irq,
    output wire        ext_irq_pending,
    output wire        ext_irq_enabled,

    output wire [31:0] mtvec_value,
    output reg  [31:0] mepc_value,
    output reg  [31:0] mcause_value,
    output reg  [31:0] mtval_value
);
    localparam [11:0] CSR_MSTATUS  = 12'h300;
    localparam [11:0] CSR_MIE      = 12'h304;
    localparam [11:0] CSR_MTVEC    = 12'h305;
    localparam [11:0] CSR_MSCRATCH = 12'h340;
    localparam [11:0] CSR_MEPC     = 12'h341;
    localparam [11:0] CSR_MCAUSE   = 12'h342;
    localparam [11:0] CSR_MTVAL    = 12'h343;
    localparam [11:0] CSR_MIP      = 12'h344;

    reg [31:0] mstatus;
    reg [31:0] mie;
    reg [31:0] mtvec;
    reg [31:0] mscratch;

    wire [31:0] mip_read;
    reg [31:0] csr_old;
    reg [31:0] csr_new;
    reg csr_write_enable;

    assign mip_read = {20'b0, ext_irq, 11'b0};
    assign mtvec_value = {mtvec[31:2], 2'b00}; // direct mode; vectored mode not implemented
    assign ext_irq_pending = ext_irq;
    assign ext_irq_enabled = mstatus[3] & mie[11] & ext_irq;

    // CSR read and operation decode. funct3=000 is not a CSR instruction.
    always @(*) begin
        csr_valid = 1'b1;
        csr_old = 32'b0;
        case (csr_addr)
            CSR_MSTATUS:  csr_old = mstatus;
            CSR_MIE:      csr_old = mie;
            CSR_MTVEC:    csr_old = mtvec;
            CSR_MSCRATCH: csr_old = mscratch;
            CSR_MEPC:     csr_old = mepc_value;
            CSR_MCAUSE:   csr_old = mcause_value;
            CSR_MTVAL:    csr_old = mtval_value;
            CSR_MIP:      csr_old = mip_read;
            default: begin csr_old = 32'b0; csr_valid = 1'b0; end
        endcase

        csr_write_enable = 1'b0;
        csr_new = csr_old;
        case (csr_funct3)
            3'b001, 3'b101: begin // CSRRW[I]
                csr_write_enable = 1'b1;
                csr_new = csr_wdata;
            end
            3'b010, 3'b110: begin // CSRRS[I]
                csr_write_enable = (csr_wdata != 32'b0);
                csr_new = csr_old | csr_wdata;
            end
            3'b011, 3'b111: begin // CSRRC[I]
                csr_write_enable = (csr_wdata != 32'b0);
                csr_new = csr_old & ~csr_wdata;
            end
            default: begin
                csr_valid = 1'b0;
                csr_write_enable = 1'b0;
            end
        endcase

        // MIP is read-only in this minimal implementation (MEIP is driven by ext_irq).
        if (csr_addr == CSR_MIP)
            csr_write_enable = 1'b0;

        csr_rdata = csr_old;
    end

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            mstatus     <= 32'b0;
            mie         <= 32'b0;
            mtvec       <= 32'b0;
            mscratch    <= 32'b0;
            mepc_value  <= 32'b0;
            mcause_value<= 32'b0;
            mtval_value <= 32'b0;
        end else if (trap_enter) begin
            // Trap entry: save interrupted/faulting PC and cause.
            mepc_value   <= {trap_pc[31:2], 2'b00};
            mcause_value <= trap_cause;
            mtval_value  <= trap_tval;
            mstatus[7]   <= mstatus[3];       // MPIE <- MIE
            mstatus[3]   <= 1'b0;             // MIE <- 0
            mstatus[12:11]<= 2'b11;           // MPP <- machine
        end else if (mret) begin
            mstatus[3]    <= mstatus[7];      // MIE <- MPIE
            mstatus[7]    <= 1'b1;            // MPIE <- 1
            mstatus[12:11]<= 2'b00;           // MPP <- least privilege (U)
        end else if (csr_valid && csr_write_enable) begin
            case (csr_addr)
                CSR_MSTATUS: begin
                    // This core implements MIE, MPIE and MPP only.
                    mstatus[3]    <= csr_new[3];
                    mstatus[7]    <= csr_new[7];
                    mstatus[12:11]<= csr_new[12:11];
                end
                CSR_MIE:      mie <= {20'b0, csr_new[11], 11'b0};
                CSR_MTVEC:    mtvec <= {csr_new[31:2], 2'b00}; // force direct mode
                CSR_MSCRATCH: mscratch <= csr_new;
                CSR_MEPC:     mepc_value <= {csr_new[31:2], 2'b00};
                CSR_MCAUSE:   mcause_value <= csr_new;
                CSR_MTVAL:    mtval_value <= csr_new;
                default: ;
            endcase
        end
    end
endmodule
