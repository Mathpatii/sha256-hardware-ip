`timescale 1ns / 1ps

module hash_registers(

    input  wire        clk,
    input  wire        rst,

    // Control Signals
    input  wire        load,
    input  wire        update,

    // Initial / Chaining Hash State
    input  wire [31:0] H0_in,
    input  wire [31:0] H1_in,
    input  wire [31:0] H2_in,
    input  wire [31:0] H3_in,
    input  wire [31:0] H4_in,
    input  wire [31:0] H5_in,
    input  wire [31:0] H6_in,
    input  wire [31:0] H7_in,

    // Compression Round Outputs
    input  wire [31:0] new_a,
    input  wire [31:0] new_b,
    input  wire [31:0] new_c,
    input  wire [31:0] new_d,
    input  wire [31:0] new_e,
    input  wire [31:0] new_f,
    input  wire [31:0] new_g,
    input  wire [31:0] new_h,

    // Working Register Outputs
    output reg [31:0] a,
    output reg [31:0] b,
    output reg [31:0] c,
    output reg [31:0] d,
    output reg [31:0] e,
    output reg [31:0] f,
    output reg [31:0] g,
    output reg [31:0] h

);

    always @(posedge clk or posedge rst)
    begin

        if(rst)
        begin

            a <= 32'd0;
            b <= 32'd0;
            c <= 32'd0;
            d <= 32'd0;
            e <= 32'd0;
            f <= 32'd0;
            g <= 32'd0;
            h <= 32'd0;

        end

        else if(load)
        begin

            a <= H0_in;
            b <= H1_in;
            c <= H2_in;
            d <= H3_in;
            e <= H4_in;
            f <= H5_in;
            g <= H6_in;
            h <= H7_in;

        end

        else if(update)
        begin

            a <= new_a;
            b <= new_b;
            c <= new_c;
            d <= new_d;
            e <= new_e;
            f <= new_f;
            g <= new_g;
            h <= new_h;

        end

    end

endmodule