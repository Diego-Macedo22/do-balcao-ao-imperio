import bpy, sys, mathutils
args = sys.argv[sys.argv.index("--")+1:]
for p in args:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=p)
    mn=[1e9]*3; mx=[-1e9]*3; tris=0; mats=set()
    for o in bpy.data.objects:
        if o.type=='MESH':
            for v in o.data.vertices:
                w=o.matrix_world@v.co
                for i in range(3): mn[i]=min(mn[i],w[i]); mx[i]=max(mx[i],w[i])
            o.data.calc_loop_triangles(); tris+=len(o.data.loop_triangles)
            for m in o.data.materials: mats.add(m.name if m else None)
    print(p.split('/')[-1], "min",[round(x,3) for x in mn],"max",[round(x,3) for x in mx],"tris",tris,"mats",mats,"objs",[(o.name,o.type) for o in bpy.data.objects])
