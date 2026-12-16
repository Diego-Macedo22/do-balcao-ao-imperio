import math, random
from lib import *
from lib import _new, _from_bm
import bmesh
from common import steel, chrome, brass, black_metal, cord, bulb
import lib as _lib


def box(name, size, loc=(0, 0, 0), mat=None, bev=0.006, seg=1, rot=(0, 0, 0), parent=None):
    return _lib.box(name, size, loc, mat, bev, seg, rot, parent)


def cyl(name, r, h, loc=(0, 0, 0), mat=None, verts=16, r2=None, bev=0.004, seg=1, rot=(0, 0, 0), parent=None, caps=True):
    return _lib.cyl(name, r, h, loc, mat, verts, r2, bev, seg, rot, parent, caps)


P = math.pi


def M():
    return {
        'mogno': wood('Mogno', '#74371f', '#552612', 'X', 14.0, 0.35, coat=0.3),
        'mogno_v': wood('Mogno vertical', '#74371f', '#552612', 'Z', 14.0, 0.35, coat=0.3),
        'barril': wood('Tábua de barril', '#8a5a34', '#66401f', 'Z', 12.0, 0.55),
        'carvalho': wood('Carvalho', '#c48d55', '#9a6a3c', 'X', 14.0, 0.5),
        'ferro': noisy('Ferro fundido', '#2e2d2c', '#1b1a19', 25, 0.6, 0.7),
        'latao': plain('Latão polido', '#d1a24f', 0.2, 1.0),
        'cromo': chrome(),
        'inox': steel(),
        'couro': leather('Couro vinho', '#6e2420', '#3a100e'),
        'azul': plain('Esmalte azul', '#1f2f6e', 0.25, coat=0.6),
        'vidro': glass('Vidro'),
        'espelho': plain('Espelho', '#d5dade', 0.12, 1.0),
        'garrafa_ambar': plain('Garrafa âmbar', '#5a2a0c', 0.1, coat=0.6),
        'garrafa_verde': plain('Garrafa verde', '#1f3a22', 0.1, coat=0.6),
        'garrafa_clara': plain('Garrafa clara', '#bfc9c4', 0.08, coat=0.6),
        'garrafa_azul': plain('Garrafa azul', '#1c3150', 0.1, coat=0.6),
        'rot_creme': noisy('Rótulo creme', '#efe4c8', '#d9c9a2', 60, 0.8),
        'rot_preto': plain('Rótulo preto', '#1a1a1a', 0.6),
        'rot_vermelho': plain('Rótulo vermelho', '#a02a22', 0.6),
        'rot_dourado': plain('Rótulo dourado', '#c9a14e', 0.4, 0.6),
        'tampa': plain('Tampa metálica', '#8a8a8a', 0.3, 1.0),
        'cera': plain('Vela', '#f2ead8', 0.6),
        'chama': emit('Chama', '#ffb347', 8),
        'luz': emit('Luz quente', '#ffc47a', 6),
        'lamp': emit('Lâmpada quente', '#ffb35a', 10),
        'fosco': plain('Vidro fosco', '#f3ede2', 0.35),
        'preto': plain('Preto fosco', '#1e1e1f', 0.5),
        'marfim': plain('Teclas marfim', '#efe8d6', 0.4),
        'borracha': plain('Borracha', '#202020', 0.8),
        'cores': [plain('Cabo vermelho', '#b2281e', 0.4), plain('Cabo verde', '#2d6b33', 0.4), plain('Cabo preto', '#151515', 0.4), plain('Cabo creme', '#e9dcc0', 0.4), plain('Cabo âmbar', '#c27a22', 0.4), plain('Cabo azul', '#244a8a', 0.4)],
    }


