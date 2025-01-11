# MISR IP
The project seeks to develop a programmable MISR IP integrated into a RISC-V core​ provided by openhw group: https://github.com/openhwgroup/cve2

### Key features
* To compute a signature of the various bus operations​
* The user can decide when to start, to stop, and which operations to sign (e.g., based on address, load/store/fetch etc.)
* Controlled as a standard peripheral through CSR​
* Create a demonstrator using one or more available STLs (or a modified version)​
* Fault Simulate the design to show how the MISR facilitates/impacts on the test​

* The developed IP and integration must be synthesizable
* Tools: QuestaSim, VCS/VC-Z01X, Design Compiler

# Understanding
A MISR IP would be implemented as a peripheral somewhere between *cve2_core/cve2_top/cve2_system* monitoring data, address and control signals, between cve2_core/cve2_top/cve2_system and bus arbiter. 

To control MISR operation, start/stop, *specify write address? (optional)*, new CSR have to be implemented in cve2_cs_registers. The CSRs should be accessible in machine mode, *default mode on reset?*, lie in address range mentioned in standard, and have out signals routed to MISR.

When testing, Self-test libraries (probably load/store intermingled with others inst.) would apply test stimulus instructions to IF, that travel through the core for Load/store, MISR would generate sign for each operation based on its taps/width. MISR sign depends on current inputs and previous value, so in case any sign deviates from golden, the error would be carried forward to test end. 

At test end, *indicated by something (misr) somehow (interrupt/polling)?*, the signature has to be carried to an observable point, internal GPR / memory and written to the log (through sim_ctrl) . GPR requires access to register file / WB unit (experimental in manual) from MISR. Writing to memory requires sending data through bus arbiter to memory location.

## Implementing CSR
csrs are defined in module **cve2_csr**. There are 12b address width for CSRs, several (144) are instantiated in **cve2_cs_registers** but there is space for 4096. Address enumeration is defined in **cve2_pkg**, which are decoded in **cve2_cs_registers**.

## CSRs implemented
Implemented 3 CSRs misr_ctrl, misr_stat and misr_sig in **cve2_cs_registers**. Logic is simple. Priviledge level shouldn't be a concern since system automatically switches to machine mode on reset.

## Make and Simulate

### simple_system_common.c
Use a header file **simple_system_common.h** with custom functions definition including **DEV_WRITE** used to write single characters on sim console. 

## Fault Simulation
**vc_zoix** used to perform workload validation. Workloads could be application code, software test libraries, diagnostics, or even functional test patterns.
For fault simulation, you must define **where and when the simulator should observe the fault**. This includes observing where the fault may cause a device failure and when and where the safety mechanism(s) may detect the failure.

The concurrent fault simulation algorithm that VC Z01X uses means that it can simulate the good machine with large numbers of faulty machines at the same time. This is accomplished by tracking divergences (differences) between the faulty machines and the good machine.

### Fault Campaign Manager 
controls and synchronizes the entire fault simulation process, from creating the fault list through obtaining fault coverage reports.   
Fault sim flow using fault campaign manager
1. Compile and logic simulate the design with VC Z01X before launching Fault Campaign Manager. 
2. Generate the fault list. You perform a one-time operation to set fault creation or import options.
3. Add tests. You will specify a list of tests to be used for fault simulation. 
4. Configure and initiate fault simulation. 
5. At the start of simulation, all faults are considered Not Attempted (NA). More info (Detect Status Promotion)
6. FCM does toggle simulation, testability analysis cycle.
7. Generate simulation result report

Table 4 contains definition of fault statuses. **definite detect (DD)** is a 0-1 or 1-0 good-to faulty compare, and **possible detect (PD)** is a 0-(X or Z) or 1-(X or Z) compare.

## Standard Fault Format (SFF) 
Allows description of any kind of fault. 
* StatusDefinition: Used to create user-defined statuses and define their behavior.
* Coverage: Allows user to override default equations with user defined equations in the summary section of a standard fault report.
* FaultGenerate: Encloses all fault definitions. Used to specify to fault campaign compiler how and where to generate faults.

### FaultGenerate
```
FaultGenerate <status> <fault-type-list> '{' <fault-classlist> [<loc-filter-list> ]  <location> '}
```
*status*: Status assigned to fault when it is created must be an existing vc z01x status.
*fault-type-list*: Specifies a list of VC Z01X supported fault types.
*fault-class-list*: Specifies a list of VC Z01X supported fault classes.
*loc-filter-list*: Specifies properties which must be satisfied in order to place a fault on a location. If not used all properties are considered.
*location*: Specifies the design locations where fault generation must occur. Supports wildcart entries Syntax: 
```
<location> : = <instance-path> | <design-entity>
```
** - Indicates that all locations within the instance(s) and all locations within all child instances must be considered for fault generation.


# Implementations
## CSR Addressing
Assigned addressed to customer CSRs in **cve2_pkg.sv**
CSR_MISRCTRL       = 12'h7C3, // MISR Control Register
CSR_MISRSIG        = 12'h7C4,  // MISR Signature Register (32-bit sign)
<!-- CSR_MISRSTAT       = 12'h7C5 // MISR Status Register -->

## CSR implementation
2 / 3 CSR for above addresses implemented in **cve2_cs_registers**: *u_misr_ctrl_csr* and *u_misr_sig_csr*.

## MISR description
32 bit signature generating based on 5 input data streams - *instr_addr, intr_rdata, data_addr, data_wdata and data_rdata*.
CSR Write for MISR Operations
* 32'h00000003 from 12'h7C3 (CSR_MISRCTRL) for signing instruction fetches
* 32'h00000005 from 12'h7C3 (CSR_MISRCTRL) for signing data writes / store
* 32'h00000009 from 12'h7C3 (CSR_MISRCTRL) for signing data reads / loads
* 32'h0 to disable all.

CSR Read for Signature
* Read to 12'h7C4 done automatically.
## MISR integration in core

CSR 12'h7C4 can be read to GPR or some place else depending on fsim strobe.

## To do
* Try to simulate by printing results of moving values to custom CSRs.
* Review Lab assgn vdo and make notes.
* Check lab7 MISR.
* Understand how tools work from labs 4,5,6,7. 
* Understand build automation.
* *Remove* test.sv from final commit