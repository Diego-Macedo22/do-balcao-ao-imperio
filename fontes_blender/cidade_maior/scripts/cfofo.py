import bpy, bmesh, math, random
from mathutils import Vector
import lib
from lib import CTX, box, cyl, sphere, group, extrude_profile, lathe, noisy, wood, plain, begin_item
from cbase import alto, face, lados, PI, P

PAL = {
    'creme': '#FFF6E8', 'fundo': '#FFF3E2', 'texto': '#4A3428', 'destaque': '#E4572E',
    'sucesso': '#6FAE5E', 'alerta': '#D64541', 'creme2': '#F3E2C7',
}


def escurece(cor, f):
    h = cor.lstrip('#')
    return '#' + ''.join('%02x' % int(max(0, min(255, int(h[i:i + 2], 16) * f))) for i in (0, 2, 4))


def suave(nome, cor, var=0.07, escala=2.2, rough=0.8):
    return noisy(nome, cor, escurece(cor, 1 - var), scale=escala, rough=rough, bump=0.0, detail=3.0)


def madeira(nome, clara, escura, eixo='X', rough=0.7):
    return wood(nome, clara, escura, axis=eixo, grain=3.0, rough=rough, rand=0.06, stretch=0.2, knots=False)


def R(nome, size, loc, mat, r=0.1, seg=2, rot=(0, 0, 0), g=None, det=False):
    r = min(r, min(size) / 2 - 0.002)
    o = box(nome, size, loc, mat, bev=max(r, 0.002), seg=seg, rot=rot, parent=g)
    if det:
        alto(o)
    return o


def RC(nome, r, h, loc, mat, verts=16, r2=None, rot=(0, 0, 0), g=None, det=False, bev=0.05, seg=1, caps=True):
    o = cyl(nome, r, h, loc, mat, verts=verts, r2=r2, bev=min(bev, h / 2 - 0.002, r / 2), seg=seg, rot=rot, parent=g, caps=caps)
    for v in o.data.vertices:
        v.co.z -= h / 2
    if det:
        alto(o)
    return o


def ESF(nome, r, loc, mat, g=None, det=False, seg=8, aneis=5, esc=(1, 1, 1), rot=(0, 0, 0)):
    o = sphere(nome, r, loc, mat, seg=seg, rings=aneis, scale=esc, rot=rot, parent=g)
    if det:
        alto(o)
    return o


def PERFIL(nome, pts, t, loc, mat, g=None, det=False, bev=0.06, seg=1, rot=(PI / 2, 0, 0)):
    o = extrude_profile(nome, pts, t, loc, mat, rot, g, bev=bev, seg=seg)
    if det:
        alto(o)
    return o


def telhado(g, nome, meia, comp, subida, esp, beiral, mat, z, r=0.12, cume=None, rc=None, lado_beiral=0.0):
    a = math.atan2(subida, meia)
    Ls = (meia + beiral) / math.cos(a) + esp * math.tan(a) * 0.5
    topo = Vector((0, 0, z + subida + esp / math.cos(a) * 0.5))
    out = []
    for s in (1, -1):
        d = Vector((s * math.cos(a), 0, -math.sin(a)))
        n = Vector((s * math.sin(a), 0, math.cos(a)))
        c = topo + d * (Ls / 2) - n * (esp / 2)
        th = a if s > 0 else PI - a
        out.append(R(nome + ('_d' if s > 0 else '_e'), (Ls, comp + 2 * lado_beiral, esp), tuple(c), mat, r=r, rot=(0, th, 0), g=g))
    if cume is not None:
        out.append(RC(nome + '_cume', rc or esp * 0.75, comp + 2 * lado_beiral + 0.1, (0, 0, topo.z - esp * 0.15), cume, verts=12, rot=(PI / 2, 0, 0), g=g))
    return a, Ls, topo


def fileiras(g, nome, meia, comp, subida, esp, beiral, mat, z, passo=0.32, alt=0.05, seed=1, lado_beiral=0.0, jit=0.0):
    a = math.atan2(subida, meia)
    Ls = (meia + beiral) / math.cos(a) + esp * math.tan(a) * 0.5
    topo = Vector((0, 0, z + subida + esp / math.cos(a) * 0.5))
    rnd = random.Random(seed)
    n = max(2, int(Ls / passo))
    for s in (1, -1):
        d = Vector((s * math.cos(a), 0, -math.sin(a)))
        nn = Vector((s * math.sin(a), 0, math.cos(a)))
        th = a if s > 0 else PI - a
        for i in range(n):
            t = (i + 0.7) * Ls / n
            c = topo + d * t + nn * (alt * 0.3)
            R(nome, (passo * 0.55, comp + 2 * lado_beiral - 0.1, alt), tuple(c), mat, r=alt * 0.45, seg=2, rot=(0, th, 0), g=g, det=True)


