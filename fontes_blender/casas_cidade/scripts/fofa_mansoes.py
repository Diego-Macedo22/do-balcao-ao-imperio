import math, json, os
from lib import begin_item, CTX, plain, group
from cfofo import *
from c4 import *
from fofa_euro2 import faces4
from cbase import B as BX


def pergola(g, nome, xc, yc, w, d, h, mat):
    for sx in (-1, 1):
        for sy in (-1, 1):
            BX(nome + '_c', (0.2, 0.2, h), (xc + sx * (w / 2 - 0.1), yc + sy * (d / 2 - 0.1), h / 2), mat, g=g)
    for sy in (-1, 1):
        R(nome + '_v', (w + 0.3, 0.16, 0.22), (xc, yc + sy * (d / 2 - 0.1), h), mat, r=0.05, seg=1, g=g)
    n = int(w / 0.9)
    for i in range(n + 1):
        BX(nome + '_r', (0.1, d + 0.4, 0.16), (xc - w / 2 + i * w / n, yc, h + 0.17), mat, g=g)


def mansao_colonial():
    root = begin_item('mansao_colonial', CTX['bcol'])
    m = mats_base('mc')
    tij = suave('mc_tij', '#B4553F', 0.08, 2.6)
    junta = suave('mc_junta', '#E3C9B4', 0.05, 2.0)
    ard = suave('mc_ard', '#7A828E', 0.07, 2.0)
    ard_e = suave('mc_ard_e', '#666D78', 0.06, 2.0)
    preto = suave('mc_preto', '#353A42', 0.05, 2.0, 0.5)
    hera = suave('mc_hera', '#5E9A55', 0.1, 3.0)
    cascalho = suave('mc_casc', '#E6DDCC', 0.06, 2.0, 0.95)
    porta_c = suave('mc_porta', '#6E2E2A', 0.05, 2.0, 0.5)
    br = m['branco']
    W, D, H, z0 = 15.0, 8.5, 6.4, 0.5
    g = group('corpo_g', (0, 1.5, 0), parent=root)
    R('base', (W + 0.2, D + 0.2, z0), (0, 0, z0 / 2), m['pedra'], r=0.08, seg=1, g=g)
    R('corpo', (W, D, H), (0, 0, z0 + H / 2), tij, r=0.12, g=g)
    ripado(g, 'jun', W, D, z0, z0 + H, junta, passo=0.2, larg=0.025)
    R('cornija', (W + 0.35, D + 0.35, 0.3), (0, 0, z0 + H), br, r=0.08, seg=1, g=g)
    zt = z0 + H + 0.1
    quatro_aguas(g, 'telhado', W + 0.7, D + 0.7, W - 5.0, 0.0, 3.0, zt, ard, r=0.1, seg=1)
    faixas_quatro(g, 'tel_f', W + 0.7, D + 0.7, W - 5.0, 0.0, 3.0, zt, ard_e, n=6)
    for x in (-W / 2 + 0.6, W / 2 - 0.6):
        chamine(g, 'cham', x, 0, zt - 0.5, 3.6, 0.9, tij, br)
    f = faces4(g, W, D)
    fr = f['frente']
    R('hera', (W - 0.4, 0.3, 1.2), (0, -0.12, z0 + H / 2 - 0.4), hera, r=0.15, seg=1, g=fr, det=True)
    zs = z0 + H / 2 + 0.3
    for x in (-5.6, -3.4, 3.4, 5.6):
        janela(fr, 'jf', x, z0 + 0.6, 0.9, 1.6, br, m['vidro'], nx=2, ny=3, mol=0.12)
        janela(fr, 'jf2', x, zs + 0.3, 0.9, 1.5, br, m['vidro'], nx=2, ny=3, mol=0.12, venez=preto)
    pw, pd = 5.2, 2.6
    yp = -D / 2 - pd / 2
    R('portico_piso', (pw + 0.6, pd + 0.2, z0 + 0.1), (0, yp, (z0 + 0.1) / 2), tij, r=0.06, seg=1, g=g)
    R('portico_fundo', (pw, 0.2, H), (0, -D / 2 - 0.05, z0 + H / 2), br, r=0.06, seg=1, g=g)
    hc = H - 0.2
    for x in (-pw / 2 + 0.3, -0.9, 0.9, pw / 2 - 0.3):
        RC('col', 0.28, hc, (x, yp - pd / 2 + 0.4, z0 + hc / 2), br, verts=10, g=g, bev=0.04)
        R('col_b', (0.7, 0.7, 0.25), (x, yp - pd / 2 + 0.4, z0 + 0.12), br, r=0.05, seg=1, g=g)
    R('entabl', (pw + 0.6, pd + 0.4, 0.5), (0, yp + 0.1, z0 + hc + 0.2), br, r=0.08, seg=1, g=g)
    fp = face('fp', (0, yp - pd / 2 + 0.2, 0), 0, g=g)
    oitao(g, 'front', pw / 2 + 0.4, 1.6, yp - pd / 2 - 0.1, z0 + hc + 0.45, br, t=pd + 0.7, base=0.05)
    aba(g, 'front_t1', -1.5, -D / 2, z0 + hc + 2.15, yp - pd / 2 - 0.15, z0 + hc + 2.15, 0.01, 0.01, br)
    pg = group('pt', (0, yp + 0.1, 0), parent=g)
    telhado(pg, 'front_tel', pw / 2 + 0.4, pd + 0.6, 1.6, 0.18, 0.2, ard, z0 + hc + 0.47, r=0.06, cume=ard_e, lado_beiral=0.05)
    RC('oculo', 0.35, 0.1, (0, yp - pd / 2 - 0.2, z0 + hc + 1.15), m['vidro'], verts=12, rot=(PI / 2, 0, 0), g=g, bev=0.02)
    RC('oculo_m', 0.45, 0.06, (0, yp - pd / 2 - 0.17, z0 + hc + 1.15), br, verts=12, rot=(PI / 2, 0, 0), g=g, bev=0.02)
    fp2 = face('fp2', (0, -D / 2 - 0.15, 0), 0, g=g)
    porta(fp2, 'porta', 0, 1.3, 2.6, br, porta_c, m['ferro'], arco=True, tabuas=2, z0=z0)
    janela(fp2, 'jp', 0, zs + 0.3, 1.0, 1.5, br, m['vidro'], nx=2, ny=3, mol=0.12)
    for x in (-1.9, 1.9):
        janela(fp2, 'jp2', x, z0 + 0.6, 0.8, 1.6, br, m['vidro'], nx=2, ny=3, mol=0.12)
    R('balcao', (2.0, 0.9, 0.15), (0, -D / 2 - 0.6, zs + 0.15), br, r=0.04, seg=1, g=g)
    grade(g, 'balc_g', (-1.0, -D / 2 - 1.0), (1.0, -D / 2 - 1.0), zs + 0.15, 0.8, m['ferro'], passo=0.12, larg=0.05, bal=0.03)
    for k in ('esquerda', 'direita', 'tras'):
        L = W if k == 'tras' else D
        xs = (-L / 3, 0, L / 3) if k == 'tras' else (-L / 4, L / 4)
        for x in xs:
            janela(f[k], 'jl' + k, x, z0 + 0.6, 0.9, 1.6, br, m['vidro'], nx=2, ny=3, mol=0.12)
            janela(f[k], 'jl2' + k, x, zs + 0.3, 0.9, 1.5, br, m['vidro'], nx=2, ny=3, mol=0.12)
    escada(g, 'deg', 0, yp - pd / 2 - 0.1, 3.0, z0 + 0.1, m['pedra'], n=2, passo=0.4)
    R('caminho', (4.0, 10.0, 0.05), (0, yp - pd / 2 - 5.6, 0.025), cascalho, r=0.03, seg=1, g=g)
    for s in (-1, 1):
        pergola(g, 'perg', s * 5.0, -D / 2 - 2.4, 4.0, 2.2, 2.3, br)
        for x in (s * 7.2,):
            arbusto(g, 'cerca_viva', (x, -D / 2 - 0.5, 0.45), 0.6, m['folha_e'], None, esc=(1.8, 0.8, 0.75))
        arbusto(g, 'flor', (s * 2.6, yp - pd / 2 - 1.4, 0.3), 0.4, m['folha'], (m['flor1'], m['flor3']), seed=3 + s)
    return root


