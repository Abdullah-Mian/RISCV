`timescale 1ns / 1ps

module PipelinedRiscV_tb();
logic clk,rst;
PipelinedRiscV dut(.clk(clk), .rst(rst));


initial
begin
clk =0;
rst =0;
forever #5 clk = ~clk;
end

initial
begin
#5;
rst = 1;
#5;
rst = 0;
#5000;
end
endmodule

