`timescale 1ns / 1ps

module hmac_response_ctrl(

    input  wire         clk,
    input  wire         rst,

    // From packet_buffer / hmac_top (all clk domain)
    input  wire         start,       // new packet loaded, begin computing
    input  wire         hmac_done,
    input  wire [255:0] hmac_in,

    // From spi_slave (sclk domain — asynchronous pulse, synchronized below)
    input  wire         read_done,

    // Held stable for spi_slave's tx_data input for the whole time
    // hmac_ready is asserted (spi_slave snapshots it once per READ
    // session, so it does not need to change mid-session).
    output reg  [255:0] hmac_result,

    // External status pin: STM32 polls this before issuing a READ
    // command; only meaningful signal telling it the result is valid.
    output reg          hmac_ready

);

    localparam WAIT_PACKET   = 2'd0;
    localparam COMPUTE       = 2'd1;
    localparam RESULT_READY  = 2'd2;

    reg [1:0] state;

    // ------------------------------------------------------------------
    // 3-flop synchronizer + rising-edge detector for read_done, crossing
    // from the sclk domain into clk — same proven pattern used for
    // rx_valid in packet_buffer.v.
    // ------------------------------------------------------------------
    reg read_done_sync0;
    reg read_done_sync1;
    reg read_done_sync2;

    always @(posedge clk or posedge rst)
    begin
        if (rst)
        begin
            read_done_sync0 <= 1'b0;
            read_done_sync1 <= 1'b0;
            read_done_sync2 <= 1'b0;
        end
        else
        begin
            read_done_sync0 <= read_done;
            read_done_sync1 <= read_done_sync0;
            read_done_sync2 <= read_done_sync1;
        end
    end

    wire read_done_pulse;
    assign read_done_pulse = read_done_sync1 & ~read_done_sync2;

    // ------------------------------------------------------------------
    // Response FSM
    // ------------------------------------------------------------------
    always @(posedge clk or posedge rst)
    begin

        if (rst)
        begin
            state       <= WAIT_PACKET;
            hmac_result <= 256'd0;
            hmac_ready  <= 1'b0;
        end
        else
        begin

            case (state)

                WAIT_PACKET:
                    if (start)
                        state <= COMPUTE;

                COMPUTE:
                    if (hmac_done)
                    begin
                        hmac_result <= hmac_in;
                        hmac_ready  <= 1'b1;
                        state       <= RESULT_READY;
                    end

                RESULT_READY:
                    if (read_done_pulse)
                    begin
                        hmac_ready <= 1'b0;
                        state      <= WAIT_PACKET;
                    end

                default:
                    state <= WAIT_PACKET;

            endcase

        end

    end

endmodule