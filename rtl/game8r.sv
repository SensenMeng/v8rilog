`timescale 1ns/1ps
module game8r #(parameter integer MS=100000)(
    input wire clk,rst,ready,timed,left_btn,right_btn,middle_btn,
    output logic [31:0] title,stats,
    output logic [7:0] bar,
    output wire [4:0] lights
);
    typedef enum logic [2:0] {LOBBY,ASK,RESULT,DONE} phase_t;
    phase_t phase;
    logic [2:0] prev;
    wire [2:0] buttons={middle_btn,right_btn,left_btn};
    wire [2:0] press=buttons & ~prev;
    logic [15:0] rng=16'hace1;
    logic [5:0] card, stride;
    logic [4:0] score,number;
    logic [9:0] divider;
    logic [19:0] cycles;
    logic [3:0] ticks;
    logic challenge,correct;
    wire ms_tick=cycles==MS-1;
    logic answer;
    wire choice=(buttons[1:0]!=3 && |press[1:0]);
    wire expired=challenge && ms_tick && divider==249 && ticks==1;
    wire [4:0] rank_id=score==16 ? 5'd8 : 1+(score*7)/16;

    // An odd increment visits all 64 entries. Scramble the index
    // so adjacent answers do not alternate predictably.
    logic [5:0] index_q;
    always_comb card={index_q[4:0],index_q[5]^index_q[1]^index_q[0]};
    always_ff @(posedge clk) begin
        rng <= {rng[14:0],rng[15]^rng[13]^rng[12]^rng[10]};
        prev <= buttons;
        if (rst || !ready || press[2]) begin
            phase<=LOBBY;
            number<=1;
            score<=0;
            cycles<=0;
            divider<=0;
            ticks<=8;
            correct<=0;
            challenge<=0;
            index_q<=0;
            stride<=1;
        end else begin
            cycles<=ms_tick ? 0 : cycles+1;
            case(phase)
                LOBBY,DONE: if(press[0] && !right_btn) begin
                    challenge<=timed;
                    index_q<=rng[5:0];
                    stride<={rng[10:6],1'b1};
                    score<=0;
                    number<=1;
                    phase<=ASK;
                    cycles<=0;
                    divider<=0;
                    ticks<=8;
                end
                ASK: if(choice || expired) begin
                    correct<=choice && press[0]==answer;
                    if(choice && press[0]==answer) score<=score+1;
                    phase<=RESULT;
                    divider<=0;
                    cycles<=0;
                end else if(challenge && ms_tick) begin
                    if(divider==249) begin
                        ticks<=ticks-1;
                        divider<=0;
                    end else divider<=divider+1;
                end
                RESULT: if(ms_tick) begin
                    if(divider==899) begin
                        if(number==16) phase<=DONE;
                        else begin
                            phase<=ASK;
                            index_q<=index_q+stride;
                            number<=number+1;
                            ticks<=8;
                        end
                        divider<=0;
                    end else divider<=divider+1;
                end
                default: phase<=LOBBY;
            endcase
        end
    end

    function automatic [15:0] digits(input logic [4:0] n);
        digits=n>=10 ? 16'h3130+(n-10) : 16'h3030+n;
    endfunction
    assign lights={phase==DONE,phase==RESULT && !correct,
                   phase==RESULT && correct,phase==LOBBY ? timed : challenge,ready};
    always_comb begin
        case(card)
            0: {answer,title} = {1'b1, "0881"};
            1: {answer,title} = {1'b1, "888 "};
            2: {answer,title} = {1'b0, "r30r"};
            3: {answer,title} = {1'b0, "2031"};
            4: {answer,title} = {1'b0, "r252"};
            5: {answer,title} = {1'b0, "5255"};
            6: {answer,title} = {1'b1, "1828"};
            7: {answer,title} = {1'b0, "8352"};
            8: {answer,title} = {1'b1, " r8 "};
            9: {answer,title} = {1'b0, "2823"};
            10: {answer,title} = {1'b1, "8288"};
            11: {answer,title} = {1'b0, "3322"};
            12: {answer,title} = {1'b0, " 82 "};
            13: {answer,title} = {1'b1, " 8  "};
            14: {answer,title} = {1'b1, "8r8 "};
            15: {answer,title} = {1'b1, "5887"};
            16: {answer,title} = {1'b0, "8nb "};
            17: {answer,title} = {1'b0, "7557"};
            18: {answer,title} = {1'b1, "5380"};
            19: {answer,title} = {1'b0, " nb "};
            20: {answer,title} = {1'b0, "8r02"};
            21: {answer,title} = {1'b0, "802 "};
            22: {answer,title} = {1'b0, "1970"};
            23: {answer,title} = {1'b0, "5271"};
            24: {answer,title} = {1'b0, "0812"};
            25: {answer,title} = {1'b0, " 2  "};
            26: {answer,title} = {1'b0, "7227"};
            27: {answer,title} = {1'b0, "5717"};
            28: {answer,title} = {1'b0, "1237"};
            29: {answer,title} = {1'b1, "r028"};
            30: {answer,title} = {1'b1, "8807"};
            31: {answer,title} = {1'b0, "820 "};
            32: {answer,title} = {1'b1, "808 "};
            33: {answer,title} = {1'b0, "0302"};
            34: {answer,title} = {1'b0, " 8r "};
            35: {answer,title} = {1'b0, "1234"};
            36: {answer,title} = {1'b0, "88r "};
            37: {answer,title} = {1'b1, "nb8 "};
            38: {answer,title} = {1'b0, "8821"};
            39: {answer,title} = {1'b1, "8088"};
            40: {answer,title} = {1'b1, " 28 "};
            41: {answer,title} = {1'b0, "0321"};
            42: {answer,title} = {1'b0, "7535"};
            43: {answer,title} = {1'b0, "8Jb "};
            44: {answer,title} = {1'b0, "875r"};
            45: {answer,title} = {1'b1, "5728"};
            46: {answer,title} = {1'b0, " Jb "};
            47: {answer,title} = {1'b0, "0235"};
            48: {answer,title} = {1'b1, " 18 "};
            49: {answer,title} = {1'b0, " r  "};
            50: {answer,title} = {1'b1, "8881"};
            51: {answer,title} = {1'b1, "72r8"};
            52: {answer,title} = {1'b1, "228 "};
            53: {answer,title} = {1'b1, "3887"};
            54: {answer,title} = {1'b1, "8730"};
            55: {answer,title} = {1'b0, "527r"};
            56: {answer,title} = {1'b1, "2588"};
            57: {answer,title} = {1'b1, "Jb8 "};
            58: {answer,title} = {1'b0, "8072"};
            59: {answer,title} = {1'b1, "2800"};
            60: {answer,title} = {1'b0, "3r1r"};
            61: {answer,title} = {1'b1, "2r80"};
            62: {answer,title} = {1'b0, "2222"};
            63: {answer,title} = {1'b0, "808r"};
        endcase
        stats={digits(number),digits(score)};
        bar=8'hff << (8-ticks);
        case(phase)
            LOBBY: begin
                title=" 8r ";
                stats=!ready ? "----" : timed ? " 2S " : "FrEE";
                bar=ready ? 8'h81 : 0;
            end
            RESULT: begin
                stats={correct ? " P" : " F",answer ? " A" : " n"};
                bar=correct ? 8'hff : 8'h00;
            end
            DONE: begin
                title=" End";
                stats={"L",8'h30+rank_id,digits(score)};
                bar=8'hff << (8-rank_id);
            end
            default: ;
        endcase
    end
endmodule
