import bpy, bmesh, math, mathutils, sys, os
from PIL import Image, ImageDraw
args = sys.argv[sys.argv.index("--") + 1:]
TAM, SAIDA, TEX = args[0], args[1], args[2]
DENTRO = {"p": 0.30, "m": 0.385, "g": 0.46}[TAM]
L = DENTRO + 0.012
H = 0.052
T = 0.006
B = 0.0015

CORES = {"kraft": "#C99A5F", "kraft_claro": "#E3C08C", "vermelho": "#C9402F", "ondulado": "#A87A45", "creme": "#F7EFE0"}
ORDEM = list(CORES)
def gerar_textura():
    im = Image.new("RGB", (32 * len(ORDEM), 32))
    d = ImageDraw.Draw(im)
    for i, n in enumerate(ORDEM):
        d.rectangle([i * 32, 0, i * 32 + 31, 31], fill=CORES[n])
    im.save(TEX)

def uv(nome):
    i = ORDEM.index(nome)
    return ((i + 0.5) / len(ORDEM), 0.5)

bpy.ops.wm.read_factory_settings(use_empty=True)
gerar_textura()
img = bpy.data.images.load(TEX); img.name = "caixa_pizza_cores"; img.pack()
mat = bpy.data.materials.new("caixa_pizza")
mat.use_nodes = True
nt = mat.node_tree
bsdf = nt.nodes["Principled BSDF"]; bsdf.inputs["Roughness"].default_value = 0.85
tx = nt.nodes.new("ShaderNodeTexImage"); tx.image = img; tx.interpolation = 'Closest'
nt.links.new(tx.outputs["Color"], bsdf.inputs["Base Color"])
col = bpy.context.scene.collection

def placa(bm, uvl, x0, x1, y0, y1, z0, z1, fora, dentro, dentro_n):
    """Placa de papelão com bisel. `dentro_n`: normal que aponta pro lado de dentro da caixa (cor clara)."""
    fa = set(bm.faces)
    vs = bmesh.ops.create_cube(bm, size=1.0)["verts"]
    m = mathutils.Matrix.Translation(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)) @ mathutils.Matrix.Diagonal((x1 - x0, y1 - y0, z1 - z0, 1))
    bmesh.ops.transform(bm, matrix=m, verts=vs)
    edges = list({e for v in vs for e in v.link_edges})
    bmesh.ops.bevel(bm, geom=edges, offset=B, segments=1, affect='EDGES', profile=0.5)
    novas = [f for f in bm.faces if f not in fa]
    esp = min(range(3), key=lambda i: (x1 - x0, y1 - y0, z1 - z0)[i])
    for f in novas:
        f.normal_update()
        n = f.normal
        if abs(n[esp]) > 0.9:
            cor = dentro if (n[esp] * dentro_n) > 0 else fora
        else:
            cor = "ondulado"
        for l in f.loops:
            l[uvl].uv = uv(cor)
    return novas

def disco(bm, uvl, cx, cy, z, r_in, r, cor, lados=24):
    c0 = bm.verts.new((cx, cy, z)) if r_in == 0 else None
    def anel(rr):
        return [bm.verts.new((cx + rr * math.cos(2 * math.pi * i / lados), cy + rr * math.sin(2 * math.pi * i / lados), z)) for i in range(lados)]
    fora = anel(r)
    dentro = anel(r_in) if r_in > 0 else None
    for i in range(lados):
        j = (i + 1) % lados
        f = bm.faces.new((c0, fora[i], fora[j])) if dentro is None else bm.faces.new((dentro[i], fora[i], fora[j], dentro[j]))
        for l in f.loops:
            l[uvl].uv = uv(cor)

def objeto(nome, origem, construir, pai=None):
    me = bpy.data.meshes.new(nome + "_malha")
    bm = bmesh.new(); uvl = bm.loops.layers.uv.new("UVMap")
    construir(bm, uvl)
    bmesh.ops.translate(bm, verts=bm.verts, vec=-mathutils.Vector(origem))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    me.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = False
    o = bpy.data.objects.new(nome, me); col.objects.link(o)
    o.location = origem
    if pai is not None:
        o.parent = pai
        o.location = mathutils.Vector(origem) - pai.matrix_world.translation
    bpy.context.view_layer.update()
    return o

def vazio(nome, pos, pai):
    e = bpy.data.objects.new(nome, None); col.objects.link(e)
    e.empty_display_size = 0.03
    e.parent = pai
    e.location = mathutils.Vector(pos) - pai.matrix_world.translation
    return e

h = L / 2
raiz = bpy.data.objects.new("caixa_pizza_" + TAM, None); col.objects.link(raiz)
fundo = objeto("fundo", (0, 0, 0), lambda bm, uvl: placa(bm, uvl, -h + T, h - T, -h + T, h - T, 0, T, "kraft", "kraft_claro", 1), raiz)
vazio("pizza", (0, 0, T), fundo)
aba1 = objeto("aba_1", (0, -h, 0), lambda bm, uvl: placa(bm, uvl, -h, h, -h, -h + T, 0, H, "kraft", "kraft_claro", 1), raiz)
aba2 = objeto("aba_2", (h, 0, 0), lambda bm, uvl: placa(bm, uvl, h - T, h, -h + T, h - T, 0, H, "kraft", "kraft_claro", -1), raiz)
aba3 = objeto("aba_3", (0, h, 0), lambda bm, uvl: placa(bm, uvl, -h, h, h - T, h, 0, H, "kraft", "kraft_claro", -1), raiz)
aba4 = objeto("aba_4", (-h, 0, 0), lambda bm, uvl: placa(bm, uvl, -h, -h + T, -h + T, h - T, 0, H, "kraft", "kraft_claro", 1), raiz)
S = 0.006
def construir_tampa(bm, uvl):
    placa(bm, uvl, -h - S, h + S, -h - S, h, H, H + T, "kraft", "kraft_claro", -1)
    placa(bm, uvl, -h - S, h + S, -h - S - T, -h - S, H + T - 0.028, H + T, "kraft", "kraft_claro", 1)
    zt = H + T + 0.0006
    yc = h - L * 0.46
    disco(bm, uvl, 0, yc, zt, 0, L * 0.26, "vermelho")
    disco(bm, uvl, 0, yc, zt, L * 0.275, L * 0.295, "vermelho")
    y0, y1 = -h - S + L * 0.06, -h - S + L * 0.14
    vs = [bm.verts.new(p) for p in ((-h - S + 0.0005, y0, zt), (h + S - 0.0005, y0, zt), (h + S - 0.0005, y1, zt), (-h - S + 0.0005, y1, zt))]
    f = bm.faces.new(vs)
    for l in f.loops:
        l[uvl].uv = uv("vermelho")
    for i in range(7):
        x = -h + L * (i + 0.5) / 7
        disco(bm, uvl, x, (y0 + y1) / 2, zt + 0.0004, 0, L * 0.012, "creme", lados=8)
tampa = objeto("tampa", (0, h, H), construir_tampa, aba3)
vazio("letra", (0, h - L * 0.46, H + T + 0.001), tampa)

tris = sum(len(p.vertices) - 2 for o in bpy.data.objects if o.type == 'MESH' for p in o.data.polygons)
print("TRIS", tris, "L", L)
for o in bpy.data.objects:
    o.select_set(True)
bpy.ops.export_scene.gltf(filepath=SAIDA, export_format='GLB', export_yup=True, export_image_format='AUTO', export_apply=False, export_animations=False)
bpy.ops.wm.save_as_mainfile(filepath=SAIDA[:-4] + ".blend")
