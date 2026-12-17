import json, math, random
from shapely.geometry import LineString, Polygon, Point, box
from shapely.ops import unary_union
from shapely import affinity

K, B, S = -0.8419, 1389.08, 1.3745
D = (1 / math.hypot(1, K), K / math.hypot(1, K))
N = (-D[1], D[0])
U0 = 2000.0


def tr(x, y):
    rx, ry = x, y - B
    return ((rx * D[0] + ry * D[1]) * S - U0, (rx * N[0] + ry * N[1]) * S)


RUAS = {
    'avenida_orla': ([(-700, 0), (700, 0)], 24),
    'avenida_central': ([(-720, -92), (-346, -214), (489, -319)], 16),
    'rua_paralela_1': ([(-800, -311), (-250, -403), (480, -470)], 12),
    'rua_paralela_2': ([(-800, -520), (-250, -598), (480, -655)], 11),
    'transversal_1': ([(-345, -1022), (-344, 20)], 11),
    'transversal_2': ([(-139, -848), (-172, 20)], 11),
    'transversal_3': ([(50, -608), (12, 20)], 11),
    'transversal_4': ([(155, -493), (109, 20)], 11),
    'transversal_5': ([(357, -900), (351, 20)], 11),
    'rua_vila': ([(-280, -950), (-245, -600)], 9),
    'transversal_6': ([(-262, -598), (-258, 20)], 10),
    'transversal_7': ([(-60, -760), (-80, 20)], 10),
    'transversal_8': ([(240, -800), (232, 20)], 10),
    'rua_paralela_0': ([(-176, -85), (489, -160)], 10),
    'rua_meio_1': ([(-720, -195), (-346, -300), (489, -395)], 10),
    'rua_meio_2': ([(-800, -415), (-250, -500), (480, -562)], 10),
}
U1, U2, V1, V2 = -380.0, 390.0, -740.0, 0.0


def linha(nome):
    pts, w = RUAS[nome]
    p = [tuple(map(float, q)) for q in pts]
    if nome == 'avenida_orla':
        p = [(U1 - 100, 0.0), (U2 + 100, 0.0)]
    ls = LineString(p)
    if nome.startswith('transversal'):
        ls = ls.intersection(box(-2000, -5000, 2000, 0))
    if nome == 'rua_vila':
        ls = ls.intersection(box(-2000, -5000, 2000, -598))
    return ls, w


janela = box(U1, V1, U2, V2)
linhas = {n: linha(n) for n in RUAS}
vila_c = (-235.0, -690.0)
linhas['rua_vila_anel'] = (Point(vila_c).buffer(48, 24).exterior, 8)
ruas_poly = unary_union([ls.buffer(w / 2, cap_style=2, join_style=1) for ls, w in linhas.values()]).intersection(janela.buffer(30))
area = janela.difference(ruas_poly)
quadras = [g for g in getattr(area, 'geoms', [area]) if g.area > 400]
praca = Point(vila_c).buffer(44, 24)
quadras = [q.difference(praca.buffer(0.5)) for q in quadras]
quadras = [g for q in quadras for g in getattr(q, 'geoms', [q]) if g.area > 400]
vila = Polygon([(-330, -600), (-130, -600), (-130, -740), (-330, -740)])

B_ = json.load(open('/home/user/cid/out/bounds.json'))


def dim(t):
    b = B_[t]
    return b['max'][0] - b['min'][0], b['max'][1] - b['min'][1]


rnd = random.Random(7)
CASAS = [k for k in B_ if k.startswith('casa_')]


def tipo_para(rua, v, u, na_vila):
    if na_vila:
        return rnd.choice(CASAS)
    if rua == 'avenida_orla':
        return rnd.choices(['torre_orla', 'predio_artdeco', 'predio_faixas_amarelo', 'predio_faixas_menta'], [4, 2, 2, 2])[0]
    if rua == 'avenida_central':
        return rnd.choices(['loja_toldo_azul', 'loja_toldo_tomate', 'predio_faixas_amarelo', 'predio_faixas_rosa', 'predio_artdeco'], [3, 3, 2, 2, 1])[0]
    return rnd.choices(['predio_faixas_amarelo', 'predio_faixas_menta', 'predio_faixas_rosa', 'loja_toldo_azul', 'loja_toldo_tomate', 'predio_artdeco'], [3, 3, 3, 1, 1, 1])[0]


