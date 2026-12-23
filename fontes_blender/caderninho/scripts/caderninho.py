"""Caderninho do fiado (fica no balcão, do lado do caixa): capa coral, folhas creme, espiral, etiqueta e lápis.
Um material só, cores numa paletinha de 8 quadros. Uso: python caderninho.py <saida.glb> <saida.blend>"""
import bpy, sys, math
from mathutils import Matrix, Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
CORES = ["D9534F", "FFF4DC", "8A4A2A", "F2B84B", "C9CED6", "4A3428", "F7D9A8", "B53F3B"]
img = bpy.data.images.new("caderninho_cor", 64, 8)
px = []
for y in range(8):
    for x in range(64):
        h = CORES[x // 8]
        px += [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)] + [1]
img.pixels = px; img.pack()
mat = bpy.data.materials.new("caderninho"); mat.use_nodes = True
b = mat.node_tree.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = 0.75
t = mat.node_tree.nodes.new("ShaderNodeTexImage"); t.image = img; t.interpolation = "Closest"
mat.node_tree.links.new(t.outputs[0], b.inputs["Base Color"])
partes = []
def pronto(o, cor, bisel=0.0):
    if bisel:
        m = o.modifiers.new("b", "BEVEL"); m.width = bisel; m.segments = 3; m.limit_method = "ANGLE"
        bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="b")
    uv = o.data.uv_layers.active or o.data.uv_layers.new()
    for d in uv.data: d.uv = ((cor + 0.5) / 8, 0.5)
    o.data.materials.clear(); o.data.materials.append(mat)
    for p in o.data.polygons: p.use_smooth = True
    partes.append(o)
def caixa(tam, pos, cor, bisel=0.004):
    bpy.ops.mesh.primitive_cube_add(size=1, location=pos); o = bpy.context.object
    o.scale = tam; bpy.ops.object.transform_apply(scale=True); pronto(o, cor, bisel); return o
def tubo(r, comp, pos, cor, rot=(0, 0, 0), r2=None, v=10):
    bpy.ops.mesh.primitive_cone_add(radius1=r, radius2=r if r2 is None else r2, depth=comp, vertices=v, location=pos, rotation=rot)
    pronto(bpy.context.object, cor)
L, A = 0.21, 0.27
caixa((L, A, 0.010), (0, 0, 0.006), 7)
caixa((L - 0.012, A - 0.014, 0.026), (0.003, 0, 0.023), 1, 0.003)
caixa((L, A, 0.010), (0, 0, 0.041), 0)
caixa((0.115, 0.07, 0.003), (0.01, 0.045, 0.0465), 6, 0.001)          # etiqueta
caixa((0.08, 0.006, 0.002), (0.01, 0.055, 0.0485), 5, 0.0)
caixa((0.06, 0.006, 0.002), (0.0, 0.037, 0.0485), 5, 0.0)
for i in range(8):                                                       # espiral
    bpy.ops.mesh.primitive_torus_add(major_radius=0.026, minor_radius=0.0035, major_segments=14, minor_segments=6,
        location=(-L / 2 + 0.004, -A / 2 + 0.03 + i * (A - 0.06) / 7, 0.025), rotation=(math.pi / 2, 0, 0))
    pronto(bpy.context.object, 4)
antes = len(partes)                                                      # lápis por cima
R = (math.pi / 2, 0, 0)
tubo(0.009, 0.15, (0, 0, 0), 3, R, v=6)
tubo(0.0092, 0.014, (0, 0.082, 0), 4, R)
tubo(0.0085, 0.014, (0, 0.096, 0), 0, R)
tubo(0.009, 0.024, (0, -0.087, 0), 6, R, 0.003, 6)
tubo(0.003, 0.008, (0, -0.103, 0), 5, R, 0.0005, 6)
M = Matrix.Translation((0.03, -0.055, 0.0555)) @ Matrix.Rotation(math.radians(62), 4, "Z")
for o in partes[antes:]: o.matrix_world = M @ o.matrix_world
bpy.ops.object.select_all(action="DESELECT")
for o in partes: o.select_set(True)
bpy.context.view_layer.objects.active = partes[0]
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.object.join(); o = bpy.context.object; o.name = "caderninho"
o.data.calc_loop_triangles(); print("TRIS", len(o.data.loop_triangles), "MAT", len(o.data.materials))
if len(sys.argv) > 2: bpy.ops.wm.save_as_mainfile(filepath=sys.argv[2])
bpy.ops.export_scene.gltf(filepath=sys.argv[1], export_format="GLB", export_apply=True)
