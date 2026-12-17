import math, random
import bmesh
from mathutils import Vector, Matrix, Euler, noise
from lib import begin_item, group, CTX, lathe, plain, wood, tube, cyl as _cyl, sphere, box, bevel
from forma import *
from common import steel

P = math.pi

R_MASSA = 0.16
R_INTERNO = 0.135
Z_TOPO_MASSA = 0.006
R_MOLHO = 0.131
R_QUEIJO = 0.124


def sstep(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def vor(p, s):
    d, pts = noise.voronoi(Vector(p) * s, distance_metric='DISTANCE', exponent=2.5)
    return d[0], d[1]


def anel_lobado(nome, raio_ext, parede, h, lobos=4, amp=0.12, na=64, mat=None, parent=None, disp=None, loc=(0, 0, 0), rot=(0, 0, 0), fase=0.0):
    def build(bm):
        def r(a):
            return raio_ext * (1 + amp * math.cos(lobos * a + fase) + 0.04 * math.sin(7 * a + 1.3))
        anel = []
        for zf in (0.0, h):
            fora = [bm.verts.new((r(a) * math.cos(a), r(a) * math.sin(a), zf)) for a in (i * math.tau / na for i in range(na))]
            dentro = [bm.verts.new(((r(a) - parede) * math.cos(a), (r(a) - parede) * math.sin(a), zf)) for a in (i * math.tau / na for i in range(na))]
            anel.append((fora, dentro))
        (fb, db), (ft, dt) = anel
        for j in range(na):
            k = (j + 1) % na
            bm.faces.new((ft[j], ft[k], dt[k], dt[j]))
            bm.faces.new((fb[j], db[j], db[k], fb[k]))
            bm.faces.new((fb[j], fb[k], ft[k], ft[j]))
            bm.faces.new((db[j], dt[j], dt[k], db[k]))
    return bm_obj(nome, build, mat, loc, rot, parent, disp)


def contorno_extrudado(nome, pts, h, mat=None, parent=None, loc=(0, 0, 0), rot=(0, 0, 0), disp=None, sub=0):
    def build(bm):
        base = [bm.verts.new((x, y, 0.0)) for x, y in pts]
        topo = [bm.verts.new((x, y, h)) for x, y in pts]
        n = len(pts)
        ft = bm.faces.new(topo)
        fb = bm.faces.new(base[::-1])
        for j in range(n):
            k = (j + 1) % n
            bm.faces.new((base[j], base[k], topo[k], topo[j]))
        bmesh.ops.triangulate(bm, faces=[ft, fb])
        if sub:
            bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=sub, use_grid_fill=True)
    return bm_obj(nome, build, mat, loc, rot, parent, disp)


ESTADOS_MASSA = {
    'cru': dict(borda=0.012, claro='#f3e7cf', medio='#ead7b2', escuro='#d9c093', mancha=None, fundo='#e8d6b3'),
    'pronto': dict(borda=0.019, claro='#f0cf8c', medio='#d99a4a', escuro='#9c5a24', mancha='#5a2e14', fundo='#c98b44'),
    'queimado': dict(borda=0.018, claro='#7a4a26', medio='#4a2a16', escuro='#24140b', mancha='#0c0806', fundo='#2e1a0e'),
}


def make_massa_aberta(nome, estado='cru', seed=3, parent=None):
    e = ESTADOS_MASSA[estado]
    rnd = random.Random(seed)
    ph = [rnd.uniform(0, 6) for _ in range(4)]
    g = group(nome, (0, 0, 0), parent=parent)
    jit = lambda a: 0.012 * math.sin(3 * a + ph[0]) + 0.007 * math.sin(7 * a + ph[1])
    b = e['borda']
    t0 = R_INTERNO / R_MASSA

    def top(t, a, x, y):
        inflar = 1 + (0.18 * math.sin(5 * a + ph[2]) + 0.1 * math.sin(11 * a + ph[3]) if estado != 'cru' else 0.06 * math.sin(4 * a))
        borda = b * inflar * sstep(t0 - 0.02, t0 + 0.07, t) * (1 - 0.45 * sstep(0.955, 1.0, t))
        return Z_TOPO_MASSA + max(0.0, borda - Z_TOPO_MASSA) if t > t0 - 0.03 else Z_TOPO_MASSA

    def bot(t, a, x, y):
        return 0.0025 * sstep(0.94, 1.0, t)

    off = Vector((seed * 7.3, 0, 0))

    def disp(co, n):
        if co.z < 0.0015:
            return 0
        if estado == 'cru':
            return fbm(co + off, 60, 3) * 0.0004
        return fbm(co + off, 45, 3) * 0.0007 + max(0, 0.35 - vor(co + off, 70)[0]) * 0.0012 * sstep(t0 * R_MASSA, R_MASSA, math.hypot(co.x, co.y))

    m = polar(nome + '_massa', circle(R_MASSA, jit), top, bot, nr=44, na=200, mat=vmat('Massa ' + estado, 0.7 if estado == 'cru' else 0.55, sss=0.05 if estado == 'cru' else 0.0),
              parent=g, disp=disp, dens=1.0, side=2)
    c1, c2, c3 = lin(e['claro']), lin(e['medio']), lin(e['escuro'])
    cm = lin(e['mancha']) if e['mancha'] else None
    cf = lin(e['fundo'])
    farinha = lin('#fbf8f1')

    def pinta(co, n):
        r = math.hypot(co.x, co.y)
        h = sstep(Z_TOPO_MASSA + 0.001, b * 0.9, co.z)
        v = fbm(co + off, 30, 3)
        if n.z < -0.4:
            c = mixc(cf, c3, sstep(0.1, 0.6, v))
            if cm and vor(co + off, 55)[0] < 0.18:
                c = mixc(c, cm, 0.6)
            return c
        if estado == 'cru':
            c = mixc(c1, c2, 0.4 + v * 0.8)
            c = mixc(c, c3, h * 0.35)
            if fbm(co + off, 260, 2) > 0.32:
                c = mixc(c, farinha, 0.75)
            return c
        dentro = 1 - sstep(R_INTERNO - 0.01, R_INTERNO + 0.006, r)
        c = mixc(c1, c2, sstep(-0.2, 0.5, v) * (1 - dentro * 0.7) + h * 0.5)
        c = mixc(c, c3, sstep(0.35, 0.8, v + h * 0.4) * (1 - dentro))
        if cm and h > 0.3:
            d0 = vor(co + off, 85)[0]
            if d0 < 0.2:
                c = mixc(c, cm, (0.2 - d0) / 0.2 * 0.9)
        if estado == 'pronto' and fbm(co + off, 220, 2) > 0.45:
            c = mixc(c, lin('#f7ecd2'), 0.5)
        return c
    paint(m, pinta)
    return g


