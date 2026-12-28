"""Arte das telas de passagem (virada do dia, avisos do turno e balanço), modelada no mesmo barro dos ícones.
Sai em assets/ui/transicao/ (toldo, manha, noite, argolas) e assets/ui/vinhetas/ (faixa e um desenho por aviso).
Uso: ~/ferr/bl/bin/python fontes_blender/estudio/transicoes.py [id ...]   (sem id: todos)"""
import math, os, random, sys, tempfile
import bpy
import bmesh
import numpy as np
from mathutils import Vector
from PIL import Image, ImageDraw, ImageFilter
import icones
from icones import RAIZ, S, arred, chapa2d, disco, lin, traco

TRANS, VINH = os.path.join(RAIZ, "assets/ui/transicao"), os.path.join(RAIZ, "assets/ui/vinhetas")
TOMATE, CREME, MEL, NOZ, CAFE, SALVIA, PETROLEO, MOSTARDA = "#E0573A", "#FFF0D6", "#D39A62", "#9A6440", "#4A3428", "#7FA287", "#2F6F7E", "#F2B33D"
icones.COR.update({"noite": "#3C4F86", "lua": "#FFE3A1", "noz": NOZ, "ceu": "#A9DCEB", "ouro": "#F0B12E", "nota": "#8CBF8B", "nota_escura": "#5E9A6B"})
_mats = {}


def mat(cor, bruto=.55, brilho=0.0):
    k = (cor, bruto, brilho)
    if k not in _mats:
        m = bpy.data.materials.new(cor)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = lin(cor)
        b.inputs["Roughness"].default_value = bruto
        if brilho:
            b.inputs["Emission Color"].default_value = lin(cor)
            b.inputs["Emission Strength"].default_value = brilho
        _mats[k] = m
    return _mats[k]


def _obj(me, m, liso=True):
    o = bpy.data.objects.new("o", me)
    bpy.context.collection.objects.link(o)
    me.materials.append(m)
    if liso:
        for p in me.polygons:
            p.use_smooth = True
    return o


def caixa(x, y, z, l, p, a, m, r=.06):
    """Centro em x,y; z é o pé."""
    me = bpy.data.meshes.new("c"); bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        v.co = (v.co.x * l, v.co.y * p, v.co.z * a)
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(r, l * .45, p * .45, a * .45), segments=4, profile=.5, affect="EDGES")
    bm.to_mesh(me); bm.free()
    o = _obj(me, m); o.location = (x, y, z + a / 2)
    return o


def bola(x, y, z, rx, m, rz=None, ry=None):
    me = bpy.data.meshes.new("b"); bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=40, v_segments=24, radius=1)
    bm.to_mesh(me); bm.free()
    o = _obj(me, m); o.location = (x, y, z); o.scale = (rx, ry or rx, rz or rx)
    return o


def tubo(pts, r, m, fecha=False):
    c = bpy.data.curves.new("t", "CURVE"); c.dimensions = "3D"; c.bevel_depth = r; c.bevel_resolution = 5; c.use_fill_caps = True
    s = c.splines.new("POLY"); s.points.add(len(pts) - 1); s.use_cyclic_u = fecha
    for q, p in zip(s.points, pts):
        q.co = (*p, 1)
    o = bpy.data.objects.new("t", c); bpy.context.collection.objects.link(o); c.materials.append(m)
    return o


def toldinho(x0, x1, y, z, prof, queda, n, a, b, saia=.2):
    """Toldo listrado: lona inclinada, saia em ondas."""
    l = (x1 - x0) / n
    for i in range(n):
        m = a if i % 2 == 0 else b
        cx = x0 + l * (i + .5)
        me = bpy.data.meshes.new("l"); vs, fs, N, M = [], [], 8, 10
        for j in range(M + 1):
            t = j / M
            for k in range(N + 1):
                u = k / N
                vs.append((cx - l / 2 + l * u, y - prof * t, z - queda * t ** 1.25 + .035 * math.sin(math.pi * u)))
        for j in range(M):
            for k in range(N):
                q = j * (N + 1) + k
                fs.append((q, q + N + 1, q + N + 2, q + 1))
        me.from_pydata(vs, [], fs); _obj(me, m)
        aba = [(-l / 2, 0), (l / 2, 0), (l / 2, -saia * .5)] + [(l / 2 * math.cos(t), -saia * .5 - saia * .6 * math.sin(t)) for t in np.linspace(.2, math.pi - .2, 12)] + [(-l / 2, -saia * .5)]
        o = chapa2d([(cx + px, z - queda + pz) for px, pz in aba], "creme", .14, y - prof)
        o.data.materials.clear(); o.data.materials.append(m); o.data.bevel_depth = .02; o.data.extrude = .02