def garrafa(name, loc, m, kind, rnd, parent=None):
    g = group(name, loc, parent=parent)
    vidros = [m['garrafa_ambar'], m['garrafa_verde'], m['garrafa_clara'], m['garrafa_azul']]
    rots = [m['rot_creme'], m['rot_preto'], m['rot_vermelho'], m['rot_dourado']]
    if kind == 0:
        r, h = 0.036, 0.3
        pr = [(0, 0), (r, 0), (r, h * 0.62), (r * 0.5, h * 0.76), (r * 0.36, h * 0.97), (0, h)]
    elif kind == 1:
        r, h = 0.042, 0.26
        pr = [(0, 0), (r, 0), (r, h * 0.72), (r * 0.7, h * 0.8), (r * 0.36, h * 0.86), (r * 0.36, h), (0, h)]
    else:
        r, h = 0.033, 0.34
        pr = [(0, 0), (r, 0), (r, h * 0.55), (r * 0.3, h * 0.8), (r * 0.3, h), (0, h)]
    lathe(name + '_vidro', pr, mat=rnd.choice(vidros), segs=10, parent=g)
    cyl(name + '_rotulo', r * 1.02, h * 0.24, (0, 0, h * 0.2), rnd.choice(rots), 10, bev=0, parent=g, caps=False)
    cyl(name + '_tampa', r * 0.4, 0.03, (0, 0, h - 0.02), m['tampa'] if kind != 2 else m['rot_preto'], 8, bev=0, parent=g)
    return g


def taca(name, loc, m, r=0.038, h=0.19, invertida=False, parent=None):
    pr = [(0, 0), (r * 0.8, 0), (r * 0.1, 0.008), (r * 0.08, h * 0.45), (r * 0.62, h * 0.56), (r, h * 0.8), (r * 0.9, h)]
    rot = (P, 0, 0) if invertida else (0, 0, 0)
    return lathe(name, pr, loc, m['vidro'], 10, rot=rot, parent=parent, sharp=None)


def balcao_pub(m):
    r = begin_item('balcao_pub', CTX['bcol'])
    W, D, H = 1.8, 0.66, 0.82
    n = 22
    for i in range(n):
        x = -W / 2 + 0.06 + (W - 0.12) * (i + 0.5) / n
        box(f'tabua_{i}', ((W - 0.12) / n - 0.006, 0.03, H - 0.16), (x, -D / 2 + 0.045, 0.06 + (H - 0.16) / 2), m['barril'], 0.006)
    box('corpo', (W - 0.1, D - 0.12, H - 0.12), (0, 0.04, 0.06 + (H - 0.12) / 2), m['mogno'], 0.006)
    for k, z in enumerate((0.2, H - 0.22)):
        box(f'cinta_{k}', (W - 0.1, 0.012, 0.045), (0, -D / 2 + 0.026, z), m['ferro'], 0.004)
        for i in range(9):
            x = -W / 2 + 0.12 + i * (W - 0.24) / 8
            sphere(f'rebite_{k}_{i}', 0.008, (x, -D / 2 + 0.019, z), m['latao'], 6, 4)
    for sx in (-1, 1):
        box(f'pilar_{sx}', (0.08, D - 0.02, H - 0.1), (sx * (W / 2 - 0.04), 0, 0.04 + (H - 0.1) / 2), m['mogno_v'], 0.01, 2)
    box('rodape', (W, D - 0.06, 0.07), (0, 0.02, 0.035), m['preto'], 0.006)
    box('tampo', (W + 0.06, D + 0.04, 0.05), (0, 0, H - 0.025), m['mogno'], 0.015, 2)
    cyl('borda_tampo', 0.03, W + 0.06, (-(W + 0.06) / 2, -D / 2 - 0.01, H - 0.03), m['mogno'], 12, rot=(0, P / 2, 0), bev=0)
    cyl('apoio_pes', 0.022, W - 0.04, (-(W - 0.04) / 2, -D / 2 - 0.1, 0.16), m['latao'], 14, rot=(0, P / 2, 0), bev=0)
    for i in range(4):
        x = -W / 2 + 0.1 + i * (W - 0.2) / 3
        tube(f'suporte_apoio_{i}', [(x, -D / 2 + 0.03, 0.2), (x, -D / 2 - 0.06, 0.2), (x, -D / 2 - 0.1, 0.17)], 0.012, mat=m['latao'])
    return r


