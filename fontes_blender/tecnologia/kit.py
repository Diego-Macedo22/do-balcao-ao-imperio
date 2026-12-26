"""Ferramentas dos modelos da loja de tecnologia (produtos.py, moveis.py, oficina.py): as de esportes e umas poucas a mais,
pra tela acesa, teclado, ventoinha e adesivo. Contrato em ESPORTES.md: `pintura` e `detalhe` brancos, resto em `atlas`."""
import pathlib, sys
import numpy as np
AQUI = pathlib.Path(__file__).resolve().parent
sys.path[:0] = [str(AQUI.parents[0] / "estudio"), str(AQUI.parents[0] / "esportes")]
from base import Modelo, RAIZ, contorno, curva, elipse, giro  # noqa: E402,F401

PRETO, GRAFITE, CINZA, PRATA, BRANCO, CREME = "#22242B", "#3D424C", "#777E8A", "#C6CCD4", "#F2F1EC", "#F3E7CF"
OURO, COBRE, VERDE, PLACA, CIANO, ROXO, ROSA, LARANJA, AMARELO, VERMELHO = \
    "#E2AC3C", "#C9793F", "#5FC46B", "#1E6B5C", "#27C4D9", "#7B5BF0", "#F27BB0", "#F08A24", "#F7C531", "#E0453A"
TELA, TELA_CLARA = "#2B4FC9", "#BFF3FF"  # tela acesa: cor viva no atlas, sem textura
LISO = ("#FFFFFF", 0, .6, None)


class Tec(Modelo):
    """Modelo com um tipo de UV a mais: "tela", de 0 a 1 na frente (x, y), pra tela que recebe imagem do jogo."""
    def _uv(self, p, n):
        if p["uv"] != "tela":
            return super()._uv(p, n)
        P = p["P"][p["F"]]
        a, b = p["P"].min(0), p["P"].max(0)
        return np.stack([(P[..., 0] - a[0]) / (b[0] - a[0]), 1 - (P[..., 1] - a[1]) / (b[1] - a[1])], 2)


def cx(m, comp, x, y, z, ch=.003, seg=1, **kw):
    """Caixa pelos limites: x, y e z são (menor, maior)."""
    return m.caixa(comp, [b - a for a, b in (x, y, z)], [(a + b) / 2 for a, b in (x, y, z)], ch=ch, seg=seg, **kw)


def at(m, cor, x, y, z, ch=.003, **kw):
    return cx(m, "atlas", x, y, z, ch=ch, cor=cor, **kw)


def ch_topo(m, comp, x, z, y, cor=None, r=0.0, **kw):
    """Adesivo deitado, virado pra cima. r: canto redondo."""
    pts = [(a + sum(x) / 2, b + sum(z) / 2) for a, b in contorno(x[1] - x[0], z[1] - z[0], r, 2)] if r else [(x[0], z[0]), (x[1], z[0]), (x[1], z[1]), (x[0], z[1])]
    return _face(m, comp, [(a, y, b) for a, b in pts], (0, 1, 0), cor, **kw)


def ch_frente(m, comp, x, y, z, cor=None, r=0.0, lado=1, **kw):
    """Adesivo em pé, virado pra +Z (ou -Z com lado=-1)."""
    pts = [(a + sum(x) / 2, b + sum(y) / 2) for a, b in contorno(x[1] - x[0], y[1] - y[0], r, 2)] if r else [(x[0], y[0]), (x[1], y[0]), (x[1], y[1]), (x[0], y[1])]
    return _face(m, comp, [(a, b, z) for a, b in pts], (0, 0, lado), cor, **kw)


def poli(m, comp, pts, z, cor=None, lado=1, **kw):
    """Desenho livre em pé: polígono (x, y)."""
    return _face(m, comp, [(a, b, z) for a, b in pts], (0, 0, lado), cor, **kw)


def poli_topo(m, comp, pts, y, cor=None, **kw):
    return _face(m, comp, [(a, y, b) for a, b in pts], (0, 1, 0), cor, **kw)


def _face(m, comp, P, n, cor, **kw):
    P = np.array(P, float)
    k = sum(np.cross(P[i - 1] - P[0], P[i] - P[0]) for i in range(2, len(P)))
    f = tuple(range(len(P)))
    return m.malha(comp, P, [f if np.dot(k, n) > 0 else f[::-1]], cor=cor, faz_sombra=False, **kw)


def bola(r, cx_=0, cy=0, n=10, ry=None):
    t = np.arange(n) * 2 * np.pi / n
    return [(cx_ + r * np.cos(a), cy + (ry or r) * np.sin(a)) for a in t]


def move(m, ini, pos=(0, 0, 0), rot=(0, 0, 0), esc=1.0):
    """Escala, gira e leva as peças feitas a partir do índice `ini`."""
    for p in m.pecas[ini:]:
        p["P"] = (p["P"] * esc) @ giro(*rot).T + np.array(pos, float)


def redonda(m, comp, w, h, d, r, base=(0, 0, 0), ch=.003, seg=1, cs=2, **kw):
    """Placa deitada de cantos redondos (largura, altura, fundo)."""
    return m.prisma(comp, contorno(w, d, r, cs), h, base, ch=ch, seg=seg, **kw)


def em_pe(m, comp, w, h, esp, r, base=(0, 0, 0), ch=.003, seg=1, cs=2, **kw):
    """Placa em pé de cantos redondos: `base` é o meio das costas; a frente fica em z + esp."""
    return m.prisma(comp, contorno(w, h, r, cs), esp, base, ch=ch, seg=seg, eixo="z", **kw)


def ventoinha(m, x, y, z, r, cor=PRETO, pa=GRAFITE, luz=None, n=7, moldura=True, fundo=PRETO):
    """Ventoinha vista de cima: moldura quadrada, pás tortas e miolo. y é a altura da boca."""
    if moldura:
        ch_topo(m, "atlas", (x - r * 1.12, x + r * 1.12), (z - r * 1.12, z + r * 1.12), y, cor, r=r * .25)
    poli_topo(m, "atlas", bola(r, x, z, 14), y + .0006, luz or fundo)
    if luz:
        poli_topo(m, "atlas", bola(r * .9, x, z, 14), y + .0010, fundo)
    P, F = [], []
    for k in range(n):
        a = 2 * np.pi * k / n
        for t, q, h in ((0, .28, .0016), (.55, .30, .0016), (.95, .84, .0040), (.42, .86, .0016)):
            P.append((x + r * q * np.cos(a + t), y + h, z + r * q * np.sin(a + t)))
        F.append((4 * k + 3, 4 * k + 2, 4 * k + 1, 4 * k))
    m.malha("atlas", P, F, cor=pa, faz_sombra=False)
    poli_topo(m, "atlas", bola(r * .30, x, z, 8), y + .0045, cor if cor != PRETO else GRAFITE)
    poli_topo(m, "atlas", bola(r * .15, x, z, 6), y + .0050, luz or PRATA)


def exporta(m, teto, tam=None, centro=True):
    """Assenta no chão e no centro, confere a medida e o teto de triângulos."""
    T = np.concatenate([p["P"] for p in m.pecas])
    a, b = T.min(0), T.max(0)
    if centro:
        c = np.array([(a[0] + b[0]) / 2, a[1], (a[2] + b[2]) / 2])
        for p in m.pecas:
            p["P"] = p["P"] - c
        for k in m.pivos:
            m.pivos[k] = m.pivos[k] - c
    tri = m.exportar()
    if tri > teto:
        print(f"   !!! teto {teto}")
    return b - a
