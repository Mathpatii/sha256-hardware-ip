`timescale 1ns / 1ps

module message_scheduler(

    input  wire         clk,
    input  wire         rst,
    input  wire         start,
    input  wire [5:0]   round,
    input  wire [511:0] block,

    output reg  [31:0]  W_current,
    output reg          done

);


reg [31:0] W [0:63];
reg [5:0] expand_index;
integer i;

function [31:0] rotr32;

    input [31:0] x;
    input [4:0]  n;

begin
    rotr32 = (x >> n) | (x << (32-n));
end

endfunction


function [31:0] sigma0;

    input [31:0] x;

begin
    sigma0 = rotr32(x,7) ^ rotr32(x,18) ^ (x >> 3);
end

endfunction


function [31:0] sigma1;

    input [31:0] x;

begin
    sigma1 = rotr32(x,17) ^ rotr32(x,19) ^(x >> 10);
end

endfunction


always @(posedge clk or posedge rst)
begin

    if(rst)
    begin

       done <= 1'b0;

       W_current <= 32'd0;

    expand_index <= 6'd16;

for(i=0;i<64;i=i+1)
    W[i] <= 32'd0;

    end
else if(expand_index < 64)
begin

    $display("expand_index = %0d", expand_index);

    W[expand_index] <=
        sigma1(W[expand_index-2]) +
        W[expand_index-7] +
        sigma0(W[expand_index-15]) +
        W[expand_index-16];

    if(expand_index == 6'd63)
        done <= 1'b1;

    expand_index <= expand_index + 1;

end
        end

        done <= 1'b1;

    end 

    W_current <= W[round];

end 

endmodule