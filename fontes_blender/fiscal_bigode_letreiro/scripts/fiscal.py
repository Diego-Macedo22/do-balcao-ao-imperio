import bpy, bmesh, math, mathutils, sys
sys.path.insert(0, "/home/user/fb/scripts")
from comum import *
import paleta

SAIDA = sys.argv[sys.argv.index("--") + 1]
paleta.gerar("/home/user/repo/assets/personagens/vilao_colormap.png", "/home/user/fb/tex/fiscal_colormap.png")
arm, corpo, cabeca = importar("/home/user/repo/assets/personagens/cliente_normal_8.glb")
print("LOCAL", corpo.matrix_local == mathutils.Matrix.Identity(4), corpo.matrix_parent_inverse == mathutils.Matrix.Identity(4))
P, R = mao(corpo, arm, "arm-left", "idle", 0.0)
trocar_imagem("/home/user/fb/tex/fiscal_colormap.png", "fiscal_colormap")

bm = bmesh.new(); bm.from_mesh(corpo.data)
uvl = bm.loops.layers.uv.active; deform = bm.verts.layers.deform.verify()
bm.faces.ensure_lookup_table()
torso = []
for f in list(bm.faces):
    osso = osso_da_face(corpo, f, deform); cel = celula_da_face(f, uvl)
    if osso.startswith("leg") and cel == (1, 3):
        mover_celula(f, uvl, 10, 0)
    elif osso.startswith("leg") and cel == (15, 3):
        mover_celula(f, uvl, -4, 0)
    elif osso.startswith("arm") and cel == (7, 3):
        mover_celula(f, uvl, -5, -2)
    elif osso == "torso":
        if cel == (1, 3):
            mover_celula(f, uvl, 13, 0)
        torso.append(f)

bv, uvv = novo_bm()
caixa(bv, mathutils.Vector((0, 0.029, 0.2625)), (0.33, 0.30, 0.165), None, 0.025)
fatiar(bv, (0.199, 0.215, 0.229, 0.245))
faces_colete = list(bv.faces)
vs = set(bv.verts)
xs = [v.co.x for v in vs]; ys = [v.co.y for v in vs]; zs = [v.co.z for v in vs]
print("COLETE", min(xs), max(xs), min(ys), max(ys), min(zs), max(zs), len(faces_colete))
xmin, xmax = min(xs), max(xs)
fc = [f for f in faces_colete if f.normal.y > 0.7 and f.calc_center_median().z > 0.25]
cxs = [v.co.x for f in fc for v in f.verts]; bxmin, bxmax = min(cxs), max(cxs)
ff = [f for f in faces_colete if f.normal.y < -0.7 and 0.27 < f.calc_center_median().z < 0.33]
fxs = [v.co.x for f in ff for v in f.verts]; fxmin, fxmax = min(fxs), max(fxs)
bxmin, bxmax, fxmin, fxmax = -0.138, 0.138, -0.138, 0.138
uvl_c = uvl; uvl = uvv
for f in faces_colete:
    c = f.calc_center_median(); n = f.normal
    if (0.199 < c.z < 0.215 or 0.229 < c.z < 0.245) and abs(n.z) < 0.6:
        cor_chapada(f, uvl, "refletivo")
    elif n.y > 0.7 and c.z > 0.25:
        for l in f.loops:
            s = (bxmax - l.vert.co.x) / (bxmax - bxmin)
            t = (l.vert.co.z - 0.252) / (0.345 - 0.252)
            l[uvl].uv = paleta.uv_reg("costas", min(max(s, 0), 1), min(max(t, 0), 1))
    elif n.y < -0.7 and 0.27 < c.z < 0.33:
        for l in f.loops:
            s = (l.vert.co.x - fxmin) / (fxmax - fxmin)
            t = (l.vert.co.z - 0.272) / (0.322 - 0.272)
            l[uvl].uv = paleta.uv_reg("frente", min(max(s, 0), 1), min(max(t, 0), 1))
    else:
        cor_chapada(f, uvl, "marinho")

uvl = uvl_c
nv, nf = anexar(bm, bv, corpo.data.uv_layers.active.name)
bv.free()
peso_unico(corpo, bm, nv, "torso")
uvl = bm.loops.layers.uv.active
punho_rest = mathutils.Vector((0.313, -0.036, 0.288))
M = P @ R.inverted()
punho = M @ punho_rest
print("PUNHO idle", punho)
ang = math.radians(60)
n = mathutils.Vector((math.cos(ang), -math.sin(ang), 0))
w = mathutils.Vector((math.sin(ang), math.cos(ang), 0))
up = mathutils.Vector((0, 0, 1))
rot = mathutils.Matrix((w, n, up)).transposed()
W, H, T = 0.13, 0.17, 0.014
topo = punho + n * 0.045 + up * 0.03
centro = topo - up * (H / 2)
v1, f1 = caixa(bm, centro, (W, T, H), rot, 0.004)
v2, f2 = caixa(bm, centro + n * (T / 2 + 0.002) - up * 0.008, (W * 0.84, 0.004, H * 0.8), rot)
v3, f3 = caixa(bm, topo + n * (T / 2 + 0.004) - up * 0.004, (0.05, 0.014, 0.026), rot, 0.003)
bm.normal_update()
for f in f1:
    if f.is_valid: cor_kenney(f, uvl, 3, 2, 0.45)
for f in f2:
    if not f.is_valid: continue
    if f.normal.dot(n) > 0.9:
        for l in f.loops:
            d = l.vert.co - (centro + n * 0.01 - up * 0.008)
            s = d.dot(w) / (W * 0.84) + 0.5; t = d.dot(up) / (H * 0.8) + 0.5
            l[uvl].uv = paleta.uv_reg("papel", min(max(s, 0), 1), min(max(t, 0), 1))
    else:
        for l in f.loops: l[uvl].uv = paleta.uv_reg("papel", 0.03, 0.03)
for f in f3:
    if f.is_valid: cor_chapada(f, uvl, "prata")
Minv = M.inverted()
todos = set(v1) | set(v2) | set(v3)
for v in todos:
    v.co = Minv @ v.co
peso_unico(corpo, bm, todos, "arm-left")
bm.normal_update()
bm.to_mesh(corpo.data); bm.free()
corpo.data.update()
from vilao import cara_de_vilao
cara_de_vilao(cabeca, sobr_y=-0.176, dz=0.012, lente_y=-0.1712)
print("TRIS corpo", tris(corpo), "cabeca", tris(cabeca))
arm.name = "fiscal"
exportar(SAIDA, arm)
bpy.ops.wm.save_as_mainfile(filepath=SAIDA.replace(".glb", ".blend"))