def rua_mais_perto(p):
    best, bd = None, 1e9
    for n, (ls, w) in linhas.items():
        d = ls.distance(p)
        if d < bd:
            best, bd = n, d
    return best


CALCADA = 3.5
colocados = []
ocupado = []
for qi, q in enumerate(quadras):
    lote = q.buffer(-CALCADA, join_style=2)
    if lote.is_empty:
        continue
    for lp in getattr(lote, 'geoms', [lote]):
        coords = list(lp.exterior.coords)
        if lp.exterior.is_ccw is False:
            coords = coords[::-1]
        for i in range(len(coords) - 1):
            a, b = coords[i], coords[i + 1]
            L = math.hypot(b[0] - a[0], b[1] - a[1])
            if L < 8:
                continue
            ex, ey = (b[0] - a[0]) / L, (b[1] - a[1]) / L
            nx, ny = ey, -ex
            mid = Point((a[0] + b[0]) / 2 + nx * 6, (a[1] + b[1]) / 2 + ny * 6)
            rua = rua_mais_perto(mid)
            t = 1.0
            while t < L - 4:
                px, py = a[0] + ex * t, a[1] + ey * t
                na_vila = vila.contains(Point(px, py))
                tp = tipo_para(rua, py, px, na_vila)
                w, d = dim(tp)
                if t + w > L - 0.5:
                    break
                cx = px + ex * w / 2 - nx * d / 2
                cy = py + ey * w / 2 - ny * d / 2
                ang = math.atan2(-nx, ny) if False else math.atan2(ny, nx) + math.pi / 2
                fp = affinity.rotate(box(-w / 2, -d / 2, w / 2, d / 2), ang, origin=(0, 0), use_radians=True)
                fp = affinity.translate(fp, cx, cy)
                gap = 2.5 if na_vila else 2.2
                if lp.buffer(0.3).contains(fp) and not any(fp.intersects(o) for o in ocupado):
                    colocados.append({'tipo': tp, 'x': cx, 'y': cy, 'rot': ang, 'rua': rua, 'w': w, 'd': d,
                                      'frente': (px + ex * w / 2 + nx * 1.6, py + ey * w / 2 + ny * 1.6), 'quadra': qi})
                    ocupado.append(fp.buffer(gap / 2))
                    t += w + gap
                else:
                    t += 2.0

loja_alvo = Point(20.0, -200.0)
lojas = [c for c in colocados if c['tipo'] == 'loja_toldo_tomate' and c['rua'] == 'avenida_central']
loja = min(lojas, key=lambda c: Point(c['x'], c['y']).distance(loja_alvo))
loja['papel'] = 'loja'
LP = Point(loja['frente'])


def dist(c):
    return Point(c['frente']).distance(LP)


def dist_rua(c):
    return abs(c['frente'][0] - LP.x) + abs(c['frente'][1] - LP.y)


livres = [c for c in colocados if 'papel' not in c and not c['tipo'].startswith('casa_')]
alvos_terreno = [(-250, -60), (100, -290), (-40, -230), (260, -380), (-300, -420), (80, -560), (330, -150), (-150, -560)]
terrenos = []
tw, td = dim('terreno_vende')
for ax, ay in alvos_terreno:
    cand = sorted(livres, key=lambda c: math.hypot(c['x'] - ax, c['y'] - ay))
    for c in cand[:20]:
        if c.get('papel'):
            continue
        fp = affinity.rotate(box(-tw / 2, -td / 2, tw / 2, td / 2), c['rot'], origin=(0, 0), use_radians=True)
        nx, ny = math.cos(c['rot'] - math.pi / 2), math.sin(c['rot'] - math.pi / 2)
        cx = c['frente'][0] - nx * (1.6 + td / 2)
        cy = c['frente'][1] - ny * (1.6 + td / 2)
        fp = affinity.translate(fp, cx, cy)
        outros = [o for o, cc in zip(ocupado, colocados) if cc is not c]
        qd = quadras[c['quadra']].buffer(-CALCADA + 0.3, join_style=2)
        viz = [cc for o, cc in zip(ocupado, colocados) if cc is not c and o.intersects(fp)]
        if qd.contains(fp) and all(not cc.get('papel') for cc in viz):
            for cc in viz:
                colocados.remove(cc)
                livres.remove(cc) if cc in livres else None
            c.update({'tipo': 'terreno_vende', 'x': cx, 'y': cy, 'w': tw, 'd': td, 'papel': 'terreno'})
            terrenos.append(c)
            ocupado = [affinity.translate(affinity.rotate(box(-cc['w'] / 2, -cc['d'] / 2, cc['w'] / 2, cc['d'] / 2), cc['rot'], origin=(0, 0), use_radians=True), cc['x'], cc['y']) for cc in colocados]
            break

