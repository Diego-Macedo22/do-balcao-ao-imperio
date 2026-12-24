"""Ruído de nuvem que se repete sem emenda (R = forma grande, G = fiapos, B = estrelas). numpy + PIL.
Uma leitura de textura no céu custa muito menos no celular que calcular 10 ruídos por pixel."""
import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(11)


def ruido(celulas):
    g = rng.random((celulas, celulas))
    x = np.arange(N) * celulas / N
    i = x.astype(int)
    f = x - i
    u = f * f * f * (f * (f * 6 - 15) + 10)
    a, b = i % celulas, (i + 1) % celulas
    v = (g[np.ix_(a, a)] * (1 - u) + g[np.ix_(a, b)] * u) * (1 - u)[:, None]
    return v + (g[np.ix_(b, a)] * (1 - u) + g[np.ix_(b, b)] * u) * u[:, None]


def fbm(base, oitavas, ganho=0.5, bola=False):
    s, a, t = 0, 1.0, 0
    for k in range(oitavas):
        r = ruido(base * 2 ** k)
        s = s + a * ((1 - np.abs(r * 2 - 1)) if bola else r)
        t += a
        a *= ganho
    return s / t


def norm(v):
    lo, hi = np.percentile(v, [0.5, 99.5])
    return np.clip((v - lo) / (hi - lo), 0, 1)


forma = norm(0.62 * fbm(4, 6) + 0.38 * fbm(6, 4, bola=True))  # "bola" = topo de couve-flor
fiapo = norm(fbm(12, 5, 0.55))
est = np.zeros((N, N))
for _ in range(420):
    x, y = rng.integers(0, N, 2)
    est[y, x] = max(est[y, x], rng.random() ** 2.2)
est = np.maximum(est, 0.45 * np.maximum(np.roll(est, 1, 0), np.roll(est, 1, 1)))
Image.fromarray((np.dstack([forma, fiapo, est]) * 255).astype("uint8")).save("assets/texturas/ceu/nuvens.png", optimize=True)
