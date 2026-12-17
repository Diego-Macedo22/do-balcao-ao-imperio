import math
from lib import begin_item, CTX, plain, group
from cfofo import *


def anel(g, nome, w, d, h, t, z, mat, r=0.06):
    R(nome, (w, t, h), (0, -d / 2 + t / 2, z + h / 2), mat, r=r, seg=1, g=g)
    R(nome, (w, t, h), (0, d / 2 - t / 2, z + h / 2), mat, r=r, seg=1, g=g)
    R(nome, (t, d - 2 * t + 0.02, h), (-w / 2 + t / 2, 0, z + h / 2), mat, r=r, seg=1, g=g)
    R(nome, (t, d - 2 * t + 0.02, h), (w / 2 - t / 2, 0, z + h / 2), mat, r=r, seg=1, g=g)


def grade(g, nome, x, z0, w, h, mat, y=-0.2, passo=0.16):
    n = int(w / passo)
    for i in range(n + 1):
        RC(nome + '_b', 0.025, h, (x - w / 2 + i * w / n, y, z0 + h / 2), mat, verts=6, g=g, det=True, bev=0.01)
    for zz in (z0 + 0.05, z0 + h * 0.5, z0 + h - 0.05):
        R(nome + '_h', (w + 0.08, 0.05, 0.06), (x, y, zz), mat, r=0.02, seg=1, g=g, det=True)
    for k in range(int(w / 0.3)):
        ESF(nome + '_esp', 0.08, (x - w / 2 + 0.15 + k * 0.3, y, z0 + h + 0.06), mat, g=g, det=True, seg=6, aneis=4, esc=(0.5, 0.5, 1.2))


