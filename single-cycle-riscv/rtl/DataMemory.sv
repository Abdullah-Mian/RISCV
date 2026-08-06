`timescale 1ns / 1ps

module DataMemory(
    input logic [31:0] ALUOut,DataIn,
    input logic MemRead,MemWrite,clk,rst,
    output logic [31:0]DataOut
    );
    
    //1024 words of 32 bit mem
    logic [31:0]mem[0:1023];
    integer i;
    //Write block
    always_ff @(posedge clk or posedge rst)
    begin
        if(rst)
            for(i=0;i<1024;i++) mem[i] <= 32'd0;
        else if(MemWrite)
//            mem[ALUOut] <= DataIn;
            mem[ALUOut[31:2]] <= DataIn;
    end
    
    always_comb begin
    if(MemRead)
        DataOut = mem[ALUOut[31:2]];
     
    else
         DataOut = 32'd0;
    end
endmodule
