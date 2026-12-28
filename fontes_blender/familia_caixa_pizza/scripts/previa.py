import bpy, sys, math, mathutils, os
args = sys.argv[sys.argv.index("--")+1:]
saida = args[0]; specs = args[1:]   # arq.glb|acao|quadro|angulo
ESC=float(os.environ.get('ESC','1.0')); CZ=float(os.environ.get('CZ','0.4')); CH=float(os.environ.get('CH','1.5')); RES=int(os.environ.get('RES','600'))
from PIL import Image
paineis=[]
for spec in specs:
    arq, acao, quadro, ang = spec.split('|')
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    bpy.ops.import_scene.gltf(filepath=arq)
    for o in [o for o in bpy.data.objects if o.name.startswith("Icosphere")]: bpy.data.objects.remove(o)
    arms = [o for o in bpy.data.objects if o.type == 'ARMATURE']
    if arms and acao != '-':
        arm = arms[0]; act = bpy.data.actions.get(acao)
        arm.animation_data_create(); arm.animation_data.action = act
        try: arm.animation_data.action_slot = act.slots[0]
        except Exception: pass
        sc.frame_set(int(float(quadro)*(act.frame_range[1]-act.frame_range[0]) + act.frame_range[0]))
    elif acao == '-':
        sc.frame_set(0)
    cam_d = bpy.data.cameras.new("c"); cam_d.type='ORTHO'; cam_d.ortho_scale=ESC
    cam = bpy.data.objects.new("c", cam_d); sc.collection.objects.link(cam); sc.camera = cam
    sun = bpy.data.lights.new("s",'SUN'); sun.energy=3.2; sun.angle=0.5
    so = bpy.data.objects.new("s", sun); so.rotation_euler=(math.radians(45),0,math.radians(30)); sc.collection.objects.link(so)
    w = bpy.data.worlds.new("w"); w.use_nodes=True
    bg = w.node_tree.nodes["Background"]; bg.inputs[0].default_value=(0.93,0.9,0.86,1); bg.inputs[1].default_value=1.0
    sc.world = w
    sc.render.engine='CYCLES'; sc.cycles.samples=int(os.environ.get('SAMP','20')); sc.cycles.device='CPU'
    sc.view_settings.view_transform='Standard'
    sc.render.resolution_x=RES; sc.render.resolution_y=RES
    a = math.radians(float(ang)); d=10
    bpy.context.view_layer.update()
    zs=[ (o.matrix_world @ mathutils.Vector(c)).z for o in bpy.data.objects if o.type=='MESH' for c in o.bound_box]
    if os.environ.get('AUTO','1')=='1':
        z0,z1=min(zs),max(zs); CZ_=(z0+z1)/2; cam_d.ortho_scale=(z1-z0)*float(os.environ.get('MARG','1.25'))
    else: CZ_=CZ
    ctr = mathutils.Vector((0,0,CZ_))
    cam.location = ctr + mathutils.Vector((math.sin(a)*d, -math.cos(a)*d, CH))
    cam.rotation_euler = (ctr-cam.location).to_track_quat('-Z','Y').to_euler()
    f=f"/tmp/prev_{len(paineis)}.png"; sc.render.filepath=f
    bpy.ops.render.render(write_still=True); paineis.append(f)
ims=[Image.open(p) for p in paineis]
cols=int(os.environ.get('COLS', str(len(ims))))
rows=(len(ims)+cols-1)//cols
out=Image.new("RGB",(cols*ims[0].width, rows*ims[0].height),(240,235,228))
for i,im in enumerate(ims): out.paste(im,((i%cols)*im.width,(i//cols)*im.height))
out.save(saida)
