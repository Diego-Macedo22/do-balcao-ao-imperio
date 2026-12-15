import math, random
from lib import *
from lib import _new, _from_bm
import bmesh
from common import steel, brass, black_metal, ceramic, mason_jar, cord, bulb
import lib as _lib


def box(name, size, loc=(0, 0, 0), mat=None, bev=0.006, seg=1, rot=(0, 0, 0), parent=None):
    return _lib.box(name, size, loc, mat, bev, seg, rot, parent)


def cyl(name, r, h, loc=(0, 0, 0), mat=None, verts=16, r2=None, bev=0.004, seg=1, rot=(0, 0, 0), parent=None, caps=True):
    return _lib.cyl(name, r, h, loc, mat, verts, r2, bev, seg, rot, parent, caps)

P = math.pi
T = '/home/user/bw/tex/'


def M():
    return {
        'carvalho': wood('Carvalho', '#d1a46b', '#94643a', 'X', 14.0, 0.5),
        'carvalho_v': wood('Carvalho vertical', '#d1a46b', '#94643a', 'Z', 14.0, 0.5),
        'nogueira': wood('Nogueira', '#86573a', '#4a2d1b', 'X', 16.0, 0.45),
        'creme': noisy('Pintura creme', '#efe8da', '#e2d9c6', 30, 0.55, bump=0.01),
        'latao': plain('Latão escovado', '#c99a52', 0.3, 1.0),
        'inox': steel(),
        'ferro': noisy('Ferro fundido', '#2e2d2c', '#1b1a19', 25, 0.65, 0.6),
        'pao': noisy('Crosta dourada', '#dba25a', '#93561f', 9, 0.7, bump=0.2),
        'pao_esc': noisy('Crosta escura', '#a86a33', '#5c3317', 9, 0.7, bump=0.2),
        'pao_claro': noisy('Crosta clara', '#e9c58a', '#c18a4a', 9, 0.7, bump=0.2),
        'farinha': noisy('Farinha', '#f3ece0', '#d8c3a0', 40, 0.9),
        'vime': rattan('Vime', '#caa46c', '#7f5a30'),
        'tijolo': brick('Tijolo forno', '#a8573a', '#7e3b27', '#cdbfac', 5.0),
        'tijolo_esc': brick('Tijolo fuligem', '#6a3a2c', '#4a281e', '#8f8274', 5.0),
        'brasa': emit('Brasa', '#ff8a3a', 5),
        'vidro': glass('Vidro'),
        'opal': emit('Globo opal', '#fff0d2', 4),
        'kraft': image_mat('Papel kraft', T + 'pad_kraft.png', 0.85),
        'lousa': image_mat('Lousa padaria', T + 'pad_lousa.png', 0.9),
        'etiq': image_mat('Etiquetas', T + 'pad_etiquetas.png', 0.9),
        'rotulo': image_mat('Rótulos potes', T + 'pad_rotulos.png', 0.7),
        'cafe': noisy('Grãos de café', '#5a341d', '#24140b', 80, 0.5, bump=0.3),
        'cacau': noisy('Cacau', '#6b3f26', '#3b2114', 50, 0.8),
        'aveia': noisy('Aveia', '#e6d2a6', '#b79a64', 60, 0.85),
        'acucar': noisy('Açúcar', '#faf7f0', '#e8e1d2', 90, 0.6),
        'chantilly': noisy('Chantilly', '#fbf6ea', '#ecdcc0', 25, 0.5),
        'choc': noisy('Chocolate', '#5b3320', '#2f190e', 18, 0.35, bump=0.1),
        'massa': noisy('Massa de bolo', '#f1d496', '#d9aa5c', 30, 0.8),
        'morango': noisy('Morango', '#d6332b', '#9c1a18', 30, 0.35),
        'rosa': plain('Cobertura rosa', '#f2a9b9', 0.4),
        'limao': plain('Cobertura limão', '#f3d76a', 0.4),
        'porcelana': ceramic('#f6f2ea', 'Porcelana'),
        'preto': plain('Preto fosco', '#1e1e1f', 0.5),
        'tecido': noisy('Pano de linho', '#e8dfcc', '#c8b898', 70, 0.9),
    }


