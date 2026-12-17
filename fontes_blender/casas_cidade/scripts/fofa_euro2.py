import math
from lib import begin_item, CTX, plain, group
from cfofo import *
from c4 import *
from fofa_eua2 import gable


def lateral(g, nome, W, D, sub, z, mt, mte, mparede, beiral=0.4, lb=0.35, passo=0.28, canal=False, mponta=None):
    sg = group(nome + '_rot', (0, 0, 0), (0, 0, PI / 2), parent=g)
    if canal:
        telhado(sg, nome, D / 2, W, sub, 0.22, beiral, mt, z + 0.05, r=0.08, cume=mte, lado_beiral=lb)
        canais(sg, nome + '_c', D / 2, W, sub, 0.22, beiral, mte, z + 0.05, passo=0.3, larg=0.14, alt=0.09, lado_beiral=lb, pontas=mponta)
        oitao(sg, nome + '_of', D / 2, sub, -W / 2, z, mparede, t=0.3)
        oitao_tras(sg, nome + '_ot', D / 2, sub, W / 2, z, mparede, t=0.3)
    else:
        gable(sg, nome, D / 2, W, sub, z, mt, mte, mparede, beiral=beiral, lb=lb, passo=passo)
    return sg


def faces4(g, W, D):
    return {k: face(k, loc, rz, g=g) for k, (loc, rz) in lados(W, D).items()}


def portuguesa():
    root = begin_item('casa_portuguesa', CTX['bcol'])
    m = mats_base('pt')
    az = suave('pt_az', '#4FA58C', 0.08, 3.5)
    az_l = plain('pt_az_l', '#DDEFE6', 0.4)
    az_d = plain('pt_az_d', '#2F7A66', 0.4)
    telha = suave('pt_telha', '#D9774E', 0.07, 2.0)
    telha_e = suave('pt_telha_e', '#BE6440', 0.06, 2.0)
    pedra = suave('pt_pedra', '#EDE4D3', 0.05, 2.0)
    calc_b = suave('pt_calc', '#F2EEE6', 0.04, 2.0)
    calc_p = plain('pt_calc_p', '#4B4B4B', 0.8)
    porta_c = suave('pt_porta', '#7B4A2F', 0.05, 2.0, 0.5)
    W, D, H = 6.4, 7.0, 6.2
    g = group('corpo_g', (0, 0.8, 0), parent=root)
    R('corpo', (W, D, H), (0, 0, H / 2), az, r=0.1, g=g)
    R('soco', (W + 0.1, D + 0.1, 0.7), (0, 0, 0.35), pedra, r=0.08, seg=1, g=g)
    R('cornija', (W + 0.5, D + 0.5, 0.3), (0, 0, H + 0.1), pedra, r=0.1, seg=1, g=g)
    for sx in (-1, 1):
        R('cunhal', (0.4, D + 0.08, H), (sx * (W / 2 - 0.15), 0, H / 2), pedra, r=0.07, seg=1, g=g)
    R('cinta', (W + 0.12, D + 0.12, 0.2), (0, 0, 3.1), pedra, r=0.06, seg=1, g=g)
    quatro_aguas(g, 'telhado', W + 0.4, D + 0.4, W - 2.2, 0.0, 1.9, H + 0.25, telha, r=0.1, seg=1)
    faixas_quatro(g, 'tel_f', W + 0.4, D + 0.4, W - 2.2, 0.0, 1.9, H + 0.25, telha_e, n=5)
    f = faces4(g, W, D)
    for k in ('frente', 'tras', 'esquerda', 'direita'):
        L = W if k in ('frente', 'tras') else D
        ripas(f[k], 'az_v' + k, -L / 2 + 0.5, L / 2 - 0.5, 0.75, H - 0.1, az_l, passo=0.3, larg=0.025, vertical=True)
        ripas(f[k], 'az_h' + k, -L / 2 + 0.5, L / 2 - 0.5, 0.75, H - 0.1, az_l, passo=0.3, larg=0.025, vertical=False)
        n = int((L - 1.0) / 0.6)
        for i in range(n):
            for j in range(int((H - 0.9) / 0.6)):
                ESF('az_p', 0.07, (-L / 2 + 0.8 + i * 0.6, -0.02, 0.95 + j * 0.6), az_d, g=f[k], det=True, seg=6, aneis=3, esc=(1, 0.3, 1))
    fr = f['frente']
    porta(fr, 'porta', -1.6, 1.0, 2.4, pedra, porta_c, m['ferro'], arco=False, tabuas=2)
    for x in (0.3, 1.9):
        janela(fr, 'jf', x, 0.9, 0.9, 1.5, pedra, m['vidro'], nx=2, ny=3, mol=0.16, cruz=m['branco'])
    for x in (-1.6, 0.3, 1.9):
        janela(fr, 'jf2', x, 3.5, 0.9, 2.0, pedra, m['vidro'], nx=2, ny=3, mol=0.16, cruz=m['branco'])
    R('sacada', (2.6, 0.8, 0.14), (-0.65, -0.4, 3.4), pedra, r=0.05, seg=1, g=fr)
    grade(fr, 'gr_s', (-1.9, -0.75), (0.6, -0.75), 3.45, 0.9, m['ferro'], passo=0.12, larg=0.05, bal=0.03)
    grade(fr, 'gr_s2', (-1.9, -0.75), (-1.9, -0.05), 3.45, 0.9, m['ferro'], passo=0.12, larg=0.05, bal=0.03)
    grade(fr, 'gr_s3', (0.6, -0.75), (0.6, -0.05), 3.45, 0.9, m['ferro'], passo=0.12, larg=0.05, bal=0.03)
    for k in ('esquerda', 'direita', 'tras'):
        L = W if k == 'tras' else D
        for x in (-L / 4, L / 4):
            janela(f[k], 'jl' + k, x, 0.9, 0.9, 1.5, pedra, m['vidro'], nx=2, ny=3, mol=0.16, cruz=m['branco'])
            janela(f[k], 'jl2' + k, x, 3.5, 0.9, 1.7, pedra, m['vidro'], nx=2, ny=3, mol=0.16, cruz=m['branco'])
    R('calcada', (W + 1.4, 3.0, 0.08), (0, -D / 2 - 1.5, 0.04), calc_b, r=0.03, seg=1, g=g)
    for i in range(9):
        t = i / 8
        x = -W / 2 - 0.5 + t * (W + 1.0)
        R('onda', (0.7, 0.18, 0.02), (x, -D / 2 - 1.5 + 0.6 * math.sin(t * 2 * PI * 2), 0.085), calc_p, r=0.05, seg=1, rot=(0, 0, 0.8 * math.cos(t * 2 * PI * 2)), g=g, det=True)
    arvore(g, 'arv', (W / 2 + 0.3, -D / 2 - 2.2, 0), m['tronco'], m['folha'], h=3.6, r=1.1)
    return root


