`timescale 1ns / 1ps


module ALUControl(
    input logic [1:0]ALUOp,
    input logic func7,
    input logic [2:0]func3,
    output logic [3:0]Op
    );
    
    always_comb
    begin
    case(ALUOp)
       2'b00 : Op = 4'b0010;
       2'b01 : Op = 4'b0110;
       2'b10 : begin
                    case(func3) 
                        3'b000: Op = func7? 4'b0110: 4'b0010;
                        3'b111: Op = 4'b0000;
                        3'b110: Op = 4'b0001;
                        3'b010: Op = 4'b0111;
                        default: Op = 4'b0010;
                    endcase
               end
       2'b11 : begin
                    case(func3) 
                        3'b000: Op = 4'b0010;
                        3'b111: Op = 4'b0000;
                        3'b110: Op = 4'b0001;
                        3'b010: Op = 4'b0111;
                        default: Op = 4'b0010;
                    endcase
               end      
        default: Op = 4'b0010;  
      endcase
       
    end
endmodule
