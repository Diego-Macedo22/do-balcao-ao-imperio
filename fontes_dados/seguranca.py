#!/usr/bin/env python3
"""Ícone da Segurança (escudo) e o som do alarme. Uso: python3 fontes_dados/seguranca.py"""
from pathlib import Path
import wave
import numpy as np
from PIL import Image, ImageDraw

RAIZ = Path(__file__).resolve().parent.parent
E = 4


def escudo(f, cor, d):
    pts = [(128, 128 - 100 * f), (128 + 84 * f, 128 - 66 * f), (128 + 80 * f, 128 + 14 * f), (128 + 52 * f, 128 + 66 * f),
           (128, 128 + 102 * f), (128 - 52 * f, 128 + 66 * f), (128 - 80 * f, 128 + 14 * f), (128 - 84 * f, 128 - 66 * f)]
    p = [(x * E, y * E) for x, y in pts]
    d.polygon(p, fill=cor)
    d.line(p + [p[0], p[1]], fill=cor, width=22 * E, joint="curve")


im = Image.new("RGBA", (256 * E, 256 * E))
d = ImageDraw.Draw(im)
escudo(1.02, "#4A3428", d)
escudo(0.92, "#3D7EA6", d)
escudo(0.66, "#FFF3DC", d)
d.line([(92 * E, 128 * E), (120 * E, 158 * E), (168 * E, 98 * E)], fill="#159A8C", width=22 * E, joint="curve")
for x, y in [(92, 128), (120, 158), (168, 98)]:
    d.ellipse([(x - 11) * E, (y - 11) * E, (x + 11) * E, (y + 11) * E], fill="#159A8C")
im.resize((256, 256), Image.LANCZOS).save(RAIZ / "assets/ui/icones/grupo_seguranca.png")

SR = 44100
t = np.arange(int(2.4 * SR)) / SR
f = np.where((t * 3.4) % 1 < 0.5, 880.0, 660.0)
fase = 2 * np.pi * np.cumsum(f) / SR
x = 0.6 * np.sin(fase) + 0.22 * np.sin(2 * fase) + 0.1 * np.sin(3 * fase)
x = np.tanh(x * 1.3) * np.minimum(1, t / 0.02) * np.minimum(1, (2.4 - t) / 0.35)
x *= 0.32 / np.abs(x).max()
w = wave.open(str(RAIZ / "assets/audio/sfx/alarme_loja.wav"), "wb")
w.setparams((1, 2, SR, 0, "NONE", ""))
w.writeframes((x * 32767).astype("<i2").tobytes())
