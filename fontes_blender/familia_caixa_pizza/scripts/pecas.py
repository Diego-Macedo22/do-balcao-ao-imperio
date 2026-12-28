import bpy, bmesh, math, mathutils, collections

def importar(arq):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=arq)
    for o in [o for o in bpy.data.objects if o.name.startswith("Icosphere")]:
        bpy.data.objects.remove(o)
    arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
    return arm, bpy.data.objects["body-mesh"], bpy.data.objects["head-mesh"]

def base_z(arm):
    return arm.data.bones["root"].head_local.z

def osso_da_face(o, f, deform):
    ws = collections.Counter()
    vg = {g.index: g.name for g in o.vertex_groups}
    for v in f.verts:
        for gi, w in v[deform].items():
            ws[vg[gi]] += w
    return ws.most_common(1)[0][0]

def celula_da_face(f, uvl):
    u = sum(l[uvl].uv.x for l in f.loops) / len(f.loops)
    v = sum(l[uvl].uv.y for l in f.loops) / len(f.loops)
    return (int(u * 16), int((1 - v) * 4))

def mover_para(f, uvl, de, para):
    for l in f.loops:
        l[uvl].uv.x += (para[0] - de[0]) / 16
        l[uvl].uv.y -= (para[1] - de[1]) / 4

def pintar(fs, uvl, cel, t=0.5):
    u = (cel[0] + 0.5) / 16; v = 1 - (cel[1] + t) / 4
    for f in fs:
        for l in f.loops:
            l[uvl].uv = (u, v)

def pintar_area(fs, uvl, cel, ex, ez):
    for f in fs:
        for l in f.loops:
            p = l.vert.co
            s = (p.x - ex[0]) / (ex[1] - ex[0]); t = (p.z - ez[0]) / (ez[1] - ez[0])
            l[uvl].uv = ((cel[0] + 0.03 + 1.94 * min(max(s, 0), 1)) / 16, 1 - (cel[1] + 0.03 + 0.94 * (1 - min(max(t, 0), 1))) / 4)

def pesar(o, bm, verts, osso):
    deform = bm.verts.layers.deform.verify()
    gi = o.vertex_groups[osso].index
    for v in verts:
        v[deform].clear()
        v[deform][gi] = 1.0

def _novos(bm, va, fa):
    return [v for v in bm.verts if v not in va], [f for f in bm.faces if f not in fa]

def caixa(bm, centro, tam, rot=None, bisel=0.0):
    va = set(bm.verts); fa = set(bm.faces)
    vs = bmesh.ops.create_cube(bm, size=1.0)["verts"]
    m = mathutils.Matrix.Diagonal((tam[0], tam[1], tam[2], 1))
    if rot is not None:
        m = rot.to_4x4() @ m
    m = mathutils.Matrix.Translation(centro) @ m
    bmesh.ops.transform(bm, matrix=m, verts=vs)
    if bisel > 0:
        edges = list({e for v in vs for e in v.link_edges})
        bmesh.ops.bevel(bm, geom=edges, offset=bisel, segments=1, affect='EDGES', profile=0.5)
    return _novos(bm, va, fa)

def bola(bm, centro, raio, esc=(1, 1, 1), seg=8, aneis=5):
    va = set(bm.verts); fa = set(bm.faces)
    vs = bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=aneis, radius=raio)["verts"]
    m = mathutils.Matrix.Translation(centro) @ mathutils.Matrix.Diagonal((esc[0], esc[1], esc[2], 1))
    bmesh.ops.transform(bm, matrix=m, verts=vs)
    return _novos(bm, va, fa)

def aro(bm, centro, r_in, r_out, prof, lados=8, giro=math.pi / 8):
    """Aro no plano XZ (de frente pra -Y), com espessura `prof` pra trás."""
    va = set(bm.verts); fa = set(bm.faces)
    cx, cy, cz = centro
    def anel(r, y):
        return [bm.verts.new((cx + r * math.cos(giro + 2 * math.pi * i / lados), y, cz + r * math.sin(giro + 2 * math.pi * i / lados))) for i in range(lados)]
    fi, fo = anel(r_in, cy), anel(r_out, cy)
    ti, to = anel(r_in, cy + prof), anel(r_out, cy + prof)
    for i in range(lados):
        j = (i + 1) % lados
        bm.faces.new((fi[i], fi[j], fo[j], fo[i]))
        bm.faces.new((to[i], to[j], ti[j], ti[i]))
        bm.faces.new((fo[i], fo[j], to[j], to[i]))
        bm.faces.new((ti[i], ti[j], fi[j], fi[i]))
    return _novos(bm, va, fa)

def trocar_imagem(arq_png, nome):
    img = bpy.data.images.load(arq_png)
    img.name = nome
    img.pack()
    for m in bpy.data.materials:
        if not m.node_tree:
            continue
        for n in m.node_tree.nodes:
            if n.type == 'TEX_IMAGE':
                n.image = img
    return img

def exportar(arq, arm):
    for o in bpy.data.objects:
        o.select_set(True)
    if arm.animation_data:
        arm.animation_data.action = None
    bpy.ops.export_scene.gltf(filepath=arq, export_format='GLB', export_animations=True,
                              export_animation_mode='ACTIONS', export_skins=True, export_yup=True,
                              export_image_format='AUTO', export_apply=False)

def tris(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)

def pesar_pernas(o, bm, verts):
    deform = bm.verts.layers.deform.verify()
    ge, gd = o.vertex_groups["leg-left"].index, o.vertex_groups["leg-right"].index
    for v in verts:
        v[deform].clear()
        v[deform][ge if v.co.x > 0 else gd] = 1.0
