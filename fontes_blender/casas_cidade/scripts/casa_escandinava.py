import math
from lib import begin_item, CTX, plain
from cfofo import *


def escandinava():
    root = begin_item('casa_escandinava', CTX['bcol'])
    falu = suave('es_falu', '#C2463C', 0.08, 2.4)
    falu_r = suave('es_falu_r', '#A8392F', 0.06, 2.4)
    branco = suave('es_branco', '#FFF6E8', 0.04, 3.0, 0.6)
    pedra = suave('es_pedra', '#9C9A93', 0.12, 1.6, 0.9)
    telha = suave('es_telha', '#BC6B4A', 0.08, 2.0)
    telha_e = suave('es_telha_e', '#9E5236', 0.06, 2.0)
    amarelo = suave('es_amarelo', '#F2C14E', 0.06, 2.0, 0.55)
    tijolo = suave('es_tijolo', '#B5523F', 0.1, 2.0)
    vidro = plain('es_vidro', '#3E5560', 0.2)
    ferro = plain('es_ferro', '#4A3428', 0.5)
    folha = suave('es_folha', '#7DB46A', 0.08, 2.5)
    flor1 = plain('es_flor1', '#F2A1B5', 0.6)
    flor2 = plain('es_flor2', '#FFFFFF', 0.6)
    madeira_m = suave('es_madeira', '#B98A5E', 0.08, 2.0)
    W, D, H = 7.4, 5.6, 3.3
    z0 = 0.55
    R('base', (W + 0.3, D + 0.3, z0), (0, 0, z0 / 2), pedra, r=0.14, g=root)
    for i in range(14):
        x = -W / 2 + 0.3 + i * (W - 0.6) / 13
        ESF('pedras_f', 0.17, (x, -D / 2 - 0.13, 0.3 + 0.08 * (i % 2)), pedra, g=root, det=True, esc=(1.2, 0.35, 0.8))
    R('corpo', (W, D, H), (0, 0, z0 + H / 2), falu, r=0.12, g=root)
    for sx in (-1, 1):
        for sy in (-1, 1):
            R('canto', (0.26, 0.26, H + 0.05), (sx * (W / 2 - 0.08), sy * (D / 2 - 0.08), z0 + H / 2), branco, r=0.07, seg=1, g=root)
    zt = z0 + H
    sub = 2.3
    rg = group('telhado_g', (0, 0, 0), (0, 0, PI / 2), parent=root)
    telhado(rg, 'telhado', D / 2, W, sub, 0.24, 0.5, telha, zt + 0.05, r=0.1, cume=telha_e, lado_beiral=0.35)
    fileiras(rg, 'telha_f', D / 2, W, sub, 0.24, 0.5, telha_e, zt + 0.05, passo=0.3, alt=0.05, lado_beiral=0.35)
    oitao(rg, 'oitao_a', D / 2, sub, -W / 2, zt, falu, t=0.3)
    oitao_tras(rg, 'oitao_b', D / 2, sub, W / 2, zt, falu, t=0.3)
    chamine(root, 'chamine', 1.6, 0.6, zt + 0.6, 3.0, 0.62, tijolo, branco)
    fr = face('frente', (0, -D / 2, 0), 0, g=root)
    ripas(fr, 'ripa', -W / 2 + 0.2, W / 2 - 0.2, z0 + 0.05, zt - 0.05, falu_r, passo=0.34)
    R('beiral_f', (W + 0.1, 0.12, 0.22), (0, -0.06, zt - 0.08), branco, r=0.05, seg=1, g=fr)
    porta(fr, 'porta', 0.4, 1.05, 2.2, branco, amarelo, ferro, arco=False, tabuas=4, z0=z0)
    R('degrau', (1.8, 0.9, 0.3), (0.4, -0.45, z0 - 0.15), madeira_m, r=0.07, g=fr)
    R('degrau2', (1.5, 0.6, 0.2), (0.4, -0.75, 0.1), pedra, r=0.06, g=fr)
    janela(fr, 'jf', -2.1, z0 + 1.0, 1.0, 1.25, branco, vidro, nx=2, ny=3, mol=0.16, peit=branco)
    janela(fr, 'jf2', 2.45, z0 + 1.0, 0.9, 1.25, branco, vidro, nx=2, ny=3, mol=0.16, peit=branco)
    RC('lamp', 0.12, 0.26, (-0.55, -0.25, z0 + 2.0), amarelo, verts=8, g=fr, det=True, bev=0.03)
    for nome, sx in (('esq', -1), ('dir', 1)):
        f = face(nome, (sx * W / 2, 0, 0), sx * PI / 2, g=root)
        ripas(f, 'ripa_' + nome, -D / 2 + 0.2, D / 2 - 0.2, z0 + 0.05, zt - 0.05, falu_r, passo=0.34)
        fg = face(nome + '_g', (sx * (W / 2 + 0.03), 0, 0), sx * PI / 2, g=root)
        janela(fg, 'jg_' + nome, 0, zt + 0.35, 0.75, 0.9, branco, vidro, nx=2, ny=2, mol=0.13)
        janela(f, 'jl_' + nome, 0, z0 + 1.0, 0.9, 1.2, branco, vidro, nx=2, ny=3, mol=0.14)
    tr = face('tras', (0, D / 2, 0), PI, g=root)
    ripas(tr, 'ripa_t', -W / 2 + 0.2, W / 2 - 0.2, z0 + 0.05, zt - 0.05, falu_r, passo=0.34)
    for x in (-1.8, 1.8):
        janela(tr, 'jt', x, z0 + 1.0, 0.9, 1.2, branco, vidro, nx=2, ny=3, mol=0.14)
    floreira(fr, 'flf', -2.1, z0 + 0.72, 1.4, branco, folha, (flor1, flor2), seed=4)
    arbusto(root, 'arb', (-W / 2 - 0.2, -D / 2 - 0.35, 0.4), 0.55, folha, (flor1, flor2), seed=3)
    arbusto(root, 'arb2', (W / 2 + 0.1, -D / 2 - 0.4, 0.35), 0.5, folha, None)
    return root


ITENS = [('casa_escandinava', escandinava, 5000, 1024)]
