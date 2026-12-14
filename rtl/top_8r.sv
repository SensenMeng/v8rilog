`timescale 1ns/1ps
module top_8r(
    input wire clk,rst_sw,diag_sw,
    inout wire ps2_clk,ps2_data,
    output wire [3:0] an_l,an_r,
    output wire [7:0] seg_l,seg_r,led_cursor,
    output wire [4:0] led_status
);
    (* ASYNC_REG="TRUE" *) logic [1:0] reset_sync=3,mode_sync=0;
    logic [17:0] scan=0;
    always_ff @(posedge clk) begin
        reset_sync<={reset_sync[0],rst_sw};
        mode_sync<={mode_sync[0],diag_sw};
        scan<=scan+1;
    end
    wire ready,l,r,m;
    wire [31:0] title,stats;
    ps2_mouse mouse(.clk(clk),.rst(reset_sync[1]),.ps2_clk(ps2_clk),.ps2_data(ps2_data),
        .mouse_ready(ready),.btn_left(l),.btn_right(r),.btn_middle(m));
    game8r game(.clk(clk),.rst(reset_sync[1]),.ready(ready),.timed(mode_sync[1]),
        .left_btn(l),.right_btn(r),.middle_btn(m),.title(title),.stats(stats),
        .bar(led_cursor),.lights(led_status));
    function automatic [7:0] glyph(input logic [7:0] c);
        case(c)
            "0": glyph=8'h3f;
            "1": glyph=8'h06;
            "2": glyph=8'h5b;
            "3": glyph=8'h4f;
            "4": glyph=8'h66;
            "5": glyph=8'h6d;
            "6": glyph=8'h7d;
            "7": glyph=8'h07;
            "8": glyph=8'h7f;
            "9": glyph=8'h6f;
            "-": glyph=8'h40;
            "r": glyph=8'h50;
            "A": glyph=8'h77;
            "n": glyph=8'h54;
            "b": glyph=8'h7c;
            "J": glyph=8'h1e;
            "F": glyph=8'h71;
            "E": glyph=8'h79;
            "d": glyph=8'h5e;
            "L": glyph=8'h38;
            "P": glyph=8'h73;
            "S": glyph=8'h6d;
            default: glyph=0;
        endcase
    endfunction
    wire [1:0] digit=scan[17:16];
    assign an_l=scan[15:8]==0 ? 4'b0 : 4'b1<<digit;
    assign an_r=an_l;
    assign seg_l=glyph(title[digit*8+:8]);
    assign seg_r=glyph(stats[digit*8+:8]) | ((digit==2 && stats[31:24]>="0" && stats[31:24]<="9") ? 8'h80 : 8'h00);
endmodule
