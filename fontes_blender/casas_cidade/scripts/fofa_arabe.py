import math
from lib import begin_item, CTX, plain, group
from cfofo import *


def anel(g, nome, w, d, h, t, z, mat, r=0.06):
    R(nome, (w, t, h), (0, -d / 2 + t / 2, z + h / 2), mat, r=r, seg=1, g=g)
    R(nome, (w, t, h), (0, d / 2 - t / 2, z + h / 2), mat, r=r, seg=1, g=g)
    R(nome, (t, d - 2 * t + 0.02, h), (-w / 2 + t / 2, 0, z + h / 2), mat, r=r, seg=1, g=g)
    R(nome, (t, d - 2 * t + 0.02, h), (w / 2 - t / 2, 0, z + h / 2), mat, r=r, seg=1, g=g)


def toldinho(g, nome, x, z, w, telha, telha_e, sup):
    a = 0.5
    R(nome, (w, 0.7, 0.1), (x, -0.32, z), telha, r=0.04, seg=1, rot=(a, 0, 0), g=g)
    for k in range(int(w / 0.18)):
        RC(nome + '_c', 0.05, 0.66, (x - w / 2 + 0.12 + k * 0.18, -0.32, z + 0.06), telha_e, verts=6, rot=(PI / 2 - a, 0, 0), g=g, det=True, bev=0.02)
    for s in (-1, 1):
        R(nome + '_s', (0.08, 0.5, 0.08), (x + s * (w / 2 - 0.1), -0.25, z - 0.2), sup, r=0.02, seg=1, rot=(-0.6, 0, 0), g=g, det=True)


def arabe():
    root = begin_item('casa_arabe', CTX['bcol'])
    branco = suave('ar_branco', '#FFF6E8', 0.05, 2.6, 0.85)
    azul = suave('ar_azul', '#5B8EE0', 0.06, 2.4, 0.85)
    azul_e = suave('ar_azul_e', '#3F6FC2', 0.06, 2.2, 0.6)
    azul_c = suave('ar_azul_c', '#A9C8F2', 0.05, 2.4, 0.85)
    telha = suave('ar_telha', '#C8653F', 0.08, 2.0)
    telha_e = suave('ar_telha_e', '#A8512F', 0.07, 2.0)
    madeira_m = suave('ar_madeira', '#9A6440', 0.08, 2.0)
    vidro = plain('ar_vidro', '#3E5560', 0.2)
    ferro = plain('ar_ferro', '#4A3428', 0.5)
    amarelo = plain('ar_amarelo', '#F2C14E', 0.5)
    folha = suave('ar_folha', '#6FAE5E', 0.08, 2.5)
    folha2 = suave('ar_folha2', '#5C9A55', 0.08, 2.5)
    flor1 = plain('ar_flor1', '#E4572E', 0.6)
    flor2 = plain('ar_flor2', '#F2A1B5', 0.6)
    W, D = 7.2, 6.4
    Hp = 2.6
    z0 = 0.25
    H = 3 * Hp
    R('base', (W + 0.3, D + 0.3, z0), (0, 0, z0 / 2), azul_c, r=0.1, g=root)
    R('corpo', (W, D, H), (0, 0, z0 + H / 2), branco, r=0.14, g=root)
    R('barra', (W + 0.06, D + 0.06, 2.4), (0, 0, z0 + 1.2), azul, r=0.12, g=root)
    zt = z0 + H
    R('terraco', (W - 0.1, D - 0.1, 0.1), (0, 0, zt), azul_c, r=0.04, seg=1, g=root)
    anel(root, 'parapeito', W + 0.12, D + 0.12, 0.75, 0.3, zt - 0.05, branco, r=0.1)
    anel(root, 'topo', W + 0.24, D + 0.24, 0.12, 0.42, zt + 0.66, azul_c)
    for sx in (-1, 1):
        for sy in (-1, 1):
            R('ameia', (0.5, 0.5, 0.4), (sx * (W / 2 - 0.15), sy * (D / 2 - 0.15), zt + 0.95), branco, r=0.18, seg=1, g=root)
    R('cobertura', (2.4, 2.0, 2.0), (-1.8, 1.4, zt + 1.0), branco, r=0.2, g=root)
    R('cob_topo', (2.6, 2.2, 0.12), (-1.8, 1.4, zt + 2.04), azul_c, r=0.05, seg=1, g=root)
    fc = face('cob_f', (-1.8, 1.4 - 1.0, 0), 0, g=root)
    porta(fc, 'porta_cob', 0, 0.85, 1.75, azul_e, azul_e, ferro, arco=True, tabuas=2, z0=zt, mol=0.1)
    fr = face('frente', (0, -D / 2, 0), 0, g=root)
    for k, zz in enumerate((z0 + Hp + 0.6, z0 + 2 * Hp + 0.55)):
        for x in (-2.1, 0.0, 2.1):
            janela(fr, 'jf%d' % k, x, zz, 0.75, 1.0, azul_e, vidro, cruz=branco, arco=True, nx=2, ny=2, mol=0.14)
            toldinho(fr, 'told%d' % k, x, zz + 1.68, 1.35, telha, telha_e, madeira_m)
    porta(fr, 'porta', -1.6, 1.1, 2.1, azul_e, azul_e, amarelo, arco=True, tabuas=3, z0=z0, mol=0.16)
    toldinho(fr, 'told_p', -1.6, z0 + 2.6, 1.7, telha, telha_e, madeira_m)
    janela(fr, 'jf_t', 1.9, z0 + 0.9, 0.7, 0.9, azul_e, vidro, cruz=branco, arco=True, nx=2, ny=2, mol=0.14)
    for k in range(3):
        R('degrau', (1.8 - k * 0.2, 0.36, 0.17), (-1.6, -D / 2 - 0.55 + k * 0.18, z0 - 0.08 + k * 0.17), azul_c, r=0.05, seg=1, g=root)
    for nome, sx in (('esq', -1), ('dir', 1)):
        f = face(nome, (sx * W / 2, 0, 0), sx * PI / 2, g=root)
        for k, zz in enumerate((z0 + Hp + 0.6, z0 + 2 * Hp + 0.55)):
            for x in (0.0,):
                janela(f, 'jl%d' % k + nome, x, zz, 0.65, 0.9, azul_e, vidro, cruz=branco, arco=True, nx=2, ny=2, mol=0.13)
    tr = face('tras', (0, D / 2, 0), PI, g=root)
    for k, zz in enumerate((z0 + Hp + 0.6,)):
        for x in (-1.6, 1.6):
            janela(tr, 'jt%d' % k, x, zz, 0.7, 0.95, azul_e, vidro, cruz=branco, arco=True, nx=2, ny=2, mol=0.13)
    for x, c in ((-3.0, flor1), (0.0, flor2), (2.9, flor1)):
        RC('vaso', 0.24, 0.42, (x, -D / 2 - 0.35, z0 + 0.21), azul_e if x else telha, verts=8, r2=0.18, g=root, bev=0.05)
        arbusto(root, 'vaso_pl', (x, -D / 2 - 0.35, z0 + 0.58), 0.3, folha, (c,), seed=int(abs(x) * 3) + 1)
    arbusto(root, 'arb', (W / 2 + 0.2, D / 2 - 0.8, 0.4), 0.55, folha2, None)
    return root


ITENS = [('casa_arabe', arabe, 5000, 1024)]
