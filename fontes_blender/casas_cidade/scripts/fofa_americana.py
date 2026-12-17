import math
from lib import begin_item, CTX, plain, group
from cfofo import *


def americana():
    root = begin_item('casa_americana', CTX['bcol'])
    azul = suave('am_azul', '#4F9CC8', 0.07, 2.4)
    azul_e = suave('am_azul_e', '#3F86B0', 0.06, 2.4)
    branco = suave('am_branco', '#FFF6E8', 0.04, 3.0, 0.6)
    telha = suave('am_telha', '#6E7F92', 0.08, 2.0)
    telha_e = suave('am_telha_e', '#5A6A7C', 0.06, 2.0)
    pedra = suave('am_pedra', '#C9C2B6', 0.08, 1.6, 0.9)
    madeira_m = suave('am_madeira', '#C79A6B', 0.08, 2.0)
    vidro = plain('am_vidro', '#3E5560', 0.2)
    porta_c = suave('am_porta', '#E4572E', 0.05, 2.0, 0.5)
    ferro = plain('am_ferro', '#4A3428', 0.5)
    folha = suave('am_folha', '#7DB46A', 0.08, 2.5)
    flor1 = plain('am_flor1', '#F2A1B5', 0.6)
    flor2 = plain('am_flor2', '#FFD166', 0.6)
    W, D, H = 7.0, 6.2, 3.1
    z0 = 0.7
    yc = 1.1
    g = group('corpo_g', (0, yc, 0), parent=root)
    R('base', (W + 0.2, D + 0.2, z0), (0, 0, z0 / 2), pedra, r=0.12, g=g)
    R('corpo', (W, D, H), (0, 0, z0 + H / 2), azul, r=0.12, g=g)
    for sx in (-1, 1):
        for sy in (-1, 1):
            R('canto', (0.24, 0.24, H + 0.04), (sx * (W / 2 - 0.07), sy * (D / 2 - 0.07), z0 + H / 2), branco, r=0.07, seg=1, g=g)
    zt = z0 + H
    sub = 2.6
    telhado(g, 'telhado', W / 2, D, sub, 0.24, 0.45, telha, zt + 0.05, r=0.1, cume=telha_e, lado_beiral=0.3)
    fileiras(g, 'telha_f', W / 2, D, sub, 0.24, 0.45, telha_e, zt + 0.05, passo=0.28, alt=0.045, lado_beiral=0.3)
    oitao(g, 'oitao_f', W / 2, sub, -D / 2, zt, azul, t=0.3)
    oitao_tras(g, 'oitao_t', W / 2, sub, D / 2, zt, azul, t=0.3)
    fg = face('frente_g', (0, -D / 2 - 0.03, 0), 0, g=g)
    R('faixa_oitao', (W + 0.15, 0.14, 0.24), (0, -0.06, zt + 0.05), branco, r=0.06, seg=1, g=fg)
    ripas(fg, 'ripa_g', -2.0, 2.0, zt + 0.3, zt + 1.6, azul_e, passo=0.3, vertical=False, larg=0.05)
    janela(fg, 'jg', 0, zt + 0.55, 0.85, 0.75, branco, vidro, nx=2, ny=2, mol=0.15)
    for nome, sx in (('esq', -1), ('dir', 1)):
        f = face(nome, (sx * W / 2, 0, 0), sx * PI / 2, g=g)
        ripas(f, 'ripa_' + nome, -D / 2 + 0.25, D / 2 - 0.25, z0 + 0.1, zt - 0.1, azul_e, passo=0.3, vertical=False, larg=0.05)
        for x in (-1.3, 1.3):
            janela(f, 'jl_' + nome, x, z0 + 0.9, 0.9, 1.3, branco, vidro, nx=2, ny=2, mol=0.14)
    tr = face('tras', (0, D / 2, 0), PI, g=g)
    ripas(tr, 'ripa_t', -W / 2 + 0.25, W / 2 - 0.25, z0 + 0.1, zt - 0.1, azul_e, passo=0.3, vertical=False, larg=0.05)
    for x in (-1.6, 1.6):
        janela(tr, 'jt', x, z0 + 0.9, 0.9, 1.3, branco, vidro, nx=2, ny=2, mol=0.14)
    fr = face('frente', (0, -D / 2, 0), 0, g=g)
    ripas(fr, 'ripa_f', -W / 2 + 0.25, W / 2 - 0.25, z0 + 0.1, zt - 0.1, azul_e, passo=0.3, vertical=False, larg=0.05)
    porta(fr, 'porta', 0.0, 1.0, 2.2, branco, porta_c, ferro, arco=False, tabuas=3, z0=z0)
    for x in (-2.1, 2.1):
        janela(fr, 'jf', x, z0 + 0.8, 1.15, 1.45, branco, vidro, nx=2, ny=2, mol=0.15)
    P = 2.0
    yp = -D / 2 - P / 2
    R('varanda', (W + 0.4, P + 0.1, z0), (0, yp, z0 / 2), pedra, r=0.12, g=g)
    R('piso_v', (W + 0.3, P, 0.1), (0, yp, z0 + 0.02), madeira_m, r=0.04, seg=1, g=g)
    hv = 2.25
    for x in (-W / 2 + 0.15, -1.0, 1.0, W / 2 - 0.15):
        RC('coluna', 0.13, hv, (x, -D / 2 - P + 0.2, z0 + hv / 2), branco, verts=10, g=g, bev=0.04)
        R('cap', (0.36, 0.36, 0.14), (x, -D / 2 - P + 0.2, z0 + hv - 0.05), branco, r=0.05, seg=1, g=g)
    ang = math.atan2(0.55, P + 0.4)
    Lv = (P + 0.6) / math.cos(ang)
    zc = zt - 0.1 - (Lv / 2) * math.sin(ang)
    R('teto_v', (W + 0.6, Lv, 0.18), (0, -D / 2 + 0.05 - (Lv / 2) * math.cos(ang), zc), telha, r=0.07, rot=(ang, 0, 0), g=g)
    for k in range(1, 7):
        t = -Lv / 2 + k * Lv / 7
        R('telha_v', (W + 0.5, 0.14, 0.05), (0, -D / 2 + 0.05 - (Lv / 2) * math.cos(ang) + t * math.cos(ang), zc + t * math.sin(ang) + 0.1), telha_e, r=0.02, seg=1, rot=(ang, 0, 0), g=g, det=True)
    RC('poste_cx', 0.06, 1.1, (2.2, -D / 2 - P - 1.3, 0.55), madeira_m, verts=6, g=g, bev=0.02)
    R('caixa_correio', (0.3, 0.5, 0.3), (2.2, -D / 2 - P - 1.3, 1.2), porta_c, r=0.13, seg=2, g=g)
    R('viga_v', (W + 0.4, 0.22, 0.26), (0, -D / 2 - P + 0.2, z0 + hv - 0.04), branco, r=0.07, seg=1, g=g)
    for s in (-1, 1):
        x0, x1 = (s * 0.85, s * (W / 2 - 0.2)) if s > 0 else (s * (W / 2 - 0.2), s * 0.85)
        x0, x1 = min(x0, x1), max(x0, x1)
        R('corrimao', (x1 - x0, 0.12, 0.1), ((x0 + x1) / 2, -D / 2 - P + 0.2, z0 + 0.95), branco, r=0.04, seg=1, g=g)
        R('rodape_c', (x1 - x0, 0.1, 0.08), ((x0 + x1) / 2, -D / 2 - P + 0.2, z0 + 0.18), branco, r=0.03, seg=1, g=g)
        n = int((x1 - x0) / 0.18)
        for i in range(1, n):
            R('balaustre', (0.06, 0.06, 0.75), (x0 + i * (x1 - x0) / n, -D / 2 - P + 0.2, z0 + 0.56), branco, r=0.02, seg=1, g=g, det=True)
    for k in range(3):
        h = z0 * (3 - k) / 3
        R('degrau', (1.6, 0.42, h), (0, -D / 2 - P - 0.2 - k * 0.4, h / 2), branco, r=0.05, seg=1, g=g)
    arbusto(g, 'arb', (-W / 2 + 0.9, -D / 2 - P - 0.6, 0.35), 0.5, folha, (flor1, flor2), seed=2)
    arbusto(g, 'arb2', (W / 2 - 0.9, -D / 2 - P - 0.6, 0.35), 0.5, folha, (flor1,), seed=5)
    arbusto(g, 'arb3', (W / 2 + 0.3, D / 2 - 1.0, 0.4), 0.55, folha, None)
    return root


ITENS = [('casa_americana', americana, 5000, 1024)]
