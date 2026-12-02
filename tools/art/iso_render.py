"""Mini-renderizador isométrico para objetos procedurais (ADR 0014).

Cada face é um triângulo em 3D, com x e y em células e z em pixels de altura. A projeção é a
mesma do jogo (IsoMath): tela x = (x - y) * 16, tela y = (x + y) * 8 - z. Cada pixel guarda a
profundidade (x + y + z / 16, maior = mais perto) e um material com coordenadas (u, v) na face.
"""
from __future__ import annotations

from dataclasses import dataclass
from typing import Callable

import numpy as np

# material(u, v, face_info) -> (r, g, b, a) ou None para buraco
Material = Callable[[float, float, "Face"], tuple]


@dataclass
class Face:
    points: list  # três pontos 3D
    uvs: list  # três pares (u, v)
    material: Material
    normal: np.ndarray
    tag: str = ""


def project(point, origin) -> tuple[float, float]:
    x, y, z = point
    return ((x - y) * 16.0 + origin[0], (x + y) * 8.0 - z + origin[1])


def normal_of(a, b, c) -> np.ndarray:
    # Converte para unidades comuns (1 célula = 16 px de chão) antes do produto vetorial.
    pa = np.array([a[0] * 16, a[1] * 16, a[2]], dtype=float)
    pb = np.array([b[0] * 16, b[1] * 16, b[2]], dtype=float)
    pc = np.array([c[0] * 16, c[1] * 16, c[2]], dtype=float)
    n = np.cross(pb - pa, pc - pa)
    length = np.linalg.norm(n)
    return n / length if length else n


def quad(p0, p1, p2, p3, material: Material, tag: str = "") -> list[Face]:
    """Quadrilátero p0-p1-p2-p3 com u ao longo de p0→p1 e v ao longo de p0→p3."""
    n = normal_of(p0, p1, p3)
    return [
        Face([p0, p1, p2], [(0, 0), (1, 0), (1, 1)], material, n, tag),
        Face([p0, p2, p3], [(0, 0), (1, 1), (0, 1)], material, n, tag),
    ]


def triangle(p0, p1, p2, uvs, material: Material, tag: str = "") -> list[Face]:
    return [Face([p0, p1, p2], uvs, material, normal_of(p0, p1, p2), tag)]


def render(faces: list[Face], width: int, height: int, origin: tuple[float, float]) -> np.ndarray:
    image = np.zeros((height, width, 4), dtype=np.uint8)
    depth = np.full((height, width), -1e9)
    for face in faces:
        screen = [project(p, origin) for p in face.points]
        xs = [s[0] for s in screen]
        ys = [s[1] for s in screen]
        x0, x1 = int(np.floor(min(xs))), int(np.ceil(max(xs)))
        y0, y1 = int(np.floor(min(ys))), int(np.ceil(max(ys)))
        (ax, ay), (bx, by), (cx, cy) = screen
        det = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy)
        if abs(det) < 1e-9:
            continue
        for py in range(max(0, y0), min(height, y1 + 1)):
            for px in range(max(0, x0), min(width, x1 + 1)):
                sx, sy = px + 0.5, py + 0.5
                w0 = ((by - cy) * (sx - cx) + (cx - bx) * (sy - cy)) / det
                w1 = ((cy - ay) * (sx - cx) + (ax - cx) * (sy - cy)) / det
                w2 = 1.0 - w0 - w1
                if w0 < -1e-6 or w1 < -1e-6 or w2 < -1e-6:
                    continue
                point = [w0 * face.points[0][k] + w1 * face.points[1][k] + w2 * face.points[2][k] for k in range(3)]
                d = point[0] + point[1] + point[2] / 16.0
                if d <= depth[py, px]:
                    continue
                u = w0 * face.uvs[0][0] + w1 * face.uvs[1][0] + w2 * face.uvs[2][0]
                v = w0 * face.uvs[0][1] + w1 * face.uvs[1][1] + w2 * face.uvs[2][1]
                color = face.material(u, v, face)
                if color is None:
                    continue
                depth[py, px] = d
                image[py, px] = color
    return image


def light_level(normal: np.ndarray) -> float:
    """Luz pintada vinda do alto, à esquerda da tela: no espaço do mundo, do lado -x e de cima."""
    light = np.array([-0.62, -0.25, 0.74])
    light = light / np.linalg.norm(light)
    return float(np.dot(normal, light))


def outline(image: np.ndarray, darken: Callable[[tuple], tuple]) -> np.ndarray:
    alpha = image[:, :, 3] > 0
    out = image.copy()
    height, width = alpha.shape
    for y in range(height):
        for x in range(width):
            if alpha[y, x]:
                continue
            for dx, dy in ((0, 1), (1, 0), (-1, 0), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < width and 0 <= ny < height and alpha[ny, nx]:
                    out[y, x] = darken(tuple(image[ny, nx]))
                    break
    return out
