import bpy, bmesh, math, random
from mathutils import Vector, Matrix, Euler
import lib
from lib import CTX, box, cyl, group, extrude_profile, lathe, rgb, _mat, _cached, plain, noisy, wood, boards, smooth

PI = math.pi


def alto(o):
    o['so_alto'] = True
    for c in o.children:
        alto(c)
    return o


def B(nome, size, loc, mat, rot=(0, 0, 0), g=None, det=False, bev=0.0):
    o = box(nome, size, loc, mat, bev=bev, seg=1, rot=rot, parent=g)
    if det:
        alto(o)
    return o


def C(nome, r, h, loc, mat, verts=12, r2=None, rot=(0, 0, 0), g=None, det=False, caps=True):
    o = cyl(nome, r, h, loc, mat, verts=verts, r2=r2, bev=0, rot=rot, parent=g, caps=caps)
    if det:
        alto(o)
    return o


def P(nome, pts, t, loc, mat, rot=(PI / 2, 0, 0), g=None, det=False):
    o = extrude_profile(nome, pts, t, loc, mat, rot, g, bev=0)
    if det:
        alto(o)
    return o


def tinta(nome, cor, rough=0.6, metal=0.0):
    def f():
        m, nt, b = _mat(nome)
        at = nt.nodes.new('ShaderNodeVertexColor')
        at.layer_name = 'Col'
        mu = nt.nodes.new('ShaderNodeVectorMath')
        mu.operation = 'MULTIPLY'
        mu.inputs[0].default_value = rgb(cor)[:3]
        nt.links.new(at.outputs['Color'], mu.inputs[1])
        nt.links.new(mu.outputs[0], b.inputs['Base Color'])
        b.inputs['Roughness'].default_value = rough
        b.inputs['Metallic'].default_value = metal
        m.diffuse_color = rgb(cor)
        m['kind'] = 'proc'
        return m
    return _cached(nome, f)


def T(nome, specs, mats, g=None, jit=0.1, seed=1, bev=0.0):
    if not specs:
        return None
    if not isinstance(mats, (list, tuple)):
        mats = [mats]
    o = boards(nome, specs, mats, parent=g, bev=bev, seg=1, jit=jit, seed=seed)
    return alto(o)


def face(nome, loc, rz, g=None):
    return group(nome, loc, (0, 0, rz), parent=g)


def FRENTE(x, y, z=0):
    return ((x, y, z), 0.0)


def lados(W, D):
    return {'frente': ((0, -D / 2, 0), 0.0), 'direita': ((W / 2, 0, 0), PI / 2),
            'tras': ((0, D / 2, 0), PI), 'esquerda': ((-W / 2, 0, 0), -PI / 2)}


def janela(g, nome, x, z0, w, h, mmol, mvid, mcx=None, nx=2, ny=2, prof=0.05, mol=0.1, peit=None, corpo=True, mfolha=None, barra=0.035, fd=0.045):
    if corpo:
        B(nome + '_c', (w + 2 * mol, prof, h + 2 * mol), (x, -prof / 2, z0 + h / 2), mmol, g=g)
    d = prof + fd
    for (cx, cz, sx, sz) in ((x, z0 + h + mol / 2, w + 2 * mol, mol), (x, z0 - mol / 2, w + 2 * mol, mol),
                             (x - w / 2 - mol / 2, z0 + h / 2, mol, h), (x + w / 2 + mol / 2, z0 + h / 2, mol, h)):
        B(nome + '_m', (sx, d, sz), (cx, -d / 2, cz), mmol, g=g, det=True, bev=0.006)
    if mvid is not None:
        B(nome + '_v', (w, 0.01, h), (x, -prof - 0.006, z0 + h / 2), mvid, g=g, det=True)
    mf = mfolha or mmol
    yb = -prof - 0.02
    for i in range(1, nx):
        B(nome + '_bx', (barra, 0.03, h), (x - w / 2 + w * i / nx, yb, z0 + h / 2), mf, g=g, det=True, bev=0.004)
    for j in range(1, ny):
        B(nome + '_bz', (w, 0.03, barra), (x, yb, z0 + h * j / ny), mf, g=g, det=True, bev=0.004)
    if peit:
        B(nome + '_p', (w + 2 * mol + 0.12, 0.14, 0.06), (x, -0.07, z0 - mol - 0.03), peit, g=g, det=True, bev=0.008)


