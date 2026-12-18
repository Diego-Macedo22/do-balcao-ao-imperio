import bpy, bmesh, math, random, os
from mathutils import Vector, Matrix, Euler

TEX = '/home/user/bw/tex'
FONTS = {
    'serif': '/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf',
    'sans': '/usr/share/fonts/opentype/inter/Inter-Bold.otf',
    'sans_med': '/usr/share/fonts/opentype/inter/Inter-Medium.otf',
    'serif_reg': '/usr/share/fonts/truetype/liberation/LiberationSerif-Regular.ttf',
}
CTX = {'col': None, 'root': None}
_mats = {}
_fonts = {}
ITEMS = []


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()
    _fonts.clear()
    ITEMS.clear()


def collection(name, parent=None):
    c = bpy.data.collections.new(name)
    (parent or bpy.context.scene.collection).children.link(c)
    return c


def begin_item(name, col, label=None):
    c = collection(name, col)
    root = bpy.data.objects.new(name, None)
    root.empty_display_type = 'ARROWS'
    root.empty_display_size = 0.25
    c.objects.link(root)
    root['item'] = True
    root['label'] = label or name
    CTX['col'] = c
    CTX['root'] = root
    ITEMS.append((c, root))
    return root


def group(name, loc=(0, 0, 0), rot=(0, 0, 0), parent=None):
    e = bpy.data.objects.new(name, None)
    e.empty_display_size = 0.1
    CTX['col'].objects.link(e)
    e.parent = parent or CTX['root']
    e.location = loc
    e.rotation_euler = rot
    return e


def _new(name, me, loc, rot, parent, mats, scale=(1, 1, 1)):
    o = bpy.data.objects.new(name, me)
    CTX['col'].objects.link(o)
    o.parent = parent if parent is not None else CTX['root']
    o.location = loc
    o.rotation_euler = rot
    o.scale = scale
    if mats is not None:
        if not isinstance(mats, (list, tuple)):
            mats = [mats]
        for m in mats:
            me.materials.append(m)
    return o


def _from_bm(bm, name):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    return me


def smooth(o, angle=35):
    me = o.data
    for p in me.polygons:
        p.use_smooth = True
    if angle is not None:
        me.set_sharp_from_angle(angle=math.radians(angle))
    return o


def flat(o):
    for p in o.data.polygons:
        p.use_smooth = False
    return o


def bevel(o, w=0.01, seg=2, angle=40, harden=True):
    m = o.modifiers.new('Bevel', 'BEVEL')
    m.width = w
    m.segments = seg
    m.limit_method = 'ANGLE'
    m.angle_limit = math.radians(angle)
    m.harden_normals = harden
    m.miter_outer = 'MITER_ARC'
    smooth(o, None)
    return o


def subsurf(o, lv=2, render=None):
    m = o.modifiers.new('Subdivision', 'SUBSURF')
    m.levels = lv
    m.render_levels = render if render is not None else lv
    smooth(o, None)
    return o


def solidify(o, t=0.01, off=0):
    m = o.modifiers.new('Solidify', 'SOLIDIFY')
    m.thickness = t
    m.offset = off
    return o


def box(name, size, loc=(0, 0, 0), mat=None, bev=0.006, seg=2, rot=(0, 0, 0), parent=None):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= size[0]
        v.co.y *= size[1]
        v.co.z *= size[2]
    o = _new(name, _from_bm(bm, name), loc, rot, parent, mat)
    if bev:
        bevel(o, bev, seg)
    else:
        flat(o)
    return o


def cyl(name, r, h, loc=(0, 0, 0), mat=None, verts=32, r2=None, bev=0.004, seg=2, rot=(0, 0, 0), parent=None, caps=True):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=caps, cap_tris=False, segments=verts, radius1=r,
                          radius2=r if r2 is None else r2, depth=h)
    bmesh.ops.translate(bm, verts=bm.verts, vec=(0, 0, h / 2))
    o = _new(name, _from_bm(bm, name), loc, rot, parent, mat)
    smooth(o, 40)
    if bev:
        bevel(o, bev, seg, angle=50)
    return o


def sphere(name, r, loc=(0, 0, 0), mat=None, seg=24, rings=12, scale=(1, 1, 1), rot=(0, 0, 0), parent=None):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=r)
    o = _new(name, _from_bm(bm, name), loc, rot, parent, mat, scale)
    smooth(o, None)
    return o


