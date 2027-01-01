import sys, json, math, pathlib
import bpy
from mathutils import Vector, Matrix
A = json.loads(sys.argv[1])
G = str(pathlib.Path(__file__).resolve().parents[2] / "assets/modelos/oficina") + "/"
bpy.ops.wm.read_factory_settings(use_empty=True)
s = bpy.context.scene


def traz(f):
    a = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=G + f + ".glb")
    return [o for o in bpy.data.objects if o not in a]


def cor(h, a=1):
    return [((int(h[i:i + 2], 16) / 255 + .055) / 1.055) ** 2.4 if int(h[i:i + 2], 16) > 10 else 0 for i in (1, 3, 5)] + [a]


def tinge(m, h):
    nt = m.node_tree; b = nt.nodes["Principled BSDF"]; e = b.inputs["Base Color"]
    mixes = [n for n in nt.nodes if n.type == "MIX"]
    if e.links and not mixes:
        t = e.links[0].from_socket
        x = nt.nodes.new("ShaderNodeMix"); x.data_type = "RGBA"; x.blend_type = "MULTIPLY"; x.inputs[0].default_value = 1
        nt.links.new(t, x.inputs[7]); nt.links.new(x.outputs[2], e); x.inputs[6].default_value = cor(h)
    elif mixes:
        [i for i in mixes[0].inputs if i.type == "RGBA" and not i.links][0].default_value = cor(h)
    else:
        e.default_value = cor(h)


def vertice(objs):
    for o in objs:
        if o.type != "MESH" or not o.data.color_attributes: continue
        for sl in o.material_slots:
            m = sl.material; nt = m.node_tree
            if nt.nodes.get("vc"): continue
            e = nt.nodes["Principled BSDF"].inputs["Base Color"]; c = tuple(e.default_value); src = e.links[0].from_socket if e.links else None
            v = nt.nodes.new("ShaderNodeVertexColor"); v.name = "vc"; v.layer_name = o.data.color_attributes[0].name
            g = nt.nodes.new("ShaderNodeGamma"); g.inputs[1].default_value = 2.2; nt.links.new(v.outputs[0], g.inputs[0])
            x = nt.nodes.new("ShaderNodeMix"); x.data_type = "RGBA"; x.blend_type = "MULTIPLY"; x.inputs[0].default_value = 1
            x.inputs[6].default_value = c
            if src: nt.links.new(src, x.inputs[6])
            nt.links.new(g.outputs[0], x.inputs[7]); nt.links.new(x.outputs[2], e)


kit = {o.name: o for f in ("unhas_formatos", "unhas_enfeites") for o in traz(f)}
for o in kit.values(): o.hide_render = True
for it in A["itens"]:
    obs = traz(it["f"]); vertice(obs)
    r = bpy.data.objects.new("r", None); s.collection.objects.link(r)
    for o in obs:
        if o.parent is None: o.parent = r
    p = it.get("pos", [0, 0, 0]); r.location = (p[0], -p[2], p[1]); r.rotation_euler = [math.radians(x) for x in it.get("giro", [0, 0, 0])]; r.scale = [it.get("esc", 1)] * 3
    bpy.context.view_layer.update()
    for o in obs:
        if o.type == "MESH":
            for sl in o.material_slots:
                for fim, h in it.get("cores", {}).items():
                    if sl.material.name.split(".")[0].endswith(fim): tinge(sl.material, h)
    un = sorted([o for o in obs if o.name.startswith("unha_")], key=lambda o: o.name)
    for i, o in enumerate(un):
        forma = it.get("forma")
        if forma: o.data = kit["unha_" + forma].data
        dec = it.get("dec", [])
        if not dec: continue
        d = dec[i % len(dec)]
        def por(nome, h=None, m=Matrix(), fim=None):
            k = kit[nome].copy(); k.data = k.data.copy(); k.hide_render = False; k.parent = None; s.collection.objects.link(k); k.matrix_world = o.matrix_world @ m
            for sl in k.material_slots:
                sl.material = sl.material.copy()
                if h and (fim is None or fim in sl.material.name): tinge(sl.material, h)
        if d.get("esmalte"): por("esmalte_" + (forma or it["base"]), d["esmalte"])
        if d.get("ponta"): por("francesinha_" + (forma or it["base"]), d["ponta"])
        if d.get("arte"): por(d["arte"], d.get("cor"), Matrix.Translation((0, d.get("z", .52), .285)) @ Matrix.Diagonal((d.get("e", 1.1),) * 3 + (1,)), "pintura" if d["arte"] not in ("estrela", "bolinhas") else "detalhe")


def mat(n, c, r=.8):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = cor(c); b.inputs["Roughness"].default_value = r
    return m
bpy.ops.mesh.primitive_plane_add(size=6, location=(0, 0, -.0005)); bpy.context.object.data.materials.append(mat("chao", A.get("fundo", "#EFE6DB")))
if A.get("tapete"):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, -.0015)); o = bpy.context.object; o.scale = (1.0, .64, .003); o.data.materials.append(mat("t", "#4E8580"))
w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; b = w.node_tree.nodes["Background"]; b.inputs[0].default_value = (.86, .9, 1, 1); b.inputs[1].default_value = .55
k = A.get("luz", 1)
for p, e, t, c in (((-.6, .5, .9), 9, .45, (1, .95, .86)), ((.9, -.5, .7), 3.5, .8, (1, .9, .82))):
    l = bpy.data.lights.new("l", "AREA"); l.energy = e * k; l.size = t; l.color = c
    o = bpy.data.objects.new("l", l); o.location = [x * k ** .5 for x in p]; o.rotation_euler = (-Vector(p)).to_track_quat("-Z", "Y").to_euler(); s.collection.objects.link(o)
s.render.engine = "CYCLES"; s.cycles.samples = A.get("amostras", 32); s.cycles.use_denoising = True; s.view_settings.view_transform = "Standard"
for c in A["cam"]:
    d = bpy.data.cameras.new("c"); o = bpy.data.objects.new("c", d); s.collection.objects.link(o)
    P, T = c["de"], c["para"]; o.location = (P[0], -P[2], P[1]); d.clip_start = .01; d.sensor_fit = "VERTICAL"; d.angle = math.radians(c.get("fov", 30))
    o.rotation_euler = (0, 0, 0) if c.get("topo") else (Vector((T[0], -T[2], T[1])) - o.location).to_track_quat("-Z", "Y").to_euler()
    if c.get("cima"):
        z = (o.location - Vector((T[0], -T[2], T[1]))).normalized(); u = Vector((c["cima"][0], -c["cima"][2], c["cima"][1])); x = u.cross(z).normalized(); y = z.cross(x)
        o.rotation_euler = Matrix((x, y, z)).transposed().to_euler()
    s.render.resolution_x, s.render.resolution_y = c["t"]; s.camera = o; s.render.filepath = c["sai"]; bpy.ops.render.render(write_still=True)
