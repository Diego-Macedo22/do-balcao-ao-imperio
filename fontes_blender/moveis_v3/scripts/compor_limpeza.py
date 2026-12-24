import bpy, sys, math
from mathutils import Vector, Matrix
saida_glb = sys.argv[1]; sv, vass, balde = sys.argv[2:5]
bpy.ops.wm.read_factory_settings(use_empty=True)
def importar(p):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=p)
    return [o for o in bpy.data.objects if o not in antes]
if sv != "nada": importar(sv)
def caixa(obs):
    mn = Vector((1e9,)*3); mx = -mn
    for o in obs:
        if o.type != 'MESH': continue
        for c in o.bound_box:
            q = o.matrix_world @ Vector(c); mn = Vector(map(min, mn, q)); mx = Vector(map(max, mx, q))
    return mn, mx
def por(obs, base_xy, z0, tilt=0):
    raiz = bpy.data.objects.new('r', None); bpy.context.scene.collection.objects.link(raiz)
    for o in obs:
        if o.parent is None: o.parent = raiz
    bpy.context.view_layer.update()
    mn, mx = caixa(obs)
    c = (mn + mx) / 2
    raiz.location = (base_xy[0] - c.x, base_xy[1] - c.y, z0 - mn.z)
    bpy.context.view_layer.update()
    if tilt:
        raiz.rotation_euler = (tilt, 0, 0)
por(importar(vass), (-.32, .1), .0, -.12)
por(importar(balde), (.18, .02), .02)
bpy.ops.export_scene.gltf(filepath=saida_glb, export_format='GLB')
