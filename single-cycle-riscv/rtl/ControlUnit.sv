`timescale 1ns / 1ps

module ControlUnit(
    input logic [6:0]opcode,
    output logic Branch,MemRead,MemtoReg,MemWrite,ALUSrc,RegWrite,
    output logic [1:0]ALUOp
    );
    
    always_comb begin
        {Branch,MemRead,MemtoReg,MemWrite,ALUSrc,RegWrite} = 6'b0;
        ALUOp = 2'b00;
        case(opcode)
            7'b0110011: begin //R type
                RegWrite = 1'b1;
                ALUOp = 2'b10;
                end
            7'b0010011: begin //I type
                ALUSrc = 1'b1;
                RegWrite = 1'b1;
                ALUOp = 2'b11;
                end
            7'b0000011: begin // LW 
                ALUSrc   = 1'b1;
                MemtoReg = 1'b1;
                RegWrite = 1'b1;
                MemRead  = 1'b1;
                ALUOp    = 2'b00;
                end
             7'b0100011: begin // sw
                ALUSrc   = 1'b1;
                MemWrite = 1'b1;
                ALUOp    = 2'b00;
                end
              7'b1100011: begin // beq
                Branch = 1'b1;
                ALUOp  = 2'b01;
                end
                default: ;
        endcase
    end
endmodule