def lathe(name, prof, loc=(0, 0, 0), mat=None, segs=32, rot=(0, 0, 0), parent=None, closed=False, angle=None, sharp=40, scale=(1, 1, 1)):
    bm = bmesh.new()
    vs = [bm.verts.new((p[0], 0, p[1])) for p in prof]
    es = [bm.edges.new((vs[i], vs[i + 1])) for i in range(len(vs) - 1)]
    if closed:
        es.append(bm.edges.new((vs[-1], vs[0])))
    full = angle is None
    ang = math.tau if full else angle
    bmesh.ops.spin(bm, geom=vs + es, axis=(0, 0, 1), cent=(0, 0, 0), steps=segs, angle=ang, use_merge=False,
                   use_duplicate=False)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = _new(name, _from_bm(bm, name), loc, rot, parent, mat, scale)
    smooth(o, sharp)
    return o


def torus(name, R, r, loc=(0, 0, 0), mat=None, segs=48, rsegs=12, rot=(0, 0, 0), parent=None, scale=(1, 1, 1)):
    prof = [(R + r * math.cos(a), r * math.sin(a)) for a in [i * math.tau / rsegs for i in range(rsegs)]]
    return lathe(name, prof, loc, mat, segs, rot, parent, closed=True, sharp=None, scale=scale)


def curve_obj(name, pts, r=0.01, res=6, closed=False, bez=True, fill=True, profile=None):
    cu = bpy.data.curves.new(name, 'CURVE')
    cu.dimensions = '3D'
    cu.resolution_u = res
    cu.bevel_depth = r
    cu.bevel_resolution = 3
    cu.use_fill_caps = fill
    if profile is not None:
        cu.bevel_mode = 'OBJECT'
        cu.bevel_object = profile
    if bez:
        sp = cu.splines.new('BEZIER')
        sp.bezier_points.add(len(pts) - 1)
        for bp, p in zip(sp.bezier_points, pts):
            bp.co = p
            bp.handle_left_type = 'AUTO'
            bp.handle_right_type = 'AUTO'
    else:
        sp = cu.splines.new('POLY')
        sp.points.add(len(pts) - 1)
        for pp, p in zip(sp.points, pts):
            pp.co = (p[0], p[1], p[2], 1)
    sp.use_cyclic_u = closed
    return cu


def to_mesh_obj(name, data, loc, rot, parent, mat, scale=(1, 1, 1)):
    tmp = bpy.data.objects.new('_tmp', data)
    bpy.context.scene.collection.objects.link(tmp)
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    me.name = name
    bpy.data.objects.remove(tmp)
    if isinstance(data, bpy.types.Curve):
        bpy.data.curves.remove(data)
    me.materials.clear()
    return _new(name, me, loc, rot, parent, mat, scale)


def tube(name, pts, r=0.01, loc=(0, 0, 0), mat=None, res=6, closed=False, bez=True, rot=(0, 0, 0), parent=None):
    cu = curve_obj(name, pts, r, res, closed, bez)
    o = to_mesh_obj(name, cu, loc, rot, parent, mat)
    smooth(o, None)
    return o


def font(key):
    if key not in _fonts:
        _fonts[key] = bpy.data.fonts.load(FONTS[key])
    return _fonts[key]


def text(name, body, size=0.2, depth=0.02, loc=(0, 0, 0), rot=(math.pi / 2, 0, 0), mat=None, fnt='serif', align='CENTER', bev=0.002, parent=None, spacing=1.0):
    cu = bpy.data.curves.new(name, 'FONT')
    cu.body = body
    cu.font = font(fnt)
    cu.size = size
    cu.extrude = depth / 2
    cu.bevel_depth = bev
    cu.bevel_resolution = 2
    cu.align_x = align
    cu.align_y = 'BOTTOM'
    cu.space_character = spacing
    cu.resolution_u = 4
    o = to_mesh_obj(name, cu, loc, rot, parent, mat)
    o.data.validate()
    smooth(o, 30)
    return o


def plane(name, w, h, loc=(0, 0, 0), mat=None, rot=(math.pi / 2, 0, 0), parent=None):
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new('UVMap')
    vs = [bm.verts.new(c) for c in [(-w / 2, -h / 2, 0), (w / 2, -h / 2, 0), (w / 2, h / 2, 0), (-w / 2, h / 2, 0)]]
    f = bm.faces.new(vs)
    for lp, c in zip(f.loops, [(0, 0), (1, 0), (1, 1), (0, 1)]):
        lp[uv].uv = c
    o = _new(name, _from_bm(bm, name), loc, rot, parent, mat)
    return o


