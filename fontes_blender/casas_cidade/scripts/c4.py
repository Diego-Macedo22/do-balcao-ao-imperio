import math, random
from mathutils import Vector
from cfofo import *


def laje(g, nome, p0, p1, comp, esp, mat, r=0.08, e0=0.0, e1=0.0, y=0.0, seg=2, det=False):
    dx, dz = p1[0] - p0[0], p1[1] - p0[1]
    L = math.hypot(dx, dz)
    ux, uz = dx / L, dz / L
    nx, nz = -uz, ux
    a = (p0[0] - ux * e0, p0[1] - uz * e0)
    b = (p1[0] + ux * e1, p1[1] + uz * e1)
    c = ((a[0] + b[0]) / 2 + nx * esp / 2, y, (a[1] + b[1]) / 2 + nz * esp / 2)
    return R(nome, (L + e0 + e1, comp, esp), c, mat, r=r, seg=seg, rot=(0, -math.atan2(dz, dx), 0), g=g, det=det)


def listras(g, nome, p0, p1, comp, mat, passo=0.3, alt=0.045, y=0.0, esp=0.0):
    dx, dz = p1[0] - p0[0], p1[1] - p0[1]
    L = math.hypot(dx, dz)
    ux, uz = dx / L, dz / L
    nx, nz = -uz, ux
    n = max(2, int(L / passo))
    for i in range(n):
        t = (i + 0.6) * L / n
        c = (p0[0] + ux * t + nx * (esp + alt * 0.3), y, p0[1] + uz * t + nz * (esp + alt * 0.3))
        R(nome, (passo * 0.5, comp - 0.1, alt), c, mat, r=alt * 0.45, seg=1, rot=(0, -math.atan2(dz, dx), 0), g=g, det=True)


def perfil_parede(g, nome, pts, y0, y1, z, mat, bev=0.04):
    return PERFIL(nome, pts, y1 - y0, (0, y1, z), mat, g=g, bev=bev)


def ripado(g, nome, W, D, z0, z1, mat, passo=0.3, larg=0.05, faces='fdte'):
    for k, (loc, rz, L) in {'f': ((0, -D / 2, 0), 0, W), 't': ((0, D / 2, 0), PI, W), 'd': ((W / 2, 0, 0), PI / 2, D), 'e': ((-W / 2, 0, 0), -PI / 2, D)}.items():
        if k in faces:
            f = face(nome + k, loc, rz, g=g)
            ripas(f, nome + '_r' + k, -L / 2 + 0.2, L / 2 - 0.2, z0 + 0.05, z1 - 0.05, mat, passo=passo, vertical=False, larg=larg)


def grade(g, nome, a, b, z, h, mat, passo=0.17, larg=0.1, bal=0.055, det_bal=True):
    ax, ay = a
    bx, by = b
    L = math.hypot(bx - ax, by - ay)
    rz = math.atan2(by - ay, bx - ax)
    cx, cy = (ax + bx) / 2, (ay + by) / 2
    R(nome + '_c', (L, larg, 0.09), (cx, cy, z + h), mat, r=0.035, seg=1, rot=(0, 0, rz), g=g)
    R(nome + '_b', (L, larg * 0.8, 0.07), (cx, cy, z + 0.14), mat, r=0.03, seg=1, rot=(0, 0, rz), g=g)
    n = max(2, int(L / passo))
    for i in range(1, n):
        t = i / n
        R(nome + '_bal', (bal, bal, h - 0.14), (ax + (bx - ax) * t, ay + (by - ay) * t, z + 0.14 + (h - 0.14) / 2), mat, r=0.018, seg=1, g=g, det=det_bal)


def escada(g, nome, x, y0, w, z0, mat, n=3, passo=0.38, dy=-1, r=0.05):
    for k in range(n):
        h = z0 * (n - k) / n
        R(nome, (w, passo + 0.04, h), (x, y0 + dy * (k + 0.5) * passo, h / 2), mat, r=r, seg=1, g=g)


def cerca(g, nome, a, b, mat, h=0.85, passo=0.22, r_alto=False):
    ax, ay = a
    bx, by = b
    L = math.hypot(bx - ax, by - ay)
    rz = math.atan2(by - ay, bx - ax)
    cx, cy = (ax + bx) / 2, (ay + by) / 2
    R(nome + '_t1', (L, 0.06, 0.08), (cx, cy, h * 0.7), mat, r=0.025, seg=1, rot=(0, 0, rz), g=g)
    R(nome + '_t2', (L, 0.06, 0.08), (cx, cy, h * 0.3), mat, r=0.025, seg=1, rot=(0, 0, rz), g=g)
    n = max(2, int(L / passo))
    for i in range(n + 1):
        t = i / n
        hh = h + (0.08 if i % 2 == 0 else 0)
        R(nome + '_p', (0.12, 0.05, hh), (ax + (bx - ax) * t - math.sin(rz) * 0.05, ay + (by - ay) * t + math.cos(rz) * -0.05, hh / 2), mat, r=0.04, seg=1, rot=(0, 0, rz), g=g)


def piso(g, nome, size, loc, mat, r=0.05):
    return R(nome, size, loc, mat, r=r, seg=1, g=g)


def arvore(g, nome, loc, mtronco, mfolha, h=2.4, r=0.9):
    RC(nome + '_tr', 0.14, h * 0.55, (loc[0], loc[1], h * 0.275), mtronco, verts=8, g=g, bev=0.04)
    ESF(nome + '_c', r, (loc[0], loc[1], h * 0.55 + r * 0.7), mfolha, g=g, seg=10, aneis=6, esc=(1, 1, 0.9))


def mats_base(p):
    return dict(
        vidro=plain(p + '_vidro', '#3E5560', 0.2),
        ferro=plain(p + '_ferro', '#4A3428', 0.5),
        folha=suave(p + '_folha', '#7DB46A', 0.08, 2.5),
        folha_e=suave(p + '_folha_e', '#5E9A55', 0.08, 2.5),
        flor1=plain(p + '_flor1', '#F2A1B5', 0.6),
        flor2=plain(p + '_flor2', '#FFD166', 0.6),
        flor3=plain(p + '_flor3', '#E4572E', 0.6),
        branco=suave(p + '_branco', '#FFF6E8', 0.04, 3.0, 0.6),
        pedra=suave(p + '_pedra', '#C9C2B6', 0.08, 1.6, 0.9),
        tronco=suave(p + '_tronco', '#8A6346', 0.08, 2.0),
        grama=suave(p + '_grama', '#8CC074', 0.06, 2.0),
    )


def aba(g, nome, xc, y_parede, z_alto, y_borda, z_baixo, larg, esp, mat, listra=None, passo=0.3):
    sg = group(nome + '_g', (xc, 0, 0), (0, 0, -PI / 2), parent=g)
    p0, p1 = (-y_parede, z_alto), (-y_borda, z_baixo)
    laje(sg, nome, p0, p1, larg, esp, mat, r=0.06, seg=1)
    if listra is not None:
        listras(sg, nome + '_l', p0, p1, larg - 0.1, listra, passo=passo, esp=esp)
    return sg
