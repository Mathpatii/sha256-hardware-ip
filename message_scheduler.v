`timescale 1ns / 1ps

module message_scheduler(

    input  wire         clk,
    input  wire         rst,
    input  wire         start,
    input  wire [5:0]   round,
    input  wire [511:0] block,

    output wire [31:0]  W_current,
    output reg          done

);

    // Message Schedule Storage
    reg [31:0] W [0:63];

    // Internal Control
    reg [1:0] state;
    reg [5:0] gen_index;

    integer i;

    // FSM States
    localparam IDLE     = 2'd0;
    localparam LOAD     = 2'd1;
    localparam GENERATE = 2'd2;
    localparam READY    = 2'd3;

    function [31:0] rotr;

        input [31:0] x;
        input integer n;

        begin
            rotr = (x >> n) | (x << (32 - n));
        end

    endfunction

    function [31:0] sigma0;

        input [31:0] x;

        begin
            sigma0 =
                rotr(x, 7) ^
                rotr(x,18) ^
                (x >> 3);
        end

    endfunction

    function [31:0] sigma1;

        input [31:0] x;

        begin
            sigma1 =
                rotr(x,17) ^
                rotr(x,19) ^
                (x >> 10);
        end

    endfunction

    always @(posedge clk or posedge rst)
    begin

        if(rst)
        begin

            state     <= IDLE;
            gen_index <= 6'd16;
            done      <= 1'b0;

            for(i = 0; i < 64; i = i + 1)
                W[i] <= 32'd0;

        end

        else
        begin

            case(state)

                IDLE:
                begin

                    done <= 1'b0;

                    if(start)
                        state <= LOAD;

                end

                LOAD:
                begin

                    W[0]  <= block[511:480];
                    W[1]  <= block[479:448];
                    W[2]  <= block[447:416];
                    W[3]  <= block[415:384];

                    W[4]  <= block[383:352];
                    W[5]  <= block[351:320];
                    W[6]  <= block[319:288];
                    W[7]  <= block[287:256];

                    W[8]  <= block[255:224];
                    W[9]  <= block[223:192];
                    W[10] <= block[191:160];
                    W[11] <= block[159:128];

                    W[12] <= block[127:96];
                    W[13] <= block[95:64];
                    W[14] <= block[63:32];
                    W[15] <= block[31:0];

                    gen_index <= 6'd16;
                    done      <= 1'b0;

                    state <= GENERATE;

                end

                GENERATE:
                begin

                    W[gen_index] <=
                        W[gen_index - 6'd16] +
                        sigma0(W[gen_index - 6'd15]) +
                        W[gen_index - 6'd7] +
                        sigma1(W[gen_index - 6'd2]);

                    if(gen_index == 6'd63)
                    begin

                        done  <= 1'b1;
                        state <= READY;

                    end

                    else
                    begin

                        gen_index <= gen_index + 1'b1;

                    end

                end
                // READY
                // W[0:63] available for SHA compression
                //
                // A new start reloads the scheduler with the next
                // 512-bit SHA block without requiring global reset.
        
                READY:
                begin

                    if(start)
                    begin

                        done  <= 1'b0;
                        state <= LOAD;

                    end

                end


                default:
                begin

                    state     <= IDLE;
                    gen_index <= 6'd16;
                    done      <= 1'b0;

                end

            endcase

        end

    end


    // Current Message Schedule Word
    assign W_current = W[round];

endmodule