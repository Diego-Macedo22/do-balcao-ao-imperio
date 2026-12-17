import math
from lib import begin_item, CTX, plain, group
from cfofo import *


def japonesa():
    root = begin_item('casa_japonesa', CTX['bcol'])
    madeira_e = suave('jp_madeira_e', '#7A4E34', 0.08, 2.2)
    madeira_m = suave('jp_madeira', '#A06C46', 0.08, 2.2)
    reboco = suave('jp_reboco', '#FFF6E8', 0.04, 2.8, 0.85)
    papel = plain('jp_papel', '#F6EBD4', 0.7)
    telha = suave('jp_telha', '#5F7186', 0.07, 2.0)
    telha_e = suave('jp_telha_e', '#4C5C6F', 0.06, 2.0)
    pedra = suave('jp_pedra', '#B3AEA4', 0.1, 1.6, 0.9)
    vermelho = plain('jp_vermelho', '#E4572E', 0.55)
    noren = suave('jp_noren', '#3E6FA8', 0.05, 2.0, 0.7)
    creme = plain('jp_creme', '#FFF3E2', 0.6)
    folha = suave('jp_folha', '#6FAE5E', 0.08, 2.5)
    folha2 = suave('jp_folha2', '#5C9A55', 0.08, 2.5)
    flor = plain('jp_flor', '#F2A1B5', 0.6)
    W, D = 8.0, 6.2
    z0, H1, H2 = 0.4, 2.8, 2.3
    R('base', (W + 0.3, D + 0.3, z0), (0, 0, z0 / 2), pedra, r=0.12, g=root)
    R('terreo', (W, D, H1), (0, 0, z0 + H1 / 2), madeira_m, r=0.1, g=root)
    z1 = z0 + H1
    R('andar', (W - 0.2, D - 0.4, H2), (0, 0.1, z1 + H2 / 2), reboco, r=0.1, g=root)
    zt = z1 + H2
    for x in (-W / 2 + 0.12, -1.3, 1.3, W / 2 - 0.12):
        R('pilar', (0.22, 0.22, H1), (x, -D / 2 - 0.04, z0 + H1 / 2), madeira_e, r=0.05, seg=1, g=root)
    for x in (-(W - 0.2) / 2 + 0.08, -1.3, 1.3, (W - 0.2) / 2 - 0.08):
        R('pilar2', (0.18, 0.08, H2), (x, -D / 2 + 0.29, z1 + H2 / 2), madeira_e, r=0.03, seg=1, g=root, det=True)
    R('viga2', (W - 0.1, 0.1, 0.18), (0, -D / 2 + 0.28, zt - 0.12), madeira_e, r=0.03, seg=1, g=root, det=True)
    ang = 0.42
    Lh = 1.3
    R('hisashi', (W + 0.8, Lh, 0.18), (0, -D / 2 - Lh / 2 * math.cos(ang) + 0.2, z1 + 0.12 - Lh / 2 * math.sin(ang) + 0.25), telha, r=0.07, rot=(ang, 0, 0), g=root)
    for k in range(1, 5):
        t = -Lh / 2 + k * Lh / 5
        R('hisashi_f', (W + 0.7, 0.1, 0.05), (0, -D / 2 - Lh / 2 * math.cos(ang) + 0.2 + t * math.cos(ang), z1 + 0.12 - Lh / 2 * math.sin(ang) + 0.25 + t * math.sin(ang) + 0.1), telha_e, r=0.02, seg=1, rot=(ang, 0, 0), g=root, det=True)
    sub = 2.1
    rg = group('telhado_g', (0, 0.1, 0), (0, 0, PI / 2), parent=root)
    telhado(rg, 'telhado', (D - 0.4) / 2, W - 0.2, sub, 0.24, 0.9, telha, zt + 0.02, r=0.1, cume=telha_e, rc=0.24, lado_beiral=0.5)
    canais(rg, 'canal', (D - 0.4) / 2, W - 0.2, sub, 0.24, 0.9, telha_e, zt + 0.02, passo=0.32, lado_beiral=0.5)
    oitao(rg, 'oitao_a', (D - 0.4) / 2, sub, -(W - 0.2) / 2, zt, reboco, t=0.3)
    oitao_tras(rg, 'oitao_b', (D - 0.4) / 2, sub, (W - 0.2) / 2, zt, reboco, t=0.3)
    for s in (-1, 1):
        ESF('onigawara', 0.32, (s * (W / 2 + 0.35), 0.1, zt + sub + 0.25), telha_e, g=root, seg=8, aneis=5, esc=(0.6, 1.0, 1.0))
    fr = face('frente', (0, -D / 2, 0), 0, g=root)
    for x0, x1 in ((-W / 2 + 0.3, -1.45), (1.45, W / 2 - 0.3)):
        R('koshi_fundo', (x1 - x0, 0.06, 1.9), ((x0 + x1) / 2, -0.02, z0 + 0.4 + 0.95), papel, r=0.02, seg=1, g=fr, det=True)
        ripas(fr, 'koshi', x0, x1, z0 + 0.4, z0 + 2.3, madeira_e, passo=0.13, larg=0.05, prof=0.05, y=-0.04)
        R('koshi_v', (x1 - x0 + 0.1, 0.1, 0.1), ((x0 + x1) / 2, -0.06, z0 + 2.35), madeira_e, r=0.03, seg=1, g=fr, det=True)
        R('koshi_b', (x1 - x0 + 0.1, 0.1, 0.1), ((x0 + x1) / 2, -0.06, z0 + 0.35), madeira_e, r=0.03, seg=1, g=fr, det=True)
    R('entrada', (2.3, 0.08, 2.2), (0, -0.01, z0 + 1.1), madeira_e, r=0.03, seg=1, g=fr, det=True)
    R('noren_v', (2.4, 0.08, 0.08), (0, -0.25, z0 + 2.25), madeira_e, r=0.03, seg=1, g=fr)
    for i in range(3):
        R('noren', (0.74, 0.04, 0.95), (-0.79 + i * 0.79, -0.27, z0 + 1.75), noren, r=0.03, seg=1, g=fr)
    R('noren_marca', (0.3, 0.02, 0.3), (0, -0.3, z0 + 1.75), creme, r=0.12, seg=1, g=fr, det=True)
    fr2 = face('frente2', (0, -D / 2 + 0.3, 0), 0, g=root)
    for x in (-2.4, 0.0, 2.4):
        janela(fr2, 'j2', x, z1 + 0.6, 1.5, 1.1, madeira_e, papel, nx=4, ny=2, mol=0.1, prof=0.1)
    for nome, sx in (('esq', -1), ('dir', 1)):
        f = face(nome, (sx * W / 2, 0, 0), sx * PI / 2, g=root)
        for x in (-1.5, 1.5):
            janela(f, 'jl_' + nome, x, z0 + 0.9, 1.1, 1.2, madeira_e, papel, nx=3, ny=2, mol=0.1, prof=0.1)
        f2 = face(nome + '2', (sx * (W - 0.2) / 2, 0.1, 0), sx * PI / 2, g=root)
        janela(f2, 'jl2_' + nome, 0, z1 + 0.6, 1.3, 1.0, madeira_e, papel, nx=3, ny=2, mol=0.1, prof=0.1)
    tr = face('tras', (0, D / 2, 0), PI, g=root)
    for x in (-2.0, 2.0):
        janela(tr, 'jt', x, z0 + 0.9, 1.4, 1.2, madeira_e, papel, nx=4, ny=2, mol=0.1, prof=0.1)
    tr2 = face('tras2', (0, (D - 0.4) / 2 + 0.1, 0), PI, g=root)
    janela(tr2, 'jt2', 0, z1 + 0.6, 2.0, 1.0, madeira_e, papel, nx=5, ny=2, mol=0.1, prof=0.1)
    RC('lanterna', 0.26, 0.5, (1.75, -D / 2 - 0.45, z0 + 2.0), vermelho, verts=10, g=root, bev=0.12)
    RC('lanterna_t', 0.16, 0.08, (1.75, -D / 2 - 0.45, z0 + 2.29), madeira_e, verts=8, g=root, det=True, bev=0.02)
    RC('lanterna_b', 0.16, 0.08, (1.75, -D / 2 - 0.45, z0 + 1.71), madeira_e, verts=8, g=root, det=True, bev=0.02)
    R('degrau', (2.6, 0.7, z0), (0, -D / 2 - 0.35, z0 / 2), pedra, r=0.08, g=root)
    arbusto(root, 'arb', (-W / 2 + 0.3, -D / 2 - 0.55, 0.35), 0.5, folha, (flor,), seed=3)
    arbusto(root, 'arb2', (W / 2 + 0.25, -D / 2 + 0.4, 0.35), 0.5, folha2, None)
    RC('vaso', 0.22, 0.35, (-1.6, -D / 2 - 0.45, 0.18), madeira_e, verts=10, g=root, bev=0.05)
    arbusto(root, 'vaso_pl', (-1.6, -D / 2 - 0.45, 0.5), 0.28, folha2, None)
    return root


ITENS = [('casa_japonesa', japonesa, 5000, 1024)]
