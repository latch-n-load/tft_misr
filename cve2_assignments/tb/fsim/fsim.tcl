set_config -global_max_jobs 1

## DYNAMIC RUNTIME
create_testcases -name {"test1"} \
    -exec ./simv 

# Start fault simulation
fsim -verbose

# Write results' report
report -campaign cve2 -report fsim_v.rpt -overwrite -hierarchical 3
