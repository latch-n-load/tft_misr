# add wave *
add wave -position insertpoint \
sim:/misr_tb/clk_i\
sim:/misr_tb/rst_ni\
sim:/misr_tb/data_req\
sim:/misr_tb/instr_req\
sim:/misr_tb/instr_addr\
sim:/misr_tb/instr_rdata\
sim:/misr_tb/uut/misr_start\
sim:/misr_tb/uut/csr_ctrl\
sim:/misr_tb/uut/enable\
sim:/misr_tb/uut/data_in\
sim:/misr_tb/uut/xnors\
sim:/misr_tb/uut/r_reg\
sim:/misr_tb/host_addr\
sim:/misr_tb/host_wdata\
sim:/misr_tb/host_rdata\
sim:/misr_tb/csr_signature

run 90 ns

# 51538e63

    #    clk_i = 0;
    #     rst_ni = 1;
    #     csr_ctrl = 32'h0;
    #     instr_req = 0;
    #     host_we = 0;
    #     instr_addr = 32'h00000000;
    #     instr_rdata = 32'h00000000;
    #     host_addr = 32'h00000000;
    #     host_wdata = 32'h00000000;
    #     host_rdata = 32'h00000000;