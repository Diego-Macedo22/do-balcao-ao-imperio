import bpy, bmesh, sys, os, json, math, random
from mathutils import Vector

args = sys.argv[sys.argv.index('--') + 1:]
OUT = args[0]
L = json.load(open('/home/user/cid/out/layout2.json'))
BND = json.load(open('/home/user/cid/out/bounds.json'))
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
U1, V1, U2, V2 = L['janela']
TILE = 200.0

MINI = {'arvore': 20, 'palmeira': 30, 'estadio': 520, 'quadra_poli': 40, 'posto': 40, 'quiosque': 70}
SO_PERTO = ('banco_praca', 'guarda_sol', 'parquinho', 'piscina', 'quadra_volei', 'guarita', 'fonte')


def hexrgb(h):
    h = h.lstrip('#')
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(((x + 0.055) / 1.055) ** 2.4 if x > 0.04045 else x / 12.92 for x in c) + (1,)


def mat(nome, cor, rough=0.85, img=None):
    m = bpy.data.materials.get(nome)
    if m:
        return m
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = hexrgb(cor)
    b.inputs['Roughness'].default_value = rough
    if img:
        t = m.node_tree.nodes.new('ShaderNodeTexImage')
        t.image = bpy.data.images.load(img)
        m.node_tree.links.new(t.outputs['Color'], b.inputs['Base Color'])
    return m


def col(nome, parent=None):
    c = bpy.data.collections.new(nome)
    (parent or sc.collection).children.link(c)
    return c


def obj(nome, me, c, parent=None):
    o = bpy.data.objects.new(nome, me)
    c.objects.link(o)
    if parent:
        o.parent = parent
    return o


def empty(nome, loc, c, parent=None, rz=0.0, size=2.0):
    o = bpy.data.objects.new(nome, None)
    o.empty_display_size = size
    o.location = loc
    o.rotation_euler = (0, 0, rz)
    c.objects.link(o)
    if parent:
        o.parent = parent
    return o


def laje(bm, pts, z0, z1, mi=0, uvw=None):
    pts = [p for i, p in enumerate(pts) if i == 0 or (abs(p[0] - pts[i - 1][0]) + abs(p[1] - pts[i - 1][1])) > 0.01]
    if abs(pts[0][0] - pts[-1][0]) + abs(pts[0][1] - pts[-1][1]) < 0.01:
        pts = pts[:-1]
    a = 0.0
    for i in range(len(pts)):
        x0, y0 = pts[i]; x1, y1 = pts[(i + 1) % len(pts)]
        a += x0 * y1 - x1 * y0
    if a < 0:
        pts = pts[::-1]
    top = [bm.verts.new((x, y, z1)) for x, y in pts]
    f = bm.faces.new(top)
    f.material_index = mi
    if z1 - z0 > 0.001:
        bot = [bm.verts.new((x, y, z0)) for x, y in pts]
        n = len(pts)
        for i in range(n):
            j = (i + 1) % n
            s = bm.faces.new((bot[i], bot[j], top[j], top[i]))
            s.material_index = mi
    return f


def laje2(bm, P, z0, z1, mi=0):
    import shapely
    for t in shapely.constrained_delaunay_triangles(P).geoms:
        c = list(t.exterior.coords)[:3]
        a = (c[1][0] - c[0][0]) * (c[2][1] - c[0][1]) - (c[2][0] - c[0][0]) * (c[1][1] - c[0][1])
        if abs(a) < 1e-6:
            continue
        if a < 0:
            c = c[::-1]
        f = bm.faces.new([bm.verts.new((x, y, z1)) for x, y in c])
        f.material_index = mi
    for ring in [P.exterior] + list(P.interiors):
        cs = list(ring.coords)
        for i in range(len(cs) - 1):
            (x0, y0), (x1, y1) = cs[i], cs[i + 1]
            if abs(x0 - x1) + abs(y0 - y1) < 0.01:
                continue
            f = bm.faces.new((bm.verts.new((x0, y0, z0)), bm.verts.new((x1, y1, z0)), bm.verts.new((x1, y1, z1)), bm.verts.new((x0, y0, z1))))
            f.material_index = mi
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.001)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)


def finaliza(bm, nome, mats, c, uvescala=None):
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    me = bpy.data.meshes.new(nome)
    if uvescala:
        uv = bm.loops.layers.uv.new('UVMap')
        for f in bm.faces:
            for lp in f.loops:
                lp[uv].uv = (lp.vert.co.x / uvescala, lp.vert.co.y / uvescala)
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    return obj(nome, me, c)


