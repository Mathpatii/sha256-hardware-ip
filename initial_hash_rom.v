`timescale 1ns / 1ps


module initial_hash_rom(

    output wire [31:0] H0,
    output wire [31:0] H1,
    output wire [31:0] H2,
    output wire [31:0] H3,
    output wire [31:0] H4,
    output wire [31:0] H5,
    output wire [31:0] H6,
    output wire [31:0] H7

);

assign H0 = 32'h6A09E667;
assign H1 = 32'hBB67AE85;
assign H2 = 32'h3C6EF372;
assign H3 = 32'hA54FF53A;
assign H4 = 32'h510E527F;
assign H5 = 32'h9B05688C;
assign H6 = 32'h1F83D9AB;
assign H7 = 32'h5BE0CD19;

endmodule