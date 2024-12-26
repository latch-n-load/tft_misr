#!/bin/bash

cd ..

if [ ! -f sbst/sbst.vmem ]; then
    cd sbst &&\
    make &&\
    cd ..
fi

if [ -d run ]; then
    rm -rf run
fi

mkdir run &&\
cd run &&\

vcs \
    -v ../syn/techlib/NangateOpenCellLibrary.v -f ../tb/cve2_gate.flist ../tb/fsim/strobe.sv \
    -sverilog -full64 -timescale=1ps/1ps -top cve2_system -top strobe \
    -ignore initializer_driver_checks -debug_acces+all -kdb -lca -suppress=PCWM-W,TFIPC \
    -fsim -fsim=dut:cve2_system.u_top.u_cve2_core -fsim=portfaults -debug_region=cell+lib &&\

vc_fcc \
    -campaign cve2 -full64 -sff=../tb/fsim/config.sff,../tb/fsim/faults.sff -overwrite &&\

vc_fcm \
    -campaign cve2 -connect -tcl_script=../tb/fsim/fsim.tcl
