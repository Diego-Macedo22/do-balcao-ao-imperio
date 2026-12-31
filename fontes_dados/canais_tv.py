#!/usr/bin/env python3
"""Canais de TV dos ramos: 8 quadros de 320x200 lado a lado em assets/texturas/tv_loja_<ramo>_quadros.png. Sem letra nenhuma
(o jogo tem 3 idiomas). python3 fontes_dados/canais_tv.py"""
import math
import os
from PIL import Image, ImageDraw

W, H, N, K = 320, 200, 8, 3
SAIDA = os.path.join(os.path.dirname(__file__), '..', 'assets', 'texturas')


class Q:
    """Um quadro, desenhado em 3x e reduzido."""

    def __init__(self, cima, baixo):
        self.im = Image.new('RGB', (W * K, H * K))
        self.d = ImageDraw.Draw(self.im)
        a, b = [tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) for c in (cima, baixo)]
        for y in range(H * K):
            t = y / (H * K)
            self.d.line([(0, y), (W * K, y)], fill=tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3)))

    def r(self, x, y, w, h, cor, raio=0):
        self.d.rounded_rectangle([x * K, y * K, (x + w) * K, (y + h) * K], raio * K, fill=cor)

    def c(self, x, y, r, cor, borda=None):
        self.d.ellipse([(x - r) * K, (y - r) * K, (x + r) * K, (y + r) * K], fill=cor, outline=borda, width=2 * K)

    def e(self, x, y, rx, ry, cor):
        self.d.ellipse([(x - rx) * K, (y - ry) * K, (x + rx) * K, (y + ry) * K], fill=cor)

    def p(self, pts, cor):
        self.d.polygon([(x * K, y * K) for x, y in pts], fill=cor)

    def l(self, pts, cor, g=3):
        self.d.line([(x * K, y * K) for x, y in pts], fill=cor, width=int(g * K), joint='curve')

    def pronto(self):
        return self.im.resize((W, H), Image.LANCZOS)


def lanchonete(t):
    """O hambúrguer se monta e pula."""
    q = Q('#FFC861', '#F2733D')
    for k in range(12):
        a = math.tau * (k / 12 + t / 24)
        q.p([(160, 100), (160 + 260 * math.cos(a), 100 + 260 * math.sin(a)), (160 + 260 * math.cos(a + .26), 100 + 260 * math.sin(a + .26))], '#FFB94A')
    alt = 6 * abs(math.sin(math.pi * t / 4))
    camadas = [(150, 26, 100, '#D98A3D'), (132, 14, 112, '#6B3A24'), (120, 9, 118, '#FFD23F'), (110, 12, 122, '#6DB84B'), (100, 10, 104, '#E2473B')]
    for i, (y, h, w, cor) in enumerate(camadas):
        q.r(160 - w / 2, y - alt * (i + 1) * .8, w, h, cor, 6)
    y = 70 - alt * 5.4
    q.d.pieslice([(104) * K, (y - 6) * K, (216) * K, (y + 70) * K], 180, 360, fill='#E39A4A')
    for x, z in ((130, 16), (150, 8), (172, 7), (190, 17), (160, 22)):
        q.e(x, y + z, 4, 2.4, '#FFF1D0')
    return q


