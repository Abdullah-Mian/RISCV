`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: HazardDetectionUnit
// Description: Combinational load-use stall detector. Forwarding (see
//              ForwardingUnit.sv) resolves every ordinary RAW hazard, and
//              control hazards are now handled precisely by a dedicated flush
//              signal (w_Flush = PCSrc) in PipelinedRiscV.sv rather than by
//              this unit - so the only thing left here is the one hazard
//              forwarding cannot fix: load-use.
//
//                - Stall  : freeze PC and IF_ID for one cycle (load-use only)
//                - Bubble : force a NOP into ID_EX (load-use only)
//
//              rs1/rs2 comparisons are gated by opcode (usesRs1/usesRs2) so
//              that I-type/load immediate bits sitting where rs2 would be
//              never cause a false-positive hazard.
//////////////////////////////////////////////////////////////////////////////////

module HazardDetectionUnit(
    input logic [31:0] IF_ID_Inst,

    input logic [4:0]  ID_EX_rd,
    input logic        ID_EX_MemRead,  // instruction currently in EX is a load

    output logic Stall,   // freeze PC + IF_ID (load-use only)
    output logic Bubble   // force a NOP into ID_EX (load-use only)
    );

    logic [4:0] rs1, rs2;
    logic [6:0] opcode;
    logic usesRs1, usesRs2;
    logic LoadUseHazard;

    assign rs1    = IF_ID_Inst[19:15];
    assign rs2    = IF_ID_Inst[24:20];
    assign opcode = IF_ID_Inst[6:0];

    assign usesRs1 = (opcode==7'b0110011) || (opcode==7'b0010011) || (opcode==7'b0000011) ||
                      (opcode==7'b0100011) || (opcode==7'b1100011);
    assign usesRs2 = (opcode==7'b0110011) || (opcode==7'b0100011) || (opcode==7'b1100011);

    // Producer is a load currently in EX (ID_EX), and the instruction
    // currently in ID (about to enter EX next cycle, where it would need
    // the value combinationally) reads that same destination register.
    assign LoadUseHazard = ID_EX_MemRead && (ID_EX_rd != 5'd0) &&
                           ((usesRs1 && ID_EX_rd == rs1) ||
                            (usesRs2 && ID_EX_rd == rs2));

    assign Stall  = LoadUseHazard;
    assign Bubble = LoadUseHazard;

endmodule