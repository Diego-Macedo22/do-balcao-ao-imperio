import math
from lib import begin_item, CTX, plain
from cfofo import *


def ponta(g, nome, x, y, z, ang, mat):
    o = R(nome, (0.75, 0.34, 0.22), (x, y, z + 0.08), mat, r=0.1, seg=2, rot=(0, -0.75, ang), g=g)
    ESF(nome + '_b', 0.17, (x + math.cos(ang) * 0.28, y + math.sin(ang) * 0.28, z + 0.38), mat, g=g, seg=8, aneis=5)


def treliça(g, nome, x, z0, w, h, mat, n=4):
    for i in range(1, n):
        R(nome, (0.04, 0.03, h), (x - w / 2 + i * w / n, -0.16, z0 + h / 2), mat, r=0.01, seg=1, g=g, det=True)
        R(nome, (w, 0.03, 0.04), (x, -0.16, z0 + i * h / n), mat, r=0.01, seg=1, g=g, det=True)


def chinesa():
    root = begin_item('casa_chinesa', CTX['bcol'])
    reboco = suave('ch_reboco', '#F6F0E6', 0.05, 2.4, 0.85)
    madeira_m = suave('ch_madeira', '#8C4A36', 0.09, 2.2)
    madeira_e = suave('ch_madeira_e', '#6A3628', 0.07, 2.2)
    telha = suave('ch_telha', '#66727F', 0.08, 2.0)
    telha_e = suave('ch_telha_e', '#525D69', 0.06, 2.0)
    pedra = suave('ch_pedra', '#B3AEA4', 0.1, 1.6, 0.9)
    vermelho = suave('ch_vermelho', '#D64541', 0.05, 2.0, 0.5)
    ouro = plain('ch_ouro', '#E9B949', 0.4)
    papel = plain('ch_papel', '#FBE6B8', 0.6)
    folha = suave('ch_folha', '#6FAE5E', 0.08, 2.5)
    flor = plain('ch_flor', '#F2A1B5', 0.6)
    W, D = 7.2, 5.6
    z0, H1, H2 = 0.55, 3.0, 2.5
    R('base', (W + 0.5, D + 0.5, z0), (0, 0, z0 / 2), pedra, r=0.14, g=root)
    R('terreo', (W, D, H1), (0, 0, z0 + H1 / 2), reboco, r=0.12, g=root)
    R('andar', (W + 0.1, D + 0.1, H2), (0, 0, z0 + H1 + H2 / 2), madeira_m, r=0.1, g=root)
    zt = z0 + H1 + H2
    for sx in (-1, 1):
        for sy in (-1, 1):
            R('pilar', (0.3, 0.3, H1 + H2), (sx * (W / 2 - 0.06), sy * (D / 2 - 0.06), z0 + (H1 + H2) / 2), madeira_e, r=0.08, seg=1, g=root)
    R('viga', (W + 0.2, D + 0.2, 0.24), (0, 0, z0 + H1), madeira_e, r=0.08, seg=1, g=root)
    R('viga_t', (W + 0.2, D + 0.2, 0.2), (0, 0, zt), madeira_e, r=0.07, seg=1, g=root)
    sub = 1.9
    rg = group('telhado_g', (0, 0, 0), (0, 0, PI / 2), parent=root)
    telhado(rg, 'telhado', D / 2, W, sub, 0.24, 0.75, telha, zt + 0.05, r=0.1, cume=telha_e, rc=0.24, lado_beiral=0.5)
    canais(rg, 'canal', D / 2, W, sub, 0.24, 0.75, telha_e, zt + 0.05, passo=0.32, lado_beiral=0.5)
    oitao(rg, 'oitao_a', D / 2, sub, -W / 2, zt, madeira_m, t=0.3)
    oitao_tras(rg, 'oitao_b', D / 2, sub, W / 2, zt, madeira_m, t=0.3)
    a = math.atan2(sub, D / 2)
    ex = (D / 2 + 0.75) - 0.1
    ez = zt + 0.05 + sub - (D / 2 + 0.75) * math.tan(a) + 0.1
    for sx in (-1, 1):
        for sy in (-1, 1):
            ang = math.atan2(sy, sx * 0.5)
            ponta(root, 'ponta', sx * (W / 2 + 0.55), sy * ex, ez, ang, telha_e)
        ESF('cume_ponta', 0.3, (sx * (W / 2 + 0.6), 0, zt + 0.05 + sub + 0.3), telha_e, g=root, seg=10, aneis=6, esc=(0.7, 1, 1.3))
    fr = face('frente', (0, -D / 2, 0), 0, g=root)
    za = z0 + H1 + 0.1
    R('alpendre_l', (W + 0.5, 1.4, 0.18), (0, -0.62, za), telha, r=0.08, rot=(0.42, 0, 0), g=fr)
    for i in range(16):
        x = -W / 2 - 0.1 + i * (W + 0.2) / 15
        R('alp_canal', (0.12, 1.35, 0.07), (x, -0.64, za + 0.12), telha_e, r=0.03, seg=1, rot=(0.42, 0, 0), g=fr, det=True)
    porta(fr, 'porta', 0, 1.5, 2.4, madeira_e, vermelho, ouro, arco=False, tabuas=2, degrau=pedra, z0=z0)
    for i in range(3):
        for s in (-1, 1):
            ESF('tacha', 0.045, (s * 0.37, -0.22, z0 + 0.6 + i * 0.6), ouro, g=fr, det=True, seg=6, aneis=4)
    R('placa', (1.3, 0.08, 0.4), (0, -0.2, z0 + 2.75), vermelho, r=0.05, seg=1, g=fr)
    R('placa_o', (0.9, 0.03, 0.2), (0, -0.25, z0 + 2.75), ouro, r=0.03, seg=1, g=fr, det=True)
    for s in (-1, 1):
        x = s * 1.45
        RC('lanterna_f', 0.035, 0.35, (x, -0.95, z0 + H1 - 0.25), madeira_e, verts=6, g=fr, det=True, bev=0.01)
        ESF('lanterna', 0.3, (x, -0.95, z0 + H1 - 0.75), vermelho, g=fr, seg=10, aneis=6, esc=(1, 1, 1.15))
        RC('lanterna_t', 0.15, 0.1, (x, -0.95, z0 + H1 - 0.4), ouro, verts=8, g=fr, bev=0.03)
        RC('lanterna_b', 0.13, 0.1, (x, -0.95, z0 + H1 - 1.1), ouro, verts=8, g=fr, bev=0.03)
        janela(fr, 'j1', s * 2.5, z0 + 0.9, 1.1, 1.3, madeira_e, papel, nx=1, ny=1, mol=0.14, peit=madeira_e)
        treliça(fr, 'tr1', s * 2.5, z0 + 0.9, 1.1, 1.3, madeira_e)
    f2 = face('frente2', (0, -D / 2 - 0.05, 0), 0, g=root)
    for x in (-2.2, 0, 2.2):
        janela(f2, 'j2', x, z0 + H1 + 0.55, 1.2, 1.2, madeira_e, papel, nx=1, ny=1, mol=0.13)
        treliça(f2, 'tr2', x, z0 + H1 + 0.55, 1.2, 1.2, madeira_e)
    ripas(f2, 'ripa2', -W / 2 + 0.2, W / 2 - 0.2, z0 + H1 + 0.15, zt - 0.1, madeira_e, passo=0.6, y=-0.0)
    for nome, sx in (('esq', -1), ('dir', 1)):
        f = face(nome, (sx * W / 2, 0, 0), sx * PI / 2, g=root)
        RC('lua_' + nome, 0.75, 0.14, (0, -0.0, z0 + 1.55), madeira_e, verts=16, rot=(PI / 2, 0, 0), g=f, bev=0.05)
        RC('lua_v_' + nome, 0.62, 0.04, (0, -0.08, z0 + 1.55), papel, verts=16, rot=(PI / 2, 0, 0), g=f, det=True, bev=0.01)
        f2l = face(nome + '2', (sx * (W / 2 + 0.05), 0, 0), sx * PI / 2, g=root)
        janela(f2l, 'jl2_' + nome, 0, z0 + H1 + 0.6, 1.0, 1.1, madeira_e, papel, nx=1, ny=1, mol=0.13)
        treliça(f2l, 'trl_' + nome, 0, z0 + H1 + 0.6, 1.0, 1.1, madeira_e)
    tr = face('tras', (0, D / 2, 0), PI, g=root)
    for x in (-1.8, 1.8):
        janela(tr, 'jt', x, z0 + 0.9, 1.0, 1.2, madeira_e, papel, nx=1, ny=1, mol=0.13)
    for s in (-1, 1):
        RC('vaso', 0.4, 0.55, (s * 3.3, -D / 2 - 0.75, 0.28), vermelho, verts=12, r2=0.3, g=root, bev=0.06)
        arbusto(root, 'bambu', (s * 3.3, -D / 2 - 0.75, 0.85), 0.42, folha, (flor,), seed=s + 5, esc=(1, 1, 1.1))
    return root


ITENS = [('casa_chinesa', chinesa, 5000, 1024)]