def make_massa_bola(nome, seed=5, parent=None):
    g = group(nome, (0, 0, 0), parent=parent)
    off = Vector((seed * 3.0, 0, 0))
    R = 0.066
    H = 0.07

    def top(t, a, x, y):
        return 0.004 + H * max(0.0, 1 - t ** 2.2) ** 0.62

    def bot(t, a, x, y):
        return 0.004 * (1 - max(0.0, 1 - t ** 2) ** 0.5)
    o = polar(nome + '_bola', circle(R, lambda a: 0.02 * math.sin(3 * a + 1) + 0.01 * math.sin(5 * a)), top, bot, nr=20, na=64,
              mat=vmat('Massa crua bola', 0.62, sss=0.08), parent=g, disp=lambda co, n: fbm(co + off, 25, 3) * 0.0012, dens=1.0, side=1)
    c1, c2, c3 = lin('#f4e9d3'), lin('#e9d6b0'), lin('#fbf8f1')
    paint(o, lambda co, n: mixc(mixc(c1, c2, 0.35 + fbm(co + off, 20, 3) * 0.8), c3, 0.7 if fbm(co + off, 160, 2) > 0.3 else 0.0))
    return g


ESTADOS_MOLHO = {
    'cru': dict(a='#c8321f', b='#9e2214', borda='#b52b1a', rough=0.4, coat=0.2),
    'pronto': dict(a='#a3281a', b='#6e170d', borda='#5a2410', rough=0.4, coat=0.2),
}


def make_molho(nome, estado='cru', seed=8, parent=None):
    e = ESTADOS_MOLHO[estado]
    g = group(nome, (0, 0, 0), parent=parent)
    off = Vector((seed * 5.1, 0, 0))
    jit = lambda a: 0.025 * math.sin(6 * a + 0.7) + 0.018 * math.sin(13 * a + 2.1) + 0.01 * math.sin(23 * a)

    def top(t, a, x, y):
        return 0.0006 + 0.0013 * max(0.0, 1 - t ** 5) ** 0.6

    o = polar(nome + '_molho', circle(R_MOLHO, jit), top, flat_z(0.0), nr=24, na=140, mat=vmat('Molho de tomate ' + estado, e['rough'], coat=e['coat']), parent=g,
              disp=lambda co, n: fbm(co + off, 70, 3) * 0.0003 if n.z > 0.5 else 0, dens=1.2)
    ca, cb, cbr = lin(e['a']), lin(e['b']), lin(e['borda'])
    erva = lin('#3d4a1c')

    def pinta(co, n):
        r = math.hypot(co.x, co.y)
        c = mixc(ca, cb, sstep(-0.3, 0.5, fbm(co + off, 22, 3) + 0.3 * math.sin(r * 160)))
        c = mixc(c, cbr, sstep(R_MOLHO * 0.82, R_MOLHO * 0.98, r) * 0.8)
        if fbm(co + off * 2, 420, 2) > 0.5:
            c = mixc(c, erva, 0.7)
        if estado == 'cru' and fbm(co + off, 90, 2) > 0.38:
            c = mixc(c, lin('#e05a3a'), 0.4)
        return c
    paint(o, pinta)
    return g


def campo_tiras(seed=11, n=420, raio=R_QUEIJO * 0.94):
    rnd = random.Random(seed)
    tiras = []
    for _ in range(n):
        a = rnd.uniform(0, math.tau)
        d = raio * math.sqrt(rnd.random())
        cx, cy = d * math.cos(a), d * math.sin(a)
        ang = rnd.uniform(0, P)
        L = rnd.uniform(0.010, 0.019)
        w = rnd.uniform(0.0018, 0.0026)
        hh = rnd.uniform(0.0022, 0.0034)
        dx, dy = math.cos(ang) * L / 2, math.sin(ang) * L / 2
        tiras.append((cx - dx, cy - dy, cx + dx, cy + dy, w, hh, rnd.random()))
    cel = 0.012
    grade = {}
    for i, s in enumerate(tiras):
        for gx in range(int(math.floor((min(s[0], s[2]) - s[4]) / cel)), int(math.floor((max(s[0], s[2]) + s[4]) / cel)) + 1):
            for gy in range(int(math.floor((min(s[1], s[3]) - s[4]) / cel)), int(math.floor((max(s[1], s[3]) + s[4]) / cel)) + 1):
                grade.setdefault((gx, gy), []).append(i)

    def consulta(x, y):
        melhor, qual = 0.0, None
        for i in grade.get((int(math.floor(x / cel)), int(math.floor(y / cel))), []):
            x1, y1, x2, y2, w, hh, k = tiras[i]
            vx, vy = x2 - x1, y2 - y1
            t = max(0.0, min(1.0, ((x - x1) * vx + (y - y1) * vy) / (vx * vx + vy * vy)))
            d = math.hypot(x - (x1 + t * vx), y - (y1 + t * vy))
            if d < w:
                hgt = hh * math.sqrt(1 - (d / w) ** 2) * (0.75 + 0.25 * k)
                if hgt > melhor:
                    melhor, qual = hgt, k
        return melhor, qual
    return consulta


