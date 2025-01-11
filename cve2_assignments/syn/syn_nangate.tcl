set ROOT_PATH      [getenv ROOT_PATH]
set DESIGN_RTL_DIR $ROOT_PATH/rtl
set RISCV_PATH     $ROOT_PATH
set GATE_PATH      ../out
set LOG_PATH       ../log
set TECHLIB_PATH   ../techlib
set TOPLEVEL       cve2_core
set VENDOR_PATH_1  ../../vendor/lowrisc_ip/ip/prim/rtl
set VENDOR_PATH_2  ../../vendor/lowrisc_ip/dv/sv/dv_utils
set_app_var template_naming_style    "%s"
set_app_var template_parameter_style ""


# ------------------------------------------------------------------------------- #
# Libraries, Design Sources                                                       #
# ------------------------------------------------------------------------------- #

# set search_path [ join "$RISCV_PATH/rtl/include $search_path" ]
set search_path [ join "$TECHLIB_PATH $search_path" ]
set search_path [ join "$VENDOR_PATH_1 $search_path" ]
set search_path [ join "$VENDOR_PATH_2 $search_path" ]

set synthetic_library dw_foundation.sldb
source ../NangateOpenCell.dc_setup_synthesis.tcl
set link_library [list $target_library $synthetic_library]

analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_pkg.sv                 
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_alu.sv                 
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_csr.sv         
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_id_stage.sv         
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_multdiv_slow.sv        
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_prefetch_buffer.sv   
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_tracer_pkg.sv
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_branch_predict.sv      
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_core.sv          
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_decoder.sv     
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_if_stage.sv         
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_register_file_ff.sv  
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_compressed_decoder.sv  
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_counter.sv       
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_ex_block.sv    
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_load_store_unit.sv  
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_wb.sv
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_controller.sv          
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_cs_registers.sv  
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/misr.sv
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_fetch_fifo.sv  
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_multdiv_fast.sv     
analyze -format sverilog -work work ${DESIGN_RTL_DIR}/cve2_pmp.sv                 

# ------------------------------------------------------------------------------- #
# Standalone configuration                                                        #
# ------------------------------------------------------------------------------- #
set PMPEnable        0
set PMPGranularity   0
set PMPNumRegions    4
set MHPMCounterNum   29
set MHPMCounterWidth 40
set RV32E            0
set RV32M            2
set RV32B            0
set DbgTriggerEn     1
set DbgHwBreakNum    1
set DmHaltAddr       10000000000000000000000000000000
set DmExceptionAddr  10000000000000000000000000000000

set PARAMETERS "PMPEnable=${PMPEnable},
PMPGranularity=${PMPGranularity},
PMPNumRegions=${PMPNumRegions},
MHPMCounterNum=${MHPMCounterNum},
MHPMCounterWidth=${MHPMCounterWidth},
RV32E=${RV32E},
RV32M=${RV32M},
RV32B=${RV32B},
DbgTriggerEn=${DbgTriggerEn},
DbgHwBreakNum=${DbgHwBreakNum},
DmHaltAddr=${DmHaltAddr},
DmExceptionAddr=${DmExceptionAddr}"


# ------------------------------------------------------------------------------- #
#  Elaborate, Clocks & Delays                                                     #
# ------------------------------------------------------------------------------- #

elaborate $TOPLEVEL -work work -parameters $PARAMETERS
link
uniquify
check_design 

read_sdc $ROOT_PATH/constraints/cve2_core.sdc

set_operating_conditions $OPER_COND

# # ------------------------------------------------------------------------------- #
# #  Compile and Export                                                             #
# # ------------------------------------------------------------------------------- #
set uniquify_naming_style "%s_%d"
uniquify -force

compile_ultra -no_autoungroup

report_timing > ${LOG_PATH}/report_timing.log
change_names -hierarchy -rules verilog
write -hierarchy -format verilog -output "${GATE_PATH}/${TOPLEVEL}.v"
write -hierarchy -format ddc     -output "${GATE_PATH}/${TOPLEVEL}.ddc"
write_sdf        -version 3.0            "${GATE_PATH}/${TOPLEVEL}.sdf"
write_sdc                                "${GATE_PATH}/${TOPLEVEL}.sdc"

# # ------------------------------------------------------------------------------- #
# #  TestMAX Compliance                                                             #
# # ------------------------------------------------------------------------------- #
write_test_protocol              -output "${GATE_PATH}/${TOPLEVEL}.spf"
write_tmax_library               -path "${GATE_PATH}"

# quit