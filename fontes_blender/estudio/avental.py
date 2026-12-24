"""Avental dos funcionários: peitilho, alças que cruzam nas costas, saia com caimento, bolso, bainha e laço.
Sai no espaço do corpo Kenney (já em metros); src/funcionario/avental.gd costura nos ossos e pinta por função.
Uso: /root/ferr/bl/bin/python fontes_blender/estudio/avental.py"""
import numpy as np
from base import Modelo
from salao import suave

CZ = -.045  # meio do tronco


def medidas(y):
    return np.interp(y, [.08, .20, .30, .36, .45, .60], [.320, .312, .300, .290, .250, .228]), np.interp(y, [.08, .20, .30, .36, .45, .60], [.300, .290, .276, .270, .262, .256])


def volta(ang, y, fora=0.0):
    """Ponto na pele do avental: ang em graus a partir da frente (positivo pro +X). O tronco é quase uma caixa."""
    a, b = medidas(y)
    t = np.radians(ang)
    s, c = np.sin(t), np.cos(t)
    r = (abs(s / (a + fora)) ** 4.5 + abs(c / (b + fora)) ** 4.5) ** (-1 / 4.5)
    return np.array([s * r, y, CZ + c * r])


def frente(x, y, fora=0.0):
    a, b = medidas(y)
    return np.array([x, y, CZ + (b + fora) * (1 - min(abs(x) / (a + fora), 1) ** 4.5) ** (1 / 4.5)])


def fita(m, comp, pts, larg, esp=.008, **kw):
    """Tira de pano ao longo dos pontos, com a largura deitada em X."""
    P = suave(pts, 4)
    n = len(P) - 1
    m.grade(comp, lambda u, v: P[int(round(v * n))] + [(u - .5) * larg, 0, 0], 1, n, esp=esp, lim=60, **kw)


def avental(id, barra):
    m = Modelo(id, f"assets/modelos/personagens/{id}.glb", {"pintura": ("#FFFFFF", 0.0, .85, None), "detalhe": ("#FFFFFF", 0.0, .8, None)},
               alcance=.06, sombra=.55, chao=False)
    abre = 104
    cint = .350
    def prega(ang, k):  # ondas que nascem na cintura e abrem na barra
        return k ** 1.3 * (.014 + .009 * np.cos(np.radians(ang) * 5))
    def saia(u, v, fora=0.0):
        ang = (u * 2 - 1) * abre * (1 - .10 * v ** 2)  # a barra fecha um pouco atrás: canto arredondado
        k = v
        y = cint - v * (cint - barra) + .012 * k * abs(u * 2 - 1) ** 3
        return volta(ang, y, prega(ang, k) + fora)
    m.grade("pintura", lambda u, v: saia(u, 1 - v), 26, 5, esp=.010, lim=70)
    # bainha: faixa costurada na barra
    f = .026 / (cint - barra)
    m.grade("detalhe", lambda u, v: saia(u, 1.006 - v * f, .005), 26, 1, esp=.018, lim=50)
    # peitilho, mais estreito em cima
    topo = .560
    meia = lambda y: np.interp(y, [cint, .43, topo], [.165, .125, .112])
    def peito(u, v, fora=0.0):
        y = cint - .01 + v * (topo - cint + .01)
        k = u * 2 - 1
        return frente(k * meia(y), y - .010 * v * (1 - k * k), fora + .004 * (1 - k * k))
    m.grade("pintura", peito, 10, 5, esp=.010, lim=60)
    m.grade("detalhe", lambda u, v: peito(u, .90 + .11 * v, .005), 10, 1, esp=.018, lim=50)
    # cós amarrado na cintura e laço nas costas
    cos = [volta(a, 0, 0) for a in range(0, 360, 15)]
    n = len(cos)
    S = []
    for y, f0 in ((cint - .016, .001), (cint - .012, .010), (cint + .012, .010), (cint + .016, .001)):
        S.append([volta(i * 360 / n, y, f0) for i in range(n)])
    m.loft("detalhe", S, tampas=(False, False), lim=50)
    tras = volta(180, cint, .012)
    for s in (-1, 1):
        laco = [tras + [s * x, y, -z] for x, y, z in ((.010, 0, .008), (.055, .040, .020), (.100, .040, .022), (.112, .006, .020), (.090, -.022, .020), (.045, -.012, .016), (.010, 0, .008))]
        C = suave(laco, 2)
        m.grade("detalhe", lambda u, v, C=C: C[int(round(v * (len(C) - 1)))] + [0, 0, (u - .5) * .030], 1, len(C) - 1, esp=.007, lim=70)
        fita(m, "detalhe", [tras + [s * .008, -.004, -.006], tras + [s * .030, -.055, -.022], tras + [s * .044, -.115, -.024]], .026)
    m.caixa("detalhe", (.032, .030, .024), tras + [0, 0, -.010], ch=.008)
    # alças: do peitilho por cima do ombro, cruzando nas costas até o cós
    for s in (-1, 1):
        fita(m, "detalhe", [frente(s * .098, .535, .008), frente(s * .102, .585, .006), [s * .110, .634, .150], [s * .118, .660, .03], [s * .112, .660, -.09], [s * .095, .640, -.232],
                            volta(180 - s * 14, .56, .010) * [1, 1, 1], volta(180 + s * 4, .47, .012 + .004 * s), volta(180 + s * 22, .365, .010)], .030)
    # bolso na frente, com a boca virada
    def bolso(u, v, fora=.010):
        k = u * 2 - 1
        x, y = k * .082 * (1 - .10 * (1 - v)), .232 + v * .082 - (.012 * abs(k) ** 3 * (1 - v) * -1)
        p = frente(x, y)
        d = (cint - y) / (cint - barra)
        ang = np.degrees(np.arctan2(p[0], p[2] - CZ))
        p[2] += prega(ang, d) + fora + .010 * (1 - k * k) * v  # a boca abre um pouquinho
        return p
    m.grade("pintura", bolso, 8, 3, esp=.012, lim=50, tom=.93)
    m.grade("detalhe", lambda u, v: bolso(u, .80 + .24 * v, .015), 8, 1, esp=.016, lim=50)
    m.exportar("pesos")


avental("avental_curto", .165)
avental("avental_longo", .085)
