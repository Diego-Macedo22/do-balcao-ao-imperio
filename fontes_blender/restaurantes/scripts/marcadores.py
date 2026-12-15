import bpy, sys, json
args = sys.argv[sys.argv.index('--')+1:]
src, dst, pontos = args[0], args[1], json.loads(args[2])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
for nome, pos in pontos.items():
    e = bpy.data.objects.new(nome, None)
    e.empty_display_type = 'PLAIN_AXES'; e.empty_display_size = 0.03
    e.location = pos
    bpy.context.scene.collection.objects.link(e)
for x in bpy.context.scene.objects: x.select_set(True)
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', use_selection=True, export_apply=True, export_yup=True,
                          export_image_format='AUTO', export_extras=False, export_cameras=False, export_lights=False)
