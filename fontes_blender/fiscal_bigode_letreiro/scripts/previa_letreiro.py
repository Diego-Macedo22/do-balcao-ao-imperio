import bpy, math, mathutils, sys
args = sys.argv[sys.argv.index("--") + 1:]
saida = args[0]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
bpy.ops.import_scene.gltf(filepath="/home/user/repo/assets/modelos/cidade/pecas/rival_restaurante.glb")
if len(args) > 1:
    bpy.ops.import_scene.gltf(filepath=args[1])
    fonte = bpy.data.fonts.load("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf")
    for nome, txt, cor in (("texto_nome", "BIGODE LANCHES", (0.35, 0.16, 0.43, 1)), ("texto_placa", "PROMOÇÃO 2 POR 1!", (0.75, 0.22, 0.17, 1))):
        e = bpy.data.objects[nome]
        cu = bpy.data.curves.new(nome + "_t", 'FONT'); cu.body = txt; cu.font = fonte; cu.align_x = 'CENTER'; cu.align_y = 'CENTER'
        cu.size = 0.62 if nome == "texto_nome" else 0.34
        t = bpy.data.objects.new(nome + "_t", cu); sc.collection.objects.link(t)
        t.matrix_world = e.matrix_world.copy(); t.rotation_euler = (math.pi / 2, 0, 0); t.location = e.matrix_world.translation
        m = bpy.data.materials.new(nome); m.diffuse_color = cor; m.use_nodes = True; m.node_tree.nodes["Principled BSDF"].inputs[0].default_value = cor
        cu.materials.append(m)
cam_d = bpy.data.cameras.new("c"); cam = bpy.data.objects.new("c", cam_d); sc.collection.objects.link(cam); sc.camera = cam
cam_d.lens = 35
ang = float(args[2]) if len(args) > 2 else 0
alvo = mathutils.Vector((0, -5.5, 4.2))
d = 22
cam.location = alvo + mathutils.Vector((math.sin(math.radians(ang)) * d, -math.cos(math.radians(ang)) * d, -2.5))
cam.rotation_euler = (alvo - cam.location).to_track_quat('-Z', 'Y').to_euler()
sun = bpy.data.lights.new("s", 'SUN'); sun.energy = 3.5
so = bpy.data.objects.new("s", sun); so.rotation_euler = (math.radians(50), 0, math.radians(-30)); sc.collection.objects.link(so)
w = bpy.data.worlds.new("w"); w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (0.75, 0.85, 0.95, 1)
sc.world = w
sc.render.engine = 'CYCLES'; sc.cycles.samples = 32; sc.view_settings.view_transform = 'Standard'
sc.render.resolution_x = 1400; sc.render.resolution_y = 900; sc.render.filepath = saida
bpy.ops.render.render(write_still=True)
