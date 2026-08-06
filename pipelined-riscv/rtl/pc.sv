`timescale 1ns / 1ps

module pc ( 
input  logic [31:0] mux_out, 
input  logic clk, reset,stall, 
output logic [31:0] pc_out 
); 

always_ff @(posedge clk or posedge reset)
if(reset) pc_out <= 32'd0;
else if(!stall) pc_out <= mux_out;

endmodule
