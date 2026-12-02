#!/usr/bin/env python3
"""Generate MRAs for the UPLFramebuffer core straight from MAME source. Engine: RodimusCoresMaster_MiSTer/tools/mra_lib.py
(its docstring has the release layout, the ioctl index map and the game-ID block).

Usage:
    gen_mra.py <releases_dir> [set ...]      (no sets: every supported set)
    gen_mra.py --check                       every GAME() in DRIVERS accounted for, every ROM_START parsed

Index 0 = upl_rom's BRAM windows, index 2 = the SDRAM image at its own addresses:
    0x00000-0x47FFF  main CPU: fixed 0x0000-0x7FFF, then the bank image (ninjakd2 banks / Nova + XX gfx, bank 0x00000 = 0x8000)
    0x28000-0x2FFFF  inside the bank image (bank 0x20000, port B): the sound CPU's opcode table, ninjakd2 sets only
                     (their banks use 0x00000-0x1FFFF): MC8123 key (opcode half 0x28000, data half 0x28800; 2K each) or
                     the bootleg's decrypted opcodes (0x28000-0x2FFFF)
    0x48000-0x53FFF  sound / sub CPU (0x0000-0xBFFF)
    0x69000-0x6901F  palette PROM (Nova / Penguin-Kun Wars)
Game-ID byte 64 = set_id (the board / ROM decoder selector the RTL keys on).
"""
import sys
sys.path.insert(0, "/Work/Projects/RodimusCoresMaster_MiSTer/tools")
import mra_lib

W_MAIN, W_SND, W_OPS, W_PROM = 0x00000, 0x48000, 0x28000, 0x69000

SET_ID = {
    "ninjakd2": 0x00, "ninjakd2a": 0x01, "ninjakd2b": 0x02, "ninjakd2c": 0x03, "rdaction": 0x04, "jt104": 0x05,
    "mnight": 0x06, "mnightj": 0x07, "arkarea": 0x08, "robokid": 0x09, "robokidj": 0x0A, "robokidj2": 0x0B,
    "robokidj3": 0x0C, "omegaf": 0x0D, "omegafa": 0x0E, "omegafs": 0x0F,
    "nova2001": 0x10, "nova2001h": 0x11, "nova2001u": 0x12, "pkunwar": 0x13, "pkunwarj": 0x14, "pkunwarja": 0x15,
    "ninjakun": 0x16, "raiders5": 0x17, "raiders5t": 0x18, "raiders5ta": 0x19,
    "xxmissio": 0x1A,
}

NK_MACHINES = ("ninjakd2", "ninjakd2b", "mnight", "arkarea", "robokid", "omegaf")
NK_SDRAM = {"chars": (2, 0x000000, 0x8000), "pcm": (2, 0x008000, 0x10000), "sprites": (2, 0x040000, 0x40000),
            "tiles1": (2, 0x080000, 0x80000), "tiles2": (2, 0x100000, 0x80000), "tiles3": (2, 0x180000, 0x80000)}
NONE6 = ("-",)


def orig(s):
    """byte offset in the MAME region (undoes the ROM_LOAD16_BYTE plane split)"""
    r = s["region"]
    return s["dst"] * 2 + 1 if r.endswith("_lo") else s["dst"] * 2 if r.endswith("_hi") else s["dst"]


def base(s):
    r = s["region"]
    return r[:-3] if r.endswith(("_lo", "_hi")) else r