def make_queijo_cru(nome, seed=11, parent=None):
    g = group(nome, (0, 0, 0), parent=parent)
    campo = campo_tiras(seed)
    jit = lambda a: 0.04 * math.sin(5 * a + 1.1) + 0.03 * math.sin(9 * a + 0.4)

    def top(t, a, x, y):
        h, k = campo(x, y)
        return 0.0006 * (1 - t ** 6) + h

    o = polar(nome + '_queijo', circle(R_QUEIJO, jit), top, flat_z(0.0), nr=40, na=200, mat=vmat('Queijo ralado', 0.55, sss=0.12), parent=g, dens=1.0)
    c1, c2, c3, base = lin('#fbf6e6'), lin('#f1e4bf'), lin('#e2cf98'), lin('#d8c48c')

    def pinta(co, n):
        h, k = campo(co.x, co.y)
        if h <= 0.0002:
            return base
        c = mixc(c1, c2, k)
        return mixc(c3, c, sstep(0.0004, 0.0022, h))
    paint(o, pinta)
    return g


ESTADOS_QUEIJO = {
    'pronto': dict(a='#f3cf7a', b='#e8b04f', bolha='#c98838', escura='#8e4f1e', rough=0.3, coat=0.45),
    'queimado': dict(a='#7c4c22', b='#5a3214', bolha='#2a170a', escura='#0f0a06', rough=0.55, coat=0.1),
}


def make_queijo_derretido(nome, estado='pronto', seed=13, parent=None):
    e = ESTADOS_QUEIJO[estado]
    g = group(nome, (0, 0, 0), parent=parent)
    off = Vector((seed * 4.3, 0, 0))
    jit = lambda a: 0.03 * math.sin(7 * a + 0.3) + 0.022 * math.sin(12 * a + 1.9) + 0.012 * math.sin(19 * a)
    Rd = R_QUEIJO * 1.06

    def top(t, a, x, y):
        return 0.0007 + 0.0016 * max(0.0, 1 - t ** 4) ** 0.5

    def disp(co, n):
        if n.z < 0.5:
            return 0
        d0 = vor(co + off, 60)[0]
        return fbm(co + off, 40, 3) * 0.0004 + max(0.0, 0.25 - d0) * 0.003
    o = polar(nome + '_queijo', circle(Rd, jit), top, flat_z(0.0), nr=36, na=200, mat=vmat('Queijo derretido ' + estado, e['rough'], coat=e['coat'], sss=0.1), parent=g, disp=disp, dens=1.1)
    ca, cb, cbo, ce = lin(e['a']), lin(e['b']), lin(e['bolha']), lin(e['escura'])

    def pinta(co, n):
        v = fbm(co + off, 28, 4)
        c = mixc(ca, cb, sstep(-0.2, 0.45, v))
        d0 = vor(co + off, 60)[0]
        if d0 < 0.25:
            c = mixc(c, cbo, (0.25 - d0) / 0.25)
            if d0 < 0.09:
                c = mixc(c, ce, (0.09 - d0) / 0.09 * 0.8)
        r = math.hypot(co.x, co.y)
        c = mixc(c, cbo, sstep(Rd * 0.9, Rd, r) * 0.5)
        return c
    paint(o, pinta)
    return g


def make_calabresa_rodela(nome, estado='cru', seed=21, parent=None):
    g = group(nome, (0, 0, 0), parent=parent)
    R = 0.0125
    off = Vector((seed * 2.7, 0, 0))
    copo = 0.0 if estado == 'cru' else 0.0016

    def top(t, a, x, y):
        return 0.0034 * (1 - 0.35 * sstep(0.85, 1.0, t)) + copo * t * t

    def bot(t, a, x, y):
        return copo * t * t + 0.0008 * sstep(0.85, 1.0, t)
    o = polar(nome + '_rodela', circle(R, lambda a: 0.03 * math.sin(3 * a + seed)), top, bot, nr=8, na=28, mat=vmat('Calabresa ' + estado, 0.45 if estado == 'cru' else 0.3, coat=0.2 if estado == 'cru' else 0.5),
              parent=g, dens=1.0, side=1)
    if estado == 'cru':
        k1, k2, pele, gord = lin('#c4554a'), lin('#a63c33'), lin('#5c1d14'), lin('#f1d3c2')
    else:
        k1, k2, pele, gord = lin('#9c3424'), lin('#7a2416'), lin('#3a110a'), lin('#d9a27c')

    def pinta(co, n):
        r = math.hypot(co.x, co.y) / R
        if r > 0.86 or abs(n.z) < 0.45:
            return pele
        c = mixc(k1, k2, 0.5 + fbm(co + off, 260, 2))
        if vor(co + off, 900)[0] < 0.25:
            c = mixc(c, gord, 0.85)
        if estado == 'pronto':
            c = mixc(c, pele, sstep(0.6, 0.86, r) * 0.6)
        return c
    paint(o, pinta)
    return g


