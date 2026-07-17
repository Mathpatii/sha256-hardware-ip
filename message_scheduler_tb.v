`timescale 1ns / 1ps


module message_scheduler_tb;

reg         clk;
reg         rst;
reg         start;
reg  [5:0]  round;
reg  [511:0] block;

wire [31:0] W_current;
wire        done;

integer i;

always #5 clk = ~clk;

message_scheduler dut(

    .clk(clk),
    .rst(rst),
    .start(start),
    .round(round),
    .block(block),

    .W_current(W_current),
    .done(done)

);

initial begin

    clk   = 0;
    rst   = 1;
    start = 0;
    round = 0;

    // "abc" padded block (NIST)

    block =
    512'h61626380_00000000_00000000_00000000_00000000_00000000_00000000_00000000_00000000_00000000_00000000_00000000_00000000_00000000_00000000_00000018;

    
    #10;
    rst = 0;

    #10;
    start = 1;

    #10;
    start = 0;

    for(i=0;i<64;i=i+1)
    begin

        round = i;

        #10;

        $display("Round = %0d   W = %h", round, W_current);

    end

    $display("Scheduler Done = %b", done);

    $finish;

end

endmodule