`timescale 1ns / 1ps

module IF_ID(
    input clk,rst,stall,flush,
    input logic [31:0]rin_PC_out,rin_Inst,
    output logic [31:0]rout_PC_out,rout_Inst
    );
    
    always_ff @(posedge clk or posedge rst) begin
        if(rst) begin
            rout_PC_out  <= 32'd0;
            rout_Inst <= 32'd0;
            end
        else if(flush) begin
            // Control-hazard flush: the instruction we'd otherwise latch here
            // was fetched speculatively (sequentially) while a branch was
            // still resolving, and that branch just came back taken - so
            // squash it into a NOP regardless of stall.
            rout_PC_out  <= 32'd0;
            rout_Inst <= 32'd0;
            end
        else if(!stall) begin 
            rout_PC_out  <= rin_PC_out;
            rout_Inst <= rin_Inst;
            end
        // else: hold current rout_PC_out/rout_Inst (frozen while stalling)
    end
        
endmodule