def palco(l, a, amostras=40):
    s, cam = icones.cena()
    _mats.clear()
    s.cycles.samples, s.cycles.max_bounces = amostras, 3
    s.render.resolution_x, s.render.resolution_y = l, a
    s.render.threads_mode, s.render.threads = "FIXED", 2
    return s, cam


def foto(s):
    tmp = os.path.join(tempfile.gettempdir(), "tr_%d.png" % os.getpid())
    s.render.filepath = tmp
    bpy.ops.render.render(write_still=True)
    im = Image.open(tmp).convert("RGBA").copy()
    os.remove(tmp)
    return im


def lua(r, cx=0, cz=0):
    return arred([(cx + r * math.cos(t), cz + r * math.sin(t)) for t in np.linspace(math.radians(75), math.radians(325), 36)] + [(cx + r * .42 + r * .8 * math.cos(t), cz + r * .26 + r * .8 * math.sin(t)) for t in np.linspace(math.radians(292), math.radians(108), 30)], .05)


# --- a lanchonete em miniatura ----------------------------------------------------------------------------

def lanchonete(noite):
    s, cam = palco(1000, 500, 14)
    s.render.film_transparent = False
    w = s.world.node_tree.nodes["Background"]
    w.inputs[0].default_value = lin("#33457E" if noite else "#FFE2BC"); w.inputs[1].default_value = .75 if noite else .72
    sois = [o for o in bpy.data.objects if o.type == "LIGHT"]
    if noite:
        for o, e, c in zip(sois, (.5, .45, .15), ((.62, .74, 1), (.5, .6, 1), (.6, .7, 1))):
            o.data.energy, o.data.color = e, c
    else:
        sois[0].data.energy = 3.0; sois[0].data.color = (1, .86, .68)
    # céu em degradê (não recebe luz)
    m = bpy.data.materials.new("ceu"); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
    co, sep, ramp, em, out = [nt.nodes.new("ShaderNode" + n) for n in ("TexCoord", "SeparateXYZ", "ValToRGB", "Emission", "OutputMaterial")]
    nt.links.new(co.outputs["Generated"], sep.inputs[0]); nt.links.new(sep.outputs["Z"], ramp.inputs[0]); nt.links.new(ramp.outputs[0], em.inputs[0]); nt.links.new(em.outputs[0], out.inputs[0])
    cs = ("#6D6BA8", "#33457E", "#1E2B57") if noite else ("#FFD29A", "#FFE6C4", "#A9DCEB")
    ramp.color_ramp.elements[0].color, ramp.color_ramp.elements[1].color = lin(cs[0]), lin(cs[2])
    ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = .3, .85
    ramp.color_ramp.elements.new(.52).color = lin(cs[1])
    me = bpy.data.meshes.new("ceu"); me.from_pydata([(-12, 9, -2), (12, 9, -2), (12, 9, 8), (-12, 9, 8)], [], [(0, 1, 2, 3)]); o = _obj(me, m, False)
    o.visible_diffuse = o.visible_glossy = o.visible_shadow = False
    grama, morro, morro2 = [mat(c, .8) for c in (("#5D8C62", "#4C7A62", "#43697A") if noite else ("#A6CF7E", "#93C47C", "#B4D79A"))]
    bola(-4.4, 6, -.6, 3.6, morro2, 2.3); bola(4.8, 6.4, -.6, 4.2, morro2, 2.6); bola(.6, 7, -.6, 5, morro, 1.9)
    caixa(0, 1, -.5, 30, 12, .5, grama, .05)
    caixa(0, -1.9, -.44, 30, 1.7, .5, mat("#8F93A8" if noite else "#EADBC2", .8), .05)
    caixa(0, -3.6, -.6, 30, 2, .5, mat("#4A4F68" if noite else "#8A8580", .9), .02)
    # astro
    if noite:
        o = chapa2d(lua(.62, -4.1, 4.05), "lua", .1, 8); o.data.materials.clear(); o.data.materials.append(mat("#FFE9B0", .6, .75))
        r = random.Random(4)
        for _ in range(26):
            bola(r.uniform(-5.6, 5.6), 8.5, r.uniform(3.0, 5.0), r.uniform(.018, .045), mat("#FFF6DC", 1, 2.0))
    else:
        sol = bola(-3.7, 7.5, 2.75, .78, mat("#FFC23D", .6, .55))
        for i in range(12):
            a = i * math.tau / 12
            bola(-3.7 + 1.12 * math.cos(a), 7.6, 2.75 + 1.12 * math.sin(a), .13, mat("#FFD05E", .6, .6))
        for nx, nz, e in ((3.7, 4.25, 1.0), (-.9, 4.75, .7), (-5.2, 4.45, .6)):
            for dx, dz, r in ((0, 0, .34), (.42, -.06, .26), (-.42, -.08, .25), (.1, .16, .27)):
                bola(nx + dx * e, 7, nz + dz * e, r * e, mat("#FFFFFF", .9, .25))
    # a casa
    par, rod, mad = mat("#FFEBCB", .7), mat(SALVIA, .6), mat(NOZ, .5)
    caixa(0, .4, 0, 4.7, 2.2, 2.75, par, .1)
    caixa(0, .4, 0, 4.78, 2.28, .62, rod, .06)
    caixa(0, .4, 2.7, 5.0, 2.5, .2, mat(TOMATE, .5), .08)
    luz = mat("#F5B04E", .4, .75) if noite else mat("#BFE4EA", .2, .12)
    for x, l in ((-1.35, 1.35), (1.35, 1.35)):   # vitrines
        caixa(x, -.72, .78, l + .2, .12, 1.12, mad, .04)
        caixa(x, -.77, .87, l, .1, .94, luz, .02)
        caixa(x, -.83, .87, .05, .06, .94, mad, .01)
        caixa(x, -.88, .7, l + .3, .3, .1, mad, .03)
        for k in range(4):
            bola(x - l * .42 + k * l * .28, -.92, .86, .11, mat("#6FA25A" if k % 2 else "#83B768", .8), .1)
            bola(x - l * .42 + k * l * .28, -1.0, .95, .05, mat(("#F08A7A", "#FFD05E")[k % 2], .7))
    caixa(0, -.72, 0, .98, .12, 1.98, mad, .04); caixa(0, -.78, .05, .78, .1, 1.82, mat(TOMATE if not noite else "#B8452F", .5), .03)
    caixa(0, -.84, .82, .54, .06, .9, luz, .02); bola(.29, -.88, .72, .05, mat("#E8C15A", .3))
    # plaquinha da porta: verde aberto, tomate fechado
    caixa(0, -.93, 1.12, .36, .05, .22, mat("#C64A37" if noite else "#5BA874", .5, .15), .03)
    caixa(0, -1.25, 0, 1.1, .7, .07, mat("#C98E5B", .8), .03)
    toldinho(-2.3, 2.3, -.7, 2.62, .95, .55, 11, mat(TOMATE, .75), mat("#FFF3DF", .75), .2)
    # letreiro: hambúrguer grande no telhado
    y = -.35
    for x in (-.45, .45):
        tubo([(x, y, 2.8), (x, y, 3.2)], .05, mat(CAFE))
    e = .35 if noite else 0
    bola(0, y, 3.28, .92, mat("#E2A258", .5, e), .22, .5); bola(0, y, 3.42, .98, mat("#7BBB5C", .6, e), .1, .54)
    bola(0, y, 3.53, .92, mat("#7A4630", .6, e), .12, .5); bola(0, y, 3.63, .96, mat("#FFC23D", .5, e), .07, .52); bola(0, y, 3.72, .92, mat("#E9A85C", .45, e), .56, .5)
    for a, h in ((-.5, .38), (-.2, .5), (.15, .42), (.42, .4), (0, .28), (-.34, .2), (.32, .18)):
        bola(a, y - .5 * math.sqrt(max(0, 1 - (a / .92) ** 2 - (h / .56) ** 2)), 3.72 + h, .05, mat("#FFF3D6", .5, e), .034, .03)
    # árvores, lampiões, mesinha
    for x, yy, e2 in ((-3.35, .9, 1.0), (3.4, .8, 1.12), (-5.3, 1.6, 1.25), (5.4, 1.7, 1.2)):
        tubo([(x, yy, 0), (x, yy, 1.1 * e2)], .1 * e2, mat("#8A5A3C", .8))
        v = mat("#4B7C5D" if noite else "#7DB765", .85)
        bola(x, yy, 1.62 * e2, .66 * e2, v); bola(x - .38 * e2, yy - .1, 1.3 * e2, .42 * e2, v); bola(x + .4 * e2, yy - .12, 1.35 * e2, .44 * e2, v)
    for x in (-2.95, 2.95):
        tubo([(x, -1.45, 0), (x, -1.45, 1.75)], .045, mat("#3A4A52", .4)); bola(x, -1.45, .05, .14, mat("#3A4A52", .4), .08)
        bola(x, -1.45, 1.88, .17, mat("#FFCF78", .4, 1.3 if noite else .3), .2)
        if noite:
            l = bpy.data.objects.new("lp", bpy.data.lights.new("lp", "POINT")); l.data.energy, l.data.color, l.data.shadow_soft_size = 45, (1, .74, .4), .25
            l.location = (x, -1.8, 1.9); s.collection.objects.link(l)
    if noite:
        for x in (-1.35, 1.35):
            l = bpy.data.objects.new("v", bpy.data.lights.new("v", "AREA")); l.data.energy, l.data.color, l.data.size = 14, (1, .72, .36), 1.2
            l.location = (x, -1.0, 1.3); l.rotation_euler = (math.radians(68), 0, 0); s.collection.objects.link(l)
    for x in (-4.4, 4.4):   # cavalete e floreira na calçada
        caixa(x, -1.6, .05, .8, .3, .26, mad, .04)
        for k in range(4):
            bola(x - .28 + k * .19, -1.62, .4, .15, mat("#5F9A5B", .8), .15); bola(x - .28 + k * .19, -1.74, .5, .06, mat(("#F08A7A", "#FFF3DF")[k % 2], .7))
    cam.data.type = "PERSP"; cam.data.lens = 50; cam.data.sensor_width = 36
    cam.location = (0, -13.6, 2.7); cam.rotation_euler = (Vector((0, 0, 2.02)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.clip_end = 100
    im = foto(s)
    masc = Image.new("L", (im.width * 2, im.height * 2), 0)
    ImageDraw.Draw(masc).rounded_rectangle((0, 0, im.width * 2 - 1, im.height * 2 - 1), 76, 255)
    im.putalpha(masc.resize(im.size))
    im.save(os.path.join(TRANS, "noite.png" if noite else "manha.png"), optimize=True)


# --- toldo que cobre a tela -------------------------------------------------------------------------------

def toldo():
    l, a = 1440, 774
    s, cam = palco(l, a, 10)
    LARG, ALT, n = 20.0, 20.0 * a / l, 13   # 13 listras: as duas pontas são vermelhas
    p = LARG * 1.06 / n
    cores = [mat("#C44A33", .9), mat("#E9D5B5", .9)]
    for i in range(n):
        cx = (i - (n - 1) / 2) * p
        vs, fs, N, M = [], [], 16, 40
        for j in range(M + 1):
            t = j / M; z = ALT * .62 - t * (ALT * 1.12 - 1.35)
            for k in range(N + 1):
                u = k / N
                vs.append((cx - p / 2 + p * u, -.0 - 2.6 * t ** 1.5 - .42 * math.sin(math.pi * u) ** .8 - .05 * math.sin(t * 9 + i * 1.7) * math.sin(math.pi * u), z))
        for j in range(M):
            for k in range(N):
                q = j * (N + 1) + k; fs.append((q, q + N + 1, q + N + 2, q + 1))
        me = bpy.data.meshes.new("l"); me.from_pydata(vs, [], fs); _obj(me, cores[i % 2])
        z0 = ALT * .62 - (ALT * 1.12 - 1.35)
        h = .75
        aba = [(cx - p / 2, z0 + .1), (cx + p / 2, z0 + .1), (cx + p / 2, z0 - .3)] + [(cx + p / 2 * math.cos(t), z0 - .3 - h * math.sin(t)) for t in np.linspace(.06, math.pi - .06, 28)] + [(cx - p / 2, z0 - .3)]
        o = chapa2d(aba, "creme", .16, -2.95); o.data.materials.clear(); o.data.materials.append(cores[i % 2]); o.data.extrude, o.data.bevel_depth = .03, .05
        tubo([(px, -3.06, pz) for px, pz in aba[2:]], .055, mat("#F2B33D", .5))
    tubo([(-12, -2.95, z0 + .1), (12, -2.95, z0 + .1)], .1, mat("#FFF6E6", .6))
    cam.data.ortho_scale = LARG; cam.location = (0, -30, 0); cam.rotation_euler = (math.pi / 2, 0, 0); cam.data.clip_end = 100
    im = foto(s)
    v = np.asarray(im).astype(float)   # a lona escurece um pouco lá em cima e logo antes da saia
    y = np.linspace(0, 1, im.height)[:, None, None]
    v[..., :3] *= .80 + .20 * np.clip(y / .55, 0, 1) - .10 * np.exp(-((y - .84) / .03) ** 2)
    Image.fromarray(v.clip(0, 255).astype("uint8")).save(os.path.join(TRANS, "toldo.png"), optimize=True)


def argolas():
    s, cam = palco(1200, 170, 16)
    caixa(0, .0, -.62, 11.6, .5, .74, mat(NOZ, .45), .16)
    for i in range(7):
        x = (i - 3) * 1.6
        o = chapa2d(disco(.17, x, -.32), "cafe", .1, -.24); o.data.extrude, o.data.bevel_depth = .03, .02
        tubo([(x, -.1 + .42 * math.cos(t), .1 + .44 * math.sin(t)) for t in np.linspace(0, math.tau, 40, endpoint=False)], .085, mat("#F6D27A", .25), True)
    cam.data.ortho_scale = 12; cam.location = (0, -20, .02 + 20 * math.tan(.2)); cam.rotation_euler = (math.pi / 2 - .2, 0, 0)
    foto(s).save(os.path.join(TRANS, "argolas.png"), optimize=True)


# --- avisos do turno --------------------------------------------------------------------------------------

def faixa():
    """Placa de madeira pendurada por cordas, com o miolo claro pro texto."""
    s, cam = palco(1200, 300, 16)
    for x in (-4.3, 4.3):
        tubo([(x, .1, .9), (x * .985, .1, 3)], .055, mat("#C9A06A", .9)); bola(x, -.2, .8, .11, mat("#F2C96B", .25))
    q = lambda x0, z0, x1, z1, r: arred([(x0, z0), (x1, z0), (x1, z1), (x0, z1)], r, 10)
    for cor, l, h, e, y in ((NOZ, 5.6, 1.06, .5, 0), (MEL, 5.42, .9, .5, -.08), ("#EBD6B4", 5.18, .72, .5, -.14)):
        o = chapa2d(q(-l, -h - .16, l, h - .02, .42), "creme", e, y); o.data.materials.clear(); o.data.materials.append(mat(cor, .6))
    for x in (-5.31, 5.31):
        for z in (-.85, .55):
            bola(x, -.36, z, .07, mat("#F2C96B", .25))
    cam.data.ortho_scale = 12; cam.location = (0, -20, .05); cam.rotation_euler = (math.pi / 2, 0, 0)
    im = foto(s)
    a = im.getchannel("A")
    som = Image.new("RGBA", im.size, (50, 28, 14, 0)); som.putalpha(Image.fromarray(np.roll(np.asarray(a), 7, 0)).filter(ImageFilter.GaussianBlur(7)).point(lambda v: int(v * .4)))
    som.alpha_composite(im)
    som.save(os.path.join(VINH, "faixa.png"), optimize=True)


_sinal = icones.sinal


def sinal(nome):
    q4 = lambda x0, z0, x1, z1, r=.12: arred([(x0, z0), (x1, z0), (x1, z1), (x0, z1)], r)
    est = lambda r, cx=0, cz=0: arred([(cx + (r if i % 2 == 0 else r * .52) * math.sin(i * math.pi / 5), cz + (r if i % 2 == 0 else r * .52) * math.cos(i * math.pi / 5)) for i in range(10)], r * .16)
    def saia(z, l=1.1, n=5, y=-.12):   # toldo listrado visto de frente
        w = 2 * l / n
        chapa2d(q4(-l, z + .05, l, z + .46, .05), "vermelho", .40, y)
        for i in range(n):
            x = -l + w * i
            chapa2d([(x, z + .42), (x + w, z + .42), (x + w, z)] + [(x + w / 2 + w / 2 * math.cos(t), z - .17 * math.sin(t)) for t in np.linspace(.1, math.pi - .1, 12)] + [(x, z)], "tomate" if i % 2 == 0 else "creme", .5, y)
    if nome == "v_abrir":      # lojinha com o sol atrás
        for i in range(9):
            a = math.pi * (i + .5) / 9
            chapa2d(traco([(1.0 * math.cos(a), .42 + 1.0 * math.sin(a)), (1.24 * math.cos(a), .42 + 1.24 * math.sin(a))], .15), "mostarda", .2, .3)
        chapa2d(disco(.82, 0, .42), "ouro", .3, .3)
        chapa2d(q4(-.95, -1, .95, .3, .06), "creme", .5); chapa2d(q4(-.72, -.98, -.06, -.02, .06), "tomate", .62); chapa2d(q4(.12, -.6, .76, -.02, .06), "ceu", .62)
        chapa2d(q4(-1.1, -1.12, 1.1, -.94, .06), "noz", .7); saia(.12)
    elif nome == "v_fechar":   # porta de aço baixada
        chapa2d(q4(-1.05, -1.1, 1.05, 1.0, .1), "noz", .44)
        for i in range(6):
            chapa2d(q4(-.86, -.98 + i * .25, .86, -.76 + i * .25, .06), "inox", .6 + .01 * (i % 2))
        chapa2d(q4(-.2, -.98, .2, -.86, .04), "cafe", .8); saia(.6, 1.15)
    elif nome == "v_ultima":   # despertador
        for k in (-1, 1):
            chapa2d(traco([(.55 * k, -.75), (.8 * k, -1.12)], .2), "cafe", .3); chapa2d(disco(.36, .62 * k, .74), "ouro", .4, .06)
        chapa2d(q4(-.1, .9, .1, 1.2, .06), "cafe", .3); chapa2d(disco(.98, 0, -.05), "tomate", .5); chapa2d(disco(.75, 0, -.05), "creme", .62)
        chapa2d(q4(-.06, -.11, .06, .5, .05), "cafe", .74); chapa2d(traco([(0, -.05), (.34, -.3)], .12), "tomate", .76); chapa2d(disco(.1, 0, -.05), "cafe", .82)
    elif nome == "v_fim":      # lua e estrelas
        chapa2d(lua(1.05, -.08, -.02), "ouro", .5); chapa2d(est(.42, .55, .42), "creme", .36, -.05); chapa2d(est(.24, .93, -.3), "creme", .3, -.05)
    elif nome == "v_nivel":    # estrela com louros
        chapa2d(disco(1.08), "petroleo", .34, .1); chapa2d(disco(.93), "ceu", .42, .1); chapa2d(est(.86, 0, -.02), "ouro", .66)
    elif nome == "v_meta":     # troféu
        for k in (-1, 1):
            chapa2d(traco([(k * (.62 + .4 * math.sin(t)), .5 + .36 * math.cos(t)) for t in np.linspace(0, math.pi, 16)], .16), "ouro", .22)
        chapa2d(arred([(-.72, 1.0), (.72, 1.0), (.62, .2), (.2, -.28), (-.2, -.28), (-.62, .2)], .16), "ouro", .6); chapa2d(q4(-.12, -.7, .12, -.2, .05), "ouro", .4)
        chapa2d(q4(-.55, -1.1, .55, -.66, .08), "noz", .6); chapa2d(est(.36, 0, .45), "creme", .76)
    elif nome == "v_primeiro": # cédula e moeda
        chapa2d(q4(-1.15, -.5, .85, .62, .1), "nota_escura", .24, .1); chapa2d(q4(-1.05, -.4, .75, .52, .08), "nota", .32, .1); chapa2d(disco(.3, -.15, .06), "nota_escura", .4, .1)
        chapa2d(disco(.62, .55, -.45), "ouro", .4, -.12); chapa2d(disco(.48, .55, -.45), "mostarda", .48, -.12); chapa2d(est(.32, .55, -.45), "creme", .56, -.12)
    else:
        _sinal(nome)


icones.sinal = sinal
AVISOS = ("abrir", "ultima", "fechar", "fim", "nivel", "meta", "primeiro")


def main():
    fazer = {"manha": lambda: lanchonete(False), "noite": lambda: lanchonete(True), "toldo": toldo, "argolas": argolas, "faixa": faixa}
    for n in AVISOS:
        fazer[n] = lambda n=n: icones.render(n, [(S + "v_" + n, (0, 0, 0), (0, 0, 16), 1)], os.path.join(VINH, n + ".png"))
    for i in sys.argv[1:] or list(fazer):
        fazer[i]()


if __name__ == "__main__":
    main()
