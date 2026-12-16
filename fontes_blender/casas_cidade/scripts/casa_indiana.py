import math
from lib import begin_item, CTX, plain
from cfofo import *


def indiana():
    root = begin_item('casa_indiana', CTX['bcol'])
    creme = suave('in_creme', '#F3E2C7', 0.06, 2.4, 0.85)
    branco = suave('in_branco', '#FFF6E8', 0.04, 3.0, 0.6)
    telha = suave('in_telha', '#E0743F', 0.09, 2.2)
    telha_e = suave('in_telha_e', '#C25E31', 0.07, 2.2)
    azul = suave('in_azul', '#3F8F95', 0.06, 2.2, 0.55)
    madeira_m = suave('in_madeira', '#8A5A3B', 0.09, 2.0)
    pedra = suave('in_pedra', '#C9B79C', 0.08, 1.6, 0.9)
    vidro = plain('in_vidro', '#3E5560', 0.2)
    ouro = plain('in_ouro', '#E9B949', 0.4)
    laranja = plain('in_laranja', '#F29E2E', 0.6)
    amarelo = plain('in_amarelo', '#FFD166', 0.6)
    folha = suave('in_folha', '#6FAE5E', 0.08, 2.5)
    terracota = suave('in_terracota', '#C8653F', 0.06, 2.0)
    W, D = 7.4, 6.2
    z0, H1, H2 = 0.6, 3.0, 2.5
    R('base', (W + 1.0, D + 2.0, z0), (0, -0.5, z0 / 2), pedra, r=0.14, g=root)
    R('terreo', (W, D, H1), (0, 0, z0 + H1 / 2), creme, r=0.12, g=root)
    W2, D2 = W - 1.0, D - 1.0
    R('andar', (W2, D2, H2 + 0.6), (0, 0.2, z0 + H1 + (H2 + 0.6) / 2 - 0.3), creme, r=0.12, g=root)
    zs = z0 + H1
    quatro_aguas(root, 'saia', W + 1.4, D + 2.6, W2 + 0.1, D2 + 0.1, 0.9, zs, telha, r=0.1)
    faixas_quatro(root, 'saia_f', W + 1.4, D + 2.6, W2 + 0.1, D2 + 0.1, 0.9, zs, telha_e, n=2)
    R('saia_borda', (W + 1.5, D + 2.7, 0.14), (0, 0, zs + 0.02), telha_e, r=0.06, seg=1, g=root)
    zt = z0 + H1 + H2
    quatro_aguas(root, 'telhado', W2 + 1.5, D2 + 1.5, W2 - D2 + 0.3, 0, 1.7, zt, telha, r=0.12)
    R('telhado_borda', (W2 + 1.6, D2 + 1.6, 0.14), (0, 0.2, zt + 0.02), telha_e, r=0.06, seg=1, g=root)
    faixas_quatro(root, 'tel_f', W2 + 1.5, D2 + 1.5, W2 - D2 + 0.3, 0, 1.7, zt, telha_e, n=4)
    arestas_quatro(root, 'aresta', W2 + 1.5, D2 + 1.5, W2 - D2 + 0.3, 1.7, zt + 0.05, telha_e)
    for s in (-1, 1):
        for k in range(2):
            x = s * (1.2 + k * 1.6)
            RC('coluna', 0.2, H1, (x, -D / 2 - 0.95, z0 + H1 / 2), branco, verts=10, g=root, bev=0.06)
            R('cap', (0.55, 0.55, 0.2), (x, -D / 2 - 0.95, z0 + H1 - 0.1), branco, r=0.07, seg=1, g=root)
    yb = -D2 / 2 + 0.2
    R('varanda', (W2 + 0.4, 1.4, 0.2), (0, yb - 0.6, zs + 0.95), madeira_m, r=0.07, seg=1, g=root)
    R('corrimao', (W2 + 0.4, 0.14, 0.12), (0, yb - 1.25, zs + 1.95), madeira_m, r=0.05, seg=1, g=root)
    for s in (-1, 1):
        R('corrimao_l', (0.14, 1.3, 0.12), (s * (W2 / 2 + 0.13), yb - 0.6, zs + 1.95), madeira_m, r=0.05, seg=1, g=root)
        R('poste', (0.16, 0.16, 1.0), (s * (W2 / 2 + 0.13), yb - 1.25, zs + 1.5), madeira_m, r=0.05, seg=1, g=root)
    n = 18
    for i in range(n):
        x = -W2 / 2 + (i + 0.5) * W2 / n
        RC('balaustre', 0.06, 0.85, (x, yb - 1.25, zs + 1.47), madeira_m, verts=6, g=root, det=True, bev=0.02)
    fg = face('frente_g', (0, -D2 / 2 - 0.3 + 0.2, 0), 0, g=root)
    oitao(fg, 'frontao', 1.3, 0.9, -0.05, zt + 0.05, branco, t=0.4, base=0.05)
    telhado(group('frontao_r', (0, -0.15, 0), (0, 0, 0), parent=fg), 'frontao_tel', 1.3, 0.7, 0.9, 0.16, 0.25, telha, zt + 0.05, r=0.06, cume=telha_e, rc=0.09)
    ESF('frontao_o', 0.12, (0, -0.4, zt + 0.95), ouro, g=fg, det=True)
    fr = face('frente', (0, -D / 2, 0), 0, g=root)
    porta(fr, 'porta', 0, 1.4, 2.45, branco, azul, ouro, arco=True, tabuas=2, z0=z0)
    for i in range(9):
        t = i / 8
        x = -0.85 + 1.7 * t
        z = z0 + 2.75 - 0.25 * math.sin(t * PI)
        ESF('toran', 0.075, (x, -0.24, z), laranja if i % 2 else amarelo, g=fr, det=True, seg=6, aneis=4)
    for s in (-1, 1):
        janela(fr, 'j1', s * 2.3, z0 + 0.9, 1.0, 1.4, branco, vidro, arco=True, nx=2, ny=2, mol=0.14, venez=azul)
        RC('vaso', 0.36, 0.5, (s * 1.95, -2.1, z0 + 0.25), terracota, verts=12, r2=0.27, g=fr, bev=0.06)
        arbusto(fr, 'tulsi', (s * 1.95, -2.1, z0 + 0.75), 0.4, folha, (laranja, amarelo), seed=s + 3)
    R('degrau', (2.4, 0.8, 0.3), (0, -2.1, 0.15), pedra, r=0.08, g=fr)
    f2 = face('frente2', (0, -D2 / 2 + 0.2, 0), 0, g=root)
    for x in (-1.7, 0, 1.7):
        janela(f2, 'j2', x, zs + 1.25, 0.8, 1.15, branco, vidro, arco=True, nx=2, ny=1, mol=0.13, venez=azul)
    for nome, sx in (('esq', -1), ('dir', 1)):
        f = face(nome, (sx * W / 2, 0, 0), sx * PI / 2, g=root)
        for y in (-1.5, 1.5):
            janela(f, 'jl_' + nome, y, z0 + 0.9, 0.9, 1.3, branco, vidro, arco=True, nx=2, ny=2, mol=0.13, venez=azul)
        f2l = face(nome + '2', (sx * W2 / 2, 0.2, 0), sx * PI / 2, g=root)
        janela(f2l, 'jl2_' + nome, 0, zs + 1.25, 0.8, 1.1, branco, vidro, nx=2, ny=2, mol=0.13)
    tr = face('tras', (0, D / 2, 0), PI, g=root)
    for x in (-1.8, 1.8):
        janela(tr, 'jt', x, z0 + 0.9, 0.9, 1.3, branco, vidro, nx=2, ny=2, mol=0.13)
    return root


ITENS = [('casa_indiana', indiana, 5000, 1024)]
