`timescale 1ns / 1ps

module sha_wrapper_tb;

    reg clk;
    reg rst;

    reg  sclk;
    reg  cs_n;
    reg  mosi;
    wire miso;

    // ------------------------------------------------------------------
    // DUT
    // ------------------------------------------------------------------
    sha_wrapper dut(

        .clk  (clk),
        .rst  (rst),

        .sclk (sclk),
        .cs_n (cs_n),
        .mosi (mosi),
        .miso (miso)

    );

    // System clock: 100 MHz
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // SPI clock: 10 MHz (>=10 system clocks per SPI edge, safely
    // clears the CDC synchronizers in this design)
    initial sclk = 1'b0;

    localparam [7:0] CMD_WRITE  = 8'h01;
    localparam [7:0] CMD_READ   = 8'h02;
    localparam [7:0] CMD_STATUS = 8'h03;

    reg [255:0] test_packet;
    reg [255:0] captured_hmac;
    reg [7:0]   tx_byte;
    reg [7:0]   status_byte;
    integer     byte_idx;
    integer     bit_idx;
    integer     poll_count;

    // Sends one byte MSB-first, sampled by the DUT on sclk's rising edge.
    task spi_send_byte(input [7:0] data);
        begin
            for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1)
            begin
                #20;
                mosi = data[bit_idx];
                sclk = 1'b1;
                #20;
                sclk = 1'b0;
            end
        end
    endtask

    // Sends one dummy byte while capturing whatever the DUT drives back
    // on miso.
    task spi_read_byte(output [7:0] data_out);
        begin
            for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1)
            begin
                #20;
                mosi = 1'b0;
                sclk = 1'b1;
                data_out[bit_idx] = miso;
                #20;
                sclk = 1'b0;
            end
        end
    endtask

    initial begin

        rst           = 1'b1;
        cs_n          = 1'b1;
        mosi          = 1'b0;
        test_packet   = 256'h00112233445566778899AABBCCDDEEFF102132435465768798A9BACBDCEDFE0F;
        captured_hmac = 256'd0;
        poll_count    = 0;

        #50;
        rst = 1'b0;
        #50;

        // ---- WRITE transaction: cmd + 32 packet bytes ----
        cs_n = 1'b0;
        spi_send_byte(CMD_WRITE);
        for (byte_idx = 0; byte_idx < 32; byte_idx = byte_idx + 1)
        begin
            tx_byte = test_packet[255-(byte_idx*8) -: 8];
            spi_send_byte(tx_byte);
        end
        cs_n = 1'b1;

        // ---- Host polls STATUS over SPI (no dedicated pin) ----
        status_byte = 8'h00;
        while (!status_byte[7])
        begin
            #40;
            cs_n = 1'b0;
            spi_send_byte(CMD_STATUS);
            spi_read_byte(status_byte);
            cs_n = 1'b1;
            poll_count = poll_count + 1;
            if (poll_count > 200)
                $fatal(1, "STATUS never reported ready — polling gave up");
        end

        $display("STATUS reported ready after %0d polls", poll_count);

        // ---- READ transaction: cmd + 32 dummy clocks, capture miso ----
        #40;
        cs_n = 1'b0;
        spi_send_byte(CMD_READ);
        for (byte_idx = 0; byte_idx < 32; byte_idx = byte_idx + 1)
        begin
            spi_read_byte(tx_byte);
            captured_hmac[255-(byte_idx*8) -: 8] = tx_byte;
        end
        cs_n = 1'b1;

        #40;

        $display("Captured HMAC (via MISO) = %064h", captured_hmac);

        if (captured_hmac !== 256'h69d36fb7fb719a97c87f12082fe8328f773fc3660432288a6d430bf1d9c752ce)
        begin
            $display("Expected                = 69d36fb7fb719a97c87f12082fe8328f773fc3660432288a6d430bf1d9c752ce");
            $fatal(1, "sha_wrapper WRITE/STATUS/READ SPI round-trip test failed");
        end

        // ---- Confirm STATUS now reports not-ready again (consumed) ----
        #40;
        cs_n = 1'b0;
        spi_send_byte(CMD_STATUS);
        spi_read_byte(status_byte);
        cs_n = 1'b1;

        if (status_byte[7] !== 1'b0)
            $fatal(1, "STATUS still reports ready after the result was read");

        $display("sha_wrapper WRITE/STATUS/READ SPI round-trip test passed");

        #50;
        $finish;

    end

    initial begin
        $dumpfile("sha_wrapper_tb.vcd");
        $dumpvars(0, sha_wrapper_tb);
    end

endmodule