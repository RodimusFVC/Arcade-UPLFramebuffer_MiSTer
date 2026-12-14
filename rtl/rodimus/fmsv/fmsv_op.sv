// Copyright (C) 2026 Rodimus
// fmsv_op: output of one operator (ymfm fm_operator::compute_volume / compute_noise_volume), shared by the FM chips:
// the index (phase + modulation, from the chip) addresses the log-sine table, the envelope (attenuation + total level
// + AM, clamped to 0x3FF) is added in the log domain, the power table converts to a 13-bit magnitude, bit 9 of the
// index gives the sign. An operator above 0x380 attenuation is silent. OPL2 waveforms (ws; 0 = sine): 1 half sine
// (second half at the zero level, no sign), 2 absolute sine, 3 quarter sine (odd quarters at the zero level). The
// OPM noise operator (noise = 1) outputs the inverted envelope x 2, signed by the noise state, with no silence test.
// OPN SSG-EG inversion (inv = 1): the envelope uses (0x200 - att) & 0x3FF; the silence test keeps the plain att.
// Three stages: inputs of one clk, sine read in the next, power read in the one after (val out then, two clks after
// the inputs). Both tables share one dual-port ROM.
// Based on MAME 3rdparty/ymfm/src/ymfm_fm.ipp (Aaron Giles, BSD-3-Clause)

module fmsv_op (
    input  logic               clk,
    // stage 1
    input  logic         [9:0] idx,             // phase bits 19:10 + modulation
    input  logic         [1:0] ws,              // waveform (OPL2; tie 0 for a sine-only chip)
    input  logic         [9:0] att,             // envelope attenuation (after this sample's step)
    input  logic               inv,             // SSG-EG inverted (OPN; tie 0 otherwise)
    input  logic         [9:0] tl,              // total level (+ key scale level) in attenuation units
    input  logic         [9:0] am,              // LFO AM offset (0 when AM is off for this operator)
    input  logic               noise,           // this is the noise operator (OPM; tie 0 otherwise)
    input  logic               nst,             // noise state
    // stage 3 (two clks later)
    output logic signed [13:0] val
);

// stage 1: table index, envelope level, waveform; sine read (registered in the ROM)
logic [7:0]  qi;
logic [9:0]  ea;
logic [11:0] es;
logic [9:0]  env;
logic        zl, sg;

always_comb begin
    qi  = idx[8] ? ~idx[7:0] : idx[7:0];
    ea  = inv ? (10'h200 - att) : att;
    es  = {2'b00, ea} + {2'b00, tl} + {2'b00, am};
    env = (es > 12'h3ff) ? 10'h3ff : es[9:0];
    zl  = ((ws == 2'd1) && idx[9]) || ((ws == 2'd3) && idx[8]);
    sg  = idx[9] && (ws == 2'd0);
end

logic [11:0] s_q;
logic [9:0]  env_q;
logic        zl_q, sgn_q, quiet_q, noise_q, nst_q;
logic [12:0] tot;
logic [9:0]  pq;

fmsv_sinpow u_rom (.clk(clk), .a_sin(qi), .q_sin(s_q), .a_pow(tot[7:0]), .q_pow(pq));

always_ff @(posedge clk) begin
    env_q   <= env;
    zl_q    <= zl;
    sgn_q   <= sg;
    quiet_q <= (att > 10'h380);
    noise_q <= noise;
    nst_q   <= nst;
end

// stage 2: log-domain sum (the zero level = the sine table's entry 0); power read (registered in the ROM)
assign tot = {1'b0, (zl_q ? 12'h859 : s_q)} + {1'b0, env_q, 2'b00};

logic [4:0]  sh_q2;
logic [9:0]  env_q2;
logic        sgn_q2, quiet_q2, noise_q2, nst_q2;

always_ff @(posedge clk) begin
    sh_q2    <= tot[12:8];
    env_q2   <= env_q;
    sgn_q2   <= sgn_q;
    quiet_q2 <= quiet_q;
    noise_q2 <= noise_q;
    nst_q2   <= nst_q;
end

// stage 3: shift, sign
logic [12:0] mag;
logic [10:0] nv;

always_comb begin
    mag = {1'b1, pq, 2'b00} >> sh_q2;
    nv  = {~env_q2, 1'b0};
    if (noise_q2)
        val = nst_q2 ? -$signed({3'b000, nv}) : $signed({3'b000, nv});
    else if (quiet_q2)
        val = 14'sd0;
    else
        val = sgn_q2 ? -$signed({1'b0, mag}) : $signed({1'b0, mag});
end

endmodule
