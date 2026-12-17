import math
from lib import begin_item, CTX, plain
from cfofo import *


def palmeira(g, nome, x, y, h, tronco, folha, coco, seed=1):
    RC(nome + '_tr', 0.2, h, (x, y, h / 2), tronco, verts=8, r2=0.13, g=g, bev=0.05)
    for k in range(1, 5):
        RC(nome + '_anel', 0.2 - 0.07 * k / 5 + 0.03, 0.1, (x, y, h * k / 5), tronco, verts=8, g=g, det=True, bev=0.03)
    n = 7
    for i in range(n):
        a = i * 2 * PI / n + seed * 0.3
        L = 1.5
        c = (x + math.cos(a) * L * 0.7, y + math.sin(a) * L * 0.7, h - 0.05)
        ESF(nome + '_f', 1.0, c, folha, g=g, seg=8, aneis=5, esc=(L, 0.32, 0.07), rot=(0, 0.38, a))
    for i in range(3):
        a = i * 2 * PI / 3
        ESF(nome + '_coco', 0.14, (x + math.cos(a) * 0.18, y + math.sin(a) * 0.18, h - 0.2), coco, g=g, det=True)


def tailandesa():
    root = begin_item('casa_tailandesa', CTX['bcol'])
    madeira_m = suave('ta_madeira', '#A0623F', 0.09, 2.2)
    madeira_c = suave('ta_madeira_c', '#C48A5C', 0.08, 2.2)
    madeira_e = suave('ta_madeira_e', '#6E3E28', 0.07, 2.2)
    telha = suave('ta_telha', '#C9683F', 0.08, 2.0)
    telha_e = suave('ta_telha_e', '#A8512F', 0.06, 2.0)
    ouro = plain('ta_ouro', '#E9B949', 0.4)
    verde = suave('ta_verde', '#4F9E6A', 0.06, 2.2, 0.55)
    pedra = suave('ta_pedra', '#B3AEA4', 0.1, 1.6, 0.9)
    vidro = plain('ta_vidro', '#3E5560', 0.2)
    tronco = suave('ta_tronco', '#9C7A58', 0.1, 2.0)
    folha = suave('ta_folha', '#6FAE5E', 0.08, 2.5)
    folha2 = suave('ta_folha2', '#5C9A55', 0.08, 2.5)
    coco = plain('ta_coco', '#8A6A3A', 0.6)
    flor = plain('ta_flor', '#F2A1B5', 0.6)
    flor2 = plain('ta_flor2', '#E4572E', 0.6)
    W, D, H = 5.8, 5.0, 2.7
    Hs = 1.9
    Pw, Pd = W + 1.0, D + 2.4
    yp = -0.9
    for ix in (-1, 0, 1):
        for iy in (-1, 0, 1):
            x, y = ix * (Pw / 2 - 0.3), yp + iy * (Pd / 2 - 0.3)
            RC('poste', 0.17, Hs, (x, y, Hs / 2), madeira_e, verts=8, g=root, bev=0.05)
            R('sapata', (0.5, 0.5, 0.18), (x, y, 0.09), pedra, r=0.06, seg=1, g=root)
    R('plataforma', (Pw, Pd, 0.26), (0, yp, Hs + 0.13), madeira_c, r=0.08, g=root)
    z0 = Hs + 0.26
    R('corpo', (W, D, H), (0, 0, z0 + H / 2), madeira_m, r=0.1, g=root)
    zt = z0 + H
    sub = 2.7
    telhado(root, 'telhado', W / 2, D, sub, 0.22, 0.75, telha, zt, r=0.09, cume=telha_e, rc=0.15, lado_beiral=0.7)
    fileiras(root, 'telha_f', W / 2, D, sub, 0.22, 0.75, telha_e, zt, passo=0.34, alt=0.05, lado_beiral=0.7)
    oitao(root, 'oitao_f', W / 2, sub, -D / 2, zt, madeira_e, t=0.3)
    oitao_tras(root, 'oitao_t', W / 2, sub, D / 2, zt, madeira_e, t=0.3)
    a = math.atan2(sub, W / 2)
    for yy in (-D / 2 - 0.75, D / 2 + 0.75):
        L = (W / 2 + 0.75) / math.cos(a) + 0.2
        for s in (1, -1):
            cx = s * (W / 2 + 0.75) / 2
            cz = zt + sub - (W / 2 + 0.75) / 2 * math.tan(a) + 0.18
            R('beira', (L, 0.18, 0.24), (cx, yy, cz), ouro, r=0.08, seg=1, rot=(0, a if s > 0 else -a, 0), g=root)
            ex = s * (W / 2 + 0.85)
            ez = zt - 0.75 * math.tan(a) + 0.15
            R('chifre', (0.5, 0.18, 0.18), (ex, yy, ez + 0.12), ouro, r=0.08, seg=1, rot=(0, -s * 0.9, 0), g=root)
        R('pinaculo', (0.16, 0.16, 0.8), (0, yy, zt + sub + 0.5), ouro, r=0.07, seg=1, rot=(0, 0, 0), g=root)
        ESF('pinaculo_b', 0.13, (0, yy, zt + sub + 0.95), ouro, g=root)
    fg = face('frente_g', (0, -D / 2 - 0.03, 0), 0, g=root)
    for i in range(-6, 7):
        x = i * 0.36
        alt = sub * (1 - abs(x) / (W / 2)) - 0.2
        if alt > 0.2:
            R('tabua_g', (0.06, 0.03, alt), (x, -0.015, zt + alt / 2), madeira_c, r=0.012, seg=1, g=fg, det=True)
    fr = face('frente', (0, -D / 2, 0), 0, g=root)
    for x in (-W / 2 + 0.3, -0.9, 0.9, W / 2 - 0.3):
        R('painel', (0.12, 0.04, H - 0.2), (x, -0.02, z0 + H / 2), madeira_c, r=0.02, seg=1, g=fr, det=True)
    porta(fr, 'porta', 0, 1.1, 2.2, madeira_e, verde, ouro, arco=False, tabuas=2, z0=z0)
    for s in (-1, 1):
        janela(fr, 'j', s * 1.9, z0 + 0.9, 0.8, 1.1, madeira_e, vidro, nx=1, ny=1, mol=0.13, venez=verde)
    yv = -D / 2 - (Pd - D) / 2 - 0.1
    R('corrimao', (Pw - 1.4, 0.12, 0.1), (-0.65, yp - Pd / 2 + 0.1, z0 + 0.85), madeira_e, r=0.04, seg=1, g=root)
    for s in (-1, 1):
        R('corrimao_l', (0.12, Pd - D - 0.1, 0.1), (s * (Pw / 2 - 0.08), (yp - Pd / 2 - D / 2) / 2 + 0.05, z0 + 0.85), madeira_e, r=0.04, seg=1, g=root)
    for s in (-1, 1):
        for i in range(6):
            y = yp - Pd / 2 + 0.25 + i * (Pd - D - 0.4) / 5
            R('balaustre', (0.07, 0.07, 0.8), (s * (Pw / 2 - 0.08), y, z0 + 0.42), madeira_e, r=0.02, seg=1, g=root, det=True)
    for i in range(15):
        x = -Pw / 2 + 0.15 + i * (Pw - 1.6) / 14
        R('balaustre', (0.07, 0.07, 0.8), (x, yp - Pd / 2 + 0.1, z0 + 0.42), madeira_e, r=0.02, seg=1, g=root, det=True)
    xs = Pw / 2 - 0.65
    for k in range(6):
        t = (k + 0.5) / 6
        R('degrau', (1.0, 0.36, 0.12), (xs, yp - Pd / 2 - 0.25 - (1 - t) * 2.2, t * (Hs + 0.2)), madeira_c, r=0.04, seg=1, g=root)
    for s in (-1, 1):
        ang = math.atan2(Hs + 0.2, 2.2)
        L = math.hypot(Hs + 0.2, 2.2) + 0.2
        R('banzo', (0.1, L, 0.22), (xs + s * 0.55, yp - Pd / 2 - 0.25 - 1.1, (Hs + 0.2) / 2), madeira_e, r=0.04, seg=1, rot=(ang, 0, 0), g=root)
    for nome, sx in (('esq', -1), ('dir', 1)):
        f = face(nome, (sx * W / 2, 0, 0), sx * PI / 2, g=root)
        janela(f, 'jl_' + nome, 0, z0 + 0.9, 0.9, 1.1, madeira_e, vidro, nx=1, ny=1, mol=0.13, venez=verde)
    for s in (-1, 1):
        RC('vaso', 0.25, 0.4, (s * 1.3, -D / 2 - 0.5, z0 + 0.2), telha_e, verts=10, r2=0.18, g=root, bev=0.05)
        arbusto(root, 'planta', (s * 1.3, -D / 2 - 0.5, z0 + 0.55), 0.3, folha2, (flor, flor2), seed=s + 2)
    palmeira(root, 'palma', -Pw / 2 - 1.0, yp - 1.0, 5.2, tronco, folha, coco, seed=1)
    palmeira(root, 'palma2', Pw / 2 + 0.9, 1.6, 4.4, tronco, folha2, coco, seed=2)
    arbusto(root, 'arb', (-Pw / 2 - 0.4, yp - Pd / 2 + 0.2, 0.4), 0.55, folha, (flor2, flor), seed=6)
    return root


ITENS = [('casa_tailandesa', tailandesa, 5000, 1024)]
