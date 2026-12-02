#!/usr/bin/env python3
"""Gera a arte PROVISÓRIA do protótipo técnico (F1) em assets/prototype/.

Não é arte final. Restam só o personagem, a criatura e o poste; o terreno, a vegetação e as
construções já vêm dos geradores procedurais (ADR 0014).
Reproduzível: mesma semente, mesmas imagens. Uso: python tools/art/gen_prototype_art.py
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets" / "prototype"

OUTLINE = (40, 32, 28)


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
    lamp()
    character_sheet()
    creature_sheet()
    print("arte provisória gerada em", OUT)


if __name__ == "__main__":
    main()
