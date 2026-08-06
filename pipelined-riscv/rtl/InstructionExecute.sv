`timescale 1ns / 1ps

// Signal packing (matches the rest of the design):
//   in_WE = {MemtoReg, RegWrite}
//   in_M  = {Branch, MemRead, MemWrite}
//   in_EX = {ALUSrc, ALUOp[1:0]}
//
// Forwarding: ForwardA/ForwardB select between the raw ID_EX register-file
// data and the two forwarded sources (EX/MEM and MEM/WB), before that data
// ever reaches the ALU or gets used as store data. Encoding (see
// ForwardingUnit.sv):
//   2'b00 -> no hazard, use in_ReadData1/2 straight out of ID_EX
//   2'b10 -> forward from EX/MEM stage (fwd_EX_MEM_ALUResult)
//   2'b01 -> forward from MEM/WB stage (fwd_MEM_WB_WriteData)
//////////////////////////////////////////////////////////////////////////////////

module InstructionExecute(
    input  logic [1:0] in_WE,
    input  logic [2:0] in_M,
    input  logic [2:0] in_EX,
    input  logic [31:0] in_O_PC_out,
    input  logic [31:0] in_ReadData1,in_ReadData2,in_O_Imm,
    input  logic [3:0] in_funcBits,
    input  logic [4:0] in_O_rd_addr,

    // NEW: forwarding controls + forwarded data sources
    input  logic [1:0] ForwardA,
    input  logic [1:0] ForwardB,
    input  logic [31:0] fwd_EX_MEM_ALUResult,
    input  logic [31:0] fwd_MEM_WB_WriteData,

    output logic [1:0] out_WE,
    output logic [2:0] out_M,
    output logic [31:0] out_ALUResult,
    output logic [31:0] out_BranchAddr,
    output logic        out_Zero,
    output logic [31:0] out_WriteData,
    output logic [4:0]  out_rd_addr
    );

    logic ALUSrc;
    logic [1:0] ALUOp;
    logic [31:0] ALU_srcB;
    logic [3:0] ALUCtrl;
    logic [31:0] ShiftedImm;

    // Forwarded versions of the two register operands. These replace
    // in_ReadData1/in_ReadData2 everywhere they used to feed the ALU or the
    // store-data path.
    logic [31:0] fwdData1, fwdData2;

    always_comb begin
        case (ForwardA)
            2'b10:   fwdData1 = fwd_EX_MEM_ALUResult;
            2'b01:   fwdData1 = fwd_MEM_WB_WriteData;
            default: fwdData1 = in_ReadData1;
        endcase

        case (ForwardB)
            2'b10:   fwdData2 = fwd_EX_MEM_ALUResult;
            2'b01:   fwdData2 = fwd_MEM_WB_WriteData;
            default: fwdData2 = in_ReadData2;
        endcase
    end

    assign ALUSrc = in_EX[2];
    assign ALUOp  = in_EX[1:0];

    // ALU second-operand select: forwarded register value or immediate
    mux M_ALUSrc(
        .s(ALUSrc),
        .i0(fwdData2),
        .i1(in_O_Imm),
        .y(ALU_srcB)
    );

    ALUControl AC1(
        .ALUOp(ALUOp),
        .func7(in_funcBits[3]),
        .func3(in_funcBits[2:0]),
        .Op(ALUCtrl)
    );

    ALU A1(
        .data1(fwdData1),
        .data2(ALU_srcB),
        .ALUControl(ALUCtrl),
        .ALUResult(out_ALUResult),
        .z(out_Zero)
    );

    // Branch target = PC + (Imm << 1)
    SHLL S1(
        .in(in_O_Imm),
        .out(ShiftedImm)
    );

    Adder AD1(
        .a(in_O_PC_out),
        .b(ShiftedImm),
        .sum(out_BranchAddr)
    );

    assign out_WE        = in_WE;
    assign out_M         = in_M;
    assign out_WriteData = fwdData2;   // store-data for SW, now forwarding-aware
    assign out_rd_addr   = in_O_rd_addr;

endmodule