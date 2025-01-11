set_config -global_max_jobs 1
set_config -fsim_std_args "-fsim=fault+dictionary"

## DYNAMIC RUNTIME (create test from testbench compiled as ./simv, call it test1 and execute it)
create_testcases -name {"test1"} \
    -exec ./simv 

# Start fault simulation
fsim -verbose

# Write results' report (to fsim_v.rpt for 3 levels of hierarchy)
report -campaign cve2 -report fsim_v.rpt -overwrite -hierarchical 3
