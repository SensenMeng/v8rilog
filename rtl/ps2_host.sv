`timescale 1ns / 1ps

module ps2_host #(
    parameter integer CLK_FREQ_HZ = 100_000_000,
    parameter integer INHIBIT_CYCLES = (CLK_FREQ_HZ / 100_000) * 12,
    parameter integer RX_TIMEOUT_CYCLES = CLK_FREQ_HZ / 500
) (
    input  logic clk,
    input  logic rst,
    inout  wire  ps2_clk,
    inout  wire  ps2_data,
    input  logic tx_start,
    input  logic [7:0] tx_data,
    output logic tx_busy,
    output logic tx_done,
    output logic tx_ack_err,
    output logic [7:0] rx_data,
    output logic rx_valid,
    output logic rx_err,
    output wire  dbg_clk_level, dbg_data_level, dbg_dev_clk_fall
);
    localparam integer REQUEST_CYCLES = (INHIBIT_CYCLES < 12) ? 1 : INHIBIT_CYCLES / 12;
    // A device can take longer to begin clocking than it takes between bits.
    localparam integer TX_START_TIMEOUT_CYCLES = RX_TIMEOUT_CYCLES * 8;
    localparam integer MAX_TIMER_CYCLES = (INHIBIT_CYCLES > TX_START_TIMEOUT_CYCLES)
                                          ? INHIBIT_CYCLES : TX_START_TIMEOUT_CYCLES;
    localparam integer TIMER_WIDTH = (MAX_TIMER_CYCLES < 2) ? 1 : $clog2(MAX_TIMER_CYCLES);

    typedef enum logic [2:0] {
        IDLE, TX_INHIBIT, TX_REQUEST, TX_CLOCK, TX_RELEASE, RX_FRAME
    } state_t;

    state_t state;
    logic ps2_clk_oe, ps2_data_oe;
    (* ASYNC_REG = "TRUE" *) logic [1:0] clk_sync, data_sync;
    logic [7:0] clk_samples, data_samples;
    logic clk_filt, data_filt, clk_previous;
    wire clk_fall = clk_previous && !clk_filt;
    logic [TIMER_WIDTH-1:0] timer;
    logic [3:0] bit_index;
    logic [7:0] tx_buf, rx_byte;
    logic rx_parity, ack_error;

    assign ps2_clk = ps2_clk_oe ? 1'b0 : 1'bz;
    assign ps2_data = ps2_data_oe ? 1'b0 : 1'bz;
    assign tx_busy = (state != IDLE) && (state != RX_FRAME);
    assign dbg_clk_level = clk_filt;
    assign dbg_data_level = data_filt;
    assign dbg_dev_clk_fall = clk_fall && !ps2_clk_oe;

    always_ff @(posedge clk) begin
        if (rst) begin
            clk_sync <= 2'b11;
            data_sync <= 2'b11;
            clk_samples <= 8'hFF;
            data_samples <= 8'hFF;
            clk_filt <= 1'b1;
            data_filt <= 1'b1;
            clk_previous <= 1'b1;
        end else begin
            clk_sync <= {clk_sync[0], ps2_clk};
            data_sync <= {data_sync[0], ps2_data};
            clk_samples <= {clk_samples[6:0], clk_sync[1]};
            data_samples <= {data_samples[6:0], data_sync[1]};

            if (&clk_samples)
                clk_filt <= 1'b1;
            else if (~|clk_samples)
                clk_filt <= 1'b0;

            if (&data_samples)
                data_filt <= 1'b1;
            else if (~|data_samples)
                data_filt <= 1'b0;

            clk_previous <= clk_filt;
        end
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            timer <= '0;
            bit_index <= '0;
            ps2_clk_oe <= 1'b0;
            ps2_data_oe <= 1'b0;
            tx_buf <= '0;
            ack_error <= 1'b0;
            tx_done <= 1'b0;
            tx_ack_err <= 1'b0;
            rx_byte <= '0;
            rx_parity <= 1'b0;
            rx_data <= '0;
            rx_valid <= 1'b0;
            rx_err <= 1'b0;
        end else begin
            tx_done <= 1'b0;
            tx_ack_err <= 1'b0;
            rx_valid <= 1'b0;
            rx_err <= 1'b0;
            timer <= timer + 1'b1;

            // A host inhibit can interrupt a partially received device frame.
            if (tx_start && !tx_busy) begin
                tx_buf <= tx_data;
                ps2_clk_oe <= 1'b1;
                timer <= '0;
                bit_index <= '0;
                state <= TX_INHIBIT;
            end else begin
                case (state)
                    IDLE: begin
                        timer <= '0;
                        if (clk_fall && !data_filt) begin
                            bit_index <= '0;
                            state <= RX_FRAME;
                        end
                    end

                    TX_INHIBIT: begin
                        if (timer == INHIBIT_CYCLES - 1) begin
                            ps2_data_oe <= 1'b1;
                            timer <= '0;
                            state <= TX_REQUEST;
                        end
                    end

                    TX_REQUEST: begin
                        if (timer == REQUEST_CYCLES - 1) begin
                            ps2_clk_oe <= 1'b0;
                            timer <= '0;
                            state <= TX_CLOCK;
                        end
                    end

                    TX_CLOCK: begin
                        if (clk_fall) begin
                            timer <= '0;
                            bit_index <= bit_index + 1'b1;
                            // Change data while clock is low. The device reads on rises.
                            case (bit_index)
                                4'd8: ps2_data_oe <= ^tx_buf;
                                4'd9: ps2_data_oe <= 1'b0;
                                4'd10: begin
                                    ack_error <= data_filt;
                                    state <= TX_RELEASE;
                                end
                                default: ps2_data_oe <= !tx_buf[bit_index[2:0]];
                            endcase
                        end else if ((bit_index == 0 && timer == TX_START_TIMEOUT_CYCLES - 1) ||
                                     (bit_index != 0 && timer == RX_TIMEOUT_CYCLES - 1)) begin
                            ps2_data_oe <= 1'b0;
                            tx_done <= 1'b1;
                            tx_ack_err <= 1'b1;
                            state <= IDLE;
                        end
                    end

                    TX_RELEASE: begin
                        if (clk_filt && data_filt) begin
                            tx_done <= 1'b1;
                            tx_ack_err <= ack_error;
                            state <= IDLE;
                        end else if (timer == RX_TIMEOUT_CYCLES - 1) begin
                            tx_done <= 1'b1;
                            tx_ack_err <= 1'b1;
                            state <= IDLE;
                        end
                    end

                    RX_FRAME: begin
                        if (clk_fall) begin
                            timer <= '0;
                            bit_index <= bit_index + 1'b1;
                            case (bit_index)
                                4'd8: rx_parity <= data_filt;
                                4'd9: begin
                                    if (data_filt && (^rx_byte ^ rx_parity)) begin
                                        rx_data <= rx_byte;
                                        rx_valid <= 1'b1;
                                    end else begin
                                        rx_err <= 1'b1;
                                    end
                                    state <= IDLE;
                                end
                                default: rx_byte[bit_index[2:0]] <= data_filt;
                            endcase
                        end else if (timer == RX_TIMEOUT_CYCLES - 1) begin
                            rx_err <= 1'b1;
                            state <= IDLE;
                        end
                    end

                    default: state <= IDLE;
                endcase
            end
        end
    end
endmodule