from PIL import Image, ImageDraw
os.makedirs(os.path.join(OUT, 'texturas'), exist_ok=True)
ond = os.path.join(OUT, 'texturas', 'calcadao_ondas.png')
im = Image.new('RGB', (512, 512), (255, 246, 232))
d = ImageDraw.Draw(im)
for k in range(-1, 3):
    pts = []
    for i in range(129):
        x = i * 4
        y = 128 + k * 256 + 70 * math.sin(x / 512 * 2 * math.pi)
        pts.append((x, y))
    poly = pts + [(x, y + 110) for x, y in reversed(pts)]
    d.polygon(poly, fill=(92, 74, 62))
im.save(ond)
mar_t = os.path.join(OUT, 'texturas', 'mar.png')
im = Image.new('RGB', (512, 512), (127, 207, 218))
d = ImageDraw.Draw(im)
rr = random.Random(4)
for i in range(40):
    x, y = rr.randint(0, 511), rr.randint(0, 511)
    d.arc([x - 30, y - 10, x + 30, y + 10], 200, 340, fill=(190, 236, 240), width=4)
im.save(mar_t)

M = {
    'asfalto': mat('asfalto', '#8A90A3'), 'calcada': mat('calcada', '#EADCC4'), 'grama': mat('grama', '#A9D58F'),
    'areia': mat('areia', '#F3D9A4'), 'mar': mat('mar', '#7FCFDA', 0.3, mar_t), 'faixa': mat('faixa', '#FFF3E2', 0.7),
    'calcadao': mat('calcadao', '#FFF6E8', 0.8, ond), 'meiofio': mat('meiofio', '#FFF6E8', 0.8), 'morro': mat('morro', '#8FC77E'),
    'pedra': mat('pedra', '#C9BFB0'), 'agua': mat('agua_fonte', '#9FD3EE', 0.2), 'espuma': mat('espuma', '#FFFFFF', 0.6),
    'mato': mat('mato', '#7DB46A'), 'banco': mat('banco', '#C99A6A'),
}

M.update({'lago': mat('lago', '#7FC8E8', 0.25), 'muro': mat('muro', '#F4E6D2', 0.8), 'estac': mat('estacionamento', '#A3A8B8', 0.9),
          'piso': mat('piso_praca', '#E8D9C2', 0.85), 'caminho': mat('caminho', '#EBDCC0', 0.9)})

from shapely.geometry import Polygon, LineString, Point, MultiLineString, box as sbox
from shapely.ops import unary_union


def pol(d):
    return Polygon(d['ext'], d['furos'])


CHAO = col('Chao')
chao_objs = []
m0 = 40
bm = bmesh.new()
laje(bm, [(U1 - m0, V1 - m0), (U2 + m0, V1 - m0), (U2 + m0, 12), (U1 - m0, 12)], -0.3, 0.0)
chao_objs.append(finaliza(bm, 'asfalto', [M['asfalto']], CHAO))

bm = bmesh.new()
for q in L['quadras']:
    laje2(bm, pol(q), -0.1, 0.18)
bm.normal_update()
for f in bm.faces:
    if f.normal.z < -0.5:
        f.normal_flip()
chao_objs.append(finaliza(bm, 'quadras_calcada', [M['calcada']], CHAO))


def camada(nome, lista, z0, z1, m, uv=None):
    bm = bmesh.new()
    n = 0
    U = unary_union([pol(d).buffer(0) for d in lista])
    for P in getattr(U, 'geoms', [U]):
        if P.is_valid and P.area > 1:
            laje2(bm, P, z0, z1)
            n += 1
    bm.normal_update()
    for f in bm.faces:
        if f.normal.z < -0.5:
            f.normal_flip()
    if n:
        chao_objs.append(finaliza(bm, nome, [m], CHAO, uvescala=uv))


A = L['areas']
buraco = unary_union([pol(d).buffer(1.3) for d in A['lagos']])
parq = []
for d in A['parques']:
    g = pol(d).difference(buraco)
    for gg in getattr(g, 'geoms', [g]):
        parq.append({'ext': list(gg.exterior.coords), 'furos': [list(r.coords) for r in gg.interiors]})