def mansao_branca():
    root = begin_item('mansao_branca', CTX['bcol'])
    m = mats_base('mb')
    br = suave('mb_br', '#FBF8F2', 0.03, 3.0, 0.6)
    br_e = suave('mb_br_e', '#E8E2D6', 0.04, 3.0, 0.6)
    vidro = plain('mb_vidro', '#5F8FA0', 0.1)
    marmore = suave('mb_marm', '#EFEAE2', 0.04, 2.0, 0.4)
    bronze = plain('mb_bronze', '#3E3A36', 0.5)
    vaso = plain('mb_vaso', '#B0644A', 0.7)
    W, D, z0, H1, H2 = 13.0, 9.0, 1.6, 3.6, 3.4
    g = group('corpo_g', (0, 2.2, 0), parent=root)
    R('terraco', (W + 1.0, D + 3.0, z0), (0, -1.0, z0 / 2), br_e, r=0.1, seg=1, g=g)
    R('corpo', (W, D, H1 + H2), (0, 0, z0 + (H1 + H2) / 2), br, r=0.12, g=g)
    zt = z0 + H1 + H2
    R('cinta', (W + 0.3, D + 0.3, 0.3), (0, 0, z0 + H1), br_e, r=0.07, seg=1, g=g)
    R('cornija', (W + 0.7, D + 0.7, 0.45), (0, 0, zt + 0.1), br_e, r=0.1, seg=1, g=g)
    R('atico', (W - 0.2, D - 0.2, 0.9), (0, 0, zt + 0.7), br, r=0.08, seg=1, g=g)
    R('atico_t', (W + 0.1, D + 0.1, 0.2), (0, 0, zt + 1.2), br_e, r=0.06, seg=1, g=g)
    f = faces4(g, W, D)
    fr = f['frente']
    bw = 4.2
    R('bay', (bw + 0.6, 1.2, H1 + H2), (0, -0.55, z0 + (H1 + H2) / 2), br, r=0.1, g=fr)
    fb = face('fb', (0, -1.15, 0), 0, g=fr)
    R('vid1', (bw - 0.6, 0.06, H1 - 0.6), (0, -0.02, z0 + (H1 - 0.6) / 2 + 0.1), vidro, r=0.03, seg=1, g=fb)
    R('vid2', (bw - 0.6, 0.06, H2 - 0.7), (0, -0.02, z0 + H1 + (H2 - 0.7) / 2 + 0.3), vidro, r=0.03, seg=1, g=fb)
    for x in (-1.0, 0, 1.0):
        R('mont', (0.08, 0.05, H1 + H2 - 0.6), (x, -0.06, z0 + (H1 + H2) / 2), bronze, r=0.02, seg=1, g=fb, det=True)
    R('sacada', (bw + 1.0, 0.9, 0.18), (0, -0.4, z0 + H1 + 0.05), br_e, r=0.05, seg=1, g=fb)
    grade(fb, 'sac_g', (-bw / 2 - 0.4, -0.8), (bw / 2 + 0.4, -0.8), z0 + H1 + 0.1, 0.85, br, passo=0.2, larg=0.14, bal=0.09)
    for s in (-1, 1):
        for x in (s * 3.4, s * 5.3):
            janela(fr, 'jf', x, z0 + 0.6, 0.95, 2.1, br_e, vidro, nx=2, ny=3, mol=0.16, peit=br_e)
            janela(fr, 'jf2', x, z0 + H1 + 0.5, 0.95, 1.9, br_e, vidro, nx=2, ny=3, mol=0.16, peit=br_e)
            R('frontao_j', (1.5, 0.2, 0.2), (x, -0.2, z0 + H1 + 2.75), br_e, r=0.06, seg=1, g=fr, det=True)
    for k in ('esquerda', 'direita', 'tras'):
        L = W if k == 'tras' else D
        xs = (-L / 3, 0, L / 3) if k == 'tras' else (-L / 4, L / 4)
        for x in xs:
            janela(f[k], 'jl' + k, x, z0 + 0.6, 0.95, 2.0, br_e, vidro, nx=2, ny=3, mol=0.16)
            janela(f[k], 'jl2' + k, x, z0 + H1 + 0.5, 0.95, 1.8, br_e, vidro, nx=2, ny=3, mol=0.16)
    yt = -D / 2 - 2.5
    grade(g, 'ter_g1', (-W / 2 - 0.4, yt), (-2.6, yt), z0, 0.9, br, passo=0.24, larg=0.16, bal=0.1)
    grade(g, 'ter_g2', (2.6, yt), (W / 2 + 0.4, yt), z0, 0.9, br, passo=0.24, larg=0.16, bal=0.1)
    n = 7
    for k in range(n):
        h = z0 * (n - k) / n
        R('degrau', (4.6 - k * 0.0, 0.42, h), (0, yt - 0.2 - k * 0.4, h / 2), marmore, r=0.04, seg=1, g=g)
    for s in (-1, 1):
        aba(g, 'corrimao' + str(s), s * 2.45, yt + 0.1, z0 + 0.95, yt - n * 0.4, 0.95, 0.22, 0.14, br)
        R('pilar_e', (0.5, 0.5, 1.2), (s * 2.45, yt - n * 0.4 - 0.1, 0.6), br, r=0.08, seg=1, g=g)
        ESF('vaso_p', 0.3, (s * 2.45, yt - n * 0.4 - 0.1, 1.45), vaso, g=g, seg=8, aneis=5, esc=(1, 1, 0.8))
        ESF('vaso_f', 0.35, (s * 2.45, yt - n * 0.4 - 0.1, 1.75), m['folha'], g=g, seg=8, aneis=5)
    RC('palm_tr', 0.2, 6.0, (4.6, yt - 1.4, 3.0), m['tronco'], verts=8, r2=0.14, g=g, bev=0.05)
    for i in range(7):
        a = i * 2 * PI / 7
        R('palm_f', (2.2, 0.5, 0.1), (4.6 + math.cos(a) * 1.0, yt - 1.4 + math.sin(a) * 1.0, 5.8), m['folha_e'], r=0.04, seg=1, rot=(0, 0.35, a), g=g)
    for x in (-5.5, -3.5, 3.6, 5.6):
        arbusto(g, 'arb', (x, yt - 0.7, 0.45), 0.6, m['folha_e'], None, esc=(1.4, 0.9, 0.8))
    return root


