`timescale 1ns / 1ps

module spi_slave(

    input  wire       rst,

    input  wire       sclk,
    input  wire       cs_n,
    input  wire       mosi,
    output wire       miso,

    // Output to Packet Buffer
    output reg [7:0]  rx_data,
    output reg        rx_valid

);

    // Stores incoming serial bits
    reg [7:0] shift_reg;

    // Counts received bits (0-7)
    reg [2:0] bit_count;

    assign miso = 1'b0;

    always @(posedge sclk or posedge rst)
    begin

        if (rst)
        begin
            shift_reg <= 8'd0;
            bit_count <= 3'd0;
            rx_data   <= 8'd0;
            rx_valid  <= 1'b0;
        end

        else
        begin

            // Default:
            // rx_valid should remain HIGH for only one SCLK cycle
            rx_valid <= 1'b0;

        
            if (!cs_n)
            begin

                // Shift incoming bit into register
                // MSB First
                shift_reg <= {shift_reg[6:0], mosi};

                if (bit_count == 3'd7)
                begin

                    // Assemble received byte
                    rx_data  <= {shift_reg[6:0], mosi};

                    // Indicate byte received
                    rx_valid <= 1'b1;

                    // Restart bit counter
                    bit_count <= 3'd0;

                end
                else
                begin
                    // Continue receiving bits
                    bit_count <= bit_count + 1'b1;
                end

            end
            else
            begin
                bit_count <= 3'd0;
            end

        end

    end

endmodule