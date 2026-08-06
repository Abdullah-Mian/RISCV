`timescale 1ns / 1ps

module InstructionFetch(
    input  logic clk, reset,s_PCSrc,stall, 
    input  logic [31:0] BranchAddr,
    output logic [31:0] Instruction,PC_out
    );
    
    logic [31:0] w_pc_out,w_mux_out,w_PC_4;    
    
pc                C1(.mux_out(w_mux_out),.clk(clk), .stall(stall), .reset(reset),.pc_out(w_pc_out));
InstructionMemory C2(.pc_out(w_pc_out), .inst(Instruction));
Adder             C3(.a(w_pc_out), .b(32'd4), .sum(w_PC_4));
mux               C4(.s(s_PCSrc), .i0(w_PC_4), .i1(BranchAddr), .y(w_mux_out)); 

assign PC_out = w_pc_out;
endmodule
