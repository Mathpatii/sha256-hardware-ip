`timescale 1ns / 1ps

module initial_hash_rom(

    input  wire [2:0] index,
    output reg  [31:0] H

);

always @(*)
begin

    case(index)

        3'd0 : H = 32'h6A09E667;
        3'd1 : H = 32'hBB67AE85;
        3'd2 : H = 32'h3C6EF372;
        3'd3 : H = 32'hA54FF53A;
        3'd4 : H = 32'h510E527F;
        3'd5 : H = 32'h9B05688C;
        3'd6 : H = 32'h1F83D9AB;
        3'd7 : H = 32'h5BE0CD19;

        default : H = 32'd0;

    endcase

end

endmodule