def make_calabresa_gomo(nome, parent=None):
    g = group(nome, (0, 0, 0), parent=parent)
    Ra = 0.075
    rr = 0.0165
    n = 28
    a0, a1 = -P * 0.42, P * 0.42
    caminho = []
    for i in range(n):
        u = i / (n - 1)
        a = a0 + (a1 - a0) * u
        s = math.sqrt(max(0.05, 1 - (2 * u - 1) ** 8))
        caminho.append(((Ra * math.cos(a) - Ra * 0.62, Ra * math.sin(a), rr), (rr * s, rr * s)))
    o = sweep(nome + '_gomo', caminho, circ_prof(14), vmat('Calabresa gomo', 0.38, coat=0.4), parent=g, disp=lambda co, nn: fbm(co, 120, 2) * 0.0005)
    k1, k2, k3 = lin('#8c2a1c'), lin('#6b1d12'), lin('#b5523a')
    paint(o, lambda co, nn: mixc(mixc(k1, k2, 0.5 + fbm(co, 90, 3)), k3, 0.5 if vor(co, 500)[0] < 0.2 else 0))
    for lado, a in (('a', a0), ('b', a1)):
        p = Vector((Ra * math.cos(a) - Ra * 0.62, Ra * math.sin(a), rr))
        tube(nome + '_amarra_' + lado, [tuple(p), tuple(p + Vector((math.cos(a + (-P / 2 if lado == 'a' else P / 2)), math.sin(a + (-P / 2 if lado == 'a' else P / 2)), 0.2)) * 0.012)],
             r=0.0016, mat=plain('Barbante', '#e8dcc0', 0.8), res=4, parent=g)
    return g


def make_presunto_tira(nome, estado='cru', seed=31, parent=None):
    g = group(nome, (0, 0, 0), parent=parent)
    rnd = random.Random(seed)
    w, d = 0.034, 0.015
    ph = rnd.uniform(0, 6)
    enrolar = 0.0 if estado == 'cru' else 0.0018

    def z(x, y):
        return 0.0012 + 0.0016 * math.sin(x * 190 + ph) * (0.6 + 0.4 * math.cos(y * 120)) + 0.0016 + enrolar * (abs(y) / (d / 2)) ** 2

    def mascara(x, y):
        return abs(y) < d / 2 * (1 - 0.15 * math.sin(x * 140 + ph)) and abs(x) < w / 2 * (1 - 0.1 * math.sin(y * 300))
    o = grid_surface(nome + '_tira', w, d, 20, 9, z, vmat('Presunto ' + estado, 0.45, coat=0.15, sss=0.15), parent=g, thick=0.0013, mask=mascara)
    if estado == 'cru':
        c1, c2, gord = lin('#ef9e9e'), lin('#e08585'), lin('#f8e2dc')
    else:
        c1, c2, gord = lin('#d77a6e'), lin('#b85a4c'), lin('#ecc2a8')
    tost = lin('#8a4024')

    def pinta(co, n):
        c = mixc(c1, c2, 0.5 + fbm(co, 300, 2))
        if co.y > d * 0.32:
            c = mixc(c, gord, 0.8)
        if estado == 'pronto':
            borda = max(sstep(w * 0.38, w * 0.5, abs(co.x)), sstep(d * 0.36, d * 0.5, abs(co.y)))
            c = mixc(c, tost, borda * 0.65)
        return c
    paint(o, pinta)
    return g


def make_presunto_pilha(nome, parent=None):
    g = group(nome, (0, 0, 0), parent=parent)
    rnd = random.Random(4)
    for i in range(4):
        z0 = i * 0.0022
        dx, dy = rnd.uniform(-0.006, 0.006), rnd.uniform(-0.006, 0.006)
        o = polar(f'{nome}_fatia{i}', superellipse(0.055, 0.05, 3.2, lambda a: 0.02 * math.sin(4 * a + i)), flat_z(0.0021), flat_z(0.0), nr=6, na=56,
                  mat=vmat('Presunto fatia', 0.45, coat=0.15, sss=0.15), loc=(dx, dy, z0), parent=g, dens=1.0, side=0,
                  disp=lambda co, n: 0.0006 * math.sin(co.x * 90 + i) if n.z > 0.5 else 0)
        c1, c2, gord = lin('#ef9e9e'), lin('#e08585'), lin('#f8e2dc')
        paint(o, lambda co, n: gord if ((abs(co.x) / 0.055) ** 3.2 + (abs(co.y) / 0.05) ** 3.2) ** (1 / 3.2) > 0.93 else mixc(c1, c2, 0.5 + fbm(co, 180, 2)))
    return g


def make_tomate_rodela(nome, estado='cru', seed=41, parent=None):
    g = group(nome, (0, 0, 0), parent=parent)
    R = 0.021 if estado == 'cru' else 0.0195
    off = Vector((seed, 0, 0))
    h = 0.0042 if estado == 'cru' else 0.0034

    def top(t, a, x, y):
        return h * (1 - 0.3 * sstep(0.88, 1.0, t))

    def disp(co, n):
        if estado == 'cru' or n.z < 0.4:
            return 0
        return fbm(co + off, 300, 2) * 0.0005
    o = polar(nome + '_rodela', circle(R, lambda a: 0.02 * math.sin(3 * a + 1) + (0.04 * math.sin(9 * a) if estado != 'cru' else 0)), top, flat_z(0.0), nr=6, na=28,
              mat=vmat('Tomate ' + estado, 0.25 if estado == 'cru' else 0.4, coat=0.5 if estado == 'cru' else 0.2, sss=0.2), parent=g, dens=1.0, side=1, disp=disp)
    if estado == 'cru':
        pele, carne, gel, sem = lin('#c92a1c'), lin('#e04a35'), lin('#f08a6a'), lin('#f4dc9a')
    else:
        pele, carne, gel, sem = lin('#7e1a10'), lin('#b8301e'), lin('#c8502e'), lin('#c89a5a')
    tost = lin('#4a1a0c')

    def pinta(co, n):
        r = math.hypot(co.x, co.y) / R
        if r > 0.9 or abs(n.z) < 0.45:
            return pele
        a = math.atan2(co.y, co.x)
        lob = abs(math.cos(a * 2.0 + 0.4))
        c = carne
        if 0.28 < r < 0.78 and lob > 0.35:
            c = gel
            if vor(co + off, 1500)[0] < 0.22:
                c = sem
        if estado == 'pronto' and fbm(co + off, 160, 2) > 0.3:
            c = mixc(c, tost, 0.5)
        return c
    paint(o, pinta)
    return g