def bavara():
    root = begin_item('casa_bavara', CTX['bcol'])
    m = mats_base('ba')
    br = suave('ba_br', '#F7F1E6', 0.04, 3.0, 0.7)
    telha = suave('ba_telha', '#4A3E3A', 0.07, 2.0)
    telha_e = suave('ba_telha_e', '#3A302D', 0.06, 2.0)
    verde = suave('ba_verde', '#4E7A5A', 0.05, 2.0, 0.5)
    ocre = plain('ba_ocre', '#B79B6C', 0.6)
    mad = madeira('ba_mad', '#7A5236', '#5E3E28')
    cinza = suave('ba_cinza', '#B9B7B2', 0.05, 2.0)
    W, D, H = 7.8, 8.0, 5.8
    g = group('corpo_g', (0, 0.6, 0), parent=root)
    R('corpo', (W, D, H), (0, 0, H / 2), br, r=0.12, g=g)
    R('soco', (W + 0.1, D + 0.1, 0.5), (0, 0, 0.25), cinza, r=0.06, seg=1, g=g)
    sub = 3.2
    gable(g, 'tel', W / 2, D, sub, H, telha, telha_e, br, beiral=1.0, lb=0.8, esp=0.3)
    for s in (-1, 1):
        for k in (0.25, 0.55, 0.8):
            x = s * (W / 2 + 0.9) * (1 - k)
            R('mao', (0.2, 0.9, 0.22), (x, -D / 2 - 0.4, H + sub * k - 0.15), mad, r=0.05, seg=1, g=g)
    f = faces4(g, W, D)
    fr = f['frente']
    for x in (-1.9, 1.9):
        R('vitrine_m', (2.1, 0.16, 1.9), (x, -0.06, 1.55), mad, r=0.06, seg=1, g=fr)
        R('vitrine_v', (1.8, 0.05, 1.6), (x, -0.15, 1.55), m['vidro'], r=0.03, seg=1, g=fr)
    porta(fr, 'porta', 0, 1.0, 2.2, mad, mad, m['ferro'], arco=True, tabuas=2)
    zs = 3.5
    for x in (-2.4, -0.8, 0.8, 2.4):
        janela(fr, 'jf', x, zs, 0.8, 1.15, br, m['vidro'], nx=2, ny=2, mol=0.1, venez=verde)
        for dx in (-0.25, 0, 0.25):
            ESF('orn', 0.11, (x + dx, -0.03, zs + 1.45 + (0.08 if dx == 0 else 0)), ocre, g=fr, det=True, seg=6, aneis=4, esc=(1.5, 0.3, 0.8))
    janela(fr, 'jo', -0.7, H + 0.5, 0.65, 0.9, br, m['vidro'], nx=1, ny=2, mol=0.1, venez=verde)
    janela(fr, 'jo2', 0.7, H + 0.5, 0.65, 0.9, br, m['vidro'], nx=1, ny=2, mol=0.1, venez=verde)
    R('sac_piso', (4.4, 1.1, 0.2), (0.8, -0.55, zs - 0.35), mad, r=0.05, seg=1, g=fr)
    R('sac_frente', (4.4, 0.12, 0.9), (0.8, -1.05, zs + 0.15), mad, r=0.04, seg=1, g=fr)
    for s in (-1, 1):
        R('sac_lado', (0.12, 1.0, 0.9), (0.8 + s * 2.15, -0.55, zs + 0.15), mad, r=0.04, seg=1, g=fr)
    floreira(fr, 'flor_s', 0.8, zs + 0.7, 4.0, mad, m['folha'], (m['flor3'], m['flor1']), seed=3, prof=0.3)
    for k in ('esquerda', 'direita', 'tras'):
        L = W if k == 'tras' else D
        for x in (-L / 4, L / 4):
            janela(f[k], 'jl' + k, x, 1.0, 0.8, 1.15, br, m['vidro'], nx=2, ny=2, mol=0.1, venez=verde)
            janela(f[k], 'jl2' + k, x, zs, 0.8, 1.15, br, m['vidro'], nx=2, ny=2, mol=0.1, venez=verde)
    chamine(g, 'cham', 1.6, 1.5, H + 1.0, 2.6, 0.6, br, telha)
    R('banco_fl', (1.0, 0.6, 0.45), (2.6, -D / 2 - 1.4, 0.22), mad, r=0.05, seg=1, g=g)
    arbusto(g, 'fl', (2.6, -D / 2 - 1.4, 0.55), 0.35, m['folha'], (m['flor2'], m['flor3']), seed=4)
    return root


