#!/bin/sh
export TECHLIB=${1}
export ROOT_PATH=${HOME}/cve2

if [ -d run ]; then
    rm -rf run
fi

mkdir run
cd run

dcnxt_shell -f ../postsyn_scan_insertion.tcl | tee ../log/postsyn_scan_insertion.log &&
mv command.log ../log/command_scan.log
