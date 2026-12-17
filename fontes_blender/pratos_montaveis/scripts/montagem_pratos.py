import bpy, sys, os, math, json, random
from mathutils import Vector

args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
BASE, OUT, QUAL = args[0], args[1], args[2]
os.makedirs(OUT, exist_ok=True)
rel = {r['item']: r for r in json.load(open(os.path.join(BASE, 'relatorio.json')))}
G = os.path.join(BASE, 'glb', 'produtos', 'lanchonete')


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



def ponto(nome, p):
    return rel[nome]['pontos'][p]


def g(n):
    return os.path.join(G, n + '.glb')


def hotdog(x, y, molhos=(), rz=0.0):
    por(g('cachorro_quente'), (x, y, 0), rz)
    z = ponto('cachorro_quente', 'topo_molho')[2]
    for m in molhos:
        por(g('molho_' + m), (x, y, z), rz)


if 'cachorro' in QUAL:
    sc = cena((1900, 560))
    xs = [-0.75, -0.45, -0.15, 0.15, 0.45, 0.75]
    por(g('pao_hotdog'), (xs[0], 0.05, 0))
    por(g('salsicha_cru'), (xs[0], -0.05, 0))
    por(g('pao_hotdog_cortado'), (xs[1], 0.05, 0))
    por(g('salsicha_pronto'), (xs[1], -0.05, 0))
    hotdog(xs[2], 0)
    hotdog(xs[3], 0, ('ketchup',))
    hotdog(xs[4], 0, ('ketchup', 'mostarda'))
    hotdog(xs[5], 0, ('ketchup', 'maionese', 'mostarda'))
    camera(sc, (0, 0, 0), 2.2, alt=0.75, lens=40, ang=0.0)
    sc.render.filepath = os.path.join(OUT, 'cachorro_passo_a_passo.png')
    bpy.ops.render.render(write_still=True)
    sc = cena((1400, 800))
    combos = [('ketchup',), ('maionese',), ('mostarda',), ('ketchup', 'maionese'), ('maionese', 'mostarda'), ('ketchup', 'maionese', 'mostarda')]
    for i, c in enumerate(combos):
        hotdog(-0.25 + 0.25 * (i % 3), 0.06 - 0.12 * (i // 3), c)
    camera(sc, (0, 0, 0), 0.95, alt=1.1, lens=45, ang=-0.12)
    sc.render.filepath = os.path.join(OUT, 'cachorro_molhos.png')
    bpy.ops.render.render(write_still=True)

if 'balde' in QUAL:
    sc = cena((1500, 700))
    por(g('balde_asinhas_vazio'), (-0.3, 0.02, 0))
    por(g('balde_asinhas_cheio'), (0.0, 0.02, 0))
    for i, (e, x) in enumerate((('cru', 0.2), ('pronto', 0.3), ('queimado', 0.4))):
        por(g('asinha_' + e), (x, -0.02, 0), 1.2 + i * 0.3)
    camera(sc, (0.02, 0, 0.07), 1.25, alt=0.45, lens=45, ang=-0.12)
    sc.render.filepath = os.path.join(OUT, 'balde_e_asinhas.png')
    bpy.ops.render.render(write_still=True)

if 'pastel' in QUAL:
    sc = cena((1900, 560))
    xs = [-0.72, -0.43, -0.14, 0.15, 0.44, 0.72]
    zm = ponto('massa_pastel', 'topo')[2]
    cr = ponto('massa_pastel', 'recheio')
    for x in xs[:4]:
        por(g('massa_pastel'), (x, 0, 0))
    por(g('recheio_queijo'), (xs[1] + cr[0], cr[1], zm))
    por(g('recheio_carne'), (xs[2] + cr[0], cr[1], zm))
    por(g('recheio_frango'), (xs[3] + cr[0], cr[1], zm))
    por(g('pastel_cru'), (xs[4], 0.03, 0))
    por(g('pastel_pronto'), (xs[5], 0.05, 0))
    por(g('pastel_queimado'), (xs[5], -0.07, 0))
    camera(sc, (0, 0, 0), 2.1, alt=0.85, lens=40, ang=0.0)
    sc.render.filepath = os.path.join(OUT, 'pastel_passo_a_passo.png')
    bpy.ops.render.render(write_still=True)