def make_cebola_anel(nome, estado='cru', parent=None):
    g = group(nome, (0, 0, 0), parent=parent)
    mat = vmat('Cebola ' + estado, 0.25 if estado == 'cru' else 0.35, coat=0.4, sss=0.3)
    for i, r in enumerate((0.022, 0.0155)):
        hh = 0.0034 if estado == 'cru' else 0.0026
        o = anel_lobado(f'{nome}_anel{i}', r, 0.0032, hh, lobos=2, amp=0.05, na=32, mat=mat, parent=g, fase=i)
        if estado == 'cru':
            ca, cb = lin('#f6f0e2'), lin('#e9dcc0')
        else:
            ca, cb = lin('#e8c88a'), lin('#c08640')
        tost = lin('#6e3c16')
        rr = r

        def pinta(co, n, rr=rr):
            c = mixc(ca, cb, 0.5 + fbm(co, 200, 2))
            if math.hypot(co.x, co.y) > rr * 0.96:
                c = mixc(c, lin('#d8c8a0') if estado == 'cru' else tost, 0.6)
            if estado == 'pronto' and fbm(co, 120, 2) > 0.25:
                c = mixc(c, tost, 0.55)
            return c
        paint(o, pinta)
    return g


def make_pimentao_inteiro(nome, parent=None):
    g = group(nome, (0, 0, 0), parent=parent)
    H = 0.085
    R = 0.041

    def build(bm):
        bmesh.ops.create_uvsphere(bm, u_segments=40, v_segments=22, radius=1.0)
        for v in bm.verts:
            z = v.co.z
            a = math.atan2(v.co.y, v.co.x)
            u = (z + 1) / 2
            larg = R * (0.72 + 0.28 * u) * (1 - 0.35 * sstep(0.0, 0.18, 0.18 - u)) * (1 - 0.25 * sstep(0.86, 1.0, u))
            lob = 1 + 0.15 * math.cos(4 * a) * (0.5 + 0.5 * (1 - u))
            rxy = math.hypot(v.co.x, v.co.y)
            if rxy > 1e-6:
                v.co.x = v.co.x / rxy * larg * lob * rxy
                v.co.y = v.co.y / rxy * larg * lob * rxy
            zz = u * H
            if u < 0.12:
                zz += 0.003 * math.cos(4 * a)
            if u > 0.92:
                zz = H * 0.92 + (zz - H * 0.92) * 0.25 - 0.006 * (1 - rxy)
            v.co.z = zz
    o = bm_obj(nome + '_corpo', build, vmat('Pimentão', 0.2, coat=0.6), parent=g)
    v1, v2, v3 = lin('#2f8a2a'), lin('#1f6a1e'), lin('#5aa83a')
    paint(o, lambda co, n: mixc(mixc(v1, v2, 0.5 + fbm(co, 30, 3) + 0.3 * n.z * 0), v3, sstep(0.2, 0.5, fbm(co, 15, 2))))
    talo = _cyl(nome + '_talo', 0.006, 0.016, loc=(0, 0, H * 0.9), mat=plain('Talo', '#5a6b2a', 0.6), verts=10, r2=0.0045, bev=0.0015, seg=1, parent=g)
    base_talo = _cyl(nome + '_base_talo', 0.013, 0.004, loc=(0, 0, H * 0.89), mat=plain('Talo base', '#3f6a22', 0.5), verts=12, bev=0.0015, seg=1, parent=g)
    return g


def make_pimentao_anel(nome, estado='cru', parent=None):
    g = group(nome, (0, 0, 0), parent=parent)
    hh = 0.0032 if estado == 'cru' else 0.0025
    o = anel_lobado(nome + '_anel', 0.0225, 0.0026, hh, lobos=4, amp=0.13, na=56, mat=vmat('Pimentão ' + estado, 0.22 if estado == 'cru' else 0.4, coat=0.5 if estado == 'cru' else 0.25), parent=g)
    if estado == 'cru':
        ca, cb, dentro = lin('#2f8a2a'), lin('#257a22'), lin('#9fd07a')
    else:
        ca, cb, dentro = lin('#3d5e1c'), lin('#2a4512'), lin('#6e8a3a')
    queim = lin('#1e1a0c')

    def pinta(co, n):
        r = math.hypot(co.x, co.y)
        c = mixc(ca, cb, 0.5 + fbm(co, 150, 2))
        if abs(n.z) > 0.6:
            c = mixc(c, dentro, 0.45)
        if estado == 'pronto' and vor(co, 500)[0] < 0.2:
            c = mixc(c, queim, 0.7)
        return c
    paint(o, pinta)
    return g


def make_champignon_inteiro(nome, parent=None):
    g = group(nome, (0, 0, 0), parent=parent)
    Rc = 0.024
    prof = [(0.0, 0.0335), (Rc * 0.45, 0.0325), (Rc * 0.8, 0.029), (Rc * 0.97, 0.0235), (Rc, 0.0195), (Rc * 0.93, 0.0175), (Rc * 0.6, 0.0185), (0.0085, 0.0175), (0.0, 0.0175)]
    chapeu = lathe(nome + '_chapeu', prof, mat=vmat('Champignon chapéu', 0.6), segs=36, parent=g, sharp=None)
    pele, pele2, lamela = lin('#efe3cc'), lin('#d9c4a0'), lin('#b8987a')
    paint(chapeu, lambda co, n: lamela if n.z < -0.3 else mixc(pele, pele2, 0.4 + fbm(co, 60, 3) + 0.4 * sstep(0.02, 0.0335, co.z) * 0))
    pe = lathe(nome + '_pe', [(0.0, 0.0), (0.0082, 0.0), (0.009, 0.002), (0.0078, 0.009), (0.0085, 0.018), (0.0, 0.018)], mat=vmat('Champignon pé', 0.6), segs=20, parent=g, sharp=None)
    paint(pe, lambda co, n: mixc(lin('#f2e8d6'), lin('#d9c6a6'), 0.3 + fbm(co, 80, 2) + (0.5 if co.z < 0.002 else 0)))
    return g


