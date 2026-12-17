import bpy, bmesh, sys, os, json, math, random
from mathutils import Vector

args = sys.argv[sys.argv.index('--') + 1:]
OUT = args[0]
L = json.load(open('/home/user/cid/out/layout.json'))
BND = json.load(open('/home/user/cid/out/bounds.json'))
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
U1, V1, U2, V2 = L['janela']
VCHUNK = -370.0

MINI = {'predio': 64, 'torre': 72, 'loja': 60, 'casa': 60, 'terreno': 90, 'quiosque': 70, 'banca': 30,
        'posto': 40, 'arvore': 20, 'palmeira': 30}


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

CHAO = col('Chao')
bm = bmesh.new()
m0 = 40
laje(bm, [(U1 - m0, V1 - m0), (U2 + m0, V1 - m0), (U2 + m0, 12), (U1 - m0, 12)], -0.3, 0.0)
asf = finaliza(bm, 'asfalto', [M['asfalto']], CHAO)

from shapely.geometry import Polygon, LineString, Point
bm = bmesh.new()
bmg = bmesh.new()
patios = []
for q in L['quadras']:
    P = Polygon(q['ext'], q['furos'])
    laje2(bm, P, -0.1, 0.18)
    inner = P.buffer(-17.0, join_style=2)
    for g in getattr(inner, 'geoms', [inner]):
        if g.area > 150 and not g.is_empty:
            laje2(bmg, g, 0.18, 0.24)
            patios.append(g)
quad = finaliza(bm, 'quadras_calcada', [M['calcada']], CHAO)
pat = finaliza(bmg, 'patios_grama', [M['grama']], CHAO)

bm = bmesh.new()
praca = Polygon(L['praca'])
laje(bm, list(praca.exterior.coords), -0.1, 0.18, 0)
laje(bm, list(praca.buffer(-2.0).exterior.coords), 0.18, 0.26, 1)
for r0, r1 in ((14, 17),):
    ring = praca.centroid.buffer(r1, 32).difference(praca.centroid.buffer(r0, 32))
    laje(bm, list(praca.centroid.buffer(r1, 32).exterior.coords), 0.26, 0.29, 0)
laje(bm, list(praca.centroid.buffer(r0, 32).exterior.coords), 0.29, 0.31, 1)
pc = praca.centroid
laje(bm, list(pc.buffer(5.0, 24).exterior.coords), 0.31, 0.9, 2)
laje(bm, list(pc.buffer(4.2, 24).exterior.coords), 0.9, 0.92, 3)
laje(bm, list(pc.buffer(0.8, 12).exterior.coords), 0.9, 2.6, 2)
laje(bm, list(pc.buffer(1.8, 16).exterior.coords), 2.6, 2.9, 2)
pr = finaliza(bm, 'praca', [M['calcada'], M['grama'], M['pedra'], M['agua']], CHAO)

bm = bmesh.new()
lin = L['ruas']


def tracejado(pts, passo=9.0, comp=4.0, larg=0.35, z=0.02):
    ls = LineString(pts)
    k = 0.0
    while k < ls.length - comp:
        a, b = ls.interpolate(k), ls.interpolate(k + comp)
        dx, dy = b.x - a.x, b.y - a.y
        n = math.hypot(dx, dy) or 1
        nx, ny = -dy / n * larg / 2, dx / n * larg / 2
        laje(bm, [(a.x + nx, a.y + ny), (b.x + nx, b.y + ny), (b.x - nx, b.y - ny), (a.x - nx, a.y - ny)], z, z)
        k += passo


from shapely.geometry import box as sbox
jan = sbox(U1, V1, U2, 12)
for n in ('avenida_orla', 'avenida_central', 'rua_paralela_1', 'rua_paralela_2'):
    g = LineString(lin[n]['pontos']).intersection(jan)
    for gg in getattr(g, 'geoms', [g]):
        if n == 'avenida_orla':
            for off in (-1.2, 1.2):
                tracejado([(x, y + off) for x, y in gg.coords], passo=1e9, comp=gg.length - 0.1, larg=0.3)
        else:
            tracejado(list(gg.coords))
trans = [n for n in lin if n.startswith('transversal')]
for t in trans:
    tl = LineString(lin[t]['pontos'])
    for n in ('avenida_central', 'rua_paralela_1', 'rua_paralela_2', 'avenida_orla'):
        ip = tl.intersection(LineString(lin[n]['pontos']))
        if ip.is_empty or ip.geom_type != 'Point' or not jan.contains(ip):
            continue
        wn = lin[n]['largura']
        wt = lin[t]['largura']
        d = Vector((tl.coords[-1][0] - tl.coords[0][0], tl.coords[-1][1] - tl.coords[0][1], 0)).normalized()
        e = Vector((-d.y, d.x, 0))
        for s in (-1, 1):
            c = Vector((ip.x, ip.y, 0)) + d * s * (wn / 2 + 2.2)
            for i in range(7):
                o = c + e * ((i - 3) * (wt - 2) / 7)
                q = [o + e * 0.45 + d * 1.4, o - e * 0.45 + d * 1.4, o - e * 0.45 - d * 1.4, o + e * 0.45 - d * 1.4]
                laje(bm, [(p.x, p.y) for p in q], 0.02, 0.02)
