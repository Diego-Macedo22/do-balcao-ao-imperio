import bpy, bmesh, sys, os, json, math
from mathutils import Vector

args = sys.argv[sys.argv.index('--') + 1:]
OUT = args[0]
BND = json.load(open('/home/user/cid/out/bounds.json'))
tipos = [t for t in BND if not t.startswith(('arvore', 'palmeira'))]
if len(args) > 1:
    tipos = args[1].split(',')
os.makedirs(OUT, exist_ok=True)
rel = {}


def pct(vals, p):
    v = sorted(vals)
    return v[min(len(v) - 1, max(0, int(p * (len(v) - 1))))]


for tipo in tipos:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 4
    sc.cycles.device = 'CPU'
    bpy.ops.import_scene.gltf(filepath=BND[tipo]['arquivo'])
    alto = [o for o in sc.objects if o.type == 'MESH'][0]
    bpy.context.view_layer.update()
    vs = [alto.matrix_world @ v.co for v in alto.data.vertices]
    zmax = max(v.z for v in vs)
    corpo = [v for v in vs if 0.6 < v.z < zmax * 0.85] or vs
    x0, x1 = pct([v.x for v in corpo], 0.02), pct([v.x for v in corpo], 0.98)
    y0, y1 = pct([v.y for v in corpo], 0.02), pct([v.y for v in corpo], 0.98)
    casa = tipo.startswith('casa_') or tipo.startswith('loja_')
    bm = bmesh.new()
    if tipo.startswith('terreno'):
        x0, x1, y0, y1 = min(v.x for v in vs), max(v.x for v in vs), min(v.y for v in vs), max(v.y for v in vs)
        zt = 0.15
        q = [bm.verts.new(p) for p in ((x0, y0, zt), (x1, y0, zt), (x1, y1, zt), (x0, y1, zt))]
        bm.faces.new(q)
        px = 0
        sv = [v for v in vs if v.z > 1.9]
        sx0, sx1 = min(v.x for v in sv), max(v.x for v in sv)
        sy = sum(v.y for v in sv) / len(sv)
        szt = max(v.z for v in sv)
        p = [bm.verts.new(c) for c in ((sx0, sy - 0.1, 1.5), (sx1, sy - 0.1, 1.5), (sx1, sy - 0.1, szt), (sx0, sy - 0.1, szt))]
        bm.faces.new(p)
    else:
        zt = zmax
        zw = zmax
        if casa:
            topo = [v for v in vs if v.z > zmax * 0.97]
            zw = pct([v.z for v in vs if abs(v.y - y0) < 0.6], 0.6)
            zw = min(zw, zmax * 0.8)
        b = [bm.verts.new((x, y, 0.0)) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]
        t = [bm.verts.new((x, y, zw)) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((b[i], b[j], t[j], t[i]))
        if casa and zmax - zw > 0.5:
            xs = sorted(v.x for v in vs if v.z > zmax * 0.97)
            ys = sorted(v.y for v in vs if v.z > zmax * 0.97)
            ao_longo_x = (xs[-1] - xs[0]) >= (ys[-1] - ys[0])
            if ao_longo_x:
                c0 = bm.verts.new((x0, (y0 + y1) / 2, zmax)); c1 = bm.verts.new((x1, (y0 + y1) / 2, zmax))
                bm.faces.new((t[0], t[1], c1, c0)); bm.faces.new((t[2], t[3], c0, c1))
                bm.faces.new((t[1], t[2], c1)); bm.faces.new((t[3], t[0], c0))
            else:
                c0 = bm.verts.new(((x0 + x1) / 2, y0, zmax)); c1 = bm.verts.new(((x0 + x1) / 2, y1, zmax))
                bm.faces.new((t[1], t[2], c1, c0)); bm.faces.new((t[3], t[0], c0, c1))
                bm.faces.new((t[0], t[1], c0)); bm.faces.new((t[2], t[3], c1))
        else:
            bm.faces.new(t)
    cen = sum((v.co for v in bm.verts), Vector()) / len(bm.verts)
    cen.z = min(cen.z, 1.0)
    for f in bm.faces:
        f.normal_update()
        if f.normal.dot(f.calc_center_median() - cen) < 0:
            f.normal_flip()
    bmesh.ops.triangulate(bm, faces=bm.faces)
    me = bpy.data.meshes.new(tipo + '_mini')
    bm.to_mesh(me)
    bm.free()
    mini = bpy.data.objects.new(tipo + '_mini', me)
    sc.collection.objects.link(mini)
    res = 256 if (zmax > 12 or tipo.startswith('terreno')) else 128
    img = bpy.data.images.new(tipo + '_mini', res, res)
    m = bpy.data.materials.new(tipo + '_mini')
    m.use_nodes = True
    tn = m.node_tree.nodes.new('ShaderNodeTexImage')
    tn.image = img
    m.node_tree.links.new(tn.outputs['Color'], m.node_tree.nodes['Principled BSDF'].inputs['Base Color'])
    m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = 0.85
    me.materials.append(m)
    m.node_tree.nodes.active = tn
    bpy.ops.object.select_all(action='DESELECT')
    mini.select_set(True)
    bpy.context.view_layer.objects.active = mini
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(30), island_margin=0.02)
    bpy.ops.object.mode_set(mode='OBJECT')
    alto.select_set(True)
    mini.select_set(True)
    bpy.context.view_layer.objects.active = mini
    sc.render.bake.use_selected_to_active = True
    sc.render.bake.use_cage = False
    sc.render.bake.cage_extrusion = 4.0
    sc.render.bake.max_ray_distance = 0.0
    sc.render.bake.margin = 4
    bpy.ops.object.bake(type='DIFFUSE', pass_filter={'COLOR'})
    path = os.path.join(OUT, tipo + '_mini.png')
    img.filepath_raw = path
    img.file_format = 'PNG'
    img.save()
    import cv2, numpy as np
    a = cv2.imread(path)
    mk = (a.max(axis=2) < 14).astype(np.uint8) * 255
    a = cv2.inpaint(a, mk, 3, cv2.INPAINT_TELEA)
    cv2.imwrite(path, a)
    img.reload()
    bpy.data.objects.remove(alto)
    bpy.ops.object.select_all(action='DESELECT')
    mini.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, tipo + '_mini.glb'), export_format='GLB', use_selection=True,
                              export_yup=True, export_image_format='JPEG', export_jpeg_quality=88, export_cameras=False, export_lights=False)
    rel[tipo] = sum(len(p.vertices) - 2 for p in me.polygons)
    print('MINI', tipo, rel[tipo], flush=True)
json.dump(rel, open(os.path.join(OUT, 'relatorio_mini.json'), 'w'), indent=1)
