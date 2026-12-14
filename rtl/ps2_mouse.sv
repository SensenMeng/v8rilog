`timescale 1ns / 1ps

module ps2_mouse #(
    parameter integer POWERUP_CYCLES = 5_000_000,
    parameter integer RETRY_CYCLES = 50_000_000,
    parameter integer INHIBIT_CYCLES = 12_000,
    parameter integer RX_TIMEOUT_CYCLES = 200_000
) (
    input  logic clk,
    input  logic rst,
    inout  wire  ps2_clk,
    inout  wire  ps2_data,
    output logic mouse_ready,
    output logic packet_valid,
    output logic btn_left, btn_right, btn_middle,
    output logic signed [8:0] dx, dy,
    output wire  dbg_clk_level, dbg_data_level, dbg_dev_clk_fall,
    output wire  dbg_rx_valid, dbg_rx_err,
    output wire  [7:0] dbg_rx_data,
    output logic dbg_tx_ack_err,
    output wire  [2:0] dbg_state
);
    localparam integer INIT_MAX = (POWERUP_CYCLES > RETRY_CYCLES)
                                  ? POWERUP_CYCLES : RETRY_CYCLES;
    localparam integer INIT_WIDTH = (INIT_MAX < 2) ? 1 : $clog2(INIT_MAX);
    localparam integer GAP_WIDTH = (RX_TIMEOUT_CYCLES < 2) ? 1 : $clog2(RX_TIMEOUT_CYCLES);
    typedef enum logic [2:0] {
        POWERUP = 3'd0, SEND = 3'd1, WAIT_TX = 3'd2,
        WAIT_FA = 3'd3, RETRY = 3'd4, STREAM = 3'd5
    } state_t;

    state_t state;
    logic [INIT_WIDTH-1:0] init_timer;
    logic [GAP_WIDTH-1:0] gap_timer;
    logic candidate_seen;
    logic [1:0] byte_index;
    logic [7:0] byte0, byte1;
    logic tx_start, tx_busy, tx_done, tx_ack_err;
    logic [7:0] rx_data;
    logic rx_valid, rx_err;

    assign tx_start = (state == SEND) && !tx_busy;
    assign mouse_ready = (state == STREAM);
    assign dbg_rx_valid = rx_valid;
    assign dbg_rx_err = rx_err;
    assign dbg_rx_data = rx_data;
    assign dbg_state = state;

    ps2_host #(
        .INHIBIT_CYCLES(INHIBIT_CYCLES),
        .RX_TIMEOUT_CYCLES(RX_TIMEOUT_CYCLES)
    ) host (
        .clk(clk), .rst(rst), .ps2_clk(ps2_clk), .ps2_data(ps2_data),
        .tx_start(tx_start), .tx_data(8'hF4), .tx_busy(tx_busy),
        .tx_done(tx_done), .tx_ack_err(tx_ack_err),
        .rx_data(rx_data), .rx_valid(rx_valid), .rx_err(rx_err),
        .dbg_clk_level(dbg_clk_level), .dbg_data_level(dbg_data_level),
        .dbg_dev_clk_fall(dbg_dev_clk_fall)
    );

    always_ff @(posedge clk) begin
        if (rst)
            dbg_tx_ack_err <= 1'b0;
        else if (tx_done)
            dbg_tx_ack_err <= tx_ack_err;
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            state <= POWERUP;
            candidate_seen <= 1'b0;
            init_timer <= '0;
            gap_timer <= '0;
            byte_index <= '0;
            byte0 <= '0;
            byte1 <= '0;
            packet_valid <= 1'b0;
            btn_left <= 1'b0;
            btn_right <= 1'b0;
            btn_middle <= 1'b0;
            dx <= '0;
            dy <= '0;
        end else begin
            packet_valid <= 1'b0;
            case (state)
                POWERUP: begin
                    if (init_timer == POWERUP_CYCLES - 1)
                        state <= SEND;
                    else
                        init_timer <= init_timer + 1'b1;
                end

                SEND: begin
                    if (tx_start)
                        state <= WAIT_TX;
                end

                WAIT_TX: begin
                    if (tx_done) begin
                        init_timer <= '0;
                        state <= tx_ack_err ? RETRY : WAIT_FA;
                    end
                end

                WAIT_FA: begin
                    if (rx_valid && rx_data == 8'hFA)
                        state <= STREAM;
                    else if (init_timer == RETRY_CYCLES - 1)
                        state <= SEND;
                    else
                        init_timer <= init_timer + 1'b1;
                end

                RETRY, STREAM: begin
                    // Some bridges stream without acknowledging F4. Require two
                    // complete packets before accepting unsolicited movement.
                    if (state == RETRY) begin
                        if (rx_valid)
                            init_timer <= '0;
                        else if (init_timer == RETRY_CYCLES - 1) begin
                            state <= SEND;
                            byte_index <= '0;
                            candidate_seen <= 1'b0;
                        end else
                            init_timer <= init_timer + 1'b1;
                    end
                    if (rx_err) begin
                        candidate_seen <= 1'b0;
                        byte_index <= '0;
                        gap_timer <= '0;
                    end else if (rx_valid) begin
                        gap_timer <= '0;
                        case (byte_index)
                            2'd0: begin
                                if (rx_data[3] && (state == STREAM || rx_data[7:6] == 2'b00)) begin
                                    byte0 <= rx_data;
                                    byte_index <= 2'd1;
                                end else begin
                                    candidate_seen <= 1'b0;
                                end
                            end
                            2'd1: begin
                                byte1 <= rx_data;
                                byte_index <= 2'd2;
                            end
                            2'd2: begin
                                if (state == RETRY && !candidate_seen) begin
                                    candidate_seen <= 1'b1;
                                end else begin
                                    state <= STREAM;
                                    dx <= {byte0[4], byte1};
                                    dy <= {byte0[5], rx_data};
                                    {btn_middle, btn_right, btn_left} <= byte0[2:0];
                                    packet_valid <= 1'b1;
                                end
                                byte_index <= '0;
                            end
                            default: byte_index <= '0;
                        endcase
                    end else if (byte_index != 0) begin
                        // Count from the last complete byte, including time for the next frame.
                        if (gap_timer == RX_TIMEOUT_CYCLES - 1) begin
                            candidate_seen <= 1'b0;
                            byte_index <= '0;
                            gap_timer <= '0;
                        end else begin
                            gap_timer <= gap_timer + 1'b1;
                        end
                    end
                end

                default: state <= POWERUP;
            endcase
        end
    end
endmodule
