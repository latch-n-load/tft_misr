set_config -global_max_jobs 1

## DYNAMIC RUNTIME (create test from testbench compiled as ./simv, call it test1 and execute it)
create_testcases -fsim_args -fsim=fault+messages+all -name {"test1"} \
    -exec ./simv

# Start fault simulation
fsim -verbose 

# Write results' report (to fsim_v.rpt for 3 levels of hierarchy)
report -campaign cve2 -report fsim_v.rpt -overwrite -hierarchical 3
