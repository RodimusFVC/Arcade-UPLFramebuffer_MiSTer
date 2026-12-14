// Copyright (C) 2026 Rodimus
// fmsv_eg: key state and envelope step of one operator (ymfm fm_operator::clock_keystate / start_attack /
// start_release in prepare(), then clock_envelope), shared by the FM chips: sustain level (15 means 31), ymfm's
// increment table and attack step, rates 62 / 63 frozen after the key on. The attenuation is 10 bits, 0x3FF = silent.
// The chip computes the effective rates (fmsv_rate). Two stages: key state from the inputs of one clk (key_n / phz /
// act out in that clk), the envelope step in the next clk (att_n / st_n). HELD = 1: the caller keeps the rates and the
// sustain level valid through the stage-2 clk (they are already registered there), so they are not registered here.
// egclk = 0 holds the envelope (OPM / OPN clock it every third sample; OPL every sample: tie 1).
// SSG-EG (OPN; tie ssg / inv to 0 elsewhere, which removes it): key on sets the inversion (enable & mode bit 2), key
// off snaps an inverted attenuation to (0x200 - att) & 0x3FF; then clock_ssg_eg_state (at attenuation >= 0x200: hold
// or repeat with phase reset / inversion toggle), and in stage 2 the non-attack increment is x 4 below 0x200 and
// nothing at or above it.
// Depress (OPLL, DEPRESS = 1; dp tied 0 elsewhere, which removes it): a key on below attenuation 0x200 first damps at
// rate 48 (dp = 1, the 2-bit state is then don't-care); when the attenuation reaches 0x200 the attack starts, with a
// phase reset in stage 2 (phz2) and the instant attack at rates 62 / 63.
// Based on MAME 3rdparty/ymfm/src/ymfm_fm.ipp, ymfm_fm.h, ymfm_opn.cpp (Aaron Giles, BSD-3-Clause)

module fmsv_eg #(
    parameter int HELD    = 0,
    parameter int DEPRESS = 0                   // 1: OPLL key on below 0x200 goes through the depress state
) (
    input  logic        clk,
    // stage 1: operator state
    input  logic [9:0]  att,                    // attenuation
    input  logic [1:0]  st,                     // envelope state: 0 attack, 1 decay, 2 sustain, 3 release
    input  logic        key,                    // key state
    input  logic        inv,                    // SSG-EG inverted (0 without SSG-EG)
    input  logic        dp,                     // in the depress state (OPLL; 0 elsewhere)
    // prepare (key on / off), only when prep
    input  logic        prep,
    input  logic        keyin,                  // OR of the key-on sources
    // effective rates and sustain level
    input  logic [5:0]  ar,
    input  logic [5:0]  dr,
    input  logic [5:0]  sr,
    input  logic [5:0]  rr,
    input  logic [3:0]  sl4,                    // sustain level register (15 means 31)
    input  logic [3:0]  ssg,                    // SSG-EG register: bit 3 on, 2:0 mode (0 without SSG-EG)
    // stage 1 results
    output logic        key_n,
    output logic        phz,                    // phase reset (key on, or an SSG-EG repeat in modes 0 / 4)
    output logic        act,                    // operator active (prepare's return value), after the key state
    // stage 2 (the next clk): envelope clock, results
    input  logic        egclk,                  // this sample clocks the envelope
    input  logic [13:0] egc,                    // envelope counter (OPM: >> 2)
    output logic [9:0]  att_n,
    output logic [1:0]  st_n,
    output logic        inv_n,
    output logic        dp_n,                   // depress state after this step
    output logic        phz2                    // phase reset in stage 2 (depress -> attack)
);

localparam logic [1:0] EG_AT = 2'd0;            // ymfm EG_ATTACK (1)
localparam logic [1:0] EG_DC = 2'd1;            // EG_DECAY (2)
localparam logic [1:0] EG_SU = 2'd2;            // EG_SUSTAIN (3)
localparam logic [1:0] EG_RL = 2'd3;            // EG_RELEASE (4)

// stage 1: sustain level, key state, SSG-EG
logic [9:0]  sl;
logic [9:0]  a;
logic [1:0]  s;
logic        iv;
logic        d;
logic [9:0]  snap;

