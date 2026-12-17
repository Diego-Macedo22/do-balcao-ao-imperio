import json, math, random
from shapely.geometry import LineString, Polygon, Point, box, MultiLineString
from shapely.ops import unary_union, split
from shapely import affinity
from collections import Counter

U1, U2, V1, V2 = -460.0, 460.0, -830.0, 0.0
rnd = random.Random(21)


def suave(pts, n=8):
    if len(pts) < 3:
        return pts
    P = [pts[0]] + pts + [pts[-1]]
    out = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        for k in range(n):
            t = k / n
            t2, t3 = t * t, t * t * t
            out.append(tuple(0.5 * ((2 * p1[j]) + (-p0[j] + p2[j]) * t + (2 * p0[j] - 5 * p1[j] + 4 * p2[j] - p3[j]) * t2 + (-p0[j] + 3 * p1[j] - 3 * p2[j] + p3[j]) * t3) for j in (0, 1)))
    out.append(tuple(pts[-1]))
    return out


ROT = {'rotatoria_central': ((40.0, -232.0), 24.0), 'rotatoria_sul': ((88.0, -668.0), 22.0), 'rotatoria_latina': ((-300.0, -258.0), 19.0)}

R = {}


def rua(nome, pts, w, tipo='rua', liso=True):
    R[nome] = (suave(pts) if liso else pts, w, tipo)


rua('avenida_orla', [(-560, 0), (560, 0)], 22, 'avenida', False)
rua('rua_atlantica', [(-520, -72), (-300, -80), (-80, -66), (150, -74), (330, -64), (520, -82)], 10)
rua('avenida_central', [(-520, -152), (-300, -258), (-150, -196), (40, -232), (200, -214), (340, -190), (520, -206)], 16, 'avenida')
for i, (x, dx, ye) in enumerate(((-410, -8, -160), (-325, 6, -170), (-235, -10, -205), (-150, 4, -200), (-62, 8, -220),
                                 (130, -6, -230), (225, 10, -215), (318, -6, -200), (405, 8, -205))):
    rua('rua_praia_%d' % (i + 1), [(x, 2), (x + dx * 0.4, -40), (x + dx, ye)], 10, 'rua', True)
rua('rua_da_rotatoria', [(36, 2), (44, -120), (40, -232)], 12)
rua('rua_das_palmeiras', [(-470, -258), (-420, -262), (-300, -258)], 10)
rua('rua_latina_norte', [(-300, -258), (-320, -330), (-345, -360)], 10)
rua('rua_latina_leste', [(-300, -258), (-240, -300), (-180, -330)], 10)
rua('travessa_colibri', [(-410, -160), (-420, -220), (-405, -262)], 8, 'travessa')
rua('travessa_bem_te_vi', [(-405, -262), (-430, -320), (-410, -360)], 8, 'travessa')
rua('rua_das_flores', [(-470, -362), (-345, -360), (-250, -350), (-175, -338)], 10)
rua('rua_do_centro', [(-150, -200), (-170, -270), (-175, -338)], 10)
rua('rua_do_parque_norte', [(-175, -338), (-60, -330), (78, -340)], 10)
rua('avenida_do_parque', [(40, -232), (58, -300), (80, -400), (70, -520), (95, -600), (88, -668)], 14, 'avenida')
rua('rua_do_mercado', [(130, -230), (145, -300), (128, -390)], 10)
rua('rua_da_igreja', [(225, -215), (212, -290), (236, -392)], 10)
rua('rua_europa', [(318, -200), (300, -270), (322, -340), (306, -405)], 10)
rua('rua_lisboa', [(405, -205), (418, -290), (398, -405)], 10)
rua('travessa_sevilha', [(236, -330), (306, -330)], 8, 'travessa')
rua('rua_do_estadio', [(70, -400), (200, -392), (330, -404), (520, -396)], 12)
rua('rua_bonita', [(-175, -338), (-185, -440), (-170, -535)], 10)
rua('rua_do_parque_sul', [(-170, -535), (-50, -545), (70, -520)], 10)
rua('rua_do_condominio', [(-170, -535), (-160, -600), (-162, -675)], 10)
rua('rua_maple', [(-470, -440), (-380, -420), (-280, -452), (-185, -440)], 10)
rua('rua_oak', [(-470, -545), (-370, -565), (-270, -530), (-170, -535)], 10)
rua('rua_pine', [(-345, -360), (-330, -440), (-352, -545), (-336, -655)], 10)
rua('travessa_cedar', [(-280, -452), (-262, -500)], 8, 'beco')
rua('travessa_birch', [(-420, -428), (-412, -485)], 8, 'beco')
rua('travessa_elm', [(-260, -540), (-250, -600)], 8, 'beco')
rua('travessa_willow', [(-420, -560), (-428, -615)], 8, 'beco')
rua('rua_sakura', [(330, -404), (318, -500), (340, -580), (320, -660)], 10)
rua('rua_hanami', [(330, -490), (400, -505), (470, -495)], 10)
rua('travessa_bambu', [(400, -505), (408, -580)], 8, 'travessa')
rua('rua_mista', [(95, -600), (200, -585), (330, -585), (470, -598)], 10)
rua('avenida_sul', [(-520, -652), (-336, -655), (-150, -672), (88, -668), (250, -676), (320, -660), (520, -665)], 14, 'avenida')
rua('rua_dos_ipes', [(-470, -752), (-300, -770), (-120, -738), (88, -668)], 10)
rua('rua_das_mansoes', [(88, -668), (140, -745), (300, -760), (470, -742)], 10)
rua('rua_do_mirante', [(-250, -662), (-232, -760), (-250, -840)], 10)
rua('rua_da_colina', [(300, -760), (290, -840)], 10)
rua('rua_mirante_oeste', [(-470, -652), (-470, -840)], 10, 'rua', False)

