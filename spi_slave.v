`timescale 1ns / 1ps

module spi_slave(

    input  wire         rst,

    input  wire         sclk,
    input  wire         cs_n,
    input  wire         mosi,
    output reg          miso,

    // Output to Packet Buffer (only pulses during a WRITE-command session)
    output reg [7:0]    rx_data,
    output reg          rx_valid,

    // HMAC result to shift out during a READ-command session.
    // Must be held stable by the caller for the whole READ session —
    // this module snapshots it once at the start of that session, so
    // it is safe even if the caller updates it later mid-session.
    input  wire [255:0] tx_data,

    // Level flag (clk domain) — high once a fresh HMAC result is
    // available. Synchronized here into the sclk domain and reported
    // back to the host, one bit, via the STATUS command. This is the
    // only "is it ready yet" mechanism — there is no separate pin;
    // the host asks over mosi and is answered over miso like anything
    // else on this bus.
    input  wire         hmac_ready,

    // Pulses (sclk domain) once the 32nd byte of a READ session has
    // been fully shifted out. Consuming a result via READ is what
    // actually clears hmac_ready for the next packet.
    output reg          read_done

);

    localparam [7:0] CMD_WRITE  = 8'h01;
    localparam [7:0] CMD_READ   = 8'h02;
    localparam [7:0] CMD_STATUS = 8'h03;

    // Stores incoming serial bits
    reg [7:0] shift_reg;

    // Counts received bits within the current byte (0-7)
    reg [2:0] bit_count;

    // Counts data bytes (after the command byte) within the session (0-31)
    reg [4:0] byte_count;

    // Session bookkeeping
    reg       cmd_received;   // command byte has been consumed
    reg       is_read_cmd;    // this session is a READ (32-byte result)
    reg       is_status_cmd;  // this session is a STATUS (1-byte poll)

    // TX shift register (sclk domain private copy, reused for both
    // READ's 256-bit result and STATUS's 1-byte reply)
    reg [255:0] tx_shift;

    wire [7:0] shifted_in_byte;
    assign shifted_in_byte = {shift_reg[6:0], mosi};

    // 2-flop synchronizer: hmac_ready is a slow-changing level signal
    // from the clk domain: safe to just resolve metastability, no
    // pulse/edge detection needed.
    reg hmac_ready_sync0;
    reg hmac_ready_sync1;

    always @(posedge sclk or posedge rst)
    begin
        if (rst)
        begin
            hmac_ready_sync0 <= 1'b0;
            hmac_ready_sync1 <= 1'b0;
        end
        else
        begin
            hmac_ready_sync0 <= hmac_ready;
            hmac_ready_sync1 <= hmac_ready_sync0;
        end
    end

    // ------------------------------------------------------------------
    // RX / session control (posedge sclk — matches master driving mosi
    // valid before the rising edge, sampled here on the rising edge).
    // cs_n resets session state ASYNCHRONOUSLY (added to the
    // sensitivity list) because sclk is idle between transactions, so
    // a synchronous-only reset would never actually be sampled and
    // stale state from the previous session would leak into the next.
    // ------------------------------------------------------------------
    always @(posedge sclk or posedge rst or posedge cs_n)
    begin

        if (rst)
        begin
            shift_reg      <= 8'd0;
            bit_count      <= 3'd0;
            byte_count     <= 5'd0;
            rx_data        <= 8'd0;
            rx_valid       <= 1'b0;
            cmd_received   <= 1'b0;
            is_read_cmd    <= 1'b0;
            is_status_cmd  <= 1'b0;
            read_done      <= 1'b0;
        end
        else if (cs_n)
        begin
            shift_reg      <= 8'd0;
            bit_count      <= 3'd0;
            byte_count     <= 5'd0;
            rx_valid       <= 1'b0;
            cmd_received   <= 1'b0;
            is_read_cmd    <= 1'b0;
            is_status_cmd  <= 1'b0;
            read_done      <= 1'b0;
            // rx_data intentionally retained across sessions — it holds
            // the last received byte until a new one arrives.
        end
        else
        begin

            rx_valid  <= 1'b0;
            read_done <= 1'b0;

            shift_reg <= {shift_reg[6:0], mosi};

            if (bit_count == 3'd7)
            begin

                bit_count <= 3'd0;

                if (!cmd_received)
                begin
                    // This completed byte is the command byte.
                    cmd_received  <= 1'b1;
                    is_read_cmd   <= (shifted_in_byte == CMD_READ);
                    is_status_cmd <= (shifted_in_byte == CMD_STATUS);
                end
                else if (is_status_cmd)
                begin
                    // STATUS is always exactly 1 reply byte — nothing
                    // further to track once it's been shifted out.
                end
                else if (is_read_cmd)
                begin
                    if (byte_count == 5'd31)
                    begin
                        byte_count <= 5'd0;
                        read_done  <= 1'b1;
                    end
                    else
                    begin
                        byte_count <= byte_count + 1'b1;
                    end
                end
                else
                begin
                    // WRITE session data byte.
                    rx_data  <= shifted_in_byte;
                    rx_valid <= 1'b1;

                    if (byte_count == 5'd31)
                        byte_count <= 5'd0;
                    else
                        byte_count <= byte_count + 1'b1;
                end

            end
            else
            begin
                bit_count <= bit_count + 1'b1;
            end

        end

    end

    // ------------------------------------------------------------------
    // TX (negedge sclk — data changes on the falling edge so it is
    // stable well before the master's next rising-edge sample)
    //
    // The one negedge immediately after the command byte completes
    // (byte_count==0, bit_count==0) is the "load" edge: snapshot the
    // relevant source (hmac result, or a single status bit) already
    // shifted by one bit, and present its true MSB on miso. Every
    // other active negedge just continues shifting the private copy.
    // ------------------------------------------------------------------
    always @(negedge sclk or posedge rst or posedge cs_n)
    begin

        if (rst)
        begin
            miso     <= 1'b0;
            tx_shift <= 256'd0;
        end
        else if (cs_n)
        begin
            miso <= 1'b0;
        end
        else if (cmd_received && (is_read_cmd || is_status_cmd))
        begin
            if (byte_count == 5'd0 && bit_count == 3'd0)
            begin
                if (is_status_cmd)
                begin
                    miso     <= hmac_ready_sync1;
                    tx_shift <= 256'd0;
                end
                else
                begin
                    miso     <= tx_data[255];
                    tx_shift <= {tx_data[254:0], 1'b0};
                end
            end
            else
            begin
                miso     <= tx_shift[255];
                tx_shift <= {tx_shift[254:0], 1'b0};
            end
        end

    end

endmodule