def latina():
    root = begin_item('casa_latina', CTX['bcol'])
    rosa = suave('la_rosa', '#F28CA4', 0.06, 2.4, 0.85)
    rosa_e = suave('la_rosa_e', '#D86A86', 0.06, 2.4)
    azul = suave('la_azul', '#4F8FD8', 0.06, 2.2)
    amarelo = suave('la_amarelo', '#F2C14E', 0.06, 2.0, 0.6)
    creme = suave('la_creme', '#FFF3E2', 0.04, 2.6, 0.7)
    terracota = suave('la_terracota', '#C8653F', 0.07, 2.0)
    piso = suave('la_piso', '#D98A63', 0.08, 1.8)
    madeira_m = suave('la_madeira', '#9A6440', 0.08, 2.0)
    madeira_c = suave('la_madeira_c', '#B98250', 0.08, 2.0)
    ferro = plain('la_ferro', '#4A3428', 0.5)
    vidro = plain('la_vidro', '#3E5560', 0.2)
    folha = suave('la_folha', '#6FAE5E', 0.08, 2.5)
    folha2 = suave('la_folha2', '#5C9A55', 0.08, 2.5)
    buganvilia = plain('la_bug', '#D6338A', 0.6)
    flor2 = plain('la_flor2', '#FFD166', 0.6)
    lamp = plain('la_lamp', '#FFE9A8', 0.4)
    W, D, H = 8.4, 6.8, 3.7
    z0 = 0.2
    R('calcada', (W + 0.6, D + 0.6, z0), (0, 0, z0 / 2), piso, r=0.1, g=root)
    R('corpo', (W, D, H), (0, 0, z0 + H / 2), rosa, r=0.12, g=root)
    R('rodape', (W + 0.06, D + 0.06, 0.45), (0, 0, z0 + 0.22), azul, r=0.1, seg=1, g=root)
    zt = z0 + H
    R('friso', (W + 0.2, D + 0.2, 0.18), (0, 0, zt - 0.35), creme, r=0.06, seg=1, g=root)
    R('laje', (W + 0.1, D + 0.1, 0.12), (0, 0, zt), terracota, r=0.04, seg=1, g=root)
    anel(root, 'platibanda', W + 0.3, D + 0.3, 0.55, 0.32, zt - 0.1, rosa_e)
    anel(root, 'topo_plat', W + 0.45, D + 0.45, 0.14, 0.42, zt + 0.42, creme)
    RC('caixa', 0.55, 0.9, (2.4, 1.6, zt + 0.5), creme, verts=12, g=root, bev=0.12)
    RC('caixa_t', 0.6, 0.12, (2.4, 1.6, zt + 0.98), azul, verts=12, g=root, bev=0.05)
    for x in (-2.8, 0.0, 2.8):
        RC('gargula', 0.11, 0.7, (x, -D / 2 - 0.4, zt + 0.05), terracota, verts=8, rot=(PI / 2, 0, 0), g=root, bev=0.03)
    fr = face('frente', (0, -D / 2, 0), 0, g=root)
    R('mol_porta', (1.9, 0.16, 2.9), (1.8, -0.06, z0 + 1.45), creme, r=0.08, seg=2, g=fr)
    for s in (-1, 1):
        R('folha_p', (0.78, 0.08, 2.6), (1.8 + s * 0.41, -0.16, z0 + 1.3), madeira_m, r=0.04, seg=2, g=fr)
        for k in range(3):
            R('almofada', (0.5, 0.04, 0.62), (1.8 + s * 0.41, -0.21, z0 + 0.5 + k * 0.8), madeira_c, r=0.04, seg=1, g=fr, det=True)
        ESF('macaneta', 0.05, (1.8 + s * 0.1, -0.24, z0 + 1.25), amarelo, g=fr, det=True, seg=6, aneis=4)
    R('mol_jan', (1.6, 0.16, 2.5), (-1.6, -0.06, z0 + 1.75), creme, r=0.08, seg=2, g=fr)
    R('jan', (1.2, 0.04, 2.1), (-1.6, -0.15, z0 + 1.75), madeira_c, r=0.03, seg=1, g=fr)
    R('jan_v', (1.0, 0.03, 1.0), (-1.6, -0.17, z0 + 2.2), vidro, r=0.03, seg=1, g=fr, det=True)
    R('peit', (1.9, 0.5, 0.14), (-1.6, -0.25, z0 + 0.62), creme, r=0.05, seg=1, g=fr)
    grade(fr, 'grade', -1.6, z0 + 0.7, 1.35, 2.15, ferro, y=-0.42)
    R('mol_jan2', (1.3, 0.16, 1.6), (-3.4, -0.06, z0 + 2.0), creme, r=0.08, seg=2, g=fr)
    R('jan2', (0.95, 0.04, 1.25), (-3.4, -0.15, z0 + 2.0), azul, r=0.03, seg=1, g=fr)
    grade(fr, 'grade2', -3.4, z0 + 1.35, 1.05, 1.3, ferro, y=-0.3)
    floreira(fr, 'flf', -3.4, z0 + 1.2, 1.2, terracota, folha, (buganvilia, flor2), seed=3)
    RC('lamp_b', 0.04, 0.4, (0.45, -0.2, z0 + 2.9), ferro, verts=6, rot=(PI / 2, 0, 0), g=fr, det=True)
    ESF('lamp', 0.17, (0.45, -0.42, z0 + 2.8), lamp, g=fr, seg=8, aneis=5, esc=(1, 1, 1.3))
    R('numero', (0.4, 0.04, 0.3), (0.45, -0.03, z0 + 2.2), azul, r=0.05, seg=1, g=fr, det=True)
    for nome, sx in (('esq', -1), ('dir', 1)):
        f = face(nome, (sx * W / 2, 0, 0), sx * PI / 2, g=root)
        R('mol_l' + nome, (1.2, 0.14, 1.5), (0, -0.05, z0 + 2.0), creme, r=0.07, seg=2, g=f)
        R('jan_l' + nome, (0.9, 0.04, 1.2), (0, -0.13, z0 + 2.0), azul, r=0.03, seg=1, g=f)
        grade(f, 'gl' + nome, 0, z0 + 1.4, 0.95, 1.25, ferro, y=-0.28)
    tr = face('tras', (0, D / 2, 0), PI, g=root)
    for x in (-2.0, 2.0):
        R('mol_t', (1.2, 0.14, 1.5), (x, -0.05, z0 + 2.0), creme, r=0.07, seg=2, g=tr)
        R('jan_t', (0.9, 0.04, 1.2), (x, -0.13, z0 + 2.0), azul, r=0.03, seg=1, g=tr)
    RC('tronco', 0.2, 2.4, (W / 2 + 0.9, -D / 2 - 0.9, 1.2), madeira_m, verts=8, r2=0.14, g=root, bev=0.05)
    arbusto(root, 'copa', (W / 2 + 0.9, -D / 2 - 0.9, 3.0), 1.05, folha2, (buganvilia,), seed=5, esc=(1.1, 1.0, 0.75))
    arbusto(root, 'bug', (-W / 2 - 0.1, -D / 2 - 0.35, 0.6), 0.6, folha, (buganvilia, buganvilia, flor2), seed=8, esc=(0.9, 0.7, 1.1))
    for x in (-0.6, 3.2):
        RC('vaso', 0.25, 0.4, (x, -D / 2 - 0.45, z0 + 0.2), terracota, verts=12, r2=0.19, g=root, bev=0.05)
        arbusto(root, 'vaso_pl', (x, -D / 2 - 0.45, z0 + 0.55), 0.28, folha2, (flor2,), seed=int(x * 3) % 5 + 2)
    return root


ITENS = [('casa_latina', latina, 5000, 1024)]
