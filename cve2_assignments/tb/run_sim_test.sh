#!/bin/bash

cd $( dirname $0)
root_dir=$(dirname ${PWD})
cd - &>/dev/null

run_dir=${root_dir}/run

mkdir -p ${run_dir}

cd ${run_dir}

### RTL VERSION #################

rm -rf work_test

vlib  work_test

vlog -work work_test ${root_dir}/rtl/misr2.sv ${root_dir}/rtl/tb_misr.sv

vsim work_test.misr_tb -t 10ps -voptargs=+acc -do ${root_dir}/tb/vsim_test.tcl