def rbox(name, size, r, loc=(0, 0, 0), mat=None, seg=3, rot=(0, 0, 0), parent=None):
    return box(name, size, loc, mat, bev=r, seg=seg, rot=rot, parent=parent)


def arc_pts(R, a0, a1, n, z=0, cx=0, cy=0):
    return [(cx + R * math.cos(a0 + (a1 - a0) * i / (n - 1)), cy + R * math.sin(a0 + (a1 - a0) * i / (n - 1)), z) for i in range(n)]


def extrude_profile(name, pts2d, h, loc=(0, 0, 0), mat=None, rot=(0, 0, 0), parent=None, bev=0.004, seg=2):
    bm = bmesh.new()
    vs = [bm.verts.new((p[0], p[1], 0)) for p in pts2d]
    f = bm.faces.new(vs)
    bmesh.ops.recalc_face_normals(bm, faces=[f])
    if f.normal.z < 0:
        f.normal_flip()
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    nv = [e for e in r['geom'] if isinstance(e, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, verts=nv, vec=(0, 0, h))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = _new(name, _from_bm(bm, name), loc, rot, parent, mat)
    if bev:
        bevel(o, bev, seg, angle=50)
    else:
        smooth(o, 40)
    return o


def ring_shell(name, R_out, thick, z0, z1, a0, a1, segs=48, loc=(0, 0, 0), mat=None, rot=(0, 0, 0), parent=None, bev=0.004):
    pts = []
    for i in range(segs + 1):
        a = a0 + (a1 - a0) * i / segs
        pts.append((R_out * math.cos(a), R_out * math.sin(a)))
    for i in range(segs, -1, -1):
        a = a0 + (a1 - a0) * i / segs
        pts.append(((R_out - thick) * math.cos(a), (R_out - thick) * math.sin(a)))
    o = extrude_profile(name, pts, z1 - z0, (loc[0], loc[1], loc[2] + z0), mat, rot, parent, bev=bev)
    smooth(o, 50)
    return o


def merge_parts(name, objs):
    bm = bmesh.new()
    for o in objs:
        dg = bpy.context.evaluated_depsgraph_get()
        me = o.evaluated_get(dg).to_mesh()
        tmp = bmesh.new()
        tmp.from_mesh(me)
        bmesh.ops.transform(tmp, matrix=o.matrix_local, verts=tmp.verts)
        me2 = bpy.data.meshes.new('t')
        tmp.to_mesh(me2)
        bm.from_mesh(me2)
        bpy.data.meshes.remove(me2)
        tmp.free()
    return bm


def instance(name, src_col, loc=(0, 0, 0), rot=(0, 0, 0), scale=1.0, col=None):
    e = bpy.data.objects.new(name, None)
    e.instance_type = 'COLLECTION'
    e.instance_collection = src_col
    e.location = loc
    e.rotation_euler = rot
    e.scale = (scale, scale, scale)
    (col or CTX['col']).objects.link(e)
    return e


LEAF_CACHE = {}


def leaf_geom(kind='leaf', L=0.1, W=0.04):
    pts = []
    if kind == 'leaf':
        n = 6
        for i in range(n + 1):
            t = i / n
            w = W * math.sin(math.pi * t) ** 0.8 * (1 - 0.3 * t)
            pts.append((t * L, w, t))
        return pts
    return pts


def scatter(name, placements, kind='leaf', L=0.1, W=0.04, fold=0.3, mat=None, loc=(0, 0, 0), parent=None, color_jit=0.15, seed=0, petals=0, rot=(0, 0, 0)):
    rnd = random.Random(seed)
    bm = bmesh.new()
    col = bm.loops.layers.color.new('Col')
    n = 5
    for P in placements:
        pos, dirv, up, s = P[0], Vector(P[1]).normalized(), Vector(P[2]).normalized(), P[3]
        side = dirv.cross(up).normalized()
        nrm = side.cross(dirv).normalized()
        cj = 1 - color_jit + rnd.random() * color_jit * 2
        tint = (cj * (0.95 + 0.1 * rnd.random()), cj, cj * (0.9 + 0.1 * rnd.random()), 1)
        count = petals if petals else 1
        for k in range(count):
            if petals:
                a = k * math.tau / petals + rnd.random() * 0.3
                d = (dirv * math.cos(a) + side * math.sin(a)).normalized()
                sd = d.cross(nrm).normalized()
                nn = nrm
            else:
                d, sd, nn = dirv, side, nrm
            Ls, Ws = L * s, W * s
            spine = []
            for i in range(n + 1):
                t = i / n
                droop = -0.25 * Ls * t * t
                spine.append(Vector(pos) + d * (t * Ls) + nn * droop)
            vl, vm, vr = [], [], []
            for i, c in enumerate(spine):
                t = i / n
                w = Ws * (math.sin(math.pi * min(t * 1.08, 1.0)) ** 0.7)
                vm.append(bm.verts.new(c))
                vl.append(bm.verts.new(c + sd * w + nn * (w * fold)))
                vr.append(bm.verts.new(c - sd * w + nn * (w * fold)))
            for i in range(n):
                for quad in ((vl[i], vm[i], vm[i + 1], vl[i + 1]), (vm[i], vr[i], vr[i + 1], vm[i + 1])):
                    try:
                        f = bm.faces.new(quad)
                        for lp in f.loops:
                            lp[col] = tint
                    except ValueError:
                        pass
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    o = _new(name, _from_bm(bm, name), loc, rot, parent, mat)
    smooth(o, None)
    o.data.attributes.active_color_name = 'Col'
    return o


def _mat(name):
    m = bpy.data.materials.new(name)
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    b = nt.nodes.get('Principled BSDF')
    if b is None:
        for n in list(nt.nodes):
            nt.nodes.remove(n)
        out = nt.nodes.new('ShaderNodeOutputMaterial')
        b = nt.nodes.new('ShaderNodeBsdfPrincipled')
        nt.links.new(b.outputs[0], out.inputs[0])
    return m, nt, b


def _cached(name, fn):
    if name in _mats:
        return _mats[name]
    m = fn()
    _mats[name] = m
    return m


def rgb(h):
    if isinstance(h, str):
        h = h.lstrip('#')
        c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    else:
        c = list(h)
    return tuple([x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c[:3]]) + (1,)


def plain(name, color, rough=0.5, metal=0.0, coat=0.0, sheen=0.0, emit=None, estr=0.0):
    def f():
        m, nt, b = _mat(name)
        b.inputs['Base Color'].default_value = rgb(color)
        b.inputs['Roughness'].default_value = rough
        b.inputs['Metallic'].default_value = metal
        b.inputs['Coat Weight'].default_value = coat
        b.inputs['Sheen Weight'].default_value = sheen
        if emit is not None:
            b.inputs['Emission Color'].default_value = rgb(emit)
            b.inputs['Emission Strength'].default_value = estr
        m.diffuse_color = rgb(color)
        m['kind'] = 'emit' if emit is not None else 'plain'
        return m
    return _cached(name, f)


def emit(name, color, strength=8.0):
    return plain(name, color, 0.4, emit=color, estr=strength)


def glass(name, tint='#ffffff', rough=0.02, ior=1.45):
    def f():
        m, nt, b = _mat(name)
        b.inputs['Base Color'].default_value = rgb(tint)
        b.inputs['Roughness'].default_value = rough
        b.inputs['Transmission Weight'].default_value = 1.0
        b.inputs['IOR'].default_value = ior
        m.diffuse_color = rgb(tint)[:3] + (0.3,)
        m['kind'] = 'glass'
        return m
    return _cached(name, f)


def _coord(nt, rand=True, scale=(1, 1, 1), rot=(0, 0, 0)):
    tc = nt.nodes.new('ShaderNodeTexCoord')
    mp = nt.nodes.new('ShaderNodeMapping')
    mp.inputs['Scale'].default_value = scale
    mp.inputs['Rotation'].default_value = rot
    if rand:
        oi = nt.nodes.new('ShaderNodeObjectInfo')
        vm = nt.nodes.new('ShaderNodeVectorMath')
        vm.operation = 'SCALE'
        nt.links.new(oi.outputs['Random'], vm.inputs['Scale'])
        vm.inputs[0].default_value = (13.7, 7.3, 5.1)
        add = nt.nodes.new('ShaderNodeVectorMath')
        add.operation = 'ADD'
        nt.links.new(tc.outputs['Object'], add.inputs[0])
        nt.links.new(vm.outputs[0], add.inputs[1])
        nt.links.new(add.outputs[0], mp.inputs['Vector'])
    else:
        nt.links.new(tc.outputs['Object'], mp.inputs['Vector'])
    return mp.outputs['Vector']


def _ramp(nt, fac, stops):
    cr = nt.nodes.new('ShaderNodeValToRGB')
    el = cr.color_ramp.elements
    el[0].position, el[0].color = stops[0][0], rgb(stops[0][1])
    el[1].position, el[1].color = stops[-1][0], rgb(stops[-1][1])
    for p, c in stops[1:-1]:
        e = el.new(p)
        e.color = rgb(c)
    nt.links.new(fac, cr.inputs['Fac'])
    return cr.outputs['Color']


def _bump(nt, b, h, strength=0.1, dist=0.01):
    bu = nt.nodes.new('ShaderNodeBump')
    bu.inputs['Strength'].default_value = strength
    bu.inputs['Distance'].default_value = dist
    nt.links.new(h, bu.inputs['Height'])
    nt.links.new(bu.outputs['Normal'], b.inputs['Normal'])
    return bu


def _rand_tint(nt, color, amt=0.12):
    oi = nt.nodes.new('ShaderNodeObjectInfo')
    hsv = nt.nodes.new('ShaderNodeHueSaturation')
    mr = nt.nodes.new('ShaderNodeMapRange')
    mr.inputs['To Min'].default_value = 1 - amt
    mr.inputs['To Max'].default_value = 1 + amt
    nt.links.new(oi.outputs['Random'], mr.inputs['Value'])
    nt.links.new(mr.outputs['Result'], hsv.inputs['Value'])
    nt.links.new(color, hsv.inputs['Color'])
    return hsv.outputs['Color']


def wood(name, light, dark, axis='X', grain=6.0, rough=0.55, rand=0.12, stretch=0.15, coat=0.0, knots=True):
    def f():
        m, nt, b = _mat(name)
        sc = [1, 1, 1]
        sc['XYZ'.index(axis)] = stretch
        v = _coord(nt, True, sc)
        nz = nt.nodes.new('ShaderNodeTexNoise')
        nz.inputs['Scale'].default_value = 3.0
        nz.inputs['Detail'].default_value = 4.0
        nt.links.new(v, nz.inputs['Vector'])
        wv = nt.nodes.new('ShaderNodeTexWave')
        wv.wave_type = 'RINGS'
        wv.rings_direction = axis
        wv.inputs['Scale'].default_value = grain
        wv.inputs['Distortion'].default_value = 6.0
        wv.inputs['Detail'].default_value = 3.0
        wv.inputs['Detail Scale'].default_value = 1.5
        nt.links.new(v, wv.inputs['Vector'])
        mx = nt.nodes.new('ShaderNodeMix')
        mx.data_type = 'FLOAT'
        mx.inputs['Factor'].default_value = 0.35
        nt.links.new(wv.outputs['Fac'], mx.inputs['A'])
        nt.links.new(nz.outputs['Fac'], mx.inputs['B'])
        col = _ramp(nt, mx.outputs['Result'], [(0.2, dark), (0.55, light), (0.85, light)])
        col = _rand_tint(nt, col, rand)
        nt.links.new(col, b.inputs['Base Color'])
        b.inputs['Roughness'].default_value = rough
        b.inputs['Coat Weight'].default_value = coat
        _bump(nt, b, wv.outputs['Fac'], 0.06, 0.004)
        m.diffuse_color = rgb(light)
        m['kind'] = 'proc'
        return m
    return _cached(name, f)


def noisy(name, c1, c2, scale=8.0, rough=0.6, metal=0.0, bump=0.05, detail=6.0, rand=0.0, sheen=0.0, coat=0.0, rough2=None):
    def f():
        m, nt, b = _mat(name)
        v = _coord(nt, rand > 0)
        nz = nt.nodes.new('ShaderNodeTexNoise')
        nz.inputs['Scale'].default_value = scale
        nz.inputs['Detail'].default_value = detail
        nz.inputs['Roughness'].default_value = 0.6
        nt.links.new(v, nz.inputs['Vector'])
        col = _ramp(nt, nz.outputs['Fac'], [(0.3, c2), (0.7, c1)])
        if rand:
            col = _rand_tint(nt, col, rand)
        nt.links.new(col, b.inputs['Base Color'])
        b.inputs['Roughness'].default_value = rough
        b.inputs['Metallic'].default_value = metal
        b.inputs['Sheen Weight'].default_value = sheen
        b.inputs['Coat Weight'].default_value = coat
        if bump:
            _bump(nt, b, nz.outputs['Fac'], bump, 0.003)
        m.diffuse_color = rgb(c1)
        m['kind'] = 'proc'
        return m
    return _cached(name, f)


def leather(name, color, dark=None, rough=0.42):
    def f():
        m, nt, b = _mat(name)
        v = _coord(nt, False)
        vo = nt.nodes.new('ShaderNodeTexVoronoi')
        vo.inputs['Scale'].default_value = 90
        nt.links.new(v, vo.inputs['Vector'])
        nz = nt.nodes.new('ShaderNodeTexNoise')
        nz.inputs['Scale'].default_value = 2.5
        nz.inputs['Detail'].default_value = 3
        nt.links.new(v, nz.inputs['Vector'])
        col = _ramp(nt, nz.outputs['Fac'], [(0.3, dark or color), (0.7, color)])
        nt.links.new(col, b.inputs['Base Color'])
        b.inputs['Roughness'].default_value = rough
        b.inputs['Coat Weight'].default_value = 0.15
        _bump(nt, b, vo.outputs['Distance'], 0.08, 0.002)
        m.diffuse_color = rgb(color)
        m['kind'] = 'proc'
        return m
    return _cached(name, f)


def marble(name, base='#efedea', vein='#9a9894', rough=0.18):
    def f():
        m, nt, b = _mat(name)
        v = _coord(nt, True, (1, 1, 1))
        wv = nt.nodes.new('ShaderNodeTexWave')
        wv.bands_direction = 'DIAGONAL'
        wv.inputs['Scale'].default_value = 1.4
        wv.inputs['Distortion'].default_value = 14
        wv.inputs['Detail'].default_value = 8
        wv.inputs['Detail Roughness'].default_value = 0.6
        nt.links.new(v, wv.inputs['Vector'])
        col = _ramp(nt, wv.outputs['Fac'], [(0.0, vein), (0.12, base), (1.0, base)])
        nt.links.new(col, b.inputs['Base Color'])
        b.inputs['Roughness'].default_value = rough
        b.inputs['Coat Weight'].default_value = 0.3
        m.diffuse_color = rgb(base)
        m['kind'] = 'proc'
        return m
    return _cached(name, f)


def image_mat(name, path, rough=0.6, emit_str=0.0, box_proj=False, scale=(1, 1, 1), metal=0.0, alpha=False, interp='Linear'):
    def f():
        m, nt, b = _mat(name)
        img = bpy.data.images.load(path, check_existing=True)
        tx = nt.nodes.new('ShaderNodeTexImage')
        tx.image = img
        tx.interpolation = interp
        if box_proj:
            tx.projection = 'BOX'
            tx.projection_blend = 0.15
            tc = nt.nodes.new('ShaderNodeTexCoord')
            mp = nt.nodes.new('ShaderNodeMapping')
            mp.inputs['Scale'].default_value = scale
            nt.links.new(tc.outputs['Object'], mp.inputs['Vector'])
            nt.links.new(mp.outputs['Vector'], tx.inputs['Vector'])
        nt.links.new(tx.outputs['Color'], b.inputs['Base Color'])
        b.inputs['Roughness'].default_value = rough
        b.inputs['Metallic'].default_value = metal
        if emit_str:
            nt.links.new(tx.outputs['Color'], b.inputs['Emission Color'])
            b.inputs['Emission Strength'].default_value = emit_str
        if alpha:
            nt.links.new(tx.outputs['Alpha'], b.inputs['Alpha'])
        m['kind'] = 'box' if box_proj else 'image'
        return m
    return _cached(name, f)


def leafmat(name, c1, c2, rough=0.45, sss=0.15):
    def f():
        m, nt, b = _mat(name)
        ca = nt.nodes.new('ShaderNodeVertexColor')
        ca.layer_name = 'Col'
        tc = nt.nodes.new('ShaderNodeTexCoord')
        nz = nt.nodes.new('ShaderNodeTexNoise')
        nz.inputs['Scale'].default_value = 6
        nt.links.new(tc.outputs['Object'], nz.inputs['Vector'])
        col = _ramp(nt, nz.outputs['Fac'], [(0.3, c2), (0.7, c1)])
        mul = nt.nodes.new('ShaderNodeMix')
        mul.data_type = 'RGBA'
        mul.blend_type = 'MULTIPLY'
        mul.inputs['Factor'].default_value = 1.0
        nt.links.new(col, mul.inputs['A'])
        nt.links.new(ca.outputs['Color'], mul.inputs['B'])
        nt.links.new(mul.outputs['Result'], b.inputs['Base Color'])
        b.inputs['Roughness'].default_value = rough
        b.inputs['Subsurface Weight'].default_value = sss
        b.inputs['Coat Weight'].default_value = 0.1
        m.diffuse_color = rgb(c1)
        m['kind'] = 'proc'
        return m
    return _cached(name, f)


def brick(name, c1='#9c4a32', c2='#7a3424', mortar='#b7aca0', scale=4.0):
    def f():
        m, nt, b = _mat(name)
        v = _coord(nt, False, (1, 1, 1), (math.pi / 2, 0, 0))
        br = nt.nodes.new('ShaderNodeTexBrick')
        br.inputs['Scale'].default_value = scale
        br.inputs['Mortar Size'].default_value = 0.012
        br.inputs['Brick Width'].default_value = 0.5
        br.inputs['Row Height'].default_value = 0.17
        br.inputs['Color1'].default_value = rgb(c1)
        br.inputs['Color2'].default_value = rgb(c2)
        br.inputs['Mortar'].default_value = rgb(mortar)
        br.inputs['Bias'].default_value = 0.0
        br.offset = 0.5
        nt.links.new(v, br.inputs['Vector'])
        nz = nt.nodes.new('ShaderNodeTexNoise')
        nz.inputs['Scale'].default_value = 40
        nz.inputs['Detail'].default_value = 6
        nt.links.new(v, nz.inputs['Vector'])
        mix = nt.nodes.new('ShaderNodeMix')
        mix.data_type = 'RGBA'
        mix.blend_type = 'OVERLAY'
        mix.inputs['Factor'].default_value = 0.35
        nt.links.new(br.outputs['Color'], mix.inputs['A'])
        nt.links.new(nz.outputs['Color'], mix.inputs['B'])
        nt.links.new(mix.outputs['Result'], b.inputs['Base Color'])
        b.inputs['Roughness'].default_value = 0.85
        inv = nt.nodes.new('ShaderNodeMath')
        inv.operation = 'SUBTRACT'
        inv.inputs[0].default_value = 1.0
        nt.links.new(br.outputs['Fac'], inv.inputs[1])
        ad = nt.nodes.new('ShaderNodeMath')
        ad.operation = 'ADD'
        nt.links.new(inv.outputs[0], ad.inputs[0])
        sc = nt.nodes.new('ShaderNodeMath')
        sc.operation = 'MULTIPLY'
        sc.inputs[1].default_value = 0.2
        nt.links.new(nz.outputs['Fac'], sc.inputs[0])
        nt.links.new(sc.outputs[0], ad.inputs[1])
        _bump(nt, b, ad.outputs[0], 0.35, 0.01)
        m.diffuse_color = rgb(c1)
        m['kind'] = 'proc'
        return m
    return _cached(name, f)


def rattan(name, c1='#c9a46c', c2='#8a6538'):
    def f():
        m, nt, b = _mat(name)
        v = _coord(nt, False)
        w1 = nt.nodes.new('ShaderNodeTexWave')
        w1.bands_direction = 'X'
        w1.wave_profile = 'SAW'
        w1.inputs['Scale'].default_value = 60
        w2 = nt.nodes.new('ShaderNodeTexWave')
        w2.bands_direction = 'Z'
        w2.wave_profile = 'SAW'
        w2.inputs['Scale'].default_value = 60
        nt.links.new(v, w1.inputs['Vector'])
        nt.links.new(v, w2.inputs['Vector'])
        mx = nt.nodes.new('ShaderNodeMath')
        mx.operation = 'MULTIPLY'
        nt.links.new(w1.outputs['Fac'], mx.inputs[0])
        nt.links.new(w2.outputs['Fac'], mx.inputs[1])
        col = _ramp(nt, mx.outputs[0], [(0.0, c2), (0.4, c1), (1.0, c1)])
        nt.links.new(col, b.inputs['Base Color'])
        b.inputs['Roughness'].default_value = 0.6
        _bump(nt, b, mx.outputs[0], 0.4, 0.004)
        m.diffuse_color = rgb(c1)
        m['kind'] = 'proc'
        return m
    return _cached(name, f)


def look_at(obj, target):
    d = Vector(target) - obj.location
    obj.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()


def camera(name, loc, target, lens=35, col=None, shift=(0, 0)):
    cd = bpy.data.cameras.new(name)
    cd.lens = lens
    cd.shift_x, cd.shift_y = shift
    cd.clip_start = 0.05
    cd.clip_end = 200
    o = bpy.data.objects.new(name, cd)
    (col or CTX['col']).objects.link(o)
    o.location = loc
    look_at(o, target)
    return o


def light(name, kind, loc, energy, color='#ffffff', size=1.0, target=None, col=None, spot=None, size_y=None):
    ld = bpy.data.lights.new(name, kind)
    ld.energy = energy
    ld.color = rgb(color)[:3]
    if kind == 'AREA':
        ld.size = size
        if size_y:
            ld.shape = 'RECTANGLE'
            ld.size_y = size_y
    elif kind in ('POINT', 'SPOT'):
        ld.shadow_soft_size = size
    elif kind == 'SUN':
        ld.angle = size
    if kind == 'SPOT' and spot:
        ld.spot_size = spot
    o = bpy.data.objects.new(name, ld)
    (col or CTX['col']).objects.link(o)
    o.location = loc
    if target is not None:
        look_at(o, target)
    return o


def world(color='#d9d4cc', strength=0.6):
    w = bpy.data.worlds.new('Mundo')
    bpy.context.scene.world = w
    try:
        w.use_nodes = True
    except Exception:
        pass
    bg = w.node_tree.nodes.get('Background')
    if bg is None:
        bg = w.node_tree.nodes.new('ShaderNodeBackground')
        out = w.node_tree.nodes.get('World Output') or w.node_tree.nodes.new('ShaderNodeOutputWorld')
        w.node_tree.links.new(bg.outputs[0], out.inputs[0])
    bg.inputs[0].default_value = rgb(color)
    bg.inputs[1].default_value = strength
    return w


def boards(name, specs, mats, loc=(0, 0, 0), parent=None, bev=0.004, seg=2, jit=0.12, seed=1, rot=(0, 0, 0)):
    rnd = random.Random(seed)
    bm = bmesh.new()
    col = bm.loops.layers.color.new('Col')
    for sp in specs:
        c, s = sp[0], sp[1]
        mi = sp[2] if len(sp) > 2 else 0
        r = sp[3] if len(sp) > 3 else (0, 0, 0)
        g = bmesh.ops.create_cube(bm, size=1.0)['verts']
        M = Matrix.Translation(c) @ Euler(r).to_matrix().to_4x4() @ Matrix.Diagonal((s[0], s[1], s[2], 1))
        bmesh.ops.transform(bm, matrix=M, verts=g)
        k = 1 - jit + rnd.random() * 2 * jit
        tint = (k * (0.97 + 0.06 * rnd.random()), k, k * (0.95 + 0.05 * rnd.random()), 1)
        fs = set(f for v in g for f in v.link_faces)
        for f in fs:
            f.material_index = mi
            for lp in f.loops:
                lp[col] = tint
    o = _new(name, _from_bm(bm, name), loc, rot, parent, mats)
    o.data.attributes.active_color_name = 'Col'
    if bev:
        bevel(o, bev, seg)
    return o


def sheet_x(name, pts_yz, x0, x1, loc=(0, 0, 0), mat=None, parent=None, nx=2, thick=0.0, rot=(0, 0, 0)):
    bm = bmesh.new()
    rows = []
    for i in range(nx):
        x = x0 + (x1 - x0) * i / (nx - 1)
        rows.append([bm.verts.new((x, p[0], p[1])) for p in pts_yz])
    for i in range(nx - 1):
        for j in range(len(pts_yz) - 1):
            bm.faces.new((rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1]))
    o = _new(name, _from_bm(bm, name), loc, rot, parent, mat)
    smooth(o, 50)
    if thick:
        solidify(o, thick)
    return o


def vcol_wood(name, light, dark, axis='X', grain=6.0, rough=0.55):
    def f():
        m = wood(name + '_base', light, dark, axis, grain, rough, rand=0.0).copy()
        m.name = name
        nt = m.node_tree
        b = nt.nodes['Principled BSDF']
        src = b.inputs['Base Color'].links[0].from_socket
        ca = nt.nodes.new('ShaderNodeVertexColor')
        ca.layer_name = 'Col'
        mul = nt.nodes.new('ShaderNodeMix')
        mul.data_type = 'RGBA'
        mul.blend_type = 'MULTIPLY'
        mul.inputs['Factor'].default_value = 1.0
        nt.links.new(src, mul.inputs['A'])
        nt.links.new(ca.outputs['Color'], mul.inputs['B'])
        nt.links.new(mul.outputs['Result'], b.inputs['Base Color'])
        m['kind'] = 'proc'
        return m
    return _cached(name, f)
