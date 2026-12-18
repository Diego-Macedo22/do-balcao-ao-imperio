import bpy, sys
from mathutils import Vector
p = sys.argv[sys.argv.index('--')+1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=p)
for o in bpy.data.objects:
    if o.type=='MESH':
        cs=[o.matrix_world@Vector(c) for c in o.bound_box]
        print(o.name,'org',[round(x,3) for x in o.matrix_world.translation],'min',[round(min(c[i] for c in cs),3) for i in range(3)],'max',[round(max(c[i] for c in cs),3) for i in range(3)])
    else:
        print(o.name,o.type,[round(x,3) for x in o.matrix_world.translation])
