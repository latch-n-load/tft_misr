#!/bin/sh
export TECHLIB=${1}
export ROOT_PATH=$(dirname ${PWD})

if [ -d run ]; then
    rm -rf run
fi

mkdir run
cd run

clear

dcnxt_shell -f ../syn_nangate.tcl | tee ../log/syn_nangate.log &&\
mv command.log ../log