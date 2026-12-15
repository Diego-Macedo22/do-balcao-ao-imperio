import bpy, sys, math, mathutils
args = sys.argv[sys.argv.index('--')+1:]
out, a, b, rotulo = args[0], args[1], args[2], args[3] if len(args) > 3 else ''
bpy.ops.wm.read_factory_settings(use_empty=True)
objs = []
for i, f in enumerate((a, b)):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=f)
    novos = [o for o in bpy.data.objects if o not in antes]
    objs.append(novos)
dims = max(max(o.dimensions) for g in objs for o in g if o.type == 'MESH')
gap = dims * 1.15
yaw = math.radians(25)
direita = mathutils.Vector((math.cos(yaw), math.sin(yaw), 0))
for i, g in enumerate(objs):
    for o in g:
        if o.parent is None: o.location += direita * (i - 0.5) * gap
sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 24
sc.render.resolution_x = 1200; sc.render.resolution_y = 640
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.92, 0.9, 0.86, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 0.9
sun = bpy.data.objects.new('sol', bpy.data.lights.new('sol', 'SUN')); sc.collection.objects.link(sun)
sun.data.energy = 3.5; sun.rotation_euler = (math.radians(50), 0, math.radians(30))
cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = 'ORTHO'; cam.data.ortho_scale = gap * 2.15
h = max(o.dimensions.z for g in objs for o in g if o.type == 'MESH')
alvo = mathutils.Vector((0, 0, h / 2))
d = mathutils.Vector((math.sin(yaw), -math.cos(yaw), 0.42)).normalized()
cam.location = alvo + d * dims * 6
cam.rotation_euler = (alvo - cam.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
