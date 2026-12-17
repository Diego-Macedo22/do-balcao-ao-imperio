import bpy, sys
a = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.open_mainfile(filepath=a[0])
obs = [o for o in bpy.data.collections['Cidade_longe'].objects]
bpy.ops.object.select_all(action='DESELECT')
for o in obs:
    o.hide_set(False)
    o.hide_render = False
    o.select_set(True)
bpy.context.view_layer.objects.active = obs[0]
bpy.ops.export_scene.gltf(filepath=a[1], export_format='GLB', use_selection=True, export_apply=True, export_yup=True, export_image_format='JPEG', export_jpeg_quality=85, export_extras=True)
print('N', len(obs))
