import bpy, bmesh, math, mathutils, sys
sys.path.insert(0, "/home/user/fb/scripts")
from comum import *
import paleta
args = sys.argv[sys.argv.index("--") + 1:]
SAIDA = args[0]; EX = float(args[1]) if len(args) > 1 else 1.35; EZ = float(args[2]) if len(args) > 2 else 1.1

arm, corpo, cabeca = importar("/home/user/repo/assets/personagens/cliente_normal_7.glb")
bm = bmesh.new(); bm.from_mesh(cabeca.data); uvl = bm.loops.layers.uv.active
bigode = []
for f in bm.faces:
    c = f.calc_center_median()
    if celula_da_face(f, uvl) == (1, 2) and c.y < -0.155 and 0.385 < c.z < 0.46 and abs(c.x) < 0.07:
        bigode.append([(l.vert.co.copy(), l[uvl].uv.copy()) for l in f.loops])
bm.free()
print("BIGODE faces", len(bigode))

paleta.gerar("/home/user/repo/assets/personagens/vilao_colormap.png", "/home/user/fb/tex/seu_bigode_colormap.png", textos=False)
arm, corpo, cabeca = importar("/home/user/repo/assets/personagens/cliente_normal_18.glb")
trocar_imagem("/home/user/fb/tex/seu_bigode_colormap.png", "seu_bigode_colormap")

bm = bmesh.new(); bm.from_mesh(corpo.data)
uvl = bm.loops.layers.uv.active; deform = bm.verts.layers.deform.verify()
for f in bm.faces:
    osso = osso_da_face(corpo, f, deform); cel = celula_da_face(f, uvl)
    if cel == (7, 3) and (osso == "torso" or osso.startswith("arm")):
        mover_celula(f, uvl, -2, -2)
    elif cel == (15, 2):
        cor_chapada(f, uvl, "ouro_rival")
bm.to_mesh(corpo.data); bm.free()

bm = bmesh.new(); bm.from_mesh(cabeca.data)
uvl = bm.loops.layers.uv.active
boca = [f for f in bm.faces if celula_da_face(f, uvl) == (7, 3)]
for f in bm.faces:
    if celula_da_face(f, uvl) == (1, 2):
        mover_celula(f, uvl, 6, 1)
zs = [v.co.z for f in boca for v in f.verts if v.co.z < 0.45]
print("BOCA z", min(zs), max(zs))
todos = [p for f in bigode for p, _ in f]
cx = sum(p.x for p in todos) / len(todos); cz = sum(p.z for p in todos) / len(todos)
ymin = min(p.y for p in todos)
alvo_z = cz + 0.004
vm = {}
novas = []
for f in bigode:
    vs = []
    for p, uv in f:
        q = mathutils.Vector((cx + (p.x - cx) * EX, p.y - 0.003, alvo_z + (p.z - cz) * EZ))
        k = tuple(round(x, 5) for x in q)
        if k not in vm:
            vm[k] = bm.verts.new(q)
        vs.append(vm[k])
    try:
        nf = bm.faces.new(vs)
    except ValueError:
        continue
    for l, (p, uv) in zip(nf.loops, f):
        l[uvl].uv = (uv.x + 6 / 16, uv.y - 1 / 4)
    novas.append(nf)
deform = bm.verts.layers.deform.verify()
peso_unico(cabeca, bm, vm.values(), "head")
bm.normal_update()
bm.to_mesh(cabeca.data); bm.free()
from vilao import cara_de_vilao
cara_de_vilao(cabeca, boca=False)
print("TRIS corpo", tris(corpo), "cabeca", tris(cabeca))
arm.name = "seu_bigode"
exportar(SAIDA, arm)
bpy.ops.wm.save_as_mainfile(filepath=SAIDA.replace(".glb", ".blend"))
