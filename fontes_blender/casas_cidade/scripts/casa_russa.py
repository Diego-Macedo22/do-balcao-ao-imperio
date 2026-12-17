import math
from lib import begin_item, CTX, plain
from cfofo import *


def nalichnik(g, nome, x, z0, w, h, branco, vidro, azul, topo):
    janela(g, nome, x, z0, w, h, branco, vidro, nx=2, ny=2, mol=0.15, peit=branco, venez=azul)
    PERFIL(nome + '_topo', [(-w / 2 - 0.25, 0), (w / 2 + 0.25, 0), (0, 0.45)], 0.16, (x, 0.02, z0 + h + 0.15), topo, g=g, bev=0.04)


def russa():
    root = begin_item('casa_russa', CTX['bcol'])
    tora = suave('ru_tora', '#8E5B3E', 0.1, 2.2)
    tora_e = suave('ru_tora_e', '#74472F', 0.08, 2.2)
    tora_p = suave('ru_tora_p', '#C99A6B', 0.06, 2.2)
    tabua = suave('ru_tabua', '#A3714E', 0.08, 2.2)
    branco = suave('ru_branco', '#FFF6E8', 0.04, 3.0, 0.6)
    azul = suave('ru_azul', '#5B8DC9', 0.06, 2.2, 0.55)
    vermelho = suave('ru_verm', '#D64541', 0.06, 2.2, 0.45)
    vermelho_e = suave('ru_verm_e', '#B9372F', 0.05, 2.2, 0.45)
    escuro = plain('ru_escuro', '#3B2A22', 0.8)
    pedra = suave('ru_pedra', '#A7A39A', 0.12, 1.6, 0.9)
    vidro = plain('ru_vidro', '#3E5560', 0.2)
    ferro = plain('ru_ferro', '#4A3428', 0.5)
    folha = suave('ru_folha', '#6FAE5E', 0.08, 2.5)
    flor = plain('ru_flor', '#FFD166', 0.6)
    flor2 = plain('ru_flor2', '#FFFFFF', 0.6)
    W, D, H = 7.0, 7.4, 3.4
    z0 = 0.6
    R('base', (W + 0.3, D + 0.3, z0), (0, 0, z0 / 2), pedra, r=0.14, g=root)
    R('corpo', (W, D, H), (0, 0, z0 + H / 2), tora, r=0.14, g=root)
    n = 9
    for k in range(n):
        z = z0 + (k + 0.5) * H / n
        for s in (-1, 1):
            RC('tora_x', 0.15, W - 0.5, (0, s * (D / 2 - 0.09), z), tora_e if k % 2 else tora, verts=8, rot=(0, PI / 2, 0), g=root, det=True, bev=0.04)
            RC('tora_y', 0.15, D - 0.5, (s * (W / 2 - 0.09), 0, z), tora_e if k % 2 else tora, verts=8, rot=(PI / 2, 0, 0), g=root, det=True, bev=0.04)
    for sx in (-1, 1):
        for sy in (-1, 1):
            R('canto', (0.55, 0.55, H + 0.1), (sx * (W / 2), sy * (D / 2), z0 + H / 2), tora, r=0.2, g=root)
            for k in range(n):
                z = z0 + (k + 0.5) * H / n
                RC('ponta', 0.17, 0.04, (sx * (W / 2 + 0.28), sy * D / 2, z), tora_p, verts=8, rot=(0, PI / 2, 0), g=root, det=True, bev=0.01)
                RC('ponta', 0.17, 0.04, (sx * W / 2, sy * (D / 2 + 0.28), z), tora_p, verts=8, rot=(PI / 2, 0, 0), g=root, det=True, bev=0.01)
    zt = z0 + H
    sub = 3.0
    telhado(root, 'telhado', W / 2, D, sub, 0.2, 0.7, vermelho, zt, r=0.08, cume=vermelho_e, rc=0.14, lado_beiral=0.55)
    canais(root, 'costura', W / 2, D, sub, 0.2, 0.7, vermelho_e, zt, passo=0.5, larg=0.06, alt=0.06, lado_beiral=0.55)
    oitao(root, 'oitao_f', W / 2 + 0.05, sub, -D / 2 - 0.05, zt, tabua, t=0.3)
    oitao_tras(root, 'oitao_t', W / 2 + 0.05, sub, D / 2 + 0.05, zt, tabua, t=0.3)
    fg = face('frente_g', (0, -D / 2 - 0.08, 0), 0, g=root)
    for i in range(-9, 10):
        x = i * 0.36
        alt = sub * (1 - abs(x) / (W / 2 + 0.05)) - 0.15
        if alt > 0.2:
            R('tabua_g', (0.06, 0.03, alt), (x, -0.015, zt + alt / 2), escuro if False else tora_e, r=0.012, seg=1, g=fg, det=True)
    zl = zt + 0.35
    R('loggia', (2.7, 0.4, 1.55), (0, 0.12, zl + 0.78), escuro, r=0.05, seg=1, g=fg)
    for i in range(3):
        x = -0.9 + i * 0.9
        RC('arco', 0.45, 0.18, (x, -0.13, zl + 1.1), branco, verts=12, rot=(PI / 2, 0, 0), g=fg, bev=0.04)
        RC('arco_in', 0.33, 0.06, (x, -0.24, zl + 1.1), escuro, verts=12, rot=(PI / 2, 0, 0), g=fg, det=True, bev=0.01)
        R('arco_vao', (0.66, 0.06, 0.75), (x, -0.24, zl + 0.72), escuro, r=0.02, seg=1, g=fg, det=True)
    for i in range(4):
        x = -1.35 + i * 0.9
        R('coluna', (0.22, 0.22, 1.3), (x, -0.18, zl + 0.65), branco, r=0.07, seg=1, g=fg)
    R('loggia_piso', (3.0, 0.8, 0.16), (0, -0.25, zl - 0.05), branco, r=0.06, seg=1, g=fg)
    R('loggia_corr', (3.0, 0.1, 0.1), (0, -0.6, zl + 0.6), branco, r=0.04, seg=1, g=fg)
    for i in range(13):
        RC('balaustre', 0.04, 0.6, (-1.4 + i * 2.8 / 12, -0.6, zl + 0.3), branco, verts=6, g=fg, det=True, bev=0.01)
    ESF('topo', 0.16, (0, -0.2, zt + sub + 0.15), vermelho_e, g=fg, seg=8, aneis=5)
    fr = face('frente', (0, -D / 2 - 0.1, 0), 0, g=root)
    for x in (-2.0, 0, 2.0):
        nalichnik(fr, 'j1', x, z0 + 1.0, 0.8, 1.25, branco, vidro, azul, branco)
    for nome, sx in (('esq', -1), ('dir', 1)):
        f = face(nome, (sx * (W / 2 + 0.1), 0, 0), sx * PI / 2, g=root)
        for y in (-1.8, 0.0, 1.8):
            if nome == 'dir' and y == 0.0:
                porta(f, 'porta', y, 1.1, 2.4, branco, azul, ferro, arco=False, tabuas=3, z0=z0)
                R('degrau', (1.9, 1.0, 0.3), (y, -0.5, z0 - 0.15), tora_p, r=0.08, g=f)
                R('degrau2', (1.6, 0.6, 0.25), (y, -0.95, 0.12), pedra, r=0.07, g=f)
            else:
                nalichnik(f, 'jl_' + nome, y, z0 + 1.0, 0.75, 1.2, branco, vidro, azul, branco)
    arbusto(root, 'arb', (-W / 2 + 0.6, -D / 2 - 0.6, 0.45), 0.6, folha, (flor, flor2), seed=4)
    arbusto(root, 'arb2', (W / 2 - 0.5, -D / 2 - 0.6, 0.45), 0.55, folha, (flor2, flor), seed=8)
    return root


ITENS = [('casa_russa', russa, 5000, 1024)]
