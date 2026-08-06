`timescale 1ns / 1ps

module ID_EX(
    input clk,rst,
    input logic [1:0]in_WE,
    input logic [2:0]in_M,in_EX,
    input [31:0]in_O_PC_out,
    input logic [31:0]in_ReadData1,in_ReadData2,in_O_Imm,
    input logic [3:0]in_funcBits,
    input logic [4:0]in_O_rd_addr,
    input logic [4:0]in_rs1_addr,in_rs2_addr, // NEW: for forwarding comparisons in EX

    output logic [1:0]out_WE,
    output logic [2:0]out_M,out_EX,
    output logic [31:0] out_O_PC_out,
    output logic [31:0]out_ReadData1,out_ReadData2,out_O_Imm,
    output logic [3:0]out_funcBits,
    output logic [4:0]out_O_rd_addr,
    output logic [4:0]out_rs1_addr,out_rs2_addr // NEW
    );
    
    always_ff @(posedge clk or posedge rst)
    if (rst) begin
        out_WE <= 2'd0;
        out_M <=3'd0;
        out_EX <= 3'd0;
        out_O_PC_out <= 32'd0;
        out_ReadData1 <=32'd0;
        out_ReadData2<=32'd0;
        out_O_Imm <=32'd0;
        out_funcBits <=4'd0;
        out_O_rd_addr <= 5'd0;
        out_rs1_addr <= 5'd0;
        out_rs2_addr <= 5'd0;
        end 
     else begin
        out_WE        <= in_WE;
        out_M         <= in_M;
        out_EX        <= in_EX;
        out_O_PC_out  <= in_O_PC_out;
        out_ReadData1 <= in_ReadData1;
        out_ReadData2 <= in_ReadData2;
        out_O_Imm     <= in_O_Imm;
        out_funcBits  <= in_funcBits;
        out_O_rd_addr <= in_O_rd_addr;
        out_rs1_addr  <= in_rs1_addr;
        out_rs2_addr  <= in_rs2_addr;
        end   
endmodule