def loaf(name, kind, loc, s, rot=(0, 0, 0), mat=None, parent=None, seg=10):
    if kind == 'boule':
        o = sphere(name, 1, loc, mat, seg, 6, (s, s, s * 0.62), rot, parent)
    elif kind == 'batard':
        o = sphere(name, 1, loc, mat, seg, 6, (s * 1.7, s, s * 0.6), rot, parent)
    elif kind == 'baguete':
        L = s * 2.4
        R = s * 0.3
        pr = [(0, -L)] + [(R * math.sin(a), -L + R * 1.6 * (1 - math.cos(a))) for a in (0.5, 1.0, 1.4)] + [(R, -L * 0.5), (R * 1.04, 0), (R, L * 0.5)] + [(R * math.sin(a), L - R * 1.6 * (1 - math.cos(a))) for a in (1.4, 1.0, 0.5)] + [(0, L)]
        o = lathe(name, pr, loc, mat, 8, rot, parent, sharp=None)
    elif kind == 'croissant':
        g = group(name, loc, rot, parent)
        for k, (a, sc) in enumerate(((-0.9, 0.55), (-0.45, 0.85), (0, 1.0), (0.45, 0.85), (0.9, 0.55))):
            sphere(f'{name}_{k}', s * 0.42 * sc, (math.sin(a) * s * 0.7, -math.cos(a) * s * 0.45 + s * 0.3, s * 0.2 * sc), mat, 7, 4, (1.15, 0.9, 0.75), (0, 0, a), g)
        return g
    else:
        o = sphere(name, 1, loc, mat, 8, 5, (s, s, s * 0.7), rot, parent)
    return o


def basket(name, loc, r, h, parent=None, m=None):
    g = group(name, loc, parent=parent)
    lathe(name + '_cesto', [(0, 0), (r * 0.82, 0), (r, h), (r * 1.06, h), (r * 1.04, h + 0.012), (r * 0.94, h + 0.006), (r * 0.78, 0.012), (0, 0.012)], (0, 0, 0), m['vime'], 20, parent=g)
    return g


def estante_paes(m):
    r = begin_item('estante_paes', CTX['bcol'])
    W, D, H = 1.5, 0.45, 2.1
    box('lat_e', (0.04, D, H), (-W / 2 + 0.02, 0, H / 2), m['carvalho_v'], 0.006)
    box('lat_d', (0.04, D, H), (W / 2 - 0.02, 0, H / 2), m['carvalho_v'], 0.006)
    box('fundo', (W - 0.04, 0.02, H - 0.1), (0, D / 2 - 0.01, H / 2 + 0.05), m['nogueira'], 0)
    box('topo', (W + 0.06, D + 0.04, 0.05), (0, 0.0, H - 0.025), m['carvalho'], 0.008)
    box('cornija', (W + 0.1, 0.06, 0.08), (0, -D / 2 - 0.01, H - 0.07), m['carvalho'], 0.01)
    box('rodape', (W, 0.03, 0.1), (0, -D / 2 + 0.03, 0.05), m['nogueira'], 0.004)
    box('armario', (W - 0.08, D - 0.04, 0.62), (0, 0.0, 0.41), m['creme'], 0.004)
    for i, x in enumerate((-0.35, 0.35)):
        box(f'porta_{i}', (0.68, 0.025, 0.54), (x, -D / 2 + 0.015, 0.41), m['creme'], 0.006)
        box(f'almofada_{i}', (0.54, 0.012, 0.40), (x, -D / 2 + 0.001, 0.41), m['creme'], 0.01, 3)
        cyl(f'puxador_{i}', 0.012, 0.025, (x + (0.28 if i == 0 else -0.28), -D / 2 - 0.012, 0.45), m['latao'], 12, rot=(P / 2, 0, 0), bev=0.003)
    box('bancada', (W - 0.04, D + 0.02, 0.04), (0, -0.01, 0.74), m['carvalho'], 0.008)
    niveis = [0.98, 1.3, 1.62, 1.92]
    rnd = random.Random(11)
    for k, z in enumerate(niveis):
        incl = -0.14
        s = group(f'prat_{k}', (0, 0, z), (incl, 0, 0))
        box(f'tabua_{k}', (W - 0.08, D - 0.05, 0.03), (0, 0, 0), m['carvalho'], 0.006, parent=s)
        box(f'beiral_{k}', (W - 0.08, 0.022, 0.06), (0, -D / 2 + 0.035, 0.03), m['carvalho'], 0.005, parent=s)
        box(f'etiq_{k}', (0.5, 0.004, 0.045), (rnd.uniform(-0.4, 0.4), -D / 2 + 0.022, 0.03), m['preto'], 0, parent=s)
        if k == 0:
            for j, x in enumerate((-0.45, 0.0, 0.45)):
                b = basket(f'cesto_{k}_{j}', (x, 0.0, 0.015), 0.16, 0.12, s, m)
                for q in range(4):
                    a = q * P / 2 + rnd.uniform(-0.3, 0.3)
                    loaf(f'pao_c{j}_{q}', 'roll', (0.07 * math.cos(a), 0.07 * math.sin(a), 0.12), 0.05, (0, 0, a), m['pao'] if q % 2 else m['pao_claro'], b, 10)
        else:
            x = -W / 2 + 0.16
            while x < W / 2 - 0.15:
                kind = rnd.choice(['boule', 'batard', 'batard', 'boule'])
                sz = rnd.uniform(0.07, 0.09)
                mt = rnd.choice([m['pao'], m['pao_esc'], m['pao_claro']])
                loaf(f'pao_{k}_{x:.2f}', kind, (x, rnd.uniform(-0.04, 0.06), 0.015 + sz * 0.55), sz, (0, 0, rnd.uniform(-0.3, 0.3)), mt, s)
                x += sz * (3.2 if kind == 'batard' else 2.2) + 0.02
    cesta = basket('cesta_bag', (0.45, -0.02, 0.76), 0.13, 0.2, None, m)
    for q in range(5):
        a = q * 1.2
        loaf(f'bag_{q}', 'baguete', (0.04 * math.cos(a), 0.04 * math.sin(a), 0.32), 0.1, (rnd.uniform(-0.18, 0.18), rnd.uniform(-0.18, 0.18), 0), m['pao'], cesta)
    plane('pano', 0.36, 0.3, (-0.4, -0.05, 0.762), m['tecido'], (0, 0, 0.1))
    for q in range(3):
        loaf(f'pao_banc_{q}', 'boule', (-0.5 + q * 0.16, -0.05, 0.8), 0.07, (0, 0, q), m['pao_esc'])
    return r


