import bpy, sys, os, math
from mathutils import Vector
args = sys.argv[sys.argv.index('--') + 1:]
glb, out = args[0], args[1]
os.makedirs(out, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = 'CYCLES'
sc.cycles.device = 'CPU'
sc.cycles.samples = 24
sc.cycles.use_denoising = True
sc.render.resolution_x = 480
sc.render.resolution_y = 480
sc.view_settings.view_transform = 'AgX'
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.78, 0.74, 0.68, 1)
bpy.ops.import_scene.gltf(filepath=glb)
raiz = [o for o in sc.objects if o.name.startswith('vassoura')][0]
piv = bpy.data.objects.new('piv', None); sc.collection.objects.link(piv)
piv.location = (0, 0, 1.2)
raiz.parent = piv
raiz.location = (0, 0, -1.2)
bpy.ops.mesh.primitive_plane_add(size=6, location=(0, 0, 0))
m = bpy.data.materials.new('chao'); m.use_nodes = True
m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (0.62, 0.56, 0.5, 1)
bpy.context.active_object.data.materials.append(m)
cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.lens = 50
alvo = Vector((0, 0, 0.18))
cam.location = alvo + Vector((0.25, -1, 0.35)).normalized() * 1.2
cam.rotation_euler = (alvo - cam.location).to_track_quat('-Z', 'Y').to_euler()
for nm, loc, e in (('k', (2, -3, 4), 700), ('f', (-3, -2, 2), 250), ('r', (0, 3, 3), 300)):
    l = bpy.data.objects.new(nm, bpy.data.lights.new(nm, 'AREA')); l.data.energy = e; l.data.size = 2
    sc.collection.objects.link(l); l.location = Vector(loc); l.rotation_euler = (alvo - l.location).to_track_quat('-Z', 'Y').to_euler()
fases = [(0, 0), (0.07, 9), (0.12, 12), (0.2, -9), (0.28, -12), (0.35, 9), (0.42, 12), (0.5, -9), (0.58, -12), (0.66, -5), (0.74, 0)]
def ang(t):
    for (t0, a0), (t1, a1) in zip(fases, fases[1:]):
        if t0 <= t <= t1:
            u = (t - t0) / (t1 - t0)
            u = 0.5 - 0.5 * math.cos(math.pi * u)
            return a0 + (a1 - a0) * u
    return 0
for f in range(0, 23):
    sc.frame_set(f)
    piv.rotation_euler = (0, math.radians(ang(f / 30)), 0)
    sc.render.filepath = os.path.join(out, f'q{f:02d}.png')
    bpy.ops.render.render(write_still=True)
