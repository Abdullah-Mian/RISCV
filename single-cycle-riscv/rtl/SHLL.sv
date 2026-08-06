`timescale 1ns / 1ps


module SHLL#(parameter WIDTH = 32)(
       input logic [WIDTH -1:0]in,
       output logic [WIDTH -1:0]out
    );
    assign out = {in[WIDTH-2:0],1'b0};
endmodule