def torre_chope(m):
    r = begin_item('torre_chope', CTX['bcol'])
    box('bandeja', (0.34, 0.16, 0.025), (0, -0.04, 0.0125), m['inox'], 0.004)
    for i in range(8):
        box(f'grade_{i}', (0.3, 0.006, 0.004), (0, -0.1 + i * 0.017, 0.026), m['cromo'], 0)
    cyl('base', 0.07, 0.03, (0, 0.03, 0.0), m['latao'], 20, bev=0.006)
    lathe('coluna', [(0, 0), (0.06, 0), (0.06, 0.01), (0.045, 0.04), (0.045, 0.3), (0.05, 0.31), (0.05, 0.33), (0, 0.33)], (0, 0.03, 0.03), m['azul'], 20)
    for z in (0.07, 0.3):
        torus(f'anel_{z}', 0.047, 0.006, (0, 0.03, z), m['latao'], 20, 6)
    lathe('cupula', [(0, 0), (0.05, 0), (0.05, 0.03), (0.035, 0.07), (0.015, 0.09), (0.02, 0.1), (0, 0.11)], (0, 0.03, 0.36), m['latao'], 20)
    for sx in (-1, 1):
        g = group(f'torneira_{sx}', (sx * 0.028, 0.0, 0.26), (0, 0, sx * 0.35))
        cyl(f'torneira_{sx}_bico', 0.012, 0.07, (0, 0, 0), m['latao'], 12, rot=(P / 2, 0, 0), bev=0.002, parent=g)
        cyl(f'torneira_{sx}_saida', 0.008, 0.05, (0, -0.06, -0.05), m['latao'], 10, bev=0, parent=g)
        lathe(f'torneira_{sx}_cabo', [(0, 0), (0.012, 0), (0.016, 0.06), (0.014, 0.1), (0, 0.11)], (0, -0.06, 0.0), m['preto'], 10, parent=g)
    return r


def barra_torneiras(m):
    r = begin_item('barra_torneiras', CTX['bcol'])
    W = 0.9
    box('bandeja', (W + 0.06, 0.18, 0.025), (0, -0.05, 0.0125), m['inox'], 0.004)
    for i in range(10):
        box(f'grade_{i}', (W, 0.006, 0.004), (0, -0.12 + i * 0.016, 0.026), m['cromo'], 0)
    for sx in (-1, 1):
        cyl(f'pe_{sx}', 0.035, 0.36, (sx * (W / 2 - 0.02), 0.05, 0.0), m['cromo'], 16, bev=0.004)
        cyl(f'flange_{sx}', 0.05, 0.012, (sx * (W / 2 - 0.02), 0.05, 0.0), m['cromo'], 16, bev=0.003)
    cyl('barra', 0.035, W, (-W / 2, 0.05, 0.36), m['cromo'], 16, rot=(0, P / 2, 0), bev=0.006)
    n = 6
    for i in range(n):
        x = -W / 2 + 0.1 + i * (W - 0.2) / (n - 1)
        cyl(f'bico_{i}', 0.013, 0.07, (x, 0.02, 0.36), m['cromo'], 10, rot=(P / 2, 0, 0), bev=0.002)
        cyl(f'saida_{i}', 0.009, 0.05, (x, -0.045, 0.31), m['cromo'], 10, bev=0)
        lathe(f'cabo_{i}', [(0, 0), (0.012, 0), (0.017, 0.05), (0.02, 0.13), (0.016, 0.15), (0, 0.155)], (x, -0.045, 0.38), m['cores'][i % 6], 10)
        box(f'placa_{i}', (0.035, 0.004, 0.05), (x, -0.066, 0.46), m['rot_creme'], 0.001)
    return r


