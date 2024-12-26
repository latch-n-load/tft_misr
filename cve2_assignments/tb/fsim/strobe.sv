`timescale 1ps/1ps

`ifndef TOPLEVEL
    `define TOPLEVEL cve2_system.u_top.u_cve2_core
`endif

integer cmp;

module strobe;

    initial begin
        #5;
        @(posedge cve2_system.u_top.u_cve2_core.rst_ni);
        $fs_inject();
    end
    
    always @(negedge cve2_system.u_top.u_cve2_core.clk_i) begin
        cmp = $fs_compare(`TOPLEVEL);
        if (cmp == 1) begin
            $fs_drop_status("ON", `TOPLEVEL);
        end else if (cmp == 2) begin
            $fs_drop_status("PN", `TOPLEVEL);
        end
    end

endmodule
