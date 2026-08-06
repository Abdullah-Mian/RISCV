`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07/13/2026 12:31:11 PM
// Design Name: 
// Module Name: ImmGen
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


module ImmGen(
    input logic [31:0]inst,
    output logic [31:0]ImmOut
    );
    logic [6:0]OpCode;
    assign OpCode = inst[6:0];
    always_comb 
    case(OpCode)
        7'b0000011,7'b0010011,7'b1100111 : ImmOut = {{20{inst[31]}},inst[31:20]}; // I type
        7'b0100011                       : ImmOut = {{20{inst[31]}},inst[31:25],inst[11:7]}; // S type
        7'b1100011                       : ImmOut = {{20{inst[31]}},inst[31],inst[7], inst[30:25] , inst[11:8]} ; // B type
        7'b0010111,7'b0110111            : ImmOut = {inst[31:12],12'b0};
        7'b1101111: ImmOut = {{11{inst[31]}}, inst[31], inst[20:12], inst[20], inst[30:21]} ; // J,U type

        default : ImmOut = 32'd0;
    endcase
endmodule