def porta_tacas(m):
    r = begin_item('porta_tacas', CTX['bcol'])
    W, D = 1.0, 0.36
    zt = 0.3
    box('tampo', (W, D, 0.04), (0, 0, zt + 0.02), m['mogno'], 0.008, 2)
    for sx in (-1, 1):
        box(f'testeira_{sx}', (0.03, D + 0.02, 0.08), (sx * (W / 2 + 0.015), 0, zt + 0.02), m['mogno'], 0.006)
    for k in range(3):
        y = -D / 2 + 0.06 + k * (D - 0.12) / 2
        for sy in (-1, 1):
            box(f'trilho_{k}_{sy}', (W - 0.04, 0.008, 0.012), (0, y + sy * 0.012, zt - 0.006), m['latao'], 0.001)
        for i in range(6):
            x = -W / 2 + 0.09 + i * (W - 0.18) / 5 + (0.04 if k == 1 else 0)
            if x > W / 2 - 0.05:
                continue
            taca(f'taca_{k}_{i}', (x, y, zt - 0.012), m, invertida=True)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(f'haste_{sx}_{sy}', 0.006, 0.6, (sx * (W / 2 - 0.05), sy * (D / 2 - 0.05), zt + 0.04), m['latao'], 8, bev=0)
    return r


def estante_bebidas(m):
    r = begin_item('estante_bebidas', CTX['bcol'])
    W, D, H = 1.6, 0.36, 2.1
    Hb = 0.82
    box('armario', (W - 0.06, D - 0.02, Hb - 0.08), (0, 0, 0.08 + (Hb - 0.08) / 2), m['mogno'], 0.008)
    box('rodape', (W, D, 0.08), (0, 0, 0.04), m['preto'], 0.006)
    for i in range(3):
        x = -W / 2 + W / 6 + i * W / 3
        box(f'porta_{i}', (W / 3 - 0.04, 0.02, Hb - 0.2), (x, -D / 2 + 0.005, 0.1 + (Hb - 0.2) / 2), m['mogno_v'], 0.008)
        box(f'almofada_{i}', (W / 3 - 0.14, 0.012, Hb - 0.32), (x, -D / 2 - 0.004, 0.1 + (Hb - 0.2) / 2), m['mogno_v'], 0.015, 2)
        cyl(f'puxador_{i}', 0.01, 0.02, (x + W / 6 - 0.06, -D / 2 - 0.005, 0.5), m['latao'], 8, rot=(P / 2, 0, 0), bev=0.002)
    box('tampo_armario', (W + 0.02, D + 0.02, 0.04), (0, 0, Hb - 0.02), m['mogno'], 0.01)
    Ds = 0.26
    yb = D / 2 - Ds / 2
    box('fundo', (W - 0.08, 0.02, H - Hb - 0.12), (0, D / 2 - 0.01, Hb + (H - Hb - 0.12) / 2), m['mogno'], 0.004)
    plane('espelho', W - 0.16, H - Hb - 0.24, (0, D / 2 - 0.021, Hb + (H - Hb - 0.12) / 2), m['espelho'])
    for sx in (-1, 1):
        box(f'lateral_{sx}', (0.05, Ds, H - Hb), (sx * (W / 2 - 0.025), yb, Hb + (H - Hb) / 2), m['mogno_v'], 0.008)
        box(f'coluna_{sx}', (0.07, 0.05, H - Hb), (sx * (W / 2 - 0.035), yb - Ds / 2 + 0.02, Hb + (H - Hb) / 2), m['mogno_v'], 0.012, 2)
    box('cornija', (W + 0.06, Ds + 0.06, 0.08), (0, yb - 0.02, H - 0.04), m['mogno'], 0.015, 2)
    box('friso_cornija', (W + 0.02, 0.02, 0.03), (0, yb - Ds / 2 - 0.045, H - 0.1), m['latao'], 0.004)
    rnd = random.Random(11)
    zs = [Hb + 0.0, Hb + 0.4, Hb + 0.78]
    for k, z in enumerate(zs):
        if k > 0:
            box(f'prateleira_{k}', (W - 0.1, Ds - 0.02, 0.025), (0, yb, z - 0.0125), m['mogno'], 0.004)
            box(f'luz_{k}', (W - 0.14, 0.02, 0.008), (0, yb - Ds / 2 + 0.03, z + 0.33), m['luz'], 0)
        x = -W / 2 + 0.1
        i = 0
        while x < W / 2 - 0.1:
            kind = rnd.randrange(3)
            garrafa(f'garrafa_{k}_{i}', (x, yb + rnd.uniform(-0.03, 0.03), z), m, kind, rnd)
            x += rnd.uniform(0.095, 0.125)
            i += 1
    return r


