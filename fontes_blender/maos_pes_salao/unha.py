import numpy as np
from PIL import Image
from nucleo import facetas

TETA = np.radians(58)
RAIO = .5 / np.sin(TETA)
FORMAS = ("redonda", "quadrada", "amendoada", "bailarina", "stiletto")


def contorno(forma, u, t):
    a = np.abs(u)
    z0 = .32 * (1 - np.sqrt(np.clip(1 - .96 * a ** 2, 0, 1)))
    if forma == "redonda":
        z1, larg = 1 - .26 * (1 - np.sqrt(np.clip(1 - .96 * a ** 2, 0, 1))), 1 - .04 * t ** 3
    elif forma == "quadrada":
        z1, larg = 1.02 - .10 * a ** 7, 1 - .02 * t
    elif forma == "amendoada":
        z1, larg = 1.18 - .40 * a ** 2.1, 1 - .24 * np.clip((t - .35) / .65, 0, 1) ** 1.8
    elif forma == "bailarina":
        z1, larg = 1.36 - .05 * a ** 5, 1 - .48 * np.clip((t - .30) / .70, 0, 1) ** 1.25
    else:
        z1, larg = 1.50 - .12 * a ** 2, 1 - .90 * np.clip((t - .22) / .78, 0, 1) ** 1.55
    return z0 + (z1 - z0) * t, larg


def ponto(forma, u, t, sobe=0.0, largo=0.0):
    z, larg = contorno(forma, u, t)
    x = u * .5 * larg
    y = np.sqrt(RAIO ** 2 - x ** 2) - np.sqrt(RAIO ** 2 - .25) - .16 * np.clip(z - .25, 0, 2) ** 2
    n = np.stack([x / RAIO, np.sqrt(1 - (x / RAIO) ** 2), 0 * x], -1)
    P = np.stack([x * (1 + largo), y, -z], -1)
    return P + n * sobe


def lamina(forma, nu=12, nv=6, sobe=0.0, esp=.055, fundo=.17, t0=0.0, t1=1.0, sorriso=0.0, largo=0.0, domo=0.0):
    us = np.sin(np.linspace(-1, 1, nu + 1) * np.pi / 2 * .94) / np.sin(np.pi / 2 * .94)
    vs = np.linspace(0, 1, nv + 1)
    U, V = np.meshgrid(us, vs)
    T = (t0 + sorriso * (1 - U ** 2) * -1 * (1 - V)) + (t1 - t0) * V
    T = np.clip(T, 0, 1)
    b = domo * np.clip(1 - U ** 2, 0, 1) * np.clip(4 * V * (1 - V), 0, 1) ** .5
    topo = ponto(forma, U, T, sobe, largo) + np.stack([0 * b, b, 0 * b], -1)
    beira = ponto(forma, U, T, sobe - esp, largo)
    desce = np.maximum(fundo - esp, 0) * np.clip((.72 - T) / .25, 0, 1)
    beira = beira - np.stack([0 * U, desce, 0 * U], -1)
    n = (nu + 1) * (nv + 1)
    I = np.arange(n).reshape(nv + 1, nu + 1)
    F = []
    for j in range(nv):
        for i in range(nu):
            a, b_, c, d = I[j, i], I[j, i + 1], I[j + 1, i + 1], I[j + 1, i]
            F += [(a, b_, c), (a, c, d)]
    anel = list(I[0, :]) + list(I[1:, -1]) + list(I[-1, -2::-1]) + list(I[-2:0:-1, 0])
    P = np.concatenate([topo.reshape(-1, 3), beira.reshape(-1, 3)[anel]])
    m = len(anel)
    for k in range(m):
        a, b_ = anel[k], anel[(k + 1) % m]
        c, d = n + k, n + (k + 1) % m
        F += [(a, c, d), (a, d, b_)]
    uv = np.stack([(U + 1) / 2, V], -1).reshape(-1, 2)
    return facetas(P, F, np.concatenate([uv, uv[anel]]), 50)


def textura_boneca(n=64):
    y = np.mgrid[0:n, 0:n][0] / (n - 1)
    k = (1 / (1 + np.exp(-(y - .84) * 40)))[..., None]
    c = np.array([.985, .735, .735]) * (1 - k) + np.array([1, .90, .875]) * k
    return Image.fromarray((np.broadcast_to(c, (n, n, 3)) * 255).astype(np.uint8))


def textura_natural(n=128):
    y, x = np.mgrid[0:n, 0:n] / (n - 1)
    u = 2 * x - 1
    cama = np.ones((n, n, 3)) * np.array([.965, .775, .735])
    cama *= (1 - .06 * np.abs(u[..., None]) ** 3)
    def mistura(a, cor, k):
        return a * (1 - k[..., None]) + np.array(cor) * k[..., None]
    lua = 1 / (1 + np.exp(((y / .20) ** 2 + (u / .62) ** 2 - 1) * 9))
    cama = mistura(cama, [.985, .885, .855], lua * .85)
    linha = .87 - .07 * (1 - u ** 2)
    ponta = 1 / (1 + np.exp(-(y - linha) * 60))
    cama = mistura(cama, [.985, .905, .865], ponta)
    return Image.fromarray((np.clip(cama, 0, 1) * 255).astype(np.uint8))
