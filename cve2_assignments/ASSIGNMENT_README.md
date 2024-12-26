# OpenHW CVE2 Testing Workspace

## Requirements

The following tools are required for the proper functionality of the environment:

|Tool|Purpose|
|-|-|
| Synopsys VCS | Logic Simulation|
| Synopsys VC-Z01X | Functional Fault Simulation |
| Synopsys Design Compiler | Logic Synthesis |

## Software Test Libraries

To compile your STLs, you can locate in the folder *sbst/* and run the command:
```
$ make
```
Be sure that a *.vmem* file is generated, as it will be the one that will be used for simualations.

## Logic simulation

### RT-Level
To perform the RT-Level logic simulation, you have to locate inside the *tb/* directory and run:
```
$ ./run_sim_rtl.sh
```
### Gate-Level

To perform the Gate-Level logic simulation, you have to locate inside the *tb/* directory and run:
```
$ ./run_sim_gate.sh
```

## Fault simulation
To perform the Gate-Level fault simulation, you have to locate inside the *tb/* directory and run:
```
$ ./run_fsim.sh
```

You can modify the following files to better fine tune your fault simulation parameters:

|File|Purpose|
|-|-|
| *tb/fsim/strobe.sv*   | Strobe Points definition|
| *tb/fsim/fsim.tcl*    | Fault Simulation instructions |
| *tb/fsim/faults.sff*  | Fault list definition |
| *tb/fsim/config.sff*  | Fault Simulation configuration (Promotion Table/Coverage...) |



## Synthesis
To synthesize the design, you have to locate inside the *syn/* directory and run:
```
$ ./run_syn.sh
```

To insert scan chains in the design, you have to locate inside the *syn/* directory and run:
```
$ ./run_scan_insertion.sh
```

## Clean-up

To insert scan chains in the design, you have to locate inside the *syn/* directory and run:
```
$ ./clean_all.sh
```

## Contacts

For further clarification you can message us on the Telegram or e-mail.

