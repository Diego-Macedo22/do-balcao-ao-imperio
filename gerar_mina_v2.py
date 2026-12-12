import bpy, math, os
BASE="/home/hatch/workspace/do-balcao-ao-imperio/assets"
def clear():
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete()
MAT=None
def material():
    global MAT
    if MAT: return MAT
    m=bpy.data.materials.new("paleta_vertex"); m.use_nodes=True
    bsdf=m.node_tree.nodes['Principled BSDF']; bsdf.inputs['Roughness'].default_value=0.68
    vc=m.node_tree.nodes.new('ShaderNodeVertexColor'); vc.layer_name="Col"
    m.node_tree.links.new(vc.outputs['Color'],bsdf.inputs['Base Color']); MAT=m; return m
def paint(o,rgb):
    me=o.data
    if not me.color_attributes: me.color_attributes.new(name="Col",type='FLOAT_COLOR',domain='POINT')
    lin=tuple(c**2.2 for c in rgb)
    for d in me.color_attributes["Col"].data: d.color=(*lin,1)
    me.materials.append(material())
    for p in me.polygons: p.use_smooth=True
def bevel(o,w):
    if w<=0: return
    mod=o.modifiers.new("bevel",'BEVEL'); mod.width=w; mod.segments=2
    bpy.context.view_layer.objects.active=o
    try: bpy.ops.object.modifier_apply(modifier=mod.name)
    except: pass
def box(name,loc,dim,rgb,bev=0.02,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(location=loc,rotation=rot); o=bpy.context.object; o.name=name; o.dimensions=dim
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); bevel(o,min(bev,min(dim)*0.45)); paint(o,rgb); return o
def cyl(name,loc,r,h,rgb,verts=20,rot=(0,0,0),r2=None):
    bpy.ops.mesh.primitive_cone_add(vertices=verts,radius1=r,radius2=r if r2 is None else r2,depth=h,location=loc,rotation=rot)
    o=bpy.context.object; o.name=name; paint(o,rgb); return o
def sph(name,loc,r,rgb,scale=(1,1,1),rot=(0,0,0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=28,ring_count=20,radius=r,location=loc,rotation=rot); o=bpy.context.object; o.name=name; o.scale=scale
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); paint(o,rgb); return o
def torus(name,loc,major,minor,rgb,rot=(0,0,0),scale=(1,1,1)):
    bpy.ops.mesh.primitive_torus_add(major_segments=24,minor_segments=10,major_radius=major,minor_radius=minor,location=loc,rotation=rot)
    o=bpy.context.object; o.name=name; o.scale=scale; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); paint(o,rgb); return o
def empty(name,loc):
    e=bpy.data.objects.new(name,None); e.location=loc; bpy.context.collection.objects.link(e); return e
