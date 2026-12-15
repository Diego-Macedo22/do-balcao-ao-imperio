import bpy, sys, os, math, mathutils, unicodedata, json
args = sys.argv[sys.argv.index('--')+1:]
src_dir, out_dir = args[0], args[1]
pastas = {1:'foto1_quiosque',2:'foto2_cafeteria',3:'foto3_jardim',4:'foto4_balcao_verde',5:'foto5_cafe_madeira',6:'foto6_diner',7:'foto7_fachada'}
girar = {'R6_Parede_Lambri': math.radians(90), 'R6_Quadro_Poster': math.radians(90)}
def slug(s):
    s = unicodedata.normalize('NFKD', s).encode('ascii','ignore').decode()
    return s.lower()
relatorio = []
for i, pasta in pastas.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(src_dir, f'foto{i}_itens.glb'))
    objs = [o for o in bpy.context.scene.objects if o.type == 'MESH' and o.parent is None]
    os.makedirs(os.path.join(out_dir, pasta), exist_ok=True)
    for o in objs:
        nome = slug(o.name.split('_', 1)[1])
        o.location = (0, 0, 0)
        o.rotation_mode = 'XYZ'
        o.rotation_euler = (0, 0, girar.get(o.name, 0))
        o.scale = (1, 1, 1)
        bpy.ops.object.select_all(action='DESELECT')
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        cs = [mathutils.Vector(c) for c in o.bound_box]
        mn = mathutils.Vector((min(c.x for c in cs), min(c.y for c in cs), min(c.z for c in cs)))
        mx = mathutils.Vector((max(c.x for c in cs), max(c.y for c in cs), max(c.z for c in cs)))
        base = mathutils.Vector(((mn.x+mx.x)/2, (mn.y+mx.y)/2, mn.z))
        o.data.transform(mathutils.Matrix.Translation(-base))
        o.data.update()
        o.name = nome
        o.data.name = nome
        limite = 512 if max(mx - mn) < 0.5 else 1024
        for slot in o.material_slots:
            m = slot.material
            if not m or not m.node_tree: continue
            for n in m.node_tree.nodes:
                if n.type == 'TEX_IMAGE' and n.image and max(n.image.size) > limite:
                    n.image.scale(limite, limite)
                    n.image.pack()
        tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
        path = os.path.join(out_dir, pasta, nome + '.glb')
        bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_apply=True,
                                  export_yup=True, export_image_format='AUTO', export_extras=False,
                                  export_cameras=False, export_lights=False)
        d = mx - mn
        relatorio.append({'pasta': pasta, 'item': nome, 'medidas_m': [round(d.x,3), round(d.y,3), round(d.z,3)],
                          'triangulos': tris, 'bytes': os.path.getsize(path)})
        print('ok', pasta, nome, tris, flush=True)
with open(os.path.join(out_dir, '..', 'relatorio.json'), 'w') as f:
    json.dump(relatorio, f, indent=1, ensure_ascii=False)
