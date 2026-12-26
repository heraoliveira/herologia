#!/usr/bin/env python3
"""Recursos coletáveis, monte de itens no chão e ícones de itens (ADR 0014, docs/ARTE.md).

Saída:
- assets/generated/resources/<nome>.png (+ _shadow.png e .json): quadro 0 disponível, quadro 1 coletado;
- assets/generated/items/ground_pile.png (+ _shadow.png e .json);
- assets/generated/items/icons/<item>.png (16 × 16).
Uso: python tools/art/gen_props.py
"""
from __future__ import annotations

import json
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import style  # noqa: E402
import vegetation  # noqa: E402

ROOT = Path(__file__).resolve().parents[2] / "assets" / "generated"
LIGHT2 = np.array([-0.6, -0.65, 0.47])
LIGHT2 = LIGHT2 / np.linalg.norm(LIGHT2)
GOLD = [(96, 62, 26), (150, 104, 38), (206, 160, 60), (246, 214, 120)]
GEM = [(28, 52, 86), (40, 96, 140), (78, 156, 196), (170, 226, 240)]
LEATHER = [(56, 34, 26), (90, 56, 38), (128, 84, 54), (166, 116, 76)]
FIBER = [(70, 80, 34), (112, 122, 48), (160, 164, 72), (206, 202, 116)]
BERRY = [(74, 16, 40), (132, 28, 52), (196, 52, 70), (244, 120, 120)]
MINT = [(22, 70, 58), (38, 114, 84), (72, 160, 104), (150, 214, 150)]
LINEN = [(120, 100, 84), (176, 156, 132), (220, 206, 180), (246, 240, 224)]
HIDE = [(60, 34, 30), (104, 62, 44), (146, 96, 62), (190, 140, 96)]
TUFT = [(40, 46, 86), (70, 84, 150), (120, 140, 210), (196, 214, 250)]


def blank(width: int, height: int) -> np.ndarray:
    return np.zeros((height, width, 4), dtype=np.uint8)


def ellipsoid(image: np.ndarray, mask: np.ndarray, center: tuple[float, float], radii: tuple[float, float],
              palette: list, seed: int, flat_bottom: bool = True) -> None:
    """Volume arredondado iluminado do alto à esquerda, quantizado na paleta, com grão leve."""
    height, width = mask.shape
    cx, cy = center
    rx, ry = radii
    rng = random.Random(seed)
    for y in range(height):
        for x in range(width):
            dx = (x + 0.5 - cx) / rx
            dy = (y + 0.5 - cy) / ry
            d2 = dx * dx + dy * dy
            if d2 > 1.0 or (flat_bottom and dy > 0.75):
                continue
            nz = math.sqrt(max(1.0 - d2, 0.0))
            light = float(np.dot(np.array([dx, dy, nz]), LIGHT2))
            value = 0.5 + 0.55 * light + (rng.random() - 0.5) * 0.12
            index = max(0, min(len(palette) - 1, int(value * len(palette))))
            image[y, x] = style.rgba(palette[index])
            mask[y, x] = True


def stick(image: np.ndarray, mask: np.ndarray, start: tuple[float, float], end: tuple[float, float],
          palette: list, thickness: float = 1.2) -> None:
    """Galho: segmento grosso com lado de cima mais claro."""
    height, width = mask.shape
    (x0, y0), (x1, y1) = start, end
    length = math.hypot(x1 - x0, y1 - y0)
    for y in range(height):
        for x in range(width):
            px, py = x + 0.5, y + 0.5
            t = max(0.0, min(1.0, ((px - x0) * (x1 - x0) + (py - y0) * (y1 - y0)) / (length * length)))
            qx, qy = x0 + t * (x1 - x0), y0 + t * (y1 - y0)
            dist = math.hypot(px - qx, py - qy)
            if dist <= thickness:
                side = (py - qy) / max(thickness, 0.01)
                index = 3 if side < -0.3 else (2 if side < 0.4 else 1)
                image[y, x] = style.rgba(palette[min(index, len(palette) - 1)])
                mask[y, x] = True


def finish(image: np.ndarray, mask: np.ndarray, outline_color: tuple, anchor: tuple[int, int], shadow: bool = True):
    vegetation.outline_mask(image, mask, outline_color)
    if not shadow:
        return image, blank(image.shape[1], image.shape[0])
    height, width = mask.shape
    return image, vegetation.ground_shadow(mask, anchor, width, height, squash=0.45, offset=(3, -1))