def vitrine_bolos(m):
    r = begin_item('vitrine_bolos', CTX['bcol'])
    W, D = 1.6, 0.72
    h0 = 0.82
    box('corpo', (W, D - 0.06, h0 - 0.1), (0, 0.03, (h0 - 0.1) / 2 + 0.08), m['creme'], 0.006)
    box('rodape', (W - 0.04, D - 0.12, 0.08), (0, 0.05, 0.04), m['nogueira'], 0.004)
    n = 14
    for i in range(n):
        x = -W / 2 + 0.04 + i * (W - 0.08) / (n - 1)
        box(f'ripa_{i}', (0.075, 0.014, h0 - 0.22), (x, -D / 2 + 0.03, 0.08 + (h0 - 0.22) / 2 + 0.02), m['creme'], 0.004)
    box('tampo', (W + 0.04, D + 0.02, 0.04), (0, 0.0, h0 - 0.02), m['carvalho'], 0.008)
    box('base_frio', (W - 0.08, D - 0.16, 0.02), (0, 0.04, h0 + 0.01), m['inox'], 0.003)
    for sx in (-1, 1):
        box(f'lateral_vidro_{sx}', (0.012, D - 0.14, 0.38), (sx * (W / 2 - 0.05), 0.04, h0 + 0.19), m['vidro'], 0)
    prof = []
    R = 0.36
    for i in range(10):
        a = P / 2 * i / 9
        prof.append((0.04 - R + R * math.cos(a) + 0.0, h0 + R * math.sin(a) * 1.05))
    bm = bmesh.new()
    rows = []
    for (y, z) in prof:
        rows.append([bm.verts.new((x, y - 0.0, z)) for x in (-W / 2 + 0.05, W / 2 - 0.05)])
    for a, b in zip(rows[:-1], rows[1:]):
        bm.faces.new((a[0], a[1], b[1], b[0]))
    gv = _new('vidro_curvo', _from_bm(bm, 'vidro_curvo'), (0, -D / 2 + 0.36, 0), (0, 0, 0), None, m['vidro'])
    solidify(gv, 0.006)
    box('vidro_topo', (W - 0.1, 0.34, 0.01), (0, 0.13, h0 + 0.38), m['vidro'], 0)
    box('perfil_topo', (W - 0.08, 0.03, 0.025), (0, -0.03, h0 + 0.385), m['latao'], 0.004)
    box('perfil_tras', (W - 0.08, 0.025, 0.04), (0, D / 2 - 0.04, h0 + 0.38), m['latao'], 0.004)
    box('prateleira', (W - 0.14, 0.3, 0.01), (0, 0.14, h0 + 0.2), m['vidro'], 0)
    for sx in (-1, 1):
        cyl(f'suporte_{sx}', 0.008, 0.19, (sx * (W / 2 - 0.12), 0.26, h0 + 0.01), m['latao'], 10, bev=0)
    rnd = random.Random(3)
    bolos = [('choc', 'chantilly'), ('chantilly', 'morango'), ('massa', 'rosa'), ('choc', 'choc'), ('massa', 'limao')]
    for i, (b1, b2) in enumerate(bolos[:4]):
        x = -0.58 + i * 0.39
        y = -0.12
        z0 = h0 + 0.02
        cyl(f'prato_{i}', 0.12, 0.012, (x, y, z0), m['porcelana'], 20, bev=0.003)
        cyl(f'bolo_{i}', 0.1, 0.09, (x, y, z0 + 0.012), m[b1], 20, bev=0.008)
        cyl(f'cobertura_{i}', 0.102, 0.02, (x, y, z0 + 0.09), m[b2], 20, bev=0.008)
        for k in range(7):
            a = k * math.tau / 7
            sphere(f'enfeite_{i}_{k}', 0.015, (x + 0.075 * math.cos(a), y + 0.075 * math.sin(a), z0 + 0.118), m['morango' if b2 != 'morango' else 'chantilly'], 6, 4)
    for i in range(6):
        x = -0.6 + i * 0.24
        z1 = h0 + 0.215
        lathe(f'cupcake_{i}', [(0, 0), (0.032, 0), (0.04, 0.045), (0, 0.045)], (x, 0.14, z1), m['massa'] if i % 2 else m['choc'], 10)
        sphere(f'creme_{i}', 0.038, (x, 0.14, z1 + 0.055), m['rosa'] if i % 3 == 0 else m['chantilly'], 10, 5, (1, 1, 0.75))
    for i in range(3):
        x = -0.5 + i * 0.5
        box(f'bandeja_{i}', (0.3, 0.16, 0.012), (x, 0.0, h0 + 0.205), m['carvalho'], 0.003)
        for k in range(4):
            loaf(f'croissant_{i}_{k}', 'croissant', (x - 0.1 + k * 0.066, -0.01, h0 + 0.225), 0.035, (0, 0, 0.4), m['pao'])
    return r


