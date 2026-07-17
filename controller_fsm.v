`timescale 1ns / 1ps

module controller_fsm(

    input  wire       clk,
    input  wire       rst,

    input  wire       start,
    input  wire       scheduler_done,

    output reg        load_hash,
    output reg        scheduler_start,
    output reg        hash_update,
    output reg        digest_update,

    output wire [5:0] round,

    output reg        digest_valid,
    output reg        done

);

localparam IDLE            = 3'd0;
localparam LOAD_HASH       = 3'd1;
localparam LOAD_MESSAGE    = 3'd2;
localparam EXPAND_MESSAGE  = 3'd3;
localparam COMPRESS        = 3'd4;
localparam UPDATE_DIGEST   = 3'd5;
localparam DIGEST_READY    = 3'd6;

reg [2:0] current_state;
reg [2:0] next_state;


// Internal Round Counter

reg [5:0] round_counter;

assign round = round_counter;


// Block 1 : State Register

always @(posedge clk or posedge rst)
begin

    if(rst)
        current_state <= IDLE;
    else
        current_state <= next_state;

end


// Block 2 : Next State Logic

always @(*)
begin

    case(current_state)

        IDLE:
        begin
            if(start)
                next_state = LOAD_HASH;
            else
                next_state = IDLE;
        end

        LOAD_HASH:
        begin
            next_state = LOAD_MESSAGE;
        end

        LOAD_MESSAGE:
        begin
            next_state = EXPAND_MESSAGE;
        end

        EXPAND_MESSAGE:
        begin
            if(scheduler_done)
                next_state = COMPRESS;
            else
                next_state = EXPAND_MESSAGE;
        end

        COMPRESS:
        begin
            if(round_counter == 6'd63)
                next_state = UPDATE_DIGEST;
            else
                next_state = COMPRESS;
        end

        UPDATE_DIGEST:
        begin
            next_state = DIGEST_READY;
        end

        DIGEST_READY:
        begin
            next_state = IDLE;
        end

        default:
        begin
            next_state = IDLE;
        end

    endcase

end

// Block 3A : Output Logic (Moore FSM)


always @(*)
begin

    // Default Outputs

    load_hash       = 1'b0;
    scheduler_start = 1'b0;
    hash_update     = 1'b0;
    digest_update   = 1'b0;
    digest_valid    = 1'b0;
    done            = 1'b0;

    case(current_state)

        IDLE:
        begin
        end

        LOAD_HASH:
        begin
            load_hash = 1'b1;
        end

        LOAD_MESSAGE:
        begin
            scheduler_start = 1'b1;
        end

        EXPAND_MESSAGE:
        begin
        end

        COMPRESS:
        begin
            hash_update = 1'b1;
        end

        UPDATE_DIGEST:
        begin
            digest_update = 1'b1;
        end

        DIGEST_READY:
        begin
            digest_valid = 1'b1;
            done         = 1'b1;
        end

        default:
        begin
        end

    endcase

end


// Block 3B : Round Counter

always @(posedge clk or posedge rst)
begin

    if(rst)
    begin
        round_counter <= 6'd0;
    end

    else
    begin

        case(current_state)

            IDLE:
            begin
                round_counter <= 6'd0;
            end

            COMPRESS:
            begin
                if(round_counter < 6'd63)
                    round_counter <= round_counter + 1'b1;
            end

            default:
            begin
                // Hold Value
            end

        endcase

    end

end

endmodule