import bpy, sys, math
from mathutils import Vector
a = sys.argv[sys.argv.index('--') + 1:]
glb, out, modo = a[0], a[1], a[2]
res = int(a[3]) if len(a) > 3 else 1200
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = 'CYCLES'
sc.cycles.samples = int(__import__("os").environ.get("AMOSTRAS", "48"))
sc.cycles.use_denoising = True
sc.render.resolution_x = res
sc.render.resolution_y = int(res * 0.75)
sc.view_settings.view_transform = 'Standard'
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.66, 0.8, 0.93, 1)
w.node_tree.nodes['Background'].inputs[1].default_value = 0.7
bpy.ops.import_scene.gltf(filepath=glb)
sd = bpy.data.lights.new('sol', 'SUN'); sd.energy = 3.0; sd.angle = 0.08
so = bpy.data.objects.new('sol', sd); sc.collection.objects.link(so)
so.rotation_euler = (math.radians(45), 0, math.radians(-30))
cd = bpy.data.cameras.new('cam'); cam = bpy.data.objects.new('cam', cd); sc.collection.objects.link(cam); sc.camera = cam
cd.clip_end = 5000
if modo == 'geral':
    alvo = Vector((0, -380, 0)); cd.lens = 32
    cam.location = alvo + Vector((60, -640, 560))
elif modo == 'orla':
    alvo = Vector((-120, 10, 5)); cd.lens = 38
    cam.location = alvo + Vector((150, 150, 80))
elif modo == 'topo':
    cd.type = 'ORTHO'; cd.ortho_scale = 960
    sc.render.resolution_y = res
    alvo = Vector((0, -395, 0))
    cam.location = alvo + Vector((0, -0.01, 900))
else:
    x, y = float(a[4]), float(a[5])
    f = float(a[6]) if len(a) > 6 else 1.0
    alvo = Vector((x, y, 6 * f)); cd.lens = 35
    cam.location = alvo + Vector((55, -75, 60)) * f
cam.rotation_euler = (alvo - cam.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
