`timescale 1ns / 1ps

module SingleCycleRiscV_tb;

    logic clk;
    logic reset;

    SingleCycleRiscV dut (.clk(clk), .rst(reset));

    initial clk = 0;
    always #5 clk = ~clk;

   
       initial begin
        reset = 1;
        #5;
        reset = 0;
	#1000;
        $finish;
    end

endmodule