def save_sheet(folder: Path, name: str, frames: list, anchor: tuple[int, int]) -> None:
    folder.mkdir(parents=True, exist_ok=True)
    height, width = frames[0][0].shape[:2]
    sheet = Image.new("RGBA", (width * len(frames), height))
    shadows = Image.new("RGBA", (width * len(frames), height))
    for index, (image, shadow) in enumerate(frames):
        sheet.paste(Image.fromarray(image, "RGBA"), (index * width, 0))
        shadows.paste(Image.fromarray(shadow, "RGBA"), (index * width, 0))
    sheet.save(folder / f"{name}.png")
    shadows.save(folder / f"{name}_shadow.png")
    meta = {"frame_size": [width, height], "frames": len(frames), "anchor": list(anchor)}
    (folder / f"{name}.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")


def stone_node(full: bool):
    width, height = 32, 28
    image, mask = blank(width, height), np.zeros((height, width), dtype=bool)
    stones = [((12, 18), (8, 7)), ((21, 19), (7, 6)), ((16, 13), (7, 7))] if full else [((13, 21), (4, 3)), ((19, 22), (3, 2.5))]
    for index, (center, radii) in enumerate(sorted(stones, key=lambda s: s[0][1])):
        ellipsoid(image, mask, center, radii, style.ROCK if index % 2 else style.STONE, 31 + index)
    return finish(image, mask, style.ROCK[0], (16, 24))


def branch_pile(full: bool):
    width, height = 32, 24
    image, mask = blank(width, height), np.zeros((height, width), dtype=bool)
    sticks = [((5, 17), (26, 13)), ((7, 12), (25, 19)), ((9, 19), (22, 9)), ((4, 14), (18, 16))] if full else [((10, 18), (21, 16))]
    for start, end in sticks:
        stick(image, mask, start, end, style.BARK, 1.3)
    if full:
        for x, y in [(24, 11), (8, 10), (21, 8)]:
            ellipsoid(image, mask, (x, y), (2.2, 1.8), style.LEAF[2:], 7 + x, flat_bottom=False)
    return finish(image, mask, style.BARK[0], (16, 20))


def berry_bush(full: bool):
    """Arbusto baixo; cheio, com cachos de frutinhas vermelhas por cima."""
    width, height = 28, 24
    image, mask = blank(width, height), np.zeros((height, width), dtype=bool)
    clumps = [((10, 15), (7, 6)), ((18, 15), (7, 6)), ((14, 10), (7, 6))] if full else [((11, 17), (5.5, 4.5)), ((17, 17), (5, 4))]
    for index, (center, radii) in enumerate(sorted(clumps, key=lambda c: c[0][1])):
        ellipsoid(image, mask, center, radii, style.LEAF, 41 + index)
    if full:
        rng = random.Random(9)
        for _ in range(9):
            x, y = rng.uniform(6, 22), rng.uniform(7, 17)
            if mask[int(y), int(x)]:
                ellipsoid(image, mask, (x, y), (1.6, 1.5), BERRY, int(x * 7 + y), flat_bottom=False)
    return finish(image, mask, style.LEAF[0], (14, 20))


def herb_patch(full: bool):
    """Moita de hortelã: folhas em leque saindo do chão; colhida, só os talos curtos."""
    width, height = 24, 22
    image, mask = blank(width, height), np.zeros((height, width), dtype=bool)
    stems = [(-0.9, 9), (-0.45, 11), (0.0, 12), (0.45, 11), (0.9, 9)] if full else [(-0.6, 4), (0.0, 5), (0.6, 4)]
    base = (12.0, 18.0)
    for angle, length in stems:
        end = (base[0] + math.sin(angle) * length, base[1] - math.cos(angle) * length)
        stick(image, mask, base, end, MINT[:3], 0.8)
        if full:
            ellipsoid(image, mask, end, (2.6, 1.9), MINT, int(angle * 10 + 50), flat_bottom=False)
            mid = ((base[0] + end[0]) / 2, (base[1] + end[1]) / 2)
            ellipsoid(image, mask, mid, (1.9, 1.4), MINT, int(angle * 10 + 60), flat_bottom=False)
    return finish(image, mask, MINT[0], (12, 19))


def ground_pile():
    width, height = 16, 16
    image, mask = blank(width, height), np.zeros((height, width), dtype=bool)
    ellipsoid(image, mask, (8, 10), (6, 5.5), style.CLOTH, 5)
    ellipsoid(image, mask, (8, 4.5), (2.2, 1.6), style.CLOTH, 6, flat_bottom=False)
    for x in range(6, 11):
        image[6, x] = style.rgba(LEATHER[1])
        mask[6, x] = True
    return finish(image, mask, style.CLOTH[0], (8, 14))


