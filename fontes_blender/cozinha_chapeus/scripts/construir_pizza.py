import bpy, sys, os, json, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Vector
from lib import reset, collection, CTX
import pizza
import assar

args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
OUT = args[0]
so = args[1].split(',') if len(args) > 1 and args[1] else None


def desc(o):
    r = []
    for c in o.children:
        r.append(c)
        r += desc(c)
    return r


reset()
bpy.context.scene.render.engine = 'CYCLES'
alto = collection('Pizza detalhada')
baixo = collection('Pizza jogo')
CTX['bcol'] = alto
rel = []
todos = [(n, f, o, r, e, 'produtos') for n, f, o, r, e in pizza.ITENS] + [(n, f, o, r, e, 'ferramentas') for n, f, o, r, e in pizza.FERRAMENTAS]
for i, (nome, fn, orc, res, emp, pasta) in enumerate(todos):
    if so and nome not in so:
        continue
    t = time.time()
    root = fn(None)
    bpy.context.view_layer.update()
    mn = Vector((1e9,) * 3)
    mx = -mn
    for o in desc(root):
        if o.type == 'MESH':
            for c in o.bound_box:
                p = o.matrix_world @ Vector(c)
                mn = Vector(map(min, mn, p))
                mx = Vector(map(max, mx, p))
    base = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z))
    finos = ('molho_tomate', 'queijo', 'oregano', 'manjericao')
    ext = 0.004 if nome.startswith(finos) else None
    L, info = assar.finalize(root, nome, orc, res, extrusao=ext)
    for c in list(L.users_collection):
        c.objects.unlink(L)
    baixo.objects.link(L)
    vazios = []
    if emp:
        for nm, pos in emp(L.data):
            e = bpy.data.objects.new(nm, None)
            e.empty_display_size = 0.03
            baixo.objects.link(e)
            e.location = Vector(pos) - base
            e.parent = L
            vazios.append(e)
        info['pontos'] = {e.name.split('.')[0]: [round(v, 4) for v in e.location] for e in vazios}
    tam = assar.exportar(L, os.path.join(OUT, 'glb', pasta, nome + '.glb'), vazios)
    info['kb'] = tam // 1024
    info['segundos'] = round(time.time() - t, 1)
    info['pasta'] = pasta
    rel.append(info)
    print('ITEM', json.dumps(info, ensure_ascii=False), flush=True)
    for e in vazios:
        e.name = nome + '__' + e.name.split('.')[0]
    root.location = (1.0 + (i % 8) * 0.5, 4.0 + (i // 8) * 0.5, 0)
    L.location = (1.0 + (i % 8) * 0.5, 1.5 + (i // 8) * 0.5, 0)
for c in bpy.data.collections:
    if c.name == '_assar':
        for o in list(c.objects):
            bpy.data.objects.remove(o)
        bpy.data.collections.remove(c)
        break
with open(os.path.join(OUT, 'relatorio.json' if not so else 'relatorio_parcial.json'), 'w') as f:
    json.dump(rel, f, indent=1, ensure_ascii=False)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, 'pizza.blend' if not so else 'pizza_parcial.blend'), compress=True)