camada('gramados', A['gramados'] + parq, 0.18, 0.24, M['grama'])
camada('pisos', A['pisos'], 0.18, 0.21, M['piso'])
camada('pracas', A['pracas'], 0.18, 0.27, M['piso'])
camada('estacionamentos', A['estacionamentos'], 0.18, 0.2, M['estac'])
camada('ruas_condominio', A['ruas_internas'], 0.18, 0.25, M['asfalto'])
camada('caminhos', A['caminhos'], 0.24, 0.28, M['caminho'])
bordas = []
for d in A['lagos']:
    P = pol(d)
    bordas.append({'ext': list(P.buffer(1.4).exterior.coords), 'furos': [list(P.exterior.coords)]})
camada('lago_borda', bordas, 0.18, 0.36, M['pedra'])
camada('lago', A['lagos'], 0.1, 0.22, M['lago'])
muros = []
for grp in A['muros']:
    for cs in grp:
        if len(cs) > 1:
            g = LineString(cs).buffer(0.25, cap_style=2, join_style=2)
            for gg in getattr(g, 'geoms', [g]):
                muros.append({'ext': list(gg.exterior.coords), 'furos': []})
camada('muro_condominio', muros, 0.18, 2.3, M['muro'])

bm = bmesh.new()
lin = L['ruas']


def segs(r):
    p = r['pontos']
    return [p] if p and isinstance(p[0][0], (int, float)) else p


def tracejado(pts, passo=9.0, comp=4.0, larg=0.35, z=0.02, evita=None):
    ls = LineString(pts)
    k = 0.0
    while k < ls.length - comp:
        a, b = ls.interpolate(k), ls.interpolate(k + comp)
        if evita is not None and (evita.contains(a) or evita.contains(b)):
            k += passo
            continue
        dx, dy = b.x - a.x, b.y - a.y
        n = math.hypot(dx, dy) or 1
        nx, ny = -dy / n * larg / 2, dx / n * larg / 2
        laje(bm, [(a.x + nx, a.y + ny), (b.x + nx, b.y + ny), (b.x - nx, b.y - ny), (a.x - nx, a.y - ny)], z, z)
        k += passo


jan = sbox(U1 - 30, V1 - 30, U2 + 30, 12)
G = {n: unary_union([LineString(s) for s in segs(r) if len(s) > 1]) for n, r in lin.items()}
cruz = []
nomes = list(G)
for i in range(len(nomes)):
    for j in range(i + 1, len(nomes)):
        a, b = nomes[i], nomes[j]
        ip = G[a].intersection(G[b])
        for p in getattr(ip, 'geoms', [ip]):
            if p.geom_type == 'Point' and jan.contains(p):
                cruz.append((p, a, b))
pontas = []
for n, g in G.items():
    for s in getattr(g, 'geoms', [g]):
        for e in (s.coords[0], s.coords[-1]):
            pontas.append(Point(e))
evita = unary_union([p.buffer(max(lin[a]['largura'], lin[b]['largura']) / 2 + 4.5) for p, a, b in cruz])
for n, r in lin.items():
    if r['tipo'] in ('rotatoria', 'beco', 'travessa'):
        continue
    for s in segs(r):
        g = LineString(s).intersection(jan)
        for gg in getattr(g, 'geoms', [g]):
            if gg.geom_type != 'LineString' or gg.length < 6:
                continue
            if n == 'avenida_orla':
                for off in (-1.2, 1.2):
                    tracejado([(x, y + off) for x, y in gg.coords], passo=1e9, comp=gg.length - 0.1, larg=0.3)
            elif r['tipo'] == 'avenida':
                for off in ('left', 'right'):
                    o2 = gg.parallel_offset(0.35, off)
                    for g2 in getattr(o2, 'geoms', [o2]):
                        tracejado(list(g2.coords), passo=1e9 if False else 2.0, comp=2.0, larg=0.22, evita=evita)
            else:
                tracejado(list(gg.coords), evita=evita)
