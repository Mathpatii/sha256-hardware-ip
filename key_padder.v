`timescale 1ns / 1ps

module key_padder #(

    // Left-aligned 512-bit key block. The default preserves the fixed
    // 128-bit pre-shared key used by the production HMAC top level.
    parameter [511:0] SECRET_KEY_BLOCK = 512'hA73F91C25E8DB4F167A93CDE12F85B4000000000000000000000000000000000000000000000000000000000000000000

)(

    output wire [511:0] ipad_key,
    output wire [511:0] opad_key

);

localparam [511:0] IPAD = {64{8'h36}};
localparam [511:0] OPAD = {64{8'h5C}};

assign ipad_key = SECRET_KEY_BLOCK ^ IPAD;
assign opad_key = SECRET_KEY_BLOCK ^ OPAD;

endmodule
