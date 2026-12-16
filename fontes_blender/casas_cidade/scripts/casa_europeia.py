import math
from lib import begin_item, CTX, plain, noisy, wood, group
from cbase import *


def enx(g, nome, specs, mat):
    sp = []
    for (x0, z0, x1, z1, lw) in specs:
        dx, dz = x1 - x0, z1 - z0
        L = math.hypot(dx, dz)
        ang = math.atan2(dz, dx)
        sp.append((((x0 + x1) / 2, -0.03, (z0 + z1) / 2), (L, 0.06, lw), 0, (0, -ang, 0)))
    return T(nome, sp, mat, g=g, jit=0.06, seed=len(nome))


def europeia():
    root = begin_item('casa_europeia', CTX['bcol'])
    reboco = noisy('eu_reboco', '#f3f1ea', '#e2ddd2', scale=2.5, rough=0.9, bump=0)
    viga = tinta('eu_viga', '#a8402f', 0.75)
    viga_p = plain('eu_viga_p', '#a8402f', 0.75)
    pedra = noisy('eu_pedra', '#b59a72', '#8c7552', scale=1.6, rough=0.95, bump=0)
    junta = plain('eu_junta', '#cbbfa8', 0.95)
    porta_m = tinta('eu_porta', '#a3402f', 0.7)
    branco = plain('eu_branco', '#f2f2ee', 0.5)
    cinza = plain('eu_cinza', '#8e979a', 0.6)
    verde = plain('eu_verde', '#7d8f6e', 0.7)
    vidro = plain('eu_vidro', '#2a3238', 0.15)
    telha = tinta('eu_telha', '#a24a34', 0.8)
    base_t = plain('eu_base_t', '#5a2a1f', 0.9)
    beiral = plain('eu_beiral', '#545454', 0.7)
    W, D = 7.2, 9.0
    B('terreo', (W, D, 3.0), (0, 0, 1.5), pedra)
    B('andar', (W + 0.3, D + 0.2, 2.9), (0, -0.1, 3.0 + 1.45), reboco)
    z0 = 5.9
    mv = (W + 0.3) / 2
    sub = mv * math.tan(math.radians(57))
    gg, a, Ls = cobertura('telhado', mv, D + 0.9, sub, 0.24, 0.35, beiral, (0, -0.2, z0))
    oitao('oitao_fr', mv - 0.01, sub, 0.24, a, -4.55 + 0.2, 0.2, reboco, gg, base=0.4)
    oitao('oitao_tr', mv - 0.01, sub, 0.24, a, 4.55 + 0.2 - 0.2, 0.2, reboco, gg, base=0.4)
    for s in (1, -1):
        ga = agua(gg, 'agua', s, a, sub)
        base_telhado(ga, 'bt', Ls, D + 0.9, base_t)
        telhas_fileira(ga, 'castor', Ls, D + 0.9, telha, passo=0.16, larg=0.19, esp=0.016, seed=11 + s, jit=0.16)
        for yy in (-(D + 0.9) / 2 - 0.02, (D + 0.9) / 2 + 0.02):
            B('testeira', (Ls, 0.05, 0.3), (Ls / 2, yy, -0.12), branco, g=ga, det=True)
    cumeeira(gg, 'cum', D + 0.6, sub, telha, r=0.12)
    fr = face('fr_terreo', (0, -D / 2, 0), 0)
    sp = []
    z = 0.0
    k = 0
    while z < 2.95:
        hh = 0.28 + 0.06 * ((k * 7) % 3) / 2
        x = -W / 2 + (0.3 if k % 2 else 0.0)
        while x < W / 2 - 0.05:
            ww = 0.55 + 0.25 * (((k + 1) * int((x + 5) * 3)) % 4) / 3
            x1 = min(x + ww, W / 2)
            sp.append((((x + x1) / 2, -0.012, z + hh / 2), (x1 - x - 0.025, 0.03, hh - 0.025), 0))
            x += ww
        z += hh
        k += 1
    B('juntas', (W, 0.004, 3.0), (0, -0.002, 1.5), junta, g=fr, det=True)
    T('pedras', sp, tinta('eu_pedra_t', '#b39a75', 0.95), g=fr, jit=0.14, seed=21)
    ax = 0.9
    pts = [(-1.15, 0.0), (1.15, 0.0), (1.15, 1.6)] + [(1.15 * math.cos(t), 1.6 + 1.0 * math.sin(t)) for t in [i * math.pi / 10 for i in range(1, 10)]] + [(-1.15, 1.6)]
    P('arco_c', [(p[0] + ax, p[1]) for p in pts], 0.08, (0, -0.0, 0), porta_m.copy() if False else viga_p, g=fr)
    pts_a = [(1.5 * math.cos(t), 1.6 + 1.3 * math.sin(t)) for t in [i * math.pi / 12 for i in range(13)]]
    pts_b = [(1.18 * math.cos(t), 1.6 + 1.02 * math.sin(t)) for t in [i * math.pi / 12 for i in range(12, -1, -1)]]
    P('aduelas', [(p[0] + ax, p[1]) for p in pts_a + pts_b], 0.05, (0, -0.05, 0), plain('eu_pedra_a', '#a38a64', 0.95), g=fr, det=True)
    tb = []
    for i in range(10):
        xx = ax - 1.1 + 0.22 * (i + 0.5)
        hgt = 1.6 + 0.98 * math.sqrt(max(0, 1 - ((xx - ax) / 1.13) ** 2))
        tb.append(((xx, -0.1, hgt / 2), (0.21, 0.03, hgt), 0))
    T('porta_t', tb, porta_m, g=fr, jit=0.07, seed=5)
    for zz in (0.5, 1.9):
        B('ferragem', (2.1, 0.02, 0.06), (ax, -0.12, zz), plain('eu_ferro', '#2a2a2a', 0.5, metal=0.6), g=fr, det=True)
    for xx in (ax - 0.45, ax + 0.45):
        B('postigo', (0.14, 0.02, 0.14), (xx, -0.12, 2.0), plain('eu_preto', '#151515', 0.6), g=fr, det=True)
    janela(fr, 'jan_t', -2.1, 1.1, 0.7, 0.9, cinza, vidro, nx=2, ny=2, mol=0.08, peit=pedra)
    fa = face('fr_andar', (0, -D / 2 - 0.2, 0), 0)
    H0, H1 = 3.0, 5.9
    hw = (W + 0.3) / 2
    lw = 0.16
    specs = [(-hw, H0 + 0.1, hw, H0 + 0.1, 0.22), (-hw, H1 - 0.1, hw, H1 - 0.1, 0.22), (-hw, 3.75, hw, 3.75, 0.14), (-hw, 5.22, hw, 5.22, 0.13)]
    for x in (-hw + 0.08, -2.65, -1.55, -0.55, 0.55, 1.55, 2.65, hw - 0.08):
        specs.append((x, H0 + 0.2, x, H1 - 0.2, lw))
    specs += [(-hw + 0.1, 3.2, -2.65, 4.6, lw), (hw - 0.1, 3.2, 2.65, 4.6, lw), (-hw + 0.1, 5.7, -2.65, 4.4, lw), (hw - 0.1, 5.7, 2.65, 4.4, lw)]
    for x in (-2.1, 0.0, 2.1):
        specs += [(x - 0.55, 3.25, x - 0.2, 3.7, 0.1), (x + 0.55, 3.25, x + 0.2, 3.7, 0.1)]
    enx(fa, 'enx_andar', specs, viga)
    for x in (-2.1, 0.0, 2.1):
        janela(fa, 'jan_a', x, 3.95, 0.72, 1.12, branco, vidro, nx=2, ny=3, mol=0.07, barra=0.03, prof=0.07)
        B('floreira', (0.95, 0.22, 0.2), (x, -0.13, 3.72), cinza, g=fa, det=True, bev=0.01)
    go = group('oitao_f', (0, -4.75 - 0.2 + 0.0, z0), (0, 0, 0), parent=None)
    hh = sub
    def larg(z):
        return mv * (1 - z / hh)
    specs = [(-larg(0.1), 0.1, larg(0.1), 0.1, 0.22), (-larg(2.5), 2.5, larg(2.5), 2.5, 0.2), (-larg(4.2), 4.2, larg(4.2), 4.2, 0.16)]
    specs += [(-larg(0.2), 0.2, 0, hh - 0.25, 0.18), (larg(0.2), 0.2, 0, hh - 0.25, 0.18)]
    for x in (-2.05, -1.0, 0.0, 1.0, 2.05):
        zt = hh * (1 - abs(x) / mv) - 0.15
        if zt > 0.3:
            specs.append((x, 0.2, x, min(zt, 2.45 if abs(x) > 0.5 else zt), lw))
    specs += [(-2.05, 0.25, -1.0, 2.4, lw), (-1.0, 0.25, -2.05, 2.4, lw), (2.05, 0.25, 1.0, 2.4, lw), (1.0, 0.25, 2.05, 2.4, lw)]
    specs += [(-1.0, 2.6, 0, 4.1, lw), (1.0, 2.6, 0, 4.1, lw)]
    enx(go, 'enx_oitao', specs, viga)
    for x in (-0.5, 0.5):
        janela(go, 'jan_o', x, 0.85, 0.45, 0.65, branco, vidro, nx=1, ny=2, mol=0.06, prof=0.07)
        B('venez', (0.3, 0.03, 0.7), (x - 0.42 if x < 0 else x + 0.42, -0.1, 1.17), verde, g=go, det=True)
    janela(go, 'jan_topo', 0.0, 4.6, 0.38, 0.5, branco, vidro, nx=1, ny=2, mol=0.05, prof=0.07)
    B('venez', (0.26, 0.03, 0.55), (0.37, -0.1, 4.85), verde, g=go, det=True)
    for (nm, loc, rz, larg_f) in (('lat_d', (hw, -0.1, 0), PI / 2, D + 0.2), ('lat_e', (-hw, -0.1, 0), -PI / 2, D + 0.2)):
        g = face(nm, loc, rz)
        hd = larg_f / 2
        sp2 = [(-hd, H0 + 0.1, hd, H0 + 0.1, 0.22), (-hd, H1 - 0.12, hd, H1 - 0.12, 0.22), (-hd, 4.45, hd, 4.45, 0.14)]
        xx = -hd + 0.08
        while xx < hd:
            sp2.append((xx, H0 + 0.2, xx, H1 - 0.2, lw))
            xx += 1.13
        sp2 += [(-hd + 0.1, 3.2, -hd + 1.2, 4.4, lw), (hd - 0.1, 3.2, hd - 1.2, 4.4, lw)]
        enx(g, nm + '_enx', sp2, viga)
        for x in (-2.3, 0.0, 2.3):
            janela(g, nm + '_j', x, 4.6, 0.65, 0.95, branco, vidro, nx=2, ny=2, mol=0.06, prof=0.07)
        gt = face(nm + '_t', (hw - 0.15 if 'd' in nm[-1] else -hw + 0.15, -0.1, 0), rz)
        janela(gt, nm + '_jt', -1.5, 1.0, 0.7, 0.9, cinza, vidro, nx=2, ny=2, mol=0.08)
    gtr = face('tras', (0, D / 2 + 0.0, 0), PI)
    enx(gtr, 'enx_tras', [(-hw, H0 + 0.1, hw, H0 + 0.1, 0.22), (-hw, H1 - 0.1, hw, H1 - 0.1, 0.22)] + [(x, H0 + 0.2, x, H1 - 0.2, lw) for x in (-hw + 0.08, -1.2, 1.2, hw - 0.08)], viga)
    for x in (-2.2, 0.0, 2.2):
        janela(gtr, 'jan_tr', x, 4.1, 0.7, 1.05, branco, vidro, nx=2, ny=3, mol=0.07, prof=0.07)
    porta(gtr, 'porta_tr', 1.2, 0.0, 1.0, 2.2, cinza, porta_m, tabuas=5, mol=0.1)
    return root


ITENS = [('casa_europeia', europeia, 5000, 1024)]
