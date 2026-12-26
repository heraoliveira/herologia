#!/usr/bin/env python3
"""Personagem e criatura companheira, gerados por código (ADR 0014, docs/ARTE.md).

Cada ator é montado com esferas em 3D (cabeça, tronco, membros em cadeia), girado para cada uma das
8 direções e projetado na câmera do jogo (vista de cima a ~27°, como a projeção 2:1). A luz vem do
alto à esquerda, a cor é quantizada na paleta de cada material, e as bordas entre partes e o
contorno usam o tom mais escuro do material. A caminhada tem 4 quadros (o 0 é o parado).

A aparência do personagem é um conjunto de camadas (pele, cabelo, roupa, calça, botas, bolsa),
para a criação de personagem futura gerar variações sem mudar o código.

Saída: assets/generated/characters/<nome>.png e .json (quadro, âncora no chão, direções, quadros).
Uso: python tools/art/gen_characters.py
"""
from __future__ import annotations

import json
import math
from dataclasses import dataclass, field
from pathlib import Path

import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets" / "generated" / "characters"

# Câmera: elevação de ~27° (projeção 2:1). Base ortonormal: u = direita da tela, v = cima da tela,
# c = do objeto para a câmera (para o sul e para cima).
ELEVATION = math.atan(0.5)
U = np.array([1.0, 0.0, 0.0])
C = np.array([0.0, -math.cos(ELEVATION), math.sin(ELEVATION)])
V = np.array([0.0, math.sin(ELEVATION), math.cos(ELEVATION)])
LIGHT = np.array([-0.55, 0.0, 0.0]) + 0.62 * V + 0.55 * C
LIGHT = LIGHT / np.linalg.norm(LIGHT)

# Direções na ordem do jogo (Direction8): L, SE, S, SO, O, NO, N, NE, em ângulos de tela.
SCREEN_DIRECTIONS = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]
WALK_FRAMES = 4

Palette = list[tuple[int, int, int]]


@dataclass
class Appearance:
    """Camadas da aparência do personagem. Paletas do escuro para o claro, com o matiz puxando
    para o azul nas sombras e para o amarelo nas luzes (ARTE.md, seção 2)."""
    skin: Palette = field(default_factory=lambda: [(96, 48, 46), (156, 88, 70), (212, 140, 104), (244, 190, 150)])
    hair: Palette = field(default_factory=lambda: [(34, 22, 30), (70, 40, 36), (108, 64, 42), (150, 98, 56)])
    tunic: Palette = field(default_factory=lambda: [(22, 46, 50), (36, 82, 64), (62, 122, 70), (110, 162, 86)])
    trim: Palette = field(default_factory=lambda: [(70, 26, 34), (124, 44, 46), (178, 74, 60), (220, 120, 84)])
    pants: Palette = field(default_factory=lambda: [(30, 30, 46), (52, 50, 70), (80, 74, 92), (112, 104, 116)])
    boots: Palette = field(default_factory=lambda: [(32, 22, 26), (60, 40, 34), (90, 60, 44), (122, 86, 58)])
    leather: Palette = field(default_factory=lambda: [(48, 30, 26), (86, 54, 38), (126, 84, 54), (166, 118, 76)])
    eyes: tuple[int, int, int] = (26, 22, 34)


FUR = [(76, 30, 26), (146, 62, 34), (206, 110, 52), (240, 164, 84)]
CREAM = [(118, 92, 82), (184, 160, 136), (226, 210, 184), (250, 242, 222)]
DARK_FUR = [(30, 20, 26), (56, 34, 34), (86, 52, 42), (118, 76, 56)]


@dataclass
class Sphere:
    center: np.ndarray
    radius: float
    palette: Palette


def facing_vector(screen_dx: float, screen_dy: float) -> np.ndarray:
    """Direção no chão cuja projeção aponta para (dx, dy) na tela (y da tela para baixo)."""
    forward = np.array([screen_dx, -screen_dy / math.sin(ELEVATION), 0.0])
    return forward / np.linalg.norm(forward)


def local_to_world(forward: np.ndarray, local: tuple[float, float, float]) -> np.ndarray:
    """Converte (direita, frente, altura) do ator para o mundo."""
    right = np.array([forward[1], -forward[0], 0.0])
    return right * local[0] + forward * local[1] + np.array([0.0, 0.0, local[2]])


def chain(start: np.ndarray, end: np.ndarray, r0: float, r1: float, palette: Palette, steps: int = 6) -> list[Sphere]:
    """Membro como cadeia de esferas de raio variável."""
    return [Sphere(start + (end - start) * t, r0 + (r1 - r0) * t, palette)
            for t in np.linspace(0.0, 1.0, steps)]