def porta(g, nome, x, z0, w, h, mmol, mporta, prof=0.05, mol=0.1, tabuas=0, mvid=None, vid=None, corpo=True):
    if corpo:
        B(nome + '_c', (w + 2 * mol, prof, h + mol), (x, -prof / 2, z0 + (h + mol) / 2), mmol, g=g)
    d = prof + 0.045
    for (cx, cz, sx, sz) in ((x, z0 + h + mol / 2, w + 2 * mol, mol), (x - w / 2 - mol / 2, z0 + h / 2, mol, h),
                             (x + w / 2 + mol / 2, z0 + h / 2, mol, h)):
        B(nome + '_m', (sx, d, sz), (cx, -d / 2, cz), mmol, g=g, det=True, bev=0.006)
    if tabuas:
        sp = []
        lw = w / tabuas
        for i in range(tabuas):
            sp.append(((x - w / 2 + lw * (i + 0.5), -prof - 0.012, z0 + h / 2), (lw * 0.96, 0.024, h), 0))
        T(nome + '_t', sp, mporta, g=g, jit=0.08, seed=len(nome))
    else:
        B(nome + '_f', (w, 0.02, h), (x, -prof - 0.01, z0 + h / 2), mporta, g=g, det=True, bev=0.006)
        for (zz, hh) in ((z0 + h * 0.25, h * 0.3), (z0 + h * 0.62, h * 0.3)):
            B(nome + '_pn', (w * 0.7, 0.02, hh), (x, -prof - 0.02, zz), mporta, g=g, det=True, bev=0.012)
    if vid is not None:
        vx, vz, vw, vh = vid
        B(nome + '_vd', (vw, 0.02, vh), (x + vx, -prof - 0.03, z0 + vz), mvid, g=g, det=True)


def cobertura(nome, mv, comp, subida, esp, beiral, mat, loc, rz=0.0, g=None):
    gg = group(nome, loc, (0, 0, rz), parent=g)
    a = math.atan2(subida, mv)
    run = mv + beiral
    Ls = run / math.cos(a)
    for sg in (1, -1):
        mid = Vector((sg * run / 2, 0, subida - run / 2 * math.tan(a)))
        n = Vector((sg * math.sin(a), 0, math.cos(a)))
        c = mid - n * esp / 2
        B(nome + '_agua', (Ls, comp, esp), tuple(c), mat, rot=(0, sg * a, 0), g=gg)
    return gg, a, Ls


def agua(gg, nome, lado, a, subida):
    rot = (0, a, 0) if lado > 0 else (0, a, PI)
    return group(nome, (0, 0, subida), rot, parent=gg)


def oitao(nome, mv, subida, esp, a, y0, t, mat, gg, det=False, base=0.3):
    h = 0.5 * esp / math.cos(a)
    pts = [(-mv, -h - base), (mv, -h - base), (mv, -h), (0, subida - h), (-mv, -h)] if base > 0 else [(-mv, -h), (mv, -h), (0, subida - h)]
    return P(nome, pts, t, (0, y0 + t, 0), mat, g=gg, det=det)


def telhas_fileira(ga, nome, Ls, comp, mat, passo=0.22, larg=0.34, esp=0.014, seed=1, jit=0.12, inicio=0.0, fim=None):
    fim = Ls if fim is None else fim
    sp = [((Ls / 2, 0, 0.002), (Ls, comp, 0.004), 0)]
    rnd = random.Random(seed)
    i = 0
    x = inicio + passo / 2
    while x < fim + passo * 0.3:
        off = (i % 2) * larg / 2
        y = -comp / 2 - off
        while y < comp / 2:
            y0 = max(y, -comp / 2)
            y1 = min(y + larg * 0.97, comp / 2)
            if y1 - y0 > 0.04:
                sp.append(((x, (y0 + y1) / 2, esp / 2 + 0.003 + rnd.random() * 0.002), (passo * 1.35, y1 - y0 + 0.004, esp), 0, (0, -0.02, 0)))
            y += larg
        x += passo
        i += 1
    return T(nome, sp, mat, g=ga, jit=jit, seed=seed)


