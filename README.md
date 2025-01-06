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

## Understanding
A MISR IP would be implemented as a peripheral somewhere between *cve2_core/cve2_top/cve2_system* monitoring data, address and control signals, between cve2_core/cve2_top/cve2_system and bus arbiter. 

To control MISR operation, start/stop, *specify write address? (optional)*, new CSR have to be implemented in cve2_cs_registers. The CSRs should be accessible in machine mode, *default mode on reset?*, lie in address range mentioned in standard, and have out signals routed to MISR.

When testing, Self-test libraries (probably load/store intermingled with others inst.) would apply test stimulus instructions to IF, that travel through the core for Load/store, MISR would generate sign for each operation based on its taps/width. MISR sign depends on current inputs and previous value, so in case any sign deviates from golden, the error would be carried forward to test end. 

At test end, *indicated by something (misr) somehow (interrupt/polling)?*, the signature has to be carried to an observable point, internal GPR / memory and written to the log (through sim_ctrl) . GPR requires access to register file / WB unit (experimental in manual) from MISR. Writing to memory requires sending data through bus arbiter to memory location.

### Implementing CSR
csrs are defined in module **cve2_csr**. There are 12b address width for CSRs, several (144) are instantiated in **cve2_cs_registers** but there is space for 4096. Address enumeration is defined in **cve2_pkg**, which are decoded in **cve2_cs_registers**.

## CSRs implemented
Implemented 3 CSRs misr_ctrl, misr_stat and misr_sig in **cve2_cs_registers**. Logic is simple. Priviledge level shouldn't be a concern since system automatically switches to machine mode on reset.

## Make and Simulate

### simple_system_common.c
Use a header file **simple_system_common.h** with custom functions definition including **DEV_WRITE** used to write single characters on sim console. 

## To do
* Try to simulate by printing results of moving values to custom CSRs.
* Review Lab assgn vdo and make notes.
* Check lab7 MISR.
* Understand how tools work from labs 4,5,6,7. 
* Understand build automation.