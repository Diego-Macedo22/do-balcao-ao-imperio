#!/usr/bin/env python3
"""A textura que dá grão, ondinhas do vento, manchas e espuma pra areia e pro mar (src/loja/areia.gdshader e mar.gdshader).
Quatro desenhos num PNG de 256, que emenda dos quatro lados: R grão, G ondinhas do vento, B manchas largas, A células de espuma.
    python3 fontes_dados/praia_ruido.py"""
from pathlib import Path
import numpy as np
from PIL import Image

N = 256
rng = np.random.default_rng(7)
f = np.fft.fftfreq(N) * N
fx, fy = np.meshgrid(f, f)
r = np.hypot(fx, fy)


def ruido(peso):
    n = np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * peso).real
    return n / n.std()


def faixa(n, k=2.4):
    return np.clip(n / (2 * k) + 0.5, 0, 1)


grao = ruido(np.exp(-(((r - 70) / 40) ** 2)))
largo = ruido((r > 0) * (r < 9) / np.maximum(r, 1) ** 1.2)
torto = ruido((r > 0) * (r < 7) / np.maximum(r, 1))
y, x = np.mgrid[0:N, 0:N] / N
ondas = np.sin(2 * np.pi * (y * 14 + x * 2) + torto * 1.5)
ondas = 1 - np.abs(ondas) ** 0.8  # crista fina, vale largo
ondas = ondas * 0.8 + 0.2 * faixa(ruido(np.exp(-(((r - 20) / 12) ** 2))))
pts = rng.random((90, 2))
d = np.full((2, N, N), 9.0)
for px, py in pts:
    dx = np.abs(x - px); dy = np.abs(y - py)
    q = np.hypot(np.minimum(dx, 1 - dx), np.minimum(dy, 1 - dy))
    novo = np.sort(np.stack([d[0], d[1], q]), axis=0)
    d = novo[:2]
esp = np.clip(1 - (d[1] - d[0]) * 22, 0, 1)
im = np.stack([faixa(grao), np.clip(ondas, 0, 1), faixa(largo), esp], -1)
alvo = Path(__file__).resolve().parent.parent / "assets/texturas/praia/ruido.png"
Image.fromarray((im * 255).astype(np.uint8), "RGBA").save(alvo, optimize=True)
print(alvo.stat().st_size // 1024, "KB")
