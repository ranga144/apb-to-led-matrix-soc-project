// apb_regs.v
// Simple APB register file for an 8x8 frame buffer + control registers.
`timescale 1ns/1ps
module apb_regs #(
    parameter ADDR_WIDTH = 8
)(
    input  wire         pclk,
    input  wire         presetn,
    input  wire         psel,
    input  wire         penable,
    input  wire         pwrite,
    input  wire [ADDR_WIDTH-1:0] paddr,
    input  wire [31:0]  pwdata,
    output reg  [31:0]  prdata,
    output reg          pready,

    output reg  [7:0]   fb_row0,
    output reg  [7:0]   fb_row1,
    output reg  [7:0]   fb_row2,
    output reg  [7:0]   fb_row3,
    output reg  [7:0]   fb_row4,
    output reg  [7:0]   fb_row5,
    output reg  [7:0]   fb_row6,
    output reg  [7:0]   fb_row7,
    output reg  [7:0]   control,
    output reg  [7:0]   blink_rate,
    output reg  [7:0]   pwm_duty,
    output reg  [7:0]   scan_period
);

    always @(posedge pclk or negedge presetn) begin
        if (!presetn) begin
            pready <= 1'b0;
            prdata <= 32'b0;
            fb_row0 <= 8'h00;
            fb_row1 <= 8'h00;
            fb_row2 <= 8'h00;
            fb_row3 <= 8'h00;
            fb_row4 <= 8'h00;
            fb_row5 <= 8'h00;
            fb_row6 <= 8'h00;
            fb_row7 <= 8'h00;
            control <= 8'h00;
            blink_rate <= 8'h20;
            pwm_duty <= 8'hFF;
            scan_period <= 8'h10;
        end else begin
            pready <= 1'b0;
            if (psel && penable) begin
                pready <= 1'b1;
                if (pwrite) begin
                    case (paddr)
                        8'h00: fb_row0 <= pwdata[7:0];
                        8'h01: fb_row1 <= pwdata[7:0];
                        8'h02: fb_row2 <= pwdata[7:0];
                        8'h03: fb_row3 <= pwdata[7:0];
                        8'h04: fb_row4 <= pwdata[7:0];
                        8'h05: fb_row5 <= pwdata[7:0];
                        8'h06: fb_row6 <= pwdata[7:0];
                        8'h07: fb_row7 <= pwdata[7:0];
                        8'h10: control <= pwdata[7:0];
                        8'h11: blink_rate <= pwdata[7:0];
                        8'h12: pwm_duty <= pwdata[7:0];
                        8'h13: scan_period <= pwdata[7:0];
                        default: ;
                    endcase
                end else begin
                    case (paddr)
                        8'h00: prdata <= {24'b0, fb_row0};
                        8'h01: prdata <= {24'b0, fb_row1};
                        8'h02: prdata <= {24'b0, fb_row2};
                        8'h03: prdata <= {24'b0, fb_row3};
                        8'h04: prdata <= {24'b0, fb_row4};
                        8'h05: prdata <= {24'b0, fb_row5};
                        8'h06: prdata <= {24'b0, fb_row6};
                        8'h07: prdata <= {24'b0, fb_row7};
                        8'h10: prdata <= {24'b0, control};
                        8'h11: prdata <= {24'b0, blink_rate};
                        8'h12: prdata <= {24'b0, pwm_duty};
                        8'h13: prdata <= {24'b0, scan_period};
                        default: prdata <= 32'h0;
                    endcase
                end
            end else begin
                prdata <= 32'b0;
            end
        end
    end

endmodule
