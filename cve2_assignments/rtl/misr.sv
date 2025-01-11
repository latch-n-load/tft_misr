`timescale 1ns / 1ps // Todo check and remove

module misr #(
    parameter SIGNATURE_WIDTH = 32 // Fixed signature width
) (
    input logic                  clk_i,
    input logic                  rst_ni,

    // Control and status register (CSR) interface
    input logic [31:0]           csr_ctrl_i,       // CSR to control the MISR (enable/start/stop, operation type)
    output logic [31:0]          csr_sign_o,  // CSR to store the final MISR signature

    // Bus operation inputs
    input logic                  instr_req_i,      // Core's Instruction fetch (1) 
    input logic                  data_req_i,        // Core's Data Request
    input logic                  data_we_i,        // Core's Data Write enable (1 = Write/Store, 0 = Read/Load)
    input logic [31:0]           instr_addr_i,        // Core's Instr Addr
    input logic [31:0]           instr_rdata_i,        // Core's Instr Read Content
    input logic [31:0]           data_addr_i,         // Core's Data Addr
    input logic [31:0]           data_wdata_i,        // Core's Store Data Content
    input logic [31:0]           data_rdata_i         // Core's Load Data Content

    );

    // CSR control bits (defined positions for controlling MISR operation)
    localparam CSR_MISRCTRL_START        = 0;   // start/!stop bit for MISR

    // Internal signals
    logic [SIGNATURE_WIDTH:0] xnors, r_reg = 32'h0;

    // CSR control decoding
    logic enable;
    wire misr_start = csr_ctrl_i[CSR_MISRCTRL_START];

    // MISR enable logic
    // assign enable = misr_start && (instr_req_i || data_req_i);

    // Generate MISR input based on enabled operations
    logic [31:0] data_in = 32'h0;
    
    // Method 3: Using a trigger condition
    // always @(posedge clk_i && misr_start) begin
    //     $display("instr_addr_i:%0h|instr_req_i:%0h|data_req_i:%0h|data_we_i:%0h|enable:%0h|data_addr_i:%0h|data_rdata_i:%0h|xnors:%0h|csr_sign_o:%0h|", 
    //     instr_addr_i, instr_req_i, data_req_i, data_we_i, enable, data_addr_i,data_rdata_i, xnors,csr_sign_o);
    //     // $display("MISR:Time:%0t|misr_start:%0h|instr_req_i:%0h|data_req_i:%0h|enable:%0h",
    //     // $time, misr_start, instr_req_i,data_req_i, enable);
    // end

    always_comb begin
        if (misr_start) begin
            case (csr_ctrl_i)
                // Logic for Fetch
                32'h00000003: begin //32'b0..0011
                    if (instr_req_i) begin
                        data_in = instr_addr_i ~^ instr_rdata_i; // Use instr_addr_i and instr_rdata_i when instr_req_i is enabled
                        enable = 1'b1;
                    end else begin 
                        enable = 1'b0;
                    end
                end
                // Logic for Store
                32'h00000005: begin //32'b0..0101
                    if (data_req_i && data_we_i) begin
                        data_in = data_addr_i ~^ data_wdata_i;  // Use data_addr_i and data_wdata_i when data_we_i = 1
                        enable = 1'b1;
                    end else begin 
                        enable = 1'b0;
                    end             
                end
                // Logic for Load
                32'h00000009: begin //32'b0..1001
                    if (data_req_i && !data_we_i) begin
                        data_in = data_addr_i ~^ data_rdata_i;  // Use data_addr_i and data_rdata_i when data_we_i = 0
                        enable = 1'b1;
                    end else begin 
                        enable = 1'b0;
                    end
                end
                // Logic for Fetch, Store and Load
                32'h0000000F: begin //32'b0..1111
                    if (instr_req_i || data_req_i) begin
                        data_in = instr_addr_i ~^ instr_rdata_i ~^ data_addr_i ~^ data_rdata_i ~^ data_wdata_i;
                        enable = 1'b1;
                    end else begin 
                        enable = 1'b0;
                    end
                end
                default: begin
                    data_in = 32'h0;
                    enable = 1'b0;                    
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
                // $display("@%0t Signal changed to %0h", $time, r_reg[SIGNATURE_WIDTH:1]);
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
    assign csr_sign_o = r_reg[SIGNATURE_WIDTH-1:0];

endmodule