def export(rel):
    path=os.path.join(BASE,rel); os.makedirs(os.path.dirname(path),exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',export_apply=True)
    print("EXPORT",rel,os.path.getsize(path))
# Mina v2 detalhada, pose A, frente -Y, ~1.65m
clear()
PELE=(0.72,0.48,0.34); ROSA=(1,0.5,0.72); ROSA_ESC=(0.92,0.38,0.62); ROXO=(0.42,0.3,0.85); BRANCO=(1,1,1)
JEANS=(0.25,0.35,0.65); PRETO=(0.12,0.1,0.14); AMARELO=(1,0.82,0.25)
# pernas com joelho, tenis com sola
for s in (-1,1):
    cyl("coxa",(s*0.13,0,0.62),0.105,0.42,JEANS,18,r2=0.085)
    sph("joelho",(s*0.13,-0.02,0.42),0.085,JEANS,(1,0.9,1))
    cyl("canela",(s*0.13,0,0.24),0.075,0.36,JEANS,18,r2=0.06)
    box("tenis",(s*0.13,-0.06,0.07),(0.17,0.32,0.11),ROSA,0.045)
    box("sola",(s*0.13,-0.06,0.025),(0.19,0.35,0.05),BRANCO,0.02)
    box("cadarco",(s*0.13,-0.13,0.13),(0.11,0.16,0.025),BRANCO,0.01)
# quadril, cintura, tronco com ombros
sph("quadril",(0,0,0.86),0.24,JEANS,(1.15,0.82,0.78))
cyl("cintura",(0,0,1.02),0.2,0.24,ROXO,22,r2=0.23)
sph("tronco",(0,0,1.18),0.26,ROXO,(1.12,0.78,1.05))
sph("ombro_esq",(-0.27,0,1.32),0.11,ROXO); sph("ombro_dir",(0.27,0,1.32),0.11,ROXO)
torus("gola",(0,0,1.4),0.13,0.035,BRANCO,(0,0,0),(1,0.85,0.6))
# avental com bolso e amarracao
box("avental",(0,-0.2,1.02),(0.44,0.05,0.68),BRANCO,0.035)
box("bolso",(0.1,-0.235,0.88),(0.16,0.02,0.16),(0.95,0.9,0.85),0.015)
box("alca_esq",(-0.14,-0.18,1.34),(0.07,0.03,0.22),BRANCO,0.01,(math.radians(12),0,0))
box("alca_dir",(0.14,-0.18,1.34),(0.07,0.03,0.22),BRANCO,0.01,(math.radians(12),0,0))
torus("amarracao",(0,0.2,1.08),0.09,0.028,ROSA,(math.pi/2,0,0),(1.4,1,0.7))
# bracos pose A 45 graus, cotovelo, mao com dedos
for s in (-1,1):
    cyl("manga",(s*0.36,0,1.24),0.105,0.24,ROXO,18,(0,0,s*math.radians(45)),r2=0.09)
    cyl("braco",(s*0.47,0,1.13),0.07,0.34,PELE,16,(0,0,s*math.radians(45)),r2=0.058)
    sph("cotovelo",(s*0.56,0,1.03),0.062,PELE)
    cyl("antebraco",(s*0.65,0,0.94),0.055,0.3,PELE,16,(0,0,s*math.radians(45)),r2=0.045)
    sph("mao",(s*0.75,0,0.85),0.075,PELE,(0.85,0.55,1.15))
    for i in range(4):
        cyl("dedo",(s*0.75+(i-1.5)*0.032,-0.015,0.755),0.014,0.09,PELE,8,(math.radians(8),0,s*math.radians(6)))
    cyl("polegar",(s*0.69,-0.045,0.82),0.016,0.08,PELE,8,(math.radians(35),0,s*math.radians(-30)))
# pescoco, cabeca, bochechas, queixo
cyl("pescoco",(0,0,1.43),0.075,0.14,PELE,16)
sph("cabeca",(0,0,1.62),0.255,PELE,(0.94,0.9,1.08))
sph("bochecha_esq",(-0.14,-0.17,1.56),0.085,(0.82,0.55,0.42),(1,0.65,0.9))
sph("bochecha_dir",(0.14,-0.17,1.56),0.085,(0.82,0.55,0.42),(1,0.65,0.9))
sph("queixo",(0,-0.14,1.43),0.09,PELE,(0.9,0.75,0.8))
sph("orelha_esq",(-0.24,0,1.62),0.055,PELE,(0.45,0.8,1)); sph("orelha_dir",(0.24,0,1.62),0.055,PELE,(0.45,0.8,1))
# olhos com branco, iris, pupila, brilho, cilios, sobrancelha
for s in (-1,1):
    sph("olho_branco",(s*0.095,-0.215,1.66),0.052,BRANCO,(0.9,0.42,1.25))
    sph("iris",(s*0.095,-0.238,1.66),0.034,(0.35,0.2,0.55),(0.9,0.35,1.2))
    sph("pupila",(s*0.095,-0.252,1.66),0.017,PRETO,(0.9,0.3,1.2))
    sph("brilho",(s*0.082,-0.262,1.695),0.011,BRANCO)
    box("sobrancelha",(s*0.1,-0.225,1.755),(0.11,0.02,0.025),ROSA_ESC,0.008,(0,0,s*math.radians(-10)))
    box("cilios",(s*0.095,-0.235,1.72),(0.105,0.015,0.02),PRETO,0.006,(0,0,s*math.radians(4)))
sph("nariz",(0,-0.245,1.59),0.035,PELE,(0.8,0.75,1.05))
torus("boca",(0,-0.225,1.51),0.045,0.014,(0.72,0.3,0.32),(math.radians(18),0,0),(1.25,0.75,0.55))
# cabelo com volume: massa tras, franja em mechas, laterais longas, pontas irregulares
sph("cabelo_massa",(0,0.07,1.72),0.285,ROSA,(1.02,0.98,1.05))
box("cabelo_costas",(0,0.19,1.28),(0.5,0.16,0.85),ROSA,0.09)
for i,x in enumerate((-0.19,-0.1,0,0.1,0.19)):
    sph("franja",(x,-0.19,1.8-abs(x)*0.25),0.105,ROSA if i%2 else ROSA_ESC,(0.95,0.72,1.25))
    cyl("ponta_franja",(x,-0.22,1.68-abs(x)*0.2),0.055,0.18,ROSA,12,(math.radians(-8),0,0),r2=0.012)
for s in (-1,1):
    sph("mecha_lateral",(s*0.27,0.02,1.48),0.13,ROSA,(0.72,0.9,1.7))
    cyl("mecha_longa",(s*0.29,0.05,1.12),0.1,0.62,ROSA,16,(0,0,s*math.radians(4)),r2=0.035)
    cyl("mecha_frente",(s*0.23,-0.13,1.34),0.065,0.5,ROSA_ESC,14,(math.radians(-5),0,s*math.radians(5)),r2=0.018)
    sph("onda",(s*0.31,-0.02,1.28),0.09,ROSA_ESC,(0.75,0.85,1.2))
# presilha estrela
for a in range(5):
    box("presilha",(-0.2+math.cos(a*1.256)*0.045,-0.24,1.88+math.sin(a*1.256)*0.045),(0.045,0.025,0.11),AMARELO,0.012,(0,0,a*1.256))
sph("presilha_centro",(-0.2,-0.25,1.88),0.035,AMARELO)
empty("mao_direita",(0.75,-0.05,0.85))
export("personagens/mina.glb")
# verga acima da porta
clear(); box("verga",(0,0,0.2),(2,0.2,0.4),(1,0.945,0.839),0.01); box("faixa",(0,-0.12,0.2),(2,0.04,0.14),(0.839,0.271,0.255),0.01)
export("modelos/loja/lanchonete/parede_frente_verga.glb")
# calcada cinza frio
clear(); box("calcada",(0,0,0.1),(20,6,0.2),(0.62,0.65,0.68),0.01)
for x in range(-9,10,2): box("junta",(x,0,0.205),(0.05,6,0.012),(0.45,0.48,0.52),0.002)
box("meio_fio",(0,-2.9,0.14),(20,0.25,0.28),(0.5,0.53,0.57),0.02)
export("modelos/rua/calcada.glb")
print("MINA_V2_OK")
