import math
from lib import begin_item, CTX, plain, noisy, wood, group
from cbase import *


def japonesa():
    root = begin_item('casa_japonesa', CTX['bcol'])
    mad = wood('jp_madeira', '#4a3426', '#2c1e16', axis='Z', grain=5, rough=0.7)
    mad_h = wood('jp_madeira_h', '#4a3426', '#2c1e16', axis='X', grain=5, rough=0.7)
    ripa = tinta('jp_ripa', '#6a4a33', 0.7)
    reboco = noisy('jp_reboco', '#efece4', '#dcd7cc', scale=2.5, rough=0.9, bump=0)
    telha = tinta('jp_telha', '#454a52', 0.55)
    base_t = plain('jp_base_t', '#2c3036', 0.8)
    pedra = noisy('jp_pedra', '#8d8a84', '#6b6862', scale=3, rough=0.95, bump=0)
    papel = plain('jp_papel', '#efe3c6', 0.9)
    noren = plain('jp_noren', '#27355a', 0.9)
    escuro = plain('jp_escuro', '#1b1511', 0.9)
    W, D = 9.0, 8.0
    B('base', (W + 0.1, D + 0.1, 0.35), (0, 0, 0.175), pedra)
    B('terreo', (W, D - 0.35, 3.0), (0, 0.175, 0.35 + 1.5), mad)
    B('superior', (W, D, 2.8), (0, 0, 3.35 + 1.4), reboco)
    B('sob_balanco', (W, 0.36, 0.06), (0, -3.82, 3.33), mad_h, det=True)
    th = math.radians(22)
    B('hisashi', (W + 0.3, 1.3, 0.12), (0, -4.25, 3.08), mad_h, rot=(th, 0, 0))
    c_, s_ = math.cos(th), math.sin(th)
    gh = group('hisashi_f', (0, -4.25 + 0.65 * c_ - 0.06 * s_, 3.08 + 0.65 * s_ + 0.06 * c_), (0, th, -PI / 2))
    base_telhado(gh, 'hb', 1.3, W + 0.3, base_t)
    kawara(gh, 'hk', 1.3, W + 0.3, telha, passo=0.25, r=0.06, seed=7)
    C('hisashi_borda', 0.07, W + 0.3, (-(W + 0.3) / 2, -4.85, 2.88), telha, verts=8, rot=(0, PI / 2, 0), det=True)
    gg, a, Ls = cobertura('telhado', D / 2, W + 1.4, 2.05, 0.2, 1.05, mad_h, (0, 0, 6.15), rz=PI / 2)
    oitao('oitao1', D / 2, 2.05, 0.2, a, -W / 2 + 0.01, 0.2, reboco, gg)
    oitao('oitao2', D / 2, 2.05, 0.2, a, W / 2 - 0.21, 0.2, reboco, gg)
    for s in (1, -1):
        ga = agua(gg, 'agua', s, a, 2.05)
        base_telhado(ga, 'bt', Ls, W + 1.4, base_t)
        kawara(ga, 'kw', Ls, W + 1.4, telha, seed=3 + s)
        C('borda', 0.085, W + 1.4, (Ls - 0.02, -(W + 1.4) / 2, 0.03), telha, verts=8, rot=(-PI / 2, 0, 0), g=ga, det=True)
    B('cumeeira', (0.34, W + 1.3, 0.38), (0, 0, 2.05 + 0.12), telha, g=gg)
    for yy in (-(W + 1.3) / 2, (W + 1.3) / 2):
        B('oni', (0.5, 0.16, 0.62), (0, yy, 2.05 + 0.25), telha, g=gg)
    xs = (-4.45, -2.7, -0.9, 0.9, 2.7, 4.45)
    ft = face('f_terreo', (0, -D / 2 + 0.35, 0), 0)
    for x in xs:
        B('pilar', (0.16, 0.08, 2.65), (x, -0.04, 0.35 + 1.33), mad, g=ft, det=True)
    B('viga_t', (W, 0.09, 0.22), (0, -0.045, 2.95), mad_h, g=ft, det=True)
    B('soleira', (W, 0.06, 0.12), (0, -0.03, 0.41), mad_h, g=ft, det=True)
    for (a0, a1) in ((-4.37, -2.78), (-2.62, -0.98), (0.98, 2.62), (2.78, 4.37)):
        B('fundo', (a1 - a0, 0.01, 2.2), ((a0 + a1) / 2, -0.004, 0.47 + 1.1), escuro, g=ft, det=True)
        sp = []
        x = a0 + 0.045
        while x < a1 - 0.02:
            sp.append(((x, -0.055, 0.47 + 1.1), (0.04, 0.05, 2.2), 0))
            x += 0.085
        T('koshi', sp, ripa, g=ft, jit=0.08, seed=int(a0 * 10) % 97)
        B('koshi_trav', (a1 - a0, 0.07, 0.07), ((a0 + a1) / 2, -0.06, 2.55), mad_h, g=ft, det=True)
        B('koshi_trav', (a1 - a0, 0.07, 0.06), ((a0 + a1) / 2, -0.06, 0.5), mad_h, g=ft, det=True)
    for k, (a0, a1) in enumerate(((-0.82, 0.0), (0.0, 0.82))):
        B('shoji', (a1 - a0 - 0.02, 0.02, 2.15), ((a0 + a1) / 2, -0.03 - 0.02 * k, 0.47 + 1.08), papel, g=ft, det=True)
        for i in range(1, 4):
            B('shoji_v', (0.03, 0.03, 2.15), (a0 + (a1 - a0) * i / 4, -0.06, 0.47 + 1.08), mad, g=ft, det=True)
        for j in range(1, 6):
            B('shoji_h', (a1 - a0, 0.03, 0.03), ((a0 + a1) / 2, -0.06, 0.47 + 2.15 * j / 6), mad, g=ft, det=True)
    for i in range(3):
        B('noren', (0.5, 0.02, 0.75), (-0.55 + i * 0.55, -0.12, 2.42), noren, g=ft, det=True)
    fu = face('f_sup', (0, -D / 2, 0), 0)
    for x in xs:
        B('pilar_s', (0.15, 0.06, 2.8), (x, -0.03, 3.35 + 1.4), mad, g=fu, det=True)
    for (z, hz) in ((3.45, 0.2), (4.15, 0.12), (6.02, 0.24)):
        B('nuki', (W, 0.06, hz), (0, -0.03, z), mad_h, g=fu, det=True)
    for (a0, a1) in ((-2.62, -0.98), (-0.82, 0.82), (0.98, 2.62)):
        xc = (a0 + a1) / 2
        janela(fu, 'jan', xc, 4.35, a1 - a0 - 0.2, 1.25, mad, papel, nx=9, ny=1, mol=0.08, barra=0.04, mfolha=mad)
    for (nm, loc, rz) in (('lat_d', (W / 2, 0, 0), PI / 2), ('lat_e', (-W / 2, 0, 0), -PI / 2)):
        g = face(nm, loc, rz)
        for x in (-3.98, -1.3, 1.3, 3.98):
            B('pilar_l', (0.15, 0.06, 2.8), (x, -0.03, 4.75), mad, g=g, det=True)
        for (z, hz) in ((3.45, 0.2), (4.6, 0.12), (6.02, 0.24)):
            B('nuki_l', (D, 0.06, hz), (0, -0.03, z), mad_h, g=g, det=True)
        for (z, hz) in ((6.6, 0.14), (7.3, 0.12)):
            ww = D * (1 - (z - 6.1) / 2.2)
            B('nuki_o', (ww, 0.06, hz), (0, -0.03, z), mad_h, g=g, det=True)
        B('poste_o', (0.15, 0.06, 1.8), (0, -0.03, 7.0), mad, g=g, det=True)
        janela(g, nm + 'j', 0, 4.85, 1.2, 0.85, mad, papel, nx=5, ny=1, mol=0.07, mfolha=mad)
        janela(g, nm + 'jt', 1.5, 1.3, 1.1, 1.0, mad, papel, nx=4, ny=2, mol=0.07, mfolha=mad)
    gt = face('tras', (0, D / 2, 0), PI)
    for x in xs:
        B('pilar_t', (0.15, 0.06, 2.8), (x, -0.03, 4.75), mad, g=gt, det=True)
    for (z, hz) in ((3.45, 0.2), (6.02, 0.24)):
        B('nuki_t', (W, 0.06, hz), (0, -0.03, z), mad_h, g=gt, det=True)
    for x in (-1.8, 1.8):
        janela(gt, 'jan_t', x, 4.4, 1.3, 1.1, mad, papel, nx=6, ny=1, mol=0.08, mfolha=mad)
    porta(gt, 'porta_t', 0.0, 0.35, 1.2, 2.2, mad, mad, mol=0.08)
    return root


ITENS = [('casa_japonesa', japonesa, 5000, 1024)]
