#!/usr/bin/env python3
"""Texturas da sujeira do Dia 0: teia.png, mofo.png e mancha_chao.png (512 px, centradas, borda 100%
transparente, cor sangrada por baixo do alpha para não aparecer halo branco no filtro).
Uso: python3 fontes_blender/dia0_sujeira.py     (precisa de numpy e Pillow)

Regra de leitura: toda sujeira tem um tom ESCURO e um CLARO na mesma peça, então sempre um dos dois
contrasta com o fundo (parede creme, lambril verde, azulejo, piso claro ou escuro)."""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "texturas", "dia0")
N = 1024  # desenha em 1024 e reduz para 512
F = 512
rng = np.random.default_rng(2026)
Y, X = np.mgrid[0:N, 0:N] / (N - 1.0)


def cor(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float) / 255.0


def ruido(celulas, oitavas=4):
    """Ruído fractal suave 0..1."""
    t, peso, soma = np.zeros((N, N)), 1.0, 0.0
    for _ in range(oitavas):
        im = Image.fromarray(rng.random((celulas + 3, celulas + 3)).astype(np.float32))
        t += peso * np.asarray(im.resize((N, N), Image.BICUBIC))
        soma += peso
        peso *= 0.5
        celulas *= 2
    t /= soma
    return np.clip((t - t.min()) / (t.max() - t.min()), 0, 1)


def borrar(a, r):
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(r)), float) / 255.0


