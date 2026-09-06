`timescale 1ns / 1ps

module hmac_top(

    input  wire         clk,
    input  wire         rst,
    input  wire         start,
    input  wire [255:0] packet,
    output wire [255:0] hmac,
    output wire         done

);

wire [511:0] ipad_key;
wire [511:0] opad_key;
wire [511:0] sha_block;
wire [255:0] sha_digest;
wire         sha_start;
wire         sha_done;
wire         sha_chain_load;
wire [255:0] sha_chain_state;

key_padder u_key_padder(
    .ipad_key(ipad_key),
    .opad_key(opad_key)
);

hmac_controller u_hmac_controller(
    .clk             (clk),
    .rst             (rst),
    .start           (start),
    .packet          (packet),
    .ipad_key        (ipad_key),
    .opad_key        (opad_key),
    .sha_start       (sha_start),
    .sha_block       (sha_block),
    .sha_chain_load  (sha_chain_load),
    .sha_chain_state (sha_chain_state),
    .sha_digest      (sha_digest),
    .sha_done        (sha_done),
    .hmac            (hmac),
    .done            (done)
);

sha256_top u_sha256_top(
    .clk         (clk),
    .rst         (rst),
    .start       (sha_start),
    .block       (sha_block),
    .chain_load  (sha_chain_load),
    .chain_state (sha_chain_state),
    .digest      (sha_digest),
    .done        (sha_done)
);

endmodule