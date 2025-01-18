module misr #(
    parameter SIGNATURE_WIDTH = 32
) (
    input logic                 clk_i,
    input logic                 rst_ni,
    // Control and status register (CSR) interface
    input logic [31:0]          csr_ctrl_i,
    output logic [31:0]         csr_sign_o,
    // Bus operation inputs
    input logic                 instr_req_i,
    input logic                 data_req_i,
    input logic                 data_we_i,
    input logic [31:0]          instr_addr_i,
    input logic [31:0]          instr_rdata_i,
    input logic [31:0]          data_addr_i,
    input logic [31:0]          data_wdata_i,
    input logic [31:0]          data_rdata_i
);

    localparam CSR_MISRCTRL_START = 0;

    logic [SIGNATURE_WIDTH:0] xnors, r_reg;
    logic enable;
    logic [31:0] data_in;
    wire misr_start = csr_ctrl_i[CSR_MISRCTRL_START];

    always_comb begin
        // Default assignments to prevent latches
        data_in = '0;
        enable = 1'b0;
        
        if (misr_start) begin
            case (csr_ctrl_i)
                // Logic for Fetch
                32'h00000003: begin
                    if (instr_req_i) begin
                        data_in = instr_addr_i ~^ instr_rdata_i;
                        enable = 1'b1;
                    end
                end
                // Logic for Store
                32'h00000005: begin
                    if (data_req_i && data_we_i) begin
                        data_in = data_addr_i ~^ data_wdata_i;
                        enable = 1'b1;
                    end
                end
                // Logic for Load
                32'h00000009: begin
                    if (data_req_i && !data_we_i) begin
                        data_in = data_addr_i ~^ data_rdata_i;
                        enable = 1'b1;
                    end
                end
                // Logic for Fetch, Store and Load
                32'h0000000F: begin
                    if (instr_req_i || data_req_i) begin
                        data_in = instr_addr_i ~^ instr_rdata_i ~^ data_addr_i ~^ data_rdata_i ~^ data_wdata_i;
                        enable = 1'b1;
                    end
                end
                default: begin
                    data_in = '0;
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
                if (i == 31 || i == 21 || i == 1 || i == 0) begin
                    xnors[i] = xnors[i] ~^ r_reg[SIGNATURE_WIDTH];
                end
            end
        end
    end
    // Assign the final signature
    assign csr_sign_o = r_reg[SIGNATURE_WIDTH-1:0];

endmodule