def passo(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def moldura():
    """0 nas bordas, 1 no miolo: garante a borda transparente."""
    d = np.minimum(np.minimum(X, 1 - X), np.minimum(Y, 1 - Y))
    return passo(0.008, 0.045, d)


def camada(rgb, a, rgb2, a2):
    """Põe a camada 2 por cima da 1 (alpha normal)."""
    fora = a2 + a * (1 - a2)
    m = np.where(fora > 1e-4, a2 / np.maximum(fora, 1e-4), 1.0)[..., None]
    return rgb * (1 - m) + rgb2 * m, fora


def salvar(nome, rgb, a):
    a = a * moldura()
    # reduz pré-multiplicado e sangra a cor para fora do alpha
    pre = np.dstack([rgb * a[..., None], a])
    ps = [np.asarray(Image.fromarray(pre[..., i].astype(np.float32)).resize((F, F), Image.BOX)) for i in range(4)]
    al = ps[3]
    soma, peso = np.dstack(ps[:3]).copy(), al.copy()
    for r in (2, 6, 16, 48, 140):
        falta = np.clip(1 - peso * 12, 0, 1)
        g = [np.asarray(Image.fromarray(c.astype(np.float32)).resize((max(2, F // r),) * 2, Image.BOX)
                        .resize((F, F), Image.BILINEAR)) for c in (ps[0], ps[1], ps[2], al)]
        soma += np.dstack(g[:3]) * falta[..., None]
        peso += g[3] * falta
    c = soma / np.maximum(peso, 1e-5)[..., None]
    fim = np.dstack([np.clip(c, 0, 1), np.where(al < 0.012, 0, al)])
    Image.fromarray((fim * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(SAIDA, nome), optimize=True)
    print(nome, "alpha médio %.2f" % al.mean())


# ------------------------------------------------------------------ teia
def teia():
    """Teia de quina de teto: miolo denso em cima, no meio (é o fundo do canto); a malha 3D dobra
    os lados para as duas paredes. Véu de poeira escuro por trás + fio claro e grosso por cima."""
    fio = Image.new("L", (N, N), 0)
    grosso = ImageDraw.Draw(fio)
    veu = Image.new("L", (N, N), 0)
    dv = ImageDraw.Draw(veu)
    hub = np.array([0.5, 0.115])
    # âncoras: teto, parede esquerda, barra solta embaixo, parede direita, teto
    anc = [(0.05, 0.05), (0.045, 0.27), (0.06, 0.52), (0.17, 0.80), (0.335, 0.70), (0.50, 0.90),
           (0.655, 0.67), (0.82, 0.83), (0.945, 0.55), (0.955, 0.26), (0.95, 0.05)]
    anc = [np.array(p) for p in anc]

    def linha(d, pts, larg, v):
        pts = [(float(p[0]) * N, float(p[1]) * N) for p in pts]
        d.line(pts, fill=v, width=int(larg), joint="curve")
        for p in (pts[0], pts[-1]):
            d.ellipse([p[0] - larg / 2, p[1] - larg / 2, p[0] + larg / 2, p[1] + larg / 2], fill=v)

    def curva(a, b, puxa):
        m = (a + b) / 2
        m = m + (hub - m) * puxa
        return [a * (1 - t) ** 2 + m * 2 * t * (1 - t) + b * t * t for t in np.linspace(0, 1, 14)]

    aneis = [0.13, 0.22, 0.32, 0.43, 0.55, 0.68, 0.82, 0.95]
    poli = []
    for a, b in zip(anc[:-1], anc[1:]):
        poli += curva(hub + (a - hub) * 0.95, hub + (b - hub) * 0.95, 0.34)
    dv.polygon([(p[0] * N, p[1] * N) for p in poli] + [(hub[0] * N, hub[1] * N)], fill=255)
    for a in anc:
        linha(grosso, [hub, a], 8, 255)
    for i, (a, b) in enumerate(zip(anc[:-1], anc[1:])):
        for k, t in enumerate(aneis):
            if rng.random() < 0.10 and 1 < k < 7:
                continue  # fio arrebentado
            j1, j2 = rng.normal(0, 0.010, 2)
            linha(grosso, curva(hub + (a - hub) * (t + j1), hub + (b - hub) * (t + j2), 0.30), 6 if k < 7 else 8, 235)
    # fios soltos pendurados, com pelotinha de pó
    bolas = []
    for x, y0, y1 in ((0.17, 0.78, 0.93), (0.655, 0.66, 0.90), (0.062, 0.50, 0.66), (0.945, 0.54, 0.74)):
        linha(grosso, [np.array([x + 0.006 * math.sin(t * 7), y0 + (y1 - y0) * t]) for t in np.linspace(0, 1, 10)], 6, 230)
        bolas.append((x + 0.004, y1, 0.017))
    for _ in range(26):  # poeira agarrada nos nós
        i = rng.integers(0, len(anc))
        t = aneis[rng.integers(0, len(aneis))]
        p = hub + (anc[i] - hub) * t
        bolas.append((p[0], p[1], rng.uniform(0.006, 0.014)))
    for x, y, r in bolas:
        grosso.ellipse([(x - r) * N, (y - r * 0.9) * N, (x + r) * N, (y + r * 0.9) * N], fill=255)
    fio = np.asarray(fio, float) / 255
    veu = borrar(np.asarray(veu, float) / 255, 9)
    n = ruido(7)
    perto = np.exp(-(((X - hub[0]) / 0.30) ** 2 + ((Y - 0.17) / 0.24) ** 2)) * passo(0.03, 0.12, Y)
    # sombra (marrom-café) por trás: véu de pó + contorno macio de cada fio
    contorno = np.clip(borrar(fio, 9) * 1.5, 0, 1)
    contorno_perto = np.clip(borrar(fio, 4) * 1.5, 0, 1)
    sombra = np.clip(veu * (0.30 + 0.22 * n + 0.30 * perto) + 0.42 * contorno + 0.25 * contorno_perto, 0, 0.86)
    rgb = np.ones((N, N, 3)) * cor("#5B493C") + (n[..., None] - 0.5) * 0.10
    # fio claro, um tico irregular
    claro = np.ones((N, N, 3)) * cor("#FBF6EA") * (0.93 + 0.07 * n[..., None])
    rgb, a = camada(rgb, sombra, claro, np.clip(borrar(fio, 1.2) * 1.05, 0, 1) * 0.97)
    # casulo de pó no canto denso
    casulo = passo(0.35, 0.85, perto * (0.72 + 0.6 * ruido(16, 3)))
    rgb, a = camada(rgb, a, np.ones((N, N, 3)) * cor("#D9CFBE"), casulo * 0.55)
    # aranhinha pendurada
    asp = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(asp)
    ax, ay = 0.415 * N, 0.565 * N
    linha(d, [np.array([ax / N, 0.40]), np.array([ax / N, ay / N])], 6, 255)
    for lado in (-1, 1):
        for k, (dx, dy) in enumerate(((44, -46), (60, -16), (60, 24), (42, 58))):
            jx, jy = ax + lado * dx * 0.62, ay + dy * 0.45 - 16
            d.line([(ax, ay), (jx, jy), (ax + lado * dx, ay + dy)], fill=255, width=9, joint="curve")
    d.ellipse([ax - 27, ay - 8, ax + 27, ay + 50], fill=255)
    d.ellipse([ax - 19, ay - 32, ax + 19, ay + 4], fill=255)
    asp = borrar(np.asarray(asp, float) / 255, 1.2)
    rgb, a = camada(rgb, a, np.ones((N, N, 3)) * cor("#F3E7CF"), np.clip(borrar(asp, 6) * 1.6, 0, 1) * 0.75)
    rgb, a = camada(rgb, a, np.ones((N, N, 3)) * cor("#33231B"), asp)
    olhos = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(olhos)
    for lado in (-1, 1):
        d.ellipse([ax + lado * 8 - 6, ay - 22, ax + lado * 8 + 6, ay - 10], fill=255)
    rgb, a = camada(rgb, a, np.ones((N, N, 3)) * cor("#FFF6E8"), np.asarray(olhos, float) / 255)
    salvar("teia.png", rgb, a)


# ------------------------------------------------------------------ mofo
def colonias(lista, amp, n):
    """Altura 0..1 de várias bolotas de borda irregular."""
    h = np.zeros((N, N))
    for x, y, r in lista:
        d = np.hypot(X - x, Y - y) / r + (n - 0.5) * amp
        h = np.maximum(h, np.clip(1 - d, 0, 1))
    return h


def mofo():
    lista = [(0.43, 0.47, 0.235), (0.68, 0.36, 0.15), (0.29, 0.70, 0.14), (0.63, 0.66, 0.185), (0.25, 0.32, 0.10),
             (0.47, 0.80, 0.085), (0.80, 0.55, 0.085), (0.50, 0.19, 0.075)]
    satel = []
    while len(satel) < 26:
        ang, r = rng.uniform(0, math.tau), rng.uniform(0.27, 0.41)
        satel.append((0.5 + math.cos(ang) * r, 0.5 + math.sin(ang) * r, rng.uniform(0.012, 0.042)))
    n1, n2, fino = ruido(7), ruido(18), ruido(70, 2)
    h = np.maximum(colonias(lista, 0.75, n1 * 0.4 + n2 * 0.6) , colonias(satel, 0.6, n2) * 0.45)
    # halo de umidade: mancha amarelada larga com borda de "maré"
    um = colonias([(x, y, r * 1.6) for x, y, r in lista], 0.55, n1)
    halo = passo(0.02, 0.20, um)
    mare = passo(0.02, 0.09, um) * (1 - passo(0.10, 0.24, um))
    rgb = np.ones((N, N, 3)) * cor("#8E7A45") * (0.85 + 0.3 * n2[..., None])
    rgb = rgb * (1 - mare[..., None] * 0.45)
    a = halo * 0.42 + mare * 0.25
    # corpo: verde-garrafa quase preto, borda felpuda clara (menta acinzentado)
    corpo = passo(0.03, 0.12, h + (fino - 0.5) * 0.05)
    tom = np.clip(passo(0.06, 0.55, h) * 0.9 + (n2 - 0.5) * 0.7, 0, 1)[..., None]
    c = cor("#56643F") * (1 - tom) + cor("#1C2320") * tom
    borda = corpo * (1 - passo(0.10, 0.22, h))
    c = c * (1 - borda[..., None] * 0.62) + cor("#C3CBAA") * borda[..., None] * 0.62
    # relevo assado (luz de cima, da esquerda)
    alt = borrar(passo(0.02, 0.6, h) * 0.7 + n2 * 0.18 + fino * 0.12, 4)
    gy, gx = np.gradient(alt)
    luz = np.clip(-(gx * 0.6 + gy) * 26, -0.75, 1.0)[..., None]
    c = np.clip(c * (1 + luz * 0.75) + np.maximum(luz, 0) * 0.07, 0, 1)
    # esporos claros
    esp = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(esp)
    feito = 0
    while feito < 70:
        x, y = rng.uniform(0.15, 0.85, 2)
        if h[int(y * N), int(x * N)] > 0.18:
            r = rng.uniform(3, 9)
            d.ellipse([x * N - r, y * N - r, x * N + r, y * N + r], fill=255)
            feito += 1
    e = borrar(np.asarray(esp, float) / 255, 1.5)
    c = c * (1 - e[..., None] * 0.75) + cor("#C9D6A6") * e[..., None] * 0.75
    rgb, a = camada(rgb, a, c, corpo * 0.96)
    salvar("mofo.png", rgb, a)


# ------------------------------------------------------------------ mancha do chão
def mancha_chao():
    n1, n2, fino = ruido(5), ruido(16), ruido(60, 2)
    lista = [(0.47, 0.50, 0.40), (0.68, 0.60, 0.21), (0.34, 0.33, 0.20), (0.62, 0.33, 0.17)]
    h = colonias(lista, 1.0, n1 * 0.7 + n2 * 0.3)
    pingos = [(0.5 + math.cos(t) * r, 0.5 + math.sin(t) * r, rng.uniform(0.012, 0.036))
              for t, r in zip(rng.uniform(0, math.tau, 16), rng.uniform(0.33, 0.44, 16))]
    h = np.maximum(h, colonias(pingos, 0.5, n2) * 0.28)
    # auréola clara e ressecada por fora (é o que lê no piso escuro)
    fora = passo(0.015, 0.06, h)
    rgb = np.ones((N, N, 3)) * cor("#DCCBA4") * (0.9 + 0.15 * n2[..., None])
    a = fora * 0.62
    # corpo de gordura marrom, com aro mais escuro onde secou
    corpo = passo(0.055, 0.12, h + (fino - 0.5) * 0.03)
    aro = corpo * (1 - passo(0.12, 0.22, h))
    aro2 = np.exp(-((h - 0.36) / 0.028) ** 2) * 0.6
    tom = np.clip(0.30 + 0.45 * n2 + 0.5 * aro + aro2 * 0.6, 0, 1)[..., None]
    c = cor("#7A5638") * (1 - tom) + cor("#33221A") * tom
    c = c * (1 + (fino[..., None] - 0.5) * 0.35)
    # riscos secos de sapato/arrasto
    risco = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(risco)
    for i in range(9):  # arcos de quem já tentou esfregar
        q = (0.09 + i * 0.028) * N
        d.arc([0.40 * N - q, 0.62 * N - q * 0.8, 0.40 * N + q, 0.62 * N + q * 0.8], 215, 330, fill=255, width=7 + i % 3 * 5)
    r = borrar(np.asarray(risco, float) / 255, 3) * passo(0.35, 0.7, n2 + 0.15)
    c = c * (1 - r[..., None] * 0.30) + cor("#A98960") * r[..., None] * 0.30
    rgb, a = camada(rgb, a, np.clip(c, 0, 1), corpo * (0.80 + 0.14 * aro))
    # migalhas grudadas
    g = Image.new("L", (N, N), 0)
    d = ImageDraw.Draw(g)
    for _ in range(34):
        t, q = rng.uniform(0, math.tau), rng.uniform(0, 0.3)
        x, y, s = (0.5 + math.cos(t) * q) * N, (0.5 + math.sin(t) * q) * N, rng.uniform(4, 10)
        d.polygon([(x + s * math.cos(u + t), y + s * math.sin(u + t)) for u in (0, 1.4, 2.9, 4.4)], fill=255)
    m = borrar(np.asarray(g, float) / 255, 1)
    rgb, a = camada(rgb, a, np.ones((N, N, 3)) * cor("#C99A5E"), m * 0.85)
    salvar("mancha_chao.png", rgb, a)


if __name__ == "__main__":
    teia()
    mofo()
    mancha_chao()
