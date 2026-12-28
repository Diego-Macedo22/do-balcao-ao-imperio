import bpy, bmesh, math, mathutils, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pecas import *
import paleta_familia as pal
args = sys.argv[sys.argv.index("--") + 1:]
BASE, SAIDA, MAPA = args[0], args[1], args[2]

arm, corpo, cabeca = importar(BASE)
bz = base_z(arm)
trocar_imagem(MAPA, "familia_colormap")
P = lambda n, g=False: pal.celula(n, g)
BRANCO = (14, 3); ROSA_FLOR = (8, 1); VERDE = (8, 2)

def z(v):
    return v + bz

bm = bmesh.new(); bm.from_mesh(cabeca.data); uvl = bm.loops.layers.uv.active
oculos_sol = [f for f in bm.faces if celula_da_face(f, uvl) == (15, 2)]
vs_sol = {v for f in oculos_sol for v in f.verts}
bmesh.ops.delete(bm, geom=oculos_sol, context='FACES')
bmesh.ops.delete(bm, geom=[v for v in vs_sol if v.is_valid and not v.link_faces], context='VERTS')
for f in bm.faces:
    c = celula_da_face(f, uvl)
    if c == (1, 2):
        mover_para(f, uvl, c, (5, 2))
    elif c == (3, 3):
        mover_para(f, uvl, c, P("cabelo_branco", True))
novos = []
for lado in (1, -1):
    vs, fs = aro(bm, (0.074 * lado, -0.174, z(0.478)), 0.043, 0.054, 0.010)
    pintar(fs, uvl, P("tartaruga")); novos += vs
    vs, fs = caixa(bm, mathutils.Vector((0.152 * lado, -0.169, z(0.49))), (0.05, 0.009, 0.011))
    pintar(fs, uvl, P("tartaruga")); novos += vs
    vs, fs = caixa(bm, mathutils.Vector((0.176 * lado, -0.085, z(0.49))), (0.008, 0.17, 0.011))
    pintar(fs, uvl, P("tartaruga")); novos += vs
    vs, fs = bola(bm, mathutils.Vector((0.214 * lado, -0.005, z(0.43))), 0.016, seg=6, aneis=4)
    pintar(fs, uvl, P("dourado")); novos += vs
vs, fs = caixa(bm, mathutils.Vector((0, -0.171, z(0.492))), (0.044, 0.009, 0.011))
pintar(fs, uvl, P("tartaruga")); novos += vs
if os.environ.get("COQUE", "0") == "1":
    vs, fs = bola(bm, mathutils.Vector((0, 0.035, z(0.80))), 0.085, esc=(1, 1, 0.78), seg=10, aneis=6)
    pintar(fs, uvl, P("cabelo_branco", True), t=0.3); novos += vs
    vs, fs = caixa(bm, mathutils.Vector((0, 0.035, z(0.755))), (0.15, 0.13, 0.03), bisel=0.008)
    pintar(fs, uvl, P("cabelo_branco", True), t=0.45); novos += vs
pesar(cabeca, bm, novos, "head")
bm.normal_update(); bm.to_mesh(cabeca.data); bm.free()

bm = bmesh.new(); bm.from_mesh(corpo.data); uvl = bm.loops.layers.uv.active
mapa = {(1, 1): P("rosa_cardiga", True), (0, 2): (4, 2), (1, 2): (5, 2), (3, 3): P("saia_lilas", True), (15, 2): P("saia_lilas", True)}
for f in bm.faces:
    c = celula_da_face(f, uvl)
    if c == (5, 2):
        mover_para(f, uvl, c, (3, 2))
    elif c in mapa:
        mover_para(f, uvl, c, mapa[c])
novos = []
def peca(centro, tam, cel, bisel=0.0, t=0.5):
    vs, fs = caixa(bm, mathutils.Vector((centro[0], centro[1], z(centro[2]))), tam, bisel=bisel)
    pintar(fs, uvl, cel, t); novos.extend(vs)
peca((0, -0.090, 0.272), (0.14, 0.012, 0.094), P("creme_avental"), bisel=0.003)
for lado in (1, -1):
    peca((0.058 * lado, -0.088, 0.331), (0.016, 0.012, 0.028), P("creme_avental", True), t=0.2)
if bz < -0.05:
    peca((0, -0.092, 0.218), (0.33, 0.022, 0.02), P("creme_avental", True), t=0.6, bisel=0.003)
else:
    peca((0, -0.104, 0.218), (0.33, 0.046, 0.02), P("creme_avental", True), t=0.6, bisel=0.003)
SENT = bz < -0.05
colo = []
def peca_colo(centro, tam, cel, bisel=0.0, t=0.5):
    vs, fs = caixa(bm, mathutils.Vector((centro[0], centro[1], z(centro[2]))), tam, bisel=bisel)
    pintar(fs, uvl, cel, t); colo.extend(vs)
if SENT:
    flores = [(0.0, 0.285)]
else:
    peca((0, -0.130, 0.158), (0.27, 0.012, 0.11), P("creme_avental"), bisel=0.003)
    for i in range(9):
        peca((-0.12 + i * 0.03, -0.131, 0.099), (0.026, 0.013, 0.016), BRANCO)
    flores = [(-0.085, 0.175), (-0.02, 0.135), (0.05, 0.18), (0.095, 0.128), (-0.075, 0.118), (0.0, 0.285)]
for lado in (1, -1):
    peca((0.075 * lado, -0.097, 0.312), (0.022, 0.012, 0.01), BRANCO)
    peca((0.075 * lado, -0.097, 0.232), (0.022, 0.012, 0.01), BRANCO)
for i, (x, zz) in enumerate(flores):
    yy = -0.1375 if zz < 0.21 else -0.097
    peca((x, yy, zz), (0.024, 0.004, 0.024), P("rosa_cardiga") if i % 2 == 0 else P("saia_lilas"))
    peca((x + 0.016, yy, zz - 0.016), (0.014, 0.004, 0.009), VERDE)
peca((0, 0.128, 0.218), (0.05, 0.02, 0.03), P("creme_avental", True), bisel=0.004)
for lado in (1, -1):
    peca((0.035 * lado, 0.135, 0.2), (0.025, 0.012, 0.05), P("creme_avental", True), bisel=0.003)
pesar(corpo, bm, novos, "torso")
pesar_pernas(corpo, bm, colo)
bm.normal_update(); bm.to_mesh(corpo.data); bm.free()

print("TRIS corpo", tris(corpo), "cabeca", tris(cabeca))
arm.name = os.path.basename(SAIDA)[:-4]
exportar(SAIDA, arm)
bpy.ops.wm.save_as_mainfile(filepath=SAIDA[:-4] + ".blend")
