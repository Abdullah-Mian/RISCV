`timescale 1ns / 1ps

module ANDGate(
    input logic Branch,Zero,
    output logic PCSrc
    );
    assign PCSrc = Branch & Zero;
endmodule