def capa_canal(ga, nome, Ls, comp, mat, r=0.085, passo_y=0.19, comp_t=0.46, seed=2, mfs=None, verts=8):
    rnd = random.Random(seed)
    objs = []
    bm = bmesh.new()
    col = bm.loops.layers.color.new('Col')
    y = -comp / 2 + passo_y / 2
    k = 0
    while y < comp / 2:
        x = 0.0
        while x < Ls:
            l = min(comp_t, Ls - x + 0.05)
            g = bmesh.ops.create_cone(bm, cap_ends=False, segments=verts, radius1=r, radius2=r * 0.85, depth=l)['verts']
            M = Matrix.Translation((x + l / 2, y, 0.01 + (0.025 if k % 2 else 0.0))) @ Euler((0, PI / 2, 0)).to_matrix().to_4x4()
            bmesh.ops.transform(bm, matrix=M, verts=g)
            kk = 0.82 + rnd.random() * 0.3
            t = (kk, kk * (0.93 + rnd.random() * 0.1), kk * (0.88 + rnd.random() * 0.12), 1)
            if rnd.random() < 0.12:
                t = (t[0] * 0.6, t[1] * 0.58, t[2] * 0.55, 1)
            for f in set(f for v in g for f in v.link_faces):
                for lp in f.loops:
                    lp[col] = t
            x += comp_t * 0.86
        y += passo_y
        k += 1
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    o = lib._new(nome, me, (0, 0, 0), (0, 0, 0), ga, [mat])
    o.data.attributes.active_color_name = 'Col'
    smooth(o, None)
    return alto(o)


def cumeeira(gg, nome, comp, subida, mat, r=0.13, verts=10, det=True):
    return C(nome, r, comp, (0, -comp / 2, subida + 0.02), mat, verts=verts, rot=(-PI / 2, 0, 0), g=gg, det=det)


def tabuado(g, nome, x0, x1, z0, z1, mat, passo=0.16, esp=0.02, seed=1, jit=0.07, larg_fn=None):
    sp = []
    z = z0
    while z < z1 - 0.01:
        h = min(passo, z1 - z)
        zc = z + h / 2
        a0, a1 = (x0, x1) if larg_fn is None else larg_fn(zc)
        if a1 - a0 > 0.05:
            sp.append((((a0 + a1) / 2, -esp / 2 - 0.004, zc), (a1 - a0, esp, h * 1.04), 0, (-0.05, 0, 0)))
        z += passo
    return T(nome, sp, mat, g=g, jit=jit, seed=seed)


def guarda_corpo(nome, p0, p1, z0, h, mat, passo=0.14, lb=0.045, lr=0.08, g=None, det=False, inferior=True):
    p0 = Vector(p0)
    p1 = Vector(p1)
    d = p1 - p0
    L = d.length
    ang = math.atan2(d.y, d.x)
    mid = (p0 + p1) / 2
    B(nome + '_sup', (L, lr, lr * 0.7), (mid.x, mid.y, z0 + h), mat, rot=(0, 0, ang), g=g, det=det)
    if inferior:
        B(nome + '_inf', (L, lr * 0.8, lr * 0.6), (mid.x, mid.y, z0 + 0.1), mat, rot=(0, 0, ang), g=g, det=det)
    n = max(1, int(L / passo))
    for i in range(1, n):
        p = p0 + d * (i / n)
        B(nome + '_b', (lb, lb, h - 0.12), (p.x, p.y, z0 + 0.06 + (h - 0.12) / 2), mat, rot=(0, 0, ang), g=g, det=det)


def mat_reboco(nome, c1, c2, escala=3.0, rough=0.85):
    return noisy(nome, c1, c2, scale=escala, rough=rough, bump=0.0, detail=8.0)


def base_telhado(ga, nome, Ls, comp, mat):
    return B(nome, (Ls - 0.02, comp - 0.04, 0.006), (Ls / 2, 0, 0.003), mat, g=ga, det=True)


def kawara(ga, nome, Ls, comp, mat, passo=0.27, r=0.07, seed=3):
    rnd = random.Random(seed)
    bm = bmesh.new()
    col = bm.loops.layers.color.new('Col')
    y = -comp / 2 + passo / 2
    while y < comp / 2:
        for (x0, l) in ((0.0, Ls * 0.5 + 0.02), (Ls * 0.5, Ls * 0.5)):
            g = bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=r, radius2=r, depth=l)['verts']
            M = Matrix.Translation((x0 + l / 2, y, 0.02)) @ Euler((0, PI / 2, 0)).to_matrix().to_4x4()
            bmesh.ops.transform(bm, matrix=M, verts=g)
            kk = 0.85 + rnd.random() * 0.25
            for f in set(f for v in g for f in v.link_faces):
                for lp in f.loops:
                    lp[col] = (kk, kk, kk * 1.02, 1)
        y += passo
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    o = lib._new(nome, me, (0, 0, 0), (0, 0, 0), ga, [mat])
    o.data.attributes.active_color_name = 'Col'
    smooth(o, None)
    return alto(o)


def frame_agua(nome, origem, rot_x):
    return group(nome, origem, (rot_x, 0, 0))
