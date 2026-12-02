"""Regras de estilo comuns aos geradores de arte (docs/ARTE.md, ADR 0014).

Paletas por material, do mais escuro ao mais claro, com deslocamento de matiz:
sombras puxam para o azul/verde-azulado, luzes para o amarelo/laranja.
"""
from __future__ import annotations

import numpy as np

# Direção da luz pintada: do alto, à esquerda da tela (x para a esquerda, y para cima, z para fora).
LIGHT = np.array([-0.55, -0.62, 0.56])
LIGHT = LIGHT / np.linalg.norm(LIGHT)

GRASS = [(28, 58, 54), (40, 84, 54), (61, 114, 52), (88, 142, 52), (126, 170, 60), (174, 198, 81)]
LEAF = [(20, 42, 48), (28, 62, 54), (40, 88, 52), (62, 118, 50), (98, 152, 54), (150, 188, 72)]
PINE = [(16, 36, 42), (22, 52, 46), (32, 72, 50), (48, 96, 56), (74, 122, 64), (110, 148, 76)]
BARK = [(40, 26, 28), (62, 38, 32), (88, 56, 40), (118, 80, 52), (146, 106, 70)]
DIRT = [(74, 50, 40), (106, 73, 50), (138, 98, 63), (168, 126, 81), (193, 156, 104)]
STONE = [(55, 56, 68), (80, 82, 92), (109, 109, 117), (141, 139, 141), (174, 170, 166)]
ROCK = [(50, 44, 52), (72, 62, 64), (98, 86, 82), (126, 112, 98), (152, 138, 116)]
THATCH = [(84, 56, 30), (124, 86, 38), (168, 122, 52), (206, 160, 74), (234, 198, 110)]
PLANK = [(58, 36, 30), (88, 56, 38), (120, 80, 50), (152, 106, 64), (180, 134, 84)]
CLOTH = [(78, 40, 44), (118, 60, 56), (158, 86, 70), (188, 116, 88)]
FLOWER = [(234, 98, 88), (244, 208, 100), (238, 236, 226), (176, 130, 226), (240, 140, 180)]

# Cores marcadoras que o shader do chão troca por superfície procedural.
MARK_TOP = (255, 0, 255)
MARK_RAMP = (0, 255, 255)


def rgba(color: tuple[int, int, int], alpha: int = 255) -> tuple[int, int, int, int]:
    return (color[0], color[1], color[2], alpha)


def value_noise(width: int, height: int, scale: float, seed: int, octaves: int = 4) -> np.ndarray:
    """Ruído de valor suave em [0, 1], determinístico pela semente."""
    rng = np.random.default_rng(seed)
    result = np.zeros((height, width))
    amplitude = 0.5
    total = 0.0
    for octave in range(octaves):
        cells_x = int(width / scale) + 3
        cells_y = int(height / scale) + 3
        grid = rng.random((cells_y, cells_x))
        ys = np.arange(height) / scale
        xs = np.arange(width) / scale
        x0 = np.floor(xs).astype(int)
        y0 = np.floor(ys).astype(int)
        fx = xs - x0
        fy = ys - y0
        fx = fx * fx * (3 - 2 * fx)
        fy = fy * fy * (3 - 2 * fy)
        a = grid[np.ix_(y0, x0)]
        b = grid[np.ix_(y0, x0 + 1)]
        c = grid[np.ix_(y0 + 1, x0)]
        d = grid[np.ix_(y0 + 1, x0 + 1)]
        top = a + (b - a) * fx[None, :]
        bottom = c + (d - c) * fx[None, :]
        result += amplitude * (top + (bottom - top) * fy[:, None])
        total += amplitude
        amplitude *= 0.5
        scale /= 2.0
    return result / total


def outline(image: np.ndarray, color_of: callable) -> np.ndarray:
    """Contorno de 1 px por fora da silhueta, na cor escura do material vizinho."""
    alpha = image[:, :, 3] > 0
    out = image.copy()
    height, width = alpha.shape
    for y in range(height):
        for x in range(width):
            if alpha[y, x]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < width and 0 <= ny < height and alpha[ny, nx]:
                    out[y, x] = color_of(image[ny, nx])
                    break
    return out