def esportes(t):
    """Cobrança de falta: a bola faz a curva e estufa a rede."""
    q = Q('#7CC4F2', '#CDEBFA')
    q.r(0, 128, W, 80, '#4FA052')
    q.r(0, 150, W, 12, '#5BB05E')
    q.r(0, 178, W, 12, '#5BB05E')
    f = min(t / 5, 1)
    puxa = 10 if t >= 5 else 0
    for x in range(96, 226, 13):
        q.l([(x, 50), (x + (puxa if 150 < x < 215 else 0) * .4, 90 - puxa * .6), (x, 128)], '#EAF6FF', 1)
    for y in range(58, 128, 13):
        q.l([(92, y), (228, y)], '#EAF6FF', 1)
    q.l([(90, 130), (90, 48), (230, 48), (230, 130)], '#FFFFFF', 5)
    gx = 150 - 34 * f  # o goleiro pula pro lado errado
    gy = 100 - 14 * math.sin(math.pi * f)
    q.r(gx - 9, gy, 18, 24, '#F2B33D', 4)
    q.c(gx, gy - 7, 8, '#B5714A')
    q.l([(gx - 8, gy + 4), (gx - 24, gy - 8)], '#F2B33D', 6)
    q.l([(gx + 8, gy + 4), (gx + 20, gy - 10)], '#F2B33D', 6)
    bx, by, r = 60 + 140 * f, 186 - 116 * f - 26 * math.sin(math.pi * f), 15 - 7 * f
    q.c(bx, by, r, '#FFFFFF', '#23262E')
    q.c(bx, by, r * .38, '#23262E')
    if t >= 5:
        for k in range(18):
            x, y = (k * 53 + t * 9) % W, (k * 37 + t * 22) % 120
            q.r(x, y, 7, 5, ('#D9402F', '#FFD43B', '#2F7FD6')[k % 3], 1)
    return q


