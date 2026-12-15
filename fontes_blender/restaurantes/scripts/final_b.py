import sys, os, math, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector, Matrix

FIN = '/home/user/bw/final'
GLB = f'{FIN}/glb'
os.makedirs(GLB, exist_ok=True)
ONLY = os.environ.get('ONLY')


def bsdf_of(m):
    if not m or not m.use_nodes:
        return None
    for n in m.node_tree.nodes:
        if n.type == 'BSDF_PRINCIPLED':
            return n
    return None


def needs_bake(m):
    b = bsdf_of(m)
    if b is None:
        return False
    for k in ('Base Color', 'Roughness', 'Metallic', 'Normal', 'Coat Weight'):
        if b.inputs[k].is_linked:
            return True
    if b.inputs['Emission Color'].is_linked:
        return True
    return False


def select_only(objs, active=None):
    bpy.context.view_layer.update()
    for o in list(bpy.context.view_layer.objects):
        if o is not None:
            o.select_set(False)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = active or (objs[0] if objs else None)


def flatten_item(c, root):
    vlo = bpy.context.view_layer.objects
    insts = [o for o in c.all_objects if o.type == 'EMPTY' and o.instance_type == 'COLLECTION' and o.instance_collection]
    if insts:
        select_only(insts)
        bpy.ops.object.duplicates_make_real(use_base_parent=False, use_hierarchy=False)
        for o in insts:
            bpy.data.objects.remove(o)
        bpy.context.view_layer.update()
    meshes = [o for o in c.all_objects if o.type in ('MESH', 'CURVE', 'FONT') and o.name in vlo]
    if not meshes:
        return None
    select_only(meshes)
    bpy.ops.object.make_single_user(object=True, obdata=True, material=False)
    bpy.ops.object.convert(target='MESH')
    meshes = [o for o in c.all_objects if o.type == 'MESH' and o.name in vlo]
    for o in meshes:
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw
    for o in meshes:
        if 'UVMap' not in o.data.uv_layers:
            o.data.uv_layers.new(name='UVMap')
        for uv in list(o.data.uv_layers):
            if uv.name != 'UVMap':
                o.data.uv_layers.remove(uv)
        if 'Col' not in o.data.color_attributes:
            a = o.data.color_attributes.new('Col', 'BYTE_COLOR', 'CORNER')
            for v in a.data:
                v.color = (1, 1, 1, 1)
        for ca in list(o.data.color_attributes):
            if ca.name != 'Col':
                o.data.color_attributes.remove(ca)
    select_only(meshes, meshes[0])
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    select_only([ob])
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    rl = root.matrix_world.translation.copy()
    ob.data.transform(Matrix.Translation(-rl))
    ob.location = rl
    nm = root.name
    root.name = nm + '_raiz'
    ob.name = nm
    ob.data.name = nm
    return ob


