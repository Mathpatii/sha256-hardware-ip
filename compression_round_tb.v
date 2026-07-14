`timescale 1ns / 1ps

module compression_round_tb;

reg [31:0] a;
reg [31:0] b;
reg [31:0] c;
reg [31:0] d;
reg [31:0] e;
reg [31:0] f;
reg [31:0] g;
reg [31:0] h;

reg [31:0] W;
reg [31:0] K;

wire [31:0] new_a;
wire [31:0] new_b;
wire [31:0] new_c;
wire [31:0] new_d;
wire [31:0] new_e;
wire [31:0] new_f;
wire [31:0] new_g;
wire [31:0] new_h;

compression_round dut (

    .a(a),
    .b(b),
    .c(c),
    .d(d),
    .e(e),
    .f(f),
    .g(g),
    .h(h),

    .W(W),
    .K(K),

    .new_a(new_a),
    .new_b(new_b),
    .new_c(new_c),
    .new_d(new_d),
    .new_e(new_e),
    .new_f(new_f),
    .new_g(new_g),
    .new_h(new_h)

);

initial begin

    // Initial SHA-256 Hash Values (FIPS 180-4)

    a = 32'h6A09E667;
    b = 32'hBB67AE85;
    c = 32'h3C6EF372;
    d = 32'hA54FF53A;
    e = 32'h510E527F;
    f = 32'h9B05688C;
    g = 32'h1F83D9AB;
    h = 32'h5BE0CD19;

    // First Message Word ("abc" padded)

    W = 32'h61626380;

    // First Round Constant

    K = 32'h428A2F98;

    #10;

    $display("Inputs");
    $display("a = %h", a);
    $display("b = %h", b);
    $display("c = %h", c);
    $display("d = %h", d);
    $display("e = %h", e);
    $display("f = %h", f);
    $display("g = %h", g);
    $display("h = %h", h);
    $display("W = %h", W);
    $display("K = %h", K);

    $display("");

    $display("Outputs");
    $display("new_a = %h", new_a);
    $display("new_b = %h", new_b);
    $display("new_c = %h", new_c);
    $display("new_d = %h", new_d);
    $display("new_e = %h", new_e);
    $display("new_f = %h", new_f);
    $display("new_g = %h", new_g);
    $display("new_h = %h", new_h);

    $finish;

end

endmodule