fx = finaliza(bm, 'faixas', [M['faixa']], CHAO)

ORLA = col('Orla')
o = L['orla']
bm = bmesh.new()
laje(bm, [(U1 - m0, 12), (U2 + m0, 12), (U2 + m0, 12.6), (U1 - m0, 12.6)], -0.1, 0.25, 0)
laje(bm, [(U1 - m0, 12.6), (U2 + m0, 12.6), (U2 + m0, o['calcadao'][1]), (U1 - m0, o['calcadao'][1])], -0.1, 0.2, 1)
cal = finaliza(bm, 'calcadao', [M['meiofio'], M['calcadao']], ORLA, uvescala=6.0)
bm = bmesh.new()
nx = 60
pts = []
for i in range(nx + 1):
    x = U1 - m0 + (U2 - U1 + 2 * m0) * i / nx
    pts.append(x)
ys = [o['calcadao'][1], 40, 65, o['areia'][1] - 4, o['areia'][1] + 6]
zs = [0.15, 0.35, 0.25, 0.05, -0.35]
vs = [[bm.verts.new((x, y + 1.5 * math.sin(x * 0.05 + j) * (j in (1, 2, 3)), z + (0.12 * math.sin(x * 0.09 + j * 2) if j in (1, 2) else 0))) for x in pts] for j, (y, z) in enumerate(zip(ys, zs))]
for j in range(len(ys) - 1):
    for i in range(nx):
        bm.faces.new((vs[j][i], vs[j][i + 1], vs[j + 1][i + 1], vs[j + 1][i]))
are = finaliza(bm, 'areia', [M['areia']], ORLA)
bm = bmesh.new()
laje(bm, [(U1 - m0, o['areia'][1] - 2), (U2 + m0, o['areia'][1] - 2), (U2 + m0, o['mar'][1]), (U1 - m0, o['mar'][1])], -0.1, -0.1, 0)
for x0 in range(int(U1 - m0), int(U2 + m0), 30):
    laje(bm, [(x0, o['areia'][1] + 2.0 + 0.8 * math.sin(x0)), (x0 + 22, o['areia'][1] + 2.4), (x0 + 22, o['areia'][1] + 3.4), (x0, o['areia'][1] + 3.0)], -0.06, -0.06, 1)
mar = finaliza(bm, 'mar', [M['mar'], M['espuma']], ORLA, uvescala=40.0)

bm = bmesh.new()
rm = random.Random(9)
for i in range(9):
    x = U1 - 60 + i * (U2 - U1 + 120) / 8 + rm.uniform(-20, 20)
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
for ob in (mor, are):
    for p in ob.data.polygons:
        p.use_smooth = True

LIB = col('Modelos')
modelos = {}


def carrega(tipo):
    if tipo in modelos:
        return modelos[tipo]
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=BND[tipo]['arquivo'])
    novos = [x for x in bpy.data.objects if x not in antes]
    ms = [x for x in novos if x.type == 'MESH']
    m = ms[0]
    for x in novos:
        for c in list(x.users_collection):
            c.objects.unlink(x)
    LIB.objects.link(m)
    m.parent = None
    m.matrix_world = m.matrix_world.copy()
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


def faixa_chunk(x, y):
    if y > 0:
        return 'orla'
    return ('norte' if y > VCHUNK else 'sul') + ('_oeste' if x < 0 else '_leste')


CHUNKS = {}
CID = col('Cidade')
for nm in ('norte_oeste', 'norte_leste', 'sul_oeste', 'sul_leste', 'orla'):
    CHUNKS[nm] = empty('bloco_' + nm, (0, 0, 0), CID, size=10)
instancias = []


def coloca(tipo, x, y, rz, nome=None):
    m = carrega(tipo)
    o = bpy.data.objects.new(nome or tipo, m.data)
    CID.objects.link(o)
    o.location = (x, y, 0.18 if y < 0 else 0.2)
    o.rotation_euler = (0, 0, rz)
    o.parent = CHUNKS[faixa_chunk(x, y)]
    instancias.append((tipo, o))
    return o


for c in L['predios']:
    nm_ = None
    if c.get('papel') == 'terreno':
        nm_ = 'lote_' + c['id']
    elif c.get('papel') == 'loja':
        nm_ = 'predio_da_loja'
    coloca(c['tipo'], c['x'], c['y'], c['rot'], nm_)
