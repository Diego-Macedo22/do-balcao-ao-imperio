import math
from lib import begin_item, CTX, plain, group
from cfofo import *


def vigas(g, nome, x0, x1, z0, z1, mat, n=3, diag=True, larg=0.16):
    R(nome + '_b', (x1 - x0, 0.06, larg), ((x0 + x1) / 2, -0.03, z0 + larg / 2), mat, r=0.03, seg=1, g=g, det=True)
    R(nome + '_t', (x1 - x0, 0.06, larg), ((x0 + x1) / 2, -0.03, z1 - larg / 2), mat, r=0.03, seg=1, g=g, det=True)
    R(nome + '_m', (x1 - x0, 0.06, larg * 0.8), ((x0 + x1) / 2, -0.03, z0 + 0.62), mat, r=0.03, seg=1, g=g, det=True)
    for i in range(n + 1):
        x = x0 + larg / 2 + i * (x1 - x0 - larg) / n
        R(nome + '_v', (larg, 0.06, z1 - z0), (x, -0.03, (z0 + z1) / 2), mat, r=0.03, seg=1, g=g, det=True)
    if diag:
        h = 0.62
        for i in range(n):
            xa = x0 + larg / 2 + i * (x1 - x0 - larg) / n
            xb = xa + (x1 - x0 - larg) / n
            L = math.hypot(xb - xa, h)
            a = math.atan2(h, xb - xa) * (1 if i % 2 == 0 else -1)
            R(nome + '_d', (L, 0.06, larg * 0.7), ((xa + xb) / 2, -0.03, z0 + h / 2), mat, r=0.03, seg=1, rot=(0, -a, 0), g=g, det=True)


