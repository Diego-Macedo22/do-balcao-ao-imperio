import math
from lib import begin_item, CTX, plain
from cfofo import *


def sino(W, H, n=5):
    m = W / 2
    lado = [(m, 0), (m, 0.5)] + [(m - (m - 1.05) * math.sin(i / n * PI / 2), 0.5 + 1.5 * i / n) for i in range(1, n + 1)]
    topo = [(1.05 * math.cos(i / n * PI / 2), 2.0 + (H - 2.0) * math.sin(i / n * PI / 2)) for i in range(1, n + 1)]
    meio = lado + topo
    meio[-1] = (0, H)
    return meio + [(-x, z) for (x, z) in reversed(meio[:-1])]


def holandesa():
    root = begin_item('casa_holandesa', CTX['bcol'])
    tijolo = suave('ho_tijolo', '#D9675A', 0.09, 2.6)
    branco = suave('ho_branco', '#FFF6E8', 0.04, 3.0, 0.6)
    base = suave('ho_base', '#6E6A73', 0.08, 2.0)
    verde = suave('ho_verde', '#3F7A6C', 0.06, 2.5, 0.6)
    vidro = plain('ho_vidro', '#3E5560', 0.2)
    porta_m = suave('ho_porta', '#2F5D55', 0.06, 2.0, 0.55)
    ouro = plain('ho_ouro', '#E9B949', 0.45)
    telha = suave('ho_telha', '#9A4A3C', 0.08, 2.0)
    madeira_m = suave('ho_madeira', '#8A5A3B', 0.1, 2.0)
    folha = suave('ho_folha', '#7DB46A', 0.08, 2.5)
    flor1 = plain('ho_flor1', '#F2A1B5', 0.6)
    flor2 = plain('ho_flor2', '#FFD166', 0.6)
    flor3 = plain('ho_flor3', '#E4572E', 0.6)
    W, D, H = 5.4, 6.2, 6.6
    R('plinto', (W + 0.4, D + 0.4, 0.55), (0, 0, 0.275), base, r=0.16, g=root)
    R('corpo', (W, D, H), (0, 0, 0.5 + H / 2), tijolo, r=0.16, g=root)
    R('faixa1', (W + 0.22, D + 0.22, 0.2), (0, 0, 3.6), branco, r=0.08, seg=2, g=root)
    R('cornija', (W + 0.3, D + 0.3, 0.28), (0, 0, 0.5 + H), branco, r=0.1, seg=2, g=root)
    zt = 0.5 + H + 0.1
    telhado(root, 'telhado', W / 2 - 0.1, D - 0.6, 2.4, 0.22, 0.12, telha, zt, r=0.08, cume=telha, lado_beiral=0.0)
    fileiras(root, 'telha_f', W / 2 - 0.1, D - 0.6, 2.4, 0.22, 0.12, telha, zt, passo=0.34, alt=0.05)
    Hg = 3.7
    pts = sino(W - 0.1, Hg)
    yf = -D / 2
    PERFIL('oitao_b', [(x * 1.06, z * 1.03) for (x, z) in pts], 0.36, (0, yf + 0.3, zt - 0.2), branco, g=root, bev=0.07)
    PERFIL('oitao', pts, 0.36, (0, yf + 0.24, zt - 0.2), tijolo, g=root, bev=0.07)
    PERFIL('oitao_tr', pts, 0.3, (0, D / 2 + 0.06, zt - 0.2), tijolo, g=root, bev=0.07)
    for s in (-1, 1):
        ESF('voluta', 0.26, (s * (W / 2 - 0.15), yf - 0.08, zt + 0.42), branco, g=root, seg=10, aneis=6)
        RC('pinaculo', 0.16, 0.5, (s * (W / 2 + 0.05), yf - 0.02, 0.5 + H + 0.35), branco, verts=10, g=root, bev=0.06)
        ESF('pinaculo_b', 0.17, (s * (W / 2 + 0.05), yf - 0.02, 0.5 + H + 0.72), branco, g=root, seg=10, aneis=6)
    ESF('topo_b', 0.24, (0, yf - 0.05, zt - 0.2 + Hg * 1.03 + 0.12), branco, g=root, seg=10, aneis=6)
    fr = face('frente', (0, yf, 0), 0, g=root)
    fg = face('frente_g', (0, yf - 0.12, 0), 0, g=root)
    janela(fg, 'jg', 0, zt + 1.15, 0.8, 0.8, branco, vidro, arco=True, mol=0.12, ny=1, nx=2)
    R('guincho', (0.22, 1.0, 0.22), (0, -0.45, zt + 2.6), madeira_m, r=0.06, seg=1, g=fg)
    RC('gancho', 0.035, 0.5, (0, -0.9, zt + 2.3), base, verts=8, g=fg, det=True, bev=0.01, seg=1)
    for k, z in enumerate((4.3, )):
        for s in (-1, 1):
            janela(fr, 'j2', s * 1.25, z, 1.0, 1.5, branco, vidro, arco=True, nx=2, ny=2, mol=0.15, peit=branco, venez=verde)
            floreira(fr, 'fl2', s * 1.25, z - 0.38, 1.4, verde, folha, (flor1, flor2, flor3), seed=7 + s)
    janela(fr, 'j1', 1.3, 1.25, 1.1, 1.5, branco, vidro, nx=2, ny=2, mol=0.15, peit=branco, venez=verde)
    floreira(fr, 'fl1', 1.3, 0.88, 1.5, verde, folha, (flor2, flor1, flor3), seed=3)
    porta(fr, 'porta', -1.1, 1.05, 2.5, branco, porta_m, ouro, arco=True, tabuas=3, degrau=base, z0=0.5)
    ESF('lampiao', 0.16, (-0.25, -0.3, 2.9), ouro, g=fr, det=True, seg=8, aneis=5)
    R('lamp_sup', (0.06, 0.3, 0.06), (-0.25, -0.15, 3.1), base, r=0.02, seg=1, g=fr, det=True)
    R('numero', (0.34, 0.03, 0.22), (-1.1, -0.27, 3.42), ouro, r=0.04, seg=1, g=fr, det=True)
    for nome, (loc, rz) in lados(W, D).items():
        if nome == 'frente':
            continue
        f = face(nome, loc, rz, g=root)
        larg = D if nome != 'tras' else W
        for s in ((-1, 1) if larg > 5 else (0,)):
            for z in (1.3, 4.3):
                janela(f, nome + '_j', s * larg * 0.22, z, 0.9, 1.3, branco, vidro, nx=2, ny=2, mol=0.13)
    arbusto(root, 'arb_e', (-W / 2 - 0.35, -D / 2 - 0.2, 0.45), 0.6, folha, (flor1, flor2), seed=2)
    arbusto(root, 'arb_d', (W / 2 + 0.3, -D / 2 + 0.6, 0.4), 0.55, folha, (flor3, flor2), seed=5)
    return root


ITENS = [('casa_holandesa', holandesa, 5000, 1024)]
