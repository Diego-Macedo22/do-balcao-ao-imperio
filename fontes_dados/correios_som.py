#!/usr/bin/env python3
"""Som do carimbo dos Correios: baque na mesa e a borracha descolando do papel. Uso: python3 fontes_dados/correios_som.py"""
from pathlib import Path
import wave
import numpy as np

SR = 44100
n = int(0.34 * SR)
t = np.arange(n) / SR
r = np.random.default_rng(7)
baque = np.sin(2 * np.pi * (92 * t + 5.5 * np.exp(-t * 38))) * np.exp(-t * 26)
madeira = np.sin(2 * np.pi * 310 * t) * np.exp(-t * 60) * 0.35
ruido = np.convolve(r.normal(size=n), np.ones(9) / 9, "same")
papel = ruido * np.exp(-t * 90) * 0.9
solta = ruido * np.exp(-((t - 0.17) / 0.018) ** 2) * 0.35
x = np.tanh((baque + madeira + papel + solta) * 1.4) * np.minimum(1, t / 0.002) * np.minimum(1, (0.34 - t) / 0.03)
x *= 0.6 / np.abs(x).max()
w = wave.open(str(Path(__file__).resolve().parent.parent / "assets/audio/sfx/carimbo.wav"), "wb")
w.setparams((1, 2, SR, 0, "NONE", ""))
w.writeframes((x * 32767).astype("<i2").tobytes())