def banqueta_pub(m):
    r = begin_item('banqueta_pub', CTX['bcol'])
    Hs = 0.435
    lathe('almofada', [(0, 0), (0.18, 0), (0.195, 0.02), (0.19, 0.06), (0.16, 0.08), (0, 0.085)], (0, 0, Hs), m['couro'], 20, sharp=None)
    for i in range(12):
        a = i * math.tau / 12
        sphere(f'tacha_{i}', 0.007, (0.193 * math.cos(a), 0.193 * math.sin(a), Hs + 0.03), m['latao'], 6, 4)
    cyl('assento_base', 0.17, 0.03, (0, 0, Hs - 0.03), m['mogno'], 20, bev=0.006)
    for k in range(4):
        a = P / 4 + k * P / 2
        x0, y0 = 0.13 * math.cos(a), 0.13 * math.sin(a)
        x1, y1 = 0.2 * math.cos(a), 0.2 * math.sin(a)
        tube(f'perna_{k}', [(x1, y1, 0.0), (x0, y0, Hs - 0.03)], 0.018, mat=m['mogno_v'], bez=False, res=1)
        sphere(f'ponteira_{k}', 0.02, (x1, y1, 0.008), m['borracha'], 8, 4, (1, 1, 0.5))
    torus('aro_pes', 0.172, 0.012, (0, 0, 0.15), m['latao'], 24, 6)
    g = group('encosto', (0, 0.15, Hs + 0.05))
    for sx in (-1, 1):
        box(f'encosto_poste_{sx}', (0.035, 0.03, 0.28), (sx * 0.12, 0.02, 0.14), m['mogno_v'], 0.006, rot=(-0.12, 0, 0), parent=g)
    box('encosto_travessa', (0.3, 0.035, 0.1), (0, 0.045, 0.26), m['mogno'], 0.01, 2, rot=(-0.12, 0, 0), parent=g)
    return r


def luminaria_prismatica(m):
    r = begin_item('luminaria_prismatica', CTX['bcol'])
    Hc = 0.85
    cyl('canopla', 0.06, 0.03, (0, 0, Hc - 0.03), m['latao'], 18, bev=0.004)
    cord('corrente', (0, 0, Hc - 0.03), (0, 0, 0.3), 0.005, mat=m['latao'])
    lathe('galeria', [(0, 0.32), (0.04, 0.32), (0.05, 0.3), (0.06, 0.26), (0.055, 0.25), (0.035, 0.29), (0, 0.29)], (0, 0, 0), m['latao'], 18)
    pr = []
    n = 14
    for i in range(n + 1):
        t = i / n
        rr = 0.06 + 0.13 * math.sin(t * P / 2)
        z = 0.25 - 0.22 * t
        pr.append((rr, z))
    pr = pr + [(0.185, 0.03), (0.175, 0.02)] + [(p[0] - 0.01, p[1]) for p in reversed(pr)]
    lathe('cupula', pr, (0, 0, 0), m['fosco'], 24)
    for z, rr in ((0.2, 0.1), (0.12, 0.155)):
        torus(f'friso_{z}', rr, 0.004, (0, 0, z), m['latao'], 24, 4)
    torus('aro', 0.188, 0.006, (0, 0, 0.03), m['latao'], 28, 4)
    bulb('lampada', (0, 0, 0.16), 0.04, mat=m['lamp'], kind='edison')
    cyl('base_luz', 0.17, 0.004, (0, 0, 0.026), m['luz'], 24, bev=0)
    return r