def francesa():
    root = begin_item('casa_francesa', CTX['bcol'])
    m = mats_base('fr')
    pedra = suave('fr_pedra', '#A9A496', 0.12, 1.4, 0.95)
    pedra_l = plain('fr_pedra_l', '#C2BDAF', 0.9)
    pedra_d = plain('fr_pedra_d', '#8E897C', 0.9)
    ard = suave('fr_ard', '#6B717A', 0.07, 2.0)
    ard_e = suave('fr_ard_e', '#585E67', 0.06, 2.0)
    azul = suave('fr_azul', '#2F7BD0', 0.05, 2.0, 0.5)
    branco = m['branco']
    hort = plain('fr_hort', '#B9C8F0', 0.6)
    hort2 = plain('fr_hort2', '#E8E2F4', 0.6)
    W, D, H = 7.6, 5.8, 5.4
    g = group('corpo_g', (0, 1.0, 0), parent=root)
    R('corpo', (W, D, H), (0, 0, H / 2), pedra, r=0.1, g=g)
    lateral(g, 'tel', W, D, 2.7, H, ard, ard_e, pedra, beiral=0.3, lb=0.15)
    f = faces4(g, W, D)
    import random
    rnd = random.Random(5)
    for k in f:
        L = W if k in ('frente', 'tras') else D
        for i in range(70):
            x = -L / 2 + 0.3 + rnd.random() * (L - 0.6)
            z = 0.2 + rnd.random() * (H - 0.4)
            R('pedrinha', (0.35 + rnd.random() * 0.35, 0.03, 0.18 + rnd.random() * 0.12), (x, -0.01, z), pedra_l if i % 2 else pedra_d, r=0.05, seg=1, g=f[k], det=True)
    fr = f['frente']
    porta(fr, 'porta', -1.3, 0.95, 2.1, pedra_l, azul, m['ferro'], arco=False, tabuas=3)
    for x, z in ((1.4, 0.8), (-1.3, 3.2), (1.4, 3.2)):
        janela(fr, 'jf', x, z, 0.8, 1.2, pedra_l, m['vidro'], nx=2, ny=2, mol=0.12, venez=azul, cruz=branco)
    for k in ('esquerda', 'direita'):
        janela(f[k], 'jl' + k, 0, 3.6, 0.6, 0.8, pedra_l, m['vidro'], nx=1, ny=2, mol=0.1, venez=azul)
        chamine(g, 'cham', (W / 2 - 0.35) * (-1 if k == 'esquerda' else 1), 0, H + 2.0, 1.4, 0.8, pedra, pedra_l)
    for x in (-1.6, 1.6):
        janela(f['tras'], 'jt', x, 0.9, 0.8, 1.1, pedra_l, m['vidro'], nx=2, ny=2, mol=0.12, venez=azul)
    yw = -D / 2 - 2.2
    R('muro_e', (3.6, 0.45, 0.9), (-W / 2 + 1.5, yw, 0.45), pedra, r=0.1, seg=1, g=g)
    R('muro_d', (2.2, 0.45, 0.9), (W / 2 - 0.9, yw, 0.45), pedra, r=0.1, seg=1, g=g)
    cerca(g, 'portao', (0.2, yw), (1.9, yw), azul, h=1.1, passo=0.18)
    for x in (-2.6, -0.9, 2.8):
        arbusto(g, 'hort', (x, -D / 2 - 1.0, 0.45), 0.6, m['folha'], (hort, hort2), seed=int(x * 7) + 20)
    return root


