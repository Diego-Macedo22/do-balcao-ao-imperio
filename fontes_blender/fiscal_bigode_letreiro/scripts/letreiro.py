import bpy, bmesh, math, mathutils, sys
sys.path.insert(0, "/home/user/fb/scripts")
from comum import caixa, novo_bm
from PIL import Image, ImageDraw
SAIDA = sys.argv[sys.argv.index("--") + 1]
CEL = {"roxo": (0, 0, "#8A6BBE"), "ouro": (1, 0, "#F2C14E"), "creme": (2, 0, "#FFF6E8"), "preto": (3, 0, "#3E3A40"),
       "lampada": (0, 1, "#FFE9A8"), "ferro": (1, 1, "#6B6470"), "roxo_esc": (2, 1, "#6A4E9A"), "ouro_esc": (3, 1, "#D9A63A")}
im = Image.new("RGB", (64, 64)); d = ImageDraw.Draw(im)
em = Image.new("RGB", (64, 64)); de = ImageDraw.Draw(em)
for k, (cx, cy, c) in CEL.items():
    d.rectangle([cx * 16, cy * 16, cx * 16 + 15, cy * 16 + 15], fill=c)
cx, cy, c = CEL["lampada"]; de.rectangle([cx * 16, cy * 16, cx * 16 + 15, cy * 16 + 15], fill=c)
im.save("/home/user/fb/tex/letreiro_rival_cor.png"); em.save("/home/user/fb/tex/letreiro_rival_emissao.png")

def uv(nome):
    cx, cy, _ = CEL[nome]
    return ((cx * 16 + 8) / 64, 1 - (cy * 16 + 8) / 64)

bpy.ops.wm.read_factory_settings(use_empty=True)
bm, uvl = novo_bm()
def pinta(faces, nome):
    u = uv(nome)
    for f in faces:
        for l in f.loops:
            l[uvl].uv = u
def bola(c, r, nome, seg=8, an=4):
    fa = set(bm.faces)
    res = bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=an, radius=r)
    bmesh.ops.translate(bm, vec=c, verts=res["verts"])
    pinta([f for f in bm.faces if f not in fa], nome)
def cil(c, r, h, nome, seg=8, rot=None):
    fa = set(bm.faces)
    res = bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r, depth=h)
    m = mathutils.Matrix.Translation(c) @ (rot.to_4x4() if rot else mathutils.Matrix.Identity(4))
    bmesh.ops.transform(bm, matrix=m, verts=res["verts"])
    pinta([f for f in bm.faces if f not in fa], nome)
def bx(c, t, nome, b=0.0):
    _, fs = caixa(bm, mathutils.Vector(c), t, None, b)
    pinta(fs, nome)

Y0 = -5.95
ZC = 5.92
W, H = 7.9, 1.75
bx((0, Y0 - 0.1, ZC), (W, 0.2, H), "ouro", 0.12)
bx((0, Y0 - 0.17, ZC), (W - 0.3, 0.12, H - 0.3), "roxo", 0.1)
PX0, PX1 = -2.65, 3.55
PH = 1.05
bx(((PX0 + PX1) / 2, Y0 - 0.24, ZC), (PX1 - PX0, 0.06, PH), "creme", 0.06)
for i in range(16):
    x = -W / 2 + 0.3 + i * (W - 0.6) / 15
    for z in (ZC + H / 2 - 0.07, ZC - H / 2 + 0.07):
        bola((x, Y0 - 0.24, z), 0.075, "lampada", 6, 4)
RX = mathutils.Euler((math.pi / 2, 0, 0)).to_matrix()
cil((-3.15, Y0 - 0.2, ZC), 0.8, 0.18, "ouro_esc", 20, RX)
cil((-3.15, Y0 - 0.27, ZC), 0.68, 0.08, "ouro", 20, RX)
pts = [(0, 0.08), (0.10, 0.12), (0.22, 0.11), (0.33, 0.05), (0.40, 0.04), (0.45, 0.09), (0.44, 0.16), (0.50, 0.13),
       (0.52, 0.04), (0.45, -0.03), (0.33, -0.06), (0.20, -0.05), (0.10, -0.02), (0, -0.05)]
