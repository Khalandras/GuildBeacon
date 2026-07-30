#!/usr/bin/env python3
"""GuildBeacon minimap icon — gold diamond sigil (matches UI CreateSigil)."""

import struct
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "media" / "minimap_icon.tga"
SIZE = 64

# Branding tokens (RGB)
GOLD = (212, 175, 55)
BORDEAUX = (140, 42, 58)
PHOSPHOR = (183, 148, 246)
BG = (8, 8, 14)


def bgra(r, g, b, a):
    return bytes((b, g, r, a))


def main():
    cx = cy = (SIZE - 1) / 2.0
    r_gold = 14
    r_edge = 17
    r_glow = 22
    pixels = bytearray()

    for y in range(SIZE):
        for x in range(SIZE):
            man = abs(x - cx) + abs(y - cy)
            if man <= r_gold:
                t = man / max(r_gold, 1)
                r = int(GOLD[0] - 18 * t)
                g = int(GOLD[1] - 12 * t)
                b = int(GOLD[2] + 8 * t)
                pixels.extend(bgra(r, g, b, 255))
            elif man <= r_edge:
                t = (man - r_gold) / max(r_edge - r_gold, 1)
                r = int(GOLD[0] + (BORDEAUX[0] - GOLD[0]) * t)
                g = int(GOLD[1] + (BORDEAUX[1] - GOLD[1]) * t)
                b = int(GOLD[2] + (BORDEAUX[2] - GOLD[2]) * t)
                pixels.extend(bgra(r, g, b, 255))
            elif man <= r_glow:
                t = (man - r_edge) / max(r_glow - r_edge, 1)
                alpha = int(55 * (1 - t))
                r = int(PHOSPHOR[0] * 0.35 + BG[0] * 0.65)
                g = int(PHOSPHOR[1] * 0.35 + BG[1] * 0.65)
                b = int(PHOSPHOR[2] * 0.35 + BG[2] * 0.65)
                pixels.extend(bgra(r, g, b, alpha))
            else:
                pixels.extend(bgra(0, 0, 0, 0))

    header = struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, SIZE, SIZE, 32, 0x28)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(header + bytes(pixels))
    print("wrote", OUT, OUT.stat().st_size)


if __name__ == "__main__":
    main()