ILHAS = unary_union([Point(c).buffer(r - 4.5, 32) for c, r in ROT.values()])
for nm, (c, r) in ROT.items():
    ring = Point(c).buffer(r, 48).exterior
    R[nm] = (list(ring.coords), 9, 'rotatoria')

janela = box(U1, V1, U2, V2)
linhas = {}
for n, (pts, w, tp) in R.items():
    ls = LineString(pts)
    if tp != 'rotatoria':
        ls = ls.difference(ILHAS)
    if n != 'avenida_orla':
        ls = ls.intersection(janela.buffer(40))
    if ls.is_empty:
        continue
    if ls.geom_type == 'MultiLineString':
        ls = max(ls.geoms, key=lambda g: g.length) if n.startswith('beco') else ls
    linhas[n] = (ls, w, tp)

becos = [n for n, (_, _, tp) in linhas.items() if tp == 'beco']
balao = unary_union([Point(linhas[n][0].coords[-1]).buffer(11, 24) for n in becos])


def poligono_ruas():
    return unary_union([ls.buffer(w / 2, cap_style=1 if tp == 'beco' else 2, join_style=1) for ls, w, tp in linhas.values()] + [balao]).intersection(janela.buffer(30))


ruas_poly = poligono_ruas()
area = janela.difference(ruas_poly)
quadras = [g for g in getattr(area, 'geoms', [area]) if g.area > 300]

BAIRROS = {
    'orla_apartamentos': Polygon([(-470, 5), (470, 5), (470, -78), (-470, -78)]),
    'centro': Polygon([(-330, -78), (470, -78), (470, -205), (330, -195), (215, -215), (130, -232), (40, -232), (-150, -200), (-300, -258), (-470, -150), (-470, -78)]),
    'latino': Polygon([(-470, -150), (-300, -258), (-150, -200), (-175, -338), (-175, -365), (-470, -365)]),
    'centro_sul': Polygon([(-170, -200), (40, -232), (128, -232), (128, -395), (60, -395), (55, -338), (-175, -338)]),
    'europeu': Polygon([(128, -232), (470, -200), (470, -400), (128, -395)]),
    'parque': Polygon([(-178, -338), (60, -338), (80, -400), (70, -525), (-175, -540)]),
    'eua': Polygon([(-470, -365), (-175, -340), (-170, -660), (-470, -660)]),
    'estadio': Polygon([(75, -400), (325, -400), (325, -590), (90, -600)]),
    'asiatico': Polygon([(325, -400), (470, -400), (470, -665), (320, -665)]),
    'condominio': Polygon([(-170, -540), (95, -525), (95, -670), (-170, -672)]),
    'misto': Polygon([(95, -590), (325, -590), (325, -676), (95, -676)]),
    'nobre': Polygon([(-470, -660), (470, -660), (470, -840), (-470, -840)]),
}


def bairro_de(g):
    c = g.representative_point()
    for n, P in BAIRROS.items():
        if P.contains(c):
            return n
    return 'misto'


ilha_pol = []
qinfo = []
for q in quadras:
    b = bairro_de(q)
    if ILHAS.buffer(1.0).contains(q.representative_point()):
        b = 'ilha'
    qinfo.append({'pol': q, 'bairro': b})


def especial(pt, nome):
    best = min(qinfo, key=lambda d: d['pol'].distance(Point(pt)) if not d['pol'].contains(Point(pt)) else -1)
    best['especial'] = nome
    return best


especial((-70, -440), 'parque')
especial((210, -495), 'estadio')
especial((-60, -600), 'condominio')
especial((-75, -265), 'shopping')
especial((360, -290), 'praca_igreja')

B_ = json.load(open('/home/user/cid/out/bounds.json'))


