import bpy, bmesh, math, os, json
import numpy as np
from mathutils import Vector, Matrix


def _desc(o):
    out = []
    for c in o.children:
        out.append(c)
        out += _desc(c)
    return out


def ntri(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def _sel(obs, act):
    if bpy.context.object and bpy.context.object.mode != 'OBJECT':
        bpy.ops.object.mode_set(mode='OBJECT')
    for x in bpy.context.view_layer.objects:
        x.select_set(False)
    for x in obs:
        x.select_set(True)
    bpy.context.view_layer.objects.active = act


def _bake_col():
    c = bpy.data.collections.get('_assar')
    if c is None:
        c = bpy.data.collections.new('_assar')
        bpy.context.scene.collection.children.link(c)
    return c


def _box_uv(me):
    bm = bmesh.new()
    bm.from_mesh(me)
    uv = bm.loops.layers.uv.new('UVMap')
    cs = [v.co for v in bm.verts]
    if cs:
        mn = Vector((min(c.x for c in cs), min(c.y for c in cs), min(c.z for c in cs)))
        mx = Vector((max(c.x for c in cs), max(c.y for c in cs), max(c.z for c in cs)))
        d = mx - mn
        d = Vector((max(d.x, 1e-6), max(d.y, 1e-6), max(d.z, 1e-6)))
        for f in bm.faces:
            n = f.normal
            ax = max(range(3), key=lambda i: abs(n[i]))
            a, b = [(1, 2), (0, 2), (0, 1)][ax]
            sg = 1 if n[ax] >= 0 else -1
            for lp in f.loops:
                c = lp.vert.co
                u = (c[a] - mn[a]) / d[a]
                if (ax == 1 and sg > 0) or (ax == 0 and sg < 0):
                    u = 1 - u
                lp[uv].uv = (u, (c[b] - mn[b]) / d[b])
    bm.to_mesh(me)
    bm.free()


def _snapshot(parts, name):
    dg = bpy.context.evaluated_depsgraph_get()
    col = _bake_col()
    tmp = []
    for o in parts:
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), preserve_all_data_layers=False, depsgraph=dg)
        if len(me.polygons) == 0:
            bpy.data.meshes.remove(me)
            continue
        if not me.uv_layers:
            _box_uv(me)
        t = bpy.data.objects.new(o.name + '_s', me)
        col.objects.link(t)
        t.matrix_world = o.matrix_world.copy()
        tmp.append(t)
    if not tmp:
        return None
    _sel(tmp, tmp[0])
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(tmp) > 1:
        bpy.ops.object.join()
    h = tmp[0]
    h.name = name
    h.data.name = name
    return h


def _kind(m):
    if m is None:
        return 'opaco'
    k = m.get('kind', '')
    if k == 'glass':
        return 'vidro'
    if k == 'emit':
        return 'luz'
    return 'opaco'


def _img(name, res, alpha=False):
    old = bpy.data.images.get(name)
    if old:
        bpy.data.images.remove(old)
    im = bpy.data.images.new(name, res, res, alpha=alpha, float_buffer=False)
    return im


def _bake(kind, H, L, ext, img, samples):
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = samples
    b = sc.render.bake
    b.use_selected_to_active = True
    b.cage_extrusion = ext
    b.max_ray_distance = ext * 2.5
    b.margin = 8
    b.margin_type = 'EXTEND'
    b.use_clear = True
    b.target = 'IMAGE_TEXTURES'
    nt = L.data.materials[0].node_tree
    for n in nt.nodes:
        n.select = False
    tn = nt.nodes['alvo']
    tn.image = img
    nt.nodes.active = tn
    tn.select = True
    _sel([H, L], L)
    if kind == 'DIFFUSE':
        bpy.ops.object.bake(type='DIFFUSE', pass_filter={'COLOR'})
    else:
        bpy.ops.object.bake(type=kind)
    return np.array(img.pixels[:], dtype=np.float32).reshape(-1, 4)


