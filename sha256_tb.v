`timescale 1ns / 1ps

module sha256_top_tb;

    // Testbench Signals
  
    reg         clk;
    reg         rst;
    reg         start;
    reg [511:0] block;

    wire [255:0] digest;
    wire         done;

    integer cycle_count;


    sha256_top dut (

        .clk    (clk),
        .rst    (rst),
        .start  (start),
        .block  (block),
        .digest (digest),
        .done   (done)

    );

    initial
        clk = 1'b0;

    always #5 clk = ~clk;


    reg [7:0] packet_mem [0:63];

    integer i;

    // Test Sequence
    
    initial begin

        rst         = 1'b1;
        start       = 1'b0;
        block       = 512'd0;
        cycle_count = 0;

       $readmemh("hello_packet.txt", packet_mem);

        for(i = 0; i < 64; i = i + 1)
            block[511-(i*8) -: 8] = packet_mem[i];

        // Applying  Reset
     
        #20;
        rst = 1'b0;

        // Start SHA-256 Engine

        #10;
        start = 1'b1;

        #10;
        start = 1'b0;

    end

    always @(posedge clk) begin

        if (rst)
            cycle_count <= 0;

        else if (!done)
            cycle_count <= cycle_count + 1;

    end

    initial begin

        wait(done);

        $display("Clock Cycles : %0d", cycle_count);
        $display("Digest       : %064h", digest);

        #20;
        $finish;

    end

    initial begin

        $dumpfile("sha256_top_tb.vcd");
        $dumpvars(0, sha256_top_tb);

    end

endmodule