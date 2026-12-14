// Copyright (C) 2026 Rodimus
// fmsv_rate: effective envelope rate (ymfm fm_operator effective_rate): a raw rate of 0 stays 0 (no change), otherwise
// raw + key-scale rate, at most 63. The chip scales the register rate into raw: OPM x 2 (RR x 4 + 2), OPL x 4.
// Based on MAME 3rdparty/ymfm/src/ymfm_fm.ipp, ymfm_fm.h (Aaron Giles, BSD-3-Clause)

module fmsv_rate (
    input  logic [5:0] raw,                     // scaled register rate (0 = no change)
    input  logic [4:0] ksr,                     // key-scale rate
    output logic [5:0] rate
);

logic [6:0] s;

always_comb begin
    s = {1'b0, raw} + {2'b00, ksr};
    if (raw == 6'd0)
        rate = 6'd0;
    else if (s > 7'd63)
        rate = 6'd63;
    else
        rate = s[5:0];
end

endmodule
