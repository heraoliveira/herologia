#!/usr/bin/env python3
"""Gera a arte PROVISÓRIA do protótipo técnico (F1) em assets/prototype/.

Não é arte final: serve só para validar escala, projeção, ordenação, oclusão e luz.
Reproduzível: mesma semente, mesmas imagens. Uso: python tools/art/gen_prototype_art.py
"""
from __future__ import annotations

import random
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets" / "prototype"
RNG = random.Random(20261201)

GRASS = [(74, 122, 58), (86, 138, 64), (99, 152, 70), (64, 106, 52)]
# Topo do platô um pouco mais claro que o chão, para o nível de cima se destacar.
PLATEAU_GRASS = [(96, 146, 70), (108, 160, 76), (120, 172, 82), (84, 132, 62)]
DIRT = [(132, 98, 66), (146, 110, 74), (118, 86, 58)]
STONE = [(118, 118, 124), (134, 134, 140), (100, 100, 108), (86, 86, 94)]
CLIFF_L = [(112, 86, 60), (98, 74, 52)]
CLIFF_R = [(86, 64, 44), (74, 56, 40)]
OUTLINE = (40, 32, 28)


def in_diamond(x: float, y: float, cx: float, cy: float, hw: float, hh: float) -> bool:
    return abs(x - cx) / hw + abs(y - cy) / hh <= 1.0


def diamond(img: Image.Image, cx: float, cy: float, palette: list, speckle: float = 0.25) -> None:
    for y in range(img.height):
        for x in range(img.width):
            if in_diamond(x + 0.5, y + 0.5, cx, cy, 16, 8):
                color = palette[0]
                if RNG.random() < speckle:
                    color = RNG.choice(palette[1:])
                img.putpixel((x, y), color + (255,))


def ground_tiles() -> None:
    sheet = Image.new("RGBA", (32 * 4, 16), (0, 0, 0, 0))
    for index, (palette, speckle) in enumerate([(GRASS, 0.22), (GRASS, 0.35), (DIRT, 0.3), (STONE, 0.35)]):
        tile = Image.new("RGBA", (32, 16), (0, 0, 0, 0))
        diamond(tile, 16, 8, palette, speckle)
        if index == 1:  # flores
            for _ in range(3):
                x, y = RNG.randint(9, 22), RNG.randint(5, 10)
                if in_diamond(x + 0.5, y + 0.5, 16, 8, 16, 8):
                    tile.putpixel((x, y), (232, 214, 120, 255))
        if index == 3:  # rachaduras
            for x, y in [(12, 7), (13, 8), (14, 8), (19, 6), (20, 7)]:
                tile.putpixel((x, y), STONE[3] + (255,))
        sheet.paste(tile, (index * 32, 0))
    sheet.save(OUT / "ground_tiles.png")