def forno_lastro(m):
    r = begin_item('forno_lastro', CTX['bcol'])
    W, D, H = 1.2, 0.9, 1.75
    box('base', (W, D, 0.55), (0, 0, 0.275), m['tijolo'], 0.01)
    box('soleira', (W + 0.06, D + 0.06, 0.06), (0, -0.0, 0.58), m['carvalho'], 0.008)
    pts = [(-W / 2, 0), (W / 2, 0), (W / 2, 0.95), (-W / 2, 0.95)]
    box('corpo', (W, D, 0.95), (0, 0, 0.61 + 0.475), m['tijolo'], 0.01)
    abert_w = 0.6
    arc_n = 9
    for i in range(arc_n):
        a = P * i / (arc_n - 1)
        x = math.cos(a) * (abert_w / 2 + 0.06)
        z = 0.86 + math.sin(a) * 0.3
        box(f'aduela_{i}', (0.09, 0.05, 0.13), (x, -D / 2 - 0.02, z), m['tijolo_esc'], 0.008, rot=(0, -(a - P / 2), 0))
    box('boca_fundo', (abert_w, 0.03, 0.26), (0, -D / 2 - 0.005, 0.79), m['preto'], 0)
    bm = bmesh.new()
    vs = []
    for i in range(13):
        a = P * i / 12
        vs.append(bm.verts.new((math.cos(a) * abert_w / 2, 0, 0.92 + math.sin(a) * 0.22)))
    c = bm.verts.new((0, 0, 0.92))
    for a, b in zip(vs[:-1], vs[1:]):
        bm.faces.new((c, b, a))
    _new('boca_arco', _from_bm(bm, 'boca_arco'), (0, -D / 2 - 0.018, 0), (0, 0, 0), None, m['preto'])
    box('porta', (abert_w * 0.92, 0.03, 0.3), (0, -D / 2 - 0.045, 0.78), m['ferro'], 0.008)
    box('visor', (0.22, 0.01, 0.07), (0, -D / 2 - 0.062, 0.8), m['brasa'], 0.002)
    tube('alca', [(-0.18, -D / 2 - 0.06, 0.9), (-0.18, -D / 2 - 0.12, 0.9), (0.18, -D / 2 - 0.12, 0.9), (0.18, -D / 2 - 0.06, 0.9)], 0.01, mat=m['latao'], bez=False)
    for sx in (-1, 1):
        cyl(f'dobradica_{sx}', 0.015, 0.04, (sx * 0.27, -D / 2 - 0.05, 0.74), m['ferro'], 10, rot=(0, 0, 0), bev=0.002)
    box('moldura_pedra', (W + 0.04, D + 0.04, 0.08), (0, 0, 1.6), m['farinha'], 0.012)
    lathe('coifa', [(0.46, 0), (0.46, 0.04), (0.2, 0.14), (0.2, 0.15), (0, 0.15)], (0, 0, 1.64), m['ferro'], 4, rot=(0, 0, P / 4))
    cyl('chamine', 0.12, 0.25, (0, 0, 1.78), m['ferro'], 16, bev=0.004)
    box('pa_cabo', (0.03, 0.03, 1.1), (W / 2 + 0.05, -D / 2 + 0.1, 0.62 + 0.55), m['carvalho'], 0.004, rot=(0, 0.1, 0))
    box('pa', (0.22, 0.004, 0.26), (W / 2 + 0.11, -D / 2 + 0.1, 1.78), m['carvalho'], 0.002, rot=(0, 0.1, 0))
    for i in range(5):
        box(f'lenha_{i}', (0.5, 0.08, 0.08), (0, -0.25 + i * 0.12, 0.62 + 0.0), m['nogueira'], 0.01, rot=(0, 0, 0))
    return r