nzeb = 0
feitos = []
for p, a, b in cruz:
    for s_, o_ in ((a, b), (b, a)):
        r = lin[s_]
        if r['tipo'] in ('rotatoria', 'beco') or lin[s_]['largura'] < 9:
            continue
        g = G[s_]
        wo = lin[o_]['largura']
        wt = r['largura']
        t0 = g.project(p)
        for sg in (-1, 1):
            t = t0 + sg * (wo / 2 + 2.4)
            if t < 2 or t > g.length - 2:
                continue
            c = g.interpolate(t)
            if any(c.distance(f) < 6 for f in feitos):
                continue
            if any(lin[x]['tipo'] != 'rotatoria' and G[x].distance(c) < lin[x]['largura'] / 2 + 0.5 for x in G if x not in (s_,)):
                continue
            c2 = g.interpolate(t + 0.5)
            c1 = g.interpolate(t - 0.5)
            d = Vector((c2.x - c1.x, c2.y - c1.y, 0)).normalized()
            e = Vector((-d.y, d.x, 0))
            k = int((wt - 1.5) / 1.3)
            for i in range(k):
                o = Vector((c.x, c.y, 0)) + e * ((i - (k - 1) / 2) * 1.3)
                q = [o + e * 0.38 + d * 1.5, o - e * 0.38 + d * 1.5, o - e * 0.38 - d * 1.5, o + e * 0.38 - d * 1.5]
                laje(bm, [(v.x, v.y) for v in q], 0.02, 0.02)
            feitos.append(c)
            nzeb += 1
chao_objs.append(finaliza(bm, 'faixas', [M['faixa']], CHAO))

ORLA = col('Orla')
o = L['orla']
bm = bmesh.new()
laje(bm, [(U1 - m0, 12), (U2 + m0, 12), (U2 + m0, 12.6), (U1 - m0, 12.6)], -0.1, 0.25, 0)
laje(bm, [(U1 - m0, 12.6), (U2 + m0, 12.6), (U2 + m0, o['calcadao'][1]), (U1 - m0, o['calcadao'][1])], -0.1, 0.2, 1)
chao_objs.append(finaliza(bm, 'calcadao', [M['meiofio'], M['calcadao']], ORLA, uvescala=6.0))
bm = bmesh.new()
nx = 60
pts = [U1 - m0 + (U2 - U1 + 2 * m0) * i / nx for i in range(nx + 1)]
ys = [o['calcadao'][1], 40, 65, o['areia'][1] - 4, o['areia'][1] + 6]
zs = [0.15, 0.35, 0.25, 0.05, -0.35]
vs = [[bm.verts.new((x, y + 1.5 * math.sin(x * 0.05 + j) * (j in (1, 2, 3)), z + (0.12 * math.sin(x * 0.09 + j * 2) if j in (1, 2) else 0))) for x in pts] for j, (y, z) in enumerate(zip(ys, zs))]
for j in range(len(ys) - 1):
    for i in range(nx):
        bm.faces.new((vs[j][i], vs[j][i + 1], vs[j + 1][i + 1], vs[j + 1][i]))
are = finaliza(bm, 'areia', [M['areia']], ORLA)
chao_objs.append(are)
bm = bmesh.new()
laje(bm, [(U1 - m0, o['areia'][1] - 2), (U2 + m0, o['areia'][1] - 2), (U2 + m0, o['mar'][1]), (U1 - m0, o['mar'][1])], -0.1, -0.1, 0)
for x0 in range(int(U1 - m0), int(U2 + m0), 30):
    laje(bm, [(x0, o['areia'][1] + 2.0 + 0.8 * math.sin(x0)), (x0 + 22, o['areia'][1] + 2.4), (x0 + 22, o['areia'][1] + 3.4), (x0, o['areia'][1] + 3.0)], -0.06, -0.06, 1)
chao_objs.append(finaliza(bm, 'mar', [M['mar'], M['espuma']], ORLA, uvescala=40.0))

bm = bmesh.new()
rm = random.Random(9)
for i in range(10):
    x = U1 - 60 + i * (U2 - U1 + 120) / 9 + rm.uniform(-20, 20)
    y = V1 - 80 - rm.uniform(0, 50)
    r = rm.uniform(70, 120)
    h = rm.uniform(45, 85)
    seg, an = 20, 8
    rows = []
    for a_ in range(an + 1):
        t = a_ / an
        rr_ = r * math.cos(t * math.pi / 2)
        z = h * math.sin(t * math.pi / 2) - 6
        rows.append([bm.verts.new((x + rr_ * math.cos(2 * math.pi * k / seg), y + rr_ * 0.8 * math.sin(2 * math.pi * k / seg), z)) for k in range(seg)])
    for a_ in range(an):
        for k in range(seg):
            k2 = (k + 1) % seg
            try:
                bm.faces.new((rows[a_][k], rows[a_][k2], rows[a_ + 1][k2], rows[a_ + 1][k]))
            except ValueError:
                pass
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.01)
mor = finaliza(bm, 'morros', [M['morro']], CHAO)
chao_objs.append(mor)
for ob in (mor, are):
    for p_ in ob.data.polygons:
        p_.use_smooth = True