def caixa_registradora(m):
    r = begin_item('caixa_registradora', CTX['bcol'])
    box('gaveta', (0.42, 0.4, 0.1), (0, 0, 0.05), m['latao'], 0.01, 2)
    box('frente_gaveta', (0.36, 0.01, 0.06), (0, -0.2, 0.05), m['latao'], 0.006)
    cyl('puxador', 0.012, 0.03, (0, -0.205, 0.05), m['preto'], 10, rot=(P / 2, 0, 0), bev=0.002)
    extrude_profile('corpo', [(-0.2, 0.0), (0.2, 0.0), (0.2, 0.3), (0.05, 0.3), (-0.2, 0.06)], 0.38, (-0.19, 0, 0.1), m['latao'], (P / 2, 0, P / 2), bev=0.008)
    for j in range(4):
        for i in range(6):
            x = -0.15 + i * 0.06
            yy = -0.15 + j * 0.05
            zz = 0.155 + (yy + 0.2) * 0.96
            cyl(f'tecla_{j}_{i}', 0.014, 0.03, (x, yy, zz), m['marfim'], 10, bev=0.003, rot=(0.77, 0, 0))
    box('visor', (0.3, 0.06, 0.1), (0, 0.12, 0.45), m['latao'], 0.008, 2)
    box('vidro_visor', (0.22, 0.005, 0.05), (0, 0.088, 0.45), m['preto'], 0.002)
    tube('manivela', [(0.22, 0.05, 0.25), (0.27, 0.05, 0.25), (0.28, 0.0, 0.18)], 0.01, mat=m['latao'])
    sphere('manivela_cabo', 0.022, (0.28, 0.0, 0.17), m['preto'], 10, 6)
    for k in range(4):
        box(f'friso_{k}', (0.005, 0.3, 0.004), (-0.18 + k * 0.12, 0.0, 0.101), m['latao'], 0)
    return r


def candelabro(m):
    r = begin_item('candelabro', CTX['bcol'])
    lathe('base', [(0, 0), (0.08, 0), (0.08, 0.01), (0.05, 0.03), (0.02, 0.06), (0.015, 0.25), (0.025, 0.27), (0.018, 0.29), (0, 0.29)], (0, 0, 0), m['latao'], 16)
    pos = [(0, 0.0, 0.29)]
    for sx in (-1, 1):
        for k, rr in enumerate((0.09, 0.17)):
            x = sx * rr
            z = 0.33 + 0.02 * k
            tube(f'braco_{sx}_{k}', [(0, 0, 0.2), (x * 0.5, 0, 0.17), (x, 0, 0.22), (x, 0, z)], 0.006, mat=m['latao'])
            pos.append((x, 0, z))
    for i, (x, y, z) in enumerate(pos):
        if i == 0:
            z = 0.29
        lathe(f'copo_{i}', [(0, 0), (0.014, 0), (0.028, 0.02), (0.026, 0.028), (0, 0.028)], (x, y, z), m['latao'], 12)
        h = 0.12 + 0.02 * (i % 2)
        cyl(f'vela_{i}', 0.012, h, (x, y, z + 0.02), m['cera'], 10, bev=0.002)
        sphere(f'chama_{i}', 0.009, (x, y, z + 0.02 + h + 0.012), m['chama'], 8, 6, (1, 1, 1.8))
    return r


def espelho_oval(m):
    r = begin_item('espelho_oval', CTX['bcol'])
    A, B = 0.32, 0.46
    pts_o = [((A + 0.06) * math.cos(t), (B + 0.06) * math.sin(t)) for t in [i * math.tau / 32 for i in range(32)]]
    pts_i = [(A * math.cos(t), B * math.sin(t)) for t in [i * math.tau / 32 for i in range(32)]]
    extrude_profile('fundo', pts_o, 0.03, (0, 0, B + 0.06), m['mogno'], (P / 2, 0, 0), bev=0.01)
    tube('moldura', [((A + 0.03) * math.cos(t), -0.035, B + 0.06 + (B + 0.03) * math.sin(t)) for t in [i * math.tau / 32 for i in range(32)]], 0.03, mat=m['latao'], res=2, closed=True, bez=False)
    extrude_profile('espelho', pts_i, 0.004, (0, -0.03, B + 0.06), m['espelho'], (P / 2, 0, 0), bev=0)
    for k in range(5):
        a = P / 2 + (k - 2) * 0.18
        sphere(f'ornamento_{k}', 0.02, ((A + 0.07) * math.cos(a), -0.04, B + 0.06 + (B + 0.07) * math.sin(a)), m['latao'], 8, 6)
    cord('arame', (-0.15, 0.0, 2 * B + 0.05), (0.0, 0.0, 2 * B + 0.2), 0.003, mat=m['latao'])
    cord('arame2', (0.15, 0.0, 2 * B + 0.05), (0.0, 0.0, 2 * B + 0.2), 0.003, mat=m['latao'])
    return r


