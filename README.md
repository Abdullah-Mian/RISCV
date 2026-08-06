# RISC-V RV32I CPU Cores in SystemVerilog — Single-Cycle & 5-Stage Pipelined

[![HDL](https://img.shields.io/badge/HDL-SystemVerilog-blue)](https://en.wikipedia.org/wiki/SystemVerilog)
[![ISA](https://img.shields.io/badge/ISA-RISC--V%20RV32I-orange)](https://riscv.org/)
[![Toolchain](https://img.shields.io/badge/Toolchain-Xilinx%20Vivado-critical)](https://www.xilinx.com/products/design-tools/vivado.html)
[![Pipeline](https://img.shields.io/badge/Pipeline-5--Stage%20%7C%20Hazard--Safe-success)](#-pipelined-riscv-5-stage)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Two complete, from-scratch RV32I CPU implementations written in synthesizable **SystemVerilog**, built as a hands-on computer-architecture / IC design learning project:

1. **[`single-cycle-riscv/`](single-cycle-riscv)** — a classic one-instruction-per-cycle RISC-V datapath (the "textbook" Patterson & Hennessy style core).
2. **[`pipelined-riscv/`](pipelined-riscv)** — the same ISA subset re-implemented as a **5-stage pipeline (IF → ID → EX → MEM → WB)** with a real **Hazard Detection Unit**, **operand Forwarding Unit**, and **branch-flush logic** — i.e. the actual hard part of CPU design.

Both cores are self-contained, simulate cleanly in **Xilinx Vivado**, and are written to be *read*, not just run — every module is small, single-purpose, and commented so it doubles as a teaching reference for anyone learning RISC-V microarchitecture, computer organization, or digital design.

> If you're studying **CS/CE computer architecture**, prepping for an **RTL / ASIC / FPGA design internship**, or just want to see how a RISC-V core actually gets built gate-by-gate in Verilog — this repo is for you. Star it, fork it, break it, extend it.

---

## Table of Contents

- [Why this repo exists](#why-this-repo-exists)
- [Repository structure](#repository-structure)
- [Single-Cycle RISC-V](#-single-cycle-riscv)
- [Pipelined RISC-V (5-Stage)](#-pipelined-riscv-5-stage)
- [Side-by-side comparison](#side-by-side-comparison)
- [ISA / instruction support](#isa--instruction-support)
- [How to simulate](#how-to-simulate)
- [Roadmap](#roadmap)
- [Background & acknowledgements](#background--acknowledgements)
- [Author](#author)
- [License](#license)

---

## Why this repo exists

Most people learn CPU design by reading about it. This repo is the **build-it-yourself** version: two working RV32I cores, designed from the ground up in SystemVerilog to internalize *why* pipelining needs hazard detection, *why* forwarding beats stalling, and *why* a single flush signal is not enough to make branches safe.

This project was completed as part of a hardware/IC-design training track and is the direct predecessor to a follow-up project re-implementing a **MIPS32 CPU on Quartus/VHDL**, synthesized and tested on an **Altera/Intel Cyclone IV E FPGA** — where a lot of the same datapath, control, and hazard-handling ideas resurfaced, confirming just how universal the classic 5-stage RISC pipeline pattern really is across ISAs and toolchains.

## Repository structure

```
RISCV/
├── single-cycle-riscv/          # One instruction per clock cycle
│   ├── rtl/                     # 18 synthesizable SystemVerilog modules
│   ├── sim/                     # Self-checking testbench
│   ├── vivado/                  # Saved waveform (.wcfg) for Vivado's simulator
│   └── README.md                # Deep-dive: datapath, control signals, ISA subset
│
├── pipelined-riscv/              # 5-stage pipeline + hazard unit + forwarding + flush
│   ├── rtl/                     # 22 synthesizable SystemVerilog modules
│   ├── sim/                     # Hazard-stress-test testbench
│   ├── vivado/                  # Saved waveform (.wcfg) for Vivado's simulator
│   └── README.md                # Deep-dive: pipeline stages, hazards, forwarding paths
│
├── LICENSE
└── README.md                     # you are here
```

---

## Single-Cycle RISC-V

**[→ Full write-up in `single-cycle-riscv/README.md`](single-cycle-riscv/README.md)**

A straightforward, correct-by-construction implementation of the RV32I single-cycle datapath: PC → Instruction Memory → Register File / Immediate Generator → ALU → Data Memory → Write-back, all resolved combinationally within one clock edge.

```mermaid
flowchart LR
    PC["PC"] --> IM["Instruction<br/>Memory"]
    IM --> CU["Control<br/>Unit"]
    IM --> RF["Register<br/>File"]
    IM --> IG["Immediate<br/>Generator"]
    RF --> ALU["ALU"]
    IG --> ALU
    CU --> ALU
    ALU --> DM["Data<br/>Memory"]
    ALU --> WB["Write-back<br/>Mux"]
    DM --> WB
    WB --> RF
    ALU -- "Zero flag" --> BR["Branch<br/>Adder"]
    BR --> PC
```

This is the baseline that makes the pipelined version's complexity worth appreciating — everything here just *works* because every instruction has the entire clock period to itself.

## Pipelined RISC-V (5-Stage)

**[→ Full write-up in `pipelined-riscv/README.md`](pipelined-riscv/README.md)**

The same ISA subset, restructured into a classic 5-stage pipeline with **full hazard support** — the part most student projects skip or get wrong:

```mermaid
flowchart LR
    IF["IF<br/>Fetch"] --> ID["ID<br/>Decode"]
    ID --> EX["EX<br/>Execute"]
    EX --> MEM["MEM<br/>Access"]
    MEM --> WB["WB<br/>Write-back"]

    HDU["Hazard Detection<br/>Unit"] -. stall / bubble .-> IF
    HDU -. stall / bubble .-> ID
    FWD["Forwarding<br/>Unit"] -. bypass .-> EX
    MEM -. "PCSrc / Flush" .-> IF
    MEM -. "PCSrc / Flush" .-> ID
    MEM -. "PCSrc / Flush" .-> EX
```

Implemented hazard mechanisms:

| Hazard type | Mechanism | Where it's resolved |
|---|---|---|
| **RAW (data) hazard** — ALU result needed by the next instruction | **Operand forwarding** (`ForwardingUnit.sv`) from EX/MEM and MEM/WB back into EX | 0-cycle penalty |
| **Load-use hazard** — value not ready until MEM completes | **1-cycle stall + bubble** (`HazardDetectionUnit.sv`), then forwarded from MEM/WB | 1-cycle penalty |
| **Control hazard** — branch outcome unknown until MEM | **Precise 3-instruction flush** (`IF_ID`/`ID_EX`/`EX_MEM` squashed) the exact cycle `PCSrc` resolves taken | resolved in MEM |

The testbench (`sim/PipelinedRiscV_tb.sv` + the hand-written program in `rtl/InstructionMemory.sv`) is a deliberate hazard gauntlet: it exercises EX/MEM forwarding, MEM/WB forwarding, back-to-back load-use stalls, a **not-taken** branch (must NOT flush), and a **taken** branch (must flush exactly 3 in-flight instructions) — see the inline comments in that file for the full walk-through.

## Side-by-side comparison

| | Single-Cycle | 5-Stage Pipelined |
|---|---|---|
| Instructions in flight | 1 | up to 5 |
| Clock period | Long (critical path = whole datapath) | Short (critical path = 1 stage) |
| Hazard handling needed | None | Forwarding, stalling, flushing |
| Control unit | 1 combinational block | Distributed + pipelined control regs |
| Register file writes | 1 per cycle, always current | Needs forwarding to stay correct |
| Branch resolution | Same cycle | Resolved in MEM → 3-instruction flush |
| Design complexity | Low | High (this is the point) |
| RTL modules | 18 | 22 |

## ISA / instruction support

Both cores decode the same RV32I subset (chosen to keep the control unit legible while covering every classic hazard case):

| Category | Instructions | Notes |
|---|---|---|
| R-type ALU | `add`, `sub`, `and`, `or`, `slt` | via `funct3`/`funct7` decode in `ALUControl.sv` |
| I-type ALU | `addi`, `ori`, `slti` | immediate operand path |
| Load / Store | `lw`, `sw` | word-aligned, byte-addressed |
| Branch | `beq` | resolved in MEM in the pipelined core |

This is intentionally a focused subset (rather than full RV32I/RV32IM) — it's enough to hit every classic hazard (RAW, load-use, control) while staying small enough to read end-to-end in an afternoon. Extending it (more branches, `jal`/`jalr`, `lui`/`auipc`, `slli`/`srli`, RV32M) is a natural next step — see [Roadmap](#roadmap).

## How to simulate

### Option A — Xilinx Vivado (used for original development/verification)

1. Create a new **RTL Project** in Vivado (no board/part required for behavioral sim).
2. Add every file in `single-cycle-riscv/rtl/` **or** `pipelined-riscv/rtl/` as *design sources* (not both projects at once — they're independent cores).
3. Add the matching `sim/*.sv` file as a *simulation source* and set it as the simulation top.
4. Run **Behavioral Simulation**. Optionally load the provided `vivado/*.wcfg` to restore the exact signal groups (PC, register file, hazard/forwarding signals) used during development.
5. Step through and watch `x`-registers in the waveform, or add `$display` calls in the testbench for a console trace.

### Option B — Any SystemVerilog simulator (Icarus Verilog / Verilator / ModelSim)

The RTL has no vendor primitives or IP cores, so it drops into any simulator that understands `logic`, `always_comb`/`always_ff`, and packed arrays:

```sh
# Example with Icarus Verilog (iverilog + vvp)
cd pipelined-riscv
iverilog -g2012 -o sim.out rtl/*.sv sim/PipelinedRiscV_tb.sv
vvp sim.out
```

## Roadmap

- [ ] Full RV32I coverage (`jal`, `jalr`, remaining branches, `lui`/`auipc`, shifts, `lb`/`lh`/`sb`/`sh`)
- [ ] Branch prediction (static or 1-bit dynamic) to cut the pipeline's branch penalty
- [ ] Instruction/data cache
- [ ] Wishbone or AXI-Lite wrapper around the memory interfaces for SoC integration
- [ ] Formal verification / assertion-based testbench (SVA)
- [ ] Synthesis + timing/area reports on a real FPGA target

## Background & acknowledgements

This project was built during an FPGA/RTL/IC-design training track under the **PSEB (Pakistan Software Export Board) Inspire Program**, which funds hands-on hardware-design training for engineers in Pakistan. Grateful for the opportunity to turn textbook computer-architecture theory into working, simulated silicon-adjacent RTL.

Immediately after this, I re-implemented a **MIPS32 core in VHDL** targeting **Quartus Prime**, synthesized and tested on a physical **Altera/Intel Cyclone IV E** FPGA board — and found the same core ideas (pipeline registers, hazard detection, forwarding, control/datapath separation) showing up again almost 1:1, just in a different HDL and toolchain. That project — plus ongoing exploration of on-chip interconnects (**Wishbone**, **AXI**) — is the next step in this journey.

## Author

**Abdullah Mian**
🔗 LinkedIn: [linkedin.com/in/abdmian](https://www.linkedin.com/in/abdmian)

If you're working on RISC-V, FPGA/ASIC design, or computer architecture and want to compare notes, connect on LinkedIn — always happy to talk RTL, pipelines, and interconnects (Wishbone/AXI and beyond).

## License

Released under the [MIT License](LICENSE) — use it, fork it, learn from it, build your own core on top of it.
