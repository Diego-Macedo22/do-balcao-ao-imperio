import sys, os, bpy
src, out = sys.argv[1], sys.argv[2]
bpy.ops.wm.open_mainfile(filepath=src)
col = bpy.data.collections[(sys.argv[3] if len(sys.argv) > 3 else 'Padaria jogo')]
os.makedirs(out, exist_ok=True)
for ob in col.objects:
    if ob.type != 'MESH':
        continue
    base = ob.name.rsplit('.', 1)[0] if ob.name.endswith('.001') else ob.name
    o2 = bpy.data.objects.get(base)
    if o2 and o2 is not ob:
        o2.name = base + '_alto'
    ob.name = base
    bpy.ops.object.select_all(action='DESELECT')
    ob.hide_set(False); ob.hide_render = False
    ob.select_set(True); bpy.context.view_layer.objects.active = ob
    loc = ob.location.copy(); ob.location = (0, 0, 0)
    p = os.path.join(out, ob.name + '.glb')
    bpy.ops.export_scene.gltf(filepath=p, export_format='GLB', use_selection=True, export_apply=True,
                              export_yup=True, export_image_format='JPEG', export_jpeg_quality=88,
                              export_cameras=False, export_lights=False)
    ob.location = loc
    print(ob.name, os.path.getsize(p))

bpy.ops.wm.save_as_mainfile(filepath=src, compress=True)