def dim(t):
    b = B_[t]
    return b['max'][0] - b['min'][0], b['max'][1] - b['min'][1]


PREDIOS = ['predio_faixas_amarelo', 'predio_faixas_menta', 'predio_faixas_rosa', 'predio_artdeco']
LOJAS = ['loja_toldo_azul', 'loja_toldo_tomate']
CASAS_BAIRRO = {
    'latino': (['casa_brasileira', 'casa_latina', 'casa_africana', 'casa_arabe'], [4, 2, 3, 1]),
    'eua': (['casa_americana', 'casa_craftsman', 'casa_gambrel', 'casa_suburbio', 'casa_toronto', 'casa_vitoriana', 'casa_cerquinha', 'casa_escandinava'], [3, 3, 3, 3, 3, 3, 3, 1]),
    'europeu': (['casa_espanhola', 'casa_portuguesa', 'casa_italiana', 'casa_francesa', 'casa_alema', 'casa_bavara', 'casa_europeia', 'casa_inglesa', 'casa_holandesa'], [4, 4, 3, 3, 2, 2, 2, 2, 2]),
    'asiatico': (['casa_japonesa', 'casa_chinesa', 'casa_tailandesa', 'casa_indiana'], [4, 3, 2, 1]),
    'nobre': (['mansao_branca', 'mansao_colonial', 'mansao_moderna'], [1, 1, 1]),
    'misto': (['casa_brasileira', 'casa_americana', 'casa_inglesa', 'casa_europeia', 'casa_escandinava', 'casa_suburbio', 'casa_francesa', 'casa_craftsman'], [2, 2, 1, 1, 1, 1, 1, 1]),
}
CASA_CONDOMINIO = 'casa_escandinava'


def escolhe(bairro, rua_tipo, nome_rua):
    if bairro == 'orla_apartamentos':
        if nome_rua == 'avenida_orla':
            return rnd.choices(['torre_orla', 'predio_artdeco', 'predio_faixas_amarelo', 'predio_faixas_menta'], [4, 2, 2, 2])[0], 0.0, 2.2
        return rnd.choices(PREDIOS + LOJAS, [3, 3, 3, 1, 1, 1])[0], 0.0, 2.2
    if bairro in ('centro', 'centro_sul'):
        if rua_tipo == 'avenida':
            return rnd.choices(LOJAS + PREDIOS, [3, 3, 2, 1, 2, 1])[0], 0.0, 2.4
        return rnd.choices(LOJAS + PREDIOS + ['casa_brasileira', 'casa_europeia'], [2, 2, 2, 1, 2, 1, 1, 1])[0], 0.5, 3.0
    cs, ws = CASAS_BAIRRO.get(bairro, CASAS_BAIRRO['misto'])
    if bairro == 'nobre':
        return rnd.choices(cs, ws)[0], 7.0, 22.0
    if bairro in ('latino', 'europeu', 'misto') and rnd.random() < (0.22 if bairro == 'misto' else 0.1):
        return rnd.choice(['predio_faixas_rosa', 'predio_faixas_menta', 'predio_artdeco']), 1.0, 4.0
    if bairro in ('latino', 'europeu', 'misto') and rua_tipo == 'avenida' and rnd.random() < 0.35:
        return rnd.choice(LOJAS), 0.5, 3.0
    if bairro == 'latino':
        return rnd.choices(cs, ws)[0], 3.0, 3.0
    if bairro == 'eua':
        return rnd.choices(cs, ws)[0], 5.0, 6.0
    return rnd.choices(cs, ws)[0], 3.5, 4.0


def rua_mais_perto(p):
    best, bd = None, 1e9
    for n, (ls, w, tp) in linhas.items():
        d = ls.distance(p)
        if d < bd:
            best, bd = n, d
    return best


CALCADA = 3.5
colocados = []
ocupado = []


def fp_de(w, d, cx, cy, ang):
    return affinity.translate(affinity.rotate(box(-w / 2, -d / 2, w / 2, d / 2), ang, origin=(0, 0), use_radians=True), cx, cy)


def coloca(tp, cx, cy, ang, extra, gap, lote=None):
    w, d = dim(tp)
    fp = fp_de(w, d, cx, cy, ang)
    if lote is not None and not lote.buffer(0.3).contains(fp):
        return None
    if any(fp.intersects(o) for o in ocupado):
        return None
    c = {'tipo': tp, 'x': cx, 'y': cy, 'rot': ang, 'w': w, 'd': d, **extra}
    colocados.append(c)
    ocupado.append(fp.buffer(gap / 2))
    return c


