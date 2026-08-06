# 5-Stage Pipelined RISC-V (RV32I) — with Hazard Detection, Forwarding & Precise Flush

A 5-stage (`IF` → `ID` → `EX` → `MEM` → `WB`) RV32I CPU in synthesizable SystemVerilog, built on top of the [single-cycle core](../single-cycle-riscv) in this repo. This is the version that actually deals with the hard part of pipelining: **keeping results correct while multiple instructions are in flight at once.**

## Pipeline overview

```mermaid
flowchart LR
    IF["IF<br/>InstructionFetch.sv"] -->|"IF_ID"| ID["ID<br/>InstructionDecode.sv"]
    ID -->|"ID_EX"| EX["EX<br/>InstructionExecute.sv"]
    EX -->|"EX_MEM"| MEM["MEM<br/>MEM.sv"]
    MEM -->|"MEM_WB"| WB["WB<br/>(mux)"]
    WB -.->|"register write-back"| ID

    HDU["HazardDetectionUnit"] -.load-use detect.-> ID
    HDU -.stall PC/IF_ID, bubble ID_EX.-> IF
    FU["ForwardingUnit"] -.ForwardA/B.-> EX
    MEM -.EX_MEM.-> FU
    WB -.MEM_WB.-> FU
    MEM -.PCSrc / Flush.-> IF
    MEM -.PCSrc / Flush.-> ID
    MEM -.PCSrc / Flush.-> EX
```

Every pipeline boundary (`IF_ID`, `ID_EX`, `EX_MEM`, `MEM_WB`) is its own module — see `rtl/`. Control signals are carried down the pipeline packed as small buses (`WE = {MemtoReg, RegWrite}`, `M = {Branch, MemRead, MemWrite}`, `EX = {ALUSrc, ALUOp[1:0]}`) rather than as separate wires, which keeps every pipeline register module short and uniform.

## Hazards handled

### 1. Data hazards (RAW) → resolved with forwarding, zero stall cycles

`ForwardingUnit.sv` compares the two source registers of the instruction about to enter EX against the destinations of the instructions currently in `EX_MEM` and `MEM_WB`. If either matches (and that stage will actually write the register), the ALU/store-data operand is bypassed straight from the pipeline register instead of the (stale) register-file read:

```
2'b00 → no hazard   → use ID_EX register-file read data
2'b10 → forward EX/MEM → freshest available value (highest priority)
2'b01 → forward MEM/WB → older value, used when EX/MEM doesn't match
```

### 2. Load-use hazard → resolved with a 1-cycle stall + bubble

A load's data isn't available until it reaches `MEM` — forwarding from `EX_MEM` would grab the *address*, not the loaded value. `HazardDetectionUnit.sv` detects "instruction in `ID_EX` is a load, and the instruction currently in `ID` needs that same destination register", and for exactly one cycle:
- freezes the `PC` and `IF_ID` register (`Stall`)
- injects an all-zero control bubble into `ID_EX` (`Bubble`)

By the next cycle, the loaded value has reached `MEM_WB` and is forwarded normally via the `2'b01` path.

### 3. Control hazard (branches) → resolved with a precise 3-instruction flush

