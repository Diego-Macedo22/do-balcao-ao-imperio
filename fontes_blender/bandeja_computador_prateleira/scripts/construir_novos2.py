import bpy, sys, os, json, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Vector, Matrix
from lib import reset, collection, CTX
import novos2 as novos
import bmesh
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
if not so or 'vassoura' in so:
    t = time.time()
    nome, fn, orc, res = novos.VASSOURA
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
    topo = novos.VM_CERDA_TOPO
    C = L.copy()
    C.data = L.data.copy()
    C.name = 'cerdas'
    C.data.name = 'cerdas'
    baixo.objects.link(C)
    for ob, manter in ((L, False), (C, True)):
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        fora = [f for f in bm.faces if (f.calc_center_median().z < topo + 0.004) != manter]
        bmesh.ops.delete(bm, geom=fora, context='FACES')
        if manter:
            for z in (0.04, 0.08, 0.115):
                g = bm.verts[:] + bm.edges[:] + bm.faces[:]
                bmesh.ops.bisect_plane(bm, geom=g, plane_co=(0, 0, z), plane_no=(0, 0, 1))
        bm.to_mesh(ob.data)
        bm.free()
        ob.data.update()
    C.data.transform(Matrix.Translation((0, 0, -topo)))
    C.location = (0, 0, topo)
    C.parent = L
    comp = topo
    C.shape_key_add(name='Basis', from_mix=False)
    def chave(nm, f):
        k = C.shape_key_add(name=nm, from_mix=False)
        for i, v in enumerate(C.data.vertices):
            s = max(0.0, min(1.0, -v.co.z / comp))
            k.data[i].co = Vector(f(v.co.copy(), s))
        return k
    A = 0.055
    chave('dobra_direita', lambda c, s: (c.x + A * s ** 1.7, c.y, c.z + 0.25 * A * s ** 2))
    chave('dobra_esquerda', lambda c, s: (c.x - A * s ** 1.7, c.y, c.z + 0.25 * A * s ** 2))
    chave('dobra_frente', lambda c, s: (c.x, c.y - A * s ** 1.7, c.z + 0.3 * A * s ** 2))
    chave('dobra_tras', lambda c, s: (c.x, c.y + A * s ** 1.7, c.z + 0.3 * A * s ** 2))
    chave('abre', lambda c, s: (c.x * (1 + 0.1 * s ** 1.5), c.y * (1 + 0.7 * s ** 1.5), c.z + 0.018 * s ** 1.5))
    sc = bpy.context.scene
    sc.render.fps = 30
    kb = C.data.shape_keys.key_blocks
    quadros = [
        (0.0, {}), (0.07, {'dobra_direita': 0.85, 'abre': 0.45}), (0.12, {'dobra_direita': 0.35, 'abre': 0.3}),
        (0.2, {'dobra_esquerda': 0.95, 'abre': 0.6}), (0.28, {'dobra_esquerda': 0.35, 'abre': 0.3}),
        (0.35, {'dobra_direita': 0.9, 'abre': 0.5}), (0.42, {'dobra_direita': 0.3, 'abre': 0.3}),
        (0.5, {'dobra_esquerda': 0.95, 'abre': 0.6}), (0.58, {'dobra_esquerda': 0.3, 'abre': 0.25}),
        (0.66, {'dobra_direita': 0.12, 'abre': 0.08}), (0.74, {}),
    ]
    nomes = ['dobra_direita', 'dobra_esquerda', 'dobra_frente', 'dobra_tras', 'abre']
    for tq, vals in quadros:
        f = round(tq * 30)
        for nm in nomes:
            kb[nm].value = vals.get(nm, 0.0)
            kb[nm].keyframe_insert('value', frame=f)
    for nm in nomes:
        kb[nm].value = 0.0
    act = C.data.shape_keys.animation_data.action
    act.name = 'varrer'
    sc.frame_start, sc.frame_end = 0, round(0.74 * 30)
    info['cerdas_tris'] = assar.ntri(C)
    info['tris_total'] = assar.ntri(L) + assar.ntri(C)
    cs = [L.matrix_world @ Vector(c) for c in L.bound_box] + [C.matrix_world @ Vector(c) for c in C.bound_box]
    info['caixa_min'] = [round(min(c[k] for c in cs), 3) for k in range(3)]
    info['caixa_max'] = [round(max(c[k] for c in cs), 3) for k in range(3)]
    caminho = os.path.join(OUT, 'glb', 'ferramentas', 'vassoura.glb')
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    assar._sel([L, C], L)
    bpy.ops.export_scene.gltf(filepath=caminho, export_format='GLB', use_selection=True, export_apply=False,
                              export_yup=True, export_image_format='AUTO', export_extras=False,
                              export_cameras=False, export_lights=False, export_morph=True,
                              export_animations=True, export_animation_mode='ACTIONS', export_morph_normal=True)
    info['kb'] = os.path.getsize(caminho) // 1024
    info['segundos'] = round(time.time() - t, 1)
    rel.append(info)
    print('ITEM', json.dumps(info, ensure_ascii=False), flush=True)
    root.location = (-1.5, 3.0, 0)
    for o in [root] + desc(root):
        o.hide_render = True
for c in bpy.data.collections:
    if c.name == '_assar':
        for o in list(c.objects):
            bpy.data.objects.remove(o)
        bpy.data.collections.remove(c)
        break
with open(os.path.join(OUT, 'relatorio.json' if not so else 'relatorio_parcial.json'), 'w') as f:
    json.dump(rel, f, indent=1, ensure_ascii=False)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, 'novos2.blend' if not so else 'novos2_parcial.blend'), compress=True)
