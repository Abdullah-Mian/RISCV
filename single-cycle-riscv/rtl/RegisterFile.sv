`timescale 1ns / 1ps

module RegisterFile(
    input logic [4:0]rs1,rs2,rd,
    input logic wren,clk,rst,
    input logic [31:0]WriteData,
    output logic [31:0]RegOut1,RegOut2
    );
 
logic [31:0] RegisterFile[0:31];


assign RegOut1 = (rs1 == 5'd0)? 32'b0: RegisterFile[rs1];
assign RegOut2 = (rs2 == 5'd0)? 32'b0: RegisterFile[rs2];

always @ (posedge clk)
if(wren && rd != 5'd0) RegisterFile[rd] <= WriteData;

always @(posedge clk)
if(rst) for(int i =0; i<32; i++) RegisterFile[i] = 32'd0;
endmodule