def anda_borda(qi, q, bairro):
    lote = q.buffer(-CALCADA, join_style=2)
    for lp in getattr(lote, 'geoms', [lote]):
        if lp.is_empty or lp.area < 60:
            continue
        ring = lp.exterior
        if not ring.is_ccw:
            ring = LineString(list(ring.coords)[::-1])
        ring = LineString(ring.coords).simplify(1.2)
        L = ring.length
        t = rnd.uniform(0, 4)
        falhas = 0
        while t < L - 2:
            a = ring.interpolate(max(0, t - 3))
            b = ring.interpolate(min(L, t + 3))
            ex, ey = b.x - a.x, b.y - a.y
            n_ = math.hypot(ex, ey) or 1
            ex, ey = ex / n_, ey / n_
            nx, ny = ey, -ex
            p = ring.interpolate(t)
            nome_rua = rua_mais_perto(Point(p.x + nx * 6, p.y + ny * 6))
            tp_rua = linhas[nome_rua][2]
            tp, recuo, gap = escolhe(bairro, tp_rua, nome_rua)
            w, d = dim(tp)
            cx = p.x + ex * w / 2 - nx * (recuo + d / 2)
            cy = p.y + ey * w / 2 - ny * (recuo + d / 2)
            ang = math.atan2(ny, nx) + math.pi / 2
            fx, fy = p.x + ex * w / 2 + nx * 1.6, p.y + ey * w / 2 + ny * 1.6
            c = coloca(tp, cx, cy, ang, {'rua': nome_rua, 'frente': (fx, fy), 'quadra': qi, 'bairro': bairro}, gap, lp)
            if c:
                t += w + gap
                falhas = 0
                if bairro == 'nobre':
                    pw, pd = dim('piscina')
                    px = cx - nx * (d / 2 + 2 + pd / 2)
                    py = cy - ny * (d / 2 + 2 + pd / 2)
                    coloca('piscina', px, py, ang, {'quadra': qi, 'bairro': bairro, 'papel': 'enfeite'}, 1.0, lp)
            else:
                t += 2.5
                falhas += 1


for qi, d in enumerate(qinfo):
    if d.get('especial') or d['bairro'] in ('ilha', 'parque', 'estadio', 'condominio'):
        continue
    anda_borda(qi, d['pol'], d['bairro'])

ENF = []
QUADRAS_EXTRA = [0]


def enfeite(tp, x, y, rz, z=None):
    ENF.append({'tipo': tp, 'x': x, 'y': y, 'rot': rz, **({'z': z} if z is not None else {})})


AREAS = {'parques': [], 'lagos': [], 'caminhos': [], 'pracas': [], 'estacionamentos': [], 'muros': [], 'ruas_internas': [], 'gramados': [], 'pisos': []}
rp = random.Random(5)
arvores = []


def arvores_em(P, dens, evitar=None, margem=4):
    n = int(P.area / dens)
    minx, miny, maxx, maxy = P.bounds
    k = 0
    while n > 0 and k < n * 60 + 200:
        k += 1
        p = Point(rp.uniform(minx, maxx), rp.uniform(miny, maxy))
        if P.buffer(-margem).contains(p) and (evitar is None or not evitar.contains(p)) and not any(o.contains(p) for o in ocupado):
            arvores.append((p.x, p.y, round(rp.uniform(0.8, 1.3), 2)))
            n -= 1