ra = random.Random(11)
for (x, y) in L['arvores']:
    coloca('arvore', x, y, ra.random() * 6.28)
for g in patios:
    n = int(g.area / 900)
    minx, miny, maxx, maxy = g.bounds
    k = 0
    while n > 0 and k < 400:
        k += 1
        p = Point(ra.uniform(minx, maxx), ra.uniform(miny, maxy))
        if g.buffer(-4).contains(p):
            o = coloca('arvore', p.x, p.y, ra.random() * 6.28)
            o.location.z = 0.24
            s = ra.uniform(0.8, 1.25)
            o.scale = (s, s, s)
            n -= 1
for (x, y) in L['quiosques']:
    coloca('quiosque_orla', x, y, 0.0)
for (x, y) in L['postos']:
    coloca('posto_salva_vidas', x, y, math.pi).location.z = 0.3
for (x, y) in L['palmeiras']:
    coloca('palmeira', x, y, ra.random() * 6.28)
for t in trans:
    tl = LineString(L['ruas'][t]['pontos'])
    ip = tl.intersection(LineString(L['ruas']['avenida_central']['pontos']))
    if not ip.is_empty and ip.geom_type == 'Point' and jan.contains(ip) and ra.random() < 0.6:
        coloca('banca_jornal', ip.x + 14, ip.y + 11.5, 0.0)

MARC = col('Marcadores')
pais = empty('marcadores', (0, 0, 0), MARC, size=5)
info = {'loja': None, 'enderecos': [], 'terrenos': []}
for c in L['predios']:
    p = c.get('papel')
    if not p:
        continue
    fx_, fy_ = c['frente']
    rz = c['rot']
    if p == 'loja':
        e = empty('loja', (fx_, fy_, 0.2), MARC, pais, rz)
        info['loja'] = {'x': round(fx_, 2), 'y': round(fy_, 2)}
    elif p == 'endereco':
        e = empty(c['id'], (fx_, fy_, 0.2), MARC, pais, rz)
        e['faixa'] = c['faixa']
        e['dist_reta_m'] = c['dist_reta_m']
        e['dist_ruas_m'] = c['dist_ruas_m']
        info['enderecos'].append({'nome': c['id'], 'faixa': c['faixa'], 'dist_reta_m': c['dist_reta_m'], 'dist_ruas_m': c['dist_ruas_m'], 'x': round(fx_, 2), 'y': round(fy_, 2), 'predio': c['tipo']})
    elif p == 'terreno':
        e = empty(c['id'], (c['x'], c['y'], 0.2), MARC, pais, rz)
        e['area_m2'] = c['area_m2']
        e['dist_reta_m'] = c['dist_reta_m']
        e['largura_m'] = round(c['w'], 2)
        e['fundo_m'] = round(c['d'], 2)
        info['terrenos'].append({'nome': c['id'], 'area_m2': c['area_m2'], 'dist_reta_m': c['dist_reta_m'], 'x': round(c['x'], 2), 'y': round(c['y'], 2), 'largura_m': round(c['w'], 2), 'fundo_m': round(c['d'], 2)})
info['enderecos'].sort(key=lambda e: e['nome'])
info['terrenos'].sort(key=lambda e: e['nome'])


def ntri(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


chao_objs = [asf, quad, pat, pr, fx, cal, are, mar, mor]
tri_chao = sum(ntri(x) for x in chao_objs)
tri_cheio = sum(ntri(o) for _, o in instancias)

MINIC = col('Mini')
mini_me = {}
miniimg = {}
MINIDIR = '/home/user/cid/out/p/mini'
GR = ('predio', 'torre', 'terreno', 'quiosque')
imp = [t for t in modelos if os.path.exists(os.path.join(MINIDIR, t + '_mini.glb'))]
imp.sort(key=lambda t: (not t.startswith(GR), t))
atlas = Image.new('RGB', (1024, 1024), (200, 200, 200))
ocup = [[False] * 8 for _ in range(8)]
slot = {}
for t in imp:
    n = 2 if t.startswith(GR) else 1
    feito = False
    for j in range(0, 8 - n + 1):
        for i in range(0, 8 - n + 1):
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
os.makedirs(os.path.join(OUT, 'texturas'), exist_ok=True)
apath = os.path.join(OUT, 'texturas', 'cidade_mini_atlas.png')
atlas.save(apath)
amat = mat('cidade_mini_atlas', '#FFFFFF', img=apath)
for nd in amat.node_tree.nodes:
    if nd.type == 'TEX_IMAGE':
        nd.image.pack()
for t in imp:
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(MINIDIR, t + '_mini.glb'))
    novos = [o for o in bpy.data.objects if o not in antes]
    mo = next(o for o in novos if o.type == 'MESH')
    me = mo.data.copy()
    me.transform(mo.matrix_world)
    x0, y0, sz = slot[t]
    inset = 1.5 / sz
    uv = me.uv_layers.active.data
    for d in uv:
        u, v = d.uv
        u = min(max(u, inset), 1 - inset)
        v = min(max(v, inset), 1 - inset)
        d.uv = ((x0 + u * sz) / 1024, 1 - (y0 + (1 - v) * sz) / 1024)
    me.materials.clear()
    me.materials.append(amat)
    me.name = t + '_mini'
    mini_me[t] = me
    for o in novos:
        bpy.data.objects.remove(o)
