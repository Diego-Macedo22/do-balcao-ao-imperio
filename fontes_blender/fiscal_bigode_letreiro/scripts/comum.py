import bpy, bmesh, math, mathutils, sys, collections
sys.path.insert(0, "/home/user/fb/scripts")
import paleta

def importar(arq):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=arq)
    for o in [o for o in bpy.data.objects if o.name.startswith("Icosphere")]:
        bpy.data.objects.remove(o)
    arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
    corpo = bpy.data.objects["body-mesh"]; cabeca = bpy.data.objects["head-mesh"]
    return arm, corpo, cabeca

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

def mover_celula(f, uvl, dc, dr):
    for l in f.loops:
        l[uvl].uv.x += dc / 16
        l[uvl].uv.y -= dr / 4

def cor_chapada(f, uvl, nome):
    u, v = paleta.celula(nome)
    for l in f.loops:
        l[uvl].uv = (u, v)

def cor_kenney(f, uvl, c, r, t=0.5):
    u = (c + 0.5) / 16; v = 1 - (r + t) / 4
    for l in f.loops:
        l[uvl].uv = (u, v)

def peso_unico(o, bm, verts, osso):
    deform = bm.verts.layers.deform.verify()
    gi = o.vertex_groups[osso].index
    for v in verts:
        v[deform].clear()
        v[deform][gi] = 1.0

def caixa(bm, centro, tam, rot=None, bisel=0.0):
    fa = set(bm.faces); va = set(bm.verts)
    res = bmesh.ops.create_cube(bm, size=1.0)
    vs = res["verts"]
    m = mathutils.Matrix.Diagonal((tam[0], tam[1], tam[2], 1))
    if rot is not None:
        m = rot.to_4x4() @ m
    m = mathutils.Matrix.Translation(centro) @ m
    bmesh.ops.transform(bm, matrix=m, verts=vs)
    if bisel > 0:
        edges = list({e for v in vs for e in v.link_edges})
        bmesh.ops.bevel(bm, geom=edges, offset=bisel, segments=1, affect='EDGES', profile=0.5)
    return [v for v in bm.verts if v not in va], [f for f in bm.faces if f not in fa]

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

def mao(o, arm, osso, acao, quadro):
    sc = bpy.context.scene
    act = bpy.data.actions[acao]
    arm.animation_data_create(); arm.animation_data.action = act
    try: arm.animation_data.action_slot = act.slots[0]
    except Exception: pass
    sc.frame_set(int(act.frame_range[0] + quadro * (act.frame_range[1] - act.frame_range[0])))
    bpy.context.view_layer.update()
    pb = arm.pose.bones[osso]
    return pb.matrix.copy(), arm.data.bones[osso].matrix_local.copy()

def anexar(bm, bv, nome_uv):
    me = bpy.data.meshes.new("tmp")
    bv.to_mesh(me)
    me.uv_layers[0].name = nome_uv
    va = set(bm.verts); fa = set(bm.faces)
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)
    return [v for v in bm.verts if v not in va], [f for f in bm.faces if f not in fa]

def novo_bm():
    bv = bmesh.new()
    uvl = bv.loops.layers.uv.new("UVMap")
    return bv, uvl

def fatiar(bv, zs):
    for z in zs:
        bmesh.ops.bisect_plane(bv, geom=bv.verts[:] + bv.edges[:] + bv.faces[:], plane_co=(0, 0, z), plane_no=(0, 0, 1))
    bv.normal_update()
