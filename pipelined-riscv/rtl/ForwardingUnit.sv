`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: ForwardingUnit
// Description: Combinational EX-stage forwarding logic. The instruction sitting
//              in ID_EX (about to enter EX) is the "consumer". Its rs1/rs2 are
//              compared against the destination registers of the two possible
//              "producer" instructions ahead of it in the pipeline:
//                - EX_MEM stage (the instruction 1 cycle ahead, i.e. immediately
//                  preceding instruction) -> most recent value, highest priority
//                - MEM_WB stage (the instruction 2 cycles ahead)      -> older value
//
//              ForwardA/ForwardB encode which value to select in InstructionExecute:
//                2'b00 : no hazard      -> use the ID_EX register file read data
//                2'b10 : forward EX/MEM -> use EX_MEM_ALUResult
//                2'b01 : forward MEM/WB -> use MEM_WB_WriteData (post write-back mux,
//                                          so it is correct for both ALU-result and
//                                          load-result producers)
//
//              EX/MEM is prioritized over MEM/WB because it holds the freshest
//              value when both stages happen to target the same register (e.g.
//              three back-to-back instructions all writing/reading x5).
//
//              NOTE: this unit does NOT handle load-use hazards. When the
//              producer is a load, the loaded value isn't available until the
//              MEM stage completes (EX_MEM_ALUResult is just the computed
//              address for a load, not the memory data), so a same-cycle
//              EX/MEM forward would be wrong. That case is still caught by
//              HazardDetectionUnit, which stalls for exactly one cycle; by the
//              time the consumer re-enters EX, the load has reached MEM_WB and
//              is forwarded correctly via the 2'b01 path above.
//////////////////////////////////////////////////////////////////////////////////

module ForwardingUnit(
    input  logic [4:0] ID_EX_rs1,
    input  logic [4:0] ID_EX_rs2,

    input  logic [4:0] EX_MEM_rd,
    input  logic       EX_MEM_RegWrite,

    input  logic [4:0] MEM_WB_rd,
    input  logic       MEM_WB_RegWrite,

    output logic [1:0] ForwardA,
    output logic [1:0] ForwardB
    );

    always_comb begin
        // ---- ForwardA (feeds ALU data1 / rs1) ----
        if (EX_MEM_RegWrite && (EX_MEM_rd != 5'd0) && (EX_MEM_rd == ID_EX_rs1))
            ForwardA = 2'b10;
        else if (MEM_WB_RegWrite && (MEM_WB_rd != 5'd0) && (MEM_WB_rd == ID_EX_rs1))
            ForwardA = 2'b01;
        else
            ForwardA = 2'b00;

        // ---- ForwardB (feeds ALU data2 / rs2 / store data) ----
        if (EX_MEM_RegWrite && (EX_MEM_rd != 5'd0) && (EX_MEM_rd == ID_EX_rs2))
            ForwardB = 2'b10;
        else if (MEM_WB_RegWrite && (MEM_WB_rd != 5'd0) && (MEM_WB_rd == ID_EX_rs2))
            ForwardB = 2'b01;
        else
            ForwardB = 2'b00;
    end

endmodule