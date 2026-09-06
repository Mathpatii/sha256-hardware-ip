`timescale 1ns / 1ps

module hmac_top_tb;

reg         clk;
reg         rst;
reg         start;
reg [255:0] packet;

wire [255:0] hmac;
wire         done;

integer cycle_count;

hmac_top dut(
    .clk   (clk),
    .rst   (rst),
    .start (start),
    .packet(packet),
    .hmac  (hmac),
    .done  (done)
);

initial
    clk = 1'b0;

always #5 clk = ~clk;

initial
begin
    rst         = 1'b1;
    start       = 1'b0;
    packet      = 256'h00112233445566778899AABBCCDDEEFF102132435465768798A9BACBDCEDFE0F;
    cycle_count = 0;

    #20;
    rst = 1'b0;

    #10;
    start = 1'b1;
    #10;
    start = 1'b0;
end

always @(posedge clk)
begin
    if (rst)
        cycle_count <= 0;
    else if (!done)
        cycle_count <= cycle_count + 1;
end

initial
begin
    wait (done);

    $display("HMAC top completed in %0d cycles", cycle_count);
    $display("HMAC output = %064h", hmac);

    #20;
    $finish;
end

initial
begin
    $dumpfile("hmac_top_tb.vcd");
    $dumpvars(0, hmac_top_tb);
end

endmodule
