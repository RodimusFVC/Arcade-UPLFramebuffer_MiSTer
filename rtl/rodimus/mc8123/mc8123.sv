//============================================================================
//
//  mc8123.sv - NEC MC-8123 encrypted Z80 (Sega 317-xxxx), decrypt on read
//  Copyright (C) 2026 Rodimus
//  SPDX-License-Identifier: BSD-3-Clause
//  Based on MAME src/devices/cpu/z80/mc8123.cpp (Nicola Salmoria, David Widel, BSD-3-Clause)
//
//  One decrypt stage between the core's ROM store and the Z80's data input.  Stateless: every byte is decoded
//  on its own from {Z80 address, byte, opcode fetch, key byte}.
//
//    en    : 1 = this read is in the encrypted range (the board's decode), 0 = pass-through (same latency)
//    m1    : 1 = opcode fetch (Z80 M1 cycle), 0 = any other memory read (operands, data, tables)
//    a     : Z80 address (the CPU address, not the ROM offset: banked ROM uses the address the CPU sees)
//    key_a : byte address into the 8 KB key region, combinational from {a, m1}:
//              key_a = {~m1, a[15:10], a[8], a[6], a[4], a[2], a[1], a[0]}  (opcode half 0x0000, data half 0x1000)
//    key_d : the key byte at key_a
//    din   : the encrypted byte from the ROM store
//    vin   : 1 = din, key_d, en and m1 belong to the access in this clock (the key / ROM ports have answered)
//    dout  : decrypted byte, STAGES clocks after the vin clock; it only changes after a vin clock (held otherwise)
//    vout  : vin delayed by STAGES clocks (dout is the new byte in the clock vout = 1)
//
//  With a one-clock key port and ROM port (block RAM) tie vin = 1: dout is then simply the decode of the inputs
//  of STAGES clocks earlier.  With slower ports (SDRAM, DDR3) give vin = 1 in the clock both bytes are present.
//  Key byte FF = not encrypted at that address (the byte passes unchanged).
//
//  STAGES = 1: the decode in one clock (from the ROM / key port outputs to dout).
//  STAGES = 2: din, key_d, en, m1 and vin registered first, then the decode; latency 2.
//
//  The function blocks between the GENERATED markers are written by verify/gen_mc8123.py (--check compares them
//  with a fresh translation); change the generator, not the blocks.
//
//============================================================================

