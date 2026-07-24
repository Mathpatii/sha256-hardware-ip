`timescale 1ns / 1ps

module sha_wrapper(

    // System Signals
    input  wire clk,
    input  wire rst,
    // SPI Interface
    input  wire sclk,
    input  wire cs_n,
    input  wire mosi,
    output wire miso

);
    // Internal Signals
    // SPI Slave -> Packet Buffer
    wire [7:0]   rx_data;
    wire         rx_valid;

    // Packet Buffer -> SHA Core
    wire [511:0] block;
    wire         start;

    // SHA Core Outputs
    wire [255:0] digest;
    wire         done;

    // SPI Slave
    spi_slave u_spi_slave(

        .rst      (rst),

        .sclk     (sclk),
        .cs_n     (cs_n),
        .mosi     (mosi),
        .miso     (miso),

        .rx_data  (rx_data),
        .rx_valid (rx_valid)

    );
    // Packet Buffer
    packet_buffer u_packet_buffer(

        .clk      (clk),
        .rst      (rst),

        .rx_data  (rx_data),
        .rx_valid (rx_valid),

        .block    (block),
        .start    (start)

    );
    // SHA-256 Core
    sha256_top u_sha256_top(

        .clk       (clk),
        .rst       (rst),

        .start     (start),
        .block     (block),

        .digest    (digest),
        .done      (done)

    );

endmodule