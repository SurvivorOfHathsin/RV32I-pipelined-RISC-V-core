# RV32I 5-Stage Pipelined RISC-V Processor Core

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Verilog](https://img.shields.io/badge/Language-Verilog%202012-blue.svg)](#)
[![FPGA](https://img.shields.io/badge/FPGA-Xilinx%20Artix--7-purple.svg)](#)
[![Simulator](https://img.shields.io/badge/Simulation-Icarus%20Verilog-green.svg)](https://github.com/steveicarus/iverilog)
[![ISA](https://img.shields.io/badge/ISA-RV32I%20Base-red.svg)](https://riscv.org/)

A **5-stage pipelined 32-bit RISC-V (RV32I)** processor core implemented from scratch in Verilog HDL and validated on physical **Xilinx Artix-7 (`XC7A35TFTG256-1`)** FPGA silicon. Built upon a verified single-cycle RV32I baseline, this architecture partitions execution across **IF, ID, EX, MEM, and WB** stages with full data forwarding, load-use hazard stalling, write-before-read register file bypass, speculative branch/jump flushing, and a memory-mapped UART peripheral.

---

## Pipeline Architecture Overview

![5-Stage Pipelined Datapath](./Images/Datapath.png)

### Key Architectural Features
* **5-Stage Synchronous Pipeline:** Dedicated stage barriers (`if_id_reg.v`, `id_ex_reg.v`, `ex_mem_reg.v`, `mem_wb_reg.v`) with synchronous reset, stall enable, and NOP (`32'h0000_0013`) flush injection.
* **Data Hazard Forwarding (`forwarding_unit.v`):** Resolves Read-After-Write (RAW) dependencies without stalling by routing EX/MEM (`2'b10`) and MEM/WB (`2'b01`) results directly into ALU operands and store data paths.
* **Write-Before-Read Register Bypass (`regfile.v`):** Combinational internal forwarding when WB writes to the same register ID is reading on the same clock edge.
* **Load-Use Hazard Detection (`hazard_unit.v`):** Detects `lw` dependencies in EX, freezes PC and IF/ID for 1 cycle, and injects a bubble into ID/EX.
* **Control Hazard Flushing:** Resolves conditional branches (`BEQ`, `BNE`, `BLT`, `BGE`, `BLTU`, `BGEU`), `JAL`, and `JALR` in Execute, redirecting PC and flushing speculative instructions in IF/ID and ID/EX.
* **Memory-Mapped UART (`uart_tx.v`):** 115,200-baud transmitter mapped to `0x1000_0000` (TX data) and `0x1000_0004` (busy status flag) in the MEM stage.

---

## FPGA Deployment & Hardware Verification (Artix-7)

The 5-stage pipelined core was synthesized, placed, routed, and validated on a **Helix Artix-7 (`XC7A35TFTG256-1`)** FPGA board running at **50 MHz** (divided from the 100 MHz onboard oscillator on `Pin P10` via a `BUFG`-buffered clock divider, with slide switch reset on `Pin F4`).

### Live UART Execution (`COM20` @ 115,200 Baud)
Running a bare-metal RISC-V Fibonacci benchmark ($F(10) = 55$) with full data forwarding and zero NOP stalls, the processor computes the sequence in hardware registers, converts the result to ASCII digits, verifies the result via conditional branching, and streams live status over USB-UART (`Pin T12`):

    RV32I @ 50MHz | Fib(10)=55 [PASS]

![FPGA UART Output](./Images/fpga_uart_demo.png)

### Post-Implementation Resource, Timing & Power Summary

| Metric | Result | Capacity / Margin |
|---|---|---|
| **Target Device** | Xilinx Artix-7 `XC7A35TFTG256-1` | — |
| **Operating Clock** | `50.0 MHz` (`20.00 ns` period) | Closed timing (`0` failed routes) |
| **Max Frequency ($F_{\max}$)** | **`65.15 MHz`** | Setup WNS = **`+4.651 ns`**, Hold WHS = **`+0.034 ns`** |
| **Slice LUTs** | **`3,293`** / `20,800` | `15.83%` |
| **Slice Registers (FFs)** | **`1,148`** / `41,600` | `2.76%` |
| **Total On-Chip Power** | **`0.115 W`** (`115 mW`) | Vivado Post-Implementation |

![Vivado Implementation Summary](./Images/vivado_summary.png)

### Placed & Routed FPGA Floorplan

![Artix-7 Floorplan and Module Utilization](./Images/fpga_floorplan.png)

---

## RTL Simulation & Waveforms

Prior to FPGA synthesis, the core was verified cycle-by-cycle in **Icarus Verilog** and **GTKWave** executing an unpadded iterative loop ($\sum_{i=1}^{5} i = 15$):

### 1. Loop Execution & EX/MEM Data Forwarding
Trace showing `forward_b` asserting `10` to bypass back-to-back ALU dependencies without stalling:

![Loop Waveform](./Images/waveform_loop.png)

### 2. Speculative Branch Flush & Data Memory Writeback
Trace showing `if_id_flush` clearing wrong-path instructions when `bge` is taken, followed by `mem_write` latching `15` into data memory address `0x0`:

![Store Waveform](./Images/waveform_store.png)

---

## Supported Instruction Set Architecture (RV32I)

| Category | Instructions |
|---|---|
| **R-Type ALU** | `ADD`, `SUB`, `SLL`, `SLT`, `SLTU`, `XOR`, `SRL`, `SRA`, `OR`, `AND` |
| **I-Type ALU** | `ADDI`, `SLTI`, `SLTIU`, `XORI`, `ORI`, `ANDI`, `SLLI`, `SRLI`, `SRAI` |
| **Loads** | `LB`, `LH`, `LW`, `LBU`, `LHU` (signed and zero-extended) |
| **Stores** | `SB`, `SH`, `SW` (byte, halfword, and word writes) |
| **Branches** | `BEQ`, `BNE`, `BLT`, `BGE`, `BLTU`, `BGEU` |
| **Jumps & Upper Imm** | `JAL`, `JALR`, `LUI`, `AUIPC` |

---

## Repository Structure

    RV32I-pipelined-RISC-V-core/
    ├── constraints/
    │   └── helix_artix7.xdc        # Artix-7 pin mappings (P10 clk, F4 rst, T12 UART)
    ├── Images/
    │   ├── Datapath.png            # 5-stage pipelined architecture schematic
    │   ├── fpga_floorplan.png      # Vivado XC7A35T floorplan & module utilization
    │   ├── fpga_uart_demo.png      # Live COM20 UART hardware verification output
    │   ├── vivado_summary.png      # Vivado post-implementation timing & power summary
    │   ├── waveform_loop.png       # GTKWave forwarding & loop trace
    │   └── waveform_store.png      # GTKWave branch flush & store trace
    ├── RTL/
    │   ├── RISCVCORE.v             # Top-level 5-stage pipelined core + 50 MHz BUFG divider
    │   ├── alu.v                   # 32-bit ALU with signed/unsigned comparison flags
    │   ├── branch_unit.v           # Branch condition resolver & target calculator
    │   ├── control.v               # Main instruction decoder & control matrix
    │   ├── dmem.v                  # Byte-addressable data memory
    │   ├── ex_mem_reg.v            # EX/MEM pipeline stage register
    │   ├── forwarding_unit.v       # EX/MEM and MEM/WB RAW hazard bypass logic
    │   ├── hazard_unit.v           # Load-use stall & bubble injection controller
    │   ├── id_ex_reg.v             # ID/EX pipeline stage register
    │   ├── if_id_reg.v             # IF/ID pipeline stage register
    │   ├── imem.v                  # Word-addressed instruction memory
    │   ├── immgen.v                # Immediate generator (I, S, B, U, J formats)
    │   ├── mem_wb_reg.v            # MEM/WB pipeline stage register
    │   ├── pc.v                    # Program counter with stall support
    │   ├── program.hex             # Bare-metal Fibonacci F(10)=55 UART benchmark
    │   ├── regfile.v               # 32x32-bit register file with write-before-read bypass
    │   └── uart_tx.v               # 115,200-baud memory-mapped UART transmitter
    ├── Testbenches/
    │   └── TheTestbench.v          # System verification testbench
    ├── LICENSE                     # MIT License
    └── README.md

---

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
