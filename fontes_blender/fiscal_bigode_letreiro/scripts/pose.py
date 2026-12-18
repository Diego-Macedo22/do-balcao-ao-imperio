import bpy, sys, math, mathutils
args = sys.argv[sys.argv.index("--")+1:]
saida, arq = args[0], args[1]
acoes = args[2:]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
bpy.ops.import_scene.gltf(filepath=arq)
for o in [o for o in bpy.data.objects if o.name.startswith("Icosphere")]: bpy.data.objects.remove(o)
arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
cam_d = bpy.data.cameras.new("c"); cam_d.type = 'ORTHO'; import os
ESC=float(os.environ.get('ESC','2.6')); CZ=float(os.environ.get('CZ','0.75')); cam_d.ortho_scale = ESC
cam = bpy.data.objects.new("c", cam_d); sc.collection.objects.link(cam); sc.camera = cam
sun = bpy.data.lights.new("s",'SUN'); sun.energy = 3.5
so = bpy.data.objects.new("s", sun); so.rotation_euler = (math.radians(45),0,math.radians(25)); sc.collection.objects.link(so)
w = bpy.data.worlds.new("w"); w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value=(0.85,0.88,0.92,1); w.node_tree.nodes["Background"].inputs[1].default_value=0.9
sc.world = w
sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.device='CPU'
sc.view_settings.view_transform = 'Standard'
sc.render.resolution_x = 900; sc.render.resolution_y = 900
import os
paineis = []
for spec in acoes:
    nome, quadro, ang = spec.split(':')
    act = bpy.data.actions.get(nome)
    arm.animation_data_create(); arm.animation_data.action = act
    try:
        arm.animation_data.action_slot = act.slots[0]
    except Exception: pass
    sc.frame_set(int(float(quadro)*(act.frame_range[1]-act.frame_range[0]) + act.frame_range[0]))
    a = math.radians(float(ang)); d = 10
    ctr = mathutils.Vector((0,0,CZ))
    cam.location = ctr + mathutils.Vector((math.sin(a)*d, -math.cos(a)*d, float(os.environ.get('CH','1.8'))))
    cam.rotation_euler = (ctr - cam.location).to_track_quat('-Z','Y').to_euler()
    f = f"/tmp/pose_{len(paineis)}.png"; sc.render.filepath = f
    bpy.ops.render.render(write_still=True); paineis.append(f)
from PIL import Image
ims = [Image.open(p) for p in paineis]
W = sum(i.width for i in ims); out = Image.new("RGB", (W, ims[0].height))
x = 0
for i in ims: out.paste(i, (x, 0)); x += i.width
out.save(saida)
