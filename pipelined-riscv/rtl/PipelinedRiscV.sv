`timescale 1ns / 1ps

module PipelinedRiscV(
    input logic clk,rst
    );

    // ---------------- IF ----------------
    logic [31:0]w_PC_out,w_BranchAddr, w_Instruction;  // IF
    logic w_PCSrc; // IF Control Signal - ALSO doubles as the control-hazard flush condition
    logic w_Flush; // == w_PCSrc: fires the exact cycle a branch resolves TAKEN in MEM
    logic w_Stall;  // Hazard Detection Unit output - freezes PC + IF_ID (load-use only)
    logic w_Bubble; // Hazard Detection Unit output - forces a NOP into ID_EX (load-use only)
    logic w_PC_IF_ID_Stall; // = w_Stall && !w_Flush - a doomed (about-to-be-flushed)
                            // instruction must never be allowed to freeze the PC/IF_ID;
                            // Flush always wins over an unrelated Stall.
    logic [31:0]IF_ID_Inst,IF_ID_PC_out; // IF_ID


    logic w_ID_RegWrite; // RegWrite fed back from MEM_WB
    logic [4:0]MEM_WB_ID_WriteReg;//ID
    logic [31:0]MEM_WB_WriteData; // ID (write-back mux output)

    logic [1:0]ID_WE;        //ID
    logic [2:0]ID_M,ID_IDEX;//ID
    logic [31:0]ID_PC_out;   //ID
    logic [31:0]ID_ReadData1,ID_ReadData2,ID_O_Imm; //ID
    logic [3:0]ID_funcBits; //ID
    logic [4:0]ID_O_rd_addr; //ID
    logic [4:0]ID_rs1_addr,ID_rs2_addr; //ID - for forwarding


    logic [1:0]ID_EX_WE;        //ID_EX
    logic [2:0]ID_EX_M,ID_EX_IDEX;//ID_EX
    logic [31:0]ID_EX_PC_out;   //ID_EX
    logic [31:0]ID_EX_ReadData1,ID_EX_ReadData2,ID_EX_O_Imm; //ID_EX
    logic [3:0]ID_EX_funcBits; //ID_EX
    logic [4:0]ID_EX_O_rd_addr; //ID_EX
    logic [4:0]ID_EX_rs1_addr,ID_EX_rs2_addr; //ID_EX - for forwarding

    // Bubble-injected versions of the control signals feeding ID_EX:
    // forced to a NOP (all-zero control) whenever EITHER a load-use hazard
    // (w_Bubble) OR a control-hazard flush (w_Flush) is active. This is the
    // instruction currently sitting in ID (about to become EX) - on a taken
    // branch it is the 2nd wrong-path instruction (fetched the cycle after
    // the branch was fetched).
    logic [1:0]bub_ID_WE;
    logic [2:0]bub_ID_M,bub_ID_IDEX;
    logic w_ID_EX_Flush;
    assign w_ID_EX_Flush = w_Bubble || w_Flush;
    assign bub_ID_WE   = w_ID_EX_Flush ? 2'd0 : ID_WE;
    assign bub_ID_M    = w_ID_EX_Flush ? 3'd0 : ID_M;
    assign bub_ID_IDEX = w_ID_EX_Flush ? 3'd0 : ID_IDEX;

    // ---------------- Forwarding ----------------
    logic [1:0] w_ForwardA, w_ForwardB; // forwarding-unit selects into EX

    // ---------------- EX ----------------
    logic [1:0]EX_WE;
    logic [2:0]EX_M;
    logic [31:0]EX_ALUResult, EX_BranchAddr;
    logic EX_Zero;
    logic [31:0]EX_WriteData;
    logic [4:0]EX_rd_addr;

    // Flush-gated versions of the control signals feeding EX_MEM: forced to
    // a NOP whenever w_Flush is active. This is the instruction currently in
    // EX - on a taken branch it is the 1st wrong-path instruction (fetched
    // immediately after the branch itself), which by the time the branch
    // resolves in MEM has already advanced into EX and must be prevented
    // from committing any register/memory write when it reaches MEM.
    logic [1:0]bub_EX_WE;
    logic [2:0]bub_EX_M;
    assign bub_EX_WE = w_Flush ? 2'd0 : EX_WE;
    assign bub_EX_M  = w_Flush ? 3'd0 : EX_M;

    // ---------------- EX_MEM ----------------
    logic [1:0]EX_MEM_WE;
    logic [2:0]EX_MEM_M;
    logic [31:0]EX_MEM_ALUResult, EX_MEM_BranchAddr;
    logic EX_MEM_Zero;
    logic [31:0]EX_MEM_WriteData;
    logic [4:0]EX_MEM_rd_addr;

    // ---------------- MEM ----------------
    logic [1:0]MEM_WE;
    logic [31:0]MEM_ALUResult, MEM_MemReadData;
    logic [4:0]MEM_rd_addr;

    // ---------------- MEM_WB ----------------
    logic [1:0]MEM_WB_WE;
    logic [31:0]MEM_WB_ALUResult, MEM_WB_MemReadData;
    logic [4:0]MEM_WB_rd_addr;

    assign w_PC_IF_ID_Stall = w_Stall && !w_Flush;

    InstructionFetch D1(.clk(clk), .reset(rst), .s_PCSrc(w_PCSrc), .stall(w_PC_IF_ID_Stall), .BranchAddr(w_BranchAddr), .Instruction(w_Instruction), .PC_out(w_PC_out));
    IF_ID            D2(.clk(clk), .rst(rst), .stall(w_PC_IF_ID_Stall), .flush(w_Flush), .rin_PC_out(w_PC_out) , .rin_Inst(w_Instruction), .rout_PC_out(IF_ID_PC_out), .rout_Inst(IF_ID_Inst));

    InstructionDecode D3(
                         .clk(clk),
                         .reset(rst),
                         .ID_RegWrite(w_ID_RegWrite),
                         .Inst(IF_ID_Inst),
                         .I_PC_out(IF_ID_PC_out),
                         .ID_WriteReg(MEM_WB_ID_WriteReg),
                         .ID_WriteData(MEM_WB_WriteData),
                         .WE(ID_WE),
                         .M(ID_M),
                         .EX(ID_IDEX),
                         .O_PC_out(ID_PC_out),
                         .ReadData1(ID_ReadData1),
                         .ReadData2(ID_ReadData2),
                         .O_Imm(ID_O_Imm),
                         .funcBits(ID_funcBits),
                         .O_rd_addr(ID_O_rd_addr),
                         .O_rs1_addr(ID_rs1_addr),
                         .O_rs2_addr(ID_rs2_addr));

    HazardDetectionUnit HDU(
                       .IF_ID_Inst(IF_ID_Inst),
                       .ID_EX_rd(ID_EX_O_rd_addr),
                       .ID_EX_MemRead(ID_EX_M[1]),
                       .Stall(w_Stall),
                       .Bubble(w_Bubble));

     ID_EX          D4(
                       .clk(clk),
                       .rst(rst),
                       .in_WE(bub_ID_WE),
                       .in_M(bub_ID_M),
                       .in_EX(bub_ID_IDEX),
                       .in_O_PC_out(ID_PC_out),
                       .in_ReadData1(ID_ReadData1),
                       .in_ReadData2(ID_ReadData2),
                       .in_O_Imm(ID_O_Imm),
                       .in_funcBits(ID_funcBits),
                       .in_O_rd_addr(ID_O_rd_addr),
                       .in_rs1_addr(ID_rs1_addr),
                       .in_rs2_addr(ID_rs2_addr),

                       .out_WE(ID_EX_WE),
                       .out_M(ID_EX_M),
                       .out_EX(ID_EX_IDEX),
                       .out_O_PC_out(ID_EX_PC_out),
                       .out_ReadData1(ID_EX_ReadData1),
                       .out_ReadData2(ID_EX_ReadData2),
                       .out_O_Imm(ID_EX_O_Imm),
                       .out_funcBits(ID_EX_funcBits),
                       .out_O_rd_addr(ID_EX_O_rd_addr),
                       .out_rs1_addr(ID_EX_rs1_addr),
                       .out_rs2_addr(ID_EX_rs2_addr));

    ForwardingUnit     FU(
                       .ID_EX_rs1(ID_EX_rs1_addr),
                       .ID_EX_rs2(ID_EX_rs2_addr),
                       .EX_MEM_rd(EX_MEM_rd_addr),
                       .EX_MEM_RegWrite(EX_MEM_WE[0]),
                       .MEM_WB_rd(MEM_WB_rd_addr),
                       .MEM_WB_RegWrite(MEM_WB_WE[0]),
                       .ForwardA(w_ForwardA),
                       .ForwardB(w_ForwardB));

    InstructionExecute D5(
                       .in_WE(ID_EX_WE),
                       .in_M(ID_EX_M),
                       .in_EX(ID_EX_IDEX),
                       .in_O_PC_out(ID_EX_PC_out),
                       .in_ReadData1(ID_EX_ReadData1),
                       .in_ReadData2(ID_EX_ReadData2),
                       .in_O_Imm(ID_EX_O_Imm),
                       .in_funcBits(ID_EX_funcBits),
                       .in_O_rd_addr(ID_EX_O_rd_addr),
                       .ForwardA(w_ForwardA),
                       .ForwardB(w_ForwardB),
                       .fwd_EX_MEM_ALUResult(EX_MEM_ALUResult),
                       .fwd_MEM_WB_WriteData(MEM_WB_WriteData),

                       .out_WE(EX_WE),
                       .out_M(EX_M),
                       .out_ALUResult(EX_ALUResult),
                       .out_BranchAddr(EX_BranchAddr),
                       .out_Zero(EX_Zero),
                       .out_WriteData(EX_WriteData),
                       .out_rd_addr(EX_rd_addr));

    EX_MEM             D6(
                       .clk(clk),
                       .rst(rst),
                       .in_WE(bub_EX_WE),
                       .in_M(bub_EX_M),
                       .in_ALUResult(EX_ALUResult),
                       .in_BranchAddr(EX_BranchAddr),
                       .in_Zero(EX_Zero),
                       .in_WriteData(EX_WriteData),
                       .in_rd_addr(EX_rd_addr),

                       .out_WE(EX_MEM_WE),
                       .out_M(EX_MEM_M),
                       .out_ALUResult(EX_MEM_ALUResult),
                       .out_BranchAddr(EX_MEM_BranchAddr),
                       .out_Zero(EX_MEM_Zero),
                       .out_WriteData(EX_MEM_WriteData),
                       .out_rd_addr(EX_MEM_rd_addr));

    MEM                D7(
                       .clk(clk),
                       .rst(rst),
                       .in_WE(EX_MEM_WE),
                       .in_M(EX_MEM_M),
                       .in_ALUResult(EX_MEM_ALUResult),
                       .in_BranchAddr(EX_MEM_BranchAddr),
                       .in_Zero(EX_MEM_Zero),
                       .in_WriteData(EX_MEM_WriteData),
                       .in_rd_addr(EX_MEM_rd_addr),

                       .out_WE(MEM_WE),
                       .out_ALUResult(MEM_ALUResult),
                       .out_MEMReadData(MEM_MemReadData),
                       .out_rd_addr(MEM_rd_addr),
                       .PCSrc(w_PCSrc),
                       .BranchAddr(w_BranchAddr));

    assign w_Flush = w_PCSrc;

    MEM_WB             D8(
                       .clk(clk),
                       .rst(rst),
                       .in_WE(MEM_WE),
                       .in_ALUResult(MEM_ALUResult),
                       .in_MEMReadData(MEM_MemReadData),
                       .in_rd_addr(MEM_rd_addr),

                       .out_WE(MEM_WB_WE),
                       .out_ALUResult(MEM_WB_ALUResult),
                       .out_MEMReadData(MEM_WB_MemReadData),
                       .out_rd_addr(MEM_WB_rd_addr));

    // ---------------- WB ----------------
    // WE = {MemtoReg, RegWrite}
    assign w_ID_RegWrite      = MEM_WB_WE[0];
    assign MEM_WB_ID_WriteReg = MEM_WB_rd_addr;

    mux M_WB(
        .s(MEM_WB_WE[1]),          // MemtoReg
        .i0(MEM_WB_ALUResult),
        .i1(MEM_WB_MemReadData),
        .y(MEM_WB_WriteData)
    );

endmodule