def vitrine_latao(m):
    r = begin_item('vitrine_latao', CTX['bcol'])
    W, D, H = 0.66, 0.34, 0.34
    box('base', (W, D, 0.035), (0, 0, 0.0175), m['nogueira'], 0.006)
    box('bandeja', (W - 0.04, D - 0.04, 0.008), (0, 0, 0.039), m['carvalho'], 0.002)
    for sx in (-1, 0, 1):
        x = sx * (W / 2 - 0.012)
        pts = []
        for i in range(8):
            a = P / 2 * i / 7
            pts.append((x, D / 2 - 0.02 - (D - 0.04) * math.cos(a) * 0.95, 0.035 + (H - 0.05) * math.sin(a)))
        pts = [(x, D / 2 - 0.02 - (D - 0.04) * 0.95, 0.035)] + pts[1:] + [(x, D / 2 - 0.02, H - 0.015)]
        tube(f'arco_{sx}', pts, 0.006, mat=m['latao'], bez=False)
    tube('trilho_topo', [(-W / 2 + 0.012, D / 2 - 0.02, H - 0.015), (W / 2 - 0.012, D / 2 - 0.02, H - 0.015)], 0.006, mat=m['latao'], bez=False)
    tube('trilho_base', [(-W / 2 + 0.012, -D / 2 + 0.02, 0.04), (W / 2 - 0.012, -D / 2 + 0.02, 0.04)], 0.006, mat=m['latao'], bez=False)
    bm = bmesh.new()
    rows = []
    for i in range(10):
        a = P / 2 * i / 9
        y = D / 2 - 0.02 - (D - 0.04) * math.cos(a) * 0.95
        z = 0.035 + (H - 0.05) * math.sin(a)
        rows.append([bm.verts.new((x, y, z)) for x in (-W / 2 + 0.012, W / 2 - 0.012)])
    for a, b in zip(rows[:-1], rows[1:]):
        bm.faces.new((a[0], a[1], b[1], b[0]))
    _new('cupula', _from_bm(bm, 'cupula'), (0, 0, 0), (0, 0, 0), None, m['vidro'])
    box('vidro_tras', (W - 0.024, 0.004, H - 0.05), (0, D / 2 - 0.02, 0.035 + (H - 0.05) / 2), m['vidro'], 0)
    for sx in (-1, 1):
        box(f'vidro_lado_{sx}', (0.004, D - 0.05, H - 0.07), (sx * (W / 2 - 0.014), 0.01, 0.035 + (H - 0.07) / 2), m['vidro'], 0)
    rnd = random.Random(5)
    for i in range(4):
        loaf(f'croissant_{i}', 'croissant', (-0.24 + i * 0.16, -0.06, 0.06), 0.045, (0, 0, rnd.uniform(-0.4, 0.4)), m['pao'])
    for i in range(3):
        loaf(f'brioche_{i}', 'roll', (-0.18 + i * 0.18, 0.07, 0.068), 0.04, (0, 0, i), m['pao_esc'])
        box(f'plaquinha_{i}', (0.05, 0.004, 0.03), (-0.18 + i * 0.18, -0.13, 0.06), m['farinha'], 0.001, rot=(-0.4, 0, 0))
    return r


