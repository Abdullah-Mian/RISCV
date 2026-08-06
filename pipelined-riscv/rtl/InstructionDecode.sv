`timescale 1ns / 1ps

module InstructionDecode(
    input logic clk,reset,ID_RegWrite,
    input logic [31:0]Inst,I_PC_out,
    input logic [4:0]ID_WriteReg,
    input logic [31:0]ID_WriteData,
    
    output logic [1:0]WE,
    output logic [2:0]M,EX,
    
    output logic [31:0]O_PC_out,

    output logic [31:0]ReadData1,ReadData2,O_Imm,
    
    output logic [3:0]funcBits,
    output logic [4:0]O_rd_addr,

    // NEW: rs1/rs2 addresses, carried forward so the ForwardingUnit can
    // compare them against downstream destination registers once this
    // instruction reaches ID_EX/EX.
    output logic [4:0]O_rs1_addr,
    output logic [4:0]O_rs2_addr
    );
    
    logic O_MemtoReg, O_RegWrite,O_Branch,O_MemRead,O_MemWrite,O_ALUSrc;
    logic [1:0]O_ALUOp;
    
    assign O_PC_out = I_PC_out; 
    
    assign WE = {O_MemtoReg, O_RegWrite}; // Control signals
    assign M  = {O_Branch,O_MemRead,O_MemWrite}; // Control signals
    assign EX = {O_ALUSrc,O_ALUOp}; // Control signals
    
    assign funcBits  = {Inst[30],Inst[14:12]}; // Function 7 ,function 3
    assign O_rd_addr = Inst[11:7];             
    assign O_rs1_addr = Inst[19:15];
    assign O_rs2_addr = Inst[24:20];
    
     ControlUnit  T1(
                    .opcode(Inst[6:0]), 
                    .Branch(O_Branch), 
                    .MemRead(O_MemRead), 
                    .MemtoReg(O_MemtoReg), 
                    .MemWrite(O_MemWrite), 
                    .ALUSrc(O_ALUSrc), 
                    .RegWrite(O_RegWrite), 
                    .ALUOp(O_ALUOp));
    
    RegisterFile  T2(
                    .rs1(Inst[19:15]), 
                    .rs2(Inst[24:20]), 
                    .rd(ID_WriteReg), 
                    .wren(ID_RegWrite), 
                    .clk(clk), 
                    .rst(reset), 
                    .WriteData(ID_WriteData), 
                    .RegOut1(ReadData1), 
                    .RegOut2(ReadData2)); 
                    
    ImmGen        T3(.inst(Inst), .ImmOut(O_Imm));
                                        
endmodule