// tb_apb_led_final.v
`timescale 1ns/1ps

module tb_apb_led_final;

    // APB master signals (testbench drives)
    reg         pclk;
    reg         presetn;
    reg         psel;
    reg         penable;
    reg         pwrite;
    reg  [7:0]  paddr;
    reg [31:0]  pwdata;

    // APB responses from DUT
    wire [31:0] prdata;
    wire        pready;

    // DUT outputs (LED controller)
    wire [7:0]  row;
    wire [7:0]  col;

    // Instantiate DUT (must match your design file names)
    apb_led_top dut (
        .pclk(pclk),
        .presetn(presetn),
        .psel(psel),
        .penable(penable),
        .pwrite(pwrite),
        .paddr(paddr),
        .pwdata(pwdata),
        .prdata(prdata),
        .pready(pready),
        .row(row),
        .col(col)
    );

    // Clock: 10 ns period => 100 MHz
    initial begin
        pclk = 0;
        forever #5 pclk = ~pclk;
    end

    // APB write task (Verilog-2001 style)
    task apb_write;
        input [7:0] addr;
        input [7:0] data;
        begin
            @(posedge pclk);
            psel    = 1;
            penable = 0;
            pwrite  = 1;
            paddr   = addr;
            pwdata  = {24'h0, data};
            @(posedge pclk);
            penable = 1;
            @(posedge pclk);
            // complete transfer
            psel    = 0;
            penable = 0;
            pwrite  = 0;
            paddr   = 8'h00;
            pwdata  = 32'h0;
        end
    endtask

    // APB read task (returns prdata on read)
    task apb_read;
        input [7:0] addr;
        output [31:0] rdata;
        begin
            @(posedge pclk);
            psel    = 1;
            penable = 0;
            pwrite  = 0;
            paddr   = addr;
            @(posedge pclk);
            penable = 1;
            @(posedge pclk);
            rdata = prdata;
            // complete
            psel    = 0;
            penable = 0;
            paddr   = 8'h00;
        end
    endtask

    // helper: read and check low byte equals expected
    task check_read;
        input [7:0] addr;
        input [7:0] expected;
        reg [31:0] got;
        begin
            apb_read(addr, got);
            if (got[7:0] !== expected) begin
                $display("[%0t] FAIL: Read 0x%0h expected 0x%0h got 0x%0h", $time, addr, expected, got[7:0]);
            end else begin
                $display("[%0t] OK:   Read 0x%0h == 0x%0h", $time, addr, expected);
            end
        end
    endtask

    // simple one-hot row checker (prints error if not one-hot)
    reg [31:0] row_check_count;
    always @(posedge pclk) begin
        // check only after reset released
        if (presetn) begin
            // one-hot test: exactly one bit set in row
            if (row != 8'h00) begin
                // popcount check (simple)
                if ( (row & (row - 1)) != 0 ) begin
                    $display("[%0t] ERROR: row not one-hot: %b", $time, row);
                end
            end
        end
    end

    // Test sequence
    initial begin
        // Initialize signals
        psel = 0; penable = 0; pwrite = 0; paddr = 0; pwdata = 0;
        presetn = 0;
        // Wait a few clocks with reset asserted
        repeat (10) @(posedge pclk);
        presetn = 1;
        @(posedge pclk);

        // Write checkerboard pattern to fb rows
        apb_write(8'h00, 8'b10101010); // row0 -> 0xAA
        apb_write(8'h01, 8'b01010101); // row1 -> 0x55
        apb_write(8'h02, 8'b10101010);
        apb_write(8'h03, 8'b01010101);
        apb_write(8'h04, 8'b10101010);
        apb_write(8'h05, 8'b01010101);
        apb_write(8'h06, 8'b10101010);
        apb_write(8'h07, 8'b01010101);

        // Control registers: blink enable, blink rate, pwm duty, scan period
        apb_write(8'h10, 8'b00000001); // control: blink enable = 1
        apb_write(8'h11, 8'h08);       // blink_rate = 8
        apb_write(8'h12, 8'h80);       // pwm_duty = 0x80 (50%)
        apb_write(8'h13, 8'h04);       // scan_period = 4

        // Readback and verify register contents
        check_read(8'h00, 8'hAA);
        check_read(8'h01, 8'h55);
        check_read(8'h02, 8'hAA);
        check_read(8'h03, 8'h55);
        check_read(8'h04, 8'hAA);
        check_read(8'h05, 8'h55);
        check_read(8'h06, 8'hAA);
        check_read(8'h07, 8'h55);
        check_read(8'h10, 8'h01);
        check_read(8'h11, 8'h08);
        check_read(8'h12, 8'h80);
        check_read(8'h13, 8'h04);

        // Let the design run so PWM/blink/scan are visible in the waveform
        repeat (50000) @(posedge pclk);

        $display("[%0t] TESTBENCH COMPLETE", $time);
        $finish;
    end

    initial begin
    $dumpfile("wave.vcd");

    // dump full TB
    $dumpvars(0, tb_apb_led_final);

    // dump DUT + all internal signals
    $dumpvars(0, tb_apb_led_final.dut);
    $dumpvars(0, tb_apb_led_final.dut.regs_i);
    $dumpvars(0, tb_apb_led_final.dut.scanner_i);
end

endmodule