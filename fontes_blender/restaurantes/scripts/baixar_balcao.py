import bpy, bmesh, sys, json, math, numpy as np
args = sys.argv[sys.argv.index('--')+1:]
src, dst, cfg = args[0], args[1], json.loads(args[2])
pts = np.array(cfg['pontos'], float)
def f(z):
    return float(np.interp(z, pts[:, 0], pts[:, 1], left=z, right=z + (pts[-1, 1] - pts[-1, 0])))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
o = [x for x in bpy.context.scene.objects if x.type == 'MESH'][0]
bpy.context.view_layer.objects.active = o
nomes = [m.name if m else '' for m in o.data.materials]
bm = bmesh.new(); bm.from_mesh(o.data); bm.verts.ensure_lookup_table(); bm.faces.ensure_lookup_table()
seen = set(); ilhas = []
for v in bm.verts:
    if v.index in seen: continue
    st = [v]; seen.add(v.index); g = []
    while st:
        a = st.pop(); g.append(a)
        for e in a.link_edges:
            b = e.other_vert(a)
            if b.index not in seen:
                seen.add(b.index); st.append(b)
    ilhas.append(g)
def mats(g):
    return {nomes[fc.material_index] for v in g for fc in v.link_faces}
rigidos = {}
for g in ilhas:
    ms = mats(g); z = [v.co.z for v in g]
    for regra in cfg['rigidos']:
        if any(regra['mat'] in m for m in ms):
            if regra.get('zmin') is not None and min(z) < regra['zmin']: continue
            if regra.get('vao') is not None and max(z) - min(z) > regra['vao']: continue
            if regra.get('caixa') is not None:
                x0, x1, y0, y1 = regra['caixa']
                if not all(x0 <= v.co.x <= x1 and y0 <= v.co.y <= y1 for v in g): continue
            rigidos.setdefault(regra['grupo'], []).append(g); break
fixos = set()
for nome, gs in rigidos.items():
    zs = [v.co.z for g in gs for v in g]
    ref = min(zs) if cfg.get('ancora', {}).get(nome) == 'base' else (min(zs) + max(zs)) / 2
    d = f(ref) - ref
    for g in gs:
        for v in g:
            v.co.z += d; fixos.add(v.index)
    print('RIGIDO', nome, len(gs), round(d, 3))
for v in bm.verts:
    if v.index not in fixos:
        v.co.z = f(v.co.z)
bm.to_mesh(o.data); bm.free()
bpy.ops.object.mode_set(mode='EDIT')
if hasattr(bpy.ops.mesh, 'customdata_custom_splitnormals_clear'):
    bpy.ops.mesh.customdata_custom_splitnormals_clear()
bpy.ops.object.mode_set(mode='OBJECT')
try:
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
except Exception:
    bpy.ops.object.shade_smooth()
v = np.array([[*x.co] for x in o.data.vertices])
print('RES', json.dumps({'tris': sum(len(p.vertices) - 2 for p in o.data.polygons), 'min': np.round(v.min(0), 3).tolist(), 'max': np.round(v.max(0), 3).tolist()}))
o.select_set(True)
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', use_selection=True, export_apply=True, export_yup=True,
                          export_image_format='AUTO', export_extras=False, export_cameras=False, export_lights=False)
