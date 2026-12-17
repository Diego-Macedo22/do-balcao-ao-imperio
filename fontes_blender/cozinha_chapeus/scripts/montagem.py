import bpy, sys, os, math, json, random
from mathutils import Vector

args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
BASE, OUT, TABUA = args[0], args[1], args[2]
os.makedirs(OUT, exist_ok=True)
rel = {r['item']: r for r in json.load(open(os.path.join(BASE, 'relatorio.json')))}
G = os.path.join(BASE, 'glb', 'produtos')


def topo(nome):
    return rel[nome].get('pontos', {}).get('topo', [0, 0, 0])[2]


def cena(res=(1100, 800)):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 64
    sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.view_settings.view_transform = 'AgX'
    sc.view_settings.look = 'AgX - Medium High Contrast'
    w = bpy.data.worlds.new('w')
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (0.82, 0.78, 0.72, 1)
    w.node_tree.nodes['Background'].inputs[1].default_value = 0.7
    bpy.ops.mesh.primitive_plane_add(size=8, location=(0, 0, -0.002))
    m = bpy.data.materials.new('chao')
    m.use_nodes = True
    m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (0.36, 0.24, 0.15, 1)
    m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = 0.8
    bpy.context.active_object.data.materials.append(m)
    for nm, loc, e, s in (('key', (1.2, -1.5, 2.2), 70, 1.6), ('fill', (-1.8, -1.0, 1.4), 22, 2), ('rim', (0, 1.8, 1.5), 30, 1.5)):
        ld = bpy.data.lights.new(nm, 'AREA')
        ld.energy = e
        ld.size = s
        lo = bpy.data.objects.new(nm, ld)
        sc.collection.objects.link(lo)
        lo.location = loc
        lo.rotation_euler = (Vector((0, 0, 0)) - lo.location).to_track_quat('-Z', 'Y').to_euler()
    return sc


def por(caminho, loc=(0, 0, 0), rz=0.0, s=1.0):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=caminho)
    novos = [o for o in bpy.data.objects if o not in antes]
    raizes = [o for o in novos if o.parent is None]
    for o in raizes:
        o.location = Vector(loc)
        o.rotation_euler = (o.rotation_euler.x, o.rotation_euler.y, rz)
        o.scale = (s, s, s)
    return raizes


def camera(sc, alvo, dist, alt=0.75, lens=50, ang=-0.55):
    cd = bpy.data.cameras.new('cam')
    cd.lens = lens
    cam = bpy.data.objects.new('cam', cd)
    sc.collection.objects.link(cam)
    sc.camera = cam
    d = Vector((math.sin(ang), -math.cos(ang), alt)).normalized()
    cam.location = Vector(alvo) + d * dist
    cam.rotation_euler = (Vector(alvo) - cam.location).to_track_quat('-Z', 'Y').to_euler()


def espalhar(rnd, n, raio, sep, ocupados):
    pts = []
    tent = 0
    while len(pts) < n and tent < 4000:
        tent += 1
        d = raio * math.sqrt(rnd.random())
        a = rnd.uniform(0, math.tau)
        x, y = d * math.cos(a), d * math.sin(a)
        if all(math.hypot(x - px, y - py) >= sep for px, py in ocupados + pts):
            pts.append((x, y))
    ocupados += pts
    return pts


COBERTURAS = [('calabresa_rodela', 14, 0.03), ('cebola_anel', 6, 0.042), ('pimentao_anel', 5, 0.04), ('azeitona', 8, 0.022), ('champignon_lamina', 6, 0.028), ('tomate_rodela', 0, 0.04)]


def montar(cx, cy, estado, molho=True, queijo=True, cob=True, seed=7, folhas=True, massa=None, z0=0.0):
    rnd = random.Random(seed)
    nm_massa = massa or ('massa_aberta_' + estado)
    por(os.path.join(G, nm_massa + '.glb'), (cx, cy, z0))
    z = z0 + (topo(nm_massa) if nm_massa in rel else 0.006)
    if molho:
        por(os.path.join(G, f'molho_tomate_{estado}.glb'), (cx, cy, z), rnd.uniform(0, 6))
        z += topo(f'molho_tomate_{estado}')
    if queijo:
        por(os.path.join(G, f'queijo_{estado}.glb'), (cx, cy, z), rnd.uniform(0, 6))
        z += topo(f'queijo_{estado}')
    if cob:
        ocup = []
        for nome, n, sep in COBERTURAS:
            for x, y in espalhar(rnd, n, 0.118, sep, ocup):
                por(os.path.join(G, f'{nome}_{estado}.glb'), (cx + x, cy + y, z), rnd.uniform(0, math.tau))
        if folhas and estado == 'pronto':
            for x, y in espalhar(rnd, 4, 0.1, 0.03, ocup):
                por(os.path.join(G, 'manjericao_pronto.glb'), (cx + x, cy + y, z + 0.003), rnd.uniform(0, math.tau))
        if estado == 'pronto':
            por(os.path.join(G, 'oregano.glb'), (cx, cy, z + 0.002), 0)


sc = cena()
montar(-0.19, 0.0, 'cru', seed=3)
por(os.path.join(BASE, 'glb', 'ferramentas', 'pa_pizza.glb'), (0.19, -0.2325, 0), 0)
montar(0.19, 0.0, 'pronto', seed=3, z0=0.0105)
camera(sc, (0, 0, 0.0), 0.95, alt=0.9, lens=45, ang=-0.15)
sc.render.filepath = os.path.join(OUT, 'crua_e_assada.png')
bpy.ops.render.render(write_still=True)

sc = cena((1800, 520))
xs = [-0.86, -0.52, -0.17, 0.17, 0.52, 0.86]
por(os.path.join(G, 'massa_bola.glb'), (xs[0], 0, 0))
montar(xs[1], 0, 'cru', molho=False, queijo=False, cob=False)
montar(xs[2], 0, 'cru', queijo=False, cob=False)
montar(xs[3], 0, 'cru', cob=False)
montar(xs[4], 0, 'cru', seed=5)
montar(xs[5], 0, 'pronto', seed=5)
camera(sc, (0, 0, 0), 2.5, alt=0.6, lens=40, ang=0.0)
sc.render.filepath = os.path.join(OUT, 'passo_a_passo.png')
bpy.ops.render.render(write_still=True)

sc = cena((1100, 800))
montar(-0.19, 0, 'pronto', seed=9)
por(os.path.join(G, 'massa_aberta_queimado.glb'), (0.19, 0, 0))
por(os.path.join(G, 'molho_tomate_pronto.glb'), (0.19, 0, 0.006))
por(os.path.join(G, 'queijo_queimado.glb'), (0.19, 0, 0.006 + topo('molho_tomate_pronto')))
camera(sc, (0, 0, 0), 0.95, alt=0.9, lens=45, ang=-0.15)
sc.render.filepath = os.path.join(OUT, 'assada_e_queimada.png')
bpy.ops.render.render(write_still=True)