def espanhola():
    root = begin_item('casa_espanhola', CTX['bcol'])
    m = mats_base('es')
    br = suave('es_br', '#FAF6EE', 0.05, 2.6, 0.8)
    vinho = suave('es_vinho', '#7A3B33', 0.07, 2.0)
    telha = suave('es_telha', '#D06A45', 0.07, 2.0)
    telha_e = suave('es_telha_e', '#B95736', 0.06, 2.0)
    mad = madeira('es_mad', '#5E3B27', '#45291B')
    ocre = suave('es_ocre', '#E9C98E', 0.06, 2.0)
    vaso = plain('es_vaso', '#C4643E', 0.7)
    W, D, H = 8.0, 7.0, 6.0
    g = group('corpo_g', (0, 0.6, 0), parent=root)
    R('corpo', (W, D, H), (0, 0, H / 2), br, r=0.12, g=g)
    R('rodape', (W + 0.08, D + 0.08, 1.3), (0, 0, 0.65), vinho, r=0.08, seg=1, g=g)
    R('beiral', (W + 0.5, D + 0.5, 0.3), (0, 0, H - 0.05), mad, r=0.08, seg=1, g=g)
    lateral(g, 'tel', W, D, 1.9, H + 0.1, telha, telha_e, br, beiral=0.45, lb=0.3, canal=True, mponta=telha_e)
    f = faces4(g, W, D)
    fr = f['frente']
    for s in (-1, 1):
        R('pilastra', (0.45, 0.16, H - 1.4), (s * (W / 2 - 0.3), -0.06, 1.3 + (H - 1.4) / 2), ocre, r=0.06, seg=1, g=fr)
    R('portal', (2.3, 0.22, 3.3), (0, -0.08, 1.65), ocre, r=0.08, seg=2, g=fr)
    pts = [(-1.3, 0)] + [(1.3 * math.cos(t), 0.55 * math.sin(t) + (0.25 if 0.6 < t < 2.5 else 0)) for t in [PI - k * PI / 10 for k in range(11)]][1:] + [(1.3, 0)]
    pts = [(-1.35, 0.0), (-1.35, 0.3), (-0.9, 0.5), (-0.5, 0.8), (-0.2, 1.05), (0.0, 1.15), (0.2, 1.05), (0.5, 0.8), (0.9, 0.5), (1.35, 0.3), (1.35, 0.0)]
    PERFIL('frontao', pts, 0.24, (0, -0.1 + 0.24, 3.3), ocre, g=fr, bev=0.05)
    ESF('pinha', 0.16, (0, -0.25, 4.55), ocre, g=fr, seg=8, aneis=5)
    for s in (-1, 1):
        ESF('voluta', 0.18, (s * 1.1, -0.25, 3.55), ocre, g=fr, seg=8, aneis=5, esc=(1, 0.6, 1))
    R('porta_p', (1.3, 0.06, 2.5), (0, -0.22, 1.25), mad, r=0.04, seg=1, g=fr)
    for i in range(2):
        for j in range(4):
            ESF('estrela', 0.12, (-0.3 + i * 0.6, -0.27, 0.45 + j * 0.55), mad, g=fr, det=True, seg=6, aneis=3, esc=(1, 0.4, 1))
    for x in (-2.6, 2.6):
        janela(fr, 'jf', x, 1.6, 0.85, 1.4, mad, m['vidro'], nx=2, ny=3, mol=0.12)
        R('reja', (1.0, 0.2, 1.5), (x, -0.25, 2.3), m['ferro'], r=0.03, seg=1, g=fr, det=True)
    for x in (-2.6, 0, 2.6):
        janela(fr, 'jf2', x, 3.9, 0.85, 1.5, mad, m['vidro'], nx=2, ny=3, mol=0.12)
    for x in (-2.6, 2.6):
        R('sac_p', (1.6, 0.75, 0.16), (x, -0.38, 3.82), mad, r=0.05, seg=1, g=fr)
        grade(fr, 'sac_g' + str(x), (x - 0.75, -0.7), (x + 0.75, -0.7), 3.85, 0.85, mad, passo=0.14, larg=0.08, bal=0.05)
        for s in (-1, 1):
            R('vaso', (0.24, 0.24, 0.22), (x + s * 0.55, -0.55, 4.85), vaso, r=0.08, seg=1, g=fr)
            ESF('vfl', 0.18, (x + s * 0.55, -0.55, 5.08), m['folha'], g=fr, seg=6, aneis=4)
            ESF('vfl_f', 0.08, (x + s * 0.55, -0.65, 5.18), m['flor3'], g=fr, det=True, seg=6, aneis=3)
    for k in ('esquerda', 'direita', 'tras'):
        L = W if k == 'tras' else D
        for x in (-L / 4, L / 4):
            janela(f[k], 'jl' + k, x, 1.6, 0.8, 1.3, mad, m['vidro'], nx=2, ny=2, mol=0.12)
            janela(f[k], 'jl2' + k, x, 3.9, 0.8, 1.3, mad, m['vidro'], nx=2, ny=2, mol=0.12)
    RC('lanterna', 0.12, 0.35, (1.6, -D / 2 - 0.3, 2.6), m['ferro'], verts=6, g=g, bev=0.03)
    return root


