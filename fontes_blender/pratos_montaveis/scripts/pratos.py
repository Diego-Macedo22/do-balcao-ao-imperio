import math, random
import bpy, bmesh
from mathutils import Vector, Matrix, Euler, noise
from lib import begin_item, group, CTX, plain, _new, _from_bm, smooth
from forma import lin, mixc, fbm, vmat, paint, polar, superellipse, circle, flat_z, sweep, circ_prof, bm_obj, pieces

P = math.pi
ROTACOES = {}
AO = {'recheio_queijo': 0.2, 'pao_hotdog_cortado': 0.2, 'cachorro_quente': 0.25, 'balde_asinhas_vazio': 0.35, 'balde_asinhas_cheio': 0.4}
EXTRUSAO = {'pao_hotdog_cortado': 0.003, 'cachorro_quente': 0.003, 'molho_ketchup': 0.002, 'molho_maionese': 0.002, 'molho_mostarda': 0.002, 'recheio_queijo': 0.003, 'balde_asinhas_cheio': 0.004}

VERMELHO = '#E4572E'
CREME = '#FFF6E8'
CREME2 = '#F3E2C7'
TEXTO = '#4A3428'


def sstep(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)


def vor(p, s):
    d, pts = noise.voronoi(Vector(p) * s, distance_metric='DISTANCE', exponent=2.5)
    return d[0], d[1]


def item(nome, rotulo, construir):
    def fn(m):
        r = begin_item(nome, CTX['bcol'], rotulo)
        construir()
        return r
    return fn


def reamostrar(prof, passo):
    out = [prof[0]]
    for a, b in zip(prof, prof[1:]):
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        n = max(1, int(math.ceil(d / passo)))
        for k in range(1, n + 1):
            t = k / n
            out.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
    return out


