`timescale 1ns / 1ps // Todo check and remove

module misr #(
    parameter SIGNATURE_WIDTH = 32 // Fixed signature width
) (
    input logic                  clk_i,
    input logic                  rst_ni,

    // Control and status register (CSR) interface
    input logic [31:0]           csr_ctrl,       // CSR to control the MISR (enable/start/stop, operation type)
    output logic [31:0]          csr_signature,  // CSR to store the final MISR signature

    // Bus operation inputs
    input logic                  instr_req,      // Core's Instruction fetch (1) 
    input logic                  data_req,        // Core's Data Request
    input logic                  host_we,        // Core's Data Write enable (1 = Write/Store, 0 = Read/Load)
    input logic [31:0]           instr_addr,        // Core's Instr Addr
    input logic [31:0]           instr_rdata,        // Core's Instr Read Content
    input logic [31:0]           host_addr,         // Core's Data Addr
    input logic [31:0]           host_wdata,        // Core's Store Data Content
    input logic [31:0]           host_rdata         // Core's Load Data Content

    );

    // CSR control bits (defined positions for controlling MISR operation)
    localparam CSR_MISRCTRL_START        = 0;   // start/!stop bit for MISR

    // Internal signals
    logic [SIGNATURE_WIDTH:0] xnors, r_reg = 32'h0;

    // CSR control decoding
    logic enable;
    wire misr_start = csr_ctrl[CSR_MISRCTRL_START];

    // MISR enable logic
    // assign enable = misr_start && (instr_req || data_req);
    assign enable = misr_start && (
    (csr_ctrl == 32'h3 && instr_req) || 
    (csr_ctrl == 32'h5 && data_req && host_we) || 
    (csr_ctrl == 32'h9 && data_req && !host_we)
);

    // Generate MISR input based on enabled operations
    logic [31:0] data_in = 32'h0;
    
    always_comb begin
        if (misr_start) begin
            case (csr_ctrl)
                32'h00000003: begin //32'b0..0011
                    if (instr_req) begin
                        data_in = instr_addr ^ instr_rdata; // Use instr_addr and instr_rdata when instr_req is enabled
                    end
                end
                32'h00000005: begin //32'b0..0101
                    if (data_req && host_we) begin
                        data_in = host_addr ^ host_wdata;  // Use host_addr and host_wdata when host_we = 1
                    end                
                end
                32'h00000009: begin //32'b0..1001
                    if (data_req && !host_we) begin
                        data_in = host_addr ^ host_rdata;  // Use host_addr and host_rdata when host_we = 0
                    end
                end
                default: begin
                    data_in = 32'h0;
                    
                end
            endcase
        end
    end

    // MISR register update
    always_ff @(posedge clk_i or negedge rst_ni) begin
        if (!rst_ni) begin
            r_reg <= {{SIGNATURE_WIDTH{1'b0}}, 1'b1}; // Seed value
        end else if (enable) begin
            // if (enable) begin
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
    assign csr_signature = r_reg[SIGNATURE_WIDTH-1:0];

endmodule