class Core(mra_lib.Core):
    RBF = "UPLFramebuffer"
    DRIVERS = ["ninjakd2.cpp", "nova2001.cpp", "xxmissio.cpp"]
    CLK_HZ, FRAME_HZ = 60_000_000, 6_000_000 / (384 * 262)
    ARTWORK = False

    # virtual index-0 windows (one per MAME region, never overlapping); index0() moves every piece to upl_rom's layout
    REGIONS = {"maincpu": (0x0000000, 0x50000), "soundcpu": (0x0100000, 0x20000), "soundcpu:key": (0x0200000, 0x2000),
               "sub": (0x0300000, 0x10000), "gfx1": (0x0400000, 0x10000), "gfx1_hi": (0x0500000, 0x8000),
               "gfx1_lo": (0x0600000, 0x8000), "gfx2": (0x0700000, 0x10000), "gfx2_hi": (0x0800000, 0x8000),
               "gfx2_lo": (0x0900000, 0x8000), "bankedroms": (0x0A00000, 0x18000),
               "chars_sprites_hi": (0x0B00000, 0x10000), "chars_sprites_lo": (0x0C00000, 0x10000),
               "proms": (0x0D00000, 0x20)}
    REGION_OVERRIDE = {**{m: dict(NK_SDRAM) for m in NK_MACHINES},
                       "omegaf": {**NK_SDRAM, "proms": None},
                       "raiders5": {"sub": None},
                       "xxmissio": {"tiles_hi": (2, 0x0000, 0x8000), "tiles_lo": (2, 0x8000, 0x8000)}}
    IGNORED_REGIONS = {"maincpu_prom"}
    ROM_PARALLEL = {"soundcpu": "sound CPU (z80r_1) reads rom_snd_lo / hi (+ opcodes on rom_main_bank port B) while the main CPU reads rom_main_*",
                    "sub": "sub CPU (z80r_1) reads rom_snd_lo while the main CPU reads rom_main_*",
                    "soundcpu:key": "MC8123 key table (rom_main_bank port B) read with the sound CPU's data byte in the same clock",
                    "proms": "palette PROM (nv_prom registers) read by the video every pixel while the CPU reads its ROM"}

    SUPPORTED = {("ninjakd2", "init_ninjakd2"): 0, ("ninjakd2b", "init_bootleg"): 0, ("mnight", "init_mnight"): 0,
                 ("arkarea", "init_mnight"): 0, ("robokid", "init_robokid"): 0, ("robokid", "init_robokidj"): 0,
                 ("robokid", "empty_init"): 0, ("omegaf", "empty_init"): 0,
                 ("nova2001", "empty_init"): 1, ("ninjakun", "empty_init"): 1, ("pkunwar", "init_pkunwar"): 1,
                 ("raiders5", "init_raiders5"): 1,
                 ("xxmissio", "empty_init"): 2}

    PORTS = [("KEYCOIN",), ("PAD1",), ("PAD2",), ("DIPSW1",), ("DIPSW2",), NONE6]
    PORTS_BY_MACHINE = {"nova2001": [("IN0",), ("IN1",), ("IN2",), ("DSW1",), ("DSW2",), NONE6],
                        "ninjakun": [("IN0",), ("IN1",), ("IN2",), ("DSW1",), ("DSW2",), NONE6],
                        "pkunwar":  [("IN0",), ("IN1",), ("DSW1",), ("IN2",), NONE6, NONE6],
                        "raiders5": [("IN0",), ("IN1",), ("DSW1",), ("IN2",), NONE6, NONE6],
                        "xxmissio": [("P1",), ("P2",), ("DSW1",), ("DSW2",), NONE6, NONE6]}

    BUTTONS_BY_MACHINE = {**{m: {1: "Attack", 2: "Jump"} for m in NK_MACHINES},
                          "nova2001": {1: "Fire", 2: "Game Pause"}, "ninjakun": {1: "Shuriken", 2: "Jump"},
                          "pkunwar": {1: "Hit"}, "raiders5": {1: "Fire"}, "xxmissio": {1: "Shoot 1", 2: "Shoot 2"}}
    FILE_NAME = {"ninjakd2": "Ninja-Kid II", "mnight": "Mutant Night", "arkarea": "Ark Area",
                 "robokid": "Atomic Robo-Kid", "omegaf": "Omega Fighter", "nova2001": "Nova 2001",
                 "pkunwar": "Penguin-Kun Wars", "ninjakun": "Ninjakun Majou No Bouken", "raiders5": "Raiders5",
                 "xxmissio": "XX Mission"}
    SERIES_BY_PARENT = {"ninjakd2": ("Ninja-Kid II", "Platform"), "mnight": ("Mutant Night", "Platform"),
                        "arkarea": ("Ark Area", "Shooter"), "robokid": ("Atomic Robo-Kid", "Platform"),
                        "omegaf": ("Omega Fighter", "Shooter"), "nova2001": ("Nova 2001", "Shooter"),
                        "pkunwar": ("Penguin-Kun Wars", "Sports"), "ninjakun": ("Ninja-Kun", "Platform"),
                        "raiders5": ("Raiders5", "Maze"), "xxmissio": ("XX Mission", "Shooter")}

    # hiscore: frame (59.64 Hz) at which MAME 0.289's hiscore.dat sentinels first match = the end of the game's last
    # table-init burst (write taps on every range, 60 s, -noplugins, 2026-12-01; nothing rewrites a table later).
    # Clones init on the same frame as their parent (all measured). The entry-less clones below build the parent's
    # default table at the parent's addresses on the same frame (measured with the parent's ranges).
    HISCORE_INIT_FRAME = {"ninjakd2": 23, "mnight": 345, "arkarea": 224, "robokid": 621, "robokidj": 621,
                          "omegaf": 351, "nova2001": 345, "pkunwar": 372, "ninjakun": 964, "raiders5": 183,
                          "xxmissio": 326}
    HISCORE_FROM = {"ninjakd2c": "ninjakd2", "jt104": "ninjakd2", "robokidj3": "robokidj", "omegafa": "omegaf",
                    "nova2001h": "nova2001", "pkunwarja": "pkunwar"}

    def players_text(self, g, n):
        return "2 (simultaneous)" if g["machine"] == "pkunwar" else self.PLAYERS

    def index0(self, segs, g, variant):
        m = g["machine"]
        out = []

        def put(s, addr):
            out.append(dict(s, addr=addr))

        def files(region, start, lo=0, hi=1 << 30):
            """the region's pieces in MAME offset order, back to back from start (ROM_LOAD16_BYTE pairs file by file)"""
            for s in sorted((s for s in segs if base(s) == region and lo <= orig(s) < hi), key=orig):
                put(s, start)
                start += s["len"]
            return start

        def straight(region, start, lo=0, hi=1 << 30):
            for s in segs:
                if base(s) == region and lo <= orig(s) < hi:
                    put(s, start + orig(s) - lo)

        if m in NK_MACHINES:
            straight("maincpu", W_MAIN, 0, 0x8000)
            straight("maincpu", W_MAIN + 0x8000, 0x10000)
            for s in segs:                              # sound CPU sees 0000-BFFF (+ bootleg opcodes 10000-17FFF) only
                if base(s) == "soundcpu":
                    for lo, hi, dst in ((0x0000, 0xC000, W_SND), (0x10000, 0x18000, W_OPS - 0x10000)):
                        a, b = max(orig(s), lo), min(orig(s) + s["len"], hi)
                        if a < b:
                            put(dict(s, src=s["src"] + a - orig(s), len=b - a), dst + a)
            for s in segs:
                if base(s) == "soundcpu:key":
                    for half, src in ((0, 0x0000), (1, 0x1000)):
                        put(dict(s, src=s["src"] + src, len=0x800), W_OPS + half * 0x800)
        elif m == "nova2001":
            straight("maincpu", W_MAIN)
            files("gfx1", W_MAIN + 0x8000)
            straight("proms", W_PROM)
        elif m == "pkunwar":
            straight("maincpu", W_MAIN, 0, 0x8000)
            files("gfx1", W_MAIN + 0x8000)
            files("maincpu", W_SND, 0x8000)
            straight("proms", W_PROM)
        elif m == "ninjakun":
            straight("maincpu", W_MAIN)
            files("gfx2", files("gfx1", W_MAIN + 0x8000))
            straight("sub", W_SND)
        elif m == "raiders5":
            straight("maincpu", W_MAIN)
            files("gfx2", files("gfx1", W_MAIN + 0x8000))
        elif m == "xxmissio":
            straight("maincpu", W_MAIN)
            straight("bankedroms", W_MAIN + 0x8000)
            out.append(dict(name=None, crc=None, fill=0xFF, src=0, dst=0x18000, len=0x8000, region="bankedroms",
                            rsize=0x18000, addr=W_MAIN + 0x20000))
            files("chars_sprites", W_MAIN + 0x28000)
            straight("sub", W_SND)
        if sum(1 for s in out if s.get("fill") is None and base(s) != "soundcpu") != \
                sum(1 for s in segs if base(s) not in ("soundcpu", "soundcpu:key")) + \
                2 * sum(1 for s in segs if base(s) == "soundcpu:key"):
            raise SystemExit(f'{g["name"]}: index0 layout dropped a piece')
        out.sort(key=lambda s: s["addr"])
        for a, b in zip(out, out[1:]):
            if a["addr"] + a["len"] > b["addr"]:
                raise SystemExit(f'{g["name"]}: index0 overlap at {b["addr"]:#x}')
        return out, [SET_ID[g["name"]]]


if __name__ == "__main__":
    Core().main(sys.argv)
