import bpy, math, os, random
BASE="/home/hatch/workspace/do-balcao-ao-imperio/assets"
random.seed(7)
def clear():
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete()
    for d in (bpy.data.meshes,bpy.data.materials,bpy.data.cameras,bpy.data.lights):
        pass
MAT=None
def material():
    global MAT
    if MAT: return MAT
    m=bpy.data.materials.new("paleta_vertex"); m.use_nodes=True
    bsdf=m.node_tree.nodes['Principled BSDF']; bsdf.inputs['Roughness'].default_value=0.72
    vc=m.node_tree.nodes.new('ShaderNodeVertexColor'); vc.layer_name="Col"
    m.node_tree.links.new(vc.outputs['Color'],bsdf.inputs['Base Color']); MAT=m; return m
def paint(o,rgb):
    me=o.data
    if not me.color_attributes: me.color_attributes.new(name="Col",type='FLOAT_COLOR',domain='POINT')
    ca=me.color_attributes["Col"]
    lin=tuple(c**2.2 for c in rgb)
    for d in ca.data: d.color=(*lin,1)
    me.materials.append(material())
    for p in me.polygons: p.use_smooth=True
def bevel(o,w=0.02,seg=2):
    if w<=0: return
    mod=o.modifiers.new("bevel",'BEVEL'); mod.width=w; mod.segments=seg
    bpy.context.view_layer.objects.active=o
    try: bpy.ops.object.modifier_apply(modifier=mod.name)
    except: pass
def box(name,loc,dim,rgb,bev=0.02,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(location=loc,rotation=rot); o=bpy.context.object; o.name=name; o.dimensions=dim
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); bevel(o,min(bev,min(dim)*0.45)); paint(o,rgb); return o
def cyl(name,loc,r,h,rgb,verts=24,rot=(0,0,0),r2=None):
    bpy.ops.mesh.primitive_cone_add(vertices=verts,radius1=r,radius2=r if r2 is None else r2,depth=h,location=loc,rotation=rot)
    o=bpy.context.object; o.name=name; bevel(o,0.008,1); paint(o,rgb); return o
def sph(name,loc,r,rgb,scale=(1,1,1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=16,radius=r,location=loc); o=bpy.context.object; o.name=name; o.scale=scale
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); paint(o,rgb); return o
def empty(name,loc):
    e=bpy.data.objects.new(name,None); e.location=loc; bpy.context.collection.objects.link(e); return e