enderecos = []
pool = [c for c in colocados if 'papel' not in c]
for faixa, lo, hi, n in (('perto', 30, 170, 8), ('medio', 170, 360, 8), ('longe', 360, 1e9, 8)):
    cs = [c for c in pool if lo <= dist(c) < hi]
    rnd.shuffle(cs)
    escolhidos = []
    for c in sorted(cs, key=lambda c: rnd.random()):
        if all(math.hypot(c['frente'][0] - e['frente'][0], c['frente'][1] - e['frente'][1]) > 45 for e in escolhidos):
            escolhidos.append(c)
        if len(escolhidos) == n:
            break
    for c in escolhidos:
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

arvores = []
for n, (ls, w) in linhas.items():
    if n == 'avenida_orla':
        continue
    for s in (-1, 1):
        off = ls.parallel_offset(w / 2 + 1.6, 'left' if s > 0 else 'right')
        for g in getattr(off, 'geoms', [off]):
            L = g.length
            k = 0.0
            while k < L:
                p = g.interpolate(k)
                if janela.buffer(-3).contains(p) and not any(o.buffer(1.5).contains(p) for o in ocupado) and not ruas_poly.buffer(-0.5).contains(p):
                    arvores.append((p.x, p.y))
                k += 34.0
arvores = [a for a in arvores if not praca.contains(Point(a))]
rp = random.Random(3)
for i in range(18):
    a = rp.random() * 2 * math.pi
    r = 12 + rp.random() * 26
    arvores.append((vila_c[0] + math.cos(a) * r, vila_c[1] + math.sin(a) * r))

orla = {'calcadao': (12.0, 22.0), 'areia': (22.0, 95.0), 'mar': (95.0, 260.0)}
quiosques = [(x, 17.0) for x in range(-340, 380, 120)]
postos = [(x, 62.0) for x in range(-280, 380, 230)]
palmeiras = [(x, 13.6) for x in range(-376, 386, 22) if all(abs(x - q[0]) > 10 for q in quiosques)]

out = {
    'unidade': 'metro', 'eixos': 'x ao longo da praia, y positivo para o mar',
    'janela': [U1, V1, U2, V2],
    'ruas': {n: {'pontos': list(ls.coords) if hasattr(ls, 'coords') else [list(g.coords) for g in ls.geoms], 'largura': w} for n, (ls, w) in linhas.items()},
    'ruas_poly': [list(g.exterior.coords) for g in getattr(ruas_poly, 'geoms', [ruas_poly])],
    'quadras': [{'ext': list(q.exterior.coords), 'furos': [list(i.coords) for i in q.interiors]} for q in quadras],
    'praca': list(praca.exterior.coords),
    'predios': colocados, 'arvores': arvores, 'orla': orla, 'quiosques': quiosques, 'postos': postos, 'palmeiras': palmeiras,
}
json.dump(out, open('/home/user/cid/out/layout.json', 'w'))
from collections import Counter
print('quadras', len(quadras), 'predios', len(colocados), Counter(c['tipo'] for c in colocados))
print('terrenos', [(c['id'], c['dist_reta_m']) for c in terrenos])
print('enderecos', [(c['id'], c['faixa'], c['dist_reta_m']) for c in sorted(enderecos, key=dist)])
print('arvores', len(arvores), 'loja', loja['x'], loja['y'])
