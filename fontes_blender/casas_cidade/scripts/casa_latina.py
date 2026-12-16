import math
from lib import begin_item, CTX, plain, noisy, wood, group
from cbase import *


def latina():
    root = begin_item('casa_latina', CTX['bcol'])
    rosa = noisy('la_rosa', '#ec8fa0', '#df7f92', scale=2.0, rough=0.9, bump=0)
    rosa_e = plain('la_rosa_e', '#d8687f', 0.9)
    verm = plain('la_vermelho', '#c9364a', 0.75)
    mad = tinta('la_madeira', '#a8703c', 0.6)
    mad_p = plain('la_madeira_p', '#8a5a30', 0.6)
    ferro = plain('la_ferro', '#1d1d1f', 0.45, metal=0.5)
    vidro = plain('la_vidro', '#4d5c63', 0.2)
    laje = noisy('la_laje', '#b7aea4', '#9d958c', scale=3, rough=0.95, bump=0)
    tinaco = plain('la_tinaco', '#1e1f22', 0.5)
    W, D, Hp = 9.0, 8.0, 4.4
    B('paredes', (W, D, Hp), (0, 0, Hp / 2), rosa)
    B('laje', (W - 0.4, D - 0.4, 0.1), (0, 0, Hp + 0.25), laje)
    B('cornija', (W + 0.3, D + 0.3, 0.35), (0, 0, Hp + 0.12), verm)
    for (sx, sy, x, y) in ((W, 0.2, 0, -D / 2 + 0.1), (W, 0.2, 0, D / 2 - 0.1), (0.2, D - 0.4, -W / 2 + 0.1, 0), (0.2, D - 0.4, W / 2 - 0.1, 0)):
        B('platibanda', (sx, sy, 0.5), (x, y, Hp + 0.55), rosa)
        B('platib_topo', (sx + 0.06, sy + 0.06, 0.06), (x, y, Hp + 0.82), verm, det=True)
    C('caixa_agua', 0.55, 1.15, (2.6, 2.2, Hp + 0.3), tinaco, verts=12)
    B('base_caixa', (1.3, 1.3, 0.12), (2.6, 2.2, Hp + 0.26), laje)
    for i in range(8):
        C('aro', 0.565, 0.04, (2.6, 2.2, Hp + 0.45 + i * 0.12), tinaco, verts=12, det=True)
    for nm, loc, rz, larg in (('f_fr', (0, -D / 2, 0), 0, W), ('f_tr', (0, D / 2, 0), PI, W),
                              ('f_d', (W / 2, 0, 0), PI / 2, D), ('f_e', (-W / 2, 0, 0), -PI / 2, D)):
        g = face(nm, loc, rz)
        B('rodape', (larg + 0.02, 0.03, 0.5), (0, -0.015, 0.25), rosa_e, g=g, det=True)
        B('friso', (larg + 0.1, 0.08, 0.08), (0, -0.04, Hp - 0.12), verm, g=g, det=True, bev=0.015)
        B('friso2', (larg + 0.06, 0.05, 0.05), (0, -0.025, Hp - 0.28), verm, g=g, det=True, bev=0.01)
        B('fio', (larg + 0.04, 0.012, 0.02), (0, -0.006, Hp - 0.5), plain('la_fio', '#2b2b2b', 0.6), g=g, det=True)
    fr = face('frente', (0, -D / 2, 0), 0)
    xj = -2.1
    B('jan_c', (1.95, 0.12, 3.45), (xj, -0.06, 0.55 + 1.725), verm, g=fr)
    B('jan_ptl', (2.2, 0.22, 0.14), (xj, -0.11, 0.48), rosa_e, det=True, g=fr)
    B('jan_cor', (2.2, 0.2, 0.18), (xj, -0.1, 4.05), verm, det=True, bev=0.02, g=fr)
    sp = []
    for k in range(2):
        x0 = xj - 0.62 + k * 0.62
        sp.append(((x0 + 0.31, -0.13, 2.25), (0.58, 0.03, 2.95), 0))
    T('folhas', sp, mad, g=fr, jit=0.05, seed=4)
    for k in range(2):
        cx = xj - 0.31 + k * 0.62
        for j in range(3):
            B('vid', (0.36, 0.02, 0.45), (cx, -0.15, 2.0 + j * 0.6), vidro, g=fr, det=True)
        B('almof', (0.4, 0.02, 0.5), (cx, -0.15, 1.1), mad_p, g=fr, det=True, bev=0.01)
    for i in range(10):
        x = xj - 0.82 + i * 0.182
        B('grade_v', (0.03, 0.03, 3.25), (x, -0.25, 0.65 + 1.62), ferro, g=fr, det=True)
    for z in (0.75, 1.9, 3.0, 3.85):
        B('grade_h', (1.75, 0.035, 0.035), (xj, -0.25, z), ferro, g=fr, det=True)
    for i in range(9):
        x = xj - 0.73 + i * 0.182
        C('grade_ponta', 0.03, 0.12, (x, -0.25, 3.9), ferro, verts=6, r2=0.0, det=True, g=fr)
    xp = 2.6
    porta(fr, 'porta', xp, 0.12, 1.35, 2.9, verm, mad, tabuas=6, mol=0.14, prof=0.08)
    B('bandeira', (1.25, 0.02, 0.45), (xp, -0.13, 3.35), vidro, g=fr, det=True)
    B('bandeira_m', (1.65, 0.12, 0.6), (xp, -0.06, 3.35), verm, g=fr)
    for z in (1.2, 2.2):
        B('cravos', (1.2, 0.02, 0.05), (xp, -0.14, z), ferro, g=fr, det=True)
    B('degrau', (1.9, 0.4, 0.12), (xp, -D / 2 - 0.2, 0.06), laje)
    B('luminaria', (0.2, 0.25, 0.3), (0.35, -0.13, 2.9), ferro, g=fr, det=True, bev=0.03)
    B('placa', (0.3, 0.02, 0.2), (-0.3, -0.01, 1.5), plain('la_placa', '#f1e7d0', 0.7), g=fr, det=True)
    for (nm, loc, rz, xs) in (('lat_d', (W / 2, 0, 0), PI / 2, (0.0,)), ('lat_e', (-W / 2, 0, 0), -PI / 2, (0.0,)), ('tras', (0, D / 2, 0), PI, (-2.0, 2.0))):
        g = face(nm, loc, rz)
        for x in xs:
            janela(g, nm + 'j', x, 1.3, 1.0, 1.6, verm, vidro, nx=2, ny=2, mol=0.12)
            for i in range(6):
                B('gr', (0.025, 0.025, 1.6), (x - 0.43 + i * 0.172, -0.13, 2.1), ferro, g=g, det=True)
    return root


ITENS = [('casa_latina', latina, 5000, 1024)]
