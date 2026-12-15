import bpy, bmesh, sys, os, json, math, mathutils
import numpy as np
args = sys.argv[sys.argv.index('--')+1:]
src, dst, alvo, planta = args[0], args[1], int(args[2]), args[3] == '1'
fracao_folhas = float(args[4]) if len(args) > 4 else 0.6
opc = dict(a.split('=', 1) for a in args[5:])
forca = [x for x in opc.get('forca', '').split(',') if x]
refaz = opc.get('refaz')
lados = int(opc.get('lados', 12))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
o = [x for x in bpy.context.scene.objects if x.type == 'MESH'][0]
nome = o.name
def ntri(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)
def ativar(obs, ativo):
    bpy.ops.object.mode_set(mode='OBJECT') if bpy.context.object and bpy.context.object.mode != 'OBJECT' else None
    for x in bpy.context.scene.objects: x.select_set(False)
    for x in obs: x.select_set(True)
    bpy.context.view_layer.objects.active = ativo
antes = ntri(o)
ativar([o], o)
bm = bmesh.new(); bm.from_mesh(o.data)
for mi in range(max(1, len(o.material_slots))):
    vs = list({v for f in bm.faces if f.material_index == mi for v in f.verts})
    if vs: bmesh.ops.remove_doubles(bm, verts=vs, dist=0.0001)
bm.to_mesh(o.data); bm.free()
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.customdata_custom_splitnormals_clear() if hasattr(bpy.ops.mesh, 'customdata_custom_splitnormals_clear') else None
bpy.ops.object.mode_set(mode='OBJECT')
vidro = None
if refaz:
    bm = bmesh.new(); bm.from_mesh(o.data)
    alvo_mat = [i for i, m in enumerate(o.data.materials) if m and refaz in m.name][0]
    fs = [f for f in bm.faces if f.material_index == alvo_mat]
    pts = np.array([[*v.co] for f in fs for v in f.verts])
    cx, cy = (pts[:, 0].max() + pts[:, 0].min()) / 2, (pts[:, 1].max() + pts[:, 1].min()) / 2
    r = float(np.percentile(np.hypot(pts[:, 0] - cx, pts[:, 1] - cy), 99))
    vidro = (cx, cy, float(pts[:, 2].min()), float(pts[:, 2].max()), r, o.data.materials[alvo_mat].name)
    bmesh.ops.delete(bm, geom=fs, context='FACES')
    bm.to_mesh(o.data); bm.free()
    alvo -= lados * 8 - 4
me = o.data
nomes_mat = [m.name if m else '' for m in me.materials]
mat_f = np.array([p.material_index for p in me.polygons]) if len(me.polygons) else np.zeros(0, int)
bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table()
seen = np.zeros(len(bm.faces), bool); grupos = []
for f in bm.faces:
    if seen[f.index]: continue
    st = [f]; seen[f.index] = True; g = []
    while st:
        h = st.pop(); g.append(h.index)
        for v in h.verts:
            for k in v.link_faces:
                if not seen[k.index]:
                    seen[k.index] = True; st.append(k)
    grupos.append(g)
tri_f = np.array([len(f.verts) - 2 for f in bm.faces])
co_f = [[v.co.copy() for v in f.verts] for f in bm.faces]
bm.free()
cs = [mathutils.Vector(c) for c in o.bound_box]
diag_item = (mathutils.Vector((max(c.x for c in cs), max(c.y for c in cs), max(c.z for c in cs))) - mathutils.Vector((min(c.x for c in cs), min(c.y for c in cs), min(c.z for c in cs)))).length
def info(g):
    pts = np.array([[*v] for i in g for v in co_f[i]])
    return pts, np.linalg.norm(pts.max(0) - pts.min(0)), int(tri_f[g].sum())
classe = np.zeros(len(tri_f), int)
folhas = []
for g in grupos:
    pts, d, t = info(g)
    forcado = forca and any(f in nomes_mat[mat_f[g[0]]] for f in forca) and t <= 200
    if planta and (forcado or (t <= 60 and d < min(0.35, 0.15 * diag_item))):
        classe[g] = 2; folhas.append((g, pts))
