import bpy, sys, math, mathutils, os
args = sys.argv[sys.argv.index("--")+1:]
saida, arq = args[0], args[1]; estados = args[2:]
from PIL import Image
R = math.radians
POSES = {
 "fechada": {},
 "aberta": {"tampa": ('X', -1.95)},
 "dobrando": {"aba_1": ('X', R(50)), "aba_2": ('Y', R(70)), "aba_3": ('X', R(-35)), "aba_4": ('Y', R(-20)), "tampa": ('X', R(-60))},
 "planificada": {"aba_1": ('X', R(90)), "aba_2": ('Y', R(90)), "aba_3": ('X', R(-90)), "aba_4": ('Y', R(-90)), "tampa": ('X', R(-90))},
}
paineis = []
for est in estados:
    nome, ang, elev = est.split('|')
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=arq)
    for o, (ax, a) in POSES[nome].items():
        ob = bpy.data.objects[o]; ob.rotation_mode = 'XYZ'
        e = list(ob.rotation_euler); e['XYZ'.index(ax)] = a; ob.rotation_euler = e
    bpy.context.view_layer.update()
    pts = [o.matrix_world @ mathutils.Vector(c) for o in bpy.data.objects if o.type == 'MESH' for c in o.bound_box]
    ctr = sum(pts, mathutils.Vector()) / len(pts)
    ext = max((p - ctr).length for p in pts)
    cam_d = bpy.data.cameras.new("c"); cam_d.type = 'ORTHO'; cam_d.ortho_scale = ext * 2.1
    cam = bpy.data.objects.new("c", cam_d); sc.collection.objects.link(cam); sc.camera = cam
    a = math.radians(float(ang)); el = math.radians(float(elev)); d = 5
    cam.location = ctr + mathutils.Vector((math.sin(a) * math.cos(el) * d, -math.cos(a) * math.cos(el) * d, math.sin(el) * d))
    cam.rotation_euler = (ctr - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sun = bpy.data.lights.new("s", 'SUN'); sun.energy = 2.2; sun.angle = 0.4
    so = bpy.data.objects.new("s", sun); so.rotation_euler = (math.radians(40), 0, math.radians(30)); sc.collection.objects.link(so)
    bpy.ops.mesh.primitive_plane_add(size=5, location=(0, 0, -0.0005)); pm = bpy.data.materials.new("chao"); pm.use_nodes = True; pm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.78, 0.74, 0.7, 1); bpy.context.object.data.materials.append(pm)
    w = bpy.data.worlds.new("w"); w.use_nodes = True
    bg = w.node_tree.nodes["Background"]; bg.inputs[0].default_value = (0.93, 0.9, 0.86, 1); bg.inputs[1].default_value = 1.0
    sc.world = w
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 16; sc.cycles.device = 'CPU'
    sc.view_settings.view_transform = 'Standard'
    sc.render.resolution_x = sc.render.resolution_y = int(os.environ.get("RES", "480"))
    f = f"/tmp/cx_{len(paineis)}.png"; sc.render.filepath = f
    bpy.ops.render.render(write_still=True); paineis.append(f)
ims = [Image.open(p) for p in paineis]
out = Image.new("RGB", (sum(i.width for i in ims), ims[0].height))
x = 0
for i in ims: out.paste(i, (x, 0)); x += i.width
out.save(saida)
