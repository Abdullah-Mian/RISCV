`timescale 1ns / 1ps
module InstructionMemory 
( 
input  logic [31:0] pc_out, 
output logic [31:0] inst 
); 

logic [31:0] Mem[0:84];

initial begin
    // ---------------------------------------------------------------
    // Array-Sum Program
    // Sums the 5-element array {10, 20, 30, 40, 50} stored in Data
    // Memory at word addresses 0,4,8,12,16 and writes the result (150)
    // to Data Memory address 20.
    //
    // Registers used:
    //   x1 = array pointer (byte address, starts at 0)
    //   x2 = end address   (= 5 elements * 4 bytes = 20)
    //   x3 = running sum
    //   x4 = temp: value loaded from memory
    //   x6 = temp: used to build/store each array element
    //
    // Note: this processor's Control Unit only decodes R-type, I-type
    // (addi/ori/slti), lw, sw and beq -- there is no jal/jalr, so the
    // unconditional "jump back to top of loop" is implemented as
    // beq x0,x0,LOOP (x0 == x0 is always true).
    // ---------------------------------------------------------------

    // -- store the 5 array elements into Data Memory --
    Mem[0] = 32'h00000093; //addi x1,x0,0     x1 = 0   (pointer)
    Mem[1] = 32'h01400113; //addi x2,x0,20    x2 = 20  (end address)
    Mem[2] = 32'h00000193; //addi x3,x0,0     x3 = 0   (sum)
    Mem[3] = 32'h00A00313; //addi x6,x0,10    x6 = 10
    Mem[4] = 32'h00602023; //sw   x6,0(x0)    mem[0]  = 10
    Mem[5] = 32'h01400313; //addi x6,x0,20    x6 = 20
    Mem[6] = 32'h00602223; //sw   x6,4(x0)    mem[4]  = 20
    Mem[7] = 32'h01E00313; //addi x6,x0,30    x6 = 30
    Mem[8] = 32'h00602423; //sw   x6,8(x0)    mem[8]  = 30
    Mem[9] = 32'h02800313; //addi x6,x0,40    x6 = 40
    Mem[10]= 32'h00602623; //sw   x6,12(x0)   mem[12] = 40
    Mem[11]= 32'h03200313; //addi x6,x0,50    x6 = 50
    Mem[12]= 32'h00602823; //sw   x6,16(x0)   mem[16] = 50

    // -- LOOP: sum the array via the pointer in x1 --
    Mem[13]= 32'h00208A63; //LOOP: beq x1,x2,EXIT   (offset=+20) exit when pointer==end
    Mem[14]= 32'h0000A203; //      lw  x4,0(x1)      x4 = *pointer
    Mem[15]= 32'h004181B3; //      add x3,x3,x4       sum += x4
    Mem[16]= 32'h00408093; //      addi x1,x1,4       pointer += 4
    Mem[17]= 32'hFE0008E3; //      beq x0,x0,LOOP     (offset=-16) unconditional jump back

    // -- EXIT: store the final sum, then halt --
    Mem[18]= 32'h00302A23; //EXIT: sw x3,20(x0)       mem[20] = sum (expected 150)
    Mem[19]= 32'h00000063; //HALT: beq x0,x0,HALT     (offset=0) infinite self-loop
end

always_comb
inst = Mem[pc_out[31:2]];
endmodule