def render(spheres: list[Sphere], width: int, height: int, anchor: tuple[float, float], eyes: list[tuple[np.ndarray, tuple]] | None = None):
    """Rasteriza as esferas com z-buffer; devolve a imagem RGBA."""
    ys, xs = np.mgrid[0:height, 0:width]
    px = xs + 0.5 - anchor[0]
    py = ys + 0.5 - anchor[1]
    depth = np.full((height, width), -np.inf)
    color = np.zeros((height, width, 3), dtype=np.uint8)
    material = np.full((height, width), -1, dtype=np.int32)
    palettes: list[Palette] = []
    for sphere in spheres:
        if sphere.palette not in palettes:
            palettes.append(sphere.palette)
        index = palettes.index(sphere.palette)
        cx = float(np.dot(sphere.center, U))
        cy = -float(np.dot(sphere.center, V))
        dx = px - cx
        dy_up = -(py - cy)
        d2 = dx * dx + dy_up * dy_up
        inside = d2 <= sphere.radius ** 2
        if not inside.any():
            continue
        h = np.sqrt(np.maximum(sphere.radius ** 2 - d2, 0.0))
        z = float(np.dot(sphere.center, C)) + h
        closer = inside & (z > depth)
        if not closer.any():
            continue
        normal = (dx[..., None] * U + dy_up[..., None] * V + h[..., None] * C) / sphere.radius
        light = normal @ LIGHT
        value = 0.42 + 0.62 * light
        tone = np.clip((value * len(sphere.palette)).astype(int), 0, len(sphere.palette) - 1)
        lut = np.array(sphere.palette, dtype=np.uint8)
        color[closer] = lut[tone[closer]]
        depth[closer] = z[closer]
        material[closer] = index
    for position, eye_color in eyes or []:
        sx = int(math.floor(float(np.dot(position, U)) + anchor[0]))
        sy = int(math.floor(-float(np.dot(position, V)) + anchor[1]))
        if 0 <= sx < width and 0 <= sy < height and depth[sy, sx] <= float(np.dot(position, C)) + 0.9:
            color[sy, sx] = eye_color
    image = np.zeros((height, width, 4), dtype=np.uint8)
    filled = material >= 0
    image[filled, :3] = color[filled]
    image[filled, 3] = 255
    # Bordas internas: onde uma parte passa na frente de outra (salto de profundidade), o pixel de
    # trás ganha o tom escuro do próprio material. Dá leitura aos braços na frente do tronco.
    darkest = [tuple(p[0]) for p in palettes]
    for (oy, ox) in ((0, 1), (1, 0), (0, -1), (-1, 0)):
        shifted_depth = np.roll(np.roll(depth, oy, axis=0), ox, axis=1)
        shifted_material = np.roll(np.roll(material, oy, axis=0), ox, axis=1)
        edge = filled & (shifted_material >= 0) & (shifted_material != material) & (shifted_depth > depth + 1.6)
        for index, tone in enumerate(darkest):
            image[edge & (material == index), :3] = tone
    # Contorno externo de 1 px no tom mais escuro do material vizinho.
    outline = np.zeros_like(image)
    for (oy, ox) in ((0, 1), (1, 0), (0, -1), (-1, 0)):
        neighbor = np.roll(np.roll(material, oy, axis=0), ox, axis=1)
        border = (~filled) & (neighbor >= 0) & (outline[..., 3] == 0)
        for index, tone in enumerate(darkest):
            mask = border & (neighbor == index)
            outline[mask, :3] = tuple(max(0, int(c * 0.7)) for c in tone)
            outline[mask, 3] = 255
    return np.where(outline[..., 3:4] > 0, outline, image)