def oitao(g, nome, meia, subida, yfrente, z, mat, t=0.3, fora=0.03, base=0.15, det=False, bev=0.04):
    pts = [(-meia, -base), (meia, -base), (meia, 0), (0, subida), (-meia, 0)]
    return PERFIL(nome, pts, t, (0, yfrente - fora + t, z), mat, g=g, det=det, bev=bev)


def oitao_tras(g, nome, meia, subida, ytras, z, mat, t=0.3, fora=0.03, base=0.15):
    pts = [(-meia, -base), (meia, -base), (meia, 0), (0, subida), (-meia, 0)]
    return PERFIL(nome, pts, t, (0, ytras + fora, z), mat, g=g, bev=0.04)


def ripas(g, nome, x0, x1, z0, z1, mat, passo=0.32, larg=0.07, prof=0.03, y=0.0, vertical=True):
    if vertical:
        n = int((x1 - x0) / passo)
        for i in range(1, n + 1):
            x = x0 + i * (x1 - x0) / (n + 1)
            R(nome, (larg, prof, z1 - z0), (x, y - prof / 2, (z0 + z1) / 2), mat, r=0.012, seg=1, g=g, det=True)
    else:
        n = int((z1 - z0) / passo)
        for i in range(1, n + 1):
            z = z0 + i * (z1 - z0) / (n + 1)
            R(nome, (x1 - x0, prof, larg), ((x0 + x1) / 2, y - prof / 2, z), mat, r=0.012, seg=1, g=g, det=True)


def janela(g, nome, x, z0, w, h, mold, vid, cruz=None, arco=False, peit=None, venez=None, prof=0.14, mol=0.14, nx=1, ny=1, r=0.06):
    hh = h + (w / 2 if arco else 0)
    R(nome + '_mol', (w + 2 * mol, prof, h + 2 * mol), (x, -prof / 2 + 0.02, z0 + h / 2), mold, r=r, seg=1, g=g)
    if arco:
        RC(nome + '_arco', w / 2 + mol, prof, (x, -prof / 2 + 0.035, z0 + h), mold, verts=12, rot=(PI / 2, 0, 0), g=g, bev=r * 0.6, seg=1)
        RC(nome + '_av', w / 2, 0.02, (x, -prof - 0.0, z0 + h), vid, verts=16, rot=(PI / 2, 0, 0), g=g, det=True, bev=0.004, seg=1)
    R(nome + '_v', (w, 0.02, h), (x, -prof + 0.01, z0 + h / 2), vid, r=0.02, seg=1, g=g, det=True)
    cz = cruz or mold
    for i in range(1, nx + 1):
        if nx > 1 and i < nx + 1:
            pass
    for i in range(1, nx):
        R(nome + '_mx', (0.07, 0.03, hh), (x - w / 2 + i * w / nx, -prof - 0.005, z0 + hh / 2), cz, r=0.015, seg=1, g=g, det=True)
    for j in range(1, ny):
        R(nome + '_my', (w, 0.03, 0.07), (x, -prof - 0.005, z0 + j * h / ny), cz, r=0.015, seg=1, g=g, det=True)
    if peit:
        R(nome + '_peit', (w + 2 * mol + 0.16, prof + 0.16, 0.13), (x, -prof / 2 - 0.06, z0 - mol - 0.04), peit, r=0.05, seg=1, g=g)
    if venez:
        for s in (-1, 1):
            vx = x + s * (w / 2 + mol + w * 0.27)
            R(nome + '_vz', (w * 0.5, 0.07, h + 0.06), (vx, -0.05, z0 + h / 2), venez, r=0.04, seg=1, g=g)
            for k in range(1, 7):
                R(nome + '_vzl', (w * 0.42, 0.02, 0.035), (vx, -0.09, z0 + k * h / 7), venez, r=0.01, seg=1, g=g, det=True)


