#!/usr/bin/env python3
"""Árvores, pinheiros e arbustos procedurais (ADR 0014, docs/ARTE.md).

Saída em assets/generated/vegetation/: uma folha por tipo (variações lado a lado) e uma folha de
sombras com o mesmo recorte. A âncora (ponto de chão) fica em (largura/2, altura-4) de cada quadro.
Uso: python tools/art/gen_vegetation.py
"""
from __future__ import annotations

import json
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import style  # noqa: E402
import vegetation  # noqa: E402

OUT = Path(__file__).resolve().parents[2] / "assets" / "generated" / "vegetation"


def deciduous(seed: int, size: float) -> tuple[np.ndarray, np.ndarray]:
    rng = random.Random(seed)
    width, height = 88, 96
    base = (width // 2, height - 4)
    image = np.zeros((height, width, 4), dtype=np.uint8)
    crown_y = int(base[1] - 40 * size)
    vegetation.trunk(image, base, crown_y + 4, 10.0 * size, 6.0, rng)
    crown, mask = vegetation.canopy(width, height, (width / 2 + rng.uniform(-2, 2), crown_y - 6),
                                    (22 * size, 13 * size), int(13 * size) + 4, (9 * size, 13 * size),
                                    style.LEAF, rng)
    image[mask] = crown[mask]
    full = mask | (image[:, :, 3] > 0)
    vegetation.outline_mask(image, full, style.LEAF[0])
    shadow = vegetation.ground_shadow(mask, base, width, height)
    return image, shadow


def pine(seed: int, size: float) -> tuple[np.ndarray, np.ndarray]:
    rng = random.Random(seed)
    width, height = 64, 104
    base = (width // 2, height - 4)
    image = np.zeros((height, width, 4), dtype=np.uint8)
    vegetation.trunk(image, base, base[1] - 22, 6.0 * size, 3.0, rng)
    mask_total = np.zeros((height, width), dtype=bool)
    tiers = 7
    top = int(base[1] - 90 * size)
    bottom = base[1] - 16
    for tier in range(tiers):
        t = tier / (tiers - 1)
        cy = top + 6 + (bottom - top - 6) * (t ** 0.9)
        spread = 3 + 19 * size * t
        layer, mask = vegetation.canopy(width, height, (width / 2 + rng.uniform(-1, 1), cy), (spread, 2.0), 4 + tier,
                                        (4 + 3 * t, 6 + 4 * t), style.PINE, rng, droop=-0.45)
        # Cada camada cobre a de cima: a ponta de baixo dos galhos fica serrilhada.
        ys, xs = np.nonzero(mask)
        for y, x in zip(ys, xs):
            if rng.random() < 0.18 and y + 1 < height and not mask[y + 1, x]:
                image[y + 1, x] = style.rgba(style.PINE[0])
        image[mask] = layer[mask]
        mask_total |= mask
    full = mask_total | (image[:, :, 3] > 0)
    vegetation.outline_mask(image, full, style.PINE[0])
    shadow = vegetation.ground_shadow(mask_total, base, width, height, squash=0.36)
    return image, shadow


def bush(seed: int, flowering: bool) -> tuple[np.ndarray, np.ndarray]:
    rng = random.Random(seed)
    width, height = 32, 28
    base = (width // 2, height - 4)
    image, mask = vegetation.canopy(width, height, (width / 2, height - 12), (7, 3.5), 5, (5, 7), style.LEAF, rng)
    if flowering:
        color = rng.choice(style.FLOWER)
        for _ in range(7):
            ys, xs = np.nonzero(mask)
            i = rng.randrange(len(ys))
            image[ys[i], xs[i]] = style.rgba(color)
    vegetation.outline_mask(image, mask, style.LEAF[0])
    shadow = vegetation.ground_shadow(mask, base, width, height, squash=0.5, offset=(3, -1))
    return image, shadow


def save_sheet(name: str, frames: list[tuple[np.ndarray, np.ndarray]]) -> None:
    height, width = frames[0][0].shape[:2]
    sheet = Image.new("RGBA", (width * len(frames), height))
    shadows = Image.new("RGBA", (width * len(frames), height))
    for index, (image, shadow) in enumerate(frames):
        sheet.paste(Image.fromarray(image, "RGBA"), (index * width, 0))
        shadows.paste(Image.fromarray(shadow, "RGBA"), (index * width, 0))
    sheet.save(OUT / f"{name}.png")
    shadows.save(OUT / f"{name}_shadow.png")
    meta = {"frame_size": [width, height], "frames": len(frames), "anchor": [width // 2, height - 4]}
    (OUT / f"{name}.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    save_sheet("tree_broadleaf", [deciduous(10 + i, s) for i, s in enumerate([1.0, 0.92, 1.08, 0.85])])
    save_sheet("tree_pine", [pine(40 + i, s) for i, s in enumerate([1.0, 0.9, 0.8])])
    save_sheet("bush", [bush(70 + i, i % 2 == 1) for i in range(4)])
    print("vegetação gerada em", OUT)


if __name__ == "__main__":
    main()
