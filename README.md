# MISR-Based Built-In Self-Test (BIST) for RISC-V (`cve2`)

[![Architecture](https://img.shields.io/badge/Architecture-RISC--V%20(RV32)-blue.svg)]()
[![HDL](https://img.shields.io/badge/Language-SystemVerilog%20%2F%20RISC--V%20Assembly-orange.svg)]()
[![EDA Tools](https://img.shields.io/badge/EDA-Synopsys%20VCS%20%7C%20VC%20Z01X-green.svg)]()

## Overview

This repository contains the RTL design, firmware, and verification environment for integrating a programmable, 32-bit **Multiple Input Shift Register (MISR)** hardware IP into the OpenHW Group **`cve2` RISC-V core**. 

Designed for hardware functional testing and Software-Based Self-Test (SBST) workflows, the MISR non-intrusively monitors internal processor bus transactions (Instruction Fetches, Data Loads, and Data Stores) and compresses them into a deterministic 32-bit hardware signature. By executing Software Test Libraries (STLs) on the core and comparing the resulting MISR signature against a golden reference, hardware faults can be detected rapidly without massive test-vector storage overhead.

---

## Key Features

* **Synthesizable 32-bit MISR IP:** Implements a parallel-input Linear Feedback Shift Register (LFSR) using XNOR feedback taps at `[31, 21, 1, 0]` to minimize fault-masking probability.
* **Memory-Mapped Custom CSR Interface:** Controlled natively via RISC-V Machine-Mode Control and Status Registers (`0x7C3` and `0x7C4`), allowing software payloads to dynamically start, stop, configure, and read signatures on the fly.
* **Selective Bus Monitoring:** Configurable via control register bitmasks to independently sign Instruction Fetches (`IF`), Data Stores (`ST`), Data Loads (`LD`), or all bus operations simultaneously.
* **End-to-End Verification & Fault Simulation:** Includes RTL and gate-level logic simulation flows (Synopsys VCS) alongside an automated fault injection and coverage campaign (Synopsys VC Z01X).

---

## System Architecture

The MISR IP is integrated directly inside the `cve2_core` hierarchy, tapping the interface signals between the core pipeline stages (`cve2_if_stage`, `cve2_load_store`) and the system memory (`SRAM`), while exposing control and observation ports to `cve2_cs_registers`.

```text
+-----------------------------------------------------------------------+
|                              cve2_system                              |
|  +-----------------------------------------------------------------+  |
|  |                              SRAM                               |  |
|  +-----------------------------------------------------------------+  |
|               ^                                     ^                 |
|               | (Instruction Bus)                   | (Data Bus)      |
|               v                                     v                 |
|  +-----------------------------------------------------------------+  |
|  |                            cve2_top                             |  |
|  |  +-----------------------------------------------------------+  |  |
|  |  |                         cve2_core                         |  |  |
|  |  |                                                           |  |  |
|  |  |  +---------------+      +--------+      +--------------+  |  |  |
|  |  |  | cve2_if_stage |----->|  MISR  |<-----| cve2_load_   |  |  |  |
|  |  |  +---------------+      |  (IP)  |      |    store     |  |  |  |
|  |  |                         +--------+      +--------------+  |  |  |
|  |  |                           ^    |                          |  |  |
|  |  |             (csr_ctrl_i)  |    | (csr_sign_o)             |  |  |
|  |  |                           |    v                          |  |  |
|  |  |                   +-------------------+                   |  |  |
|  |  |                   | cve2_cs_registers |                   |  |  |
|  |  |                   |  - misr_ctrl_csr  |                   |  |  |
|  |  |                   |  - misr_sign_csr  |------------------>|-----> misr_sig_csr_o
|  |  |                   +-------------------+                   |  |  |
|  |  +-----------------------------------------------------------+  |  |
|  +-----------------------------------------------------------------+  |
+-----------------------------------------------------------------------+
```

### Custom Control & Status Registers (CSRs)
In accordance with the RISC-V privileged specification, the `0x7C0–0x7FF` address space is utilized for custom Machine-Mode read/write CSRs within `cve2_pkg` and `cve2_cs_registers`:

| CSR Name | Address | Access | Description |
| :--- | :--- | :--- | :--- |
| **`CSR_MISRCTRL`** | `0x7C3` | M-Mode R/W | Configures operating mode and enables/disables signature compression. |
| **`CSR_MISRSIG`** | `0x7C4` | M-Mode R/W | Exposes the current 32-bit compressed MISR signature to software. |

### MISR Control Modes (`CSR_MISRCTRL`)
Bit `0` acts as the master enable (`misr_start`). When asserted, the internal decoder routes the following bus signals into the XNOR compression network:

| Control Value | Mode | Monitored Signals | Trigger Condition |
| :--- | :--- | :--- | :--- |
| `0x0000_0000` | **Disabled** | None (Holds current state) | `misr_start == 0` |
| `0x0000_0003` | **Instruction Fetch (IF)** | `instr_addr_i ^ instr_rdata_i` | `instr_req_i` |
| `0x0000_0005` | **Data Store (ST)** | `data_addr_i ^ data_wdata_i` | `data_req_i && data_we_i` |
| `0x0000_0009` | **Data Load (LD)** | `data_addr_i ^ data_rdata_i` | `data_req_i && !data_we_i` |
| `0x0000_000F` | **All Bus Ops (IF/LD/ST)** | `instr_addr_i ^ instr_rdata_i ^ data_addr_i ^ data_wdata_i ^ data_rdata_i` | `instr_req_i \|\| data_req_i` |

---

## Repository Structure

```text
├── rtl/                  # Modified cve2 SystemVerilog source files and misr.sv IP
├── sbst/                 # Software Test Library (STL) assembly/C sources, linker script, and Makefile
├── syn/                  # Logic synthesis scripts (run_syn.sh)
├── tb/                   # Testbench environment and simulation execution scripts
├── fsim/                 # Fault simulation setup (config.sff, faults.sff, strobe.sv, fsim.tcl)
└── run/                  # Simulation outputs and VC Z01X fault coverage reports
```

---

## Getting Started

### Prerequisites
* **RISC-V GNU Toolchain** (`riscv32-unknown-elf-gcc`) for compiling the SBST payload.
* **Synopsys VCS** for RTL and Gate-Level logic simulation (and Verdi for waveform debugging).
* **Synopsys VC Z01X** for fault injection and coverage grading.

### 1. Build the Software Test Library (SBST)
Navigate to the `sbst/` directory to compile the RISC-V assembly test routines (`sbst.S`) and generate the memory initialization file (`sbst.vmem`) loaded into the simulated SRAM:
```bash
cd sbst
make
```

### 2. Run Logic Simulation (RTL & Gate-Level)
Move to the `tb/` directory to execute the RTL functional simulation:
```bash
cd ../tb
./run_sim_rtl.sh
```
*(Optional)* To run gate-level simulation, synthesize the design first and invoke the gate-level script:
```bash
../syn/run_syn.sh
./run_sim_gate.sh
```
*(Tip: Append `-gui` to the `./simv` invocation inside the scripts to inspect waveforms in Synopsys Verdi).*

### 3. Run Fault Simulation
To evaluate the fault detection effectiveness of the STL using Synopsys VC Z01X:
```bash
cd ../tb
./run_fsim.sh
```
The campaign manager executes `fsim/fsim.tcl`, injects stuck-at faults (`NA [0,1]`) defined in `fsim/faults.sff`, compares the MISR signature observation point via `fsim/strobe.sv`, and outputs the hierarchical coverage report to `run/fsim_v.rpt`.

---

## Software Usage Example

The MISR is controlled directly from RISC-V assembly or inline C using standard `csrw` and `csrr` instructions:

```assembly
# 1. Activate MISR to sign all bus transactions (IF, LD, ST)
li   t1, 0xF
csrw 0x7C3, t1          # Write 0xF to CSR_MISRCTRL

# 2. Execute Software Test Library (STL) workload
sb   x3, 0(x1)          # Store byte
sh   x3, 4(x1)          # Store halfword
sw   x3, 8(x1)          # Store word
lb   x5, 0(x1)          # Load byte
lh   x6, 4(x1)          # Load halfword
lw   x7, 8(x1)          # Load word

# 3. Halt MISR and retrieve the final compressed signature
csrw 0x7C3, x0          # Disable MISR
csrr t3, 0x7C4          # Read 32-bit signature from CSR_MISRSIG
sw   t3, 4(x1)          # Store signature to memory for verification
```

---

## Experimental Results

### Logic Simulation Output
During RTL simulation, `$monitor` tracks the live compression of bus transactions into the signature register until the software test routine completes:
```text
[$monitor] time=0       MISR=00000001
[$monitor] time=2460000 MISR=00400005
[$monitor] time=2500000 MISR=16a19add
[$monitor] time=2540000 MISR=3854af73
...
[$monitor] time=2880000 MISR=39b2b7f5
Terminating simulation by software request.
```

### Fault Simulation Summary (`load_store_unit_i`)
Evaluating a baseline Load/Store SBST routine targeting **4,574** stuck-at faults inside the `cve2` Load-Store Unit (`load_store_unit_i`) yielded the following coverage metrics in VC Z01X:

| Metric | Fault Count | Percentage |
| :--- | :--- | :--- |
| **Total Faults** | 4,574 | 100.00% |
| **Testable Faults** | 4,478 | 97.90% |
| **Untestable Unused (UU)** | 96 | 2.10% |
| **Observed (ON)** | 2,249 | **50.22%** *(Observational Coverage)* |
| **Not Observed / Not Controlled** | 2,229 | 49.78% |

---

## Future Improvements

* **Parameterized Tap Interface:** Refactor the MISR data input into a parameterized packed array to easily tap additional internal pipeline signals across `cve2_core` (such as the ALU and decoder) without modifying top-level port lists.
* **Configurable Signature Width:** Extend `SIGNATURE_WIDTH` from 32-bit to 64-bit to further reduce aliasing/masking probabilities during long SBST execution runs.
* **Expanded STL Coverage:** Develop targeted arithmetic and control-flow test routines to raise observational fault coverage across the entire core beyond the Load-Store Unit.
