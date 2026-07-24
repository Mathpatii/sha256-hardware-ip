`timescale 1ns / 1ps

module packet_buffer(

    input  wire         clk,
    input  wire         rst,

    input  wire [7:0]   rx_data,
    input  wire         rx_valid,

    output reg [511:0]  block,
    output reg          start

);
    // Packet Memory

    reg [7:0] packet_mem [0:63];
    reg [5:0] byte_count;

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

            byte_count <= 6'd0;
            block      <= 512'd0;
            start      <= 1'b0;

            for(i=0;i<64;i=i+1)
                packet_mem[i] <= 8'd0;

        end
        else
        begin

            start <= 1'b0;

            if(rx_valid_pulse)
            begin

                packet_mem[byte_count] <= rx_data;

                if(byte_count == 6'd63)
                begin

                    for(i=0;i<63;i=i+1)
                        block[511-(i*8)-:8] <= packet_mem[i];

                    block[7:0] <= rx_data;

                    start <= 1'b1;

                    byte_count <= 6'd0;

                end
                else
                begin
                    byte_count <= byte_count + 1'b1;
                end

            end

        end

    end

endmodule