for tipo, m in modelos.items():
    if tipo in mini_me:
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
        mm.select_set(True)
        with bpy.context.temp_override(object=mm, active_object=mm, selected_objects=[mm]):
            bpy.ops.object.modifier_apply(modifier='d')
    mt = mm.data.materials[0]
    nm = mt.copy()
    nm.name = tipo + '_mini'
    for nd in nm.node_tree.nodes:
        if nd.type == 'TEX_IMAGE' and nd.image:
            key = nd.image.name
            if key not in miniimg:
                im2 = nd.image.copy()
                im2.name = key + '_mini'
                im2.scale(256 if nd.image.size[0] >= 512 else 128, 256 if nd.image.size[0] >= 512 else 128)
                im2.pack()
                miniimg[key] = im2
            nd.image = miniimg[key]
    mm.data.materials[0] = nm
    mini_me[tipo] = mm.data
    bpy.data.objects.remove(mm)

MCID = col('Cidade_mini')
juntos = {}
mini_objs = []
for tipo, o in instancias:
    if o.name.startswith('lote_'):
        tmp = mini_me[tipo].copy()
        tmp.transform(o.matrix_basis)
        tmp.name = o.name + '_mini'
        mini_objs.append(obj(o.name + '_mini', tmp, MCID))
        continue
    ch = o.parent.name
    juntos.setdefault(ch, []).append((tipo, o))
for ch, lst in juntos.items():
    bmj = bmesh.new()
    mats_ = []
    for tipo, o in lst:
        me = mini_me[tipo]
        m_ = me.materials[0]
        if m_ not in mats_:
            mats_.append(m_)
        mi = mats_.index(m_)
        tmp = me.copy()
        tmp.transform(o.matrix_world if o.parent is None else (o.matrix_basis))
        for p in tmp.polygons:
            p.material_index = mi
        bmj.from_mesh(tmp)
        bpy.data.meshes.remove(tmp)
    mej = bpy.data.meshes.new(ch + '_mini')
    bmj.to_mesh(mej)
    bmj.free()
    for m_ in mats_:
        mej.materials.append(m_)
    oj = obj(ch.replace('bloco_', 'mini_'), mej, MCID)
    mini_objs.append(oj)
tri_mini = sum(ntri(x) for x in mini_objs)

for x in chao_objs + [o for _, o in instancias] + mini_objs:
    x.select_set(False)


def exporta(path, objs):
    bpy.ops.object.select_all(action='DESELECT')
    for x in objs:
        x.hide_set(False)
        x.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_apply=True, export_yup=True,
                              export_image_format='JPEG', export_jpeg_quality=85, export_extras=True, export_cameras=False, export_lights=False)
    return os.path.getsize(path)


os.makedirs(os.path.join(OUT, 'glb'), exist_ok=True)
marc = [pais] + list(pais.children)
kb_mini = exporta(os.path.join(OUT, 'glb', 'cidade.glb'), chao_objs + mini_objs + marc) // 1024
kb_full = exporta(os.path.join(OUT, 'glb', 'cidade_detalhada.glb'), chao_objs + list(CHUNKS.values()) + [o for _, o in instancias] + marc) // 1024
from collections import Counter
rel = {'tri_chao': tri_chao, 'tri_cidade_mini': tri_mini + tri_chao, 'tri_cidade_detalhada': tri_cheio + tri_chao,
       'kb_cidade': kb_mini, 'kb_cidade_detalhada': kb_full, 'predios': len(L['predios']),
       'contagem': Counter(t for t, _ in instancias), 'tri_mini_por_bloco': {o.name: ntri(o) for o in mini_objs},
       'materiais_mini': {o.name: len(o.data.materials) for o in mini_objs}, 'medidas_m': [U2 - U1, V2 - V1 + o_ if (o_ := L['orla']['mar'][1]) else 0], **info}
json.dump(rel, open(os.path.join(OUT, 'relatorio_cidade.json'), 'w'), indent=1, ensure_ascii=False)
for x in mini_objs:
    x.hide_render = True
os.makedirs(os.path.join(OUT, 'blend'), exist_ok=True)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, 'blend', 'cidade.blend'), compress=True)
print('REL', json.dumps({k: v for k, v in rel.items() if k not in ('enderecos', 'terrenos')}))
