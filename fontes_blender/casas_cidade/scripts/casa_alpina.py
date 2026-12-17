import math
from lib import begin_item, CTX, plain
from cfofo import *


def alpina():
    root = begin_item('casa_alpina', CTX['bcol'])
    tijolo = suave('al_tijolo', '#B0694E', 0.1, 2.4)
    madeira_m = suave('al_madeira', '#8E5A3C', 0.1, 2.2)
    madeira_e = suave('al_madeira_e', '#6E4430', 0.08, 2.2)
    branco = suave('al_branco', '#FFF6E8', 0.04, 3.0, 0.6)
    menta = suave('al_menta', '#8FD3B0', 0.06, 2.4, 0.55)
    telha = suave('al_telha', '#7B5446', 0.08, 2.0)
    telha_e = suave('al_telha_e', '#654238', 0.06, 2.0)
    pedra = suave('al_pedra', '#A7A39A', 0.12, 1.6, 0.9)
    vidro = plain('al_vidro', '#3E5560', 0.2)
    ferro = plain('al_ferro', '#4A3428', 0.5)
    folha = suave('al_folha', '#6FAE5E', 0.08, 2.5)
    flor1 = plain('al_flor1', '#E4572E', 0.6)
    flor2 = plain('al_flor2', '#F2A1B5', 0.6)
    flor3 = plain('al_flor3', '#D64541', 0.6)
    W, D = 7.0, 7.4
    z0 = 0.5
    H1, H2 = 2.9, 2.6
    R('base', (W + 0.3, D + 0.3, z0), (0, 0, z0 / 2), pedra, r=0.14, g=root)
    R('terreo', (W, D, H1), (0, 0, z0 + H1 / 2), tijolo, r=0.12, g=root)
    R('andar', (W + 0.16, D + 0.16, H2), (0, 0, z0 + H1 + H2 / 2), madeira_m, r=0.12, g=root)
    zt = z0 + H1 + H2
    R('faixa', (W + 0.3, D + 0.3, 0.2), (0, 0, z0 + H1), madeira_e, r=0.08, seg=1, g=root)
    sub = 2.1
    telhado(root, 'telhado', W / 2, D, sub, 0.3, 1.0, telha, zt, r=0.12, cume=telha_e, lado_beiral=0.85)
    fileiras(root, 'telha_f', W / 2, D, sub, 0.3, 1.0, telha_e, zt, passo=0.36, alt=0.06, lado_beiral=0.85)
    oitao(root, 'oitao_f', W / 2 + 0.08, sub, -D / 2 - 0.08, zt, madeira_m, t=0.3)
    oitao_tras(root, 'oitao_t', W / 2 + 0.08, sub, D / 2 + 0.08, zt, madeira_m, t=0.3)
    for s in (-1, 1):
        for k in range(5):
            y = -D / 2 + 0.6 + k * (D - 1.2) / 4
            R('console', (0.5, 0.18, 0.26), (s * (W / 2 + 0.3), y, zt - 0.65), madeira_e, r=0.06, seg=1, g=root)
    fr = face('frente', (0, -D / 2, 0), 0, g=root)
    ripas(fr, 'ripa', -W / 2, W / 2, z0 + H1 + 0.1, zt, madeira_e, passo=0.3, y=-0.08, vertical=False)
    fg = face('frente_g', (0, -D / 2 - 0.11, 0), 0, g=root)
    z = zt + 0.25
    while z < zt + sub - 0.35:
        lw = (W / 2 + 0.08) * (1 - (z - zt + 0.1) / sub) - 0.15
        R('ripa_g', (2 * lw, 0.03, 0.07), (0, -0.015, z), madeira_e, r=0.012, seg=1, g=fg, det=True)
        z += 0.3
    for k in range(-2, 3):
        RC('caibro', 0.09, 0.5, (k * 1.5, -0.35, zt - 0.45), madeira_e, verts=8, rot=(PI / 2, 0, 0), g=fg, det=True, bev=0.02)
    janela(fg, 'jg', 0, zt + 0.25, 0.85, 1.0, branco, vidro, nx=2, ny=2, mol=0.13, venez=menta)
    floreira(fg, 'flg', 0, zt + 0.02, 1.2, madeira_e, folha, (flor1, flor2, flor3), seed=9)
    f2 = face('frente_2', (0, -D / 2 - 0.08, 0), 0, g=root)
    for x in (-2.1, 0, 2.1):
        janela(f2, 'j2', x, z0 + H1 + 0.6, 0.85, 1.2, branco, vidro, nx=2, ny=2, mol=0.13, venez=menta)
        floreira(f2, 'fl2', x, z0 + H1 + 0.36, 1.2, madeira_e, folha, (flor1, flor2, flor3), seed=int(x * 10) + 20)
    janela(fr, 'j1', -2.0, z0 + 0.8, 0.9, 1.3, branco, vidro, nx=2, ny=2, mol=0.13, venez=menta, peit=branco)
    janela(fr, 'j1b', 2.1, z0 + 0.8, 0.9, 1.3, branco, vidro, nx=2, ny=2, mol=0.13, venez=menta, peit=branco)
    porta(fr, 'porta', 0, 1.15, 2.35, branco, madeira_e, ferro, arco=True, tabuas=4, degrau=pedra, z0=z0)
    ESF('lamp', 0.14, (0.95, -0.28, z0 + 2.2), plain('al_ouro', '#E9B949', 0.45), g=fr, det=True)
    for nome, sx in (('esq', -1), ('dir', 1)):
        f = face(nome, (sx * W / 2, 0, 0), sx * PI / 2, g=root)
        f2l = face(nome + '2', (sx * (W / 2 + 0.08), 0, 0), sx * PI / 2, g=root)
        ripas(f2l, 'ripa_' + nome, -D / 2, D / 2, z0 + H1 + 0.1, zt, madeira_e, passo=0.3, vertical=False)
        for y in (-1.8, 1.8):
            janela(f, 'jl_' + nome, y, z0 + 0.8, 0.85, 1.2, branco, vidro, nx=2, ny=2, mol=0.13)
            janela(f2l, 'jl2_' + nome, y, z0 + H1 + 0.6, 0.85, 1.1, branco, vidro, nx=2, ny=2, mol=0.13, venez=menta)
    tr = face('tras', (0, D / 2, 0), PI, g=root)
    for x in (-1.8, 1.8):
        janela(tr, 'jt', x, z0 + 0.8, 0.85, 1.2, branco, vidro, nx=2, ny=2, mol=0.13)
    arbusto(root, 'arb', (-W / 2 + 0.2, -D / 2 - 0.55, 0.4), 0.6, folha, (flor1, flor2), seed=1)
    arbusto(root, 'arb2', (W / 2 - 0.3, -D / 2 - 0.55, 0.4), 0.6, folha, (flor2, flor3), seed=6)
    return root


ITENS = [('casa_alpina', alpina, 5000, 1024)]
