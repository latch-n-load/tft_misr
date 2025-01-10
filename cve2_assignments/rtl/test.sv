module cve2_cs_registers #() 
(
    // Interface to registers (SRAM like)
    input  logic                 csr_access_i,
    input  cve2_pkg::csr_num_e   csr_addr_i,
    input  logic [31:0]          csr_wdata_i,
    input  cve2_pkg::csr_op_e    csr_op_i,
    input                        csr_op_en_i,
    output logic [31:0]          csr_rdata_o,

    output logic [31:0]          csr_mepc_o, // omit needed to return pc after trap
    
    input  logic [31:0]          pc_if_i,
    input  logic [31:0]          pc_id_i,

    output logic                 illegal_csr_insn_o    // access to non-existent CSR,
                                                        // with wrong priviledge level, or
                                                        // missing write permissions);
);
import cve2_pkg::*;
    
    // Interrupt and exception control signals
    logic [31:0] exception_pc;

    // CSRs
    priv_lvl_e   priv_lvl_q, priv_lvl_d; // privil logic is already implemented
    logic [31:0] mepc_q, mepc_d;
    logic        mepc_en;

    // CSR update logic
    logic [31:0] csr_wdata_int; // signal to write new csr value
    logic [31:0] csr_rdata_int; // signal to read current csr value
    logic        csr_we_int;
    logic        csr_wr;

    // Access violation signals
    logic        illegal_csr;
    logic        illegal_csr_priv;
    logic        illegal_csr_write;

    /////////////
    // CSR reg //
    /////////////

    logic [$bits(csr_num_e)-1:0] csr_addr;
    assign csr_addr           = {csr_addr_i};

    // See RISC-V Privileged Specification, version 1.11, Section 2.1
    assign illegal_csr_priv   = (csr_addr[9:8] > {priv_lvl_q});
    assign illegal_csr_write  = (csr_addr[11:10] == 2'b11) && csr_wr;
    assign illegal_csr_insn_o = csr_access_i & (illegal_csr | illegal_csr_write | illegal_csr_priv);

    // read logic
    always_comb begin
        csr_rdata_int = '0;
        illegal_csr   = 1'b0;

        unique case (csr_addr_i)
            // mepc: exception program counter
            CSR_MEPC: csr_rdata_int = mepc_q;

            default: begin
                illegal_csr = 1'b1; // MISR might need to put this to 0
            end
        endcase
    end

    // write logic
    always_comb begin
        exception_pc = pc_id_i;

        priv_lvl_d   = priv_lvl_q;
        mepc_en      = 1'b0;
        mepc_d       = {csr_wdata_int[31:1], 1'b0};

        if (csr_we_int) begin
            unique case (csr_addr_i)
                // mepc: exception program counter
                CSR_MEPC: mepc_en = 1'b1;
            endcase
        end
        
        // exception controller gets priority over other writes
        unique case (1'b1) // without write enable
            csr_save_cause_i: begin
                unique case (1'b1)
                csr_save_if_i: begin
                    exception_pc = pc_if_i;
                end
                csr_save_id_i: begin
                    exception_pc = pc_id_i;
                end
                default:;
                endcase
                
                // Any exception, including debug mode, causes a switch to M-mode
                priv_lvl_d = PRIV_LVL_M;

                if (debug_csr_save_i) begin
                // all interrupts are masked
                // do not update cause, epc, tval, epc and status
                // ...
                end else if (!debug_mode_i) begin
                    // In debug mode, "exceptions do not update any registers. That
                    // includes cause, epc, tval, dpc and mstatus." [Debug Spec v0.13.2, p.39]
                    
                    // save current status
                    mepc_en        = 1'b1;
                    mepc_d         = exception_pc;
                end
            end

            // maybe ignored since csr_restore_dret_i should be handled on auto
            csr_restore_dret_i: begin // DRET
                priv_lvl_d = dcsr_q.prv;
            end // csr_restore_dret_i

            csr_restore_mret_i: begin // MRET
                priv_lvl_d     = mstatus_q.mpp; // machine status get assigned, possibly ignorable
                if (nmi_mode_i) begin
                    // when returning from an NMI restore state from mstack CSR
                    mepc_en        = 1'b1;
                    mepc_d         = mstack_epc_q;
                end
            end // csr_restore_mret_i
        endcase     
    end

    // Update current priv level
    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
        priv_lvl_q     <= PRIV_LVL_M; // on reset low, priv_lvl_q is Machine mode
        end else begin
        priv_lvl_q     <= priv_lvl_d; // todo how does update to occur
        end
    end

    // CSR operation logic
    always_comb begin
        unique case (csr_op_i)
        CSR_OP_WRITE: csr_wdata_int =  csr_wdata_i;
        CSR_OP_SET:   csr_wdata_int =  csr_wdata_i | csr_rdata_o;
        CSR_OP_CLEAR: csr_wdata_int = ~csr_wdata_i & csr_rdata_o;
        CSR_OP_READ:  csr_wdata_int = csr_wdata_i;
        default:      csr_wdata_int = csr_wdata_i;
        endcase
    end

    assign csr_wr = (csr_op_i inside {CSR_OP_WRITE, CSR_OP_SET, CSR_OP_CLEAR});
    
    // only write CSRs during one clock cycle
    assign csr_we_int  = csr_wr & csr_op_en_i & ~illegal_csr_insn_o;

    assign csr_rdata_o = csr_rdata_int;

    // directly output some registers
    assign csr_mepc_o  = mepc_q; // omit this is needed for pc return after trap

    ////////////////////////
    // CSR instantiations //
    ////////////////////////

    // MEPC
    cve2_csr #(
        .Width     (32),
        .ShadowCopy(1'b0),
        .ResetValue('0)
    ) u_mepc_csr (
        .clk_i     (clk_i),
        .rst_ni    (rst_ni),
        .wr_data_i (mepc_d),
        .wr_en_i   (mepc_en),
        .rd_data_o (mepc_q),
        .rd_error_o()
    );

endmodule


////////////////////////////////////////////////////////////////////////////////////////////////////
// MISR module from CHATGPT
////////////////////////////////////////////////////////////////////////////////////////////////////
`timescale 1ns / 1ps

module misr #(
    parameter SIGNATURE_WIDTH = 32 // Fixed signature width
) (
    input  logic                  clk,
    input  logic                  rst,
    input  logic                  en,             // Enable signal for MISR

    // Data inputs
    input  logic [31:0]           instr_addr,     // Core's Instruction Address
    input  logic [31:0]           instr_rdata,    // Core's Instruction Read Data
    input  logic [31:0]           host_addr,      // Core's Data Address
    input  logic [31:0]           host_wdata,     // Core's Store Data Content
    input  logic [31:0]           host_rdata,     // Core's Load Data Content

    // Control inputs
    input  logic                  instr_req,      // Core's Instruction Fetch Enable
    input  logic                  host_we,        // Core's Data Write Enable (1 = Write, 0 = Read)

    // Output signature
    output logic [SIGNATURE_WIDTH-1:0] signature
);

    // Internal registers
    logic [SIGNATURE_WIDTH:0] xnors, r_reg;

    // Polynomial (example: x^32 + x^22 + x^2 + x + 1)
    localparam [SIGNATURE_WIDTH-1:0] POLYNOMIAL = 32'h80000057;

    // Combine data inputs based on control signals
    logic [31:0] data_in;
    always_comb begin
        if (instr_req) begin
            data_in = instr_addr ^ instr_rdata; // Use instr_addr and instr_rdata when instr_req is enabled
        end else if (host_we) begin
            data_in = host_addr ^ host_wdata;  // Use host_addr and host_wdata when host_we = 1
        end else begin
            data_in = host_addr ^ host_rdata;  // Use host_addr and host_rdata when host_we = 0
        end
    end

    // MISR update process
    always_ff @(posedge clk or negedge rst) begin
        if (!rst) begin
            r_reg <= {1'b1, {SIGNATURE_WIDTH{1'b0}}}; // Seed value
        end else if (en) begin
            r_reg[SIGNATURE_WIDTH:1] <= xnors[SIGNATURE_WIDTH-1:0];
        end
    end

    // Compute XNOR feedback logic
    always_comb begin
        xnors = r_reg;
        for (int i = 0; i < SIGNATURE_WIDTH; i++) begin
            if (i == 0) begin
                xnors[i] = r_reg[SIGNATURE_WIDTH] ~^ data_in[i];
            end else begin
                xnors[i] = r_reg[i] ~^ data_in[i];
                if (i == 22 || i == 2 || i == 1) begin
                    xnors[i] = xnors[i] ~^ r_reg[SIGNATURE_WIDTH];
                end
            end
        end
    end

    // Assign the final signature
    assign signature = r_reg[SIGNATURE_WIDTH-1:0];

endmodule
////////////////////////////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////////////////////////////