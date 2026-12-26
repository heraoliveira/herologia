#!/usr/bin/env python3
"""Construções procedurais: cabana de palha, caixote e mureta de pedra (ADR 0014, docs/ARTE.md).

Cada estrutura sai em quatro orientações (r0 a r3, girada de 90° em 90°) em assets/generated/buildings/,
com um .json que diz onde fica o centro da área ocupada no chão (a origem do nó no jogo) e o
retângulo efetivamente desenhado (para a oclusão).
Uso: python tools/art/gen_buildings.py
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
import iso_render as iso  # noqa: E402
import style  # noqa: E402

OUT = Path(__file__).resolve().parents[2] / "assets" / "generated" / "buildings"


def ramp(palette, value: float):
    return style.rgba(palette[max(0, min(len(palette) - 1, int(round(value))))])


def hash01(*values) -> float:
    h = 0
    for v in values:
        h = (h * 1_000_003 + int(v) * 2_654_435_761) & 0xFFFFFFFF
    h ^= h >> 15
    h = (h * 2_246_822_519) & 0xFFFFFFFF
    h ^= h >> 13
    return (h & 0xFFFF) / 65535.0


def shade_for(face) -> float:
    light = iso.light_level(face.normal)
    return 2.1 + light * 1.7


def planks(width_px: float, height_px: float, seed: int, door=None, window=None):
    """Parede de tábuas horizontais com base de pedra. door/window: (u0, u1, v0, v1) em [0, 1]."""

    def material(u, v, face):
        x = u * width_px
        y = (1 - v) * height_px  # 0 na base
        base_tone = shade_for(face)
        if door and door[0] - 0.06 <= u <= door[1] + 0.06 and door[2] <= v <= door[3] + 0.08:
            frame = (u < door[0] or u > door[1] or v > door[3])
            if frame:
                return ramp(style.PLANK, 4)
            # Folha da porta: tábuas verticais escuras com travessa.
            tone = 1.2 if (u * width_px) % 3 < 2.2 else 0.4
            if abs((v - door[2]) * height_px - 10) < 1:
                tone = 2.2
            return ramp(style.PLANK, tone)
        if window and window[0] <= u <= window[1] and window[2] <= v <= window[3]:
            frame = min(u - window[0], window[1] - u) * width_px < 1.2 or min(v - window[2], window[3] - v) * height_px < 1.2
            return ramp(style.PLANK, 3 if frame else 0) if frame else style.rgba((36, 30, 40))
        if y < 4:  # base de pedra
            stone = hash01(int(x // 4), int(y // 2), seed)
            joint = (x % 4) < 0.8 or (y % 2) < 0.5
            return ramp(style.STONE, 0 if joint else base_tone + stone)
        row = int((y - 4) // 4)
        seam_offset = hash01(row, seed) * 9
        in_row = (y - 4) % 4
        tone = base_tone + (hash01(row, int((x + seam_offset) // 9), seed) - 0.5) * 1.2
        if in_row >= 3.2:
            tone += 0.8  # aresta de cima da tábua pega luz
        if in_row < 0.8:
            tone -= 1.0
        if ((x + seam_offset) % 9) < 0.9:
            tone -= 1.2
        if x < 1.0 or x > width_px - 1.0:
            tone -= 1.5  # cantos
        return ramp(style.PLANK, tone)

    return material


def thatch(length_px: float, seed: int):
    """Palha em feixes que descem do cume ao beiral, com amarrações e franja irregular."""

    def material(u, v, face):
        # u ao longo do beiral, v do beiral (0) ao cume (1)
        x = u * length_px
        along = v * 30
        jitter = hash01(int(along // 3), seed) * 2
        strand = int((x + jitter) // 2)
        base_tone = shade_for(face) + 0.3
        tone = base_tone + (hash01(strand, seed) - 0.5) * 1.3
        # Camadas de palha sobrepostas: cada camada termina numa borda escura ondulada.
        layer_edge = (along + hash01(strand // 2, seed + 2) * 2.5) % 9
        if layer_edge < 1.0:
            tone -= 1.3
        elif layer_edge < 2.0:
            tone += 0.6
        if v < 0.07 and hash01(strand, 7, seed) < 0.5:
            return None  # franja do beiral
        if v < 0.13:
            tone -= 1.1  # espessura do beiral
        if hash01(int(x), int(along), seed) > 0.94:
            tone += 1.0
        return ramp(style.THATCH, tone)

    return material


def ridge_cap(seed: int):
    def material(u, v, face):
        tone = 1.5 + (hash01(int(u * 40), seed) - 0.5) * 1.2
        return ramp(style.THATCH, tone)

    return material


def hut(width: float, depth: float, wall: float, roof: float, door_on_x: bool, seed: int):
    """Cabana: paredes de tábua, telhado de quatro águas de palha com beiral."""
    faces = []
    w, d = width, depth
    # Paredes visíveis: +y (frente-esquerda) e +x (frente-direita); as de trás ficam escondidas.
    door = (0.38, 0.62, 0.0, 0.66)
    window = (0.35, 0.65, 0.35, 0.62)
    # Cada parede é diferente, para a rotação ser visível: porta numa só (+y, ou +x com
    # door_on_x), janela nas laterais e parede lisa atrás.
    plus_y = planks(w * 22.6, wall, seed, door=None if door_on_x else door, window=window if door_on_x else None)
    plus_x = planks(d * 22.6, wall, seed + 1, door=door if door_on_x else None, window=None if door_on_x else window)
    minus_x = planks(d * 22.6, wall, seed + 2, window=None if door_on_x else window)
    minus_y = planks(w * 22.6, wall, seed + 3, window=window if door_on_x else None)
    # u ao longo da parede, v de cima (0) para baixo (1)
    faces += iso.quad((0, d, wall), (w, d, wall), (w, d, 0), (0, d, 0), plus_y, "wall")
    faces += iso.quad((w, d, wall), (w, 0, wall), (w, 0, 0), (w, d, 0), plus_x, "wall")
    faces += iso.quad((0, 0, wall), (0, d, wall), (0, d, 0), (0, 0, 0), minus_x, "wall")
    faces += iso.quad((w, 0, wall), (0, 0, wall), (0, 0, 0), (w, 0, 0), minus_y, "wall")
    # Telhado de quatro águas: beiral com avanço de 0,3 célula.
    o = 0.3
    x0, x1, y0, y1 = -o, w + o, -o, d + o
    z = wall - 2
    top = wall + roof
    if w >= d:
        r0, r1 = (min(d / 2, w / 2), d / 2), (max(w - d / 2, w / 2), d / 2)
    else:
        r0, r1 = (w / 2, min(w / 2, d / 2)), (w / 2, max(d - w / 2, d / 2))
    ridge_a = (r0[0], r0[1], top)
    ridge_b = (r1[0], r1[1], top)
    e00, e10, e11, e01 = (x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)
    straw = thatch(80, seed + 5)
    if w >= d:
        faces += iso.quad(e01, e11, ridge_b, ridge_a, straw, "roof")  # +y
        faces += iso.quad(e10, e00, ridge_a, ridge_b, straw, "roof")  # -y
        faces += iso.triangle(e11, e10, ridge_b, [(0, 0), (1, 0), (0.5, 1)], straw, "roof")  # +x
        faces += iso.triangle(e00, e01, ridge_a, [(0, 0), (1, 0), (0.5, 1)], straw, "roof")  # -x
    else:
        faces += iso.quad(e11, e10, ridge_a, ridge_b, straw, "roof")  # +x
        faces += iso.quad(e00, e01, ridge_b, ridge_a, straw, "roof")  # -x
        faces += iso.triangle(e01, e11, ridge_b, [(0, 0), (1, 0), (0.5, 1)], straw, "roof")  # +y
        faces += iso.triangle(e10, e00, ridge_a, [(0, 0), (1, 0), (0.5, 1)], straw, "roof")  # -y
    return faces


def crate(seed: int):
    size = 0.8
    h = 14

    def wood(u, v, face):
        tone = shade_for(face) + 0.5
        x = u * 14
        y = v * 14
        if face.tag == "top":
            tone += 0.6
            if (x % 5) < 0.8:
                tone -= 1.3
            return ramp(style.PLANK, tone)
        if y < 1.5 or y > 12.5 or x < 1.5 or x > 12.5:
            return ramp(style.PLANK, tone + 0.8)  # moldura
        if abs(x - y) < 1.4:
            return ramp(style.PLANK, tone + 0.9)  # travessa diagonal
        if (y % 4) < 0.8:
            tone -= 1.0
        return ramp(style.PLANK, tone - 0.3 + (hash01(int(y // 4), seed) - 0.5))

    a = (1 - size) / 2
    b = a + size
    faces = []
    # As quatro laterais: depois de girada (r1 a r3), qualquer uma pode ficar de frente.
    faces += iso.quad((a, b, h), (b, b, h), (b, b, 0), (a, b, 0), wood)
    faces += iso.quad((b, b, h), (b, a, h), (b, a, 0), (b, b, 0), wood)
    faces += iso.quad((a, a, h), (a, b, h), (a, b, 0), (a, a, 0), wood)
    faces += iso.quad((b, a, h), (a, a, h), (a, a, 0), (b, a, 0), wood)
    faces += iso.quad((a, a, h), (b, a, h), (b, b, h), (a, b, h), wood, "top")
    return faces


IRON = [(30, 30, 38), (52, 54, 64), (84, 88, 100), (128, 134, 146)]
BRASS = [(96, 62, 26), (150, 104, 38), (206, 160, 60), (246, 214, 120)]


def chest(seed: int):
    """Baú: caixa de tábuas com tampa mais larga, cintas de ferro e fechadura na frente (+y)."""
    width, depth = 0.78, 0.56
    body_h, lid_h = 9, 5

    def wood(band_axis_len: float, front: bool):
        def material(u, v, face):
            tone = shade_for(face) + 0.4
            x = u * band_axis_len
            y = v * (body_h + lid_h)
            if face.tag == "top":
                tone += 0.7
                if abs(u - 0.22) < 0.06 or abs(u - 0.78) < 0.06:
                    return ramp(IRON, tone - 0.4)
                return ramp(style.PLANK, tone - (1.0 if (v * 9) % 3 < 0.5 else 0.0))
            if abs(u - 0.22) < 0.06 or abs(u - 0.78) < 0.06:
                return ramp(IRON, tone - 0.3)  # cintas de ferro
            if front and abs(u - 0.5) < 0.09 and 0.18 < v < 0.5:
                return ramp(BRASS, tone + 0.4)  # fechadura
            if abs(y - lid_h) < 0.9:
                return ramp(style.PLANK, tone - 1.4)  # fresta da tampa
            if (y % 3.5) < 0.6:
                tone -= 0.9
            return ramp(style.PLANK, tone - 0.2 + (hash01(int(y // 3.5), seed) - 0.5) * 0.8)
        return material

    a, b = (1 - width) / 2, (1 + width) / 2
    c, d = (1 - depth) / 2, (1 + depth) / 2
    h = body_h + lid_h
    faces = []
    # As quatro laterais (a fechadura só na frente, +y): girado, outra face pode ficar à vista.
    faces += iso.quad((a, d, h), (b, d, h), (b, d, 0), (a, d, 0), wood(width * 14, True))
    faces += iso.quad((b, d, h), (b, c, h), (b, c, 0), (b, d, 0), wood(depth * 14, False))
    faces += iso.quad((a, c, h), (a, d, h), (a, d, 0), (a, c, 0), wood(depth * 14, False))
    faces += iso.quad((b, c, h), (a, c, h), (a, c, 0), (b, c, 0), wood(width * 14, False))
    faces += iso.quad((a, c, h), (b, c, h), (b, d, h), (a, d, h), wood(width * 14, False), "top")
    return faces


def low_wall(length: int, seed: int):
    h = 12
    t = 0.7
    a = (1 - t) / 2

    def stones(u, v, face):
        x = u * (length * 22.6 if face.tag != "top" else 20)
        y = v * (h if face.tag != "top" else 10)
        row = int(y // 4)
        offset = 3 if row % 2 else 0
        cell = int((x + offset) // 6)
        tone = shade_for(face) + 0.6 + (hash01(cell, row, seed) - 0.5) * 1.4
        if (y % 4) < 0.9 or ((x + offset) % 6) < 0.9:
            tone = 0
        if face.tag == "top":
            tone += 0.8
            if hash01(int(x), int(y), seed) > 0.85:
                return ramp(style.GRASS, 3)  # musgo
        return ramp(style.STONE, tone)

    faces = []
    faces += iso.quad((0, a + t, h), (length, a + t, h), (length, a + t, 0), (0, a + t, 0), stones)
    faces += iso.quad((length, a + t, h), (length, a, h), (length, a, 0), (length, a + t, 0), stones)
    # Laterais de trás, que ficam à vista nas outras rotações.
    faces += iso.quad((0, a, h), (0, a + t, h), (0, a + t, 0), (0, a, 0), stones)
    faces += iso.quad((length, a, h), (0, a, h), (0, a, 0), (length, a, 0), stones)
    faces += iso.quad((0, a, h), (length, a, h), (length, a + t, h), (0, a + t, h), stones, "top")
    return faces


# --- F3: estruturas do loop (fogueira, cama, bancada, cerca) ----------------------------------

def solid(palette, base_tone: float = 0.0, grain: float = 0.0, seed: int = 0):
    """Material liso com luz por face e um grão leve (ruído por pixel do material)."""
    def material(u, v, face):
        tone = shade_for(face) + base_tone + (0.5 if face.tag == "top" else 0.0)
        if grain:
            tone += (hash01(int(u * 12), int(v * 12), seed) - 0.5) * grain
        return ramp(palette, tone)
    return material


def box(x0, y0, x1, y1, z0, z1, material):
    """Caixa com as quatro laterais e o topo (todas modeladas: qualquer rotação mostra fechado)."""
    faces = []
    faces += iso.quad((x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0), material)
    faces += iso.quad((x1, y1, z1), (x1, y0, z1), (x1, y0, z0), (x1, y1, z0), material)
    faces += iso.quad((x0, y0, z1), (x0, y1, z1), (x0, y1, z0), (x0, y0, z0), material)
    faces += iso.quad((x1, y0, z1), (x0, y0, z1), (x0, y0, z0), (x1, y0, z0), material)
    faces += iso.quad((x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1), material, "top")
    return faces


FLAME = [(150, 40, 24), (220, 92, 34), (250, 160, 60), (255, 222, 130)]
EMBER = [(60, 24, 24), (120, 40, 30), (190, 70, 36), (236, 120, 50)]


def campfire(seed: int):
    """Fogueira: anel de pedras, lenha cruzada, brasas e chama em camadas."""
    faces = []
    stone = solid(style.STONE, 0.3, 1.2, seed)
    for index in range(9):
        angle = index / 9 * math.tau
        cx, cy = 0.5 + math.cos(angle) * 0.33, 0.5 + math.sin(angle) * 0.33
        r = 0.07 + hash01(index, seed) * 0.03
        faces += box(cx - r, cy - r, cx + r, cy + r, 0, 3 + hash01(seed, index) * 2, stone)
    log = solid(style.BARK, 0.6, 1.0, seed)
    faces += box(0.3, 0.45, 0.7, 0.55, 0, 3, log)
    faces += box(0.45, 0.3, 0.55, 0.7, 2, 5, log)
    faces += box(0.38, 0.38, 0.62, 0.62, 0, 2, solid(EMBER, 1.0))
    flame = solid(FLAME, 1.4)
    faces += box(0.42, 0.42, 0.58, 0.58, 3, 10, flame)
    faces += box(0.46, 0.46, 0.54, 0.54, 9, 14, solid(FLAME, 2.2))
    return faces


def bed(seed: int):
    """Cama de 1 × 2 ao longo de y: estrado de tábuas, colchão de palha, coberta e travesseiro."""
    faces = []
    frame = solid(style.PLANK, 0.2, 1.0, seed)
    faces += box(0.1, 0.1, 0.9, 1.9, 0, 4, frame)
    faces += box(0.1, 0.05, 0.9, 0.2, 0, 10, frame)  # cabeceira
    faces += box(0.15, 0.2, 0.85, 1.85, 4, 7, solid(style.THATCH, 0.5, 1.4, seed))
    faces += box(0.15, 0.8, 0.85, 1.87, 6, 8, solid(style.CLOTH, 0.4, 0.6, seed))
    faces += box(0.25, 0.25, 0.75, 0.6, 7, 9, solid(FUR_LIGHT, 0.8))
    return faces


FUR_LIGHT = [(150, 136, 120), (196, 184, 162), (230, 222, 200), (248, 244, 230)]


def workbench(seed: int):
    """Bancada de 2 × 1 ao longo de x: tampo grosso, pernas, tora de apoio e ferramentas."""
    faces = []
    wood = solid(style.PLANK, 0.3, 1.0, seed)
    for x0 in (0.12, 1.72):
        for y0 in (0.18, 0.7):
            faces += box(x0, y0, x0 + 0.16, y0 + 0.12, 0, 9, wood)
    faces += box(0.08, 0.12, 1.92, 0.88, 9, 12, solid(style.PLANK, 0.8, 1.4, seed + 1))
    faces += box(0.2, 0.3, 1.8, 0.7, 2, 4, wood)  # travessa
    stone = solid(style.STONE, 0.6, 1.0, seed)
    faces += box(1.3, 0.3, 1.6, 0.55, 12, 15, stone)  # pedra de amolar
    faces += box(0.35, 0.4, 0.95, 0.48, 12, 13, solid(style.BARK, 0.6))  # cabo
    faces += box(0.88, 0.32, 1.0, 0.56, 12, 14, solid(IRON, 1.0))  # cabeça do martelo
    return faces


def fence(seed: int):
    """Cerca de 1 × 1: dois mourões e duas travessas ao longo de x."""
    faces = []
    post = solid(style.BARK, 0.4, 1.2, seed)
    faces += box(0.04, 0.42, 0.18, 0.58, 0, 16, post)
    faces += box(0.82, 0.42, 0.96, 0.58, 0, 16, post)
    rail = solid(style.PLANK, 0.5, 1.0, seed)
    faces += box(0.0, 0.46, 1.0, 0.54, 6, 8, rail)
    faces += box(0.0, 0.46, 1.0, 0.54, 11, 13, rail)
    return faces


def darken(color: tuple) -> tuple:
    r, g, b, a = color
    return (int(r * 0.38), int(g * 0.34), int(b * 0.42), 255)


def swap_axes(faces):
    """Gira 90°: troca x e y (a área ocupada também troca de lados no jogo)."""
    rotated = []
    for face in faces:
        points = [(p[1], p[0], p[2]) for p in face.points]
        normal = np.array([face.normal[1], face.normal[0], face.normal[2]])
        rotated.append(iso.Face(points, face.uvs, face.material, normal, face.tag))
    return rotated


def rotate(faces, rotation: int, footprint: tuple[int, int]):
    """Gira a estrutura em passos de 90° dentro da área ocupada, como BuildGrid.rotated_size:
    nas rotações ímpares a largura e a profundidade trocam."""
    width, depth = footprint
    for _ in range(rotation % 4):
        rotated = []
        for face in faces:
            points = [(depth - p[1], p[0], p[2]) for p in face.points]
            normal = np.array([-face.normal[1], face.normal[0], face.normal[2]])
            rotated.append(iso.Face(points, face.uvs, face.material, normal, face.tag))
        faces = rotated
        width, depth = depth, width
    return faces


def export(name: str, builder, footprint: tuple[int, int], canvas: tuple[int, int]):
    """Quatro orientações (r0 a r3), uma por rotação do jogo."""
    meta = {}
    base_faces = builder()
    for rotation in range(4):
        faces = rotate(base_faces, rotation, footprint)
        fx, fy = footprint if rotation % 2 == 0 else (footprint[1], footprint[0])
        width, height = canvas
        # Centro da área ocupada no chão = origem do nó no jogo.
        center = ((fx - fy) * 8.0, (fx + fy) * 4.0)
        origin = (width / 2 - center[0], height - 8 - (fx + fy) * 8 + ((fx + fy) * 8 - center[1]) - 0)
        origin = (width / 2 - center[0], height - 6 - (fx + fy) * 8.0)
        image = iso.render(faces, width, height, origin)
        image = iso.outline(image, darken)
        picture = Image.fromarray(image, "RGBA")
        picture.save(OUT / f"{name}_r{rotation}.png")
        # bounds: retângulo desenhado (x, y, largura, altura), usado pela oclusão no jogo.
        left, top, right, bottom = picture.getbbox()
        meta[f"r{rotation}"] = {
            "origin": [origin[0] + center[0], origin[1] + center[1]],
            "bounds": [left, top, right - left, bottom - top],
        }
    (OUT / f"{name}.json").write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    export("small_hut", lambda: hut(2, 3, 26, 26, False, 11), (2, 3), (128, 128))
    export("wooden_crate", lambda: crate(5), (1, 1), (40, 40))
    export("chest", lambda: chest(7), (1, 1), (40, 40))
    export("low_wall", lambda: low_wall_y(9), (1, 2), (64, 56))
    export("campfire", lambda: campfire(13), (1, 1), (40, 44))
    export("bed", lambda: bed(17), (1, 2), (56, 52))
    export("workbench", lambda: workbench(19), (2, 1), (56, 52))
    export("fence", lambda: fence(23), (1, 1), (40, 44))
    print("construções geradas em", OUT)


def low_wall_y(seed: int):
    """Mureta de 1 × 2 células ao longo de y (orientação 0 da definição)."""
    return swap_axes(low_wall(2, seed))


if __name__ == "__main__":
    main()