def prateleira_trilho(m):
    r = begin_item('prateleira_trilho', CTX['bcol'])
    W, D, H = 1.4, 0.28, 1.4
    for sx in (-1, 1):
        cyl(f'trilho_{sx}', 0.012, H, (sx * (W / 2 - 0.15), 0.1, 0), m['latao'], 14, bev=0)
        cyl(f'base_trilho_{sx}', 0.03, 0.01, (sx * (W / 2 - 0.15), 0.1, 0), m['latao'], 14, bev=0.002)
        cyl(f'flange_{sx}', 0.03, 0.01, (sx * (W / 2 - 0.15), 0.1, H - 0.01), m['latao'], 14, bev=0.002)
    rnd = random.Random(9)
    zs = [0.2, 0.62, 1.04]
    for k, z in enumerate(zs):
        box(f'tabua_{k}', (W, D, 0.035), (0, 0, z), m['carvalho'], 0.008)
        for sx in (-1, 1):
            box(f'mao_f_{k}_{sx}', (0.03, 0.05, 0.08), (sx * (W / 2 - 0.15), 0.11, z - 0.05), m['ferro'], 0.004)
    for i in range(6):
        x = -0.55 + i * 0.22
        lathe(f'pote_{i}', [(0, 0), (0.046, 0), (0.05, 0.01), (0.05, 0.14), (0.04, 0.155), (0.04, 0.165), (0.036, 0.165), (0.036, 0.155), (0.046, 0.14), (0.046, 0.012), (0, 0.01)], (x, -0.01, 0.2175), m['vidro'], 12, sharp=None)
        conteudo = [m['cafe'], m['cacau'], m['aveia'], m['acucar'], m['cafe'], m['cacau']][i]
        cyl(f'conteudo_{i}', 0.044, 0.1, (x, -0.01, 0.23), conteudo, 16, bev=0.002)
        lathe(f'tampa_{i}', [(0, 0), (0.043, 0), (0.045, 0.015), (0.03, 0.03), (0.012, 0.035), (0.016, 0.05), (0, 0.055)], (x, -0.01, 0.38), m['vidro'], 12)
        box(f'rotulo_{i}', (0.05, 0.003, 0.035), (x, -0.061, 0.27), m['rotulo'], 0)
    for i in range(4):
        x = 0.1 + i * 0.13
        box(f'saco_{i}', (0.1, 0.06, 0.2), (x, 0.0, 0.6375 + 0.1), m['kraft'], 0.01)
        box(f'dobra_{i}', (0.1, 0.07, 0.02), (x, 0.0, 0.6375 + 0.2), m['kraft'], 0.004, rot=(0.15, 0, 0))
    box('caixa_madeira', (0.4, 0.22, 0.2), (-0.38, 0.0, 0.6375 + 0.1), m['nogueira'], 0.008)
    for i in range(3):
        x = -0.5 + i * 0.12
        lathe(f'xicara_{i}', [(0, 0), (0.03, 0), (0.042, 0.06), (0.038, 0.06), (0.026, 0.006), (0, 0.006)], (x, 0.02, 1.0575), m['porcelana'], 16)
    lathe('chaleira', [(0, 0), (0.07, 0), (0.08, 0.05), (0.06, 0.13), (0.02, 0.16), (0.03, 0.2), (0, 0.21)], (-0.1, 0.0, 1.0575), m['vidro'], 18)
    box('livro_a', (0.04, 0.18, 0.24), (0.32, 0.02, 1.0575 + 0.12), m['nogueira'], 0.004)
    box('livro_b', (0.04, 0.18, 0.22), (0.37, 0.02, 1.0575 + 0.11), m['creme'], 0.004)
    box('livro_c', (0.035, 0.18, 0.2), (0.415, 0.02, 1.0575 + 0.1), m['tijolo_esc'], 0.004, rot=(0, 0.2, 0))
    return r


def arandela_globo(m):
    r = begin_item('arandela_globo', CTX['bcol'])
    cyl('espelho', 0.05, 0.015, (0, 0.11, 0.0), m['latao'], 20, rot=(P / 2, 0, 0), bev=0.003)
    tube('braco', [(0, 0.1, 0.0), (0, 0.04, 0.0), (0, 0.0, 0.06), (0, 0.0, 0.12)], 0.009, mat=m['latao'])
    cyl('bocal', 0.022, 0.05, (0, 0.0, 0.11), m['latao'], 16, bev=0.003)
    sphere('globo', 0.085, (0, 0.0, 0.235), m['opal'], 16, 10)
    return r