if folhas:
    pts_c = np.array([p.mean(0) for _, p in folhas])
    tf_total = sum(int(tri_f[g].sum()) for g, _ in folhas)
    orc_cards = min(int(alvo * fracao_folhas), max(16, tf_total // 3))
else:
    orc_cards = 0
orc_resto = alvo - orc_cards
limiar = 48
while True:
    for g in grupos:
        if classe[g[0]] == 2: continue
        classe[g] = 1 if tri_f[g].sum() <= limiar else 0
    prot = tri_f[classe == 1].sum(); grande = tri_f[classe == 0].sum()
    if prot <= orc_resto * 0.6 or limiar <= 0: break
    limiar = limiar // 2 if limiar > 6 else 0
def separar(ob, mascara, sufixo):
    ativar([ob], ob)
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_mode(type='FACE'); bpy.ops.mesh.select_all(action='DESELECT')
    bpy.ops.object.mode_set(mode='OBJECT')
    ob.data.polygons.foreach_set('select', mascara.astype(bool))
    ob.data.update()
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.separate(type='SELECTED'); bpy.ops.object.mode_set(mode='OBJECT')
    novo = [x for x in bpy.context.selected_objects if x is not ob][0]
    novo.name = nome + sufixo
    return novo
partes = {}
idx = classe.copy()
if (idx == 2).any():
    partes['folhas'] = separar(o, idx == 2, '_folhas'); idx = idx[idx != 2]
if (idx == 1).any() and (idx == 0).any():
    partes['prot'] = separar(o, idx == 1, '_prot'); idx = idx[idx != 1]
partes['grande'] = o
g_ob = partes['grande']
if len(g_ob.data.polygons):
    alvo_g = orc_resto - (ntri(partes['prot']) if 'prot' in partes else 0)
    if ntri(g_ob) > alvo_g:
        ativar([g_ob], g_ob)
        bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.mesh.dissolve_limited(angle_limit=math.radians(0.5), delimit={'MATERIAL', 'SEAM', 'UV', 'SHARP'})
        bpy.ops.mesh.quads_convert_to_tris(); bpy.ops.object.mode_set(mode='OBJECT')
    if ntri(g_ob) > alvo_g:
        b2 = bmesh.new(); b2.from_mesh(g_ob.data)
        feat = {v.index for e in b2.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(20) for v in e.verts}
        livres = [v.index for v in b2.verts if v.index not in feat]
        b2.free()
        vg = g_ob.vertex_groups.new(name='livre')
        if livres: vg.add(livres, 1.0, 'REPLACE')
    for tentativa in range(6):
        t = ntri(g_ob)
        if t <= alvo_g: break
        m = g_ob.modifiers.new('dec', 'DECIMATE'); m.decimate_type = 'COLLAPSE'; m.ratio = max(0.01, alvo_g * 0.97 / t); m.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=m.name)
    for vgx in list(g_ob.vertex_groups): g_ob.vertex_groups.remove(vgx)
cards = None
if folhas:
    F = partes['folhas']
    M = max(8, orc_cards // 2)
    centros = np.array([p.mean(0) for _, p in folhas])
    lo, hi = 0.005, diag_item
    for _ in range(40):
        s = (lo + hi) / 2
        chaves = {tuple(k) for k in np.floor(centros / s).astype(int)}
        if len(chaves) > M: lo = s
        else: hi = s
    s = hi
    chave = [tuple(k) for k in np.floor(centros / s).astype(int)]
    clus = {}
    for i, k in enumerate(chave): clus.setdefault(k, []).append(i)
    lista = list(clus.values())
    S = math.ceil(math.sqrt(len(lista)))
    res = 1024
    centro_item = centros.mean(0)
    cbm = bmesh.new(); uvl = cbm.loops.layers.uv.new('UVMap')
    esp = []
    for n, membros in enumerate(lista):
        pts = np.vstack([folhas[i][1] for i in membros])
        c = (pts.max(0) + pts.min(0)) / 2 if len(membros) == 1 else pts.mean(0)
        q = pts - c
        w, vec = np.linalg.eigh(q.T @ q + np.eye(3) * 1e-9)
        nrm, v, u = vec[:, 0], vec[:, 1], vec[:, 2]
        if np.dot(nrm, c - centro_item) < 0: nrm = -nrm
        if np.dot(np.cross(u, v), nrm) < 0: v = -v
        pu, pv, pn = q @ u, q @ v, q @ nrm
        a0, a1, b0, b1 = pu.min(), pu.max(), pv.min(), pv.max()
        pad = 0.04 * max(a1 - a0, b1 - b0, 0.02)
        a0 -= pad; a1 += pad; b0 -= pad; b1 += pad
        cc = c + u * 0 + nrm * float(np.median(pn))
        esp.append(float(np.abs(pn - np.median(pn)).max()))
        vs = [cbm.verts.new(mathutils.Vector(cc + u * a + v * b)) for a, b in ((a0, b0), (a1, b0), (a1, b1), (a0, b1))]
        f = cbm.faces.new(vs)
        col, row = n % S, n // S
        px = 1.0 / S; ins = 1.5 / res
        uvs = ((col * px + ins, row * px + ins), ((col + 1) * px - ins, row * px + ins), ((col + 1) * px - ins, (row + 1) * px - ins), (col * px + ins, (row + 1) * px - ins))
        for lp, uv in zip(f.loops, uvs): lp[uvl].uv = uv
    cme = bpy.data.meshes.new(nome + '_cards'); cbm.to_mesh(cme); cbm.free()
    cards = bpy.data.objects.new(nome + '_cards', cme); bpy.context.scene.collection.objects.link(cards)
    img = bpy.data.images.new(nome + '_folhagem', res, res, alpha=True)
    img.generated_color = (0, 0, 0, 0)
    mat = bpy.data.materials.new(nome + '_folhagem'); mat.use_nodes = True
    nt = mat.node_tree; bsdf = nt.nodes['Principled BSDF']
    tex = nt.nodes.new('ShaderNodeTexImage'); tex.image = img; tex.interpolation = 'Linear'
    nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    lt = nt.nodes.new('ShaderNodeMath'); lt.operation = 'LESS_THAN'; lt.inputs[1].default_value = 0.5
    sb = nt.nodes.new('ShaderNodeMath'); sb.operation = 'SUBTRACT'; sb.inputs[0].default_value = 1.0
    nt.links.new(tex.outputs['Alpha'], lt.inputs[0]); nt.links.new(lt.outputs[0], sb.inputs[1]); nt.links.new(sb.outputs[0], bsdf.inputs['Alpha'])
    bsdf.inputs['Roughness'].default_value = 0.75
    mat.use_backface_culling = False
    nt.nodes.active = tex
    cme.materials.append(mat)
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 4
    sc.render.bake.use_selected_to_active = True
    e = float(np.percentile(esp, 95)) + 0.01
    sc.render.bake.cage_extrusion = e
    sc.render.bake.max_ray_distance = 2.2 * e
    sc.render.bake.margin = 0
    sc.render.bake.use_clear = False
    sc.render.bake.target = 'IMAGE_TEXTURES'
    ativar([F, cards], cards)
    bpy.ops.object.bake(type='DIFFUSE', pass_filter={'COLOR'}, margin=0, use_clear=False)
    px = np.array(img.pixels[:]).reshape(-1, 4)
    print('cobertura', round(float((px[:, 3] > 0.5).mean()), 3), 'cards', len(lista), 'e', round(e, 3), flush=True)
    img.pack()
    bpy.data.objects.remove(F)
juntar = [x for x in (cards, partes.get('prot'), partes['grande']) if x is not None and len(x.data.polygons)]
ativar(juntar, partes['grande'])
if len(juntar) > 1: bpy.ops.object.join()
o = partes['grande']; o.name = nome; o.data.name = nome
if vidro:
    cx, cy, z0, z1, r, mnome = vidro
    if mnome not in [m.name for m in o.data.materials if m]:
        o.data.materials.append(bpy.data.materials[mnome])
    mi = [i for i, m in enumerate(o.data.materials) if m and m.name == mnome][0]
    ri = r * 0.9; zb = z0 + (z1 - z0) * 0.08
    b3 = bmesh.new(); b3.from_mesh(o.data)
    def anel(rr, z):
        return [b3.verts.new((cx + rr * math.cos(2 * math.pi * k / lados), cy + rr * math.sin(2 * math.pi * k / lados), z)) for k in range(lados)]
    a0, a1, b1, b0 = anel(r, z0), anel(r, z1), anel(ri, z1), anel(ri, zb)
    novas = []
    for k in range(lados):
        j = (k + 1) % lados
        novas.append(b3.faces.new((a0[k], a0[j], a1[j], a1[k])))
        novas.append(b3.faces.new((a1[k], a1[j], b1[j], b1[k])))
        novas.append(b3.faces.new((b1[k], b1[j], b0[j], b0[k])))
    novas.append(b3.faces.new(list(reversed(a0))))
    novas.append(b3.faces.new(b0))
    for f in novas: f.material_index = mi
    bmesh.ops.triangulate(b3, faces=novas)
    b3.normal_update()
    b3.to_mesh(o.data); b3.free()
try:
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
except Exception:
    bpy.ops.object.shade_smooth()
depois = ntri(o)
cs = [mathutils.Vector(c) for c in o.bound_box]
mn = mathutils.Vector((min(c.x for c in cs), min(c.y for c in cs), min(c.z for c in cs)))
mx = mathutils.Vector((max(c.x for c in cs), max(c.y for c in cs), max(c.z for c in cs)))
base = mathutils.Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z))
if base.length > 1e-5:
    o.data.transform(mathutils.Matrix.Translation(-base)); o.data.update()
os.makedirs(os.path.dirname(dst), exist_ok=True)
ativar([o], o)
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', use_selection=True, export_apply=True, export_yup=True,
                          export_image_format='AUTO', export_extras=False, export_cameras=False, export_lights=False)
print('RES', json.dumps({'arquivo': os.path.basename(dst), 'antes': antes, 'depois': depois, 'limiar': limiar}), flush=True)
