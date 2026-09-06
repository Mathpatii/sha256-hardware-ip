`timescale 1ns / 1ps

module sha256_top(

    input  wire         clk,
    input  wire         rst,
    input  wire         start,
    input  wire [511:0] block,

    // 0 = new SHA message  -> load standard SHA-256 IV (H0..H7 ROM)
    // 1 = chained block    -> load supplied previous hash state instead
    input  wire         chain_load,
    input  wire [255:0] chain_state,

    output reg  [255:0] digest,
    output wire         done

);

// Controller Signals

wire        load_hash;
wire        scheduler_start;
wire        hash_update;
wire        digest_update;
wire        digest_valid;
wire        controller_done;

wire [5:0] round;

// Scheduler Signals

wire [31:0] W_current;
wire        scheduler_done;

// SHA-256 Constant

wire [31:0] K;

// Initial Hash Values (standard IV, block 0 of a new message)

wire [31:0] H0_init;
wire [31:0] H1_init;
wire [31:0] H2_init;
wire [31:0] H3_init;
wire [31:0] H4_init;
wire [31:0] H5_init;
wire [31:0] H6_init;
wire [31:0] H7_init;

// Selected Hash State (standard IV, or chained state from previous block)
// This is what hash_registers is loaded with AND what gets fed forward
// into the final H(i) = H(i-1) + compression_result addition.

wire [31:0] H0_sel;
wire [31:0] H1_sel;
wire [31:0] H2_sel;
wire [31:0] H3_sel;
wire [31:0] H4_sel;
wire [31:0] H5_sel;
wire [31:0] H6_sel;
wire [31:0] H7_sel;

assign H0_sel = chain_load ? chain_state[255:224] : H0_init;
assign H1_sel = chain_load ? chain_state[223:192] : H1_init;
assign H2_sel = chain_load ? chain_state[191:160] : H2_init;
assign H3_sel = chain_load ? chain_state[159:128] : H3_init;
assign H4_sel = chain_load ? chain_state[127:96]  : H4_init;
assign H5_sel = chain_load ? chain_state[95:64]   : H5_init;
assign H6_sel = chain_load ? chain_state[63:32]   : H6_init;
assign H7_sel = chain_load ? chain_state[31:0]    : H7_init;

// Working Registers

wire [31:0] a;
wire [31:0] b;
wire [31:0] c;
wire [31:0] d;
wire [31:0] e;
wire [31:0] f;
wire [31:0] g;
wire [31:0] h;

// Compression Outputs

wire [31:0] new_a;
wire [31:0] new_b;
wire [31:0] new_c;
wire [31:0] new_d;
wire [31:0] new_e;
wire [31:0] new_f;
wire [31:0] new_g;
wire [31:0] new_h;

// Final Hash Wires

wire [31:0] H0_final;
wire [31:0] H1_final;
wire [31:0] H2_final;
wire [31:0] H3_final;
wire [31:0] H4_final;
wire [31:0] H5_final;
wire [31:0] H6_final;
wire [31:0] H7_final;

// Final Hash Computation
// H(i) = H(i-1) + compression_working_state
// H(i-1) is H_sel: either the standard IV (new message) or the
// caller-supplied chain_state (continuation of a previous block).

assign H0_final = H0_sel + a;
assign H1_final = H1_sel + b;
assign H2_final = H2_sel + c;
assign H3_final = H3_sel + d;
assign H4_final = H4_sel + e;
assign H5_final = H5_sel + f;
assign H6_final = H6_sel + g;
assign H7_final = H7_sel + h;

// Output

assign done = controller_done;

// Initial Hash ROM

initial_hash_rom u_initial_hash_rom(

    .H0(H0_init),
    .H1(H1_init),
    .H2(H2_init),
    .H3(H3_init),
    .H4(H4_init),
    .H5(H5_init),
    .H6(H6_init),
    .H7(H7_init)

);

// Round Constant ROM

constants_rom u_constants_rom(

    .round(round),
    .K(K)

);

// Message Scheduler

message_scheduler u_message_scheduler(

    .clk(clk),
    .rst(rst),
    .start(scheduler_start),
    .round(round),
    .block(block),

    .W_current(W_current),
    .done(scheduler_done)

);

// Compression Round

compression_round u_compression_round(

    .a(a),
    .b(b),
    .c(c),
    .d(d),
    .e(e),
    .f(f),
    .g(g),
    .h(h),

    .W(W_current),
    .K(K),

    .new_a(new_a),
    .new_b(new_b),
    .new_c(new_c),
    .new_d(new_d),
    .new_e(new_e),
    .new_f(new_f),
    .new_g(new_g),
    .new_h(new_h)

);

// Working Register Bank
// NOTE: load path now uses H*_sel (standard IV or chained state),
// not H*_init directly, so a chained block starts compression from
// the previous block's hash state instead of always restarting at
// the SHA-256 IV.

hash_registers u_hash_registers(

    .clk(clk),
    .rst(rst),

    .load(load_hash),
    .update(hash_update),

    .H0_in(H0_sel),
    .H1_in(H1_sel),
    .H2_in(H2_sel),
    .H3_in(H3_sel),
    .H4_in(H4_sel),
    .H5_in(H5_sel),
    .H6_in(H6_sel),
    .H7_in(H7_sel),

    .new_a(new_a),
    .new_b(new_b),
    .new_c(new_c),
    .new_d(new_d),
    .new_e(new_e),
    .new_f(new_f),
    .new_g(new_g),
    .new_h(new_h),

    .a(a),
    .b(b),
    .c(c),
    .d(d),
    .e(e),
    .f(f),
    .g(g),
    .h(h)

);

// Controller FSM

controller_fsm u_controller_fsm(

    .clk(clk),
    .rst(rst),

    .start(start),
    .scheduler_done(scheduler_done),

    .load_hash(load_hash),
    .scheduler_start(scheduler_start),
    .hash_update(hash_update),
    .digest_update(digest_update),

    .round(round),

    .digest_valid(digest_valid),
    .done(controller_done)

);

// Digest Register

always @(posedge clk or posedge rst)
begin

    if(rst)
    begin
        digest <= 256'd0;
    end

    else if(digest_update)
    begin
        digest <= {

            H0_final,
            H1_final,
            H2_final,
            H3_final,
            H4_final,
            H5_final,
            H6_final,
            H7_final

        };
    end

end

endmodule