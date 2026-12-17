import bpy, sys, json, glob, os
from mathutils import Vector
out = {}
for p in sys.argv[sys.argv.index('--') + 1:]:
    for f in sorted(glob.glob(p)):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=f)
        mn = Vector((1e9,) * 3); mx = -mn
        tri = 0
        for o in bpy.context.scene.objects:
            if o.type == 'MESH':
                for c in o.bound_box:
                    q = o.matrix_world @ Vector(c)
                    mn = Vector(map(min, mn, q)); mx = Vector(map(max, mx, q))
                tri += sum(len(pl.vertices) - 2 for pl in o.data.polygons)
        out[os.path.basename(f)[:-4]] = {'arquivo': f, 'min': list(mn), 'max': list(mx), 'tri': tri}
json.dump(out, open('/home/user/cid/out/bounds.json', 'w'), indent=1)
