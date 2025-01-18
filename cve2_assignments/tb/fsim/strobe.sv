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
        // int compare; ... compare = $fs_compare(sig1,sig2,sig3);
        cmp = $fs_compare(`TOPLEVEL.misr_sig_csr_o);
// If the GM and FM are the same value for all signals, $fs_compare()  returns 0.
// If the GM is '0' or '1' and the FM is the opposite value for any signal, $fs_compare() returns 1.
// If the GM is '0' or '1' and the FM is 'x' or 'z' for any signal, $fs_compare()  returns 2.
// If both the second and third condition are met in one $fs_compare()  signal list, the function returns 1.
        if (cmp == 1) begin
            // $fs_drop_status(<"status">[, <signal_list>]);
            $fs_drop_status("ON", `TOPLEVEL);
// simulator to assign the specified status to a fault and drop the fault from further simulation
        end else if (cmp == 2) begin
            $fs_drop_status("PN", `TOPLEVEL);
        end
    end

endmodule