def europeia():
    root = begin_item('casa_europeia', CTX['bcol'])
    reboco = suave('eu_reboco', '#FFF6E8', 0.05, 2.6, 0.85)
    viga = suave('eu_viga', '#C0504D', 0.06, 2.2)
    arenito = suave('eu_arenito', '#D8B98E', 0.1, 1.8, 0.9)
    arenito_e = suave('eu_arenito_e', '#BE9C70', 0.08, 1.8, 0.9)
    telha = suave('eu_telha', '#D0603F', 0.09, 2.0)
    telha_e = suave('eu_telha_e', '#AE4B30', 0.07, 2.0)
    verde = suave('eu_verde', '#4F9E6A', 0.06, 2.2, 0.55)
    porta_c = suave('eu_porta', '#B5463C', 0.06, 2.0)
    vidro = plain('eu_vidro', '#3E5560', 0.2)
    ferro = plain('eu_ferro', '#4A3428', 0.5)
    folha = suave('eu_folha', '#6FAE5E', 0.08, 2.5)
    flor1 = plain('eu_flor1', '#E4572E', 0.6)
    flor2 = plain('eu_flor2', '#FFD166', 0.6)
    flor3 = plain('eu_flor3', '#F2A1B5', 0.6)
    W, D = 6.6, 6.6
    H0, H1, H2 = 2.7, 2.5, 2.4
    j = 0.18
    R('terreo', (W, D, H0), (0, 0, H0 / 2), arenito, r=0.12, g=root)
    R('cornija', (W + 0.2, D + 0.2, 0.2), (0, 0, H0 - 0.05), arenito_e, r=0.07, seg=1, g=root)
    z1 = H0
    R('andar1', (W + 2 * j, D + 2 * j, H1), (0, 0, z1 + 0.1 + H1 / 2), reboco, r=0.1, g=root)
    z2 = z1 + 0.1 + H1
    R('andar2', (W + 4 * j, D + 4 * j, H2), (0, 0, z2 + 0.1 + H2 / 2), reboco, r=0.1, g=root)
    R('soleira2', (W + 4 * j + 0.06, D + 4 * j + 0.06, 0.16), (0, 0, z2 + 0.08), viga, r=0.05, seg=1, g=root)
    R('soleira1', (W + 2 * j + 0.06, D + 2 * j + 0.06, 0.16), (0, 0, z1 + 0.08), viga, r=0.05, seg=1, g=root)
    zt = z2 + 0.1 + H2
    Wt = W + 4 * j
    sub = 4.2
    telhado(root, 'telhado', Wt / 2, Wt, sub, 0.26, 0.4, telha, zt + 0.05, r=0.1, cume=telha_e, lado_beiral=0.35)
    fileiras(root, 'telha_f', Wt / 2, Wt, sub, 0.26, 0.4, telha_e, zt + 0.05, passo=0.3, alt=0.05, lado_beiral=0.35)
    oitao(root, 'oitao_f', Wt / 2, sub, -Wt / 2, zt, reboco, t=0.3)
    oitao_tras(root, 'oitao_t', Wt / 2, sub, Wt / 2, zt, reboco, t=0.3)
    f1 = face('f1', (0, -D / 2 - j, 0), 0, g=root)
    vigas(f1, 'vf1', -W / 2 - j + 0.05, W / 2 + j - 0.05, z1 + 0.15, z2, viga, n=4)
    for x in (-2.0, 0.0, 2.0):
        janela(f1, 'jf1', x, z1 + 0.85, 0.75, 1.1, reboco, vidro, cruz=reboco, nx=2, ny=3, mol=0.12, venez=verde if x != 0 else None)
    floreira(f1, 'flf1', 0.0, z1 + 0.62, 1.1, verde, folha, (flor1, flor3), seed=2)
    f2 = face('f2', (0, -D / 2 - 2 * j, 0), 0, g=root)
    vigas(f2, 'vf2', -W / 2 - 2 * j + 0.05, W / 2 + 2 * j - 0.05, z2 + 0.15, zt, viga, n=4)
    for x in (-2.1, -0.7, 0.7, 2.1):
        janela(f2, 'jf2', x, z2 + 0.8, 0.65, 1.05, reboco, vidro, cruz=reboco, nx=2, ny=3, mol=0.11)
    fg = face('fg', (0, -Wt / 2 - 0.03, 0), 0, g=root)
    R('viga_g1', (Wt - 1.2, 0.06, 0.16), (0, -0.03, zt + 1.4), viga, r=0.03, seg=1, g=fg, det=True)
    R('viga_g2', (Wt - 3.4, 0.06, 0.16), (0, -0.03, zt + 2.8), viga, r=0.03, seg=1, g=fg, det=True)
    R('viga_gv', (0.16, 0.06, 4.0), (0, -0.03, zt + 2.0), viga, r=0.03, seg=1, g=fg, det=True)
    for s in (-1, 1):
        a = math.atan2(sub, Wt / 2)
        R('viga_gd', (math.hypot(Wt / 2, sub) - 0.3, 0.06, 0.18), (s * Wt / 4, -0.03, zt + sub / 2 - 0.1), viga, r=0.03, seg=1, rot=(0, s * a, 0), g=fg, det=True)
    for x in (-1.05, 1.05):
        janela(fg, 'jg', x, zt + 0.35, 0.6, 0.8, reboco, vidro, cruz=reboco, nx=2, ny=2, mol=0.1)
    janela(fg, 'jg2', 0, zt + 1.75, 0.5, 0.7, reboco, vidro, cruz=reboco, nx=1, ny=2, mol=0.1)
    fr = face('frente', (0, -D / 2, 0), 0, g=root)
    porta(fr, 'porta', -1.2, 1.5, 2.3, arenito_e, porta_c, ferro, arco=True, tabuas=4, mol=0.2)
    janela(fr, 'jf0', 1.7, 1.0, 0.9, 1.0, arenito_e, vidro, cruz=reboco, nx=2, ny=2, mol=0.16, peit=arenito_e)
    for k in range(6):
        for i in range(5):
            if (k + i) % 2 == 0:
                R('pedra_f', (1.1, 0.03, 0.38), (-W / 2 + 0.7 + i * 1.3 + (0.3 if k % 2 else 0), -0.01, 0.25 + k * 0.42), arenito_e, r=0.03, seg=1, g=fr, det=True)
    for nome, sx in (('esq', -1), ('dir', 1)):
        f = face(nome, (sx * W / 2, 0, 0), sx * PI / 2, g=root)
        janela(f, 'jl0_' + nome, 0, 1.0, 0.8, 1.0, arenito_e, vidro, cruz=reboco, nx=2, ny=2, mol=0.14)
        fa = face(nome + '1', (sx * (W / 2 + j), 0, 0), sx * PI / 2, g=root)
        vigas(fa, 'vl1' + nome, -D / 2 - j + 0.05, D / 2 + j - 0.05, z1 + 0.15, z2, viga, n=4)
        for x in (-1.6, 1.6):
            janela(fa, 'jl1_' + nome, x, z1 + 0.85, 0.7, 1.05, reboco, vidro, cruz=reboco, nx=2, ny=3, mol=0.11)
        fb = face(nome + '2', (sx * (W / 2 + 2 * j), 0, 0), sx * PI / 2, g=root)
        vigas(fb, 'vl2' + nome, -D / 2 - 2 * j + 0.05, D / 2 + 2 * j - 0.05, z2 + 0.15, zt, viga, n=4)
        janela(fb, 'jl2_' + nome, 0, z2 + 0.8, 0.7, 1.0, reboco, vidro, cruz=reboco, nx=2, ny=3, mol=0.11)
    tr = face('tras', (0, D / 2 + j, 0), PI, g=root)
    vigas(tr, 'vt1', -W / 2 - j + 0.05, W / 2 + j - 0.05, z1 + 0.15, z2, viga, n=4)
    for x in (-1.5, 1.5):
        janela(tr, 'jt', x, z1 + 0.85, 0.75, 1.05, reboco, vidro, cruz=reboco, nx=2, ny=3, mol=0.11)
    R('degrau', (2.3, 0.6, 0.18), (-1.2, -D / 2 - 0.3, 0.09), arenito_e, r=0.06, g=root)
    arbusto(root, 'arb', (-W / 2 - 0.1, -D / 2 - 0.5, 0.4), 0.55, folha, (flor3, flor2), seed=2)
    arbusto(root, 'arb2', (W / 2 + 0.1, -D / 2 - 0.4, 0.35), 0.5, folha, (flor1,), seed=6)
    RC('lampiao_b', 0.05, 0.5, (0.35, -D / 2 - 0.25, 2.35), ferro, verts=6, rot=(PI / 2, 0, 0), g=root, det=True)
    RC('lampiao', 0.14, 0.32, (0.35, -D / 2 - 0.5, 2.2), flor2, verts=6, g=root, bev=0.04)
    return root


ITENS = [('casa_europeia', europeia, 5000, 1024)]
