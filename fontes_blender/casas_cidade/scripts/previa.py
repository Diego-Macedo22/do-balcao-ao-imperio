import bpy, sys, os, importlib, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Vector
from lib import reset, collection, CTX
args = sys.argv[sys.argv.index('--') + 1:]
mod = importlib.import_module(args[0])
out = args[1]
reset()
CTX['bcol'] = collection('det')
nome, fn, orc, res = mod.ITENS[0]
root = fn()
sc = bpy.context.scene
sc.render.engine = 'BLENDER_EEVEE' if 'eevee' in args else 'CYCLES'
sc.cycles.samples = 16
sc.cycles.device = 'CPU'
sc.render.resolution_x = 900
sc.render.resolution_y = 700
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
w.node_tree.nodes['Background'].inputs[0].default_value = (0.7, 0.78, 0.9, 1)
w.node_tree.nodes['Background'].inputs[1].default_value = 0.7
sun = bpy.data.lights.new('s', 'SUN'); sun.energy = 3.5
so = bpy.data.objects.new('s', sun); sc.collection.objects.link(so); so.rotation_euler = (0.8, 0.2, 0.6)
dg = bpy.context.evaluated_depsgraph_get()
mn = Vector((1e9,)*3); mx = -mn
for o in sc.objects:
    if o.type == 'MESH':
        for c in o.bound_box:
            p = o.matrix_world @ Vector(c); mn = Vector(map(min, mn, p)); mx = Vector(map(max, mx, p))
ctr = (mn + mx) / 2; size = (mx - mn).length
cd = bpy.data.cameras.new('c'); cd.lens = 40
cam = bpy.data.objects.new('c', cd); sc.collection.objects.link(cam); sc.camera = cam
d = Vector((0.55, -1, 0.35)).normalized() if len(args) < 3 or args[2] != 'frente' else Vector((0, -1, 0.1)).normalized()
cam.location = ctr + d * size * 1.25
cam.rotation_euler = (ctr - cam.location).to_track_quat('-Z', 'Y').to_euler()
sc.view_settings.view_transform = 'Standard'
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
tri = 0
for o in sc.objects:
    if o.type == 'MESH' and not o.get('so_alto'):
        me = o.evaluated_get(dg).to_mesh(); tri += sum(len(p.vertices) - 2 for p in me.polygons)
print('TRI_CORPO', tri)
