`timescale 1ns / 1ps

module mux #(parameter int width = 32)(
    input logic s,
    input logic [width -1:0] i0,i1,
    output logic [width-1:0]y
    );
    
    assign y = s? i1:i0;
endmodule