def barril_mesa(m):
    r = begin_item('barril_mesa', CTX['bcol'])
    H = 0.95
    pr = [(0, 0.03), (0.27, 0.03), (0.3, H * 0.25), (0.315, H * 0.5), (0.3, H * 0.75), (0.27, H - 0.06), (0, H - 0.06)]
    lathe('barril', pr, (0, 0, 0), m['barril'], 24, sharp=None)
    n = 20
    for i in range(n):
        a = i * math.tau / n
        box(f'junta_{i}', (0.004, 0.004, H * 0.8), (0.316 * math.cos(a), 0.316 * math.sin(a), H * 0.47), m['preto'], 0, rot=(0, 0, a))
    for k, (z, rr) in enumerate(((0.1, 0.28), (0.3, 0.31), (0.65, 0.31), (0.85, 0.28))):
        torus(f'aro_{k}', rr + 0.004, 0.012, (0, 0, z), m['ferro'], 24, 4, scale=(1, 1, 1.6))
    cyl('tampo', 0.42, 0.05, (0, 0, H - 0.06), m['carvalho'], 28, bev=0.012, seg=2)
    torus('borda', 0.42, 0.008, (0, 0, H - 0.035), m['ferro'], 28, 4)
    return r


def poste_luminaria(m):
    r = begin_item('poste_luminaria', CTX['bcol'])
    lathe('base', [(0, 0), (0.18, 0), (0.18, 0.04), (0.14, 0.08), (0.12, 0.2), (0.08, 0.26), (0.06, 0.4), (0, 0.4)], (0, 0, 0), m['ferro'], 16)
    lathe('coluna', [(0, 0), (0.055, 0), (0.045, 0.1), (0.04, 1.4), (0.05, 1.45), (0.05, 1.5), (0.04, 1.55), (0, 1.55)], (0, 0, 0.4), m['ferro'], 14)
    for i in range(8):
        a = i * math.tau / 8
        box(f'canelura_{i}', (0.008, 0.008, 1.2), (0.042 * math.cos(a), 0.042 * math.sin(a), 1.15), m['ferro'], 0.002)
    for sx in (-1, 1):
        tube(f'braco_{sx}', [(0, 0, 1.85), (sx * 0.12, 0, 1.9), (sx * 0.2, 0, 1.98), (sx * 0.2, 0, 2.02)], 0.014, mat=m['ferro'])
        cyl(f'bocal_{sx}', 0.04, 0.04, (sx * 0.2, 0, 2.02), m['ferro'], 12, bev=0.004)
        sphere(f'globo_{sx}', 0.11, (sx * 0.2, 0, 2.16), m['luz'], 16, 10)
    lathe('remate', [(0, 0), (0.05, 0), (0.02, 0.1), (0, 0.16)], (0, 0, 1.95), m['ferro'], 12)
    return r


ITENS = [
    ('balcao_pub', balcao_pub, 5000, 1024),
    ('torre_chope', torre_chope, 2000, 512),
    ('barra_torneiras', barra_torneiras, 2000, 512),
    ('porta_tacas', porta_tacas, 2000, 512),
    ('estante_bebidas', estante_bebidas, 5000, 1024),
    ('banqueta_pub', banqueta_pub, 2000, 512),
    ('luminaria_prismatica', luminaria_prismatica, 2000, 256),
    ('caixa_registradora', caixa_registradora, 2000, 512),
    ('candelabro', candelabro, 800, 256),
    ('espelho_oval', espelho_oval, 800, 512),
    ('barril_mesa', barril_mesa, 2000, 512),
    ('poste_luminaria', poste_luminaria, 2000, 512),
]
