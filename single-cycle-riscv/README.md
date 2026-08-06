# Single-Cycle RISC-V (RV32I)

A classic single-cycle RV32I CPU written in synthesizable SystemVerilog. Every instruction fetches, decodes, executes, accesses memory, and writes back within **one clock cycle** — no pipeline registers, no hazards, no forwarding. This is the reference/baseline design that the [5-stage pipelined core](../pipelined-riscv) builds on.

## Datapath

```mermaid
flowchart LR
    subgraph PC_STAGE[" "]
        PC["PC register<br/>(pc.sv)"]
        ADD4["PC + 4<br/>(Adder.sv)"]
        MUXPC["PCSrc Mux<br/>(mux.sv)"]
    end

    PC --> IM["Instruction<br/>Memory"]
    PC --> ADD4
    IM --> CU["Control Unit"]
    IM -->|"rs1, rs2, rd"| RF["Register<br/>File"]
    IM --> IG["Immediate<br/>Generator"]

    RF -->|"RegOut1"| ALU["ALU"]
    RF -->|"RegOut2"| MUXALU["ALUSrc Mux"]
    IG --> MUXALU
    MUXALU --> ALU
    CU -->|"ALUOp"| ALUC["ALU Control"]
    ALUC --> ALU

    ALU -->|"ALUResult"| DM["Data Memory"]
    ALU --> MUXWB["MemtoReg Mux"]
    DM --> MUXWB
    MUXWB -->|"WriteData"| RF

    ALU -->|"Zero"| AND["AND Gate"]
    CU -->|"Branch"| AND
    AND -->|"PCSrc"| MUXPC
    IG --> SHL["<< 1"]
    SHL --> BADD["PC + ImmShift<br/>(Branch Adder)"]
    PC --> BADD
    BADD --> MUXPC
    ADD4 --> MUXPC
    MUXPC --> PC
```

## Module map (`rtl/`)

| Module | Role |
|---|---|
| `pc.sv` | Program counter register |
| `Adder.sv` | Generic 32-bit adder (used for PC+4 and branch target) |
| `mux.sv` | Generic 2:1 mux (PCSrc, ALUSrc, MemtoReg) |
| `instructionMemory.sv` | ROM holding the test program (word-addressed) |
| `ControlUnit.sv` | Decodes `opcode` → `{Branch, MemRead, MemtoReg, MemWrite, ALUSrc, RegWrite, ALUOp}` |
| `RegisterFile.sv` | 32×32-bit register file, `x0` hardwired to zero, synchronous write |
| `ImmGen.sv` | Sign-extends I/S/B-type immediates from the instruction word |
| `ALUControl.sv` | Combines `ALUOp` + `funct3`/`funct7` → 4-bit ALU opcode |
| `ALU.sv` | `add`, `sub`, `and`, `or`, `slt`, plus a `Zero` flag for branches |
| `SHLL.sv` | Left-shift-by-1 (branch immediate ×2) |
| `ANDGate.sv` | `Branch AND Zero` → `PCSrc` |
| `DataMemory.sv` | 1024-word synchronous-write / combinational-read data RAM |
| `SingleCycleRiscV.sv` | Top-level module wiring everything above together |

## Instructions supported

| Type | Instructions | Opcode |
|---|---|---|
| R-type | `add`, `sub`, `and`, `or`, `slt` | `0110011` |
| I-type ALU | `addi`, `ori`, `slti` | `0010011` |
| Load | `lw` | `0000011` |
| Store | `sw` | `0100011` |
| Branch | `beq` | `1100011` |

## Test program

`rtl/instructionMemory.sv` contains a hand-assembled program that sums a 5-element array (`{10, 20, 30, 40, 50}`) stored in data memory, using a `beq`-based loop (there's no `jal` in this control unit, so the unconditional "jump back to loop top" is implemented as `beq x0, x0, LOOP`). The expected result, **150**, is written to data memory address 20 at the end, and the program then halts in a `beq x0, x0, HALT` self-loop.

## Simulating

```sh
cd single-cycle-riscv
iverilog -g2012 -o sim.out rtl/*.sv sim/SingleCycleRiscV_tb.sv
vvp sim.out
```

Or open in **Vivado**: create a project, add everything in `rtl/` as design sources and `sim/SingleCycleRiscV_tb.sv` as the simulation source, run Behavioral Simulation, and optionally load `vivado/SingleCycleRiscV_tb_behav.wcfg` to restore the original signal groupings. Watch data memory address `20` (word index `5`) settle to `150`.