def player_parts(forward: np.ndarray, phase: float, look: Appearance):
    swing = math.sin(phase) * 2.2
    bob = abs(math.sin(phase)) * 0.6
    w = lambda local: local_to_world(forward, local)  # noqa: E731
    parts: list[Sphere] = []
    # Pernas e botas (balançam para a frente e para trás).
    for side, sign in ((-1.7, 1.0), (1.7, -1.0)):
        hip = w((side, 0.0, 10.0 + bob))
        foot = w((side, sign * swing, 2.2))
        parts += chain(hip, foot, 1.9, 1.6, look.pants, 6)
        parts.append(Sphere(foot + w((0.0, 0.7, -0.4)), 1.9, look.boots))
    # Tronco (túnica), cinto e barra.
    for z, r in ((12.0, 3.9), (14.6, 4.1), (17.0, 3.7)):
        parts.append(Sphere(w((0.0, 0.0, z + bob)), r, look.tunic))
    parts.append(Sphere(w((0.0, 0.25, 11.3 + bob)), 3.85, look.leather))
    # Bolsa de lado, com alça (personalidade).
    parts.append(Sphere(w((-3.6, -0.6, 11.6 + bob)), 1.8, look.leather))
    # Braços (balançam ao contrário das pernas) e mãos.
    for side, sign in ((-4.4, -1.0), (4.4, 1.0)):
        shoulder = w((side, 0.0, 17.6 + bob))
        hand = w((side * 1.08, sign * swing * 0.8, 11.0 + bob))
        parts += chain(shoulder, hand, 1.5, 1.25, look.tunic, 5)
        parts.append(Sphere(hand, 1.3, look.skin))
    # Gola (acento de cor), cabeça e cabelo (calota atrás e em cima).
    parts.append(Sphere(w((0.0, 0.3, 19.2 + bob)), 2.7, look.trim))
    head = w((0.0, 0.2, 23.6 + bob))
    parts.append(Sphere(head, 4.3, look.skin))
    parts.append(Sphere(head + w((0.0, -0.9, 1.1)), 4.45, look.hair))
    parts.append(Sphere(head + w((0.0, -1.8, -1.6)), 3.6, look.hair))
    eyes = [(head + w((sx, 3.9, -0.3)), look.eyes) for sx in (-1.5, 1.5)]
    return parts, eyes


def creature_parts(forward: np.ndarray, phase: float):
    step = math.sin(phase) * 1.4
    bob = abs(math.sin(phase)) * 0.4
    w = lambda local: local_to_world(forward, local)  # noqa: E731
    parts: list[Sphere] = []
    for side, front, sign in ((-1.6, 2.2, 1.0), (1.6, 2.2, -1.0), (-1.6, -2.4, -1.0), (1.6, -2.4, 1.0)):
        top = w((side, front, 4.0 + bob))
        paw = w((side, front + sign * step, 0.9))
        parts += chain(top, paw, 1.2, 1.0, FUR, 4)
        parts.append(Sphere(paw, 1.1, DARK_FUR))
    for front, r in ((-2.4, 3.0), (0.0, 3.3), (2.2, 3.0)):
        parts.append(Sphere(w((0.0, front, 5.6 + bob)), r, FUR))
    parts.append(Sphere(w((0.0, 1.4, 4.4 + bob)), 2.4, CREAM))
    # Cauda em arco, com ponta clara.
    tail = [w((0.0, -4.4 - 1.2 * t, 6.0 + 3.0 * math.sin(t * 1.4) + bob)) for t in np.linspace(0.0, 2.0, 6)]
    for index, point in enumerate(tail):
        parts.append(Sphere(point, 1.9 - 0.15 * index, CREAM if index >= 4 else FUR))
    head = w((0.0, 4.4, 8.4 + bob))
    parts.append(Sphere(head, 2.9, FUR))
    parts.append(Sphere(head + w((0.0, 2.2, -0.9)), 1.4, CREAM))
    parts.append(Sphere(head + w((0.0, 3.4, -0.7)), 0.7, DARK_FUR))
    for side in (-1.6, 1.6):
        parts += chain(head + w((side, -0.4, 1.8)), head + w((side * 1.3, -0.6, 4.6)), 1.1, 0.5, FUR, 4)
    eyes = [(head + w((sx, 2.6, 0.5)), (24, 18, 24)) for sx in (-1.1, 1.1)]
    return parts, eyes


MOSS = [(34, 52, 44), (62, 86, 62), (100, 124, 80), (146, 164, 104)]
MOSS_BELLY = [(120, 116, 96), (170, 164, 136), (210, 204, 176), (236, 232, 210)]
BRISTLE = [(40, 36, 44), (70, 64, 70), (106, 98, 98), (146, 138, 128)]
SPINE = [(70, 60, 56), (128, 116, 104), (186, 176, 160), (232, 226, 210)]
TUSK = [(150, 140, 120), (200, 192, 170), (236, 230, 212), (252, 250, 240)]