def dispensador_cafe(m):
    r = begin_item('dispensador_cafe', CTX['bcol'])
    box('base', (0.34, 0.24, 0.05), (0, 0, 0.025), m['preto'], 0.008)
    box('pingadeira', (0.3, 0.08, 0.012), (0, -0.09, 0.056), m['inox'], 0.002)
    for i, x in enumerate((-0.085, 0.085)):
        lathe(f'garrafa_{i}', [(0, 0), (0.075, 0), (0.078, 0.008), (0.078, 0.3), (0.072, 0.31), (0, 0.31)], (x, 0.02, 0.05), m['inox'], 24)
        lathe(f'tampa_{i}', [(0, 0), (0.074, 0), (0.07, 0.03), (0.03, 0.05), (0.02, 0.07), (0, 0.072)], (x, 0.02, 0.36), m['preto'], 20)
        box(f'visor_{i}', (0.018, 0.01, 0.2), (x, -0.058, 0.2), m['preto'], 0.003)
        box(f'torneira_{i}', (0.03, 0.05, 0.03), (x, -0.07, 0.11), m['preto'], 0.006)
        cyl(f'bico_{i}', 0.008, 0.03, (x, -0.085, 0.08), m['inox'], 10, bev=0)
    return r


def boleira_bolo(m):
    r = begin_item('boleira_bolo', CTX['bcol'])
    lathe('pe', [(0, 0), (0.07, 0), (0.07, 0.008), (0.025, 0.02), (0.018, 0.09), (0.03, 0.1), (0, 0.1)], (0, 0, 0), m['porcelana'], 18)
    cyl('prato', 0.13, 0.012, (0, 0, 0.1), m['porcelana'], 24, bev=0.003, seg=1)
    cyl('camada1', 0.105, 0.05, (0, 0, 0.112), m['massa'], 20, bev=0.005, seg=1)
    cyl('recheio', 0.106, 0.014, (0, 0, 0.162), m['chantilly'], 20, bev=0, caps=False)
    cyl('camada2', 0.105, 0.045, (0, 0, 0.176), m['massa'], 20, bev=0.005, seg=1)
    cyl('cobertura', 0.104, 0.016, (0, 0, 0.219), m['chantilly'], 20, bev=0.006, seg=1)
    rnd = random.Random(2)
    for k in range(6):
        a = k * math.tau / 6 + rnd.uniform(-0.1, 0.1)
        rr = 0.06 if k else 0.0
        sphere(f'morango_{k}', 0.018, (rr * math.cos(a), rr * math.sin(a), 0.245), m['morango'], 7, 4, (1, 1, 1.3))
    for k in range(8):
        a = k * math.tau / 8
        sphere(f'gota_{k}', 0.013, (0.098 * math.cos(a), 0.098 * math.sin(a), 0.236), m['chantilly'], 6, 3)
    return r


def caixote_baguetes(m):
    r = begin_item('caixote_baguetes', CTX['bcol'])
    W, D, H = 0.46, 0.3, 0.3
    for sx in (-1, 1):
        box(f'cabeceira_{sx}', (0.022, D, H), (sx * (W / 2 - 0.011), 0, H / 2), m['nogueira'], 0.004)
        box(f'alca_{sx}', (0.024, 0.12, 0.03), (sx * (W / 2 - 0.011), 0, H - 0.05), m['preto'], 0.004)
    for side in (-1, 1):
        for k in range(3):
            box(f'ripa_{side}_{k}', (W - 0.044, 0.014, 0.065), (0, side * (D / 2 - 0.007), 0.04 + k * 0.1), m['carvalho'], 0.003)
    box('fundo', (W - 0.044, D - 0.03, 0.014), (0, 0, 0.01), m['carvalho'], 0.002)
    plane('pano', 0.42, 0.3, (0, 0, 0.022), m['tecido'], (0, 0, 0.05))
    rnd = random.Random(4)
    for k in range(7):
        x = -0.15 + (k % 4) * 0.1 + rnd.uniform(-0.01, 0.01)
        y = -0.05 if k < 4 else 0.06
        if k >= 4:
            x += 0.05
        loaf(f'baguete_{k}', 'baguete', (x, y, 0.25), 0.1, (rnd.uniform(-0.25, -0.05) * (1 if k < 4 else -1), rnd.uniform(-0.2, 0.2), 0), m['pao'] if k % 3 else m['pao_claro'])
    box('etiqueta', (0.12, 0.006, 0.06), (0, -D / 2 - 0.004, 0.17), m['etiq'], 0.002)
    return r


