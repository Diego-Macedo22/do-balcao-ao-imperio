import bpy, bmesh, math, random
from mathutils import Vector, Matrix, Euler, noise
from lib import CTX, _new, _from_bm, smooth, rgb, _mat, _cached

P = math.pi


def lin(c):
    return rgb(c)[:3]


def mixc(a, b, t):
    t = max(0.0, min(1.0, t))
    return tuple(a[i] * (1 - t) + b[i] * t for i in range(3))


def fbm(p, s=1.0, o=4):
    return noise.fractal(Vector(p) * s, 1.0, 2.0, o)


def nz(p, s=1.0):
    return noise.noise(Vector(p) * s)


def vmat(name, rough=0.5, coat=0.0, sss=0.0, metal=0.0, spec=0.5):
    def f():
        m, nt, b = _mat(name)
        ca = nt.nodes.new('ShaderNodeVertexColor')
        ca.layer_name = 'Col'
        nt.links.new(ca.outputs['Color'], b.inputs['Base Color'])
        b.inputs['Roughness'].default_value = rough
        b.inputs['Coat Weight'].default_value = coat
        b.inputs['Subsurface Weight'].default_value = sss
        b.inputs['Metallic'].default_value = metal
        m['kind'] = 'proc'
        return m
    return _cached(name, f)


def paint(o, fn):
    me = o.data
    if 'Col' in me.color_attributes:
        me.color_attributes.remove(me.color_attributes['Col'])
    ca = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER')
    me.attributes.active_color_name = 'Col'
    vs = me.vertices
    for poly in me.polygons:
        for li in poly.loop_indices:
            v = vs[me.loops[li].vertex_index]
            c = fn(v.co, v.normal)
            ca.data[li].color = (c[0], c[1], c[2], 1.0)
    return o


def displace(bm, fn):
    bm.normal_update()
    for v in bm.verts:
        d = fn(v.co, v.normal)
        if d:
            v.co += v.normal * d


def finish(name, bm, mat, loc, rot, parent, sm=True, scale=(1, 1, 1)):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = _new(name, _from_bm(bm, name), loc, rot, parent, mat, scale)
    if sm:
        smooth(o, None)
    return o


def polar(name, outline, top, bot, nr=14, na=64, mat=None, loc=(0, 0, 0), rot=(0, 0, 0), parent=None, disp=None, dens=1.6, side=0):
    bm = bmesh.new()
    ts = [1 - (1 - i / nr) ** dens for i in range(1, nr + 1)]
    angs = [i * math.tau / na for i in range(na)]
    ol = [outline(a) for a in angs]

    def ring(t, zf):
        return [bm.verts.new((x * t, y * t, zf(t, a, x * t, y * t))) for a, (x, y) in zip(angs, ol)]

    ct = bm.verts.new((0, 0, top(0, 0, 0, 0)))
    cb = bm.verts.new((0, 0, bot(0, 0, 0, 0)))
    tr = [ring(t, top) for t in ts]
    br = [ring(t, bot) for t in ts]
    sides = []
    for k in range(1, side + 1):
        s = k / (side + 1)
        sides.append([bm.verts.new(tr[-1][j].co * (1 - s) + br[-1][j].co * s) for j in range(na)])
    for j in range(na):
        j2 = (j + 1) % na
        bm.faces.new((ct, tr[0][j], tr[0][j2]))
        bm.faces.new((cb, br[0][j2], br[0][j]))
        for i in range(nr - 1):
            bm.faces.new((tr[i][j], tr[i + 1][j], tr[i + 1][j2], tr[i][j2]))
            bm.faces.new((br[i][j2], br[i + 1][j2], br[i + 1][j], br[i][j]))
        chain = [tr[-1]] + sides + [br[-1]]
        for i in range(len(chain) - 1):
            a, b = chain[i], chain[i + 1]
            if (a[j].co - b[j].co).length < 1e-7 and (a[j2].co - b[j2].co).length < 1e-7:
                continue
            bm.faces.new((a[j], b[j], b[j2], a[j2]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    if disp:
        displace(bm, disp)
    return finish(name, bm, mat, loc, rot, parent)


def superellipse(rx, ry, n=4.0, jit=None):
    def f(a):
        c, s = math.cos(a), math.sin(a)
        r = (abs(c) ** n + abs(s) ** n) ** (-1.0 / n)
        k = 1.0 + (jit(a) if jit else 0.0)
        return (rx * r * c * k, ry * r * s * k)
    return f


def circle(r, jit=None):
    return lambda a: (r * math.cos(a) * (1 + (jit(a) if jit else 0)), r * math.sin(a) * (1 + (jit(a) if jit else 0)))


def dome(h, p=2.0, q=2.0, z0=0.0):
    return lambda t, a, x, y: z0 + h * max(0.0, 1 - t ** p) ** (1 / q)


def flat_z(z):
    return lambda t, a, x, y: z


def grid_surface(name, w, d, nx, ny, zfn, mat=None, loc=(0, 0, 0), rot=(0, 0, 0), parent=None, thick=0.0, mask=None):
    bm = bmesh.new()
    vs = {}
    for i in range(nx + 1):
        for j in range(ny + 1):
            x = -w / 2 + w * i / nx
            y = -d / 2 + d * j / ny
            vs[i, j] = bm.verts.new((x, y, zfn(x, y)))
    for i in range(nx):
        for j in range(ny):
            if mask and not mask(-w / 2 + w * (i + 0.5) / nx, -d / 2 + d * (j + 0.5) / ny):
                continue
            bm.faces.new((vs[i, j], vs[i + 1, j], vs[i + 1, j + 1], vs[i, j + 1]))
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context='VERTS')
    if thick:
        r = bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=thick)
    return finish(name, bm, mat, loc, rot, parent)