def mansao_moderna():
    root = begin_item('mansao_moderna', CTX['bcol'])
    m = mats_base('mm')
    cinza = suave('mm_cinza', '#C9C6C2', 0.05, 3.0, 0.8)
    cinza_e = suave('mm_cinza_e', '#9E9A95', 0.05, 2.0, 0.8)
    preto = plain('mm_preto', '#2E3135', 0.4)
    vidro = plain('mm_vidro', '#6E8C97', 0.1)
    cortina = plain('mm_cort', '#F1EEE8', 0.8)
    agua = plain('mm_agua', '#3F9BC8', 0.05)
    borda = suave('mm_borda', '#E9E6E0', 0.04, 2.0, 0.6)
    pedra = suave('mm_pedra', '#B89B78', 0.1, 1.4, 0.9)
    deck = madeira('mm_deck', '#B98A5E', '#9C7048')
    g = group('corpo_g', (0, 2.5, 0), parent=root)
    A = (6.0, 7.5, 6.6, -2.6)
    B = (6.0, 7.0, 5.0, 3.1)
    for nome, (w, d, h, xc) in (('a', A), ('b', B)):
        R('bloco_' + nome, (w, d, h), (xc, 0, h / 2), cinza, r=0.1, g=g)
        R('topo_' + nome, (w + 0.15, d + 0.15, 0.2), (xc, 0, h), cinza_e, r=0.05, seg=1, g=g)
    fa = face('fa', (A[3], -A[1] / 2, 0), 0, g=g)
    R('jan_a_m', (2.4, 0.12, 2.8), (0, -0.04, 1.6), preto, r=0.03, seg=1, g=fa)
    R('jan_a_c', (2.2, 0.05, 2.6), (0, -0.11, 1.6), cortina, r=0.02, seg=1, g=fa)
    for x in (-0.55, 0, 0.55):
        R('jan_a_l', (0.05, 0.04, 2.6), (x, -0.14, 1.6), preto, r=0.01, seg=1, g=fa, det=True)
    janela(fa, 'ja2', 0, 4.3, 2.0, 1.4, preto, vidro, nx=3, ny=1, mol=0.08)
    fb = face('fb', (B[3], -B[1] / 2, 0), 0, g=g)
    R('jan_b_m', (2.4, 0.12, 2.1), (-0.6, -0.04, 1.25), preto, r=0.03, seg=1, g=fb)
    R('jan_b_c', (2.2, 0.05, 1.9), (-0.6, -0.11, 1.25), cortina, r=0.02, seg=1, g=fb)
    for x in (-1.15, -0.6, -0.05):
        R('jan_b_l', (0.05, 0.04, 1.9), (x, -0.14, 1.25), preto, r=0.01, seg=1, g=fb, det=True)
    R('jan_b_h', (2.2, 0.04, 0.05), (-0.6, -0.14, 1.0), preto, r=0.01, seg=1, g=fb, det=True)
    janela(fb, 'jb2', 0.4, 3.0, 3.0, 1.2, preto, vidro, nx=4, ny=1, mol=0.08)
    for nome, (w, d, h, xc) in (('a', A), ('b', B)):
        for s in (-1, 1):
            ff = face('l' + nome + str(s), (xc + s * w / 2, 0, 0), s * PI / 2, g=g)
            janela(ff, 'jl', 0, 1.2, 2.0, 1.4, preto, vidro, nx=2, ny=1, mol=0.08)
        ft = face('t' + nome, (xc, d / 2, 0), PI, g=g)
        janela(ft, 'jt', 0, 1.0, 3.0, 2.0, preto, vidro, nx=3, ny=1, mol=0.08)
    yp = -B[1] / 2 - 1.6
    for x in (B[3] - 2.7, B[3] - 2.4, B[3] + 2.4, B[3] + 2.7):
        R('perg_col', (0.18, 0.18, 4.0), (x, yp, 2.0), m['branco'], r=0.04, seg=1, g=g)
    R('perg_viga', (6.0, 0.25, 0.3), (B[3], yp, 3.9), m['branco'], r=0.05, seg=1, g=g)
    R('perg_teto', (6.4, 3.4, 0.14), (B[3], yp + 1.4, 3.7), m['branco'], r=0.04, seg=1, g=g)
    for i in range(14):
        R('perg_r', (0.08, 3.2, 0.1), (B[3] - 3.0 + i * 6.0 / 13, yp + 1.4, 3.62), preto, r=0.02, seg=1, g=g, det=True)
    R('sofa', (3.6, 0.9, 0.45), (B[3] - 0.2, -B[1] / 2 - 0.8, 0.22), cortina, r=0.15, seg=2, g=g)
    R('sofa_c', (3.6, 0.3, 0.7), (B[3] - 0.2, -B[1] / 2 - 0.3, 0.35), cortina, r=0.12, seg=2, g=g)
    R('deck', (14.0, 3.0, 0.12), (0.3, -A[1] / 2 - 1.5, 0.06), deck, r=0.04, seg=1, g=g)
    py = -A[1] / 2 - 5.2
    R('pisc_borda', (14.4, 4.8, 0.3), (0.3, py, 0.15), borda, r=0.08, seg=1, g=g)
    R('agua', (13.6, 4.0, 0.06), (0.3, py, 0.3), agua, r=0.03, seg=1, g=g)
    R('muro_pedra', (0.6, 7.0, 2.4), (8.0, py + 1.6, 1.2), pedra, r=0.08, seg=1, g=g)
    for k in range(2):
        R('cascata', (0.12, 0.8, 1.2), (7.6, py + 0.5 + k * 1.6, 0.9), agua, r=0.04, seg=1, g=g)
    arvore(g, 'arv', (-7.2, -A[1] / 2 - 1.0, 0), m['tronco'], m['folha'], h=3.0, r=1.0)
    for x in (-4.5, -1.2, 5.6):
        arbusto(g, 'arb', (x, -A[1] / 2 - 0.4, 0.35), 0.4, m['folha_e'], None)
    return root


