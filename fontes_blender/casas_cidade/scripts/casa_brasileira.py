import math
from lib import begin_item, CTX, plain, noisy, group
from cbase import *


def brasileira():
    root = begin_item('casa_brasileira', CTX['bcol'])
    cal = noisy('br_cal', '#f4f2ec', '#e4e0d6', scale=2.5, rough=0.9, bump=0)
    verde = plain('br_verde', '#1d5f63', 0.55)
    branco = plain('br_branco', '#f3f2ee', 0.5)
    amarelo = tinta('br_amarelo', '#e1b24a', 0.6)
    vidro = plain('br_vidro', '#e9c46e', 0.4)
    beiral = plain('br_beiral', '#efe6d6', 0.8)
    caibro = plain('br_caibro', '#2b2622', 0.7)
    telha = tinta('br_telha', '#b86a44', 0.8)
    base_t = plain('br_base_t', '#6e3a26', 0.9)
    pedra = noisy('br_pedra', '#8c8378', '#6f675e', scale=3, rough=0.95, bump=0)
    cinza = plain('br_rodape', '#9a968e', 0.9)
    ferro = plain('br_ferro', '#1a1a1a', 0.5, metal=0.5)
    W, D, Hp = 7.6, 8.0, 3.95
    B('paredes', (W, D, Hp), (0, 0, Hp / 2), cal)
    gg, a, Ls = cobertura('telhado', D / 2, W + 0.9, 2.2, 0.14, 0.8, beiral, (0, 0, 4.0), rz=PI / 2)
    oitao('oitao1', D / 2, 2.2, 0.14, a, -W / 2 + 0.01, 0.2, cal, gg)
    oitao('oitao2', D / 2, 2.2, 0.14, a, W / 2 - 0.21, 0.2, cal, gg)
    xw = (D / 2) / math.cos(a)
    for s in (1, -1):
        ga = agua(gg, 'agua', s, a, 2.2)
        base_telhado(ga, 'base_t', Ls, W + 0.9, base_t)
        capa_canal(ga, 'telhas', Ls, W + 0.9, telha, seed=4 + s)
        n = 11
        for i in range(n):
            yy = -W / 2 + 0.3 + i * (W - 0.6) / (n - 1)
            B('caibro', (Ls - xw + 0.1, 0.09, 0.12), (xw - 0.05 + (Ls - xw + 0.1) / 2 - 0.05, yy, -0.14 - 0.06), caibro, g=ga)
        B('testeira', (Ls, 0.04, 0.18), (Ls / 2, -(W + 0.9) / 2 - 0.02, -0.07), beiral, g=ga, det=True)
        B('testeira', (Ls, 0.04, 0.18), (Ls / 2, (W + 0.9) / 2 + 0.02, -0.07), beiral, g=ga, det=True)
    cumeeira(gg, 'cumeeira', W + 0.85, 2.2, telha, r=0.12, verts=10)
    for nm, loc, rz, larg in (('f_fr', (0, -D / 2, 0), 0, W), ('f_tr', (0, D / 2, 0), PI, W),
                              ('f_d', (W / 2, 0, 0), PI / 2, D), ('f_e', (-W / 2, 0, 0), -PI / 2, D)):
        g = face(nm, loc, rz)
        B('rodape', (larg + 0.02, 0.02, 0.22), (0, -0.01, 0.11), cinza, g=g, det=True)
        B('cimalha', (larg + 0.04, 0.06, 0.1), (0, -0.03, Hp - 0.12), branco, g=g, det=True, bev=0.01)
        B('cunhal', (0.14, 0.03, Hp - 0.1), (-larg / 2 + 0.07, -0.015, Hp / 2), branco, g=g, det=True)
        B('cunhal', (0.14, 0.03, Hp - 0.1), (larg / 2 - 0.07, -0.015, Hp / 2), branco, g=g, det=True)

    def jan(g, nm, x):
        janela(g, nm, x, 1.15, 0.86, 1.75, verde, None, nx=1, ny=1, mol=0.13, prof=0.06)
        janela(g, nm + 'i', x, 1.15, 0.86, 1.75, branco, vidro, nx=2, ny=4, mol=0.06, prof=0.062, corpo=False, mfolha=branco, barra=0.045, fd=0.02)
        B(nm + '_ptl', (1.2, 0.1, 0.05), (x, -0.05, 1.0), verde, g=g, det=True, bev=0.008)
    fr = face('frente', (0, -D / 2, 0), 0)
    for i, x in enumerate((-2.8, -1.15, 2.55)):
        jan(fr, 'jan%d' % i, x)
    porta(fr, 'porta', 0.5, 0.15, 1.05, 2.6, verde, amarelo, tabuas=7, mol=0.13)
    B('fechadura', (0.06, 0.05, 0.26), (0.8, -0.1, 1.3), ferro, g=fr, det=True)
    B('numero', (0.14, 0.02, 0.18), (-0.25, -0.01, 1.85), branco, g=fr, det=True)
    B('degrau1', (1.9, 0.55, 0.15), (0.5, -D / 2 - 0.27, 0.075), pedra)
    B('degrau2', (2.6, 0.6, 0.08), (0.5, -D / 2 - 0.8, 0.04), pedra)
    for (nm, loc, rz, xs) in (('lat_d', (W / 2, 0, 0), PI / 2, (-1.5, 1.6)), ('lat_e', (-W / 2, 0, 0), -PI / 2, (-1.6, 1.5)),
                              ('tras', (0, D / 2, 0), PI, (-2.2, 2.2))):
        g = face(nm, loc, rz)
        for k, x in enumerate(xs):
            jan(g, nm + str(k), x)
        if nm == 'tras':
            porta(g, 'porta_tr', 0.0, 0.1, 1.0, 2.5, verde, amarelo, tabuas=6, mol=0.12)
    return root


ITENS = [('casa_brasileira', brasileira, 5000, 1024)]
