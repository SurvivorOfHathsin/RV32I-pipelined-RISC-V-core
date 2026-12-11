# RV32I 5-Stage Pipelined RISC-V Processor Core

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Verilog](https://img.shields.io/badge/Language-Verilog%202012-blue.svg)](#)
[![Simulator](https://img.shields.io/badge/Simulation-Icarus%20Verilog-green.svg)](https://github.com/steveicarus/iverilog)
[![Waveform](https://img.shields.io/badge/Waveform-GTKWave-orange.svg)](https://gtkwave.sourceforge.net/)
[![ISA](https://img.shields.io/badge/ISA-RV32I%20Base-red.svg)](https://riscv.org/)

A classic **5-stage pipelined 32-bit RISC-V (RV32I)** processor core implemented from scratch in Verilog HDL. Built upon a verified single-cycle RV32I baseline, this architecture partitions execution across **IF, ID, EX, MEM, and WB** stages with hardware data forwarding, load-use hazard stalling, write-before-read register file bypass, and speculative branch/jump flushing.

---

## Pipeline Architecture Overview

![5-Stage Pipelined RV32I Datapath](./Images/Datapath.png)

### Key Architectural Features
* **5-Stage Synchronous Pipeline:** Dedicated pipeline stage registers (`if_id_reg.v`, `id_ex_reg.v`, `ex_mem_reg.v`, `mem_wb_reg.v`) with synchronous reset, stall enable, and `NOP` (`32'h0000_0013`) flush injection.
* **Data Hazard Forwarding (`forwarding_unit.v`):** Resolves Read-After-Write (RAW) dependencies without stalling by routing `EX/MEM` (`2'b10`) and `MEM/WB` (`2'b01`) results directly into ALU operands and store data paths.
* **Write-Before-Read Register File Bypass (`regfile.v`):** Internal combinational bypass when `WB` writes to the same register `ID` reads on the same clock edge.
* **Load-Use Hazard Detection (`hazard_unit.v`):** Detects `lw` dependencies in `EX`, freezes `PC` and `IF/ID` for 1 cycle, and injects a bubble into `ID/EX`.
* **Control Hazard Flushing:** Resolves conditional branches (`BEQ`, `BNE`, `BLT`, `BGE`, `BLTU`, `BGEU`), `JAL`, and `JALR` in `EX`, redirecting `PC` and flushing speculative instructions in `IF/ID` and `ID/EX`.

---

## Supported Instruction Set (RV32I)

* **R-Type ALU:** `ADD`, `SUB`, `AND`, `OR`, `XOR`, `SLL`, `SRL`, `SRA`, `SLT`, `SLTU`
* **I-Type ALU:** `ADDI`, `ANDI`, `ORI`, `XORI`, `SLTI`, `SLTIU`, `SLLI`, `SRLI`, `SRAI`
* **Loads & Stores:** `LW`, `LH`, `LB`, `LHU`, `LBU`, `SW`, `SH`, `SB`
* **Branches:** `BEQ`, `BNE`, `BLT`, `BGE`, `BLTU`, `BGEU`
* **Jumps & Upper Immediates:** `JAL`, `JALR`, `LUI`, `AUIPC`

---

## Project Structure

    RV32I-pipelined-RISC-V-core/
    │
    ├── RTL/
    │   ├── RISCVCORE.v          # Top-level 5-stage pipelined processor
    │   ├── pc.v                 # Program Counter with stall support
    │   ├── imem.v               # Instruction memory
    │   ├── if_id_reg.v          # IF/ID pipeline register (stall & NOP flush)
    │   ├── control.v            # Main instruction decoder
    │   ├── regfile.v            # 32x32 register file with WB internal bypass
    │   ├── immgen.v             # Sign-extended immediate generator
    │   ├── hazard_unit.v        # Load-use stall & bubble detection unit
    │   ├── id_ex_reg.v          # ID/EX pipeline register
    │   ├── forwarding_unit.v    # EX/MEM and MEM/WB data bypass controller
    │   ├── alu.v                # 32-bit ALU with signed/unsigned flags
    │   ├── branch_unit.v        # Branch condition evaluator & target adder
    │   ├── ex_mem_reg.v         # EX/MEM pipeline register
    │   ├── dmem.v               # Byte-addressable data memory
    │   ├── mem_wb_reg.v         # MEM/WB pipeline register
    │   └── program.hex          # Machine code test program (sum 1..5)
    │
    ├── Testbenches/
    │   └── TheTestbench.v       # Full-system pipeline verification testbench
    │
    ├── Images/
    │   ├── Datapath.png         # 5-stage pipelined architecture diagram
    │   ├── waveform_loop.png    # Loop execution & EX/MEM forwarding trace
    │   └── waveform_store.png   # Branch flush & final memory write trace
    │
    ├── LICENSE
    └── README.md

---

## Verification & Waveforms

Verified using **Icarus Verilog** and **GTKWave** running an unpadded algorithmic loop computing $\sum_{i=1}^{5} i = 15$ with back-to-back data dependencies and loop branches:

    PASS: sum(1..5) = 15 stored at mem[0]
    --- Register File Snapshot ---
      x0 = 0
      x1 = 6
      x2 = 15
      x3 = 6
      x4 = 0
      x5 = 0
      x6 = 0
      x7 = 0

### 1. Pipeline Execution & Data Forwarding (`forward_b = 10`)
![Pipeline Loop & Forwarding Waveform](./Images/waveform_loop.png)

### 2. Branch Flush & Data Memory Write (`mem[0] = 15`)
![Branch Flush & Memory Store Waveform](./Images/waveform_store.png)

---

## Simulation

    cd RTL
    iverilog -g2012 -o sim.out ..\Testbenches\TheTestbench.v RISCVCORE.v pc.v imem.v regfile.v immgen.v alu.v dmem.v branch_unit.v control.v if_id_reg.v id_ex_reg.v ex_mem_reg.v mem_wb_reg.v forwarding_unit.v hazard_unit.v
    vvp sim.out
    gtkwave tb_pipelined_core.vcd

## License

This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.