def motel_kitnets():
    root = begin_item('motel_kitnets', CTX['bcol'])
    m = mats_base('mo')
    parede = suave('mo_parede', '#FBF3E4', 0.04, 3.0, 0.8)
    faixa = suave('mo_faixa', '#7A3E2E', 0.05, 2.0, 0.6)
    verm = suave('mo_verm', '#D9473A', 0.05, 2.0, 0.5)
    conc = suave('mo_conc', '#D8D2C8', 0.05, 2.0, 0.9)
    pedra = suave('mo_pedra', '#B88A68', 0.12, 1.3, 0.95)
    metal = plain('mo_metal', '#3E4A57', 0.4)
    ar = suave('mo_ar', '#C9CDD1', 0.04, 2.0, 0.5)
    placa = plain('mo_placa', '#F2D16B', 0.6)
    asf = suave('mo_asf', '#8E8C88', 0.05, 2.0, 0.95)
    N, U, D, H = 5, 3.2, 6.0, 2.9
    W = N * U * 2 + 2.6
    g = group('corpo_g', (0, 1.0, 0), parent=root)
    R('corpo', (W, D, 2 * H), (0, 0, H), parede, r=0.08, g=g)
    R('faixa1', (W + 0.1, 0.15, 0.25), (0, -D / 2 - 0.05, H - 0.1), faixa, r=0.05, seg=1, g=g)
    R('teto', (W + 0.6, D + 2.4, 0.4), (0, -1.0, 2 * H + 0.15), faixa, r=0.08, seg=1, g=g)
    WP = 1.9
    R('passarela', (W + 0.2, WP, 0.2), (0, -D / 2 - WP / 2, H), conc, r=0.05, seg=1, g=g)
    R('calcada', (W + 0.6, WP + 0.6, 0.15), (0, -D / 2 - WP / 2 - 0.2, 0.075), conc, r=0.04, seg=1, g=g)
    ye = -D / 2 - WP + 0.12
    nposts = 6
    for i in range(nposts + 1):
        x = -W / 2 + 0.2 + i * (W - 0.4) / nposts
        R('poste', (0.12, 0.12, 2 * H), (x, ye, H), metal, r=0.03, seg=1, g=g)
    xs_pedra = (-1.3, 1.3)
    R('pedra_c', (2.6, D + 0.2, 2 * H + 0.4), (0, 0.1, H + 0.2), pedra, r=0.1, seg=1, g=g)
    fpz = face('fpz', (0, -D / 2 - 0.1, 0), 0, g=g)
    import random
    rnd = random.Random(3)
    for i in range(36):
        R('pedrinha', (0.4 + rnd.random() * 0.3, 0.04, 0.25 + rnd.random() * 0.15), (-1.0 + rnd.random() * 2.0, -0.02, 0.3 + rnd.random() * (2 * H - 0.5)), m['pedra'] if i % 2 else faixa, r=0.06, seg=1, g=fpz, det=True)
    for s in (-1, 1):
        grade(g, 'gr' + str(s), (s * 1.4, ye), (s * (W / 2 - 0.1), ye), H + 0.1, 0.95, metal, passo=0.16, larg=0.06, bal=0.03)
    for s in (-1, 1):
        x = s * 2.0
        sg = aba(g, 'escada' + str(s), x, ye - 0.05 - 0.0, H + 0.1, ye - 3.6, 0.1, 1.1, 0.22, conc)
        for k in range(12):
            t = (k + 0.5) / 12
            R('deg', (1.0, 0.3, 0.08), (x, ye - 0.1 - t * 3.4, H * (1 - t) + 0.18), conc, r=0.02, seg=1, g=g, det=True)
        for dx in (-0.55, 0.55):
            aba(g, 'esc_c' + str(s), x + dx, ye - 0.05, H + 1.05, ye - 3.6, 0.95, 0.06, 0.06, metal)
    portas = []
    fr = face('fr', (0, -D / 2, 0), 0, g=g)
    num = 0
    for andar in range(2):
        z = andar * H + (0.2 if andar == 0 else 0.1)
        for s in (-1, 1):
            for i in range(N):
                xc = s * (1.3 + U / 2 + i * U)
                xd = xc - 0.75
                xw = xc + 0.65
                num += 1
                R('porta_m', (1.05, 0.1, 2.2), (xd, -0.03, z + 1.1), faixa, r=0.04, seg=1, g=fr, det=True)
                R('porta', (0.9, 0.06, 2.1), (xd, -0.1, z + 1.05), verm, r=0.04, seg=1, g=fr)
                ESF('mac', 0.06, (xd + 0.3, -0.15, z + 1.0), metal, g=fr, det=True, seg=6, aneis=4)
                R('numero', (0.24, 0.03, 0.16), (xd, -0.14, z + 1.75), placa, r=0.03, seg=1, g=fr, det=True)
                janela(fr, 'j', xw, z + 0.95, 1.2, 1.0, parede, m['vidro'], nx=2, ny=1, mol=0.1)
                R('ar_cond', (0.7, 0.4, 0.4), (xw, -0.22, z + 0.55), ar, r=0.06, seg=1, g=fr)
                portas.append({'kitnet': num, 'andar': andar + 1, 'x': round(xd, 2), 'z': round(z, 2)})
    RC('placa_poste', 0.12, 4.2, (W / 2 + 1.2, -D / 2 - WP - 2.4, 2.1), metal, verts=8, g=g, bev=0.03)
    R('placa', (2.6, 0.3, 1.3), (W / 2 + 1.2, -D / 2 - WP - 2.4, 4.6), placa, r=0.15, seg=2, g=g)
    R('placa_borda', (2.8, 0.2, 1.5), (W / 2 + 1.2, -D / 2 - WP - 2.35, 4.6), verm, r=0.18, seg=2, g=g)
    ESF('estrela', 0.3, (W / 2 + 1.2, -D / 2 - WP - 2.4, 5.55), verm, g=g, seg=8, aneis=5)
    R('estac', (W + 2.0, 6.0, 0.05), (0, -D / 2 - WP - 3.4, 0.025), asf, r=0.02, seg=1, g=g)
    for i in range(9):
        R('vaga', (0.12, 4.0, 0.02), (-W / 2 + 2.0 + i * (W - 4.0) / 8, -D / 2 - WP - 3.0, 0.055), m['branco'], r=0.01, seg=1, g=g, det=True)
    for x in (-W / 2 + 0.6, W / 2 - 0.6):
        arbusto(g, 'arb', (x, -D / 2 - WP - 0.6, 0.3), 0.4, m['folha'], (m['flor2'],), seed=int(x))
    out = os.environ.get('PORTAS_JSON')
    if out:
        json.dump({'origem_antes_de_centrar': 'corpo deslocado +1.0 em y', 'frente_y': -D / 2 + 1.0, 'portas': portas}, open(out, 'w'), indent=1)
    return root


ITENS = [('mansao_colonial', mansao_colonial, 5000, 1024), ('mansao_branca', mansao_branca, 5000, 1024),
         ('mansao_moderna', mansao_moderna, 5000, 1024), ('motel_kitnets', motel_kitnets, 5000, 1024)]
