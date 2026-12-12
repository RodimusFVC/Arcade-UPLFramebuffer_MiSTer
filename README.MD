<p align="center">
  <img src="Useful Information/Nova2001.png" width="260">
  <img src="Useful Information/Ninjakun.png" width="260">
  <img src="Useful Information/PenguinKunWars.png" width="260">
  <img src="Useful Information/Raiders5.png" width="260">
  <img src="Useful Information/XXMission.png" width="260">
  <img src="Useful Information/MutantNight.png" width="260">
  <img src="Useful Information/NinjaKidII.png" width="260">
  <img src="Useful Information/ArkArea.png" width="260">
  <img src="Useful Information/AtomicRoboKid.png" width="260">
  <img src="Useful Information/OmegaFighter.png" width="260">
</p>

<h1 align="center">UPL Framebuffer FPGA Core</h1>

<p align="center">
  Arcade hardware implementation for MiSTer FPGA
</p>

---

## Overview

FPGA implementation of **UPL's arcade games (1983–1989)**: Nova 2001, Penguin-Kun Wars, Ninjakun and Raiders5 on UPL's
early Z80 hardware, XX Mission, and the sprite-framebuffer games Ninja-Kid II, Mutant Night, Ark Area, Atomic Robo-Kid
and Omega Fighter. One core runs them all; the `.mra` you launch selects the game.

This core targets MiSTer FPGA and aims for accurate gameplay behavior, video timing, and sound reproduction.

---

## Core Information

| Field        | Value |
|--------------|--------|
| Core Name    | UPLFramebuffer |
| Developer    | UPL (and licensees) |
| Players      | 1–2 alternating |

## Games

10 games, plus 17 other versions in `_alternatives`:

| Game | Year | Genre | MAME set | Other versions (`_alternatives`) |
|------|------|-------|----------|----------------------------------|
| Nova 2001 | 1983 | Shooter | `nova2001` | Nova 2001 (Japan, Hack?), Nova 2001 (US) |
| Ninjakun Majou No Bouken | 1984 | Platform | `ninjakun` | – |
| Penguin-Kun Wars | 1985 | Sports | `pkunwar` | Penguin-Kun Wars (Japan, Set 1), Penguin-Kun Wars (Japan, Set 2) |
| Raiders5 | 1985 | Maze | `raiders5` | Raiders5 (Japan, Set 1), Raiders5 (Japan, Set 2, Bootleg?) |
| XX Mission | 1986 | Shooter | `xxmissio` | – |
| Mutant Night | 1987 | Platform | `mnight` | Mutant Night (Japan) |
| Ninja-Kid II / NinjaKun Ashura No Shou | 1987 | Platform | `ninjakd2` | JT 104 / NinjaKun Ashura No Shou, Ninja-Kid II / NinjaKun Ashura No Shou (Set 2, Bootleg?), Ninja-Kid II / NinjaKun Ashura No Shou (Set 3, Bootleg?), Ninja-Kid II / NinjaKun Ashura No Shou (Set 4), Rad Action / NinjaKun Ashura No Shou |
| Ark Area | 1988 | Shooter | `arkarea` | – |
| Atomic Robo-Kid | 1988 | Platform | `robokid` | Atomic Robo-Kid (Japan), Atomic Robo-Kid (Japan, Type-2, Set 1), Atomic Robo-Kid (Japan, Type-2, Set 2) |
| Omega Fighter | 1989 | Shooter | `omegaf` | Omega Fighter (Set 2), Omega Fighter Special |

---

## Controls

Default MiSTer gamepad mapping:

| Games | D-Pad / Joystick | A | B | Select | Start | Right Shoulder | Left Shoulder |
|-------|------------------|---|---|--------|-------|----------------|---------------|
| Nova 2001 | Move (8-way) | Fire | Game Pause | Coin | Start 1P | Start 2P | Pause |
| Ninjakun Majou No Bouken | Move (2-way) | Shuriken | Jump | Coin | Start 1P | Start 2P | Pause |
| Penguin-Kun Wars | Move (2-way) | Hit | – | Coin | Start 1P | Start 2P | Pause |
| Raiders5 | Move (4-way) | Fire | – | Coin | Start 1P | Start 2P | Pause |
| XX Mission | Move (8-way) | Shoot 1 | Shoot 2 | Coin | Start 1P | Start 2P | Pause |
| Mutant Night, Ninja-Kid II / NinjaKun Ashura No Shou, Ark Area, Atomic Robo-Kid, Omega Fighter | Move (8-way) | Attack | Jump | Coin | Start 1P | Start 2P | Pause |

---

## Features

- Arcade-accurate CPU timing
- Sprite framebuffer with overdraw stencil, three-layer scrolling backgrounds
- MC8123 sound CPU decryption
- High score saving support on every game
- Flip Screen option: the whole picture turned 180° in the core (HDMI and analog)
- MiSTer-compatible .mra provided
- Verified ROM definitions with checksums

---

## SDRAM

XX Mission, Mutant Night, Ninja-Kid II / NinjaKun Ashura No Shou, Ark Area, Atomic Robo-Kid, Omega Fighter need an **SDRAM module** (graphics and sample data live there). Nova 2001, Ninjakun Majou No Bouken, Penguin-Kun Wars, Raiders5 run without one.

The OSD's **SDRAM Clk Phase** and **SDRAM Rd Latch** options default to **Auto** (the core calibrates itself at load);
the fixed settings are only for troubleshooting.

---

## ROM Requirements

ROM files are **not included**.

To use this arcade core, you must provide legally obtained ROM files.

To simplify setup:

- `.mra` files are provided in the **Releases** section.
- The `.mra` specifies all required ROM files along with checksums.
- The ROM `.zip` filename corresponds to the naming convention used by the MAME project.

For setup instructions and environment configuration, refer to:

MiSTer Arcade ROM guide:  
https://github.com/MiSTer-devel/Main_MiSTer/wiki/Arcade-Roms

---

## Installation

1. Copy the core `.rbf` file to your MiSTer `/_Arcade/cores` folder.
2. Copy the `.mra` files to your MiSTer `/_Arcade` folder, including the `_alternatives` folder (other versions of
   the games).
3. Place the appropriate ROM `.zip` files in your `/games/mame` directory.
4. Launch the core from the MiSTer Arcade menu.

---

## Legal Notice

This project contains **no copyrighted game data**.

Users are responsible for obtaining and using ROM files in accordance with applicable laws.

Do not request ROM files in issues or discussions.

---

## Credits

FPGA core development: RodimusFVC  
Original arcade games © UPL (1983–1989) and their licensees (Taito, Universal, Kawakus, United Amusements, World Games)