module mc8123
#(
    parameter STAGES = 1                // 1 or 2 (latency in clocks)
)
(
    input             clk,
    input             en,               // encrypted range
    input             m1,               // opcode fetch
    input      [15:0] a,                // Z80 address
    output     [12:0] key_a,            // key region byte address
    input       [7:0] key_d,            // key byte for key_a
    input       [7:0] din,              // encrypted byte from ROM
    input             vin,              // din / key_d / en / m1 valid
    output reg  [7:0] dout,             // decrypted byte
    output reg        vout              // dout updated (vin delayed by STAGES)
);

    //------------------------------------------------------------------------
    // key address
    //------------------------------------------------------------------------
    // GENERATED-BEGIN key_a
    assign key_a = {~m1, a[15], a[14], a[13], a[12], a[11], a[10], a[8], a[6], a[4], a[2], a[1], a[0]};
    wire unused_a = &{1'b0, a[9], a[7], a[5], a[3]};
    // GENERATED-END key_a

    //------------------------------------------------------------------------
    // the seven decrypt functions (type 0 and type 1 share the first)
    //------------------------------------------------------------------------
    // GENERATED-BEGIN types
    function [7:0] decrypt_type0(input [7:0] val_i, input [3:0] param, input [1:0] swap);
        reg [7:0] val;
        begin
            val = val_i;
            if (swap == 2'd0) val = {val[7], val[5], val[3], val[1], val[2], val[0], val[6], val[4]};
            if (swap == 2'd1) val = {val[5], val[3], val[7], val[2], val[1], val[0], val[4], val[6]};
            if (swap == 2'd2) val = {val[0], val[3], val[4], val[6], val[7], val[1], val[5], val[2]};
            if (swap == 2'd3) val = {val[0], val[7], val[3], val[2], val[6], val[4], val[1], val[5]};
            if (param[3] && val[7])
                val = val ^ 8'h29;
            if (param[2] && val[6])
                val = val ^ 8'h86;
            if (val[6]) val = val ^ 8'h80;
            if (param[1] && val[7])
                val = val ^ 8'h40;
            if (val[2]) val = val ^ 8'h21;
            val = val ^ 8'h1a;
            if (param[2]) val = val ^ 8'h25;
            if (param[1]) val = val ^ 8'hc0;
            if (param[0]) val = val ^ 8'h21;
            if (param[0]) val = {val[7], val[6], val[5], val[1], val[4], val[3], val[2], val[0]};
            decrypt_type0 = val;
        end
    endfunction

    function [7:0] decrypt_type1a(input [7:0] val_i, input [3:0] param, input [1:0] swap);
        reg [7:0] val;
        begin
            val = val_i;
            if (swap == 2'd0) val = {val[4], val[2], val[6], val[5], val[3], val[7], val[1], val[0]};
            if (swap == 2'd1) val = {val[6], val[0], val[5], val[4], val[3], val[2], val[1], val[7]};
            if (swap == 2'd2) val = {val[2], val[3], val[6], val[1], val[4], val[0], val[7], val[5]};
            if (swap == 2'd3) val = {val[6], val[5], val[1], val[3], val[2], val[7], val[0], val[4]};
            if (param[2]) val = {val[7], val[6], val[1], val[5], val[3], val[2], val[4], val[0]};
            if (val[1]) val = val ^ 8'h01;
            if (val[6]) val = val ^ 8'h08;
            if (val[7]) val = val ^ 8'h48;
            if (val[2]) val = val ^ 8'h4a;
            if (val[4]) val = val ^ 8'hc4;
            if (val[7] ^ val[2])
                val = val ^ 8'h10;
            val = val ^ 8'h4b;
            if (param[3]) val = val ^ 8'h84;
            if (param[1]) val = val ^ 8'h48;
            if (param[0]) val = {val[7], val[6], val[1], val[4], val[3], val[2], val[5], val[0]};
            decrypt_type1a = val;
        end
    endfunction

    function [7:0] decrypt_type1b(input [7:0] val_i, input [3:0] param, input [1:0] swap);
        reg [7:0] val;
        begin
            val = val_i;
            if (swap == 2'd0) val = {val[1], val[0], val[3], val[2], val[5], val[6], val[4], val[7]};
            if (swap == 2'd1) val = {val[2], val[0], val[5], val[1], val[7], val[4], val[6], val[3]};
            if (swap == 2'd2) val = {val[6], val[4], val[7], val[2], val[0], val[5], val[1], val[3]};
            if (swap == 2'd3) val = {val[7], val[1], val[3], val[6], val[0], val[2], val[5], val[4]};
            if (val[2] && val[0])
                val = val ^ 8'h90;
            if (val[7]) val = val ^ 8'h04;
            if (val[5]) val = val ^ 8'h84;
            if (val[1]) val = val ^ 8'h20;
            if (val[6]) val = val ^ 8'h02;
            if (val[4]) val = val ^ 8'h60;
            if (val[0]) val = val ^ 8'h46;
            if (val[3]) val = val ^ 8'hc7;
            val = val ^ 8'h51;
            if (param[3]) val = val ^ 8'h12;
            if (param[2]) val = val ^ 8'hc9;
            if (param[1]) val = val ^ 8'h18;
            if (param[0]) val = val ^ 8'h47;
            decrypt_type1b = val;
        end
    endfunction

    function [7:0] decrypt_type2a(input [7:0] val_i, input [3:0] param, input [1:0] swap);
        reg [7:0] val;
        begin
            val = val_i;
            if (swap == 2'd0) val = {val[0], val[1], val[4], val[3], val[5], val[6], val[2], val[7]};
            if (swap == 2'd1) val = {val[6], val[3], val[0], val[5], val[7], val[4], val[1], val[2]};
            if (swap == 2'd2) val = {val[1], val[6], val[4], val[5], val[0], val[3], val[7], val[2]};
            if (swap == 2'd3) val = {val[4], val[6], val[7], val[5], val[2], val[3], val[1], val[0]};
            if (val[3] || (param[1] && val[2]))
                val = {val[6], val[0], val[7], val[4], val[3], val[2], val[1], val[5]};
            if (val[5]) val = val ^ 8'h80;
            if (val[6]) val = val ^ 8'h20;
            if (val[0]) val = val ^ 8'h40;
            if (val[4]) val = val ^ 8'h09;
            if (val[1]) val = val ^ 8'h04;
            val = val ^ 8'hf2;
            if (param[2]) val = val ^ 8'h1f;
            if (param[3])
            begin
                if (param[0])
                    val = {val[7], val[6], val[5], val[3], val[4], val[1], val[2], val[0]};
                else
                    val = {val[7], val[6], val[5], val[1], val[2], val[4], val[3], val[0]};
            end
            else if (param[0])
            begin
                val = {val[7], val[6], val[5], val[2], val[1], val[3], val[4], val[0]};
            end
            decrypt_type2a = val;
        end
    endfunction

    function [7:0] decrypt_type2b(input [7:0] val_i, input [3:0] param, input [1:0] swap);
        reg [7:0] val;
        begin
            val = val_i;
            if (swap == 2'd0) val = {val[1], val[3], val[4], val[6], val[5], val[7], val[0], val[2]};
            if (swap == 2'd1) val = {val[0], val[1], val[5], val[4], val[7], val[3], val[2], val[6]};
            if (swap == 2'd2) val = {val[3], val[5], val[4], val[1], val[6], val[2], val[0], val[7]};
            if (swap == 2'd3) val = {val[5], val[2], val[3], val[0], val[4], val[7], val[6], val[1]};
            if (val[7] && val[3])
                val = val ^ 8'h51;
            if (val[7]) val = val ^ 8'h04;
            if (val[5]) val = val ^ 8'h88;
            if (val[1]) val = val ^ 8'h20;
            if (val[4]) val = val ^ 8'haa;
            if (val[7] && val[5])
                val = val ^ 8'h11;
            if (val[5] && val[1])
                val = val ^ 8'h11;
            if (val[6]) val = val ^ 8'ha0;
            if (val[3]) val = val ^ 8'he2;
            if (val[2]) val = val ^ 8'h0a;
            val = val ^ 8'h8e;
            if (param[3]) val = val ^ 8'h4a;
            if (param[2]) val = val ^ 8'hee;
            if (param[1]) val = val ^ 8'h80;
            if (param[0]) val = val ^ 8'h24;
            decrypt_type2b = val;
        end
    endfunction

    function [7:0] decrypt_type3a(input [7:0] val_i, input [3:0] param, input [1:0] swap);
        reg [7:0] val;
        begin
            val = val_i;
            if (swap == 2'd0) val = {val[5], val[3], val[1], val[7], val[0], val[2], val[6], val[4]};
            if (swap == 2'd1) val = {val[3], val[1], val[2], val[5], val[4], val[7], val[0], val[6]};
            if (swap == 2'd2) val = {val[5], val[6], val[1], val[2], val[7], val[0], val[4], val[3]};
            if (swap == 2'd3) val = {val[5], val[6], val[7], val[0], val[4], val[2], val[1], val[3]};
            if (val[2]) val = val ^ 8'hb0;
            if (val[3]) val = val ^ 8'h01;
            if (param[0]) val = {val[7], val[2], val[5], val[4], val[3], val[1], val[0], val[6]};
            if (val[1]) val = val ^ 8'h41;
            if (val[3]) val = val ^ 8'h16;
            if (param[3]) val = val ^ 8'h18;
            if (val[3]) val = {val[5], val[6], val[7], val[4], val[3], val[2], val[1], val[0]};
            if (val[5]) val = val ^ 8'h06;
            val = val ^ 8'h78;
            if (param[2]) val = val ^ 8'h80;
            if (param[1]) val = val ^ 8'h10;
            if (param[0]) val = val ^ 8'h01;
            decrypt_type3a = val;
        end
    endfunction

    function [7:0] decrypt_type3b(input [7:0] val_i, input [3:0] param, input [1:0] swap);
        reg [7:0] val;
        begin
            val = val_i;
            if (swap == 2'd0) val = {val[3], val[7], val[5], val[4], val[0], val[6], val[2], val[1]};
            if (swap == 2'd1) val = {val[7], val[5], val[4], val[6], val[1], val[2], val[0], val[3]};
            if (swap == 2'd2) val = {val[7], val[4], val[3], val[0], val[5], val[1], val[6], val[2]};
            if (swap == 2'd3) val = {val[2], val[6], val[4], val[1], val[3], val[7], val[0], val[5]};
            if (val[2]) val = val ^ 8'h80;
            if (val[7]) val = {val[7], val[6], val[3], val[4], val[5], val[2], val[1], val[0]};
            if (param[3]) val = val ^ 8'h80;
            if (val[4]) val = val ^ 8'h40;
            if (val[1]) val = val ^ 8'h54;
            if (val[7] && val[6])
                val = val ^ 8'h02;
            if (val[7]) val = val ^ 8'h02;
            if (param[3]) val = val ^ 8'h80;
            if (param[2]) val = val ^ 8'h01;
            if (param[3]) val = {val[4], val[6], val[3], val[2], val[5], val[0], val[1], val[7]};
            if (val[4]) val = val ^ 8'h02;
            if (val[5]) val = val ^ 8'h10;
            if (val[7]) val = val ^ 8'h04;
            val = val ^ 8'h2c;
            if (param[1]) val = val ^ 8'h80;
            if (param[0]) val = val ^ 8'h08;
            decrypt_type3b = val;
        end
    endfunction
    // GENERATED-END types

    //------------------------------------------------------------------------
    // key byte -> type / swap / param, opcode / data flip, pass-through on key FF
    //------------------------------------------------------------------------
    // GENERATED-BEGIN internal
    function [7:0] decrypt_internal(input [7:0] val, input [7:0] key_i, input opcode);
        reg [7:0] key;
        reg [2:0] typ;
        reg [1:0] sw;
        reg [3:0] prm;
        begin
            key = key_i ^ 8'hff;
            typ = {key[4] ^ key[5], key[0] ^ key[1] ^ key[2] ^ key[4], key[0] ^ key[2]};
            sw  = {key[2] ^ key[3], key[0] ^ key[1]};
            prm = {key[1] ^ key[6] ^ key[7], key[0] ^ key[1] ^ key[6], key[0] ^ key[2] ^ key[3], key[0]};
            if (!opcode) begin
                prm = prm ^ 4'h1;
                typ = typ ^ 3'h1;
            end
            if (key == 8'h00)
                decrypt_internal = val;
            else
                case (typ)
                    3'd0: decrypt_internal = decrypt_type0(val, prm, sw);
                    3'd1: decrypt_internal = decrypt_type0(val, prm, sw);
                    3'd2: decrypt_internal = decrypt_type1a(val, prm, sw);
                    3'd3: decrypt_internal = decrypt_type1b(val, prm, sw);
                    3'd4: decrypt_internal = decrypt_type2a(val, prm, sw);
                    3'd5: decrypt_internal = decrypt_type2b(val, prm, sw);
                    3'd6: decrypt_internal = decrypt_type3a(val, prm, sw);
                    3'd7: decrypt_internal = decrypt_type3b(val, prm, sw);
                endcase
        end
    endfunction
    // GENERATED-END internal

    //------------------------------------------------------------------------
    // optional input register
    //------------------------------------------------------------------------
    wire [7:0] s_din, s_key;
    wire       s_en, s_m1, s_v;

    generate
        if (STAGES == 2) begin : g_in
            reg [7:0] r_din, r_key;
            reg       r_en, r_m1, r_v;
            always @(posedge clk) begin
                r_v   <= vin;
                r_din <= din;
                r_key <= key_d;
                r_en  <= en;
                r_m1  <= m1;
            end
            assign s_din = r_din;
            assign s_key = r_key;
            assign s_en  = r_en;
            assign s_m1  = r_m1;
            assign s_v   = r_v;
        end else begin : g_dir
            assign s_din = din;
            assign s_key = key_d;
            assign s_en  = en;
            assign s_m1  = m1;
            assign s_v   = vin;
        end
    endgenerate

    //------------------------------------------------------------------------
    // decode, registered
    //------------------------------------------------------------------------
    wire [7:0] dec = decrypt_internal(s_din, s_key, s_m1);

    always @(posedge clk) begin
        vout <= s_v;
        if (s_v)
            dout <= s_en ? dec : s_din;
    end

endmodule