for qi, d in enumerate(qinfo):
    q = d['pol']
    e = d.get('especial')
    if e == 'parque':
        P = q.buffer(-CALCADA, join_style=2)
        AREAS['parques'].append(P)
        c = P.centroid
        lago = Point(c.x - 30, c.y - 10).buffer(1, 32)
        lago = affinity.scale(lago, 48, 30)
        lago = affinity.rotate(lago, 18)
        lago = lago.union(Point(c.x + 8, c.y - 26).buffer(18, 24)).buffer(4).buffer(-4)
        AREAS['lagos'].append(lago)
        cam = []
        bx0, by0, bx1, by1 = P.bounds
        for pts in ([(bx0, c.y + 35), (c.x - 40, c.y + 50), (c.x + 30, c.y + 30), (bx1, c.y + 40)],
                    [(c.x + 5, by1), (c.x + 40, c.y + 10), (c.x + 50, c.y - 50), (c.x + 10, by0)],
                    [(bx0, c.y - 60), (c.x - 60, c.y - 55), (c.x - 10, c.y - 70), (c.x + 50, c.y - 50)]):
            cam.append(LineString(suave(pts)).buffer(2.4).intersection(P))
        caminhos = unary_union(cam).difference(lago.buffer(1.5))
        AREAS['caminhos'].append(caminhos)
        ocupado.append(lago.buffer(2))
        ocupado.append(caminhos)
        enfeite('parquinho', c.x + 70, c.y + 5, 0.3)
        ocupado.append(Point(c.x + 70, c.y + 5).buffer(7))
        enfeite('quadra_poli', c.x - 75, c.y + 72, 0.08)
        ocupado.append(fp_de(31, 18, c.x - 75, c.y + 72, 0.08).buffer(1))
        for s in range(14):
            g = caminhos.boundary
            pt = g.interpolate(rp.uniform(0, g.length))
            if P.buffer(-3).contains(pt) and not lago.buffer(1).contains(pt):
                enfeite('banco_praca', pt.x, pt.y, rp.uniform(0, 6.28))
        arvores_em(P, 260, lago.buffer(3), 3)
    elif e == 'estadio':
        P = q.buffer(-CALCADA, join_style=2)
        AREAS['pisos'].append(P)
        c = P.centroid
        enfeite('estadio', c.x, c.y, 0.0)
        est = fp_de(140, 116, c.x, c.y, 0.0)
        ocupado.append(est)
        AREAS['gramados'].append(P.difference(est.buffer(10)).buffer(-1.5))
        arvores_em(P.difference(est.buffer(6)), 500, None, 2)
    elif e == 'shopping':
        P = q.buffer(-CALCADA, join_style=2)
        AREAS['estacionamentos'].append(P)
        c = P.centroid
        ls_ = linhas['avenida_central'][0]
        pp = ls_.interpolate(ls_.project(c))
        ang = math.atan2(pp.y - c.y, pp.x - c.x) - math.pi / 2
        x0 = c.x - math.cos(ang - math.pi / 2) * 6
        y0 = c.y - math.sin(ang - math.pi / 2) * 6
        sh = {'tipo': 'shopping', 'x': x0, 'y': y0, 'rot': ang, 'w': 78, 'd': 53, 'papel': 'rival', 'marca': 'shopping', 'quadra': qi, 'bairro': d['bairro'],
              'frente': (x0 + math.cos(ang - math.pi / 2) * 29, y0 + math.sin(ang - math.pi / 2) * 29)}
        colocados.append(sh)
        ocupado.append(fp_de(80, 55, x0, y0, ang))
        arvores_em(P.difference(fp_de(84, 80, x0, y0, ang)), 700, None, 3)
    elif e == 'praca_igreja':
        P = q.buffer(-CALCADA, join_style=2)
        AREAS['pracas'].append(P)
        c = P.centroid
        ls_ = linhas['rua_europa'][0]
        pp = ls_.interpolate(ls_.project(c))
        ang = math.atan2(pp.y - c.y, pp.x - c.x) - math.pi / 2
        gx = c.x - math.cos(ang - math.pi / 2) * 8
        gy = c.y - math.sin(ang - math.pi / 2) * 8
        enfeite('igreja_barroca', gx, gy, ang)
        ocupado.append(fp_de(18, 29, gx, gy, ang).buffer(2))
        fx_ = gx + math.cos(ang - math.pi / 2) * 22
        fy_ = gy + math.sin(ang - math.pi / 2) * 22
        AREAS['pracas'].append(Point(fx_, fy_).buffer(7, 24))
        for k in range(8):
            a = k * math.pi / 4
            enfeite('banco_praca', fx_ + math.cos(a) * 10, fy_ + math.sin(a) * 10, a + math.pi / 2)
        arvores_em(P.difference(fp_de(30, 70, gx, gy, ang)), 220, None, 3)
    elif e == 'condominio':
        P = q.buffer(-CALCADA, join_style=2)
        AREAS['gramados'].append(P)
        AREAS['muros'].append(P.buffer(-0.5, join_style=2).exterior)
        if P.geom_type != 'Polygon':
            P = max(P.geoms, key=lambda g: g.area)
        nucleo = P.buffer(-26, join_style=2)
        if nucleo.geom_type != 'Polygon':
            nucleo = max(nucleo.geoms, key=lambda g: g.area)
        AREAS['ruas_internas'].append(nucleo.buffer(7, join_style=2).difference(nucleo))
        ls_ = linhas['rua_do_parque_sul'][0]
        c = P.centroid
        ent = P.exterior.interpolate(P.exterior.project(ls_.interpolate(ls_.project(c))))
        nl = nucleo.exterior.interpolate(nucleo.exterior.project(ent))
        AREAS['ruas_internas'].append(LineString([(ent.x, ent.y), (nl.x, nl.y)]).buffer(3.5, cap_style=2))
        ang = math.atan2(nl.y - ent.y, nl.x - ent.x) + math.pi / 2
        enfeite('guarita', ent.x + math.cos(ang) * 9 + (nl.x - ent.x) * 0.15, ent.y + math.sin(ang) * 9 + (nl.y - ent.y) * 0.15, ang)
        AREAS['portao'] = [ent.x, ent.y]
        portao = Point(ent.x, ent.y).buffer(6)
        AREAS['muros'][-1] = AREAS['muros'][-1].difference(portao)
        ocupado.append(nucleo.buffer(7, join_style=2).difference(nucleo).buffer(0.5))
        ocupado.append(LineString([(ent.x, ent.y), (nl.x, nl.y)]).buffer(5))
        ocupado.append(Point(ent.x, ent.y).buffer(12))
        w, dd = dim(CASA_CONDOMINIO)
        for lado, base in (('fora', nucleo.buffer(7, join_style=2)), ('dentro', nucleo)):
            ring = base.exterior
            if not ring.is_ccw:
                ring = LineString(list(ring.coords)[::-1])
            ring = LineString(ring.coords).simplify(1.0)
            Lr = ring.length
            t = 3.0
            while t < Lr - 3:
                a = ring.interpolate(max(0, t - 2)); b = ring.interpolate(min(Lr, t + 2))
                ex, ey = b.x - a.x, b.y - a.y
                n_ = math.hypot(ex, ey) or 1
                ex, ey = ex / n_, ey / n_
                nx, ny = ey, -ex
                s = -1 if lado == 'fora' else 1
                p = ring.interpolate(t)
                cx = p.x + ex * w / 2 - s * nx * (3 + dd / 2)
                cy = p.y + ey * w / 2 - s * ny * (3 + dd / 2)
                ang2 = math.atan2(s * ny, s * nx) + math.pi / 2
                c2 = coloca(CASA_CONDOMINIO, cx, cy, ang2, {'quadra': qi, 'bairro': 'condominio', 'frente': (p.x + ex * w / 2 + s * nx * 1.5, p.y + ey * w / 2 + s * ny * 1.5)}, 5.0, P.buffer(-1.5))
                t += (w + 5.0) if c2 else 2.0
        arvores_em(P, 380, None, 3)
    elif d['bairro'] == 'ilha':
        AREAS['gramados'].append(q)
        c = q.centroid
        enfeite('fonte', c.x, c.y, 0.0)
        for k in range(6):
            a = k * math.pi / 3
            rr = (q.area / math.pi) ** 0.5 * 0.65
            arvores.append((c.x + math.cos(a) * rr, c.y + math.sin(a) * rr, 0.9))
    else:
        b = d['bairro']
        if b in ('orla_apartamentos', 'centro', 'centro_sul'):
            inner = q.buffer(-17, join_style=2)
            dens = 900
        else:
            inner = q.buffer(-CALCADA - 0.6, join_style=2)
            dens = 420 if b != 'nobre' else 260
        for g in getattr(inner, 'geoms', [inner]):
            if g.area > 120:
                AREAS['gramados'].append(g)
                if b in ('orla_apartamentos', 'centro', 'eua', 'latino') and g.area > 2600 and QUADRAS_EXTRA[0] < 7:
                    c = g.centroid
                    mrr = g.minimum_rotated_rectangle
                    cs_ = list(mrr.exterior.coords)
                    e0 = math.hypot(cs_[1][0] - cs_[0][0], cs_[1][1] - cs_[0][1]); e1 = math.hypot(cs_[2][0] - cs_[1][0], cs_[2][1] - cs_[1][1])
                    a_ = math.atan2(cs_[1][1] - cs_[0][1], cs_[1][0] - cs_[0][0]) if e0 > e1 else math.atan2(cs_[2][1] - cs_[1][1], cs_[2][0] - cs_[1][0])
                    fpq = fp_de(32, 19, c.x, c.y, a_)
                    if g.buffer(-1).contains(fpq) and not any(fpq.intersects(o) for o in ocupado):
                        enfeite('quadra_poli', c.x, c.y, a_)
                        ocupado.append(fpq)
                        QUADRAS_EXTRA[0] += 1
                arvores_em(g, dens, None, 2.5)

