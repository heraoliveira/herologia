"""Geração procedural de vegetação: copas em aglomerados com volume, troncos e sombras."""
from __future__ import annotations

import math
import random

import numpy as np

import style


def _ramp_index(value: float, levels: int) -> int:
    return max(0, min(levels - 1, int(round(value))))


def canopy(width: int, height: int, center: tuple[float, float], radii: tuple[float, float],
           clump_count: int, clump_radius: tuple[float, float], palette: list, rng: random.Random,
           droop: float = 0.0) -> tuple[np.ndarray, np.ndarray]:
    """Copa feita de aglomerados esféricos. Devolve (rgba, máscara)."""
    image = np.zeros((height, width, 4), dtype=np.uint8)
    owner = np.full((height, width), -1, dtype=int)
    noise = style.value_noise(width, height, 3.0, rng.randint(0, 10_000), octaves=2)
    clumps = []
    for index in range(clump_count):
        angle = rng.random() * math.tau
        distance = math.sqrt(rng.random())
        cx = center[0] + math.cos(angle) * radii[0] * distance
        cy = center[1] + math.sin(angle) * radii[1] * distance
        radius = rng.uniform(*clump_radius) * (1.0 - 0.25 * distance)
        clumps.append((cy + radius * 0.3, cx, cy, radius))
    # Um aglomerado central maior garante a massa da copa.
    clumps.append((center[1], center[0], center[1] - 2, max(clump_radius) * 1.15))
    clumps.sort()
    levels = len(palette)
    ys, xs = np.mgrid[0:height, 0:width]
    for index, (_, cx, cy, radius) in enumerate(clumps):
        dx = (xs + 0.5 - cx) / radius
        dy = (ys + 0.5 - cy) / (radius * (1.0 + droop))
        d2 = dx * dx + dy * dy
        inside = d2 <= 1.0
        nz = np.sqrt(np.clip(1.0 - d2, 0.0, 1.0))
        light = -0.55 * dx - 0.62 * dy + 0.56 * nz
        light = light + (noise - 0.5) * 0.55
        tone = 1.2 + light * (levels - 1.4)
        # Borda inferior do aglomerado mais escura (oclusão), borda superior com brilho.
        tone = np.where(d2 > 0.78, np.where(dy > 0, tone - 1.4, tone + 0.3), tone)
        for y, x in zip(*np.nonzero(inside)):
            image[y, x] = style.rgba(palette[_ramp_index(tone[y, x], levels)])
            owner[y, x] = index
    # Linha de separação entre aglomerados: pixel de um aglomerado logo acima de outro da frente.
    for y in range(1, height):
        for x in range(width):
            if owner[y, x] >= 0 and owner[y - 1, x] >= 0 and owner[y - 1, x] < owner[y, x] and rng.random() < 0.85:
                image[y - 1, x] = style.rgba(palette[1])
    mask = owner >= 0
    return image, mask


def trunk(image: np.ndarray, base: tuple[int, int], top_y: int, width_base: float, width_top: float,
          rng: random.Random) -> None:
    """Tronco afunilado com raízes e casca em estrias verticais."""
    bx, by = base
    for y in range(top_y, by + 1):
        t = (y - top_y) / max(1, by - top_y)
        half = (width_top + (width_base - width_top) * t ** 2) / 2.0
        if t > 0.82:
            half += (t - 0.82) * 14  # raízes se abrindo
        left = int(round(bx - half))
        right = int(round(bx + half))
        for x in range(left, right + 1):
            if not (0 <= x < image.shape[1] and 0 <= y < image.shape[0]):
                continue
            rel = (x - left) / max(1, right - left)
            tone = 3 if rel < 0.3 else (2 if rel < 0.65 else 1)
            if (x * 7 + y // 3 * 3) % 5 == 0:
                tone -= 1
            if x in (left, right):
                tone = 0
            image[y, x] = style.rgba(style.BARK[max(0, min(4, tone))])


def outline_mask(image: np.ndarray, mask: np.ndarray, color: tuple[int, int, int]) -> None:
    height, width = mask.shape
    border = np.zeros_like(mask)
    border[1:, :] |= mask[:-1, :]
    border[:-1, :] |= mask[1:, :]
    border[:, 1:] |= mask[:, :-1]
    border[:, :-1] |= mask[:, 1:]
    edge = border & ~mask & (image[:, :, 3] == 0)
    image[edge] = style.rgba(color)


def ground_shadow(mask: np.ndarray, anchor: tuple[int, int], width: int, height: int,
                  squash: float = 0.42, offset: tuple[int, int] = (8, -1), alpha: int = 100) -> np.ndarray:
    """Sombra no chão: a silhueta achatada (como vista deitada no chão), deslocada para baixo e à
    direita a partir do pé, com borda em degrau de meio-tom."""
    shadow = np.zeros((height, width, 4), dtype=np.uint8)
    ax, ay = anchor
    ys, xs = np.nonzero(mask)
    if len(ys) == 0:
        return shadow
    cy = (ys.min() + ys.max()) / 2.0
    cx = xs.mean()
    solid = np.zeros((height, width), dtype=bool)
    for y, x in zip(ys, xs):
        sy = int(round(ay + offset[1] + (y - cy) * squash))
        sx = int(round(ax + offset[0] + (x - cx)))
        if 0 <= sy < height and 0 <= sx < width:
            solid[sy, sx] = True
    # Fecha buracos do achatamento.
    grown = solid.copy()
    grown[1:, :] |= solid[:-1, :]
    solid = grown
    shadow[solid] = (16, 32, 44, alpha)
    ring = np.zeros_like(solid)
    ring[1:, :] |= solid[:-1, :]
    ring[:-1, :] |= solid[1:, :]
    ring[:, 1:] |= solid[:, :-1]
    ring[:, :-1] |= solid[:, 1:]
    ring &= ~solid
    shadow[ring] = (16, 32, 44, alpha // 2)
    return shadow