def bake_item(ob):
    me = ob.data
    nf = len(me.polygons)
    dims = ob.dimensions
    big = max(dims)
    S = 512 if big < 0.4 else (1024 if big < 2.2 and nf < 60000 else 2048)
    orig = [s.material for s in ob.material_slots]
    todo = [m for m in set(orig) if needs_bake(m)]
    if not todo:
        return
    bake_uv = me.uv_layers.new(name='BakeUV')
    me.uv_layers['UVMap'].active_render = True
    me.uv_layers.active = bake_uv
    select_only([ob])
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004, area_weight=0.0)
    bpy.ops.object.mode_set(mode='OBJECT')
    ci = bpy.data.images.new(f'{ob.name}_cor', S, S, alpha=False)
    ri = bpy.data.images.new(f'{ob.name}_rugosidade', S, S, alpha=False)
    ri.colorspace_settings.name = 'Non-Color'
    copies = {}
    for i, s in enumerate(ob.material_slots):
        m = s.material
        if m is None:
            continue
        if m not in copies:
            mc = m.copy()
            nt = mc.node_tree
            uvn = nt.nodes.new('ShaderNodeUVMap')
            uvn.uv_map = 'BakeUV'
            a = nt.nodes.new('ShaderNodeTexImage')
            a.image = ci
            b = nt.nodes.new('ShaderNodeTexImage')
            b.image = ri
            nt.links.new(uvn.outputs[0], a.inputs[0])
            nt.links.new(uvn.outputs[0], b.inputs[0])
            mc['_a'] = a.name
            mc['_b'] = b.name
            copies[m] = mc
        s.material = copies[m]
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 1
    sc.cycles.use_denoising = False
    sc.render.bake.margin = 6
    sc.render.bake.use_clear = True
    sc.render.bake.target = 'IMAGE_TEXTURES'
    for key, kind in (('_a', 'DIFFUSE'), ('_b', 'ROUGHNESS')):
        for mc in copies.values():
            nt = mc.node_tree
            nt.nodes.active = nt.nodes[mc[key]]
        select_only([ob])
        if kind == 'DIFFUSE':
            bpy.ops.object.bake(type='DIFFUSE', pass_filter={'COLOR'}, margin=6)
        else:
            bpy.ops.object.bake(type='ROUGHNESS', margin=6)
    ci.pack()
    ri.pack()
    baked = {}
    for i, s in enumerate(ob.material_slots):
        o_m = orig[i]
        if o_m is None:
            continue
        if o_m in todo:
            if o_m not in baked:
                bm = bpy.data.materials.new(f'{ob.name}__{o_m.name}')
                bm.use_nodes = True
                nt = bm.node_tree
                p = nt.nodes.get('Principled BSDF')
                uvn = nt.nodes.new('ShaderNodeUVMap')
                uvn.uv_map = 'BakeUV'
                a = nt.nodes.new('ShaderNodeTexImage')
                a.image = ci
                b = nt.nodes.new('ShaderNodeTexImage')
                b.image = ri
                nt.links.new(uvn.outputs[0], a.inputs[0])
                nt.links.new(uvn.outputs[0], b.inputs[0])
                nt.links.new(a.outputs['Color'], p.inputs['Base Color'])
                nt.links.new(b.outputs['Color'], p.inputs['Roughness'])
                ob_ = bsdf_of(o_m)
                if not ob_.inputs['Metallic'].is_linked:
                    p.inputs['Metallic'].default_value = ob_.inputs['Metallic'].default_value
                if ob_.inputs['Emission Strength'].default_value > 0 and ob_.inputs['Emission Color'].is_linked:
                    nt.links.new(a.outputs['Color'], p.inputs['Emission Color'])
                    p.inputs['Emission Strength'].default_value = ob_.inputs['Emission Strength'].default_value
                baked[o_m] = bm
            s.material = baked[o_m]
        else:
            s.material = o_m
    for mc in copies.values():
        bpy.data.materials.remove(mc)
    me.uv_layers.remove(me.uv_layers['UVMap'])
    me.uv_layers['BakeUV'].active = True
    me.uv_layers['BakeUV'].active_render = True


def export_ref(idx):
    itens = bpy.data.collections[f'Itens {idx}']
    out = []
    for c in list(itens.children):
        roots = [o for o in c.objects if o.get('item')]
        if not roots:
            continue
        root = roots[0]
        t = time.time()
        ob = flatten_item(c, root)
        if ob is None:
            continue
        bake_item(ob)
        ob['label'] = root['label']
        ob.location.y = 0.0
        bpy.data.objects.remove(root)
        out.append(ob)
        print('baked', ob.name, len(ob.data.polygons), round(time.time() - t, 1), flush=True)
    select_only(out)
    path = f'{GLB}/foto{idx}_itens.glb'
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_apply=True, export_yup=True,
                              export_extras=True, export_image_format='AUTO')
    print('exported', path, os.path.getsize(path), flush=True)


if __name__ == '__main__':
    bpy.ops.wm.open_mainfile(filepath=f'{FIN}/modelos_restaurantes.blend')
    which = [int(x) for x in ONLY.split(',')] if ONLY else range(1, 8)
    for idx in which:
        export_ref(idx)