for n, (ls, w, tp) in linhas.items():
    if tp in ('beco', 'rotatoria') or n == 'avenida_orla':
        continue
    for s in ('left', 'right'):
        off = ls.parallel_offset(w / 2 + 1.6, s, join_style=2) if ls.geom_type == 'LineString' else None
        if off is None:
            continue
        for g in getattr(off, 'geoms', [off]):
            k = rnd.uniform(0, 12)
            while k < g.length:
                p = g.interpolate(k)
                if janela.buffer(-3).contains(p) and not any(o.buffer(1.5).contains(p) for o in ocupado) and not ruas_poly.buffer(-0.5).contains(p) and not any(Point(c['frente']).distance(p) < 4 for c in colocados if 'frente' in c):
                    arvores.append((p.x, p.y, 1.0))
                k += 30.0

loja_alvo = Point(10.0, -205.0)
cand = [c for c in colocados if c['tipo'] == 'loja_toldo_tomate' and c.get('rua') in ('avenida_central', 'rua_da_rotatoria')]
loja = min(cand, key=lambda c: Point(c['x'], c['y']).distance(loja_alvo))
loja['papel'] = 'loja'
LP = Point(loja['frente'])


def dist(c):
    return Point(c['frente']).distance(LP)


def dist_rua(c):
    return abs(c['frente'][0] - LP.x) + abs(c['frente'][1] - LP.y)


