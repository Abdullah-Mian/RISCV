`timescale 1ns / 1ps


module SingleCycleRiscV(
    input logic clk,rst
    );
    logic [31:0]w_mux_out,w_pc_out; //PC
    logic [31:0]w_BranchAddr,w_NextInst;//PCSrc Mux
    logic w_PCSrc; // PCSrc Mux
    logic [31:0]w_SHLL1_Imm;
    logic [31:0]w_Instruction; // Instruction Memory
    logic w_Branch,w_MemRead,w_MemtoReg,w_MemWrite,w_ALUSrc,w_RegWrite; //Control Outputs
    logic [1:0]w_ALUOp; // Control Output
    logic [31:0]w_WriteData; // registerFile input data
    logic [31:0]w_RegOut1,w_RegOut2; // RegisterFile outputs
    logic [31:0]w_ImmOut; // sign extended Immidiate
    logic [31:0]w_ALUData1,w_ALUResult; // ALU
    logic w_Zero; // ALU Zero Output
    logic [3:0]w_ALUOperation; // ALU Operation code
    logic [31:0]w_MemDataOut;
    
    pc                T1(.mux_out(w_mux_out), .clk(clk), .reset(rst), .pc_out(w_pc_out));
    mux               T2(.s(w_PCSrc), .i0(w_NextInst), .i1(w_BranchAddr), .y(w_mux_out)); // PCSrc Mux
    ANDGate           D1(.Branch(w_Branch), .Zero(w_Zero), .PCSrc(w_PCSrc)); // PCSrc Generator AND Gate
    Adder             D2(.a(w_pc_out), .b(w_SHLL1_Imm), .sum(w_BranchAddr)); //  PC + SLL1->Imm Adder
    SHLL              D3(.in(w_ImmOut), .out(w_SHLL1_Imm));
    Adder             T3(.a(w_pc_out), .b(32'd4), .sum(w_NextInst)); // PC + 4 Adder
    InstructionMemory T4(.pc_out(w_pc_out), .inst(w_Instruction));
    ControlUnit       T5(.opcode(w_Instruction[6:0]),.Branch(w_Branch),.MemRead(w_MemRead),.MemtoReg(w_MemtoReg),.MemWrite(w_MemWrite),.ALUSrc(w_ALUSrc),.RegWrite(w_RegWrite),.ALUOp(w_ALUOp));
    RegisterFile      T6(.rs1(w_Instruction[19:15]),.rs2(w_Instruction[24:20]),.rd(w_Instruction[11:7]),.wren(w_RegWrite),.clk(clk),.rst(rst),.WriteData(w_WriteData),.RegOut1(w_RegOut1),.RegOut2(w_RegOut2));
//    ALU               T7(.data1(w_ALUData1), .data2(w_RegOut1), .ALUControl(w_ALUOperation), .ALUResult(w_ALUResult), .z(w_Zero));
    ALU               T7(.data1(w_RegOut1), .data2(w_ALUData1), .ALUControl(w_ALUOperation), .ALUResult(w_ALUResult), .z(w_Zero));
    ALUControl        T8(.ALUOp(w_ALUOp), .func7(w_Instruction[30]), .func3(w_Instruction[14:12]), .Op(w_ALUOperation));  
    mux               T9(.s(w_ALUSrc), .i0(w_RegOut2), .i1(w_ImmOut), .y(w_ALUData1));// ALU Src Mux
    ImmGen            T10(.inst(w_Instruction), .ImmOut(w_ImmOut));
    DataMemory        T11(.ALUOut(w_ALUResult), .DataIn(w_RegOut2), .MemRead(w_MemRead), .MemWrite(w_MemWrite), .clk(clk), .rst(rst), .DataOut(w_MemDataOut));
    mux               T12(.s(w_MemtoReg), .i0(w_ALUResult), .i1(w_MemDataOut), .y(w_WriteData)); // RegisterFile Write Data Mux
endmodule
