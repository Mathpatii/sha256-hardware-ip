
module compression_round(

    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [31:0] c,
    input  wire [31:0] d,
    input  wire [31:0] e,
    input  wire [31:0] f,
    input  wire [31:0] g,
    input  wire [31:0] h,

    input  wire [31:0] W,
    input  wire [31:0] K,

    output wire [31:0] new_a,
    output wire [31:0] new_b,
    output wire [31:0] new_c,
    output wire [31:0] new_d,
    output wire [31:0] new_e,
    output wire [31:0] new_f,
    output wire [31:0] new_g,
    output wire [31:0] new_h

);

function [31:0] rotr32;

    input [31:0] x;
    input [4:0]  n;

begin

    rotr32 = (x >> n) | (x << (32 - n));

end

endfunction

wire [31:0] SIGMA0;
wire [31:0] SIGMA1;

wire [31:0] CH;
wire [31:0] MAJ;

wire [31:0] T1;
wire [31:0] T2;



// Σ0(a)
assign SIGMA0 =
        rotr32(a, 2) ^
        rotr32(a,13) ^
        rotr32(a,22);

// Σ1(e)
assign SIGMA1 =
        rotr32(e, 6) ^
        rotr32(e,11) ^
        rotr32(e,25);

// Ch(e,f,g)
assign CH =
        (e & f) ^
        (~e & g);

// Maj(a,b,c)
assign MAJ =
        (a & b) ^
        (a & c) ^
        (b & c);



assign T1 =
        h +
        SIGMA1 +
        CH +
        K +
        W;

assign T2 =
        SIGMA0 +
        MAJ;


assign new_a = T1 + T2;
assign new_b = a;
assign new_c = b;
assign new_d = c;

assign new_e = d + T1;
assign new_f = e;
assign new_g = f;
assign new_h = g;

endmodule