def contorno_lamina():
    pts = []
    Rc, hc = 0.0135, 0.012
    for i in range(19):
        a = P * i / 18
        pts.append((Rc * math.cos(a), 0.008 + hc * math.sin(a) ** 0.85))
    pts = pts[::-1]
    pts = [(-Rc, 0.008), (-0.0115, 0.0055), (-0.0055, 0.006), (-0.0048, 0.0), (0.0048, 0.0), (0.0055, 0.006), (0.0115, 0.0055), (Rc, 0.008)] + pts[1:-1][::-1]
    return [(x, y - 0.010) for x, y in pts]


def make_champignon_lamina(nome, estado='cru', parent=None):
    g = group(nome, (0, 0, 0), parent=parent)
    hh = 0.0028 if estado == 'cru' else 0.0022
    o = contorno_extrudado(nome + '_lamina', contorno_lamina(), hh, vmat('Champignon ' + estado, 0.55 if estado == 'cru' else 0.4, coat=0.0 if estado == 'cru' else 0.3), parent=g, sub=2)
    if estado == 'cru':
        corte, borda, lamela = lin('#f4ecdc'), lin('#d6c09a'), lin('#c8ab88')
    else:
        corte, borda, lamela = lin('#b8946a'), lin('#7a5532'), lin('#5e3e22')

    def pinta(co, n):
        y = co.y + 0.010
        if abs(n.z) < 0.5:
            return borda
        c = mixc(corte, lin('#e8dcc4') if estado == 'cru' else lin('#a07a50'), fbm(co, 200, 2) + 0.4)
        if 0.006 < y < 0.0095 and abs(co.x) > 0.0055:
            c = mixc(c, lamela, 0.75)
        if math.hypot(co.x, max(0.0, y - 0.008)) > 0.0118 and y > 0.008:
            c = mixc(c, borda, 0.8)
        return c
    paint(o, pinta)
    return g


def make_azeitona(nome, estado='cru', parent=None):
    g = group(nome, (0, 0, 0), parent=parent)

    def build(bm):
        bmesh.ops.create_uvsphere(bm, u_segments=14, v_segments=9, radius=1.0)
        for v in bm.verts:
            v.co = Vector((v.co.x * 0.0095, v.co.y * 0.0072, v.co.z * 0.0066 + 0.0066))
            if abs(v.co.x) > 0.0088:
                pass
    disp = (lambda co, n: fbm(co, 900, 2) * 0.00035) if estado == 'pronto' else None
    o = bm_obj(nome + '_azeitona', build, vmat('Azeitona ' + estado, 0.15 if estado == 'cru' else 0.3, coat=0.8 if estado == 'cru' else 0.4), parent=g, disp=disp)
    c1, c2 = (lin('#2a1a24'), lin('#120a10')) if estado == 'cru' else (lin('#1e1218'), lin('#0a0608'))
    furo = lin('#5a3a3a')
    paint(o, lambda co, n: furo if abs(co.x) > 0.0091 else mixc(c1, c2, 0.5 + fbm(co, 300, 2)))
    return g


def make_manjericao(nome, estado='cru', seed=51, parent=None):
    g = group(nome, (0, 0, 0), parent=parent)
    L, W = 0.036, 0.021
    off = Vector((seed, 0, 0))
    murcha = estado == 'pronto'

    def larg(x):
        u = (x + L / 2) / L
        return W / 2 * math.sin(P * min(1.0, max(0.0, u)) ** 0.85) * (1 - 0.15 * u)

    def z(x, y):
        dobra = (0.0018 if not murcha else 0.0007) * (abs(y) / (W / 2))
        onda = (0.0004 if not murcha else 0.0009) * math.sin(x * 400 + y * 300)
        return 0.0012 + dobra + onda + (0.0012 * ((x + L / 2) / L) ** 2 if not murcha else 0)

    o = grid_surface(nome + '_folha', L, W, 22, 12, z, vmat('Manjericão ' + estado, 0.35 if not murcha else 0.55, coat=0.3 if not murcha else 0.05, sss=0.2), parent=g, thick=0.0006,
                     mask=lambda x, y: abs(y) < larg(x))
    if not murcha:
        v1, v2, veia = lin('#3e9a2e'), lin('#2a7a22'), lin('#7cc45a')
    else:
        v1, v2, veia = lin('#1e3a14'), lin('#14280c'), lin('#2e4a1e')

    def pinta(co, n):
        c = mixc(v1, v2, 0.5 + fbm(co + off, 120, 2))
        if abs(co.y) < 0.0007 or abs(abs(co.y) - abs(co.x + L / 2) * 0.35 % 0.006) < 0.0004:
            c = mixc(c, veia, 0.6)
        return c
    paint(o, pinta)
    talo = tube(nome + '_talo', [(-L / 2, 0, 0.0012), (-L / 2 - 0.006, 0.001, 0.0009)], r=0.0007, mat=vmat('Manjericão ' + estado, 0.4), res=3, parent=g)
    paint(talo, lambda co, n: v2)
    return g


