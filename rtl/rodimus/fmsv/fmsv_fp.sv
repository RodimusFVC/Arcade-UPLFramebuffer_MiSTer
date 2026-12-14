// Copyright (C) 2026 Rodimus
// fmsv_fp: the YM3012 / YM3014 DAC's floating point as MAME models it (ymfm roundtrip_fp): a sum outside the 16-bit
// range gives the clamp value as it is; otherwise the bits below the 10-bit mantissa are cleared (towards minus
// infinity): magnitude >= 16384 drops 6 bits, >= 8192 5, ... >= 512 1.
// Based on MAME 3rdparty/ymfm/src/ymfm.h roundtrip_fp (Aaron Giles, BSD-3-Clause)

module fmsv_fp (
    input  logic signed [19:0] x,               // channel sum
    output logic signed [15:0] y                // DAC value (MAME stream integer)
);

logic signed [15:0] cl;
logic        ov;
logic [14:9] sc;                                 // magnitude bits that decide the exponent
logic [15:0] mask;

always_comb begin
    ov = (x < -20'sd32768) || (x > 20'sd32767);
    if (x < -20'sd32768)
        cl = -16'sd32768;
    else if (x > 20'sd32767)
        cl = 16'sd32767;
    else
        cl = x[15:0];
    sc = cl[14:9] ^ {6{cl[15]}};
    if (ov)
        mask = 16'hffff;
    else if (sc[14])
        mask = 16'hffc0;
    else if (sc[13])
        mask = 16'hffe0;
    else if (sc[12])
        mask = 16'hfff0;
    else if (sc[11])
        mask = 16'hfff8;
    else if (sc[10])
        mask = 16'hfffc;
    else if (sc[9])
        mask = 16'hfffe;
    else
        mask = 16'hffff;
    y = cl & mask;
end

endmodule