def porta(g, nome, x, w, h, mold, mport, mmac, arco=True, prof=0.16, mol=0.14, tabuas=3, degrau=None, z0=0.0):
    R(nome + '_mol', (w + 2 * mol, prof, h + mol), (x, -prof / 2 + 0.02, z0 + (h + mol) / 2), mold, r=0.06, seg=2, g=g)
    hr = h - (w / 2 if arco else 0)
    if arco:
        RC(nome + '_arco', w / 2 + mol, prof, (x, -prof / 2 + 0.035, z0 + hr), mold, verts=12, rot=(PI / 2, 0, 0), g=g, bev=0.04)
        RC(nome + '_pa', w / 2, 0.05, (x, -prof + 0.005, z0 + hr), mport, verts=12, rot=(PI / 2, 0, 0), g=g, bev=0.015)
    R(nome + '_p', (w, 0.05, hr), (x, -prof - 0.01, z0 + hr / 2), mport, r=0.03, seg=2, g=g)
    for i in range(1, tabuas):
        R(nome + '_t', (0.03, 0.02, h - 0.2), (x - w / 2 + i * w / tabuas, -prof - 0.04, z0 + (h - 0.2) / 2 + 0.05), mmac, r=0.008, seg=1, g=g, det=True)
    ESF(nome + '_mac', 0.07, (x + w * 0.32, -prof - 0.08, z0 + h * 0.45), mmac, g=g, det=True, seg=8, aneis=5)
    if degrau:
        R(nome + '_deg', (w + 2 * mol + 0.5, 0.7, 0.22), (x, -0.35, z0 + 0.11), degrau, r=0.07, seg=2, g=g)


def floreira(g, nome, x, z, w, mcaixa, mfolha, cores, seed=1, prof=0.32):
    R(nome + '_cx', (w, prof, 0.28), (x, -prof / 2 - 0.02, z), mcaixa, r=0.07, seg=1, g=g)
    ESF(nome + '_fl', 1.0, (x, -prof / 2 - 0.02, z + 0.2), mfolha, g=g, seg=10, aneis=5, esc=(w * 0.5, prof * 0.62, 0.22))
    rnd = random.Random(seed)
    n = max(3, int(w / 0.18))
    for i in range(n):
        fx = x - w / 2 + 0.1 + (w - 0.2) * (i + rnd.random() * 0.6) / n
        fy = -prof / 2 - 0.02 - prof * 0.45 * rnd.random()
        ESF(nome + '_f', 0.06 + 0.02 * rnd.random(), (fx, fy, z + 0.3 + 0.06 * rnd.random()), cores[i % len(cores)], g=g, det=True, seg=6, aneis=4)


def arbusto(g, nome, loc, r, mfolha, cores=None, seed=1, esc=(1, 1, 0.8)):
    ESF(nome, r, loc, mfolha, g=g, seg=10, aneis=6, esc=esc)
    if cores:
        rnd = random.Random(seed)
        for i in range(int(6 + r * 10)):
            a = rnd.random() * 2 * PI
            e = 0.3 + rnd.random() * 0.9
            p = (loc[0] + math.cos(a) * r * esc[0] * 0.93 * math.cos(e), loc[1] + math.sin(a) * r * esc[1] * 0.93 * math.cos(e), loc[2] + r * esc[2] * 0.93 * math.sin(e))
            ESF(nome + '_f', r * 0.13, p, cores[i % len(cores)], g=g, det=True, seg=6, aneis=4)


def chamine(g, nome, x, y, z0, h, w, mat, topo, r=0.08):
    R(nome, (w, w, h), (x, y, z0 + h / 2), mat, r=r, g=g)
    R(nome + '_t', (w + 0.16, w + 0.16, 0.18), (x, y, z0 + h + 0.05), topo, r=0.07, seg=2, g=g)


def tijolinhos(g, nome, x, y, z0, h, w, mat, passo=0.22, seed=1, faces=(0, 1, 2, 3)):
    rnd = random.Random(seed)
    for k in range(int(h / passo)):
        for f in faces:
            ang = f * PI / 2
            for j in range(2):
                off = (j - 0.5) * w * 0.5 + (0.12 if k % 2 else 0)
                if abs(off) > w * 0.42:
                    continue
                dx, dy = -math.sin(ang), -math.cos(ang)
                px = x + dx * (w / 2 + 0.005) + math.cos(ang) * off
                py = y + dy * (w / 2 + 0.005) - math.sin(ang) * off
                R(nome, (w * 0.42 if f % 2 == 0 else 0.02, 0.02 if f % 2 == 0 else w * 0.42, passo * 0.75), (px, py, z0 + (k + 0.5) * passo), mat, r=0.01, seg=1, g=g, det=True)