def alema():
    root = begin_item('casa_alema', CTX['bcol'])
    m = mats_base('al')
    br = suave('al_br', '#F7F2E8', 0.04, 3.0, 0.7)
    mad = suave('al_mad', '#5A3B2A', 0.06, 2.0, 0.7)
    telha = suave('al_telha', '#C9603F', 0.07, 2.0)
    telha_e = suave('al_telha_e', '#B04F31', 0.06, 2.0)
    pedra = suave('al_pedra', '#B6AE9F', 0.08, 1.6, 0.9)
    W, D, H1, H2 = 6.4, 7.2, 2.9, 2.7
    g = group('corpo_g', (0, 0.6, 0), parent=root)
    R('terreo', (W, D, H1), (0, 0, H1 / 2), br, r=0.1, g=g)
    R('soco', (W + 0.08, D + 0.08, 0.5), (0, 0, 0.25), pedra, r=0.06, seg=1, g=g)
    J = 0.35
    R('viga1', (W + 2 * J + 0.1, D + 2 * J + 0.1, 0.3), (0, 0, H1 + 0.1), mad, r=0.08, seg=1, g=g)
    R('andar', (W + 2 * J, D + 2 * J, H2), (0, 0, H1 + 0.25 + H2 / 2), br, r=0.1, g=g)
    zt = H1 + 0.25 + H2
    R('viga2', (W + 2 * J + 0.1, D + 2 * J + 0.1, 0.24), (0, 0, zt), mad, r=0.07, seg=1, g=g)
    sub = 3.6
    gable(g, 'tel', W / 2 + J, D + 2 * J, sub, zt, telha, telha_e, br, beiral=0.35, lb=0.3)

    def enxaimel(fc, L, z0, z1, y=-0.02):
        n = max(2, int(L / 1.1))
        xs = [-L / 2 + 0.12 + i * (L - 0.24) / n for i in range(n + 1)]
        for x in xs:
            R('ex_v', (0.16, 0.05, z1 - z0), (x, y, (z0 + z1) / 2), mad, r=0.02, seg=1, g=fc, det=True)
        R('ex_h', (L - 0.1, 0.05, 0.14), (0, y, z0 + (z1 - z0) * 0.42), mad, r=0.02, seg=1, g=fc, det=True)
        for i in range(n):
            if i % 2 == 0:
                a, b = xs[i], xs[i + 1]
                ang = math.atan2(z1 - z0, b - a) * (1 if i % 4 == 0 else -1)
                R('ex_d', (math.hypot(b - a, (z1 - z0) * 0.42) + 0.05, 0.05, 0.13), ((a + b) / 2, y, z0 + (z1 - z0) * 0.21), mad, r=0.02, seg=1, rot=(0, -math.atan2((z1 - z0) * 0.42, (b - a)) * (1 if i % 4 == 0 else -1), 0), g=fc, det=True)
    f1 = faces4(g, W, D)
    f2 = {k: face('a' + k, loc, rz, g=g) for k, (loc, rz) in lados(W + 2 * J, D + 2 * J).items()}
    for k in f1:
        L1 = W if k in ('frente', 'tras') else D
        L2 = L1 + 2 * J
        enxaimel(f1[k], L1, 0.5, H1)
        enxaimel(f2[k], L2, H1 + 0.25, zt - 0.1)
    fg = face('fg', (0, -D / 2 - J - 0.03, 0), 0, g=g)
    for zz, hw in ((zt + 0.9, 1.0), (zt + 2.1, 0.5)):
        R('ex_go', (2 * hw * (W / 2 + J) * (1 - (zz - zt) / sub) * 1.0, 0.05, 0.14), (0, -0.02, zz), mad, r=0.02, seg=1, g=fg, det=True)
    R('ex_gv', (0.16, 0.05, sub - 0.4), (0, -0.02, zt + (sub - 0.4) / 2), mad, r=0.02, seg=1, g=fg, det=True)
    for x in (-0.75, 0.75):
        janela(fg, 'jg', x, zt + 0.25, 0.55, 0.6, mad, m['vidro'], nx=1, ny=2, mol=0.1)
    fr = f1['frente']
    porta(fr, 'porta', -1.5, 1.0, 2.15, mad, mad, m['ferro'], arco=False, tabuas=3)
    for x in (0.6, 2.0):
        janela(fr, 'jf', x, 0.95, 0.75, 1.2, br, m['vidro'], nx=2, ny=2, mol=0.12, cruz=br)
    for x in (-2.2, -0.75, 0.75, 2.2):
        janela(f2['frente'], 'jf2', x, H1 + 0.75, 0.75, 1.25, br, m['vidro'], nx=2, ny=2, mol=0.12, cruz=br)
        floreira(f2['frente'], 'fl', x, H1 + 0.48, 0.95, mad, m['folha'], (m['flor3'], m['flor1']), seed=int(x * 3) + 7, prof=0.26)
    for k in ('esquerda', 'direita', 'tras'):
        L = W if k == 'tras' else D
        for x in (-L / 4, L / 4):
            janela(f1[k], 'jl' + k, x, 0.95, 0.75, 1.15, br, m['vidro'], nx=2, ny=2, mol=0.12, cruz=br)
            janela(f2[k], 'jl2' + k, x, H1 + 0.75, 0.75, 1.15, br, m['vidro'], nx=2, ny=2, mol=0.12, cruz=br)
    RC('lampiao', 0.08, 2.6, (2.6, -D / 2 - 1.2, 1.3), m['ferro'], verts=6, g=g, bev=0.02)
    RC('lamp_c', 0.22, 0.45, (2.6, -D / 2 - 1.2, 2.75), m['ferro'], verts=6, r2=0.12, g=g, bev=0.03)
    return root


