#!/usr/bin/env python3
"""Blocos do terreno elevado: faces de rocha com franja de grama (ADR 0014).

O topo dos blocos sai na cor marcadora: o shader do chão (terrain_surface.gdshader) desenha a
grama procedural ali, contínua com o resto do mapa. Uso: python tools/art/gen_terrain.py
"""
from __future__ import annotations

import random
from pathlib import Path

import numpy as np
from PIL import Image

import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import style  # noqa: E402

OUT = Path(__file__).resolve().parents[2] / "assets" / "generated" / "terrain"


def inside(poly, x, y) -> bool:
    sign = None
    for i in range(len(poly)):
        x1, y1 = poly[i]
        x2, y2 = poly[(i + 1) % len(poly)]
        cross = (x2 - x1) * (y - y1) - (y2 - y1) * (x - x1)
        if abs(cross) < 1e-9:
            continue
        s = cross > 0
        if sign is None:
            sign = s
        elif s != sign:
            return False
    return True


def _hash(ix: int, iy: int, seed: int) -> float:
    return random.Random(ix * 7919 + iy * 104729 + seed * 31).random()


def rock_shade(face_u: float, face_v: float, face: str, rng_seed: int) -> tuple[int, int, int]:
    """Rocha em pedras arredondadas e irregulares (Worley), periódica ao longo da face para os
    blocos vizinhos emendarem. face_u: ao longo da face (0..16); face_v: altura (0 no topo)."""
    cell_w, cell_h, period = 8.0, 6.0, 2
    gu, gv = face_u / cell_w, face_v / cell_h
    bu, bv = int(gu // 1), int(gv // 1)
    f1 = f2 = 9.0
    nearest = (0, 0)
    vector = (0.0, 0.0)
    for dv in (-1, 0, 1):
        for du in (-1, 0, 1):
            cu, cv = bu + du, bv + dv
            key = (cu % period, cv)
            pu = cu + 0.2 + 0.6 * _hash(key[0], key[1], rng_seed)
            pv = cv + 0.2 + 0.6 * _hash(key[0], key[1], rng_seed + 1)
            d = ((pu - gu) ** 2 + ((pv - gv) * 1.2) ** 2) ** 0.5
            if d < f1:
                f2, f1 = f1, d
                nearest = key
                vector = (pu - gu, pv - gv)
            elif d < f2:
                f2 = d
    if f2 - f1 < 0.12:
        return style.ROCK[0]  # fenda entre pedras
    base = 2 if face == "left" else 1  # luz da esquerda: face esquerda mais clara
    tone = base + (1 if _hash(*nearest, rng_seed + 5) > 0.7 else 0)
    if vector[1] > 0.22:
        tone += 1  # parte de cima da pedra pega luz
    elif vector[1] < -0.25:
        tone -= 1  # parte de baixo em sombra
    if face == "left" and vector[0] > 0.3:
        tone += 1 if tone < 3 else 0
    return style.ROCK[max(0, min(4, tone))]


def block_tile(kind: str, seed: int) -> Image.Image:
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    if kind == "block":
        h_left, h_top, h_right, h_bottom = 16, 16, 16, 16
    elif kind == "ramp_low":
        h_left, h_top, h_right, h_bottom = 0, 0, 8, 8
    else:
        h_left, h_top, h_right, h_bottom = 8, 8, 16, 16
    base = {"left": (0, 24), "top": (16, 16), "right": (32, 24), "bottom": (16, 32)}
    top = {"left": (0, 24 - h_left), "top": (16, 16 - h_top), "right": (32, 24 - h_right), "bottom": (16, 32 - h_bottom)}
    left_face = [top["left"], top["bottom"], base["bottom"], base["left"]]
    right_face = [top["bottom"], top["right"], base["right"], base["bottom"]]
    top_face = [top["left"], top["top"], top["right"], top["bottom"]]
    marker = style.MARK_TOP if kind == "block" else style.MARK_RAMP
    rng = random.Random(seed)
    fringe = [rng.randint(1, 3) for _ in range(40)]
    for y in range(32):
        for x in range(32):
            px, py = x + 0.5, y + 0.5
            if inside(top_face, px, py):
                img.putpixel((x, y), style.rgba(marker))
            elif inside(left_face, px, py):
                edge_y = top["left"][1] + (top["bottom"][1] - top["left"][1]) * (px / 16)
                v = py - edge_y
                if kind == "block" and v < fringe[x]:
                    color = style.GRASS[2] if v < fringe[x] - 1 else style.GRASS[1]
                else:
                    color = rock_shade(px, v, "left", seed)
                    if py > 31 - 1:
                        color = style.ROCK[0]
                img.putpixel((x, y), style.rgba(color))
            elif inside(right_face, px, py):
                edge_y = top["bottom"][1] + (top["right"][1] - top["bottom"][1]) * ((px - 16) / 16)
                v = py - edge_y
                if kind == "block" and v < fringe[x]:
                    color = style.GRASS[1] if v < fringe[x] - 1 else style.GRASS[0]
                else:
                    color = rock_shade(px - 16, v, "right", seed + 3)
                img.putpixel((x, y), style.rgba(color))
    return img


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGBA", (32 * 3, 32), (0, 0, 0, 0))
    for index, kind in enumerate(["block", "ramp_low", "ramp_high"]):
        sheet.paste(block_tile(kind, 101 + index), (index * 32, 0))
    sheet.save(OUT / "blocks.png")
    print("blocos gerados em", OUT)


if __name__ == "__main__":
    main()
