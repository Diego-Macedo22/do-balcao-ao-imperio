import bpy, bmesh, math, mathutils, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pecas import *
import paleta_familia as pal
args = sys.argv[sys.argv.index("--") + 1:]
BASE, SAIDA, MAPA, RISO, BIG = args[0], args[1], args[2], args[3], args[4]
EX = float(os.environ.get("EX", "1.45")); EZ = float(os.environ.get("EZ", "0.85")); BZ = float(os.environ.get("BZ", "0.018")); BOCA = float(os.environ.get("BOCA", "-0.034"))
P = lambda n, g=False: pal.celula(n, g)

def no_rosto(f, uvl, bz):
    c = f.calc_center_median()
    return celula_da_face(f, uvl) == (7, 3) and all(abs(v.co.y + 0.16) < 0.002 for v in f.verts) and c.z < 0.53 + bz and abs(c.x) < 0.125

def faces_de(arq, filtro):
    arm, corpo, cabeca = importar(arq)
    bz = base_z(arm)
    bm = bmesh.new(); bm.from_mesh(cabeca.data); uvl = bm.loops.layers.uv.active
    out = [[(l.vert.co.copy() - mathutils.Vector((0, 0, bz)), l[uvl].uv.copy()) for l in f.loops] for f in bm.faces if filtro(f, uvl, bz)]
    bm.free()
    return out

rosto = faces_de(RISO, no_rosto)
bigode = faces_de(BIG, lambda f, uvl, bz: celula_da_face(f, uvl) == (1, 2) and f.calc_center_median().y < -0.155 and 0.385 + bz < f.calc_center_median().z < 0.46 + bz and abs(f.calc_center_median().x) < 0.07)
print("rosto", len(rosto), "bigode", len(bigode))

arm, corpo, cabeca = importar(BASE)
bz = base_z(arm)
trocar_imagem(MAPA, "familia_colormap")

bm = bmesh.new(); bm.from_mesh(cabeca.data); uvl = bm.loops.layers.uv.active
velho = [f for f in bm.faces if no_rosto(f, uvl, bz)]
bmesh.ops.delete(bm, geom=velho, context='FACES_ONLY')
for f in bm.faces:
    c = celula_da_face(f, uvl)
    if c == (7, 3):
        lado = abs(f.normal.x) > 0.6 and f.calc_center_median().z < 0.6 + bz
        mover_para(f, uvl, c, P("bigode_grisalho", True) if lado else P("grisalho_escuro", True))
novos = []
def colar(lista, transf, cel_uv):
    vm = {}
    for f in lista:
        vs = []
        for p, uv in f:
            q = transf(p)
            k = tuple(round(x, 5) for x in q)
            if k not in vm:
                vm[k] = bm.verts.new(q)
            vs.append(vm[k])
        if len(set(vs)) < 3:
            continue
        try:
            nf = bm.faces.new(vs)
        except ValueError:
            continue
        for l, (p, uv) in zip(nf.loops, f):
            l[uvl].uv = cel_uv(uv)
    novos.extend(vm.values())
boca = [f for f in rosto if max(p.z for p, _ in f) < 0.445]
olhos = [f for f in rosto if f not in boca]
zo = sum(p.z for f in olhos for p, _ in f) / max(1, sum(len(f) for f in olhos))
OLHO = float(os.environ.get("OLHO", "0.6"))
colar(olhos, lambda p: mathutils.Vector((p.x, p.y, zo + 0.004 + (p.z - zo) * OLHO + bz)), lambda uv: uv.copy())
colar(boca, lambda p: mathutils.Vector((p.x, p.y, p.z + bz + BOCA)), lambda uv: uv.copy())
todos = [p for f in bigode for p, _ in f]
cx = sum(p.x for p in todos) / len(todos); cz = sum(p.z for p in todos) / len(todos)
cel_b = P("bigode_grisalho")
def uvb(uv):
    return ((cel_b[0] + 0.5) / 16, 1 - (cel_b[1] + 0.45) / 4)
