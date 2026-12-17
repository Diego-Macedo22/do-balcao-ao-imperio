import math, random
from lib import begin_item, CTX, plain
from cfofo import *


def inglesa():
    root = begin_item('casa_inglesa', CTX['bcol'])
    pedra = suave('ig_pedra', '#E0C08A', 0.12, 1.8, 0.9)
    pedra_e = suave('ig_pedra_e', '#C9A672', 0.08, 1.8, 0.9)
    palha = suave('ig_palha', '#B98E55', 0.12, 3.5, 0.95)
    palha_e = suave('ig_palha_e', '#9E7444', 0.1, 3.5, 0.95)
    branco = suave('ig_branco', '#FFF6E8', 0.04, 3.0, 0.6)
    verde = suave('ig_verde', '#5E9E6E', 0.06, 2.2, 0.55)
    madeira_m = suave('ig_madeira', '#8A5A3B', 0.09, 2.0)
    vidro = plain('ig_vidro', '#3E5560', 0.2)
    ferro = plain('ig_ferro', '#4A3428', 0.5)
    folha = suave('ig_folha', '#6FAE5E', 0.08, 2.5)
    folha2 = suave('ig_folha2', '#5C9A55', 0.08, 2.5)
    rosa = plain('ig_rosa', '#F2A1B5', 0.6)
    rosa2 = plain('ig_rosa2', '#E4572E', 0.6)
    lilas = plain('ig_lilas', '#B79AD9', 0.6)
    W, D, H = 8.0, 5.4, 2.7
    z0 = 0.35
    R('base', (W + 0.2, D + 0.2, z0), (0, 0, z0 / 2), pedra_e, r=0.12, g=root)
    R('corpo', (W, D, H), (0, 0, z0 + H / 2), pedra, r=0.14, g=root)
    rnd = random.Random(4)
    for _ in range(70):
        lado = rnd.choice((-1, 1))
        x = rnd.uniform(-W / 2 + 0.3, W / 2 - 0.3)
        z = rnd.uniform(z0 + 0.2, z0 + H - 0.2)
        ESF('pedrinha', rnd.uniform(0.12, 0.2), (x, lado * (D / 2 + 0.005), z), pedra_e, g=root, det=True, esc=(1.4, 0.18, 0.8))
    zt = z0 + H
    m, b, sub, lb = D / 2, 0.75, 2.9, 0.65
    rg = group('palha_g', (0, 0, 0), (0, 0, PI / 2), parent=root)
    pts = [(-m - b, 0), (m + b, 0), (m + b - 0.15, 0.5), (0.3, sub + 0.35), (-0.3, sub + 0.35), (-m - b + 0.15, 0.5)]
    PERFIL('palha', pts, W + 2 * lb, (0, (W + 2 * lb) / 2, zt - 0.45), palha, g=rg, bev=0.42, seg=3)
    PERFIL('cumeeira', [(-0.55, 0), (0.55, 0), (0.42, 0.42), (-0.42, 0.42)], W + 2 * lb - 0.4, (0, (W + 2 * lb - 0.4) / 2, zt + sub - 0.3), palha_e, g=rg, bev=0.12, seg=2)
    fr = face('frente', (0, -D / 2, 0), 0, g=root)
    for x in (-2.2, 2.2):
        R('agua_furtada', (1.45, 1.8, 1.4), (x, 0.0, zt + 0.45), pedra, r=0.12, g=fr)
        fd = face('frente_d', (0, -0.9, 0), 0, g=fr)
        janela(fd, 'jd', x, zt + 0.05, 0.8, 0.7, branco, vidro, nx=2, ny=2, mol=0.12)
        ESF('sobrancelha', 1.0, (x, -0.35, zt + 1.15), palha, g=fr, seg=12, aneis=7, esc=(1.2, 0.95, 0.5))
    porta(fr, 'porta', 0, 1.0, 2.15, branco, verde, ferro, arco=True, tabuas=3, z0=z0)
    ESF('alpendre', 1.0, (0, -0.6, z0 + 2.55), palha, g=fr, seg=12, aneis=7, esc=(1.2, 0.75, 0.35))
    for s in (-1, 1):
        R('alp_poste', (0.2, 0.2, 2.35), (s * 0.85, -1.0, z0 + 1.17), madeira_m, r=0.07, seg=1, g=fr)
        janela(fr, 'j1', s * 2.3, z0 + 0.85, 1.1, 1.05, branco, vidro, nx=3, ny=2, mol=0.14, peit=pedra_e)
    R('degrau', (1.5, 0.6, 0.22), (0, -1.0, 0.11), pedra_e, r=0.07, g=fr)
    for nome, sx in (('esq', -1), ('dir', 1)):
        f = face(nome, (sx * W / 2, 0, 0), sx * PI / 2, g=root)
        janela(f, 'jl_' + nome, 0.9 * sx, z0 + 0.85, 0.8, 1.0, branco, vidro, nx=2, ny=2, mol=0.13)
    chamine(root, 'chamine', W / 2 - 0.3, 0.9, zt - 0.6, 4.1, 0.8, pedra, pedra_e)
    RC('pote', 0.18, 0.4, (W / 2 - 0.3, 0.9, zt + 3.85), madeira_m, verts=10, g=root, bev=0.04)
    tr = face('tras', (0, D / 2, 0), PI, g=root)
    for x in (-2.0, 2.0):
        janela(tr, 'jt', x, z0 + 0.85, 0.9, 1.0, branco, vidro, nx=2, ny=2, mol=0.13)
    arbusto(root, 'rosas', (-1.4, -D / 2 - 0.5, 0.45), 0.55, folha, (rosa, rosa2), seed=2)
    arbusto(root, 'rosas2', (1.45, -D / 2 - 0.5, 0.45), 0.55, folha2, (rosa, lilas), seed=7)
    arbusto(root, 'rosas3', (-W / 2 + 0.1, -D / 2 - 0.45, 0.5), 0.65, folha2, (lilas, rosa), seed=9)
    arbusto(root, 'rosas4', (W / 2 - 0.5, -D / 2 - 0.45, 0.45), 0.55, folha, (rosa2, rosa), seed=11)
    return root


ITENS = [('casa_inglesa', inglesa, 5000, 1024)]
