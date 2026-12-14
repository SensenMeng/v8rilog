`timescale 1ns/1ps
module tb_game8r;
    logic clk=0,rst=1,ready=0,timed=0,l=0,r=0,m=0;
    wire [31:0] title,stats;
    wire [7:0] bar;
    wire [4:0] lights;
    game8r #(.MS(1)) dut(clk,rst,ready,timed,l,r,m,title,stats,bar,lights);
    always #5 clk=!clk;
    task automatic step;
        @(negedge clk);
    endtask
    integer i;
    logic [63:0] seen=0;
    initial begin
        step(); rst=0; step();
        if(stats!=="----") $fatal(1,"connection");
        ready=1; step(); l=1; step();
        repeat(2100) step();
        if(stats!=="0100") $fatal(1,"held button or practice timer");
        l=0; step();
        for(i=0;i<16;i=i+1) begin
            if(seen[dut.card]) $fatal(1,"duplicate");
            seen[dut.card]=1;
            l=dut.answer; r=!l; step();
            if(lights[2]!==1 || dut.score!==i+1) $fatal(1,"scoring");
            l=0;r=0;
            repeat(900) step();
        end
        if(stats!=="L816" || !lights[4]) $fatal(1,"rank");
        timed=1; l=1; step(); l=0;
        repeat(2000) step();
        if(lights[3]!==1 || dut.score!==0) $fatal(1,"timeout");
        repeat(900) step();
        l=!dut.answer; r=!l; step();
        if(lights[3]!==1 || dut.score!==0) $fatal(1,"wrong");
        m=1;step();
        if(stats!==" 2S ") $fatal(1,"lobby");
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