def block_tile(kind: str) -> Image.Image:
    """Bloco de 32 x 32: topo (losango de 32 x 16) e faces laterais de 16 px.

    kind: 'block' (plano), 'ramp_low' (sobe de 0 a 8) ou 'ramp_high' (sobe de 8 a 16).
    O centro do topo do bloco plano fica em (16, 8).
    """
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    # Altura de cada canto do topo, em pixels acima do chão do bloco (base em y = 24 no centro).
    if kind == "block":
        h_left, h_top, h_right, h_bottom = 16, 16, 16, 16
    elif kind == "ramp_low":
        h_left, h_top, h_right, h_bottom = 0, 0, 8, 8
    else:
        h_left, h_top, h_right, h_bottom = 8, 8, 16, 16
    base = {"left": (0, 24), "top": (16, 16), "right": (32, 24), "bottom": (16, 32)}
    corners = {
        "left": (0, 24 - h_left),
        "top": (16, 16 - h_top),
        "right": (32, 24 - h_right),
        "bottom": (16, 32 - h_bottom),
    }

    def inside(poly, x, y):
        # ponto em polígono convexo (ordem horária)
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

    left_face = [corners["left"], corners["bottom"], base["bottom"], base["left"]]
    right_face = [corners["bottom"], corners["right"], base["right"], base["bottom"]]
    top_face = [corners["left"], corners["top"], corners["right"], corners["bottom"]]
    for y in range(32):
        for x in range(32):
            px, py = x + 0.5, y + 0.5
            if inside(top_face, px, py):
                top_palette = PLATEAU_GRASS if kind == "block" else DIRT
                color = top_palette[0] if RNG.random() > 0.22 else RNG.choice(top_palette[1:])
                img.putpixel((x, y), color + (255,))
            elif inside(left_face, px, py):
                color = CLIFF_L[0] if (y + x // 3) % 5 else CLIFF_L[1]
                img.putpixel((x, y), color + (255,))
            elif inside(right_face, px, py):
                color = CLIFF_R[0] if (y + x // 3) % 5 else CLIFF_R[1]
                img.putpixel((x, y), color + (255,))
    return img


def block_tiles() -> None:
    sheet = Image.new("RGBA", (32 * 3, 32), (0, 0, 0, 0))
    for index, kind in enumerate(["block", "ramp_low", "ramp_high"]):
        sheet.paste(block_tile(kind), (index * 32, 0))
    sheet.save(OUT / "block_tiles.png")


def tree() -> None:
    img = Image.new("RGBA", (32, 48), (0, 0, 0, 0))
    leaves = [(52, 102, 48), (64, 120, 56), (80, 140, 64), (40, 82, 40)]
    trunk = [(98, 70, 46), (78, 56, 38)]
    for y in range(34, 46):
        for x in range(14, 18):
            img.putpixel((x, y), (trunk[0] if x < 16 else trunk[1]) + (255,))
    cx, cy, rx, ry = 16, 20, 13, 15
    for y in range(48):
        for x in range(32):
            d = ((x + 0.5 - cx) / rx) ** 2 + ((y + 0.5 - cy) / ry) ** 2
            if d <= 1.0:
                if d > 0.82:
                    color = leaves[3]
                elif (x - cx) + (y - cy) < -8:
                    color = leaves[2]
                elif (x - cx) + (y - cy) > 6:
                    color = leaves[0]
                else:
                    color = leaves[1] if RNG.random() > 0.15 else leaves[0]
                img.putpixel((x, y), color + (255,))
    img.save(OUT / "tree.png")


def lamp() -> None:
    img = Image.new("RGBA", (12, 40), (0, 0, 0, 0))
    for y in range(10, 40):
        img.putpixel((5, y), (60, 56, 60, 255))
        img.putpixel((6, y), (44, 40, 44, 255))
    for y in range(2, 10):
        for x in range(2, 10):
            edge = x in (2, 9) or y in (2, 9)
            img.putpixel((x, y), (50, 46, 50, 255) if edge else (255, 214, 120, 255))
    img.save(OUT / "lamp.png")


# Direções na ordem: L, SE, S, SO, O, NO, N, NE (sentido horário a partir do leste da tela).
DIRS = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]


def character_sheet() -> None:
    fw, fh = 16, 28
    sheet = Image.new("RGBA", (fw * 4, fh * 8), (0, 0, 0, 0))
    skin, hair, tunic, tunic_dark, pants, boots = (224, 182, 140), (70, 46, 32), (52, 98, 150), (40, 76, 120), (78, 66, 58), (48, 40, 36)
    for d, (dx, dy) in enumerate(DIRS):
        for f in range(4):
            img = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
            step = [0, 1, 0, -1][f]
            bob = 1 if f in (1, 3) else 0
            # pernas
            for leg, offset in ((5, step), (9, -step)):
                for y in range(20, 27):
                    yy = y + (offset if y > 23 else 0)
                    if 0 <= yy < fh:
                        img.putpixel((leg, min(yy, 27)), pants + (255,))
                        img.putpixel((leg + 1, min(yy, 27)), pants + (255,))
                img.putpixel((leg, 27), boots + (255,))
                img.putpixel((leg + 1, 27), boots + (255,))
            # tronco
            for y in range(12 - bob, 21 - bob):
                for x in range(4, 12):
                    img.putpixel((x, y), (tunic if x < 9 else tunic_dark) + (255,))
            # braços
            arm_shift = step if dy >= 0 else -step
            for y in range(13 - bob, 19 - bob):
                img.putpixel((3, y + (arm_shift if y > 16 - bob else 0)), tunic_dark + (255,))
                img.putpixel((12, y - (arm_shift if y > 16 - bob else 0)), tunic_dark + (255,))
            # cabeça
            top = 3 - bob
            for y in range(top, top + 9):
                for x in range(4, 12):
                    corner = (x in (4, 11)) and (y in (top, top + 8))
                    if not corner:
                        img.putpixel((x, y), skin + (255,))
            # cabelo: cobre mais a cabeça quando de costas
            hair_rows = 3 if dy > 0 else (8 if dy < 0 else 4)
            for y in range(top, top + hair_rows):
                for x in range(4, 12):
                    img.putpixel((x, y), hair + (255,))
            if dy >= 0 or dx != 0:
                # olhos voltados para a direção
                eye_y = top + 5
                if dx == 0:
                    eyes = [6, 9]
                elif dx > 0:
                    eyes = [9, 11] if dy >= 0 else [11]
                else:
                    eyes = [4, 6] if dy >= 0 else [4]
                if dy < 0:
                    eye_y = top + 4
                for ex in eyes:
                    img.putpixel((ex, eye_y), (30, 24, 24, 255))
            # contorno
            outlined = img.copy()
            for y in range(fh):
                for x in range(fw):
                    if img.getpixel((x, y))[3] == 0:
                        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                            if 0 <= nx < fw and 0 <= ny < fh and img.getpixel((nx, ny))[3] > 0:
                                outlined.putpixel((x, y), OUTLINE + (255,))
                                break
            sheet.paste(outlined, (f * fw, d * fh))
    sheet.save(OUT / "character.png")


def creature_sheet() -> None:
    fw, fh = 16, 14
    sheet = Image.new("RGBA", (fw * 4, fh * 8), (0, 0, 0, 0))
    fur, fur_dark, belly = (214, 120, 52), (172, 88, 36), (240, 220, 190)
    for d, (dx, dy) in enumerate(DIRS):
        for f in range(4):
            img = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
            bob = 1 if f in (1, 3) else 0
            # corpo
            for y in range(6 - bob, 11 - bob):
                for x in range(3, 13):
                    img.putpixel((x, y), (fur if y < 9 - bob else fur_dark) + (255,))
            # patas
            for i, x in enumerate((4, 6, 9, 11)):
                lift = 1 if (f % 2 == 1 and i % 2 == 0) else 0
                img.putpixel((x, 11 - lift), fur_dark + (255,))
                img.putpixel((x, 12 - lift), fur_dark + (255,))
            # cabeça na direção do movimento
            hx = 8 + dx * 4
            hy = 5 - bob + (1 if dy > 0 else 0) - (1 if dy < 0 else 0)
            for y in range(hy - 2, hy + 2):
                for x in range(hx - 2, hx + 2):
                    if 0 <= x < fw and 0 <= y < fh:
                        img.putpixel((x, y), fur + (255,))
            for ex in (hx - 2, hx + 1):
                if 0 <= ex < fw and hy - 3 >= 0:
                    img.putpixel((ex, hy - 3), fur_dark + (255,))
            if dy >= 0 and 0 <= hx < fw:
                img.putpixel((hx, hy), belly + (255,))
                if 0 <= hx - 1 < fw:
                    img.putpixel((hx - 1, hy - 1), (30, 24, 24, 255))
            # cauda do lado oposto
            tx = 8 - dx * 6
            for y in range(4 - bob, 7 - bob):
                if 0 <= tx < fw:
                    img.putpixel((tx, y), fur_dark + (255,))
            sheet.paste(img, (f * fw, d * fh))
    sheet.save(OUT / "creature.png")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    ground_tiles()
    block_tiles()
    tree()
    lamp()
    character_sheet()
    creature_sheet()
    print("arte provisória gerada em", OUT)


if __name__ == "__main__":
    main()
