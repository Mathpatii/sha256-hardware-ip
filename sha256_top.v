`timescale 1ns / 1ps

module sha256_top(

    input  wire         clk,
    input  wire         rst,
    input  wire         start,
    input  wire [511:0] block,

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

// Initial Hash Values

wire [31:0] H0_init;
wire [31:0] H1_init;
wire [31:0] H2_init;
wire [31:0] H3_init;
wire [31:0] H4_init;
wire [31:0] H5_init;
wire [31:0] H6_init;
wire [31:0] H7_init;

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

assign H0_final = H0_init + a;
assign H1_final = H1_init + b;
assign H2_final = H2_init + c;
assign H3_final = H3_init + d;
assign H4_final = H4_init + e;
assign H5_final = H5_init + f;
assign H6_final = H6_init + g;
assign H7_final = H7_init + h;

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

hash_registers u_hash_registers(

    .clk(clk),
    .rst(rst),

    .load(load_hash),
    .update(hash_update),

    .H0_in(H0_init),
    .H1_in(H1_init),
    .H2_in(H2_init),
    .H3_in(H3_init),
    .H4_in(H4_init),
    .H5_in(H5_init),
    .H6_in(H6_init),
    .H7_in(H7_init),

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