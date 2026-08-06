`timescale 1ns / 1ps


module ALU(
    input logic [31:0]data1,data2,
    input logic [3:0]ALUControl,
    output logic [31:0]ALUResult,
    output logic z
    );
    
    always_comb
    begin
    case(ALUControl)
    4'b0000: ALUResult  = data1 & data2;
    4'b0001: ALUResult  = data1 | data2;
    4'b0010: ALUResult  = data1 + data2;
    4'b0110: ALUResult  = data1 - data2;
    4'b0111: ALUResult  = ($signed(data1)<$signed(data1))?32'd1:32'd0;
    4'b1100: ALUResult  = ~(data1 | data2);
    default:  ALUResult  = 32'b0;
    endcase
    end
    
    assign z = (ALUResult == 32'b0);
endmodule
