"""Prévia no clima da antes_depois da chapa: fundo bege, luz macia, 3/4 de frente.
python3 render.py <saida.png> <glb> [vista] [tam]"""
import bpy, sys, math
from mathutils import Vector

saida, glb = sys.argv[1], sys.argv[2]
vista = sys.argv[3] if len(sys.argv) > 3 else 'tq'
tam = int(sys.argv[4]) if len(sys.argv) > 4 else 800
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = 'CYCLES'
sc.cycles.device = 'CPU'
sc.cycles.samples = 64
sc.cycles.use_denoising = True
sc.render.resolution_x = tam
sc.render.resolution_y = tam
sc.view_settings.view_transform = 'AgX'
sc.view_settings.look = 'AgX - Base Contrast'
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.55, 0.44, 0.34, 1)
w.node_tree.nodes['Background'].inputs[1].default_value = 0.55
bpy.ops.import_scene.gltf(filepath=glb)
obs = [o for o in sc.objects if o.type == 'MESH']
mn = Vector((1e9,) * 3); mx = -mn
for o in obs:
    for c in o.bound_box:
        p = o.matrix_world @ Vector(c)
        mn = Vector(map(min, mn, p)); mx = Vector(map(max, mx, p))
ctr = (mn + mx) / 2
size = (mx - mn).length
bpy.ops.mesh.primitive_plane_add(size=40, location=(0, 0, mn.z))
m = bpy.data.materials.new('chao'); m.use_nodes = True
b = m.node_tree.nodes['Principled BSDF']
b.inputs['Base Color'].default_value = (0.52, 0.40, 0.29, 1); b.inputs['Roughness'].default_value = .9
bpy.context.active_object.data.materials.append(m)
cd = bpy.data.cameras.new('cam'); cd.lens = 55
cam = bpy.data.objects.new('cam', cd); sc.collection.objects.link(cam); sc.camera = cam
d = {'tq': Vector((.62, -1, .62)), 'frente': Vector((0, -1, .3)), 'lado': Vector((1, -.15, .35)), 'cima': Vector((.2, -.6, 1.4))}[vista].normalized()
alvo = ctr.copy()
cam.location = alvo + d * (size * 1.75 + .15)
cam.rotation_euler = (alvo - cam.location).to_track_quat('-Z', 'Y').to_euler()
for nm, loc, e, s, cor in (('key', (-2.2, -2.6, 3.6), 650, 3.0, (1, .95, .88)), ('fill', (3, -2, 1.6), 220, 4, (1, .93, .85)), ('rim', (1, 3.5, 3), 260, 2.5, (1, 1, 1))):
    ld = bpy.data.lights.new(nm, 'AREA'); ld.energy = e * max(.5, size / 1.6) ** 2; ld.size = s; ld.color = cor
    lo = bpy.data.objects.new(nm, ld); sc.collection.objects.link(lo)
    lo.location = ctr + Vector(loc) * max(.6, size / 1.6)
    lo.rotation_euler = (ctr - lo.location).to_track_quat('-Z', 'Y').to_euler()
sc.render.filepath = saida
bpy.ops.render.render(write_still=True)
print('RENDER', saida)