def make_oregano(nome, seed=61, parent=None):
    g = group(nome, (0, 0, 0), parent=parent)
    rnd = random.Random(seed)
    c1, c2, c3 = lin('#4a5420'), lin('#2e3612'), lin('#6a6a2a')

    def build(bm):
        cl = bm.loops.layers.float_color.new('Col')
        for _ in range(260):
            a = rnd.uniform(0, math.tau)
            d = 0.122 * math.sqrt(rnd.random())
            cx, cy = d * math.cos(a), d * math.sin(a)
            s = rnd.uniform(0.0012, 0.0024)
            rz = rnd.uniform(0, math.tau)
            z = rnd.uniform(0.0002, 0.0007)
            vs = []
            for k in range(3):
                ang = rz + k * math.tau / 3 + rnd.uniform(-0.4, 0.4)
                rr = s * rnd.uniform(0.6, 1.0)
                vs.append(bm.verts.new((cx + rr * math.cos(ang), cy + rr * math.sin(ang), z + rnd.uniform(0, 0.0002))))
            f = bm.faces.new(vs)
            cc = mixc(c1, c2, rnd.random()) if rnd.random() > 0.2 else c3
            for lp in f.loops:
                lp[cl] = tuple(cc) + (1.0,)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        for f in bm.faces:
            if f.normal.z < 0:
                f.normal_flip()
    o = bm_obj(nome + '_flocos', build, vmat('Orégano', 0.8), parent=g, sm=False)
    o.data.attributes.active_color_name = 'Col'
    return g


def make_pa(nome, parent=None):
    g = group(nome, (0, 0, 0), parent=parent)
    mad = wood('Madeira pá', '#d6aa72', '#a8763e', axis='Y', grain=5.0, rough=0.6)
    W, Lb = 0.34, 0.33
    pts = []
    for i in range(24):
        a = P * i / 23
        pts.append((W / 2 * math.cos(a), Lb * 0.62 + (Lb * 0.38) * math.sin(a)))
    pts += [(-W / 2, 0.06), (-0.07, 0.0), (0.07, 0.0), (W / 2, 0.06)]
    pts = [(x, y - Lb * 0.5) for x, y in pts[::-1]]
    lamina = contorno_extrudado(nome + '_lamina', pts, 0.009, mad, parent=g, loc=(0, 0, 0))
    bevel(lamina, 0.0025, 2, 30)
    cabo = _cyl(nome + '_cabo', 0.016, 0.42, loc=(0, -Lb * 0.5 + 0.01, 0.016), rot=(P / 2, 0, 0), mat=mad, verts=14, bev=0.004, seg=2, parent=g)
    furo = _cyl(nome + '_ponteira', 0.0175, 0.02, loc=(0, -Lb * 0.5 - 0.405, 0.016), rot=(P / 2, 0, 0), mat=plain('Ponteira', '#5a3a22', 0.5), verts=14, bev=0.003, seg=1, parent=g)
    return g


def make_carretilha(nome, parent=None):
    g = group(nome, (0, 0, 0), parent=parent)
    aco = steel()
    _cyl(nome + '_roda', 0.04, 0.0025, loc=(-0.00125, 0, 0.04), rot=(0, P / 2, 0), mat=aco, verts=36, bev=0.0008, seg=1, parent=g)
    _cyl(nome + '_eixo', 0.0065, 0.013, loc=(-0.0065, 0, 0.04), rot=(0, P / 2, 0), mat=plain('Eixo', '#8e9296', 0.3, 1.0), verts=12, bev=0.001, seg=1, parent=g)
    for s in (-1, 1):
        box(nome + f'_garfo{s}', (0.0025, 0.05, 0.012), loc=(s * 0.0055, -0.019, 0.054), rot=(-0.61, 0, 0), mat=aco, bev=0.001, seg=1, parent=g)
    _cyl(nome + '_cabo', 0.012, 0.12, loc=(0, -0.035, 0.064), rot=(0.96, 0, 0), mat=plain('Cabo vermelho', '#c23a2a', 0.45, coat=0.3), verts=14, r2=0.0105, bev=0.004, seg=2, parent=g)
    return g


def make_concha(nome, parent=None):
    g = group(nome, (0, 0, 0), parent=parent)
    aco = steel()
    r = 0.04
    prof = [(0.0, 0.0), (r * 0.55, 0.002), (r * 0.9, 0.012), (r, 0.024), (r * 0.97, 0.025), (r * 0.87, 0.013), (r * 0.52, 0.0045), (0.0, 0.0025)]
    lathe(nome + '_bojo', prof, mat=aco, segs=32, parent=g, sharp=None)
    tube(nome + '_cabo', [(0, -r * 0.95, 0.024), (0, -0.09, 0.05), (0, -0.2, 0.08), (0, -0.25, 0.085)], r=0.0045, mat=aco, res=10, parent=g)
    _cyl(nome + '_gancho', 0.01, 0.004, loc=(0, -0.255, 0.086), rot=(0.2, 0, 0), mat=aco, verts=14, bev=0.001, seg=1, parent=g)
    return g


def item(nome, rotulo, construir):
    def fn(m):
        r = begin_item(nome, CTX['bcol'], rotulo)
        construir()
        return r
    return fn


def topo_em(raio):
    def f(me):
        zs = [v.co.z for v in me.vertices if math.hypot(v.co.x, v.co.y) < raio]
        return sorted(zs)[int(len(zs) * 0.9)] if zs else 0.0
    return f


def pontos_massa(me):
    z = topo_em(0.05)(me)
    return [('topo', (0, 0, Z_TOPO_MASSA)), ('borda_cobertura', (R_INTERNO - 0.008, 0, Z_TOPO_MASSA))]


def pontos_camada(raio_cobertura):
    def f(me):
        zs = [v.co.z for v in me.vertices if math.hypot(v.co.x, v.co.y) < raio_cobertura * 0.8 and v.normal.z > 0.5]
        z = sum(zs) / len(zs) if zs else 0.002
        return [('topo', (0, 0, round(z, 4)))]
    return f