Branches (`beq`) resolve in `MEM` (`ANDGate` combining `Branch` and the ALU's `Zero` flag, inside `MEM.sv`), which means by the time a taken branch is known, **three younger instructions are already in flight**: one in `EX`, one in `ID`/entering `ID_EX`, and one just fetched into `IF_ID`. The single `w_Flush` signal (`= PCSrc`) squashes all three the instant the branch resolves:

| In-flight instruction | Squashed via |
|---|---|
| Currently in `EX` (about to latch into `EX_MEM`) | `bub_EX_WE` / `bub_EX_M` forced to zero before `EX_MEM` |
| Currently in `ID` (about to latch into `ID_EX`) | `bub_ID_WE` / `bub_ID_M` / `bub_ID_IDEX` forced to zero before `ID_EX` |
| Currently being fetched into `IF_ID` | `IF_ID.flush` clears the fetched instruction to a NOP |

A subtlety handled explicitly in `PipelinedRiscV.sv`: a **stall and a flush can be pending in the same cycle** (a load-use hazard immediately followed by a branch). Flush always wins — `w_PC_IF_ID_Stall = w_Stall && !w_Flush` — so a doomed, about-to-be-squashed instruction can never incorrectly freeze the PC.

## Module map (`rtl/`)

| Module | Role |
|---|---|
| `InstructionFetch.sv` | PC register, +4 adder, PCSrc mux, instruction memory read |
| `IF_ID.sv` | IF/ID pipeline register — supports `stall` and `flush` |
| `InstructionDecode.sv` | Register file read, immediate generation, control decode |
| `HazardDetectionUnit.sv` | Load-use detector → `Stall` / `Bubble` |
| `ID_EX.sv` | ID/EX pipeline register |
| `ForwardingUnit.sv` | RAW-hazard detector → `ForwardA` / `ForwardB` select lines |
| `InstructionExecute.sv` | ALU, ALU-control, branch-target adder, forwarding muxes |
| `EX_MEM.sv` | EX/MEM pipeline register — supports flush |
| `MEM.sv` | Data memory access + branch resolution (`PCSrc` generation) |
| `MEM_WB.sv` | MEM/WB pipeline register |
| `RegisterFile.sv`, `ALU.sv`, `ALUControl.sv`, `ImmGen.sv`, `DataMemory.sv`, `ControlUnit.sv`, `Adder.sv`, `mux.sv`, `SHLL.sv`, `ANDGate.sv`, `pc.sv` | Shared datapath primitives (same role as in the single-cycle core) |
| `PipelinedRiscV.sv` | Top-level module wiring all five stages + hazard/forwarding units together |

## Instructions supported

Same RV32I subset as the single-cycle core — `add`/`sub`/`and`/`or`/`slt` (R-type), `addi`/`ori`/`slti` (I-type), `lw`, `sw`, `beq` — chosen specifically because it's just enough surface area to hit every classic hazard case without extra ISA noise.

## Test program — a hazard gauntlet

`rtl/InstructionMemory.sv` is not a "normal" program — it's a deliberately constructed stress test, with inline comments explaining exactly what each block proves:

1. **Setup** — base values in `x1`–`x7`, no hazards.
2. **EX/MEM forwarding** — consume a value produced by the *immediately preceding* instruction (0-instruction gap). Expects `x10 = 31`.
3. **MEM/WB forwarding** — consume a value produced 2 instructions back (1-instruction gap). Expects `x13 = 55`.
4. **Load-use hazard #1** — `lw` immediately followed by a dependent `add`; must stall exactly one cycle. Expects `x15 = 30`.
5. **Store-data forwarding** — forward a value into the *rs2/store-data* path of `sw`, not just the ALU. Expects `mem[1] = 77`.
6. **Load-use hazard #2** — repeat of case 4 to confirm it isn't a one-shot fluke. Expects `x22 = 77`.
7. **Branch not-taken** — must **not** flush anything downstream. Expects `x23 = 55`, `x24 = 66`.
8. **Branch taken** — must flush **exactly 3** in-flight instructions (`x26`, `x27`, `x28` must never commit) and land on the correct target. Expects `x29 = 444`.
9. Infinite self-loop halt.

If forwarding, stalling, or flushing is broken, this program will produce visibly wrong register values at a very specific point — making it a good regression test if you extend the design.

## Simulating

```sh
cd pipelined-riscv
iverilog -g2012 -o sim.out rtl/*.sv sim/PipelinedRiscV_tb.sv
vvp sim.out
```

Or open in **Vivado**: create a project, add everything in `rtl/` as design sources and `sim/PipelinedRiscV_tb.sv` as the simulation source, run Behavioral Simulation, and optionally load `vivado/PipelinedRiscV_tb_behav.wcfg` to restore the original signal groupings (PC, hazard signals, forwarding selects, register file). Watch `w_Stall`, `w_Bubble`, `w_ForwardA/B`, and `w_Flush` pulse exactly where the test-program comments say they should.
