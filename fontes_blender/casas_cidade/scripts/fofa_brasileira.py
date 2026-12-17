import math, random
from lib import begin_item, CTX, plain, group
from cfofo import *


def brasileira():
    root = begin_item('casa_brasileira', CTX['bcol'])
    branco = suave('br_branco', '#FFF6E8', 0.05, 2.6, 0.85)
    creme = suave('br_creme', '#F3E2C7', 0.05, 2.4)
    verde = suave('br_verde', '#2F8C7A', 0.06, 2.2, 0.55)
    amarelo = suave('br_amarelo', '#F2C14E', 0.06, 2.0, 0.55)
    telha = suave('br_telha', '#C8653F', 0.09, 2.0)
    telha_e = suave('br_telha_e', '#A8512F', 0.07, 2.0)
    pedra = suave('br_pedra', '#B9AE9C', 0.12, 1.6, 0.9)
    vidro = plain('br_vidro', '#3E5560', 0.2)
    ferro = plain('br_ferro', '#4A3428', 0.5)
    folha = suave('br_folha', '#6FAE5E', 0.08, 2.5)
    folha2 = suave('br_folha2', '#5C9A55', 0.08, 2.5)
    flor1 = plain('br_flor1', '#E4572E', 0.6)
    flor2 = plain('br_flor2', '#F2A1B5', 0.6)
    terracota = suave('br_terracota', '#C8653F', 0.06, 2.0)
    W, D, H = 8.4, 6.2, 3.1
    z0 = 0.35
    R('base', (W + 0.25, D + 0.25, z0), (0, 0, z0 / 2), pedra, r=0.12, g=root)
    R('corpo', (W, D, H), (0, 0, z0 + H / 2), branco, r=0.12, g=root)
    R('barrado', (W + 0.06, D + 0.06, 0.5), (0, 0, z0 + 0.25), verde, r=0.1, seg=1, g=root)
    zt = z0 + H
    R('cimalha', (W + 0.5, D + 0.5, 0.3), (0, 0, zt - 0.05), branco, r=0.1, seg=2, g=root)
    for sx in (-1, 1):
        for sy in (-1, 1):
            R('cunhal', (0.3, 0.3, H - 0.3), (sx * (W / 2 - 0.08), sy * (D / 2 - 0.08), z0 + 0.5 + (H - 0.8) / 2), creme, r=0.08, seg=1, g=root)
    hr = 1.9
    wb, db = W + 1.3, D + 1.3
    quatro_aguas(root, 'telhado', wb, db, W - D + 0.4, 0, hr, zt + 0.08, telha, r=0.12)
    faixas_quatro(root, 'tel_f', wb, db, W - D + 0.4, 0, hr, zt + 0.08, telha_e, n=4)
    arestas_quatro(root, 'aresta', wb, db, W - D + 0.4, hr, zt + 0.12, telha_e)
    R('beira', (wb + 0.06, db + 0.06, 0.14), (0, 0, zt + 0.08), telha_e, r=0.06, seg=1, g=root)
    for i in range(16):
        x = -wb / 2 + 0.35 + i * (wb - 0.7) / 15
        RC('bica', 0.075, 0.25, (x, -db / 2 - 0.05, zt + 0.03), telha, verts=8, rot=(PI / 2, 0, 0), g=root, det=True, bev=0.02)
    fr = face('frente', (0, -D / 2, 0), 0, g=root)
    porta(fr, 'porta', 0.6, 1.05, 2.25, verde, amarelo, ferro, arco=False, tabuas=3, z0=z0, mol=0.16)
    for x in (-2.9, -1.2, 2.5):
        janela(fr, 'jf', x, z0 + 0.95, 0.95, 1.45, verde, vidro, cruz=creme, nx=2, ny=3, mol=0.16, peit=verde)
    R('numero', (0.24, 0.04, 0.3), (1.6, -0.03, z0 + 1.9), creme, r=0.04, seg=1, g=fr)
    for nome, sx in (('esq', -1), ('dir', 1)):
        f = face(nome, (sx * W / 2, 0, 0), sx * PI / 2, g=root)
        for x in (-1.3, 1.3):
            janela(f, 'jl_' + nome, x, z0 + 0.95, 0.9, 1.4, verde, vidro, cruz=creme, nx=2, ny=3, mol=0.15)
    tr = face('tras', (0, D / 2, 0), PI, g=root)
    for x in (-2.2, 0.6):
        janela(tr, 'jt', x, z0 + 0.95, 0.9, 1.4, verde, vidro, cruz=creme, nx=2, ny=3, mol=0.15)
    porta(tr, 'porta_t', 2.6, 0.95, 2.1, verde, verde, ferro, arco=False, tabuas=3, z0=z0)
    R('degrau', (1.9, 0.7, z0), (0.6, -D / 2 - 0.35, z0 / 2), pedra, r=0.08, g=root)
    rnd = random.Random(7)
    for k in range(5):
        x = 0.6 + rnd.uniform(-0.25, 0.25)
        ESF('laje', 0.42, (x, -D / 2 - 1.1 - k * 0.75, 0.02), pedra, g=root, seg=8, aneis=4, esc=(1.0 + rnd.random() * 0.3, 0.8, 0.12), rot=(0, 0, rnd.random()))
    for x in (-3.0, -1.2):
        arbusto(root, 'arb', (x, -D / 2 - 0.45, 0.25), 0.38, folha, (flor1, flor2), seed=int(x * 10) % 7 + 1, esc=(1.3, 0.8, 0.8))
    RC('vaso', 0.26, 0.4, (2.0, -D / 2 - 0.4, 0.2), terracota, verts=12, r2=0.2, g=root, bev=0.05)
    arbusto(root, 'vaso_pl', (2.0, -D / 2 - 0.4, 0.55), 0.3, folha2, (flor1,), seed=4)
    arbusto(root, 'arb_l', (W / 2 + 0.2, -D / 2 + 0.6, 0.4), 0.55, folha2, None)
    return root


ITENS = [('casa_brasileira', brasileira, 5000, 1024)]