always_comb begin
    sl    = (sl4 == 4'hf) ? 10'h3e0 : {1'b0, sl4, 5'd0};
    a     = att;
    s     = st;
    iv    = inv;
    d     = dp;
    key_n = key;
    phz   = 1'b0;
    snap  = 10'h200 - att;
    // prepare: clock_keystate
    if (prep && keyin != key) begin
        key_n = keyin;
        if (keyin) begin
            if ((DEPRESS != 0) && (a < 10'h200))
                d = 1'b1;                        // start_attack via the depress state
            else if (d || s != EG_AT) begin      // start_attack
                s   = EG_AT;
                d   = 1'b0;
                iv  = ssg[3] & ssg[2];
                phz = 1'b1;
                if (ar >= 6'd62)
                    a = 10'd0;
            end
        end else if (d || s != EG_RL) begin      // start_release
            s = EG_RL;
            d = 1'b0;
            if (iv) begin
                a  = snap;
                iv = 1'b0;
            end
        end
    end
    act = d || (s != EG_RL) || (a < 10'h380);
    // clock(): clock_ssg_eg_state, or the inversion cleared
    if (!ssg[3])
        iv = 1'b0;
    else if (a[9]) begin
        if (ssg[0]) begin                        // hold modes 1 / 3 / 5 / 7
            iv = ssg[2] ^ ssg[1];
            if (s != EG_AT)
                a = iv ? 10'h200 : 10'h3ff;
        end else begin                           // repeat modes 0 / 2 / 4 / 6
            iv = iv ^ ssg[1];
            if (s == EG_DC || s == EG_SU) begin  // start_attack(true): no phase reset, inversion kept
                s = EG_AT;
                if (ar >= 6'd62)
                    a = 10'd0;
            end
            if (!ssg[1])
                phz = 1'b1;
        end
        if (s == EG_RL)
            a = 10'h3ff;
    end
end

logic [9:0]  a_q, sl_q;
logic [1:0]  s_q;
logic        iv_q, ssg_q, d_q;
logic [5:0]  ar_q, dr_q, sr_q, rr_q;

always_ff @(posedge clk) begin
    a_q   <= a;
    s_q   <= s;
    iv_q  <= iv;
    d_q   <= d;
    ssg_q <= ssg[3];
    sl_q  <= sl;
    ar_q <= ar;
    dr_q <= dr;
    sr_q <= sr;
    rr_q <= rr;
end

// stage 2: envelope step (only on envelope clocks: the state changes too)
logic [9:0]  sl2;
logic [5:0]  ar2, dr2, sr2, rr2;
logic        ssg2;
logic [1:0]  s2, s3;
logic        d2;
logic [5:0]  rate;
logic        tick;
logic [2:0]  rel;
logic [31:0] word;
logic [3:0]  inc;
logic [13:0] a1, prod;
logic [9:0]  dec;
logic [11:0] sum;
logic [9:0]  a2;

always_comb begin
    sl2 = (HELD != 0) ? sl : sl_q;
    ar2 = (HELD != 0) ? ar : ar_q;
    dr2 = (HELD != 0) ? dr : dr_q;
    sr2 = (HELD != 0) ? sr : sr_q;
    rr2 = (HELD != 0) ? rr : rr_q;
    ssg2 = (HELD != 0) ? ssg[3] : ssg_q;
    s2  = s_q;
    if (egclk && !d_q && s2 == EG_AT && a_q == 10'd0)
        s2 = EG_DC;
    if (egclk && !d_q && s2 == EG_DC && a_q >= sl2)
        s2 = EG_SU;
    if (d_q)
        rate = 6'd48;                            // depress
    else
        case (s2)
            EG_AT:   rate = ar2;
            EG_DC:   rate = dr2;
            EG_SU:   rate = sr2;
            default: rate = rr2;
        endcase
end

fmsv_inc u_inc (.a(rate), .q(word));

always_comb begin
    a2   = a_q;
    s3   = s2;
    d2   = d_q;
    phz2 = 1'b0;
    case (rate[5:2])
        4'd0:    begin tick = (egc[10:0] == 11'd0); rel = egc[13:11]; end
        4'd1:    begin tick = (egc[9:0] == 10'd0);  rel = egc[12:10]; end
        4'd2:    begin tick = (egc[8:0] == 9'd0);   rel = egc[11:9];  end
        4'd3:    begin tick = (egc[7:0] == 8'd0);   rel = egc[10:8];  end
        4'd4:    begin tick = (egc[6:0] == 7'd0);   rel = egc[9:7];   end
        4'd5:    begin tick = (egc[5:0] == 6'd0);   rel = egc[8:6];   end
        4'd6:    begin tick = (egc[4:0] == 5'd0);   rel = egc[7:5];   end
        4'd7:    begin tick = (egc[3:0] == 4'd0);   rel = egc[6:4];   end
        4'd8:    begin tick = (egc[2:0] == 3'd0);   rel = egc[5:3];   end
        4'd9:    begin tick = (egc[1:0] == 2'd0);   rel = egc[4:2];   end
        4'd10:   begin tick = (egc[0] == 1'b0);     rel = egc[3:1];   end
        default: begin tick = 1'b1;                 rel = egc[2:0];   end
    endcase
    case (rel)
        3'd0:    inc = word[3:0];
        3'd1:    inc = word[7:4];
        3'd2:    inc = word[11:8];
        3'd3:    inc = word[15:12];
        3'd4:    inc = word[19:16];
        3'd5:    inc = word[23:20];
        3'd6:    inc = word[27:24];
        default: inc = word[31:28];
    endcase
    // attack: att += (~att * inc) >> 4  ==  att - ceil((att + 1) * inc / 16)
    a1   = {4'd0, a2} + 14'd1;
    prod = (inc[0] ? a1 : 14'd0) + (inc[1] ? (a1 << 1) : 14'd0) + (inc[2] ? (a1 << 2) : 14'd0)
         + (inc[3] ? (a1 << 3) : 14'd0);
    dec  = prod[13:4] + {9'd0, (prod[3:0] != 4'd0)};
    // other states: + inc (SSG-EG: + 4 x inc below 0x200, nothing at or above), clamp at 0x3FF
    if (!ssg2)
        sum = {2'b00, a2} + {8'd0, inc};
    else if (!a2[9])
        sum = {2'b00, a2} + {6'd0, inc, 2'b00};
    else
        sum = {2'b00, a2};
    if (egclk && tick) begin
        if (!d_q && s2 == EG_AT) begin
            if (rate < 6'd62)
                a2 = a2 - dec;
        end else begin
            a2 = (sum[11:10] != 2'b00) ? 10'h3ff : sum[9:0];
            if (d_q && a2 >= 10'h200) begin      // depress done: start_attack
                s3   = EG_AT;
                d2   = 1'b0;
                phz2 = 1'b1;
                if (ar2 >= 6'd62)
                    a2 = 10'd0;
            end
        end
    end
    att_n = a2;
    st_n  = s3;
    inv_n = iv_q;
    dp_n  = d2;
end

endmodule
