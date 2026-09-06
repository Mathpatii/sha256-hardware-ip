`timescale 1ns / 1ps

module hmac_controller(

    input  wire         clk,
    input  wire         rst,
    input  wire         start,

    // Message Input (single 256-bit packet, padded to exactly one
    // 512-bit SHA block for the message/digest stages below)
    input  wire [255:0] packet,

    // Key Material
    input  wire [511:0] ipad_key,
    input  wire [511:0] opad_key,

    // SHA-256 Interface (chained core)
    output reg          sha_start,
    output reg  [511:0] sha_block,
    output reg          sha_chain_load,
    output reg  [255:0] sha_chain_state,

    input  wire [255:0] sha_digest,
    input  wire         sha_done,

    // Final HMAC Output
    output reg  [255:0] hmac,
    output reg          done

);

    // HMAC-SHA256 needs two chained SHA-256 blocks for each of the
    // inner and outer hashes:
    //   inner = SHA256( (K ^ ipad) || packet )
    //   outer = SHA256( (K ^ opad) || inner )
    // Each "|| " here is a second, chained 512-bit block, since the
    // key block (512 bits) is already a full block on its own.

    localparam IDLE            = 4'd0;
    localparam LOAD_PACKET     = 4'd1;
    localparam INNER_IPAD_GO   = 4'd2;
    localparam INNER_IPAD_WAIT = 4'd3;
    localparam INNER_MSG_GO    = 4'd4;
    localparam INNER_MSG_WAIT  = 4'd5;
    localparam OUTER_OPAD_GO   = 4'd6;
    localparam OUTER_OPAD_WAIT = 4'd7;
    localparam OUTER_DIG_GO    = 4'd8;
    localparam OUTER_DIG_WAIT  = 4'd9;
    localparam STORE_HMAC      = 4'd10;
    localparam FINISHED        = 4'd11;

    reg [3:0] current_state;
    reg [3:0] next_state;

    reg [255:0] packet_reg;
    reg [255:0] ipad_state;    // SHA state after hashing the ipad_key block
    reg [255:0] opad_state;    // SHA state after hashing the opad_key block
    reg [255:0] inner_digest;

    wire [511:0] message_block;
    wire [511:0] digest_block;

    // SHA-256 padding length field = TOTAL message bit-length processed
    // so far across all chained blocks, not just this block's payload.
    // Inner hash message = ipad_key block (512b) || packet (256b) = 768b.
    // Outer hash message = opad_key block (512b) || inner_digest (256b) = 768b.
    localparam [63:0] TOTAL_BIT_LEN = 64'd768;

    // packet (256b) + 0x80 + zero pad (184b) + 64-bit total bit-length = 512b
    assign message_block = {
        packet_reg,
        8'h80,
        184'd0,
        TOTAL_BIT_LEN
    };

    // inner_digest (256b) + 0x80 + zero pad (184b) + 64-bit total bit-length = 512b
    assign digest_block = {
        inner_digest,
        8'h80,
        184'd0,
        TOTAL_BIT_LEN
    };

    // ------------------------------------------------------------------
    // State register
    // ------------------------------------------------------------------
    always @(posedge clk or posedge rst)
    begin
        if (rst)
            current_state <= IDLE;
        else
            current_state <= next_state;
    end

    // ------------------------------------------------------------------
    // Next-state logic
    // ------------------------------------------------------------------
    always @(*)
    begin
        next_state = current_state;

        case (current_state)

            IDLE:
                if (start)
                    next_state = LOAD_PACKET;

            LOAD_PACKET:
                next_state = INNER_IPAD_GO;

            INNER_IPAD_GO:
                next_state = INNER_IPAD_WAIT;

            INNER_IPAD_WAIT:
                if (sha_done)
                    next_state = INNER_MSG_GO;

            INNER_MSG_GO:
                next_state = INNER_MSG_WAIT;

            INNER_MSG_WAIT:
                if (sha_done)
                    next_state = OUTER_OPAD_GO;

            OUTER_OPAD_GO:
                next_state = OUTER_OPAD_WAIT;

            OUTER_OPAD_WAIT:
                if (sha_done)
                    next_state = OUTER_DIG_GO;

            OUTER_DIG_GO:
                next_state = OUTER_DIG_WAIT;

            OUTER_DIG_WAIT:
                if (sha_done)
                    next_state = STORE_HMAC;

            STORE_HMAC:
                next_state = FINISHED;

            FINISHED:
                next_state = IDLE;

            default:
                next_state = IDLE;

        endcase
    end

    // ------------------------------------------------------------------
    // Datapath / registered outputs
    // ------------------------------------------------------------------
    always @(posedge clk or posedge rst)
    begin
        if (rst)
        begin
            packet_reg   <= 256'd0;
            ipad_state   <= 256'd0;
            opad_state   <= 256'd0;
            inner_digest <= 256'd0;
            hmac         <= 256'd0;
            done         <= 1'b0;
        end
        else
        begin
            done <= 1'b0;

            case (current_state)

                LOAD_PACKET:
                    packet_reg <= packet;

                INNER_IPAD_WAIT:
                    if (sha_done)
                        ipad_state <= sha_digest;

                INNER_MSG_WAIT:
                    if (sha_done)
                        inner_digest <= sha_digest;

                OUTER_OPAD_WAIT:
                    if (sha_done)
                        opad_state <= sha_digest;

                OUTER_DIG_WAIT:
                    if (sha_done)
                        hmac <= sha_digest;

                FINISHED:
                    done <= 1'b1;

                default: ;

            endcase
        end
    end

    // ------------------------------------------------------------------
    // SHA-256 core drive signals (combinational on current_state)
    // ------------------------------------------------------------------
    always @(*)
    begin
        sha_start       = 1'b0;
        sha_block       = 512'd0;
        sha_chain_load  = 1'b0;
        sha_chain_state = 256'd0;

        case (current_state)

            INNER_IPAD_GO:
            begin
                sha_start      = 1'b1;
                sha_block      = ipad_key;
                sha_chain_load = 1'b0;         // new message, use standard IV
            end

            INNER_IPAD_WAIT:
            begin
                sha_block      = ipad_key;
                sha_chain_load = 1'b0;
            end

            INNER_MSG_GO:
            begin
                sha_start       = 1'b1;
                sha_block       = message_block;
                sha_chain_load  = 1'b1;        // continue from ipad_state
                sha_chain_state = ipad_state;
            end

            INNER_MSG_WAIT:
            begin
                sha_block       = message_block;
                sha_chain_load  = 1'b1;
                sha_chain_state = ipad_state;
            end

            OUTER_OPAD_GO:
            begin
                sha_start      = 1'b1;
                sha_block      = opad_key;
                sha_chain_load = 1'b0;         // new message, use standard IV
            end

            OUTER_OPAD_WAIT:
            begin
                sha_block      = opad_key;
                sha_chain_load = 1'b0;
            end

            OUTER_DIG_GO:
            begin
                sha_start       = 1'b1;
                sha_block       = digest_block;
                sha_chain_load  = 1'b1;        // continue from opad_state
                sha_chain_state = opad_state;
            end

            OUTER_DIG_WAIT:
            begin
                sha_block       = digest_block;
                sha_chain_load  = 1'b1;
                sha_chain_state = opad_state;
            end

            default: ;

        endcase
    end

endmodule