contorno = pts + [(-x, z) for x, z in reversed(pts[1:-1])]
S = 1.25
vs = [bm.verts.new((-3.15 + x * S, Y0 - 0.315, ZC - 0.03 + z * S * 1.3)) for x, z in contorno]
es = [bm.edges.new((vs[i], vs[(i + 1) % len(vs)])) for i in range(len(vs))]
fa = set(bm.faces)
bmesh.ops.triangle_fill(bm, use_beauty=True, use_dissolve=False, edges=es, normal=(0, -1, 0))
tri = [f for f in bm.faces if f not in fa]
ext = bmesh.ops.extrude_face_region(bm, geom=tri)
nv = [g for g in ext["geom"] if isinstance(g, bmesh.types.BMVert)]
bmesh.ops.translate(bm, vec=(0, -0.07, 0), verts=nv)
pinta([f for f in bm.faces if f not in fa], "preto")
for x in (-1.5, 1.5):
    cil((x, Y0 - 0.12, ZC - H / 2 - 0.2), 0.025, 0.42, "ferro", 6)
ZP = ZC - H / 2 - 0.42 - 0.38
PW, PHH = 4.4, 0.76
bx((0, Y0 - 0.12, ZP), (PW, 0.12, PHH), "roxo_esc", 0.08)
bx((0, Y0 - 0.19, ZP), (PW - 0.24, 0.05, PHH - 0.22), "creme", 0.04)
for x in (-1.5, 1.5):
    bx((x, Y0 - 0.12, ZP + PHH / 2 + 0.03), (0.16, 0.14, 0.08), "ouro", 0.02)
bm.normal_update()
for f in [f for f in bm.faces if len(f.verts) < 3]:
    pass
me = bpy.data.meshes.new("letreiro_rival")
bm.to_mesh(me); bm.free()
for p in me.polygons: p.use_smooth = False
ob = bpy.data.objects.new("letreiro_rival", me)
bpy.context.scene.collection.objects.link(ob)
mat = bpy.data.materials.new("letreiro_rival")
mat.use_nodes = True
nt = mat.node_tree; bsdf = nt.nodes["Principled BSDF"]
t1 = nt.nodes.new("ShaderNodeTexImage"); t1.image = bpy.data.images.load("/home/user/fb/tex/letreiro_rival_cor.png"); t1.interpolation = 'Closest'
t2 = nt.nodes.new("ShaderNodeTexImage"); t2.image = bpy.data.images.load("/home/user/fb/tex/letreiro_rival_emissao.png"); t2.interpolation = 'Closest'
nt.links.new(t1.outputs[0], bsdf.inputs["Base Color"])
nt.links.new(t2.outputs[0], bsdf.inputs["Emission Color"])
bsdf.inputs["Emission Strength"].default_value = 1.5
bsdf.inputs["Roughness"].default_value = 0.7
for im_ in (t1.image, t2.image): im_.pack()
me.materials.append(mat)
def vazio(nome, loc, larg, alt):
    e = bpy.data.objects.new(nome, None); e.location = loc
    e["largura"] = round(larg, 2); e["altura"] = round(alt, 2)
    bpy.context.scene.collection.objects.link(e)
vazio("texto_nome", ((PX0 + PX1) / 2, Y0 - 0.28, ZC), PX1 - PX0 - 0.2, PH - 0.15)
vazio("texto_placa", (0, Y0 - 0.22, ZP), PW - 0.4, PHH - 0.3)
print("TRIS", sum(len(p.vertices) - 2 for p in me.polygons))
bpy.ops.export_scene.gltf(filepath=SAIDA, export_format='GLB', export_extras=True, export_yup=True, export_image_format='AUTO')
bpy.ops.wm.save_as_mainfile(filepath=SAIDA.replace(".glb", ".blend"))