def icon(draw) -> Image.Image:
    image, mask = blank(16, 16), np.zeros((16, 16), dtype=bool)
    draw(image, mask)
    vegetation.outline_mask(image, mask, (24, 20, 26))
    return Image.fromarray(image, "RGBA")


ICONS = {
    "stone": lambda i, m: ellipsoid(i, m, (8, 9), (5.5, 4.5), style.STONE, 1),
    "flint": lambda i, m: ellipsoid(i, m, (8, 8.5), (4.2, 5.2), [(30, 30, 40), (52, 54, 70), (86, 90, 110), (140, 146, 168)], 2),
    "wood": lambda i, m: (stick(i, m, (3, 11), (13, 5), style.BARK, 2.6), ellipsoid(i, m, (12.5, 5.5), (2.2, 2.2), style.THATCH[1:], 3, False)),
    "fiber": lambda i, m: [stick(i, m, (4 + k, 13), (7 + 2 * k, 3), FIBER, 0.8) for k in range(4)],
    "stone_pickaxe": lambda i, m: (stick(i, m, (4, 13), (11, 4), style.PLANK, 1.1), ellipsoid(i, m, (10, 4.5), (5, 2.2), style.STONE, 4, False)),
    "leather_cap": lambda i, m: (ellipsoid(i, m, (8, 9), (6, 5), LEATHER, 5), stick(i, m, (2.5, 10), (13.5, 10), LEATHER, 0.9)),
    "berry": lambda i, m: [ellipsoid(i, m, c, (2.6, 2.6), BERRY, k, False) for k, c in enumerate([(6, 10), (10, 9), (8, 6), (11, 12.5)])],
    "mint_leaf": lambda i, m: (stick(i, m, (4, 13), (8, 8), MINT[:3], 0.7), ellipsoid(i, m, (9.5, 6.5), (4.8, 3.2), MINT, 8, False)),
    "bandage": lambda i, m: (ellipsoid(i, m, (7, 9), (5, 4.2), LINEN, 9), ellipsoid(i, m, (11.5, 11.5), (2.4, 2.4), LINEN[1:], 10, False)),
    "binding_cord": lambda i, m: [stick(i, m, (8 + 5 * math.cos(a), 8.5 + 4 * math.sin(a)), (8 + 5 * math.cos(a + 0.75), 8.5 + 4 * math.sin(a + 0.75)), FIBER, 1.0) for a in [k * 0.7 for k in range(9)]] + [stick(i, m, (11, 11), (14, 14), FIBER, 0.8)],
    "wooden_club": lambda i, m: (stick(i, m, (3, 14), (10, 6), style.PLANK, 1.2), ellipsoid(i, m, (11, 4.8), (3.4, 3.2), style.BARK, 11)),
    "hide": lambda i, m: ellipsoid(i, m, (8, 8.5), (6, 4.8), HIDE, 12),
    "strange_tuft": lambda i, m: [ellipsoid(i, m, (5 + 3 * k, 7 + (k % 2) * 2), (2.2, 5.0), TUFT, 13 + k, False) for k in range(3)],
    "travel_charm": lambda i, m: (stick(i, m, (4, 3), (8, 9), GOLD, 0.6), stick(i, m, (12, 3), (8, 9), GOLD, 0.6), ellipsoid(i, m, (8, 11), (3, 3), GEM, 6, False)),
}


def main() -> None:
    save_sheet(ROOT / "resources", "stone_node", [stone_node(True), stone_node(False)], (16, 24))
    save_sheet(ROOT / "resources", "branch_pile", [branch_pile(True), branch_pile(False)], (16, 20))
    save_sheet(ROOT / "resources", "berry_bush", [berry_bush(True), berry_bush(False)], (14, 20))
    save_sheet(ROOT / "resources", "herb_patch", [herb_patch(True), herb_patch(False)], (12, 19))
    save_sheet(ROOT / "items", "ground_pile", [ground_pile()], (8, 14))
    (ROOT / "items" / "icons").mkdir(parents=True, exist_ok=True)
    for name, draw in ICONS.items():
        icon(draw).save(ROOT / "items" / "icons" / f"{name}.png")
    print("recursos, monte e ícones gerados em", ROOT)


if __name__ == "__main__":
    main()