def troca(c, tp, papel, extra=None, gapf=0.0):
    w, d = dim(tp)
    nx, ny = math.cos(c['rot'] - math.pi / 2), math.sin(c['rot'] - math.pi / 2)
    cx = c['frente'][0] - nx * (1.6 + d / 2 + gapf)
    cy = c['frente'][1] - ny * (1.6 + d / 2 + gapf)
    fp = fp_de(w, d, cx, cy, c['rot'])
    qd = qinfo[c['quadra']]['pol'].buffer(-CALCADA + 0.3, join_style=2)
    if not qd.contains(fp):
        return False
    viz = [cc for cc in colocados if cc is not c and fp_de(cc['w'], cc['d'], cc['x'], cc['y'], cc['rot']).intersects(fp)]
    if any(cc.get('papel') not in (None, 'enfeite') for cc in viz):
        return False
    for cc in viz:
        colocados.remove(cc)
    c.update({'tipo': tp, 'x': cx, 'y': cy, 'w': w, 'd': d, 'papel': papel, **(extra or {})})
    return True


RIVAL = [('rival_restaurante', 'restaurante_1', (-150, -10)), ('rival_restaurante', 'restaurante_2', (250, -205)),
         ('rival_restaurante', 'restaurante_3', (-330, -440)), ('rival_farmacia', 'farmacia', (-20, -200)),
         ('rival_supermercado', 'supermercado', (190, -330))]
rivais = []
for tp, marca, alvo in RIVAL:
    cands = sorted([c for c in colocados if not c.get('papel') and c['bairro'] not in ('nobre', 'condominio')], key=lambda c: math.hypot(c['x'] - alvo[0], c['y'] - alvo[1]))
    for c in cands[:40]:
        if troca(c, tp, 'rival', {'marca': marca}):
            rivais.append(c)
            break
    else:
        print('SEM LUGAR', marca)

morada = None
cands = sorted([c for c in colocados if not c.get('papel') and c['bairro'] in ('centro_sul', 'misto', 'eua', 'latino', 'centro') and 140 < math.hypot(c['x'] - LP.x, c['y'] - LP.y) < 330],
               key=lambda c: (c['bairro'] not in ('centro_sul', 'eua'), math.hypot(c['x'] - LP.x, c['y'] - LP.y)))
for c in cands:
    if troca(c, 'motel_kitnets', 'casa_jogador'):
        morada = c
        c['id'] = 'casa_jogador'
        c['dist_reta_m'] = round(math.hypot(c['x'] - LP.x, c['y'] - LP.y), 1)
        break
else:
    print('SEM LUGAR motel')
print('MOTEL', morada and (morada['bairro'], round(morada['x']), round(morada['y']), morada['dist_reta_m']))

tw, td = dim('terreno_vende')
terrenos = []
cands = [c for c in colocados if not c.get('papel') and c['bairro'] not in ('nobre', 'condominio')]
rnd.shuffle(cands)
cands.sort(key=lambda c: 0 if c['bairro'] in ('centro', 'centro_sul', 'orla_apartamentos') else 1)
alvos_bairro = Counter({'centro': 6, 'centro_sul': 3, 'orla_apartamentos': 5, 'latino': 4, 'europeu': 4, 'eua': 4, 'asiatico': 3, 'misto': 3})
for c in cands:
    if alvos_bairro[c['bairro']] <= 0 or c.get('papel'):
        continue
    if any(math.hypot(c['x'] - t['x'], c['y'] - t['y']) < 55 for t in terrenos + [loja] + rivais):
        continue
    if troca(c, 'terreno_vende', 'terreno'):
        terrenos.append(c)
        alvos_bairro[c['bairro']] -= 1
ocupado = [fp_de(c['w'], c['d'], c['x'], c['y'], c['rot']) for c in colocados]

enderecos = []
pool = [c for c in colocados if not c.get('papel') and 'frente' in c]
for faixa, lo, hi, n in (('perto', 30, 200, 8), ('medio', 200, 420, 8), ('longe', 420, 1e9, 8)):
    cs = [c for c in pool if lo <= dist(c) < hi]
    rnd.shuffle(cs)
    esc = []
    for c in cs:
        if all(math.hypot(c['frente'][0] - e['frente'][0], c['frente'][1] - e['frente'][1]) > 55 for e in esc) and len({e['bairro'] for e in esc if e['bairro'] == c['bairro']}) < 3:
            esc.append(c)
        if len(esc) == n:
            break
    for c in esc:
        c['papel'] = 'endereco'
        c['faixa'] = faixa
        enderecos.append(c)