LIB = col('Modelos')
modelos = {}


def carrega(tipo):
    if tipo in modelos:
        return modelos[tipo]
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=BND[tipo]['arquivo'])
    novos = [x for x in bpy.data.objects if x not in antes]
    m = [x for x in novos if x.type == 'MESH'][0]
    for x in novos:
        for c in list(x.users_collection):
            c.objects.unlink(x)
    LIB.objects.link(m)
    m.parent = None
    bpy.context.view_layer.update()
    me = m.data.copy()
    me.transform(m.matrix_world)
    m.data = me
    m.matrix_world.identity()
    m.name = tipo
    me.name = tipo
    for x in novos:
        if x is not m:
            bpy.data.objects.remove(x)
    modelos[tipo] = m
    return m


def pedaco(x, y):
    cx = int(math.floor((x - U1) / TILE))
    cx = max(0, min(cx, int((U2 - U1) // TILE)))
    if y > 0:
        return 'pedaco_c%d_praia' % cx
    ly = int(math.floor(-y / TILE))
    return 'pedaco_c%d_l%d' % (cx, ly)


CID = col('Cidade')
PED = {}
LOJAS = empty('lojas_sempre_carregadas', (0, 0, 0), CID, size=10)
instancias = []


def grupo(nm):
    if nm not in PED:
        PED[nm] = empty(nm, (0, 0, 0), CID, size=10)
    return PED[nm]


def coloca(tipo, x, y, rz, nome=None, z=None, escala=1.0, sempre=False):
    m = carrega(tipo)
    ob = bpy.data.objects.new(nome or tipo, m.data)
    CID.objects.link(ob)
    ob.location = (x, y, z if z is not None else (0.18 if y < 0 else 0.2))
    ob.rotation_euler = (0, 0, rz)
    ob.scale = (escala,) * 3
    ob.parent = LOJAS if sempre else grupo(pedaco(x, y))
    instancias.append((tipo, ob))
    return ob


CASA_BAIRROS = ('latino', 'eua', 'europeu', 'asiatico', 'nobre', 'misto', 'condominio')
for c in L['predios']:
    p = c.get('papel')
    nm_ = None
    if p == 'terreno':
        nm_ = 'lote_' + c['id']
    elif p == 'loja':
        nm_ = 'predio_da_loja'
    elif p == 'rival':
        nm_ = 'predio_' + c['id']
    elif p == 'casa_jogador':
        nm_ = 'casa_do_jogador'
    elif c.get('mansao'):
        nm_ = c['mansao']
    z = 0.24 if (c['tipo'].startswith(('casa_', 'mansao_', 'motel_')) and c['bairro'] in CASA_BAIRROS) else None
    if c['tipo'] == 'piscina':
        z = 0.245
    coloca(c['tipo'], c['x'], c['y'], c['rot'], nm_, z, sempre=p in ('loja', 'rival', 'casa_jogador'))
for e in L['enfeites']:
    z = None
    if e['tipo'] in ('fonte', 'banco_praca', 'parquinho', 'quadra_poli'):
        z = 0.24 if e['tipo'] != 'banco_praca' else 0.27
    if e['tipo'] in ('estadio',):
        z = 0.21
    if e['tipo'] == 'igreja_barroca':
        z = 0.27
    if e['tipo'] in ('guarda_sol', 'quadra_volei'):
        z = 0.3
    coloca(e['tipo'], e['x'], e['y'], e['rot'], None, z)
ra = random.Random(11)
for a in L['arvores']:
    x, y, s = a
    coloca('arvore', x, y, ra.random() * 6.28, None, 0.24, s)
for (x, y) in L['quiosques']:
    coloca('quiosque_orla', x, y, 0.0)
for (x, y) in L['postos']:
    coloca('posto_salva_vidas', x, y, math.pi, None, 0.3)
for (x, y) in L['palmeiras']:
    coloca('palmeira', x, y, ra.random() * 6.28)

MARC = col('Marcadores')
pais = empty('marcadores', (0, 0, 0), MARC, size=5)
info = {'loja': None, 'enderecos': [], 'terrenos': [], 'rivais': [], 'mansoes': [], 'bairros': {}}
for c in L['predios']:
    p = c.get('papel')
    rz = c['rot']
    if p == 'loja':
        fx_, fy_ = c['frente']
        empty('loja', (fx_, fy_, 0.2), MARC, pais, rz)
        info['loja'] = {'x': round(fx_, 2), 'y': round(fy_, 2)}
    elif p == 'endereco':
        fx_, fy_ = c['frente']
        e = empty(c['id'], (fx_, fy_, 0.2), MARC, pais, rz)
        for k in ('faixa', 'dist_reta_m', 'dist_ruas_m', 'bairro'):
            e[k] = c[k]
        info['enderecos'].append({'nome': c['id'], 'faixa': c['faixa'], 'bairro': c['bairro'], 'dist_reta_m': c['dist_reta_m'], 'dist_ruas_m': c['dist_ruas_m'], 'x': round(fx_, 2), 'y': round(fy_, 2), 'predio': c['tipo']})
    elif p == 'casa_jogador':
        fx_, fy_ = c['frente']
        e = empty('casa_jogador', (fx_, fy_, 0.2), MARC, pais, rz)
        e['bairro'] = c['bairro']
        e['dist_reta_m'] = c['dist_reta_m']
        info['casa_jogador'] = {'bairro': c['bairro'], 'dist_reta_m': c['dist_reta_m'], 'x': round(fx_, 2), 'y': round(fy_, 2)}
    elif p == 'terreno':
        e = empty(c['id'], (c['x'], c['y'], 0.2), MARC, pais, rz)
        e['area_m2'] = c['area_m2']
        e['dist_reta_m'] = c['dist_reta_m']
        e['bairro'] = c['bairro']
        e['largura_m'] = round(c['w'], 2)
        e['fundo_m'] = round(c['d'], 2)
        info['terrenos'].append({'nome': c['id'], 'bairro': c['bairro'], 'area_m2': c['area_m2'], 'dist_reta_m': c['dist_reta_m'], 'x': round(c['x'], 2), 'y': round(c['y'], 2), 'largura_m': round(c['w'], 2), 'fundo_m': round(c['d'], 2)})
    elif p == 'rival':
        fx_, fy_ = c['frente']
        e = empty(c['id'], (fx_, fy_, 0.2), MARC, pais, rz)
        e['tipo'] = c['marca']
        e['bairro'] = c['bairro']
        info['rivais'].append({'nome': c['id'], 'tipo': c['marca'], 'bairro': c['bairro'], 'dist_reta_m': c['dist_reta_m'], 'x': round(fx_, 2), 'y': round(fy_, 2)})
    if c.get('mansao'):
        e = empty('vaga_' + c['mansao'], (c['x'], c['y'], 0.2), MARC, pais, rz)
        info['mansoes'].append(c['mansao'])
ap = L['area_praia']
empty(ap['nome'], (ap['x'], ap['y'], 0.3), MARC, pais)
for n, cs in L['bairros'].items():
    P = Polygon(cs)
    c = P.representative_point()
    e = empty('bairro_' + n, (c.x, c.y, 0.2), MARC, pais)
    info['bairros'][n] = {'x': round(c.x, 1), 'y': round(c.y, 1)}
info['enderecos'].sort(key=lambda e: e['nome'])
info['terrenos'].sort(key=lambda e: e['nome'])


def ntri(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


tri_chao = sum(ntri(x) for x in chao_objs)

MINIC = col('Mini')
mini_me = {}
miniimg = {}
MINIDIR = '/home/user/cid/out/p/mini'
GR = ('predio', 'torre', 'terreno', 'quiosque', 'shopping', 'rival_supermercado', 'igreja', 'mansao', 'motel')
imp = [t for t in modelos if os.path.exists(os.path.join(MINIDIR, t + '_mini.glb')) and t not in SO_PERTO]
imp.sort(key=lambda t: (not t.startswith(GR), t))
NA = 16
atlas = Image.new('RGB', (128 * NA, 128 * NA), (200, 200, 200))
ocup = [[False] * NA for _ in range(NA)]
slot = {}
for t in imp:
    n = 2 if t.startswith(GR) else 1
    feito = False
    for j in range(0, NA - n + 1):
        for i in range(0, NA - n + 1):
            if all(not ocup[j + b][i + a] for a in range(n) for b in range(n)):
                for a in range(n):
                    for b in range(n):
                        ocup[j + b][i + a] = True
                im = Image.open(os.path.join(MINIDIR, t + '_mini.png')).convert('RGB').resize((128 * n, 128 * n), Image.LANCZOS)
                atlas.paste(im, (i * 128, j * 128))
                slot[t] = (i * 128, j * 128, 128 * n)
                feito = True
                break
        if feito:
            break
    assert feito, t
usadas = max(j for j in range(NA) if any(ocup[j])) + 1
AH = 128 * (2 ** math.ceil(math.log2(usadas)))
atlas = atlas.crop((0, 0, 128 * NA, AH))
apath = os.path.join(OUT, 'texturas', 'cidade2_longe_atlas.png')
atlas.save(apath)
amat = mat('cidade2_longe_atlas', '#FFFFFF', img=apath)
for nd in amat.node_tree.nodes:
    if nd.type == 'TEX_IMAGE':
        nd.image.pack()
AW = 128 * NA
for t in imp:
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MINIDIR, t + '_mini.glb'))
    novos = [x for x in bpy.data.objects if x not in antes]
    mo = next(x for x in novos if x.type == 'MESH')
    me = mo.data.copy()
    me.transform(mo.matrix_world)
    x0, y0, sz = slot[t]
    inset = 1.5 / sz
    for d in me.uv_layers.active.data:
        u, v = d.uv
        u = min(max(u, inset), 1 - inset)
        v = min(max(v, inset), 1 - inset)
        d.uv = ((x0 + u * sz) / AW, 1 - (y0 + (1 - v) * sz) / AH)
    me.materials.clear()
    me.materials.append(amat)
    me.name = t + '_longe'
    mini_me[t] = me
    for x in novos:
        bpy.data.objects.remove(x)
for tipo, m in modelos.items():
    if tipo in mini_me or tipo in SO_PERTO:
        continue
    k = next(v for kk, v in MINI.items() if tipo.startswith(kk))
    mm = m.copy()
    mm.data = m.data.copy()
    MINIC.objects.link(mm)
    t = ntri(mm)
    if t > k:
        dm = mm.modifiers.new('d', 'DECIMATE')
        dm.decimate_type = 'COLLAPSE'
        dm.ratio = k / t
        dm.use_collapse_triangulate = True
        bpy.context.view_layer.objects.active = mm
        with bpy.context.temp_override(object=mm, active_object=mm, selected_objects=[mm]):
            bpy.ops.object.modifier_apply(modifier='d')
    mt = mm.data.materials[0]
    nm = mt.copy()
    nm.name = tipo + '_longe'
    for nd in nm.node_tree.nodes:
        if nd.type == 'TEX_IMAGE' and nd.image:
            key = nd.image.name
            if key not in miniimg:
                im2 = nd.image.copy()
                im2.name = key + '_longe'
                im2.scale(256 if nd.image.size[0] >= 512 else 128, 256 if nd.image.size[0] >= 512 else 128)
                im2.pack()
                miniimg[key] = im2
            nd.image = miniimg[key]
    mm.data.materials[0] = nm
    mini_me[tipo] = mm.data
    bpy.data.objects.remove(mm)

MCID = col('Cidade_longe')
juntos = {}
longe_objs = []
for tipo, ob in instancias:
    if ob.parent is LOJAS or tipo in SO_PERTO:
        continue
    juntos.setdefault(ob.parent.name, []).append((tipo, ob))
for ch, lst in sorted(juntos.items()):
    bmj = bmesh.new()
    mats_ = []
    for tipo, ob in lst:
        me = mini_me[tipo]
        m_ = me.materials[0]
        if m_ not in mats_:
            mats_.append(m_)
        mi = mats_.index(m_)
        tmp = me.copy()
        tmp.transform(ob.matrix_basis)
        for p_ in tmp.polygons:
            p_.material_index = mi
        bmj.from_mesh(tmp)
        bpy.data.meshes.remove(tmp)
    mej = bpy.data.meshes.new(ch + '_longe')
    bmj.to_mesh(mej)
    bmj.free()
    for m_ in mats_:
        mej.materials.append(m_)
    longe_objs.append(obj(ch + '_longe', mej, MCID))


def exporta(path, objs):
    bpy.ops.object.select_all(action='DESELECT')
    for x in objs:
        x.hide_set(False)
        x.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_apply=True, export_yup=True,
                              export_image_format='JPEG', export_jpeg_quality=85, export_extras=True, export_cameras=False, export_lights=False)
    return os.path.getsize(path) // 1024


GL = os.path.join(OUT, 'glb')
os.makedirs(os.path.join(GL, 'pedacos'), exist_ok=True)
marc = [pais] + list(pais.children)
rel = {'tri_chao': tri_chao, 'faixas_de_pedestre': nzeb, 'pedacos': {}}
rel['kb_chao'] = exporta(os.path.join(GL, 'cidade2_chao.glb'), chao_objs + marc)
lojas_objs = [LOJAS] + list(LOJAS.children)
rel['kb_lojas'] = exporta(os.path.join(GL, 'cidade2_lojas.glb'), lojas_objs)
rel['tri_lojas'] = sum(ntri(x) for x in LOJAS.children)
dados = {'tile_m': TILE, 'janela': [U1, V1, U2, V2], 'eixo': 'Blender x,y -> Godot x,-z', 'pedacos': {}}
for nm, g in sorted(PED.items()):
    filhos = list(g.children)
    lo = next((x for x in longe_objs if x.name == nm + '_longe'), None)
    kp = exporta(os.path.join(GL, 'pedacos', nm + '_perto.glb'), [g] + filhos)
    kl = exporta(os.path.join(GL, 'pedacos', nm + '_longe.glb'), [lo]) if lo else 0
    xs = [x.location.x for x in filhos]
    ys = [x.location.y for x in filhos]
    rel['pedacos'][nm] = {'itens': len(filhos), 'tri_perto': sum(ntri(x) for x in filhos), 'tri_longe': ntri(lo) if lo else 0, 'kb_perto': kp, 'kb_longe': kl}
    cx = U1 + (int(nm.split('_')[1][1:]) + 0.5) * TILE
    lt = nm.split('_')[2]
    cy = 130.0 if lt == 'praia' else -(int(lt[1:]) + 0.5) * TILE
    dados['pedacos'][nm] = {'centro': [round(cx, 1), round(cy, 1)], 'perto': 'pedacos/' + nm + '_perto.glb', 'longe': 'pedacos/' + nm + '_longe.glb' if lo else None,
                            'itens': [{'tipo': t, 'nome': ob.name, 'x': round(ob.location.x, 2), 'y': round(ob.location.y, 2), 'z': round(ob.location.z, 3), 'rot': round(ob.rotation_euler.z, 4), 'escala': round(ob.scale.x, 3)} for t, ob in instancias if ob.parent is g]}
dados['lojas'] = [{'tipo': t, 'nome': ob.name, 'x': round(ob.location.x, 2), 'y': round(ob.location.y, 2), 'z': round(ob.location.z, 3), 'rot': round(ob.rotation_euler.z, 4)} for t, ob in instancias if ob.parent is LOJAS]
json.dump(dados, open(os.path.join(OUT, 'pedacos.json'), 'w'), indent=0, ensure_ascii=False)
rel['kb_inteira'] = exporta(os.path.join(GL, 'cidade2_inteira.glb'), chao_objs + marc + lojas_objs + list(PED.values()) + [o2 for _, o2 in instancias if o2.parent is not LOJAS])
rel['kb_longe_inteira'] = exporta(os.path.join(GL, 'cidade2_longe.glb'), chao_objs + lojas_objs + longe_objs)
from collections import Counter
rel.update({'tri_perto_total': sum(ntri(o2) for _, o2 in instancias), 'tri_longe_total': sum(ntri(x) for x in longe_objs),
            'contagem': Counter(t for t, _ in instancias), 'medidas_m': [U2 - U1, V2 - V1], 'atlas_longe_px': [AW, AH], **info})
json.dump(rel, open(os.path.join(OUT, 'relatorio_cidade2.json'), 'w'), indent=1, ensure_ascii=False)
for x in longe_objs:
    x.hide_render = True
    x.hide_set(True)
os.makedirs(os.path.join(OUT, 'blend'), exist_ok=True)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, 'blend', 'cidade2.blend'), compress=True)
print('REL', json.dumps({k: v for k, v in rel.items() if k not in ('enderecos', 'terrenos', 'pedacos', 'mansoes')}))
