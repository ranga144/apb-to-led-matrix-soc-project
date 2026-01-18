// led_scanner.v
// FSM to multiplex 8 rows. Applies global blink and global PWM duty (8-bit).
// Inputs: frame buffer rows, control, blink rate, global pwm duty and scan period.
// Outputs: row_out (one-hot), col_out (8-bit pattern to drive columns)

`timescale 1ns/1ps
module led_scanner (
    input  wire         clk,
    input  wire         rstn,

    input  wire [7:0]   fb_row0,
    input  wire [7:0]   fb_row1,
    input  wire [7:0]   fb_row2,
    input  wire [7:0]   fb_row3,
    input  wire [7:0]   fb_row4,
    input  wire [7:0]   fb_row5,
    input  wire [7:0]   fb_row6,
    input  wire [7:0]   fb_row7,

    input  wire [7:0]   control,
    input  wire [7:0]   blink_rate,
    input  wire [7:0]   pwm_duty,
    input  wire [7:0]   scan_period,

    output reg  [7:0]   row_out,
    output reg  [7:0]   col_out
);

    // control bits
    wire blink_en = control[0];

    // current row index
    reg [2:0] current_row;

    // one-hot row encoder
    function [7:0] one_hot;
        input [2:0] idx;
        begin
            one_hot = 8'b0;
            one_hot[idx] = 1'b1;
        end
    endfunction

    // frame buffer mux
    reg [7:0] current_pattern;
    always @(*) begin
        case (current_row)
            3'd0: current_pattern = fb_row0;
            3'd1: current_pattern = fb_row1;
            3'd2: current_pattern = fb_row2;
            3'd3: current_pattern = fb_row3;
            3'd4: current_pattern = fb_row4;
            3'd5: current_pattern = fb_row5;
            3'd6: current_pattern = fb_row6;
            3'd7: current_pattern = fb_row7;
            default: current_pattern = 8'h00;
        endcase
    end

    // scan counter
    reg [15:0] scan_cnt;
    wire scan_tick = (scan_cnt == 16'h0);

    // blink logic
    reg [23:0] blink_cnt;
    reg        blink_phase;

    // pwm counter
    reg [7:0] pwm_cnt;

    // main FSM
    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            current_row <= 3'd0;
            scan_cnt    <= 16'd0;
            blink_cnt   <= 24'd0;
            blink_phase <= 1'b0;
            pwm_cnt     <= 8'd0;
            row_out     <= 8'b0;
            col_out     <= 8'b0;
        end else begin
            // scan timing
            if (scan_cnt == 16'h0)
                scan_cnt <= {8'd0, scan_period};
            else
                scan_cnt <= scan_cnt - 1;

            // blink timing
            if (blink_en) begin
                if (blink_cnt == 24'h0) begin
                    blink_cnt   <= {16'h0, blink_rate};
                    blink_phase <= ~blink_phase;
                end else begin
                    blink_cnt <= blink_cnt - 1;
                end
            end else begin
                blink_phase <= 1'b0;
                blink_cnt   <= 24'h0;
            end

            // pwm counter
            pwm_cnt <= pwm_cnt + 1;

            // advance row
            if (scan_tick)
                current_row <= current_row + 1;

            // outputs
            row_out <= one_hot(current_row);

            if (blink_en && blink_phase) begin
                col_out <= 8'h00;
            end else begin
                if (pwm_cnt < pwm_duty)
                    col_out <= current_pattern;
                else
                    col_out <= 8'h00;
            end
        end
    end

endmodule
