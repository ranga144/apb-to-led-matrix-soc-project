// apb_led_top.v
// Top module: simple APB slave registers + LED scanner
`timescale 1ns/1ps
module apb_led_top (
    input  wire         pclk,
    input  wire         presetn,   // active low sync reset
    input  wire         psel,
    input  wire         penable,
    input  wire         pwrite,
    input  wire [7:0]   paddr,     // we only need small address space
    input  wire [31:0]  pwdata,
    output wire [31:0]  prdata,
    output wire         pready,

    // LED matrix outputs (active high row/col convention can be swapped)
    output wire [7:0]   row,       // row select (one-hot)
    output wire [7:0]   col        // column outputs (active high lights LED in intersection)
);

    // APB register file instance
    wire [7:0] fb_row [7:0]; // frame buffer rows read by scanner
    wire [7:0] control;
    wire [7:0] blink_rate;
    wire [7:0] pwm_duty;
    wire [7:0] scan_period;

    apb_regs #(
        .ADDR_WIDTH(8)
    ) regs_i (
        .pclk(pclk),
        .presetn(presetn),
        .psel(psel),
        .penable(penable),
        .pwrite(pwrite),
        .paddr(paddr),
        .pwdata(pwdata),
        .prdata(prdata),
        .pready(pready),

        .fb_row0(fb_row[0]),
        .fb_row1(fb_row[1]),
        .fb_row2(fb_row[2]),
        .fb_row3(fb_row[3]),
        .fb_row4(fb_row[4]),
        .fb_row5(fb_row[5]),
        .fb_row6(fb_row[6]),
        .fb_row7(fb_row[7]),

        .control(control),
        .blink_rate(blink_rate),
        .pwm_duty(pwm_duty),
        .scan_period(scan_period)
    );

    // LED scanner (FSM)
    led_scanner scanner_i (
        .clk(pclk),
        .rstn(presetn),

        .fb_row0(fb_row[0]),
        .fb_row1(fb_row[1]),
        .fb_row2(fb_row[2]),
        .fb_row3(fb_row[3]),
        .fb_row4(fb_row[4]),
        .fb_row5(fb_row[5]),
        .fb_row6(fb_row[6]),
        .fb_row7(fb_row[7]),

        .control(control),
        .blink_rate(blink_rate),
        .pwm_duty(pwm_duty),
        .scan_period(scan_period),

        .row_out(row),
        .col_out(col)
    );

endmodule