for i, c in enumerate(sorted(enderecos, key=dist)):
    c['id'] = 'endereco%02d' % i
    c['dist_reta_m'] = round(dist(c), 1)
    c['dist_ruas_m'] = round(dist_rua(c), 1)
for i, c in enumerate(sorted(terrenos, key=dist)):
    c['id'] = 'terreno%02d' % i
    c['dist_reta_m'] = round(dist(c), 1)
    c['area_m2'] = round(tw * td)
for c in rivais + [x for x in colocados if x.get('marca') == 'shopping']:
    c['id'] = 'rival_' + c['marca']
    c['dist_reta_m'] = round(dist(c), 1)
mans = [c for c in colocados if c['bairro'] == 'nobre' and c['tipo'].startswith('mansao_')]
for i, c in enumerate(mans):
    c['mansao'] = 'mansao%02d' % i
cond = [c for c in colocados if c['bairro'] == 'condominio']

arvores = [a for a in arvores if not ruas_poly.contains(Point(a[0], a[1])) and not any(o.contains(Point(a[0], a[1])) for o in ocupado)]

orla = {'calcadao': (12.0, 22.0), 'areia': (22.0, 95.0), 'mar': (95.0, 260.0)}
quiosques = [(x, 17.0) for x in (-400, -270, -130, 10, 150, 290, 420)]
postos = [(x, 66.0) for x in (-330, -40, 250)]
palmeiras = [(x, 13.6) for x in range(-450, 460, 22) if all(abs(x - q[0]) > 10 for q in quiosques)]
praia = []
rb = random.Random(8)
for x0 in range(-440, 450, 36):
    if any(abs(x0 - p[0]) < 14 for p in postos):
        continue
    if -230 < x0 < -150 or 320 < x0 < 400:
        continue
    praia.append({'tipo': 'guarda_sol', 'x': x0 + rb.uniform(-8, 8), 'y': rb.uniform(36, 72), 'rot': rb.uniform(-0.5, 0.5)})
praia.append({'tipo': 'quadra_volei', 'x': -190.0, 'y': 52.0, 'rot': 0.0})
praia.append({'tipo': 'quadra_volei', 'x': 360.0, 'y': 50.0, 'rot': 0.05})
area_praia = {'nome': 'ponto_da_praia', 'x': -190.0, 'y': 40.0}

out = {
    'unidade': 'metro', 'eixos': 'x ao longo da praia, y positivo para o mar',
    'janela': [U1, V1, U2, V2],
    'ruas': {n: {'pontos': list(ls.coords) if ls.geom_type == 'LineString' else [list(g.coords) for g in ls.geoms], 'largura': w, 'tipo': tp} for n, (ls, w, tp) in linhas.items()},
    'rotatorias': {n: {'centro': c, 'raio': r} for n, (c, r) in ROT.items()},
    'baloes': [list(Point(linhas[n][0].coords[-1]).coords[0]) for n in becos],
    'ruas_poly': [{'ext': list(g.exterior.coords), 'furos': [list(i.coords) for i in g.interiors]} for g in getattr(ruas_poly, 'geoms', [ruas_poly])],
    'quadras': [{'ext': list(d['pol'].exterior.coords), 'furos': [list(i.coords) for i in d['pol'].interiors], 'bairro': d['bairro'], 'especial': d.get('especial')} for d in qinfo],
    'bairros': {n: list(P.exterior.coords) for n, P in BAIRROS.items()},
    'areas': {k: ([{'ext': list(g.exterior.coords), 'furos': [list(i.coords) for i in g.interiors]} for gg in v for g in getattr(gg, 'geoms', [gg]) if g.geom_type == 'Polygon'] if k not in ('muros', 'portao') else ([[list(g.coords) for gg in v for g in getattr(gg, 'geoms', [gg])]] if k == 'muros' else v)) for k, v in AREAS.items()},
    'predios': colocados, 'enfeites': ENF + praia, 'arvores': arvores, 'orla': orla, 'quiosques': quiosques, 'postos': postos, 'palmeiras': palmeiras,
    'area_praia': area_praia,
}
json.dump(out, open('/home/user/cid/out/layout2.json', 'w'))
print('quadras', len(quadras), 'predios', len(colocados), Counter(c['tipo'] for c in colocados).most_common())
print('bairros', Counter(c['bairro'] for c in colocados))
print('terrenos', len(terrenos), Counter(c['bairro'] for c in terrenos))
print('rivais', [(c['marca'], round(c['x']), round(c['y'])) for c in rivais])
print('enderecos', [(c['id'], c['faixa'], c['bairro'], c['dist_reta_m']) for c in sorted(enderecos, key=dist)])
print('arvores', len(arvores), 'loja', round(loja['x']), round(loja['y']), 'mansoes', len(mans), 'condominio', len(cond), 'enfeites', Counter(e['tipo'] for e in ENF + praia))