ITENS = [
    ('massa_bola', item('massa_bola', 'Bolinha de massa', lambda: make_massa_bola('bola')), 700, 512, None),
    ('massa_aberta_cru', item('massa_aberta_cru', 'Massa aberta crua', lambda: make_massa_aberta('massa', 'cru')), 800, 1024, pontos_massa),
    ('massa_aberta_pronto', item('massa_aberta_pronto', 'Massa assada', lambda: make_massa_aberta('massa', 'pronto')), 800, 1024, pontos_massa),
    ('massa_aberta_queimado', item('massa_aberta_queimado', 'Massa queimada', lambda: make_massa_aberta('massa', 'queimado')), 800, 1024, pontos_massa),
    ('molho_tomate_cru', item('molho_tomate_cru', 'Molho de tomate', lambda: make_molho('molho', 'cru')), 500, 512, pontos_camada(R_MOLHO)),
    ('molho_tomate_pronto', item('molho_tomate_pronto', 'Molho de tomate assado', lambda: make_molho('molho', 'pronto')), 500, 512, pontos_camada(R_MOLHO)),
    ('queijo_cru', item('queijo_cru', 'Muçarela ralada', lambda: make_queijo_cru('queijo')), 800, 1024, pontos_camada(R_QUEIJO)),
    ('queijo_pronto', item('queijo_pronto', 'Muçarela derretida', lambda: make_queijo_derretido('queijo', 'pronto')), 700, 1024, pontos_camada(R_QUEIJO)),
    ('queijo_queimado', item('queijo_queimado', 'Muçarela queimada', lambda: make_queijo_derretido('queijo', 'queimado')), 700, 512, pontos_camada(R_QUEIJO)),
    ('calabresa', item('calabresa', 'Calabresa inteira', lambda: make_calabresa_gomo('calabresa')), 600, 512, None),
    ('calabresa_rodela_cru', item('calabresa_rodela_cru', 'Rodela de calabresa', lambda: make_calabresa_rodela('rodela', 'cru')), 120, 256, None),
    ('calabresa_rodela_pronto', item('calabresa_rodela_pronto', 'Rodela de calabresa assada', lambda: make_calabresa_rodela('rodela', 'pronto')), 120, 256, None),
    ('presunto', item('presunto', 'Fatias de presunto', lambda: make_presunto_pilha('presunto')), 600, 512, None),
    ('presunto_tira_cru', item('presunto_tira_cru', 'Tira de presunto', lambda: make_presunto_tira('tira', 'cru')), 140, 256, None),
    ('presunto_tira_pronto', item('presunto_tira_pronto', 'Tira de presunto assada', lambda: make_presunto_tira('tira', 'pronto')), 140, 256, None),
    ('tomate_rodela_cru', item('tomate_rodela_cru', 'Rodela de tomate', lambda: make_tomate_rodela('rodela', 'cru')), 220, 256, None),
    ('tomate_rodela_pronto', item('tomate_rodela_pronto', 'Rodela de tomate assada', lambda: make_tomate_rodela('rodela', 'pronto')), 220, 256, None),
    ('cebola_anel_cru', item('cebola_anel_cru', 'Anéis de cebola', lambda: make_cebola_anel('cebola', 'cru')), 520, 256, None),
    ('cebola_anel_pronto', item('cebola_anel_pronto', 'Anéis de cebola assados', lambda: make_cebola_anel('cebola', 'pronto')), 520, 256, None),
    ('pimentao', item('pimentao', 'Pimentão inteiro', lambda: make_pimentao_inteiro('pimentao')), 700, 512, None),
    ('pimentao_anel_cru', item('pimentao_anel_cru', 'Anel de pimentão', lambda: make_pimentao_anel('anel', 'cru')), 160, 256, None),
    ('pimentao_anel_pronto', item('pimentao_anel_pronto', 'Anel de pimentão assado', lambda: make_pimentao_anel('anel', 'pronto')), 160, 256, None),
    ('champignon', item('champignon', 'Champignon inteiro', lambda: make_champignon_inteiro('champignon')), 500, 512, None),
    ('champignon_lamina_cru', item('champignon_lamina_cru', 'Lâmina de champignon', lambda: make_champignon_lamina('lamina', 'cru')), 120, 256, None),
    ('champignon_lamina_pronto', item('champignon_lamina_pronto', 'Lâmina de champignon assada', lambda: make_champignon_lamina('lamina', 'pronto')), 120, 256, None),
    ('azeitona_cru', item('azeitona_cru', 'Azeitona preta', lambda: make_azeitona('azeitona', 'cru')), 120, 256, None),
    ('azeitona_pronto', item('azeitona_pronto', 'Azeitona preta assada', lambda: make_azeitona('azeitona', 'pronto')), 120, 256, None),
    ('manjericao_cru', item('manjericao_cru', 'Folha de manjericão', lambda: make_manjericao('folha', 'cru')), 120, 256, None),
    ('manjericao_pronto', item('manjericao_pronto', 'Folha de manjericão murcha', lambda: make_manjericao('folha', 'pronto')), 120, 256, None),
    ('oregano', item('oregano', 'Orégano', lambda: make_oregano('oregano')), 800, 256, None),
]

FERRAMENTAS = [
    ('pa_pizza', item('pa_pizza', 'Pá de pizza', lambda: make_pa('pa')), 1500, 512, lambda me: [('apoio_pizza', (0, 0.02, 0.009)), ('cabo', (0, -0.165 - 0.3, 0.016))]),
    ('carretilha', item('carretilha', 'Cortador de pizza', lambda: make_carretilha('carretilha')), 900, 256, lambda me: [('ponta', (0, 0, 0.0)), ('cabo', (0, -0.084, 0.099))]),
    ('concha_molho', item('concha_molho', 'Concha de molho', lambda: make_concha('concha')), 900, 256, lambda me: [('ponta', (0, 0, 0.0)), ('cabo', (0, -0.2, 0.08))]),
]
