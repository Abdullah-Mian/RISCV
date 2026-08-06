`timescale 1ns / 1ps

module EX_MEM(
    input clk,rst,
    input logic [1:0] in_WE,
	input logic [2:0] in_M,
	input logic [31:0] in_ALUResult,
	input logic [31:0] in_BranchAddr,
	input logic in_Zero,
	input logic [31:0] in_WriteData,
	input logic [4:0] in_rd_addr,
	
	output logic [1:0] out_WE,
	output logic [2:0] out_M,
	output logic [31:0] out_ALUResult,
	output logic [31:0] out_BranchAddr,
	output logic out_Zero,
	output logic [31:0] out_WriteData,
	output logic [4:0] out_rd_addr
    );
    
    always_ff @(posedge clk)
    if(rst)begin
            out_WE         <= 2'd0;
            out_M          <= 3'd0;
            out_ALUResult  <= 32'd0;
            out_BranchAddr <= 32'd0;
            out_Zero       <=1'b0;
            out_WriteData  <=32'd0;
            out_rd_addr    <=6'd0;
    end
    else begin
            out_WE         <= in_WE;
            out_M          <= in_M;
            out_ALUResult  <= in_ALUResult;
            out_BranchAddr <= in_BranchAddr;
            out_Zero       <= in_Zero;
            out_WriteData  <= in_WriteData;
            out_rd_addr    <= in_rd_addr;
    end
endmodule
