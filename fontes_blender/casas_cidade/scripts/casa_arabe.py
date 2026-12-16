import math
from lib import begin_item, CTX, plain, noisy, wood, group
from cbase import *


def arco_pts(w, hr, hp, n=14, ferradura=1.12):
    r = w / 2
    pts = [(-r, 0.0), (r, 0.0), (r, hr)]
    R = r * ferradura
    a0 = math.acos(r / R)
    for i in range(1, n):
        t = a0 + (math.pi - 2 * a0) * i / n
        x = R * math.cos(t)
        z = hr - math.sin(a0) * R + R * math.sin(t)
        if abs(x) < r * 0.5:
            z += hp * (1 - abs(x) / (r * 0.5)) ** 1.5
        pts.append((x, z))
    pts.append((-r, hr))
    return pts


def arabe():
    root = begin_item('casa_arabe', CTX['bcol'])
    cal = noisy('ar_cal', '#f6f5f1', '#e3e1db', scale=2.2, rough=0.9, bump=0)
    azul = noisy('ar_azul', '#3d6fd1', '#3260c0', scale=2.0, rough=0.85, bump=0)
    azul_v = plain('ar_azul_vivo', '#2e62d6', 0.55)
    azul_e = plain('ar_azul_esc', '#1f3f8c', 0.6)
    branco = plain('ar_branco', '#f4f4f0', 0.6)
    vidro = plain('ar_vidro', '#1c2230', 0.15)
    losango = plain('ar_losango', '#9fa6b1', 0.3)
    telha = tinta('ar_telha', '#9d523a', 0.8)
    base_t = plain('ar_base_t', '#6b3324', 0.9)
    ferro = plain('ar_ferro', '#26262a', 0.45, metal=0.6)
    tijolo = plain('ar_tijolo', '#9a4a34', 0.85)
    W, D, Hp = 9.0, 7.0, 8.2
    B('paredes', (W, D, Hp), (0, 0, Hp / 2), cal)
    B('terraco', (W - 0.3, D - 0.3, 0.1), (0, 0, Hp + 0.02), plain('ar_piso', '#c9b9a0', 0.9))
    for (sx, sy, x, y) in ((W, 0.25, 0, -D / 2 + 0.125), (W, 0.25, 0, D / 2 - 0.125), (0.25, D - 0.5, -W / 2 + 0.125, 0), (0.25, D - 0.5, W / 2 - 0.125, 0)):
        B('mureta', (sx, sy, 0.45), (x, y, Hp + 0.22), cal)
    ga = group('beiral', (0, -D / 2 + 0.02, Hp + 0.02), (0, math.radians(28), -PI / 2))
    B('beiral_c', (0.6, W + 0.1, 0.1), (0.3, 0, -0.05), cal, g=ga)
    base_telhado(ga, 'bt', 0.6, W + 0.1, base_t)
    capa_canal(ga, 'telhas', 0.62, W + 0.1, telha, r=0.07, passo_y=0.16, comp_t=0.34, seed=8)
    for (y0, x0, x1) in ((-D / 2 + 0.08, -W / 2 + 0.1, W / 2 - 0.1),):
        B('corrimao', (x1 - x0, 0.06, 0.06), (0, y0, Hp + 1.45), ferro)
        B('corr_inf', (x1 - x0, 0.05, 0.05), (0, y0, Hp + 0.55), ferro)
        n = 36
        for i in range(n + 1):
            x = x0 + (x1 - x0) * i / n
            B('bal', (0.03, 0.03, 0.9), (x, y0, Hp + 1.0), ferro)
        for i in range(n):
            x = x0 + (x1 - x0) * (i + 0.5) / n
            C('ornato', 0.09, 0.02, (x, y0 + 0.01, Hp + 1.05), ferro, verts=10, rot=(PI / 2, 0, 0), det=True, caps=False)
    for xs in (-W / 2 + 0.08, W / 2 - 0.08):
        B('corr_lat', (0.06, D - 0.3, 0.06), (xs, 0, Hp + 1.45), ferro)
        for k in range(6):
            B('poste_lat', (0.05, 0.05, 1.0), (xs, -D / 2 + 0.3 + k * (D - 0.6) / 5, Hp + 0.95), ferro)
    for nm, loc, rz, larg in (('f_fr', (0, -D / 2, 0), 0, W), ('f_tr', (0, D / 2, 0), PI, W),
                              ('f_d', (W / 2, 0, 0), PI / 2, D), ('f_e', (-W / 2, 0, 0), -PI / 2, D)):
        g = face(nm, loc, rz)
        B('azul', (larg + 0.02, 0.025, 3.1), (0, -0.0125, 1.55), azul, g=g, det=True)

    def jan(g, nm, x, z0, duplo):
        ww = 1.15 if duplo else 0.62
        hh = 1.25
        B(nm + '_c', (ww + 0.24, 0.06, hh + 0.24), (x, -0.03, z0 + hh / 2), azul_v, g=g)
        B(nm + '_f', (ww + 0.02, 0.02, hh + 0.02), (x, -0.07, z0 + hh / 2), branco, g=g, det=True)
        n = 2 if duplo else 1
        aw = (ww - 0.14 * (n + 1)) / n
        for k in range(n):
            cx = x - ww / 2 + 0.14 + aw / 2 + k * (aw + 0.14)
            P(nm + '_arco', [(p[0] + cx, p[1] + z0 + 0.1) for p in arco_pts(aw, 0.62, 0.12)], 0.02, (0, -0.07, 0), vidro, g=g, det=True)
            for (zz, sc) in ((z0 + 0.55, 1.0),):
                P(nm + '_los', [(cx, zz - 0.16 * sc), (cx + 0.1 * sc, zz), (cx, zz + 0.16 * sc), (cx - 0.1 * sc, zz)], 0.01, (0, -0.088, 0), losango, g=g, det=True)
        gh = group(nm + '_ch', (x, -0.06, z0 + hh + 0.22), (0, math.radians(26), -PI / 2), parent=g)
        B(nm + '_chc', (0.42, ww + 0.55, 0.08), (0.21, 0, -0.04), cal, g=gh)
        base_telhado(gh, nm + '_bt', 0.42, ww + 0.55, base_t)
        capa_canal(gh, nm + '_tl', 0.44, ww + 0.55, telha, r=0.055, passo_y=0.13, comp_t=0.24, seed=int(x * 10 + z0) % 50)
    fr = face('frente', (0, -D / 2, 0), 0)
    for (x, duplo) in ((-3.0, False), (-0.2, True), (2.5, True)):
        jan(fr, 'js', x, 5.9, duplo)
        jan(fr, 'ji', x, 3.6, duplo)
    xp = -3.0
    P('porta_c', [(p[0] + xp, p[1] + 0.35) for p in arco_pts(1.45, 1.95, 0.0, ferradura=1.0)], 0.06, (0, -0.0, 0), azul_e, g=fr)
    P('porta_f', [(p[0] + xp, p[1] + 0.35) for p in arco_pts(1.2, 1.85, 0.0, ferradura=1.0)], 0.03, (0, -0.06, 0), azul_v, g=fr, det=True)
    for i in range(5):
        B('porta_cr', (0.04, 0.02, 0.04), (xp - 0.3 + i * 0.15, -0.1, 1.4), ferro, g=fr, det=True)
        B('porta_cr', (0.04, 0.02, 0.04), (xp - 0.3 + i * 0.15, -0.1, 2.1), ferro, g=fr, det=True)
    gh = group('porta_ch', (xp, -D / 2 - 0.0, 3.25), (0, math.radians(26), -PI / 2))
    B('pch_c', (0.55, 1.9, 0.1), (0.275, 0, -0.05), cal, g=gh)
    base_telhado(gh, 'pch_bt', 0.55, 1.9, base_t)
    capa_canal(gh, 'pch_tl', 0.57, 1.9, telha, r=0.06, passo_y=0.14, comp_t=0.3, seed=31)
    for i in range(3):
        B('degrau', (1.7, 0.32, 0.17), (xp, -D / 2 - 0.16 - i * 0.3, 0.255 - i * 0.17 + 0.085 - 0.085 * 0), tijolo)
    B('vaso', (0.5, 0.4, 0.4), (0.0, -D / 2 - 0.25, 0.2), azul_v)
    B('vaso', (0.5, 0.4, 0.4), (1.6, -D / 2 - 0.25, 0.2), plain('ar_amarelo', '#e0b52c', 0.6))
    for (x, cor) in ((0.0, '#4f7a3a'), (1.6, '#5d8a43')):
        C('planta', 0.28, 0.45, (x, -D / 2 - 0.25, 0.4), plain('ar_planta' + cor, cor, 0.8), verts=8, r2=0.12)
    for (nm, loc, rz, xs) in (('lat_d', (W / 2, 0, 0), PI / 2, (-1.4, 1.4)), ('lat_e', (-W / 2, 0, 0), -PI / 2, (-1.4, 1.4)), ('tras', (0, D / 2, 0), PI, (-2.2, 2.2))):
        g = face(nm, loc, rz)
        for x in xs:
            jan(g, nm + 's', x, 5.9, False)
            jan(g, nm + 'i', x, 3.6, False)
    return root


ITENS = [('casa_arabe', arabe, 5000, 1024)]