def italiana():
    root = begin_item('casa_italiana', CTX['bcol'])
    m = mats_base('it')
    am = suave('it_am', '#F6C232', 0.06, 2.4, 0.8)
    verde = suave('it_verde', '#2F7A4E', 0.05, 2.0, 0.5)
    telha = suave('it_telha', '#C96A43', 0.07, 2.0)
    telha_e = suave('it_telha_e', '#AE5634', 0.06, 2.0)
    laranja = suave('it_cortina', '#D9692B', 0.06, 2.0, 0.9)
    piso_m = suave('it_piso', '#D9CDBE', 0.05, 2.0)
    W, D, H = 6.6, 6.4, 5.6
    g = group('corpo_g', (0, 0.4, 0), parent=root)
    R('corpo', (W, D, H), (0, 0, H / 2), am, r=0.12, g=g)
    R('beiral', (W + 0.4, D + 0.4, 0.25), (0, 0, H), m['branco'], r=0.08, seg=1, g=g)
    quatro_aguas(g, 'telhado', W + 0.5, D + 0.5, W - 1.5, 0.0, 1.2, H + 0.1, telha, r=0.1, seg=1)
    faixas_quatro(g, 'tel_f', W + 0.5, D + 0.5, W - 1.5, 0.0, 1.2, H + 0.1, telha_e, n=4)
    RC('cham', 0.25, 1.6, (1.8, 1.0, H + 0.8), m['branco'], verts=10, g=g, bev=0.05)
    RC('cham_t', 0.55, 0.7, (1.8, 1.0, H + 2.6), m['branco'], verts=10, r2=0.25, g=g, bev=0.06, rot=(PI, 0, 0))
    f = faces4(g, W, D)
    fr = f['frente']
    R('portal', (1.6, 0.18, 2.5), (0, -0.05, 1.25), m['branco'], r=0.05, seg=1, g=fr)
    R('cortina', (1.25, 0.06, 2.2), (0, -0.16, 1.15), laranja, r=0.04, seg=1, g=fr)
    ripas(fr, 'dobra', -0.55, 0.55, 0.1, 2.2, escurece('#D9692B', 0.85) and laranja, passo=0.14, larg=0.05, prof=0.03, y=-0.18, vertical=True)
    R('marquise', (2.4, 0.55, 0.06), (0, -0.3, 2.65), m['ferro'], r=0.02, seg=1, g=fr)
    R('degrau', (1.8, 0.5, 0.16), (0, -0.25, 0.08), piso_m, r=0.04, seg=1, g=fr)
    for x in (-2.2, 2.2):
        janela(fr, 'jf', x, 1.0, 0.95, 1.35, m['branco'], m['vidro'], nx=1, ny=1, mol=0.16, peit=m['branco'])
        for s in (-1, 1):
            R('folha_v', (0.45, 0.07, 1.3), (x + s * 0.27, -0.2, 1.65), verde, r=0.04, seg=1, g=fr)
    for x in (-2.2, 0, 2.2):
        janela(fr, 'jf2', x, 3.5, 0.85, 1.3, m['branco'], m['vidro'], nx=1, ny=1, mol=0.15, peit=m['branco'])
        for s in (-1, 1):
            R('folha_v2', (0.12, 0.45, 1.25), (x + s * 0.62, -0.25, 4.15), verde, r=0.04, seg=1, g=fr)
    R('numero', (0.45, 0.03, 0.2), (0, -0.04, 3.05), m['branco'], r=0.02, seg=1, g=fr, det=True)
    for k in ('esquerda', 'direita', 'tras'):
        L = W if k == 'tras' else D
        for x in (-L / 4, L / 4):
            janela(f[k], 'jl' + k, x, 1.0, 0.85, 1.3, m['branco'], m['vidro'], nx=1, ny=1, mol=0.15, venez=verde)
            janela(f[k], 'jl2' + k, x, 3.5, 0.85, 1.3, m['branco'], m['vidro'], nx=1, ny=1, mol=0.15, venez=verde)
    R('calcada', (W + 0.8, 1.6, 0.06), (0, -D / 2 - 0.8, 0.03), piso_m, r=0.03, seg=1, g=g)
    for x in (-3.0, 3.0):
        R('vaso', (0.5, 0.5, 0.5), (x, -D / 2 - 0.5, 0.25), telha, r=0.12, seg=1, g=g)
        arbusto(g, 'vflor', (x, -D / 2 - 0.5, 0.65), 0.35, m['folha'], (m['flor1'], m['flor3']), seed=int(x) + 9)
    return root


ITENS = [('casa_portuguesa', portuguesa, 5000, 1024), ('casa_bavara', bavara, 5000, 1024), ('casa_francesa', francesa, 5000, 1024),
         ('casa_espanhola', espanhola, 5000, 1024), ('casa_alema', alema, 5000, 1024), ('casa_italiana', italiana, 5000, 1024)]
