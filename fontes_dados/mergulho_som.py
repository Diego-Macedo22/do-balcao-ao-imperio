#!/usr/bin/env python3
"""Som do pincel mergulhando no pote de tinta: um "plop" e duas bolhas. Uso: python3 fontes_dados/mergulho_som.py"""
from pathlib import Path
import wave
import numpy as np

SR, DUR = 44100, 0.32
t = np.arange(int(DUR * SR)) / SR


def bolha(ini, f0, f1, dura, vol):
    u = np.clip((t - ini) / dura, 0, 1)
    fase = 2 * np.pi * np.cumsum(f0 + (f1 - f0) * u ** 1.6) / SR
    return np.sin(fase) * np.where((t >= ini) & (t < ini + dura), np.sin(np.pi * u) ** 0.7 * np.exp(-u * 2.2), 0) * vol


r = np.random.default_rng(3)
agua = np.convolve(r.normal(size=t.size), np.ones(24) / 24, "same") * np.exp(-t * 55) * 0.8
x = bolha(0.0, 260, 760, 0.10, 1.0) + bolha(0.12, 520, 1150, 0.06, 0.45) + bolha(0.20, 640, 1400, 0.045, 0.28) + agua
x *= np.minimum(1, t / 0.002) * np.minimum(1, (DUR - t) / 0.03)
x *= 0.55 / np.abs(x).max()
w = wave.open(str(Path(__file__).resolve().parent.parent / "assets/audio/sfx/mergulho.wav"), "wb")
w.setparams((1, 2, SR, 0, "NONE", ""))
w.writeframes((x * 32767).astype("<i2").tobytes())