colar(bigode, lambda p: mathutils.Vector((cx + (p.x - cx) * EX, p.y - 0.004, cz + BZ + bz + (p.z - cz) * EZ)), uvb)
pesar(cabeca, bm, novos, "head")
bm.normal_update(); bm.to_mesh(cabeca.data); bm.free()

bm = bmesh.new(); bm.from_mesh(corpo.data); uvl = bm.loops.layers.uv.active
deform = bm.verts.layers.deform.verify()
for f in bm.faces:
    c = celula_da_face(f, uvl); osso = osso_da_face(corpo, f, deform)
    if c == (9, 2):
        mover_para(f, uvl, c, P("vermelho_camisa", True))
    elif c == (5, 2) and osso.startswith("arm"):
        mover_para(f, uvl, c, P("vermelho_camisa", True))
    elif c == (5, 2) and osso == "torso":
        mover_para(f, uvl, c, P("jeans", True))
    elif c == (5, 2):
        mover_para(f, uvl, c, (11, 3))
    elif c == (1, 2) and osso == "torso":
        mover_para(f, uvl, c, P("jeans", True))
    elif c == (1, 2) and osso.startswith("leg"):
        mover_para(f, uvl, c, (3, 2))
    elif c == (3, 3) and osso == "torso":
        mover_para(f, uvl, c, (13, 3))
novos = []
def peca(centro, tam, cel, bisel=0.0, t=0.5):
    vs, fs = caixa(bm, mathutils.Vector((centro[0], centro[1], centro[2] + bz)), tam, bisel=bisel)
    pintar(fs, uvl, cel, t); novos.extend(vs)
    return fs
YF = float(os.environ.get("YF", "-0.112"))
peca((0, YF - 0.007, 0.282), (0.16, 0.012, 0.11), P("jeans"), bisel=0.003)
peca((0, YF - 0.0145, 0.268), (0.075, 0.004, 0.045), P("jeans", True), t=0.15, bisel=0.002)
peca((0, -0.124, 0.229), (0.30, 0.03, 0.022), P("jeans", True), t=0.3, bisel=0.003)
SENT = bz < -0.05
colo = []
def peca_colo(centro, tam, cel, bisel=0.0, t=0.5):
    vs, fs = caixa(bm, mathutils.Vector((centro[0], centro[1], centro[2] + bz)), tam, bisel=bisel)
    pintar(fs, uvl, cel, t); colo.extend(vs)
    return fs
if SENT:
    pass
else:
    peca((0, -0.134, 0.17), (0.30, 0.012, 0.12), P("jeans"), bisel=0.003)
    peca((-0.055, -0.1415, 0.165), (0.09, 0.004, 0.06), P("jeans", True), t=0.15, bisel=0.002)
    peca((0.055, -0.1415, 0.165), (0.09, 0.004, 0.06), P("jeans", True), t=0.15, bisel=0.002)
    fs = peca((0.165, -0.136, 0.15), (0.06, 0.012, 0.13), P("xadrez"), bisel=0.003)
    pintar_area(fs, uvl, P("xadrez"), (0.135, 0.195), (0.085, 0.215))
    fs = peca((0.165, -0.136, 0.222), (0.064, 0.022, 0.02), P("xadrez"), bisel=0.004)
    pintar_area(fs, uvl, P("xadrez"), (0.133, 0.197), (0.21, 0.235))
for lado in (1, -1):
    peca((0.07 * lado, YF - 0.011, 0.33), (0.022, 0.008, 0.016), (14, 3), bisel=0.002)
pesar(corpo, bm, novos, "torso")
pesar_pernas(corpo, bm, colo)
bm.normal_update(); bm.to_mesh(corpo.data); bm.free()

print("TRIS corpo", tris(corpo), "cabeca", tris(cabeca))
arm.name = os.path.basename(SAIDA)[:-4]
exportar(SAIDA, arm)
bpy.ops.wm.save_as_mainfile(filepath=SAIDA[:-4] + ".blend")
