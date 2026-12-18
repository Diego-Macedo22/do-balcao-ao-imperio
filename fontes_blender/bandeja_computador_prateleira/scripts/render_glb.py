import bpy, sys, os, math, json
from mathutils import Vector

args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]
glb_dir, out_dir = args[0], args[1]
nomes = args[2].split(',') if len(args) > 2 and args[2] else None
vista = args[3] if len(args) > 3 else 'tres_quartos'
os.makedirs(out_dir, exist_ok=True)


def cena():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    sc.cycles.samples = 48
    sc.cycles.use_denoising = True
    sc.render.resolution_x = 700
    sc.render.resolution_y = 700
    sc.render.film_transparent = False
    sc.view_settings.view_transform = 'AgX'
    sc.view_settings.look = 'AgX - Medium High Contrast'
    w = bpy.data.worlds.new('w')
    sc.world = w
    w.use_nodes = True
    bg = w.node_tree.nodes['Background']
    bg.inputs[0].default_value = (0.78, 0.74, 0.68, 1)
    bg.inputs[1].default_value = 0.9
    return sc


for f in sorted(os.listdir(glb_dir)):
    if not f.endswith('.glb'):
        continue
    n = f[:-4]
    if nomes and n not in nomes:
        continue
    sc = cena()
    bpy.ops.import_scene.gltf(filepath=os.path.join(glb_dir, f))
    obs = [o for o in sc.objects if o.type == 'MESH']
    mn = Vector((1e9, 1e9, 1e9))
    mx = -mn
    for o in obs:
        for c in o.bound_box:
            p = o.matrix_world @ Vector(c)
            mn = Vector(map(min, mn, p))
            mx = Vector(map(max, mx, p))
    ctr = (mn + mx) / 2
    size = (mx - mn).length
    bpy.ops.mesh.primitive_plane_add(size=max(6, size * 4), location=(ctr.x, ctr.y, mn.z))
    chao = sc.objects[-1] if sc.objects[-1].type == 'MESH' else bpy.context.active_object
    mat = bpy.data.materials.new('chao')
    mat.use_nodes = True
    mat.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (0.62, 0.56, 0.5, 1)
    mat.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = 0.8
    bpy.context.active_object.data.materials.append(mat)
    cd = bpy.data.cameras.new('cam')
    cd.lens = 50
    cam = bpy.data.objects.new('cam', cd)
    sc.collection.objects.link(cam)
    sc.camera = cam
    if vista == 'frente':
        d = Vector((0, -1, 0.12)).normalized()
    elif vista == 'lado':
        d = Vector((1, 0, 0.12)).normalized()
    elif vista == 'tras':
        d = Vector((0.3, 1, 0.3)).normalized()
    else:
        d = Vector((0.65, -1, 0.55)).normalized()
    dist = size * 1.55 + 0.1
    cam.location = ctr + d * dist
    cam.rotation_euler = (ctr - cam.location).to_track_quat('-Z', 'Y').to_euler()
    for nm, loc, e, s in (('key', (2.5, -3, 4), 900, 2.5), ('fill', (-3.5, -2, 2.5), 300, 3), ('rim', (0, 4, 3), 400, 2)):
        ld = bpy.data.lights.new(nm, 'AREA')
        ld.energy = e * max(0.4, size / 1.5) ** 2
        ld.size = s
        lo = bpy.data.objects.new(nm, ld)
        sc.collection.objects.link(lo)
        lo.location = ctr + Vector(loc) * max(0.5, size / 1.5)
        lo.rotation_euler = (ctr - lo.location).to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = os.path.join(out_dir, f'{n}_{vista}.png')
    bpy.ops.render.render(write_still=True)
    print('RENDER', n, flush=True)
