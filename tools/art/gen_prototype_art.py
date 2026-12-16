#!/usr/bin/env python3
"""Gera a arte PROVISÓRIA do protótipo técnico (F1) em assets/prototype/.

Não é arte final. Resta só o poste de luz; o resto já vem dos geradores procedurais (ADR 0014).
Reproduzível: mesma semente, mesmas imagens. Uso: python tools/art/gen_prototype_art.py
"""
from __future__ import annotations

from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parents[2] / "assets" / "prototype"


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


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    lamp()
    print("arte provisória gerada em", OUT)


if __name__ == "__main__":
    main()