def pieces(name, specs, mat=None, loc=(0, 0, 0), rot=(0, 0, 0), parent=None, sm=True):
    bm = bmesh.new()
    cl = bm.loops.layers.float_color.new('Col')
    for sp in specs:
        kind, size, pos, r = sp[0], sp[1], sp[2], sp[3]
        color = sp[4] if len(sp) > 4 else (0.8, 0.8, 0.8)
        sub = sp[5] if len(sp) > 5 else 1
        before = set(bm.faces)
        if kind == 'ico':
            g = bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)['verts']
        elif kind == 'uv':
            g = bmesh.ops.create_uvsphere(bm, u_segments=8 * sub, v_segments=4 * sub + 1, radius=1.0)['verts']
        elif kind == 'cyl':
            g = bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=6 * sub + 2, radius1=1.0, radius2=1.0, depth=1.0)['verts']
        else:
            g = bmesh.ops.create_cube(bm, size=2.0)['verts']
            if sub > 1:
                es = list({e for v in g for e in v.link_edges})
                bmesh.ops.subdivide_edges(bm, edges=es, cuts=sub - 1, use_grid_fill=True)
                g = list({v for f in set(bm.faces) - before for v in f.verts})
            if kind == 'rbox':
                rr = sp[6] if len(sp) > 6 else 0.4
                for v in g:
                    c = v.co
                    inner = Vector([max(-(1 - rr), min(1 - rr, c[i])) for i in range(3)])
                    d = c - inner
                    if d.length > 1e-9:
                        v.co = inner + d.normalized() * rr
        M = Matrix.Translation(pos) @ Euler(r).to_matrix().to_4x4() @ Matrix.Diagonal((size[0], size[1], size[2], 1))
        bmesh.ops.transform(bm, matrix=M, verts=g)
        cc = color if len(color) == 4 else tuple(color) + (1.0,)
        for f in set(bm.faces) - before:
            for lp in f.loops:
                lp[cl] = cc
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = _new(name, _from_bm(bm, name), loc, rot, parent, mat)
    if sm:
        smooth(o, None)
    o.data.attributes.active_color_name = 'Col'
    return o


def bm_obj(name, build, mat=None, loc=(0, 0, 0), rot=(0, 0, 0), parent=None, disp=None, sm=True, scale=(1, 1, 1)):
    bm = bmesh.new()
    build(bm)
    if disp:
        displace(bm, disp)
    return finish(name, bm, mat, loc, rot, parent, sm, scale)


def sweep(name, path, prof, mat=None, loc=(0, 0, 0), rot=(0, 0, 0), parent=None, closed_path=False, caps=True, disp=None, up=(0, 0, 1)):
    bm = bmesh.new()
    rings = []
    n = len(path)
    for i in range(n):
        p = Vector(path[i][0])
        if closed_path:
            tng = (Vector(path[(i + 1) % n][0]) - Vector(path[i - 1][0])).normalized()
        else:
            tng = (Vector(path[min(i + 1, n - 1)][0]) - Vector(path[max(i - 1, 0)][0])).normalized()
        u = Vector(up)
        side = tng.cross(u)
        if side.length < 1e-6:
            side = tng.cross(Vector((1, 0, 0)))
        side.normalize()
        nrm = side.cross(tng).normalized()
        s = path[i][1]
        pr = prof(i / (n - 1 if not closed_path else n)) if callable(prof) else prof
        rings.append([bm.verts.new(p + side * (q[0] * s[0]) + nrm * (q[1] * s[1])) for q in pr])
    m = len(rings[0])
    last = n if closed_path else n - 1
    for i in range(last):
        a, b = rings[i], rings[(i + 1) % n]
        for j in range(m):
            j2 = (j + 1) % m
            bm.faces.new((a[j], b[j], b[j2], a[j2]))
    if caps and not closed_path:
        bm.faces.new(rings[0][::-1])
        bm.faces.new(rings[-1])
    if disp:
        displace(bm, disp)
    return finish(name, bm, mat, loc, rot, parent)


def circ_prof(n=8, rx=1.0, ry=1.0):
    return [(rx * math.cos(i * math.tau / n), ry * math.sin(i * math.tau / n)) for i in range(n)]
