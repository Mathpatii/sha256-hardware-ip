`timescale 1ns / 1ps

module constants_rom_tb;

    reg  [5:0] round;
    wire [31:0] K;

    constants_rom dut (
        .round(round),
        .K(K)
    );

    integer i;

    initial begin

        $dumpfile("wave.vcd");
        $dumpvars(0, constants_rom_tb);

        for (i = 0; i < 64; i = i + 1) begin
            round = i;
            #10;
            $display("Round = %2d | K = %h", round, K);
        end

        $finish;
    end

endmodule