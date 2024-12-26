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
    -v ../syn/techlib/NangateOpenCellLibrary.v -f ../tb/cve2_gate.flist \
    -sverilog -full64 -timescale=1ns/1ns -top cve2_system -suppress=PCWM-W,TFIPC \
    -ignore initializer_driver_checks -debug_access+all -kdb -lca &&\

./simv