def hare_parts(forward: np.ndarray, phase: float):
    """Lebre-musgo: corpo redondo e baixo, patas traseiras fortes, orelhas longas."""
    hop = abs(math.sin(phase)) * 1.6
    w = lambda local: local_to_world(forward, local)  # noqa: E731
    parts: list[Sphere] = []
    for side in (-1.5, 1.5):
        parts.append(Sphere(w((side, -1.6, 1.4 + hop * 0.3)), 1.6, MOSS))
        parts.append(Sphere(w((side * 0.8, 1.8, 1.0 + hop * 0.6)), 0.9, MOSS))
    parts.append(Sphere(w((0.0, -0.6, 4.2 + hop)), 3.4, MOSS))
    parts.append(Sphere(w((0.0, 0.6, 3.6 + hop)), 2.4, MOSS_BELLY))
    parts.append(Sphere(w((0.0, -3.6, 4.8 + hop)), 1.2, MOSS_BELLY))
    head = w((0.0, 2.6, 6.6 + hop))
    parts.append(Sphere(head, 2.3, MOSS))
    parts.append(Sphere(head + w((0.0, 1.8, -0.6)), 0.9, MOSS_BELLY))
    for side in (-0.9, 0.9):
        parts += chain(head + w((side, -0.6, 1.6)), head + w((side * 1.6, -2.4, 6.2)), 0.9, 0.6, MOSS, 5)
    eyes = [(head + w((sx, 2.0, 0.4)), (24, 18, 24)) for sx in (-1.0, 1.0)]
    return parts, eyes


def bristle_parts(forward: np.ndarray, phase: float):
    """Eriçado: corpo pesado e baixo, cabeça grande com presas e crista de espinhos de pedra."""
    step = math.sin(phase) * 1.2
    bob = abs(math.sin(phase)) * 0.4
    w = lambda local: local_to_world(forward, local)  # noqa: E731
    parts: list[Sphere] = []
    for side, front, sign in ((-2.0, 2.6, 1.0), (2.0, 2.6, -1.0), (-2.0, -2.6, -1.0), (2.0, -2.6, 1.0)):
        top = w((side, front, 3.4 + bob))
        paw = w((side, front + sign * step, 0.8))
        parts += chain(top, paw, 1.3, 1.1, BRISTLE, 4)
    for front, r in ((-2.6, 3.6), (0.0, 4.2), (2.4, 3.8)):
        parts.append(Sphere(w((0.0, front, 5.2 + bob)), r, BRISTLE))
    for index, front in enumerate(np.linspace(-3.0, 2.6, 6)):
        for side in (-1.1, 0.0, 1.1):
            parts.append(Sphere(w((side, front, 9.6 + bob - abs(front) * 0.3 - abs(side) * 0.8)), 1.25 - 0.05 * index, SPINE))
    head = w((0.0, 5.4, 5.6 + bob))
    parts.append(Sphere(head, 3.0, BRISTLE))
    parts.append(Sphere(head + w((0.0, 2.6, -1.0)), 1.5, SPINE))
    for side in (-1.4, 1.4):
        parts += chain(head + w((side, 2.4, -1.4)), head + w((side * 1.3, 3.4, 0.6)), 0.6, 0.35, TUSK, 3)
    eyes = [(head + w((sx, 2.2, 0.9)), (200, 60, 40)) for sx in (-1.3, 1.3)]
    return parts, eyes


def sheet(name: str, builder, size: tuple[int, int], anchor: tuple[int, int], fps: float) -> None:
    width, height = size
    image = Image.new("RGBA", (width * WALK_FRAMES, height * len(SCREEN_DIRECTIONS)))
    for row, (dx, dy) in enumerate(SCREEN_DIRECTIONS):
        forward = facing_vector(dx, dy)
        for frame in range(WALK_FRAMES):
            parts, eyes = builder(forward, frame * math.pi / 2.0)
            pixels = render(parts, width, height, anchor, eyes)
            image.paste(Image.fromarray(pixels, "RGBA"), (frame * width, row * height))
    OUT.mkdir(parents=True, exist_ok=True)
    image.save(OUT / f"{name}.png")
    meta = {"frame_size": [width, height], "anchor": list(anchor), "directions": len(SCREEN_DIRECTIONS),
            "walk_frames": WALK_FRAMES, "walk_fps": fps}
    (OUT / f"{name}.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")


def main() -> None:
    look = Appearance()
    sheet("player", lambda forward, phase: player_parts(forward, phase, look), (24, 34), (12, 31), 8.0)
    sheet("ember_fox", creature_parts, (24, 20), (12, 17), 10.0)
    sheet("moss_hare", hare_parts, (24, 20), (12, 17), 10.0)
    sheet("bristleback", bristle_parts, (32, 24), (16, 20), 8.0)
    print("personagem e criatura gerados em", OUT)


if __name__ == "__main__":
    main()
