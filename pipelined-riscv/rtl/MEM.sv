`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07/20/2026 12:26:37 PM
// Design Name: 
// Module Name: MEM
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module MEM(
    input logic clk,rst,
    input logic [1:0]in_WE,
    input logic [2:0]in_M,
    input logic [31:0]in_ALUResult,
    input logic [31:0]in_BranchAddr,
    input logic in_Zero,
    input logic [31:0]in_WriteData,
    input logic [4:0]in_rd_addr,
    
    output logic [1:0]out_WE,
    output logic [31:0]out_ALUResult,
    output logic [31:0]out_MEMReadData,
    output logic [4:0]out_rd_addr,
    output logic PCSrc,
    output logic [31:0] BranchAddr
    );
    
    logic Branch,MemRead,MemWrite;
    assign Branch = in_M[2];
    assign MemRead = in_M[1];
    assign MemWrite = in_M[0];
    
    DataMemory DM1(
                .ALUOut(in_ALUResult),
                .DataIn(in_WriteData),
                .MemRead(MemRead),
                .MemWrite(MemWrite),
                .clk(clk),
                .rst(rst),
                .DataOut(out_MEMReadData)
    );
    
    ANDGate AG1(
                .Branch(Branch),
                .Zero(in_Zero),
                .PCSrc(PCSrc)
    );
    
    assign BranchAddr = in_BranchAddr;
    assign out_WE = in_WE;
    assign out_ALUResult = in_ALUResult;
    assign out_rd_addr = in_rd_addr;
endmodule
