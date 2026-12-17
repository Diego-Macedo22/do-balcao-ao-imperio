import bpy, sys, os, math
from mathutils import Vector

args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
glb, out = args[0], args[1]
vista = args[2] if len(args) > 2 else 'tres_quartos'
cinza = len(args) > 3 and args[3] == 'cinza'
res = int(args[4]) if len(args) > 4 else 800
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = 'CYCLES'
sc.cycles.device = 'CPU'
sc.cycles.samples = 40
sc.cycles.use_denoising = True
sc.render.resolution_x = res
sc.render.resolution_y = res
sc.view_settings.view_transform = 'Standard'
w = bpy.data.worlds.new('w')
sc.world = w
w.use_nodes = True
bg = w.node_tree.nodes['Background']
bg.inputs[0].default_value = (0.62, 0.72, 0.86, 1)
bg.inputs[1].default_value = 0.55
bpy.ops.import_scene.gltf(filepath=glb)
obs = [o for o in sc.objects if o.type == 'MESH']
if cinza:
    m = bpy.data.materials.new('cinza')
    m.use_nodes = True
    m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (0.55, 0.55, 0.55, 1)
    m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = 0.7
    for o in obs:
        for s in o.material_slots:
            s.material = m
mn = Vector((1e9, 1e9, 1e9))
mx = -mn
for o in obs:
    for c in o.bound_box:
        p = o.matrix_world @ Vector(c)
        mn = Vector(map(min, mn, p))
        mx = Vector(map(max, mx, p))
ctr = (mn + mx) / 2
size = (mx - mn).length
bpy.ops.mesh.primitive_plane_add(size=size * 6, location=(ctr.x, ctr.y, mn.z))
chao = bpy.context.active_object
cm = bpy.data.materials.new('chao')
cm.use_nodes = True
cm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (0.36, 0.42, 0.3, 1)
cm.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = 0.95
chao.data.materials.append(cm)
sd = bpy.data.lights.new('sol', 'SUN')
sd.energy = 3.2
sd.angle = 0.05
so = bpy.data.objects.new('sol', sd)
sc.collection.objects.link(so)
so.rotation_euler = (math.radians(50), 0, math.radians(-35))
cd = bpy.data.cameras.new('cam')
cd.lens = 50
cam = bpy.data.objects.new('cam', cd)
sc.collection.objects.link(cam)
sc.camera = cam
dirs = {'frente': (0, -1, 0.08), 'lado': (1, 0, 0.1), 'tras': (-0.5, 1, 0.3), 'tres_quartos': (0.7, -1, 0.45)}
d = Vector(dirs[vista]).normalized()
alvo = ctr.copy()
cam.location = alvo + d * size * 1.6
cam.rotation_euler = (alvo - cam.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
print('RENDER', out, flush=True)