def export(rel):
    path=os.path.join(BASE,rel); os.makedirs(os.path.dirname(path),exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',export_apply=True)
    tris=sum(len(o.data.polygons) for o in bpy.data.objects if o.type=='MESH')
    print("EXPORT",rel,"polys",tris,os.path.getsize(path))
# cores
CREME=(1,0.945,0.839); VERM=(0.839,0.271,0.255); VERDE=(0.298,0.584,0.424); MADEIRA=(0.788,0.561,0.353)
ESCURO=(0.22,0.18,0.28); BRANCO=(1,1,1); CINZA=(0.62,0.65,0.7); PRETO=(0.12,0.12,0.16); AMARELO=(1,0.824,0.247)
# piso xadrez creme/vermelho suave
clear(); box("piso",(0,0,0.1),(12,12,0.2),CREME,0.01)
for x in range(-5,6,2):
    for y in range(-5,6,2): box("ladrilho",(x,y,0.205),(0.96,0.96,0.012),(0.96,0.78,0.66),0.004)
export("modelos/loja/lanchonete/piso.glb")
# paredes com faixa
def parede(rel,dim,loc):
    clear(); box("parede",loc,dim,CREME,0.01)
    # faixa vermelha na face interna aproximada
    if dim[0]>dim[1]: box("faixa",(loc[0],loc[1]+(0.12 if loc[1]<0 else -0.12),2.35),(dim[0],0.04,0.35),VERM,0.01)
    else: box("faixa",(loc[0]+(0.12 if loc[0]<0 else -0.12),loc[1],2.35),(0.04,dim[1],0.35),VERM,0.01)
    export(rel)
parede("modelos/loja/lanchonete/parede_fundo.glb",(12.4,0.2,3),(0,0,1.5))
parede("modelos/loja/lanchonete/parede_esquerda.glb",(0.2,12.4,3),(0,0,1.5))
parede("modelos/loja/lanchonete/parede_direita.glb",(0.2,12.4,3),(0,0,1.5))
parede("modelos/loja/lanchonete/parede_frente_esq.glb",(5.2,0.2,3),(0,0,1.5))
parede("modelos/loja/lanchonete/parede_frente_dir.glb",(5.2,0.2,3),(0,0,1.5))
# letreiro com hamburguer
clear(); box("letreiro",(0,0,0.4),(5,0.15,0.8),VERM,0.06); box("borda",(0,-0.09,0.4),(4.7,0.03,0.55),CREME,0.03)
cyl("pao_topo",(0,-0.14,0.55),0.24,0.08,(0.89,0.7,0.42),24,(math.pi/2,0,0)); cyl("carne",(0,-0.15,0.42),0.25,0.06,(0.54,0.29,0.18),24,(math.pi/2,0,0)); cyl("pao_base",(0,-0.14,0.31),0.24,0.07,(0.89,0.7,0.42),24,(math.pi/2,0,0))
for x in (-1.8,-1.2,1.2,1.8): sph("luz",(x,-0.14,0.4),0.09,AMARELO)
export("modelos/loja/lanchonete/letreiro.glb")
# porta enrolar
clear()
for i in range(9): box(f"lamina{i}",(0,0,0.15+i*0.28),(2,0.15,0.24),(0.75,0.78,0.82) if i%2 else CINZA,0.03)
box("puxador",(0,-0.13,0.22),(0.7,0.06,0.08),ESCURO,0.02); export("modelos/loja/lanchonete/porta.glb")
# balcao
clear(); box("balcao",(0,0,0.5),(6,0.7,1),VERM,0.05); box("tampo",(0,0,1.03),(6.25,0.9,0.1),BRANCO,0.04)
for x in (-2.4,-1.2,0,1.2,2.4): box("painel",(x,-0.37,0.52),(0.85,0.04,0.62),CREME,0.03)
box("rodape",(0,-0.34,0.08),(6,0.08,0.16),ESCURO,0.02); empty("ponto_cliente",(0,-0.9,0)); empty("ponto_uso",(0,0.75,0))
export("modelos/loja/lanchonete/balcao.glb")
# caixa registradora
clear(); box("caixa",(0,0,0.14),(0.5,0.4,0.28),ESCURO,0.04); box("tela",(0,0.12,0.36),(0.38,0.05,0.24),(0.55,0.95,0.8),0.02,(math.radians(-12),0,0))
for i in range(4):
    for j in range(3): box("tecla",(-0.15+i*0.1,-0.08+j*0.09,0.3),(0.07,0.06,0.025),[AMARELO,VERDE,VERM,BRANCO][(i+j)%4],0.008)
export("modelos/loja/lanchonete/caixa_registradora.glb")
# chapa
clear(); box("corpo",(0,0,0.42),(1.6,0.8,0.84),CINZA,0.05); box("superficie",(0,0,0.9),(1.5,0.7,0.08),PRETO,0.03)
for x in (-0.55,-0.18,0.18,0.55): cyl("botao",(x,-0.43,0.62),0.055,0.05,VERM,18,(math.pi/2,0,0))
box("coifa",(0,0.28,1.28),(1.6,0.35,0.45),(0.78,0.8,0.84),0.04); empty("ponto_uso",(0,-0.75,0)); empty("ponto_uso_2",(-0.9,-0.75,0))
export("modelos/loja/lanchonete/chapa.glb")
# geladeira
clear(); box("geladeira",(0,0,1),(1,0.9,2),VERDE,0.06); box("porta_sup",(0,-0.47,1.48),(0.86,0.04,0.82),(0.38,0.68,0.5),0.03); box("porta_inf",(0,-0.47,0.55),(0.86,0.04,0.95),(0.38,0.68,0.5),0.03)
cyl("puxador",(0.36,-0.53,1.05),0.025,0.55,CINZA,14); sph("ima",(-0.25,-0.51,1.65),0.06,AMARELO); sph("ima2",(0.15,-0.51,1.35),0.05,VERM)
empty("ponto_uso",(0,-0.85,0)); export("modelos/loja/lanchonete/geladeira.glb")
# mesa computador
clear(); box("tampo",(0,0,0.76),(1.4,0.7,0.08),MADEIRA,0.03)
for x in (-0.6,0.6):
    for y in (-0.27,0.27): box("perna",(x,y,0.38),(0.08,0.08,0.76),ESCURO,0.02)
box("monitor",(0,0.16,1.08),(0.62,0.05,0.42),PRETO,0.02); box("tela",(0,0.13,1.08),(0.55,0.02,0.35),(0.45,0.8,0.95),0.01); box("teclado",(0,-0.15,0.82),(0.55,0.2,0.03),BRANCO,0.01)
empty("ponto_uso",(0,-0.7,0)); export("modelos/loja/lanchonete/mesa_computador.glb")
# suporte vassoura e mesa
clear(); box("suporte",(0,0,0.15),(0.4,0.4,0.3),MADEIRA,0.04); cyl("copo",(0,0,0.36),0.14,0.18,VERDE,20); export("modelos/loja/lanchonete/suporte_vassoura.glb")
clear(); cyl("tampo",(0,0,0.72),0.5,0.07,BRANCO,28); cyl("pe",(0,0,0.36),0.06,0.72,CINZA,16); cyl("base",(0,0,0.04),0.3,0.07,ESCURO,24)
cyl("prato",(0.18,0.1,0.78),0.16,0.025,CREME,24); sph("lanche",(0.18,0.1,0.84),0.11,(0.89,0.7,0.42),(1,1,0.55))
export("modelos/loja/lanchonete/mesa.glb")
# calcada
clear(); box("calcada",(0,0,0.1),(20,6,0.2),(0.78,0.76,0.72),0.01)
for x in range(-9,10,2): box("junta",(x,0,0.205),(0.05,6,0.012),(0.6,0.58,0.55),0.002)
export("modelos/rua/calcada.glb")
# produtos discos empilhaveis, altura conforme json
produtos={
 "pao":(0.03,(0.89,0.7,0.42)),"carne":(0.025,(0.54,0.29,0.18)),"queijo":(0.01,(1,0.824,0.247)),
 "alface":(0.012,(0.298,0.584,0.424)),"tomate":(0.012,(0.839,0.271,0.255)),"bacon":(0.01,(0.71,0.322,0.231))}
for nome,(h,cor) in produtos.items():
    clear()
    if nome=="queijo": box(nome,(0,0,h/2),(0.11,0.11,h),cor,0.004,(0,0,math.radians(18)))
    elif nome=="bacon":
        box(nome,(0,0,h/2),(0.12,0.045,h),cor,0.004); box("gordura",(0,0,h/2+0.001),(0.12,0.014,h),CREME,0.002)
    elif nome=="alface":
        cyl(nome,(0,0,h/2),0.058,h,cor,18)
        for a in range(6): sph("folha",(math.cos(a)*0.045,math.sin(a)*0.045,h/2),0.025,(0.42,0.72,0.48),(1,1,0.35))
    elif nome=="pao":
        cyl(nome,(0,0,h/2),0.055,h,cor,24); sph("topo",(0,0,h),0.052,(0.95,0.76,0.48),(1,1,0.38))
        for a in range(5): sph("gergelim",(math.cos(a*2.4)*0.028,math.sin(a*2.4)*0.028,h+0.017),0.006,CREME,(1.6,0.8,0.5))
    else: cyl(nome,(0,0,h/2),0.055,h,cor,24)
    export(f"modelos/produtos/lanchonete/{nome}.glb")
# props
clear(); cyl("cabo",(0,0,0.72),0.025,1.1,MADEIRA,14,(math.radians(8),0,0)); box("base",(0,0.08,0.14),(0.34,0.09,0.16),VERDE,0.03)
for i in range(9): cyl("cerda",(-0.14+i*0.035,0.08,0.04),0.008,0.09,AMARELO,6)
empty("ponta",(0,0.1,0.02)); export("modelos/props/vassoura.glb")
clear(); sph("sujeira",(0,0,0.015),0.3,(0.42,0.32,0.22),(1,0.75,0.08)); sph("mancha",(0.18,0.08,0.012),0.16,(0.5,0.38,0.25),(1,0.8,0.07)); export("modelos/props/sujeira.glb")
clear(); box("caixa",(0,0,0.11),(0.32,0.26,0.22),(0.76,0.58,0.36),0.02); box("fita",(0,0,0.225),(0.33,0.07,0.015),(0.62,0.44,0.26),0.004); box("etiqueta",(0,-0.135,0.12),(0.14,0.01,0.09),BRANCO,0.003); export("modelos/props/caixa_papelao.glb")
# personagens medium poly estaticos (animacao depois)
def personagem(rel,roupa,cabelo,pele,avental=None,chapeu=None):
    clear()
    cyl("perna_esq",(-0.13,0,0.32),0.09,0.64,(0.25,0.3,0.45),16); cyl("perna_dir",(0.13,0,0.32),0.09,0.64,(0.25,0.3,0.45),16)
    box("sapato_esq",(-0.13,-0.05,0.04),(0.16,0.28,0.08),BRANCO,0.03); box("sapato_dir",(0.13,-0.05,0.04),(0.16,0.28,0.08),BRANCO,0.03)
    cyl("tronco",(0,0,0.92),0.27,0.62,roupa,22,r2=0.22)
    if avental: box("avental",(0,-0.23,0.88),(0.42,0.05,0.62),avental,0.03)
    cyl("braco_esq",(-0.36,0,0.95),0.075,0.58,roupa,14,(0,0,math.radians(18))); cyl("braco_dir",(0.36,0,0.95),0.075,0.58,roupa,14,(0,0,math.radians(-18)))
    sph("mao_esq",(-0.46,0,0.66),0.08,pele); sph("mao_dir",(0.46,0,0.66),0.08,pele)
    sph("cabeca",(0,0,1.42),0.24,pele,(0.92,0.88,1.05))
    sph("cabelo",(0,0.045,1.52),0.255,cabelo,(0.98,0.95,0.88))
    sph("olho_esq",(-0.085,-0.205,1.45),0.025,PRETO); sph("olho_dir",(0.085,-0.205,1.45),0.025,PRETO)
    sph("nariz",(0,-0.23,1.38),0.035,pele)
    if chapeu:
        cyl("chapeu",(0,0,1.68),0.2,0.16,chapeu,22); cyl("aba",(0,-0.08,1.61),0.27,0.035,chapeu,24)
    empty("mao_direita",(0.46,-0.05,0.66)); export(rel)
personagem("personagens/cliente_normal.glb",(0.25,0.55,0.85),(0.25,0.16,0.1),(0.98,0.8,0.65))
personagem("personagens/cliente_apressado.glb",(1,0.55,0.2),(0.1,0.1,0.12),(0.85,0.62,0.45),chapeu=VERM)
personagem("personagens/cliente_exigente.glb",(0.45,0.3,0.75),(0.75,0.75,0.78),(1,0.85,0.72))
personagem("personagens/funcionario_cozinheiro.glb",BRANCO,(0.35,0.2,0.12),(0.72,0.48,0.34),avental=VERDE,chapeu=BRANCO)
personagem("personagens/mina.glb",(0.42,0.3,0.85),(1,0.5,0.72),(0.72,0.48,0.34),avental=BRANCO)
personagem("personagens/protagonista_m.glb",(1,0.48,0.16),(0.32,0.2,0.12),(0.98,0.8,0.65),avental=(0.08,0.42,0.48))
print("TODOS_MODELOS_OK")
