`timescale 1ns / 1ps

module packet_buffer(

    input  wire         clk,
    input  wire         rst,

    input  wire [7:0]   rx_data,
    input  wire         rx_valid,

    // 256-bit packet (32 bytes) — matches hmac_top's `packet` input.
    output reg [255:0]  packet,
    output reg          start

);
    // Packet Memory (32 bytes = 256 bits)

    reg [7:0] packet_mem [0:31];
    reg [4:0] byte_count;   // 0..31

    integer i;

    // CDC Synchronizer

    reg rx_valid_sync0;
    reg rx_valid_sync1;
    reg rx_valid_sync2;

    always @(posedge clk or posedge rst)
    begin
        if (rst)
        begin
            rx_valid_sync0 <= 1'b0;
            rx_valid_sync1 <= 1'b0;
            rx_valid_sync2 <= 1'b0;
        end
        else
        begin
            rx_valid_sync0 <= rx_valid;
            rx_valid_sync1 <= rx_valid_sync0;
            rx_valid_sync2 <= rx_valid_sync1;
        end
    end

    wire rx_valid_pulse;

    assign rx_valid_pulse = rx_valid_sync1 & ~rx_valid_sync2;

    // Packet Assembly

    always @(posedge clk or posedge rst)
    begin

        if (rst)
        begin

            byte_count <= 5'd0;
            packet     <= 256'd0;
            start      <= 1'b0;

            for(i=0;i<32;i=i+1)
                packet_mem[i] <= 8'd0;

        end
        else
        begin

            start <= 1'b0;

            if(rx_valid_pulse)
            begin

                packet_mem[byte_count] <= rx_data;

                if(byte_count == 5'd31)
                begin

                    for(i=0;i<31;i=i+1)
                        packet[255-(i*8)-:8] <= packet_mem[i];

                    packet[7:0] <= rx_data;

                    start <= 1'b1;

                    byte_count <= 5'd0;

                end
                else
                begin
                    byte_count <= byte_count + 1'b1;
                end

            end

        end

    end

endmodule