def torno(nome, prof, segs, mat, parent=None, passo=0.003):
    pts = reamostrar(prof, passo)
    bm = bmesh.new()
    aneis = []
    for r, z in pts:
        if r < 1e-6:
            aneis.append([bm.verts.new((0, 0, z))])
        else:
            aneis.append([bm.verts.new((r * math.cos(a), r * math.sin(a), z)) for a in (i * math.tau / segs for i in range(segs))])
    for A, B in zip(aneis, aneis[1:]):
        if len(A) == 1 and len(B) == 1:
            continue
        if len(A) == 1:
            for j in range(segs):
                bm.faces.new((A[0], B[j], B[(j + 1) % segs]))
        elif len(B) == 1:
            for j in range(segs):
                bm.faces.new((A[j], B[0], A[(j + 1) % segs]))
        else:
            for j in range(segs):
                k = (j + 1) % segs
                bm.faces.new((A[j], B[j], B[k], A[k]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = _new(nome, _from_bm(bm, nome), (0, 0, 0), (0, 0, 0), parent, vmat(mat[0], mat[1], coat=mat[2] if len(mat) > 2 else 0.0))
    smooth(o, None)
    return o


def ponto_rotulo(co, cx, cz, R, a_frente=-P / 2):
    a = math.atan2(co.y, co.x)
    da = (a - a_frente + P) % math.tau - P
    return da * R - cx, co.z - cz


def desenho_galinha(u, v):
    if (u - 0.0) ** 2 + (v + 0.004) ** 2 < 0.0135 ** 2:
        c = 'corpo'
        if (u + 0.007) ** 2 + (v + 0.002) ** 2 < 0.0055 ** 2 and u < -0.002:
            c = 'asa'
        return c
    if (u - 0.011) ** 2 + (v - 0.012) ** 2 < 0.0075 ** 2:
        if (u - 0.0125) ** 2 + (v - 0.0135) ** 2 < 0.0016 ** 2:
            return 'olho'
        return 'corpo'
    for k, (cu, cv) in enumerate(((0.008, 0.0205), (0.0115, 0.0215), (0.015, 0.0205))):
        if (u - cu) ** 2 + (v - cv) ** 2 < 0.0024 ** 2:
            return 'crista'
    if 0.0175 < u < 0.0235 and abs(v - 0.0115) < 0.0025 - (u - 0.0175) * 0.4:
        return 'bico'
    if abs(u + 0.0145) < 0.006 and abs(v - 0.002) < 0.006 and (u + 0.0145) > -0.006 and abs(v - 0.002) < (u + 0.0205) * 0.9:
        return 'rabo'
    return None


R_BALDE_TOPO = 0.085
R_BALDE_BASE = 0.061
H_BALDE = 0.158
Z_FUNDO = 0.007


def make_balde(nome, cheio=False):
    g = group(nome)
    prof = [(0.0, 0.0), (R_BALDE_BASE - 0.004, 0.0), (R_BALDE_BASE, 0.004), (R_BALDE_TOPO, H_BALDE),
            (R_BALDE_TOPO + 0.003, H_BALDE + 0.002), (R_BALDE_TOPO + 0.0045, H_BALDE + 0.0065), (R_BALDE_TOPO + 0.002, H_BALDE + 0.0095),
            (R_BALDE_TOPO - 0.002, H_BALDE + 0.008), (R_BALDE_TOPO - 0.0035, H_BALDE + 0.002), (R_BALDE_BASE - 0.0035, Z_FUNDO + 0.003),
            (R_BALDE_BASE - 0.007, Z_FUNDO), (0.0, Z_FUNDO)]
    o = torno(nome + '_balde', prof, 256, ('Papel do balde', 0.62, 0.05), g, 0.0012)
    verm, creme, creme2 = lin(VERMELHO), lin(CREME), lin(CREME2)
    verm_esc = lin('#C8452A')
    amarelo, laranja, olho, crista = lin('#F6C453'), lin('#F29A3C'), lin(TEXTO), lin('#E4572E')
    Rm = (R_BALDE_TOPO + R_BALDE_BASE) / 2

    def pinta(co, n):
        r = math.hypot(co.x, co.y)
        radial = (n.x * co.x + n.y * co.y) / max(r, 1e-6)
        if co.z > H_BALDE - 0.001:
            return verm
        if radial < -0.2 or (co.z <= Z_FUNDO + 0.0005 and n.z > 0.5):
            if co.z < Z_FUNDO + 0.002 and n.z > 0.5:
                if r < 0.006:
                    return verm
                if 0.011 < r < 0.0135:
                    return verm
            return mixc(creme, creme2, 0.25 + 0.3 * sstep(0.0, H_BALDE, co.z))
        if co.z < 0.0015 and n.z < -0.5:
            return creme2
        if co.z < 0.016:
            return verm
        u, v = ponto_rotulo(co, 0.0, 0.088, Rm)
        d = math.hypot(u, v)
        if d < 0.04:
            if d > 0.0355:
                return verm
            parte = desenho_galinha(u, v)
            if parte == 'corpo' or parte == 'asa':
                return amarelo if parte == 'corpo' else lin('#E9AE3C')
            if parte == 'olho':
                return olho
            if parte == 'crista':
                return crista
            if parte in ('bico', 'rabo'):
                return laranja
            return creme
        a = math.atan2(co.y, co.x)
        faixa = int(math.floor((a + P) / math.tau * 18)) % 2
        c = verm if faixa == 0 else creme
        if co.z > H_BALDE - 0.014:
            c = mixc(c, verm_esc, 0.0) if faixa == 0 else creme
        return c
    paint(o, pinta)
    if cheio:
        mound = polar(nome + '_monte', circle(R_BALDE_TOPO - 0.011, lambda a: 0.003 * math.sin(5 * a)),
                      lambda t, a, x, y: H_BALDE - 0.02 + 0.03 * max(0.0, 1 - t ** 2) ** 0.7,
                      flat_z(H_BALDE - 0.03), nr=10, na=48, mat=vmat('Empanado monte', 0.7), parent=g,
                      disp=lambda co, n: max(0, 0.35 - vor(co, 120)[0]) * 0.003 if n.z > 0.3 else 0, dens=1.0)
        paint(mound, lambda co, n: mixc(lin('#E8A43C'), lin('#B8692A'), 0.4 + fbm(co, 60, 2)))
        rnd = random.Random(7)
        posicoes = [(0.03, 0.017, 0.0, 0.5, 0.3), (-0.026, 0.03, 0.2, 2.2, -0.35), (-0.03, -0.022, -0.1, 3.6, 0.3),
                    (0.026, -0.03, 0.1, 5.0, -0.3), (0.0, 0.0, 0.25, 1.3, 0.55), (0.042, -0.004, -0.15, 0.1, -0.5),
                    (-0.042, 0.0, 0.0, 3.0, 0.5)]
        for i, (x, y, rx, rz, ry) in enumerate(posicoes):
            asa = make_asinha_malha(f'{nome}_asa{i}', 'pronto', seed=10 + i, parent=g, res=(26, 12))
            alt = H_BALDE + 0.006 + (0.012 if abs(x) + abs(y) < 0.03 else 0.0) + rnd.uniform(-0.003, 0.003)
            asa.matrix_world = Matrix.Translation((x, y, alt)) @ Euler((rx, ry, rz)).to_matrix().to_4x4()
    return g


ESTADOS_ASINHA = {
    'cru': dict(a='#F4C2B0', b='#E9A592', ponta='#F7E3D4', rough=0.45, coat=0.3),
    'pronto': dict(a='#EDA83A', b='#B45F24', ponta='#8A4A1E', rough=0.62, coat=0.15),
    'queimado': dict(a='#6B3A1C', b='#3A1E0E', ponta='#1E100A', rough=0.7, coat=0.05),
}


def make_asinha_malha(nome, estado='cru', seed=3, parent=None, res=(56, 24)):
    e = ESTADOS_ASINHA[estado]
    L = 0.078
    tab = [(0.0, 0.006), (0.07, 0.0078), (0.15, 0.0066), (0.26, 0.0085), (0.42, 0.0135), (0.6, 0.0175), (0.78, 0.0188), (0.92, 0.0165), (1.0, 0.0)]

    def raio(u):
        for (u0, r0), (u1, r1) in zip(tab, tab[1:]):
            if u <= u1:
                t = (u - u0) / (u1 - u0)
                t = t * t * (3 - 2 * t)
                return r0 + (r1 - r0) * t
        return 0.0

    n = res[0]
    caminho = []
    for i in range(n + 1):
        u = i / n
        x = -L / 2 + L * u
        z = 0.0175 + 0.004 * math.sin(P * u)
        r = raio(u)
        if u < 0.05:
            r = 0.0055 * math.sqrt(max(0.0, 1 - ((0.05 - u) / 0.05) ** 2)) + 0.0004
        if u > 0.93:
            r = 0.0165 * math.sqrt(max(0.0, 1 - ((u - 0.93) / 0.07) ** 2)) + 0.0004
        caminho.append(((x, 0.0, z), (r, r * 0.92)))
    off = Vector((seed * 3.1, seed * 1.7, 0))
    if estado == 'cru':
        disp = lambda co, nn: fbm(co + off, 160, 2) * 0.0003
    else:
        disp = lambda co, nn: max(0.0, 0.42 - vor(co + off, 260)[0]) * (0.0022 if estado == 'pronto' else 0.0016) + fbm(co + off, 300, 2) * 0.0004
    o = sweep(nome, caminho, circ_prof(res[1]), vmat('Asinha ' + estado, e['rough'], coat=e['coat']), parent=parent, disp=disp)
    ca, cb, cp = lin(e['a']), lin(e['b']), lin(e['ponta'])

    def pinta(co, nn):
        u = (co.x + L / 2) / L
        if estado == 'cru':
            c = mixc(ca, cb, 0.45 + fbm(co + off, 90, 2))
            if u < 0.12:
                c = mixc(c, cp, sstep(0.12, 0.03, u))
            if vor(co + off, 400)[0] < 0.18:
                c = mixc(c, lin('#FBE0D4'), 0.5)
            return c
        d0 = vor(co + off, 260)[0]
        c = mixc(ca, cb, sstep(-0.3, 0.6, fbm(co + off, 70, 3)) * 0.8 + sstep(0.35, 0.05, d0) * -0.2)
        if d0 < 0.12:
            c = mixc(c, lin('#F8D27A') if estado == 'pronto' else lin('#8A5430'), 0.55)
        if u < 0.1:
            c = mixc(c, cp, sstep(0.1, 0.02, u))
        return c
    paint(o, pinta)
    return o


def make_asinha(nome, estado):
    g = group(nome)
    o = make_asinha_malha(nome + '_asa', estado, parent=g)
    zmin = min(v.co.z for v in o.data.vertices)
    o.data.transform(Matrix.Translation((0, 0, -zmin)))
    return g


PAO_RX, PAO_RY, PAO_H = 0.096, 0.031, 0.044
Z_SULCO = 0.014
W_SULCO = 0.0165


def smin(a, b, k=0.003):
    h = max(0.0, min(1.0, 0.5 + 0.5 * (b - a) / k))
    return b * (1 - h) + a * h - k * h * (1 - h)


def domo_pao(t):
    return 0.0035 + (PAO_H - 0.0035) * max(0.0, 1 - t ** 2.6) ** 0.55


def make_pao(nome, cortado=False):
    g = group(nome)

    def top(t, a, x, y):
        z = domo_pao(t)
        if cortado:
            fim = sstep(0.93, 0.99, abs(x) / PAO_RX)
            zg = Z_SULCO + 0.014 * fim + PAO_H * (abs(y) / W_SULCO) ** 3.5
            z = smin(z, zg, 0.004)
        return z

    def bot(t, a, x, y):
        return 0.0035 * (1 - max(0.0, 1 - t ** 2) ** 0.5)

    o = polar(nome + '_pao', superellipse(PAO_RX, PAO_RY, 2.6), top, bot, nr=34, na=220, mat=vmat('Pão de cachorro-quente', 0.6, sss=0.05), parent=g,
              disp=lambda co, n: fbm(co, 90, 2) * 0.00025, dens=1.0, side=2)
    casca1, casca2, lado, base = lin('#E0913E'), lin('#C4702A'), lin('#F2C47E'), lin('#F1D7A6')
    miolo1, miolo2 = lin('#FCEFD2'), lin('#F6E2B8')
    torrado = lin('#B0642A')

    def pinta(co, n):
        x, y, z = co.x, co.y, co.z
        t = math.hypot(x / PAO_RX, y / PAO_RY)
        if n.z < -0.4:
            return base
        if cortado and z < domo_pao(min(t, 1.0)) - 0.0025 and abs(y) < W_SULCO * 1.25:
            return mixc(miolo1, miolo2, 0.5 + fbm(co, 220, 2))
        c = mixc(casca1, casca2, 0.4 + fbm(co, 40, 3) * 0.8)
        c = mixc(c, lado, sstep(0.022, 0.006, z))
        if cortado:
            for sy in (-1, 1):
                if abs(x) < 0.0016 and abs(y - sy * 0.021) < 0.0045 and n.z > 0.6:
                    c = mixc(c, torrado, 0.6)
        return c
    paint(o, pinta)
    return g


SAL_R = 0.0115
SAL_L = 0.205
ESTADOS_SALSICHA = {
    'cru': dict(a='#EE9C86', b='#E3846E', marca=None, rough=0.4, coat=0.35),
    'pronto': dict(a='#C2552F', b='#A3401F', marca='#6E2A14', rough=0.35, coat=0.55),
    'queimado': dict(a='#4A2414', b='#2E160C', marca='#120A06', rough=0.6, coat=0.15),
}


def make_salsicha_malha(nome, estado='cru', parent=None, z0=0.0):
    e = ESTADOS_SALSICHA[estado]
    n = 60
    caminho = []
    for i in range(n + 1):
        u = i / n
        x = -SAL_L / 2 + SAL_L * u
        k = 0.045
        r = SAL_R
        if u < k:
            r = SAL_R * math.sqrt(max(0.0, 1 - ((k - u) / k) ** 2)) + 0.0003
        if u > 1 - k:
            r = SAL_R * math.sqrt(max(0.0, 1 - ((u - 1 + k) / k) ** 2)) + 0.0003
        caminho.append(((x, 0.0, z0 + SAL_R), (r, r)))
    disp = None
    if estado != 'cru':
        disp = lambda co, nn: -0.0004 * sstep(0.7, 0.98, math.sin((co.x * 0.7 + co.y * 1.4) * 170)) if nn.z > 0.35 else 0
    o = sweep(nome, caminho, circ_prof(22), vmat('Salsicha ' + estado, e['rough'], coat=e['coat']), parent=parent, disp=disp)
    ca, cb = lin(e['a']), lin(e['b'])
    cm = lin(e['marca']) if e['marca'] else None

    def pinta(co, nn):
        c = mixc(ca, cb, 0.4 + fbm(co, 70, 2) + 0.4 * (1 - nn.z) * 0.5)
        if cm and nn.z > 0.35 and math.sin((co.x * 0.7 + co.y * 1.4) * 170) > 0.8 and abs(co.x) < SAL_L / 2 - 0.02:
            c = mixc(c, cm, 0.55)
        if estado == 'cru' and abs(abs(co.x) - (SAL_L / 2 - 0.004)) < 0.0015:
            c = mixc(c, lin('#D8735E'), 0.6)
        return c
    paint(o, pinta)
    return o


def make_salsicha(nome, estado):
    g = group(nome)
    make_salsicha_malha(nome + '_salsicha', estado, parent=g)
    return g


MOLHOS = {
    'ketchup': dict(cor='#D63A26', cor2='#B32A1A', amp=0.0085, lam=0.034, fase=0.0, larg=0.0032, alt=0.002, dz=0.0),
    'maionese': dict(cor='#FFF3D6', cor2='#F2E2BC', amp=0.0078, lam=0.034, fase=P, larg=0.003, alt=0.0019, dz=0.0011),
    'mostarda': dict(cor='#F5C232', cor2='#E3A61C', amp=0.0022, lam=0.06, fase=0.6, larg=0.0034, alt=0.002, dz=0.0022),
}


def molho_malha(nome, tipo, parent=None, z_topo=0.0):
    m = MOLHOS[tipo]
    x0, x1 = -0.086, 0.086
    n = 150
    caminho = []
    for i in range(n + 1):
        u = i / n
        x = x0 + (x1 - x0) * u
        y = m['amp'] * math.sin(math.tau * x / m['lam'] + m['fase'])
        zs = math.sqrt(max(0.0, SAL_R ** 2 - y * y)) - SAL_R
        k = min(1.0, u / 0.04, (1 - u) / 0.04)
        s = 0.35 + 0.65 * math.sqrt(max(0.0, k))
        caminho.append(((x, y, z_topo + zs + m['dz'] + m['alt'] * 0.35 * s), (m['larg'] * s, m['alt'] * s)))
    o = sweep(nome, caminho, circ_prof(10), vmat('Molho ' + tipo, 0.28, coat=0.6), parent=parent)
    c1, c2 = lin(m['cor']), lin(m['cor2'])
    paint(o, lambda co, nn: mixc(c2, c1, sstep(-0.2, 0.8, nn.z)))
    return o


def make_molho(nome, tipo):
    g = group(nome)
    molho_malha(nome + '_linha', tipo, parent=g)
    return g


def make_cachorro_quente(nome):
    g = group(nome)
    pao = make_pao(nome + '_pao_g', cortado=True)
    pao.parent = g
    make_salsicha_malha(nome + '_salsicha', 'pronto', parent=g, z0=Z_SULCO - 0.001)
    return g


PASTEL_RX, PASTEL_RY = 0.088, 0.052
MASSA_RX, MASSA_RY = 0.09, 0.108
Z_MASSA = 0.004
CENTRO_RECHEIO = (0.0, -0.054)


def make_massa_pastel(nome):
    g = group(nome)

    def top(t, a, x, y):
        return Z_MASSA * (1 - 0.35 * sstep(0.92, 1.0, t))

    def bot(t, a, x, y):
        return 0.0007 * sstep(0.9, 1.0, t)

    o = polar(nome + '_massa', superellipse(MASSA_RX, MASSA_RY, 5.0, lambda a: 0.012 * math.sin(5 * a + 0.4)), top, bot, nr=30, na=160,
              mat=vmat('Massa de pastel crua', 0.68, sss=0.06), parent=g, disp=lambda co, n: fbm(co, 70, 2) * 0.00025 if n.z > 0.5 else 0, dens=1.0, side=1)
    c1, c2, farinha = lin('#F7E9C9'), lin('#EFDBB2'), lin('#FFFBF2')
    linha = lin('#E2C793')
    marca = lin('#D4AE6E')

    def pinta(co, n):
        c = mixc(c1, c2, 0.45 + fbm(co, 35, 3))
        if fbm(co, 240, 2) > 0.34:
            c = mixc(c, farinha, 0.7)
        if n.z > 0.5:
            if abs(co.y) < 0.0012 and (math.floor(co.x / 0.008) % 2 == 0):
                c = mixc(c, linha, 0.8)
            d = math.hypot(co.x - CENTRO_RECHEIO[0], co.y - CENTRO_RECHEIO[1])
            if 0.0095 < d < 0.0135 or d < 0.003:
                c = mixc(c, marca, 0.9)
        return c
    paint(o, pinta)
    return g


def make_recheio_queijo(nome):
    g = group(nome)
    rnd = random.Random(5)
    specs = []
    for i in range(70):
        x = rnd.uniform(-0.045, 0.045)
        y = rnd.uniform(-0.02, 0.02)
        e = (x / 0.046) ** 2 + (y / 0.02) ** 2
        if e > 1 or len(specs) >= 34:
            continue
        camada = 0.0045 if (e < 0.45 and rnd.random() < 0.6) else 0.0
        s = rnd.uniform(0.0042, 0.0058)
        cor = mixc(lin('#FFE58A'), lin('#F6CC5A'), rnd.random())
        specs.append(('rbox', (s, s * rnd.uniform(0.8, 1.1), s * 0.85), Vector((x, y, s * 0.85 + camada)), (rnd.uniform(-0.2, 0.2), rnd.uniform(-0.2, 0.2), rnd.uniform(0, P)), cor, 3, 0.45))
    pieces(nome + '_cubos', specs, vmat('Queijo em cubos', 0.5, sss=0.1), parent=g)
    return g


def make_recheio_monte(nome, cores, pontos, escala_bolha, seed):
    g = group(nome)
    off = Vector((seed * 2.3, 0, 0))

    def top(t, a, x, y):
        return 0.0015 + 0.013 * max(0.0, 1 - t ** 2.2) ** 0.6

    o = polar(nome + '_monte', superellipse(0.05, 0.022, 2.4, lambda a: 0.06 * math.sin(4 * a + seed) + 0.03 * math.sin(9 * a)), top, flat_z(0.0), nr=16, na=80,
              mat=vmat('Recheio ' + nome, 0.62, coat=0.15), parent=g,
              disp=lambda co, n: (max(0.0, 0.4 - vor(co + off, escala_bolha)[0]) * 0.0028 + fbm(co + off, 150, 2) * 0.0004) if n.z > 0.2 else 0, dens=1.0)
    c1, c2 = lin(cores[0]), lin(cores[1])
    extras = [(lin(c), lim) for c, lim in pontos]

    def pinta(co, n):
        c = mixc(c1, c2, 0.4 + fbm(co + off, 90, 2) + 0.6 * (0.4 - vor(co + off, escala_bolha)[0]))
        for k, (ce, lim) in enumerate(extras):
            if vor(co + off * (k + 2), 700)[0] < lim:
                c = mixc(c, ce, 0.9)
        return c
    paint(o, pinta)
    return g


def make_recheio_carne(nome):
    return make_recheio_monte(nome, ('#8A4A2C', '#5E2E1A'), [('#6FAE5E', 0.1), ('#F2D27A', 0.07)], 220, 3)


def make_recheio_frango(nome):
    return make_recheio_monte(nome, ('#E8A852', '#C27A34'), [('#6FAE5E', 0.08), ('#E4572E', 0.06)], 180, 8)


ESTADOS_PASTEL = {
    'cru': dict(a='#F7E8C6', b='#EDD7AA', borda='#E3C690', bolha=None, rough=0.66, coat=0.0, h=0.024),
    'pronto': dict(a='#F0B94E', b='#D88E2E', borda='#B86A24', bolha='#FADB8C', rough=0.42, coat=0.35, h=0.027),
    'queimado': dict(a='#7A4420', b='#4E2812', borda='#2A160A', bolha='#8A5430', rough=0.6, coat=0.1, h=0.026),
}


def make_pastel(nome, estado):
    e = ESTADOS_PASTEL[estado]
    g = group(nome)
    off = Vector((5.1, 2.0, 0))

    def ang(co):
        return math.atan2(co.y / PASTEL_RY, co.x / PASTEL_RX)

    def na_dobra(co):
        return co.y > PASTEL_RY * 0.55 and abs(co.x) < PASTEL_RX * 0.8

    def top(t, a, x, y):
        return 0.0035 + (e['h'] - 0.0035) * max(0.0, 1 - t ** 3.2) ** 0.65

    def bot(t, a, x, y):
        return 0.0025 * (1 - max(0.0, 1 - t ** 2) ** 0.5)

    def garfo(co):
        tt = math.hypot(co.x / PASTEL_RX, co.y / PASTEL_RY)
        if tt < 0.84 or na_dobra(co):
            return 0.0
        return sstep(0.84, 0.9, tt) * (0.5 + 0.5 * math.sin(ang(co) * 70))

    def disp(co, n):
        if n.z < 0.3:
            return 0
        d = -0.0009 * garfo(co)
        if e['bolha']:
            d += max(0.0, 0.38 - vor(co + off, 110)[0]) * 0.0026
        return d + fbm(co + off, 80, 2) * 0.0002

    o = polar(nome + '_pastel', superellipse(PASTEL_RX, PASTEL_RY, 3.6, lambda a: 0.01 * math.sin(3 * a + 1)), top, bot, nr=32, na=200,
              mat=vmat('Pastel ' + estado, e['rough'], coat=e['coat'], sss=0.05 if estado == 'cru' else 0.0), parent=g, disp=disp, dens=1.0, side=2)
    ca, cb, cbo = lin(e['a']), lin(e['b']), lin(e['borda'])
    cbl = lin(e['bolha']) if e['bolha'] else None

    def pinta(co, n):
        c = mixc(ca, cb, 0.4 + fbm(co + off, 30, 3) * 0.9)
        tt = math.hypot(co.x / PASTEL_RX, co.y / PASTEL_RY)
        c = mixc(c, cbo, sstep(0.8, 1.0, tt) * 0.55)
        if garfo(co) > 0.7:
            c = mixc(c, cbo, 0.6)
        if cbl and vor(co + off, 110)[0] < 0.22 and n.z > 0.3:
            c = mixc(c, cbl, 0.6)
        if estado == 'cru' and fbm(co, 240, 2) > 0.36:
            c = mixc(c, lin('#FFFBF2'), 0.6)
        return c
    paint(o, pinta)
    return g


def pontos_balde(me):
    return [('fundo', (0, 0, Z_FUNDO)), ('centro', (0, 0, Z_FUNDO)), ('topo', (0, 0, H_BALDE + 0.0095))]


def pontos_pao(me):
    return [('encaixe_salsicha', (0, 0, Z_SULCO - 0.001)), ('centro', (0, 0, Z_SULCO - 0.001))]


def pontos_salsicha(me):
    return [('topo_molho', (0, 0, 2 * SAL_R))]


def pontos_hotdog(me):
    return [('topo_molho', (0, 0, Z_SULCO - 0.001 + 2 * SAL_R))]


def pontos_molho(me):
    return [('encaixe', (0, 0, 0))]


def pontos_massa(me):
    return [('topo', (0, 0, Z_MASSA)), ('recheio', (CENTRO_RECHEIO[0], CENTRO_RECHEIO[1], Z_MASSA)), ('dobra', (0, 0, Z_MASSA))]


def pontos_recheio(me):
    zs = [v.co.z for v in me.vertices if v.normal.z > 0.5]
    return [('topo', (0, 0, round(sorted(zs)[int(len(zs) * 0.6)] if zs else 0.01, 4)))]


L = 'produtos/lanchonete'
ITENS = [
    ('balde_asinhas_vazio', item('balde_asinhas_vazio', 'Balde de asinhas vazio', lambda: make_balde('balde')), 700, 1024, pontos_balde, L),
    ('balde_asinhas_cheio', item('balde_asinhas_cheio', 'Balde de asinhas cheio', lambda: make_balde('balde', cheio=True)), 800, 1024, pontos_balde, L),
    ('asinha_cru', item('asinha_cru', 'Asinha de frango crua', lambda: make_asinha('asinha', 'cru')), 360, 256, None, L),
    ('asinha_pronto', item('asinha_pronto', 'Asinha de frango frita', lambda: make_asinha('asinha', 'pronto')), 400, 256, None, L),
    ('asinha_queimado', item('asinha_queimado', 'Asinha de frango queimada', lambda: make_asinha('asinha', 'queimado')), 400, 256, None, L),
    ('pao_hotdog', item('pao_hotdog', 'Pão de cachorro-quente', lambda: make_pao('pao')), 600, 512, None, L),
    ('pao_hotdog_cortado', item('pao_hotdog_cortado', 'Pão de cachorro-quente cortado', lambda: make_pao('pao', cortado=True)), 700, 512, pontos_pao, L),
    ('salsicha_cru', item('salsicha_cru', 'Salsicha crua', lambda: make_salsicha('salsicha', 'cru')), 320, 256, pontos_salsicha, L),
    ('salsicha_pronto', item('salsicha_pronto', 'Salsicha frita', lambda: make_salsicha('salsicha', 'pronto')), 320, 256, pontos_salsicha, L),
    ('salsicha_queimado', item('salsicha_queimado', 'Salsicha queimada', lambda: make_salsicha('salsicha', 'queimado')), 320, 256, pontos_salsicha, L),
    ('cachorro_quente', item('cachorro_quente', 'Cachorro-quente montado', lambda: make_cachorro_quente('hotdog')), 800, 512, pontos_hotdog, L),
    ('molho_ketchup', item('molho_ketchup', 'Fio de ketchup', lambda: make_molho('ketchup', 'ketchup')), 300, 128, pontos_molho, L),
    ('molho_maionese', item('molho_maionese', 'Fio de maionese', lambda: make_molho('maionese', 'maionese')), 300, 128, pontos_molho, L),
    ('molho_mostarda', item('molho_mostarda', 'Fio de mostarda', lambda: make_molho('mostarda', 'mostarda')), 300, 128, pontos_molho, L),
    ('massa_pastel', item('massa_pastel', 'Massa de pastel aberta', lambda: make_massa_pastel('massa')), 400, 512, pontos_massa, L),
    ('recheio_queijo', item('recheio_queijo', 'Recheio de queijo', lambda: make_recheio_queijo('queijo')), 500, 256, pontos_recheio, L),
    ('recheio_carne', item('recheio_carne', 'Recheio de carne moída', lambda: make_recheio_carne('carne')), 450, 256, pontos_recheio, L),
    ('recheio_frango', item('recheio_frango', 'Recheio de frango', lambda: make_recheio_frango('frango')), 450, 256, pontos_recheio, L),
    ('pastel_cru', item('pastel_cru', 'Pastel cru', lambda: make_pastel('pastel', 'cru')), 600, 512, None, L),
    ('pastel_pronto', item('pastel_pronto', 'Pastel frito', lambda: make_pastel('pastel', 'pronto')), 600, 512, None, L),
    ('pastel_queimado', item('pastel_queimado', 'Pastel queimado', lambda: make_pastel('pastel', 'queimado')), 600, 512, None, L),
]