def canais(g, nome, meia, comp, subida, esp, beiral, mat, z, passo=0.3, larg=0.13, alt=0.08, lado_beiral=0.0, pontas=None, rp=0.07):
    a = math.atan2(subida, meia)
    Ls = (meia + beiral) / math.cos(a) + esp * math.tan(a) * 0.5
    topo = Vector((0, 0, z + subida + esp / math.cos(a) * 0.5))
    L = comp + 2 * lado_beiral - 0.2
    n = max(2, int(L / passo))
    for s in (1, -1):
        d = Vector((s * math.cos(a), 0, -math.sin(a)))
        nn = Vector((s * math.sin(a), 0, math.cos(a)))
        th = a if s > 0 else PI - a
        c = topo + d * (Ls / 2) + nn * (alt * 0.2)
        fim = topo + d * Ls + nn * (alt * 0.2)
        for i in range(n + 1):
            y = -L / 2 + i * L / n
            R(nome, (Ls - 0.05, larg, alt), (c.x, y, c.z), mat, r=alt * 0.45, seg=1, rot=(0, th, 0), g=g, det=True)
            if pontas is not None:
                RC(nome + '_p', rp, 0.08, (fim.x, y, fim.z), pontas, verts=8, rot=(0, PI / 2 - a * s if s > 0 else -(PI / 2 - a), 0), g=g, det=True, bev=0.02)


def quatro_aguas(g, nome, wb, db, wt, dt, h, z, mat, r=0.12, seg=2, det=False):
    bm = bmesh.new()
    b = [bm.verts.new(p) for p in ((-wb / 2, -db / 2, 0), (wb / 2, -db / 2, 0), (wb / 2, db / 2, 0), (-wb / 2, db / 2, 0))]
    if dt <= 0.001:
        t = [bm.verts.new((-wt / 2, 0, h)), bm.verts.new((wt / 2, 0, h))]
        bm.faces.new((b[3], b[2], b[1], b[0]))
        bm.faces.new((b[0], b[1], t[1], t[0]))
        bm.faces.new((b[1], b[2], t[1]))
        bm.faces.new((b[2], b[3], t[0], t[1]))
        bm.faces.new((b[3], b[0], t[0]))
    else:
        t = [bm.verts.new(p) for p in ((-wt / 2, -dt / 2, h), (wt / 2, -dt / 2, h), (wt / 2, dt / 2, h), (-wt / 2, dt / 2, h))]
        bm.faces.new((b[3], b[2], b[1], b[0]))
        bm.faces.new((t[0], t[1], t[2], t[3]))
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((b[i], b[j], t[j], t[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = lib._new(nome, lib._from_bm(bm, nome), (0, 0, z), (0, 0, 0), g, mat)
    lib.bevel(o, r, seg, angle=30)
    if det:
        alto(o)
    return o


def arestas_quatro(g, nome, wb, db, wt, h, z, mat, raio=0.09):
    cantos = ((-wb / 2, -db / 2), (wb / 2, -db / 2), (wb / 2, db / 2), (-wb / 2, db / 2))
    for (x, y) in cantos:
        tx = math.copysign(wt / 2, x)
        p0 = Vector((x, y, z))
        p1 = Vector((tx, 0, z + h))
        d = p1 - p0
        L = d.length
        c = (p0 + p1) / 2
        o = RC(nome, raio, L, tuple(c), mat, verts=8, g=g, bev=0.03)
        o.rotation_mode = 'QUATERNION'
        o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d.normalized())
    if wt > 0.01:
        RC(nome + '_c', raio, wt + 0.1, (0, 0, z + h), mat, verts=8, rot=(0, PI / 2, 0), g=g, bev=0.03)


def faixas_quatro(g, nome, wb, db, wt, dt, h, z, mat, n=4, larg=0.14, alt=0.06, y0=0.0):
    af = math.atan2(h, (db - dt) / 2)
    al = math.atan2(h, (wb - wt) / 2)
    for k in range(1, n + 1):
        t = k / (n + 1)
        w = wb + (wt - wb) * t
        d = db + (dt - db) * t
        zz = z + h * t + 0.02
        for s in (-1, 1):
            R(nome, (w - 0.15, larg, alt), (0, y0 + s * d / 2, zz), mat, r=alt * 0.45, seg=1, rot=(s * af, 0, 0), g=g, det=True)
            R(nome, (larg, d - 0.15, alt), (s * w / 2, y0, zz), mat, r=alt * 0.45, seg=1, rot=(0, -s * al, 0), g=g, det=True)
