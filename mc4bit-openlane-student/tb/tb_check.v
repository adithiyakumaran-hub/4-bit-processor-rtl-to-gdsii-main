`timescale 1ns / 1ps
// tb_check.v : self-checking testbench (added). Watches MEM[5] after every
// instruction's STORE state and compares it with the expected sequence.
module tb_check;
    reg clk = 0, reset = 1;
    wire [3:0] pc_dbg, alu_dbg, mem_dbg;
    cpu_top DUT (.clk(clk), .reset(reset), .pc_dbg(pc_dbg), .alu_dbg(alu_dbg), .mem_dbg(mem_dbg));
    always #5 clk = ~clk;

    reg [3:0] expected [0:11];
    integer n = 0, errors = 0;
    initial begin
        expected[0]=4'd0;  expected[1]=4'd1;  expected[2]=4'd2;  expected[3]=4'd4;
        expected[4]=4'd7;  expected[5]=4'd6;  expected[6]=4'd7;  expected[7]=4'd5;
        expected[8]=4'd1;  expected[9]=4'd14; expected[10]=4'd12; expected[11]=4'd6;
        repeat (2) @(posedge clk);
        reset = 0;
        repeat (80) @(posedge clk);
        if (n == 12 && errors == 0) $display("TB_CHECK PASS: 12/12 instructions correct");
        else                        $display("TB_CHECK FAIL: n=%0d errors=%0d", n, errors);
        $finish;
    end
    always @(posedge clk) if (!reset && DUT.u_fsm.state == 3'b101 && n < 12) begin
        #1;
        if (DUT.u_ram.mem[5] === expected[n]) $display("instr %0d: MEM[5] = %0d  ok", n, DUT.u_ram.mem[5]);
        else begin $display("instr %0d: MEM[5] = %0d  EXPECTED %0d  <-- FAIL", n, DUT.u_ram.mem[5], expected[n]); errors = errors + 1; end
        n = n + 1;
    end
endmodule
