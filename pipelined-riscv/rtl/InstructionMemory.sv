`timescale 1ns / 1ps
module InstructionMemory 
( 
input  logic [31:0] pc_out, 
output logic [31:0] inst 
); 

logic [31:0] Mem[0:84];

initial begin
// ============ SETUP: base values, no hazards ============
Mem[0]  = 32'h00A00093; // addi x1, x0, 10        -- x1  = 10
Mem[1]  = 32'h01400113; // addi x2, x0, 20        -- x2  = 20
Mem[2]  = 32'h01E00193; // addi x3, x0, 30        -- x3  = 30
Mem[3]  = 32'h02800213; // addi x4, x0, 40        -- x4  = 40
Mem[4]  = 32'h0AB00293; // addi x5, x0, 171       -- x5  = 171
Mem[5]  = 32'h06400313; // addi x6, x0, 100       -- x6  = 100
Mem[6]  = 32'h0C800393; // addi x7, x0, 200       -- x7  = 200

// ============ FORWARD TEST 1: EX/MEM forward (0-instruction gap) ============
// Producer's result is only in EX_MEM when the consumer reaches EX -> must
// be forwarded straight from EX/MEM. No stall should occur here; if
// forwarding is broken, x10 comes out as 20 (x9 read as stale 0) instead of 31.
Mem[7]  = 32'h00108493; // addi x9, x1, 1         -- x9  = 11
Mem[8]  = 32'h00248533; // add  x10, x9, x2       -- x10 = 11+20 = 31  (needs EX/MEM fwd of x9)

// ============ FORWARD TEST 2: MEM/WB forward (1-instruction gap) ============
// Producer's result has moved on to MEM_WB by the time the consumer reaches
// EX -> must be forwarded from MEM/WB. If forwarding is broken, x13 comes
// out as 30 (x11 read as stale 0) instead of 55.
Mem[9]  = 32'h00510593; // addi x11, x2, 5        -- x11 = 25
Mem[10] = 32'h00000613; // addi x12, x0, 0        -- filler
Mem[11] = 32'h003586B3; // add  x13, x11, x3      -- x13 = 25+30 = 55  (needs MEM/WB fwd of x11)

// ============ LOAD-USE HAZARD: must STALL one cycle (forwarding can't fix this) ============
// The value loaded by `lw` doesn't exist until MEM completes, so the very
// next instruction reading x14 must be held for one bubble cycle; it is
// then satisfied by the MEM/WB forward path once the load reaches MEM_WB.
// Watch w_Stall/w_Bubble pulse high for exactly one cycle here.
Mem[12] = 32'h00102023; // sw   x1, 0(x0)         -- mem[0] = 10
Mem[13] = 32'h00002703; // lw   x14, 0(x0)        -- x14 = 10          <-- ID_EX_MemRead=1 next cycle
Mem[14] = 32'h002707B3; // add  x15, x14, x2      -- x15 = 10+20 = 30  <-- triggers Stall+Bubble for 1 cycle

// ============ FORWARD TEST 3: store-data forwarding (EX/MEM -> rs2 of SW) ============
// x20 is produced the instruction immediately before the store that uses it
// as the value to write to memory (rs2 forwarding path, not just rs1/ALU).
// If forwarding is broken, mem[1] gets stored as 0 instead of 77.
Mem[15] = 32'h04D00A13; // addi x20, x0, 77       -- x20 = 77
Mem[16] = 32'h01402223; // sw   x20, 4(x0)        -- mem[1] = 77       (needs EX/MEM fwd of x20 as store data)

// ============ LOAD-USE HAZARD #2: reload and immediately consume ============
// Second load-use case, confirming the stall+forward combo is repeatable and
// not a one-shot fluke. x22 should be 77 (10+20 doesn't apply here).
Mem[17] = 32'h00402A83; // lw   x21, 4(x0)        -- x21 = 77          <-- another load-use stall
Mem[18] = 32'h000A8B33; // add  x22, x21, x0      -- x22 = 77+0 = 77

// ============ CONTROL HAZARD - NOT TAKEN: must NOT flush anything ============
// x1=10, x2=20 -> not equal -> branch NOT taken. If flush logic is wrong and
// fires unconditionally on any branch (old buggy behaviour), x23/x24 would
// incorrectly come out as 0 instead of 55/66.
Mem[19] = 32'h00208863; // beq  x1, x2, 16        -- NOT taken (10 != 20)
Mem[20] = 32'h03700B93; // addi x23, x0, 55       -- must commit normally -> x23 = 55
Mem[21] = 32'h04200C13; // addi x24, x0, 66       -- must commit normally -> x24 = 66
Mem[22] = 32'h04D00C93; // addi x25, x0, 77       -- must commit normally -> x25 = 77 (would-be target if taken)
 
// ============ CONTROL HAZARD - TAKEN: must flush exactly 3 in-flight instrs ============
// Offset = 16 bytes = skip 3 instructions. Branch resolves in MEM, so by the
// time PCSrc goes high, 3 wrong-path instructions are already in flight
// (1 in EX, 1 in ID_EX-input/ID, 1 being fetched this cycle) - all 3 must be
// squashed to zero control (EX_MEM flush, ID_EX flush, IF_ID flush).
Mem[23] = 32'h00108863; // beq  x1, x1, 16        -- always taken (10 == 10)
Mem[24] = 32'h06F00D13; // addi x26, x0, 111      -- must be squashed (would enter EX_MEM)
Mem[25] = 32'h0DE00D93; // addi x27, x0, 222      -- must be squashed (would enter ID_EX)
Mem[26] = 32'h14D00E13; // addi x28, x0, 333      -- must be squashed (would enter IF_ID)
Mem[27] = 32'h1BC00E93; // addi x29, x0, 444      -- correct branch target -> x29 = 444
 
Mem[28] = 32'h0000006F; // jal x0, 0              -- halt (infinite self-loop)
 
end

always_comb
inst = Mem[pc_out[31:2]];
endmodule