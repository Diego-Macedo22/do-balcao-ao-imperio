import bpy, sys, os, json
from mathutils import Vector
d = sys.argv[sys.argv.index('--') + 1]
res = []
for f in sorted(os.listdir(d)):
    if not f.endswith('.glb'):
        continue
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(d, f))
    obs = [o for o in bpy.context.scene.objects if o.type == 'MESH']
    tri = sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in obs)
    mats = {s.material.name for o in obs for s in o.material_slots if s.material}
    pts = [o.matrix_world @ Vector(c) for o in obs for c in o.bound_box]
    mn = Vector([min(p[i] for p in pts) for i in range(3)])
    mx = Vector([max(p[i] for p in pts) for i in range(3)])
    imgs = [(i.name, list(i.size)) for i in bpy.data.images]
    res.append({'arquivo': f, 'triangulos': tri, 'materiais': len(mats), 'medidas_m': [round(v, 2) for v in mx - mn],
                'base_z': round(mn.z, 3), 'centro_xy': [round((mn.x + mx.x) / 2, 2), round((mn.y + mx.y) / 2, 2)],
                'texturas': imgs, 'kb': os.path.getsize(os.path.join(d, f)) // 1024})
print('VALIDA', json.dumps(res, ensure_ascii=False))
