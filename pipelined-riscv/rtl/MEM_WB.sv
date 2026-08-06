`timescale 1ns / 1ps

module MEM_WB(
    input logic clk,rst,
    input logic [1:0]in_WE,
    input logic [31:0]in_ALUResult,
    input logic [31:0]in_MEMReadData,
    input logic [4:0]in_rd_addr,
    
    output logic [1:0]out_WE,
    output logic [31:0]out_ALUResult,
    output logic [31:0]out_MEMReadData,
    output logic [4:0]out_rd_addr
    );
    
     always_ff @(posedge clk)
    if(rst)begin
            out_WE         <= 2'd0;
            out_ALUResult  <= 32'd0;
            out_MEMReadData<=32'd0;
            out_rd_addr    <=6'd0;
    end
    else begin
            out_WE          <= in_WE;
            out_ALUResult   <= in_ALUResult;
            out_MEMReadData <= in_MEMReadData;
            out_rd_addr     <= in_rd_addr;
    end
endmodule