def pendente_vidro(m):
    r = begin_item('pendente_vidro', CTX['bcol'])
    Hc = 0.9
    cyl('canopla', 0.06, 0.03, (0, 0, Hc - 0.03), m['latao'], 20, bev=0.004)
    cord('fio', (0, 0, Hc - 0.03), (0, 0, 0.32))
    cyl('soquete', 0.03, 0.06, (0, 0, 0.27), m['latao'], 16, bev=0.004)
    lathe('cupula', [(0.032, 0.3), (0.05, 0.28), (0.09, 0.2), (0.13, 0.08), (0.15, 0.0), (0.146, 0.0), (0.126, 0.08), (0.086, 0.2), (0.046, 0.276), (0.028, 0.296)], (0, 0, 0), m['vidro'], 28)
    bulb('lampada', (0, 0, 0.21), 0.035, mat=m['opal'], kind='edison')
    torus('aro', 0.148, 0.006, (0, 0, 0.0), m['latao'], 32, 6)
    return r


def lousa_balcao(m):
    r = begin_item('lousa_balcao', CTX['bcol'])
    Wd, Hd = 0.26, 0.36
    a = 0.22
    for side, s in ((-1, 'f'), (1, 't')):
        g = group(f'lado_{s}', (0, side * (Hd + 0.03) * math.sin(a), 0), (side * a, 0, 0))
        box(f'moldura_{s}', (Wd + 0.04, 0.018, Hd + 0.04), (0, side * 0.009, Hd / 2 + 0.015), m['carvalho'], 0.004, parent=g)
        if side == -1:
            plane('quadro', Wd, Hd, (0, -0.0195, Hd / 2 + 0.015), m['lousa'], (P / 2, 0, 0), parent=g)
    cyl('dobradica', 0.006, Wd, (-Wd / 2, 0, (Hd + 0.03) * math.cos(a)), m['latao'], 8, rot=(0, P / 2, 0), bev=0)
    return r


def balcao_padaria(m):
    r = begin_item('balcao_padaria', CTX['bcol'])
    W, D, H = 1.5, 0.62, 0.82
    box('corpo', (W - 0.04, D - 0.06, H - 0.12), (0, 0.02, (H - 0.12) / 2 + 0.08), m['creme'], 0.004)
    box('rodape', (W - 0.08, D - 0.14, 0.08), (0, 0.04, 0.04), m['nogueira'], 0.004)
    for i in range(3):
        x = -W / 2 + W / 6 + i * W / 3
        box(f'quadro_{i}', (W / 3 - 0.05, 0.02, H - 0.24), (x, -D / 2 + 0.03, 0.08 + (H - 0.24) / 2 + 0.03), m['creme'], 0.006)
        box(f'almofada_{i}', (W / 3 - 0.15, 0.014, H - 0.36), (x, -D / 2 + 0.022, 0.08 + (H - 0.24) / 2 + 0.03), m['creme'], 0.012, 3)
        for k in range(4):
            box(f'friso_{i}_{k}', (0.012, 0.006, H - 0.38), (x - 0.12 + k * 0.08, -D / 2 + 0.014, 0.08 + (H - 0.24) / 2 + 0.03), m['creme'], 0.002)
    for sx in (-1, 1):
        box(f'pilastra_{sx}', (0.05, 0.05, H - 0.1), (sx * (W / 2 - 0.025), -D / 2 + 0.04, (H - 0.1) / 2 + 0.06), m['creme'], 0.008)
    box('tampo', (W + 0.04, D + 0.02, 0.045), (0, 0.0, H - 0.0225), m['carvalho'], 0.01)
    box('friso_tampo', (W + 0.02, 0.012, 0.03), (0, -D / 2 - 0.004, H - 0.06), m['latao'], 0.003)
    for i in range(4):
        cyl(f'puxador_{i}', 0.01, 0.02, (-0.55 + i * 0.36, D / 2 - 0.0, H - 0.18), m['latao'], 10, rot=(P / 2, 0, 0), bev=0.002)
    return r


ITENS = [
    ('estante_paes', estante_paes, 5000, 1024),
    ('vitrine_bolos', vitrine_bolos, 5000, 1024),
    ('forno_lastro', forno_lastro, 5000, 1024),
    ('vitrine_latao', vitrine_latao, 2000, 512),
    ('prateleira_trilho', prateleira_trilho, 5000, 1024),
    ('arandela_globo', arandela_globo, 2000, 256),
    ('dispensador_cafe', dispensador_cafe, 2000, 512),
    ('boleira_bolo', boleira_bolo, 800, 512),
    ('caixote_baguetes', caixote_baguetes, 2000, 512),
    ('pendente_vidro', pendente_vidro, 2000, 256),
    ('lousa_balcao', lousa_balcao, 800, 512),
    ('balcao_padaria', balcao_padaria, 5000, 1024),
]