def finalize(root, name, orcamento, res=1024, ao_forca=0.6, extrusao=None, ao_dist=None, metal_rough=None, proxy=False, quebra=None):
    parts = [o for o in _desc(root) if o.type == 'MESH']
    grupos = {'opaco': [], 'vidro': [], 'luz': []}
    for o in parts:
        ks = {_kind(s.material) for s in o.material_slots} or {'opaco'}
        if len(ks) == 1:
            grupos[ks.pop()].append(o)
        else:
            grupos['opaco'].append(o)
    root.location = (0, 0, 0)
    root.rotation_euler = (0, 0, 0)
    bpy.context.view_layer.update()
    H = _snapshot(grupos['opaco'], name + '_alto')
    for o in parts:
        o.hide_render = True
    V = _snapshot(grupos['vidro'], name + '_vidro') if grupos['vidro'] else None
    E = _snapshot(grupos['luz'], name + '_luz') if grupos['luz'] else None
    extra = (ntri(V) if V else 0) + (ntri(E) if E else 0)
    alvo = orcamento - extra
    tri_alto = ntri(H)
    if proxy:
        L = _snapshot([o for o in grupos['opaco'] if not o.get('so_alto')], name)
    else:
        L = H.copy()
        L.data = H.data.copy()
        L.name = name
        L.data.name = name
        _bake_col().objects.link(L)
    _sel([L], L)
    bm = bmesh.new()
    bm.from_mesh(L.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0002)
    bm.to_mesh(L.data)
    bm.free()
    dec = False
    if ntri(L) > alvo and not proxy:
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.mesh.dissolve_limited(angle_limit=math.radians(1.0), delimit={'NORMAL'})
        bpy.ops.object.mode_set(mode='OBJECT')
    for _ in range(0 if proxy else 6):
        t = ntri(L)
        if t <= alvo:
            break
        dec = True
        m = L.modifiers.new('dec', 'DECIMATE')
        m.decimate_type = 'COLLAPSE'
        m.ratio = max(0.02, alvo * 0.96 / t)
        m.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=m.name)
    me = L.data
    if proxy:
        bm = bmesh.new()
        bm.from_mesh(me)
        zmin = min(v.co.z for v in bm.verts)
        chao = [f for f in bm.faces if f.normal.z < -0.9 and f.calc_center_median().z < zmin + 0.02]
        bmesh.ops.delete(bm, geom=chao, context='FACES')
        if quebra is None:
            bmesh.ops.split_edges(bm, edges=bm.edges[:])
        else:
            lim = math.radians(quebra)
            bmesh.ops.split_edges(bm, edges=[e for e in bm.edges if len(e.link_faces) != 2 or e.calc_face_angle(0) > lim])
        bm.to_mesh(me)
        bm.free()
    while me.uv_layers:
        me.uv_layers.remove(me.uv_layers[0])
    me.uv_layers.new(name='UVMap')
    me.materials.clear()
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.004, area_weight=0.0, scale_to_bounds=False)
    try:
        bpy.ops.uv.pack_islands(margin=0.004, rotate=True, shape_method='CONCAVE')
    except Exception:
        bpy.ops.uv.pack_islands(margin=0.004, rotate=True)
    bpy.ops.object.mode_set(mode='OBJECT')
    mat = bpy.data.materials.new(name + '_atlas')
    mat.use_nodes = True
    nt = mat.node_tree
    bs = nt.nodes['Principled BSDF']
    tn = nt.nodes.new('ShaderNodeTexImage')
    tn.name = 'alvo'
    me.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = True
    try:
        me.set_sharp_from_angle(angle=math.radians(40))
    except Exception:
        pass
    if quebra is not None:
        wn = L.modifiers.new('wn', 'WEIGHTED_NORMAL')
        wn.mode = 'FACE_AREA'
        wn.weight = 100
        wn.keep_sharp = True
        _sel([L], L)
        bpy.ops.object.modifier_apply(modifier=wn.name)
    dims = Vector(H.dimensions)
    ext = extrusao or (0.012 if not dec else max(0.02, 0.02 * dims.length))
    L.visible_diffuse = False
    L.visible_glossy = False
    L.visible_shadow = False
    L.visible_transmission = False
    L.visible_volume_scatter = False
    sc = bpy.context.scene
    if sc.world is None:
        w = bpy.data.worlds.new('w')
        sc.world = w
    sc.world.light_settings.distance = ao_dist or max(0.08, min(0.35, dims.length * 0.12))
    for x in (V, E):
        if x:
            x.hide_render = True
    guard = []
    for sl in H.material_slots:
        mt = sl.material
        if mt is None or not mt.node_tree:
            continue
        bsd = mt.node_tree.nodes.get('Principled BSDF')
        if bsd is None:
            continue
        mv = bsd.inputs['Metallic'].default_value
        guard.append((bsd, mv, tuple(bsd.inputs['Emission Color'].default_value), bsd.inputs['Emission Strength'].default_value))
        bsd.inputs['Metallic'].default_value = 0.0
    i_col = _img(name + '_cor_tmp', res)
    col = _bake('DIFFUSE', H, L, ext, i_col, 1)
    for bsd, mv, ec, es in guard:
        bsd.inputs['Emission Color'].default_value = (mv, mv, mv, 1)
        bsd.inputs['Emission Strength'].default_value = 1.0
    i_m = _img(name + '_met_tmp', res)
    i_m.colorspace_settings.name = 'Non-Color'
    met = _bake('EMIT', H, L, ext, i_m, 1)
    for bsd, mv, ec, es in guard:
        bsd.inputs['Metallic'].default_value = mv
        bsd.inputs['Emission Color'].default_value = ec
        bsd.inputs['Emission Strength'].default_value = es
    i_ao = _img(name + '_ao_tmp', res)
    i_ao.colorspace_settings.name = 'Non-Color'
    ao = _bake('AO', H, L, ext, i_ao, 24)
    i_r = _img(name + '_rug_tmp', res)
    i_r.colorspace_settings.name = 'Non-Color'
    rug = _bake('ROUGHNESS', H, L, ext, i_r, 1)
    H.hide_render = True
    a = ao[:, :1]
    fator = (1 - ao_forca) + ao_forca * a
    lin = col[:, :3]
    final = np.empty_like(col)
    final[:, :3] = np.clip(lin * fator, 0, 1)
    final[:, 3] = 1
    i_final = _img(name + '_cor', res)
    i_final.colorspace_settings.name = 'sRGB'
    i_final.pixels.foreach_set(final.ravel())
    i_final.file_format = 'PNG'
    i_final.pack()
    orm = np.zeros_like(col)
    orm[:, 0] = 1
    orm[:, 1] = np.clip(rug[:, 0], 0.05, 1)
    orm[:, 2] = np.clip(met[:, 0], 0, 1)
    orm[:, 3] = 1
    i_orm = _img(name + '_rug', res // 2 if res > 512 else res)
    i_orm.colorspace_settings.name = 'Non-Color'
    small = orm.reshape(res, res, 4)
    if i_orm.size[0] != res:
        small = small.reshape(res // 2, 2, res // 2, 2, 4).mean(axis=(1, 3))
    i_orm.pixels.foreach_set(small.ravel())
    i_orm.file_format = 'PNG'
    i_orm.pack()
    for im in (i_col, i_ao, i_r, i_m):
        bpy.data.images.remove(im)
    nt.nodes.remove(tn)
    tc = nt.nodes.new('ShaderNodeTexImage')
    tc.image = i_final
    nt.links.new(tc.outputs['Color'], bs.inputs['Base Color'])
    tr = nt.nodes.new('ShaderNodeTexImage')
    tr.image = i_orm
    sep = nt.nodes.new('ShaderNodeSeparateColor')
    nt.links.new(tr.outputs['Color'], sep.inputs['Color'])
    nt.links.new(sep.outputs['Green'], bs.inputs['Roughness'])
    nt.links.new(sep.outputs['Blue'], bs.inputs['Metallic'])
    if proxy:
        bm = bmesh.new()
        bm.from_mesh(L.data)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0002)
        bm.to_mesh(L.data)
        bm.free()
    for x in (V, E):
        if x:
            x.hide_render = False
    juntar = [L]
    if V:
        vm = bpy.data.materials.new(name + '_vidro')
        vm.use_nodes = True
        vb = vm.node_tree.nodes['Principled BSDF']
        vb.inputs['Base Color'].default_value = (0.85, 0.93, 0.95, 1)
        vb.inputs['Roughness'].default_value = 0.05
        vb.inputs['Alpha'].default_value = 0.22
        try:
            vm.surface_render_method = 'BLENDED'
        except Exception:
            pass
        vm.use_backface_culling = False
        V.data.materials.clear()
        V.data.materials.append(vm)
        while V.data.uv_layers:
            V.data.uv_layers.remove(V.data.uv_layers[0])
        juntar.append(V)
    if E:
        cores = {}
        for s in E.material_slots:
            m = s.material
            bsd = m.node_tree.nodes.get('Principled BSDF')
            c = tuple(bsd.inputs['Emission Color'].default_value) if bsd else (1, 0.8, 0.5, 1)
            cores[s.material.name] = c
        c0 = list(cores.values())[0]
        em = bpy.data.materials.new(name + '_luz')
        em.use_nodes = True
        eb = em.node_tree.nodes['Principled BSDF']
        eb.inputs['Base Color'].default_value = c0
        eb.inputs['Emission Color'].default_value = c0
        eb.inputs['Emission Strength'].default_value = 3.0
        E.data.materials.clear()
        E.data.materials.append(em)
        while E.data.uv_layers:
            E.data.uv_layers.remove(E.data.uv_layers[0])
        juntar.append(E)
    for x in juntar[1:]:
        x.data.uv_layers.new(name='UVMap')
    _sel(juntar, L)
    if len(juntar) > 1:
        bpy.ops.object.join()
    L.visible_diffuse = True
    L.visible_glossy = True
    L.visible_shadow = True
    L.visible_transmission = True
    cs = [Vector(c) for c in L.bound_box]
    mn = Vector((min(c.x for c in cs), min(c.y for c in cs), min(c.z for c in cs)))
    mx = Vector((max(c.x for c in cs), max(c.y for c in cs), max(c.z for c in cs)))
    base = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z))
    L.data.transform(Matrix.Translation(-base))
    L.data.update()
    bpy.data.objects.remove(H)
    info = {'item': name, 'tri_alto': tri_alto, 'tri_final': ntri(L), 'medidas_m': [round(v, 3) for v in (mx - mn)],
            'decimado': dec, 'materiais': len(L.data.materials)}
    return L, info


def exportar(ob, path, empties=()):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    sel = [ob] + list(empties)
    _sel(sel, ob)
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_apply=True,
                              export_yup=True, export_image_format='JPEG', export_jpeg_quality=88, export_extras=False,
                              export_cameras=False, export_lights=False)
    return os.path.getsize(path)
