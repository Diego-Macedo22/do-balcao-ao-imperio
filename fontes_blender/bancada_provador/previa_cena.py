import bpy, sys, math, mathutils, os
args = sys.argv[sys.argv.index("--")+1:]
saida, R = args[0], args[1]
angs = [float(a) for a in args[2].split(",")]
pers = args[3].split(",")
RES = int(os.environ.get("RES", "700"))
from PIL import Image

def importar(arq, pos=(0, 0, 0), rot=0.0):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=arq)
    novos = [o for o in bpy.data.objects if o not in antes]
    for o in [o for o in novos if o.name.startswith("Icosphere")]:
        bpy.data.objects.remove(o); novos.remove(o)
    raiz = [o for o in novos if o.parent is None]
    for o in raiz:
        o.location = mathutils.Vector(pos) + o.location
        o.rotation_mode = "XYZ"; o.rotation_euler.z += rot
    return novos

def sentado(arq, x, ygodotz, assento):
    novos = importar(arq)
    for o in novos:
        if o.parent is None:
            o.scale = (1.15, 1.15, 1.15); o.rotation_mode = "XYZ"; o.rotation_euler.z += math.pi
    bpy.context.view_layer.update()
    arm = [o for o in novos if o.type == 'ARMATURE'][0]
    act = bpy.data.actions.get("comendo") or [a for a in bpy.data.actions if "comendo" in a.name][-1]
    arm.animation_data_create(); arm.animation_data.action = act
    try: arm.animation_data.action_slot = act.slots[0]
    except Exception: pass
    bpy.context.scene.frame_set(int(act.frame_range[0]))
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    for o in novos:
        if o.type == 'MESH':
            ev = o.evaluated_get(dg); me = ev.to_mesh()
            pts += [o.matrix_world @ v.co for v in me.vertices]
            ev.to_mesh_clear()
    ys = sorted(p.y for p in pts); ymed = ys[len(ys) // 2]
    base = min(p.z for p in pts if p.y > ymed)
    costas = max(p.y for p in pts if p.z < base + .12)
    for o in novos:
        if o.parent is None:
            o.location = (x, -ygodotz + (costas - .12) * 0, assento - base + .01)
    return novos

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
importar(R + "/assets/modelos/loja/esportes/bancada_servico.glb")
P = R + "/assets/modelos/personagens/"
for x, nome in zip((-.55, .55), pers):
    importar(R + "/assets/modelos/loja/esportes/banqueta_servico.glb", (x, -.80, 0))
    sentado(P + nome + "_sentado.glb", x, .80, .466)
cam_d = bpy.data.cameras.new("c"); cam_d.type = 'ORTHO'; cam_d.ortho_scale = 2.6
cam = bpy.data.objects.new("c", cam_d); sc.collection.objects.link(cam); sc.camera = cam
sun = bpy.data.lights.new("s", 'SUN'); sun.energy = 3.2; sun.angle = .5
so = bpy.data.objects.new("s", sun); so.rotation_euler = (math.radians(45), 0, math.radians(30)); sc.collection.objects.link(so)
w = bpy.data.worlds.new("w"); w.use_nodes = True
bg = w.node_tree.nodes["Background"]; bg.inputs[0].default_value = (.93, .9, .86, 1)
sc.world = w
sc.render.engine = 'CYCLES'; sc.cycles.samples = int(os.environ.get("SAMP", "20")); sc.cycles.device = 'CPU'
sc.view_settings.view_transform = 'Standard'
sc.render.resolution_x = RES; sc.render.resolution_y = int(RES * .75)
paineis = []
ctr = mathutils.Vector((0, -.25, .62))
for a in angs:
    a = math.radians(a)
    cam.location = ctr + mathutils.Vector((math.sin(a) * 10, -math.cos(a) * 10, 4.5))
    cam.rotation_euler = (ctr - cam.location).to_track_quat('-Z', 'Y').to_euler()
    f = f"/tmp/cena_{len(paineis)}.png"; sc.render.filepath = f
    bpy.ops.render.render(write_still=True); paineis.append(f)
ims = [Image.open(p) for p in paineis]
out = Image.new("RGB", (sum(i.width for i in ims), ims[0].height))
x = 0
for i in ims: out.paste(i, (x, 0)); x += i.width
out.save(saida)
