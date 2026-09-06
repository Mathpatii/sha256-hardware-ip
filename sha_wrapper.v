`timescale 1ns / 1ps

module sha_wrapper(

    // System Signals

    input  wire         clk,
    input  wire         rst,

    // SPI Interface — the only external interface; STM32 is master.
    // Protocol: every transaction begins with a 1-byte command
    //   0x01 (WRITE)  — followed by 32 bytes: the packet to authenticate
    //   0x02 (READ)   — followed by 32 clocks: FPGA drives the 256-bit
    //                   HMAC result out on miso (mosi ignored)
    //   0x03 (STATUS) — followed by 1 clock: FPGA drives a single
    //                   status bit on miso, bit7=1 means "HMAC ready"
    // There is no separate ready/interrupt pin — the host polls with
    // STATUS over the same 4 wires as everything else.

    input  wire         sclk,
    input  wire         cs_n,
    input  wire         mosi,
    output wire         miso

);

    // SPI Slave <-> Packet Buffer / Response Controller

    wire [7:0]   rx_data;
    wire         rx_valid;
    wire [255:0] hmac_result;
    wire         hmac_ready;
    wire         read_done;

    // Packet Buffer -> HMAC Core

    wire [255:0] packet;
    wire         start;

    // HMAC Core -> Response Controller

    wire [255:0] hmac_value;
    wire         hmac_done;

    // SPI Slave

    spi_slave u_spi_slave(

        .rst         (rst),

        .sclk        (sclk),
        .cs_n        (cs_n),
        .mosi        (mosi),
        .miso        (miso),

        .rx_data     (rx_data),
        .rx_valid    (rx_valid),

        .tx_data     (hmac_result),
        .hmac_ready  (hmac_ready),
        .read_done   (read_done)

    );

    // Packet Buffer

    packet_buffer u_packet_buffer(

        .clk      (clk),
        .rst      (rst),

        .rx_data  (rx_data),
        .rx_valid (rx_valid),

        .packet   (packet),
        .start    (start)

    );

    // HMAC-SHA256 Core
    // (Internally chains SHA-256 across the ipad/message/opad/digest
    // blocks via hmac_controller + sha256_top's chain_load/chain_state.)

    hmac_top u_hmac_top(

        .clk    (clk),
        .rst    (rst),

        .start  (start),
        .packet (packet),

        .hmac   (hmac_value),
        .done   (hmac_done)

    );

    // Response Controller
    // Latches the result, tracks internal readiness, and safely
    // returns read_done from the sclk domain back into clk domain.
    // hmac_ready here is purely internal — reported to the host only
    // via spi_slave's STATUS command, never as a physical pin.

    hmac_response_ctrl u_hmac_response_ctrl(

        .clk         (clk),
        .rst         (rst),

        .start       (start),
        .hmac_done   (hmac_done),
        .hmac_in     (hmac_value),

        .read_done   (read_done),

        .hmac_result (hmac_result),
        .hmac_ready  (hmac_ready)

    );

endmodule