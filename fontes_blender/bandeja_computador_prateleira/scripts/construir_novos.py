import bpy, sys, os, json, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Vector, Matrix
from lib import reset, collection, CTX
import novos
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
alto = collection('Detalhados')
baixo = collection('Jogo')
CTX['bcol'] = alto
rel = []
for i, (nome, fn, orc, res, emp, pasta) in enumerate(novos.ITENS):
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
    L, info = assar.finalize(root, nome, orc, res)
    L.data.transform(Matrix.Translation(base))
    for m in L.data.materials:
        if m and m.name.endswith('_vidro'):
            vb = m.node_tree.nodes['Principled BSDF']
            vb.inputs['Base Color'].default_value = (1.0, 0.96, 0.88, 1)
            vb.inputs['Alpha'].default_value = 0.12
    L.data.update()
    for c in list(L.users_collection):
        c.objects.unlink(L)
    baixo.objects.link(L)
    vazios = []
    if emp:
        for nm, pos in emp(L.data):
            e = bpy.data.objects.new(nm, None)
            e.empty_display_size = 0.03
            baixo.objects.link(e)
            e.location = Vector(pos)
            r = novos.ROTACOES.get((nome, nm))
            if r:
                e.rotation_euler = r
            e.parent = L
            vazios.append(e)
        info['pontos'] = {e.name.split('.')[0]: [round(v, 4) for v in e.location] for e in vazios}
    cs = [Vector(c) for c in L.bound_box]
    info['caixa_min'] = [round(min(c[k] for c in cs), 3) for k in range(3)]
    info['caixa_max'] = [round(max(c[k] for c in cs), 3) for k in range(3)]
    tam = assar.exportar(L, os.path.join(OUT, 'glb', pasta, nome + '.glb'), vazios)
    info['kb'] = tam // 1024
    info['segundos'] = round(time.time() - t, 1)
    info['pasta'] = pasta
    rel.append(info)
    print('ITEM', json.dumps(info, ensure_ascii=False), flush=True)
    for e in vazios:
        e.name = nome + '__' + e.name.split('.')[0]
    root.location = (1.5 * (i + 1), 3.0, 0)
    L.location = (1.5 * (i + 1), 0, 0)
    L.hide_render = True
    for o in [root] + desc(root):
        o.hide_render = True
if not so or 'balde_esfregao' in so:
    t = time.time()
    partes = []
    for i, (nome, fn, orc, res) in enumerate(novos.BALDE):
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
        L, info = assar.finalize(root, nome, orc, res)
        L.data.transform(Matrix.Translation(base))
        L.data.update()
        for c in list(L.users_collection):
            c.objects.unlink(L)
        baixo.objects.link(L)
        partes.append(L)
        rel.append(info)
        print('PARTE', json.dumps(info, ensure_ascii=False), flush=True)
        root.location = (-1.5 * (i + 1), 3.0, 0)
        for o in [root] + desc(root):
            o.hide_render = True
    tam = assar.exportar(partes[0], os.path.join(OUT, 'glb', 'ferramentas', 'balde_esfregao.glb'), partes[1:])
    print('ITEM', json.dumps({'item': 'balde_esfregao', 'kb': tam // 1024, 'segundos': round(time.time() - t, 1)}), flush=True)
    for L in partes:
        L.location.x -= 1.5
for c in bpy.data.collections:
    if c.name == '_assar':
        for o in list(c.objects):
            bpy.data.objects.remove(o)
        bpy.data.collections.remove(c)
        break
with open(os.path.join(OUT, 'relatorio.json' if not so else 'relatorio_parcial.json'), 'w') as f:
    json.dump(rel, f, indent=1, ensure_ascii=False)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, 'novos.blend' if not so else 'novos_parcial.blend'), compress=True)