def tecnologia(t):
    """Um aparelho girando com luz, e as barras de som dançando."""
    q = Q('#14122E', '#33246B')
    for k in range(9):
        y = 128 + k * k * 1.15
        q.l([(0, y), (W, y)], '#5B45B8', 1)
    for k in range(-8, 9):
        q.l([(160 + k * 12, 128), (160 + k * 60, 200)], '#5B45B8', 1)
    lar = abs(math.cos(math.pi * t / 8)) * 52 + 8
    q.e(160, 146, 62, 10, '#241A52')
    q.r(160 - lar / 2 - 3, 27, lar + 6, 112, '#2FC4D0', 10)
    q.r(160 - lar / 2, 30, lar, 106, '#0E1020', 8)
    if lar > 20:
        for i, cor in enumerate(('#FF7A59', '#FFD43B', '#58D38C', '#6D8BFF')):
            q.r(160 - lar / 2 + 6 + (i % 2) * (lar / 2 - 4), 44 + (i // 2) * 34, lar / 2 - 9, 26, cor, 5)
    for lado in (0, 1):
        for k in range(6):
            h = 14 + 46 * abs(math.sin(math.tau * (t / 8 + k * .17 + lado * .1)))
            x = 22 + k * 14 if lado == 0 else W - 32 - k * 14
            q.r(x, 124 - h, 9, h, ('#FF5FA2', '#2FC4D0', '#FFD43B')[k % 3], 3)
    return q


def geek(t):
    """Jogo de plataforma: o herói pula, pega a estrela, e o dragão acompanha."""
    q = Q('#2B2356', '#7A3E9D')
    for k in range(16):
        q.r((k * 71 - t * 3) % W, (k * 43) % 100, 3, 3, '#FFF2C9')
    q.c(258, 44, 22, '#FFE08A')
    for k in range(6):
        x = (k * 64 - t * 8) % 384 - 64
        q.r(x, 160, 62, 40, '#3E8A5E', 3)
        q.r(x, 160, 62, 10, '#63C77F', 3)
        q.r(x + 14, 178, 12, 8, '#2E6B49', 2)
    y = 142 - 62 * math.sin(math.pi * t / 7)
    q.r(88, y - 26, 26, 26, '#2F7FD6', 3)
    q.r(90, y - 46, 22, 20, '#F7D3B5', 4)
    q.r(88, y - 52, 26, 10, '#D9402F', 3)
    q.p([(88, y - 24), (68 - 4 * (t % 2), y - 14), (88, y - 6)], '#D9402F')
    q.r(103, y - 40, 4, 6, '#23262E')
    q.r(89, y, 9, 8, '#23262E', 2)
    q.r(104, y, 9, 8, '#23262E', 2)
    for k in range(3):
        x = 176 + k * 42 - t * 8
        if x > 118:
            yy = 74 + 5 * math.sin(math.tau * t / 8 + k)
            pts = []
            for i in range(10):
                a = -math.pi / 2 + math.pi * i / 5
                r = 12 if i % 2 == 0 else 5.4
                pts.append((x + r * math.cos(a), yy + r * math.sin(a)))
            q.p(pts, '#FFD43B')
    dy = 118 + 6 * math.sin(math.tau * t / 8)
    q.e(262, dy, 28, 20, '#58C27D')
    q.c(236, dy - 14, 14, '#58C27D')
    q.c(231, dy - 17, 3, '#23262E')
    asa = 22 * math.sin(math.tau * t / 4)
    q.p([(258, dy - 8), (290, dy - 30 - asa), (284, dy - 2)], '#F2B33D')
    return q


def roupas(t):
    """Desfile: três looks passam pela passarela, com flashes."""
    q = Q('#3B2140', '#B4567E')
    q.p([(120, 90), (200, 90), (268, 200), (52, 200)], '#F6D9E3')
    q.p([(152, 90), (168, 90), (184, 200), (136, 200)], '#FFFFFF')
    for x in (40, 280):
        q.p([(x, 0), (x + (60 if x < 160 else -60), 120), (x + (20 if x < 160 else -20), 128)], '#C96F96')
    looks = [('#2E8B7A', '#F2D9B0', 0), ('#D9402F', '#23262E', 1), ('#F2B33D', '#3F4F78', 0)]
    i = 0 if t < 3 else 1 if t < 6 else 2
    f = (t - i * 3) / 3
    e = .62 + .55 * f
    x, y = 160 + 5 * math.sin(t * 2.4), 96 + 78 * f
    cor, base, vestido = looks[i]
    passo = 7 * e * (1 if t % 2 else -1)
    q.l([(x - 6 * e, y), (x - 7 * e + passo * .5, y + 28 * e)], '#D9986C' if vestido else base, 8 * e)
    q.l([(x + 6 * e, y), (x + 7 * e - passo * .5, y + 28 * e)], '#D9986C' if vestido else base, 8 * e)
    if vestido:
        q.p([(x - 10 * e, y - 34 * e), (x + 10 * e, y - 34 * e), (x + 25 * e, y + 10 * e), (x - 25 * e, y + 10 * e)], cor)
    else:
        q.r(x - 14 * e, y - 36 * e, 28 * e, 38 * e, cor, 5 * e)
    q.l([(x - 13 * e, y - 30 * e), (x - 21 * e, y - 6 * e)], cor, 7 * e)
    q.l([(x + 13 * e, y - 30 * e), (x + 21 * e, y - 6 * e)], cor, 7 * e)
    q.c(x, y - 48 * e, 12 * e, '#D9986C')
    q.d.pieslice([(x - 13 * e) * K, (y - 62 * e) * K, (x + 13 * e) * K, (y - 37 * e) * K], 180, 360, fill='#2B2730')
    for k in range(8):
        px = 14 + (k % 4) * 24 if k < 4 else 306 - (k % 4) * 24
        q.c(px, 178 + (k % 2) * 8, 13, '#241428')
    for fx, fy, quando in ((38, 150, 1), (286, 146, 4), (64, 138, 6), (262, 160, 2)):
        if t == quando:
            q.p([(fx, fy - 24), (fx + 5, fy - 5), (fx + 24, fy), (fx + 5, fy + 5), (fx, fy + 24), (fx - 5, fy + 5), (fx - 24, fy), (fx - 5, fy - 5)], '#FFFFFF')
    return q


def correios(t):
    """O mapa com a rota sendo feita: a van sai da agência e entrega nas casas."""
    q = Q('#BFE3B4', '#A5D49B')
    q.p([(0, 0), (110, 0), (62, 60), (0, 74)], '#8FC7EA')
    for pts in ([(0, 150), (W, 118)], [(70, 200), (120, 0)], [(210, 200), (238, 0)], [(120, 40), (W, 52)]):
        q.l(pts, '#FFFFFF', 15)
    rota = [(64, 144), (160, 134), (217, 128), (232, 47), (300, 51)]
    q.l(rota, '#FFC93C', 5)
    comp = [math.dist(rota[i], rota[i + 1]) for i in range(4)]
    alvo, i = sum(comp) * t / 7, 0
    while i < 3 and alvo > comp[i]:
        alvo -= comp[i]
        i += 1
    f = min(alvo / comp[i], 1)
    x, y = rota[i][0] + (rota[i + 1][0] - rota[i][0]) * f, rota[i][1] + (rota[i + 1][1] - rota[i][1]) * f
    for hx, hy, cor, quando in ((160, 100, '#E4572E', 2), (262, 98, '#6A4BD8', 4), (296, 20, '#2E8B7A', 7), (34, 112, '#1F4E9C', 0)):
        q.r(hx - 14, hy - 10, 28, 22, '#FFF6E3', 2)
        q.p([(hx - 19, hy - 9), (hx, hy - 27), (hx + 19, hy - 9)], cor)
        q.r(hx - 4, hy, 8, 12, cor, 1)
        if t >= quando:
            q.c(hx + 16, hy - 22, 9, '#2E9D57')
            q.l([(hx + 12, hy - 22), (hx + 15, hy - 18), (hx + 21, hy - 27)], '#FFFFFF', 2.4)
    q.r(x - 19, y - 17, 38, 22, '#FFC93C', 4)
    q.r(x + 7, y - 13, 10, 9, '#BFE3F7', 2)
    q.r(x - 19, y - 5, 38, 5, '#1F4E9C')
    for k in (-10, 11):
        q.c(x + k, y + 6, 5.5, '#23262E')
    return q


def salao(t):
    """Antes e depois: a escova desce, o cabelo arrepiado vira cacho e o espelho aplaude."""
    q = Q('#F4BE98', '#7A2A3F')
    for x in (30, 290):
        for k in range(4):
            q.c(x, 26 + k * 38, 7, '#FFF3E6' if (t + k) % 2 else '#D9A441')
    q.r(88, 14, 144, 160, '#D9A441', 26)
    q.r(96, 22, 128, 144, '#CFE6EC', 20)
    f = min(t / 5, 1)
    for s in (-1, 1):
        for k in range(6):
            y = 74 + k * 14
            arrumado = k / 6 < f
            o = 6 * math.sin(k * 1.7) if arrumado else (11 if k % 2 else -5)
            q.c(160 + s * (34 + o * .6), y, 13 if arrumado else 9, '#A3542E' if arrumado else '#6E4630')
    q.r(130, 128, 60, 40, '#7A2A3F', 12)
    q.c(160, 84, 31, '#D9986C')
    q.d.pieslice([(160 - 35) * K, (84 - 40) * K, (160 + 35) * K, (84 + 26) * K], 180, 360, fill='#A3542E' if t > 2 else '#6E4630')
    for s in (-1, 1):
        q.l([(160 + s * 17, 88), (160 + s * 11, 85 if t > 4 else 88), (160 + s * 6, 88)], '#3A2A2A', 2.6)
        q.c(160 + s * 20, 98, 4.5, '#E8806A')
    q.l([(151, 101), (160, 107 if t > 4 else 102), (169, 101)], '#9E3D3D', 3)
    if t < 5:
        y = 62 + t * 19
        q.r(214, y - 7, 46, 14, '#7A2A3F', 6)
        q.r(200, y - 11, 20, 22, '#FFF3E6', 5)
    else:
        for k in range(5):
            a = k * 1.3 + t
            q.c(160 + 84 * math.cos(a), 86 + 62 * math.sin(a), 4.5, '#FFE9A8')
    return q


if __name__ == '__main__':
    for f in (lanchonete, esportes, tecnologia, geek, roupas, correios, salao):
        folha = Image.new('RGB', (W * N, H))
        for t in range(N):
            folha.paste(f(t).pronto(), (W * t, 0))
        folha.save(os.path.join(SAIDA, 'tv_loja_%s_quadros.png' % f.__name__), optimize=True)
