"""Chapa da lanchonete, versão 3. Modela, assa a textura e exporta o .glb.
Uso: python chapa.py <saida.glb> <saida.blend>   (precisa do pacote bpy 5.3)
Medidas em metros, frente em -Y, pivô no centro da base (CONTRATO.md).
Os slots e o ponto_uso são os mesmos da chapa anterior: o código do jogo não muda."""
import bpy, bmesh, math, sys, os
import numpy as np
from mathutils import Vector, Matrix

SAIDA, BLEND = sys.argv[1], sys.argv[2]
TAM = 1024
bpy.ops.wm.read_factory_settings(use_empty=True)
cena = bpy.context.scene
partes = []


def lin(h):
    h = h.lstrip('#')
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c) + (1,)


# ---------- materiais (só pra assar; no fim vira um material único) ----------
def mat(nome, a, b=None, rug=.5, escala=(6, 6, 6), detalhe=3, faixa=(.35, .65)):
    """Cor `a` com manchas suaves de `b`; escala desigual vira escovado."""
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    p = next(x for x in n if x.type == 'BSDF_PRINCIPLED')
    p.inputs['Roughness'].default_value = rug
    p.inputs['Metallic'].default_value = 0
    if b is None:
        p.inputs['Base Color'].default_value = lin(a)
        return m
    geo = n.new('ShaderNodeNewGeometry')
    mp = n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = escala
    nz = n.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value = 1; nz.inputs['Detail'].default_value = detalhe
    r = n.new('ShaderNodeValToRGB')
    r.color_ramp.elements[0].position, r.color_ramp.elements[1].position = faixa
    r.color_ramp.elements[0].color, r.color_ramp.elements[1].color = lin(a), lin(b)
    l.new(geo.outputs['Position'], mp.inputs[0]); l.new(mp.outputs[0], nz.inputs['Vector'])
    l.new(nz.outputs[0], r.inputs[0]); l.new(r.outputs[0], p.inputs['Base Color'])
    return m


CORAL = mat('coral', '#E8745A', '#EE8068', .38)
CORAL_ESC = mat('coral_escuro', '#C9573F', '#D0604A', .42)
CREME = mat('creme', '#FBEBD0', '#F6E1C0', .42)
INOX = mat('inox', '#C6D3DB', '#CDD9E0', .3, (2, 260, 260), 2)
INOX_V = mat('inox_lado', '#C6D3DB', '#CDD9E0', .3, (260, 2, 260), 2)
CROMO = mat('cromo', '#DCE2E5', None, .22)
CALHA = mat('calha', '#7E7A74', '#938C82', .35, (5, 30, 5))
DENTRO = mat('dentro', '#8E4637', '#9A4E3D', .7)
PRETO = mat('preto', '#3A3230', None, .5)
AZUL = mat('botijao', '#4F8FC4', '#5B9BCF', .4)
LATAO = mat('latao', '#E0AE4A', None, .35)
LED = mat('led', '#FFB638', None, .3)
AMARELO = mat('oleo', '#F2BE3E', '#F6CB58', .35)
VERM = mat('vermelho', '#D64541', None, .4)
BRANCO = mat('branco', '#FFF6E8', None, .5)


def mat_placa():
    """Ferro curado: riscos da espátula, tom quente no miolo e uma marca de gordura por lugar."""
    m = mat('placa', '#423D39', '#554E48', .32, (4, 130, 4), 3)
    n, l = m.node_tree.nodes, m.node_tree.links
    p = next(x for x in n if x.type == 'BSDF_PRINCIPLED')
    base = next(x for x in n if x.type == 'VALTORGB').outputs[0]
    geo = n.new('ShaderNodeNewGeometry')
    nz = n.new('ShaderNodeTexNoise'); nz.inputs['Scale'].default_value = 26
    l.new(geo.outputs['Position'], nz.inputs['Vector'])
    soma = None
    for x in (-.36, -.12, .12, .36):
        d = n.new('ShaderNodeVectorMath'); d.operation = 'DISTANCE'
        d.inputs[1].default_value = (x, 0, .868)
        l.new(geo.outputs['Position'], d.inputs[0])
        t = n.new('ShaderNodeMath'); t.operation = 'MULTIPLY_ADD'  # borda irregular
        t.inputs[1].default_value = .045; l.new(nz.outputs[0], t.inputs[0]); l.new(d.outputs['Value'], t.inputs[2])
        r = n.new('ShaderNodeMapRange'); r.interpolation_type = 'SMOOTHSTEP'
        for i, v in enumerate((.118, .142, 1, 0)):
            r.inputs[i + 1].default_value = v
        l.new(t.outputs[0], r.inputs[0])
        if soma is None:
            soma = r.outputs[0]
        else:
            a = n.new('ShaderNodeMath'); a.operation = 'MAXIMUM'
            l.new(soma, a.inputs[0]); l.new(r.outputs[0], a.inputs[1]); soma = a.outputs[0]
    # rampa da marca: ferro -> borda queimada -> miolo dourado de gordura
    marca = n.new('ShaderNodeValToRGB'); e = marca.color_ramp.elements
    e[0].position, e[0].color = 0, (0, 0, 0, 0)
    e[1].position, e[1].color = 1, lin('#5E5148')[:3] + (.5,)
    q = e.new(.38); q.color = lin('#3A332E')[:3] + (.45,)
    l.new(soma, marca.inputs[0])
    mx = n.new('ShaderNodeMix'); mx.data_type = 'RGBA'
    l.new(marca.outputs[1], mx.inputs[0]); l.new(base, mx.inputs[6]); l.new(marca.outputs[0], mx.inputs[7])
    # respingos de óleo espalhados
    vo = n.new('ShaderNodeTexVoronoi'); vo.inputs['Scale'].default_value = 17
    l.new(geo.outputs['Position'], vo.inputs['Vector'])
    g = n.new('ShaderNodeMapRange')
    for i, v in enumerate((.08, .13, .4, 0)):
        g.inputs[i + 1].default_value = v
    l.new(vo.outputs['Distance'], g.inputs[0])
    mo = n.new('ShaderNodeMix'); mo.data_type = 'RGBA'
    l.new(g.outputs[0], mo.inputs[0]); l.new(mx.outputs[2], mo.inputs[6]); mo.inputs[7].default_value = lin('#7D5A3C')
    l.new(mo.outputs[2], p.inputs['Base Color'])
    rr = n.new('ShaderNodeMapRange'); rr.inputs[3].default_value = .42; rr.inputs[4].default_value = .2
    l.new(soma, rr.inputs[0]); l.new(rr.outputs[0], p.inputs['Roughness'])
    return m


def mat_xadrez():
    m = mat('pano', '#FFF3E2', None, .9)
    n, l = m.node_tree.nodes, m.node_tree.links
    p = next(x for x in n if x.type == 'BSDF_PRINCIPLED')
    uv = n.new('ShaderNodeAttribute'); uv.attribute_name = 'xad'
    s = n.new('ShaderNodeSeparateXYZ'); l.new(uv.outputs['Vector'], s.inputs[0])
    fs = []
    for e in (0, 1):
        f = n.new('ShaderNodeMath'); f.operation = 'FRACT'; l.new(s.outputs[e], f.inputs[0])
        g = n.new('ShaderNodeMath'); g.operation = 'GREATER_THAN'; g.inputs[1].default_value = .5
        l.new(f.outputs[0], g.inputs[0]); fs.append(g.outputs[0])
    a = n.new('ShaderNodeMath'); a.operation = 'ADD'; l.new(fs[0], a.inputs[0]); l.new(fs[1], a.inputs[1])
    d = n.new('ShaderNodeMath'); d.operation = 'DIVIDE'; d.inputs[1].default_value = 2; l.new(a.outputs[0], d.inputs[0])
    r = n.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].color = lin('#FFF3E2'); r.color_ramp.elements[1].color = lin('#D64541')
    e = r.color_ramp.elements.new(.5); e.color = lin('#F0A08E')
    l.new(d.outputs[0], r.inputs[0]); l.new(r.outputs[0], p.inputs['Base Color'])
    return m


PLACA, PANO = mat_placa(), mat_xadrez()


# ---------- formas ----------
def guarda(bm, nome, m, densidade=1.0):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me); bm.free()
    me.materials.append(m)
    a = me.attributes.new('dens', 'FLOAT', 'FACE')
    a.data.foreach_set('value', [densidade] * len(me.polygons))
    for p in me.polygons:
        p.use_smooth = True
    o = bpy.data.objects.new(nome, me)
    cena.collection.objects.link(o)
    partes.append(o)
    return o


def caixa(nome, x, y, z, m, chanfro=.01, seg=2, dens=1.0, sem=()):
    """Caixa por limites. `sem`: lados que nunca aparecem ('+y', '-z'...), removidos."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        v.co = Vector([l[0] + (c + .5) * (l[1] - l[0]) for c, l in zip(v.co, (x, y, z))])
    if chanfro:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=chanfro, segments=seg, profile=.5, affect='EDGES')
    bm.normal_update()
    fora = [f for f in bm.faces for s in sem if f.normal['xyz'.index(s[1])] * (1 if s[0] == '+' else -1) > .99]
    bmesh.ops.delete(bm, geom=fora, context='FACES')
    return guarda(bm, nome, m, dens)


def torno(nome, perfil, m, centro=(0, 0, 0), eixo='Z', lados=20, dens=1.0):
    """Gira [(raio, altura)...] em volta do eixo. eixo '-Y' aponta pra frente, 'X' deita."""
    bm = bmesh.new()
    aneis = []
    for r, h in perfil:
        if r == 0:
            aneis.append([bm.verts.new((0, 0, h))])
        else:
            aneis.append([bm.verts.new((r * math.cos(2 * math.pi * i / lados), r * math.sin(2 * math.pi * i / lados), h)) for i in range(lados)])
    for a, b in zip(aneis, aneis[1:]):
        for i in range(lados):
            j = (i + 1) % lados
            if len(a) == 1: bm.faces.new((a[0], b[j], b[i]))
            elif len(b) == 1: bm.faces.new((a[i], a[j], b[0]))
            else: bm.faces.new((a[i], a[j], b[j], b[i]))
    giro = {'Z': Matrix(), '-Y': Matrix.Rotation(math.pi / 2, 4, 'X'), 'X': Matrix.Rotation(math.pi / 2, 4, 'Y')}[eixo]
    bm.transform(Matrix.Translation(centro) @ giro)
    return guarda(bm, nome, m, dens)


def prisma(nome, contorno, x0, x1, m, chanfro=.004, dens=1.0):
    """Contorno (y, z) esticado em X."""
    bm = bmesh.new()
    a = [bm.verts.new((x0, y, z)) for y, z in contorno]
    b = [bm.verts.new((x1, y, z)) for y, z in contorno]
    bm.faces.new(a); bm.faces.new(b[::-1])
    for i in range(len(a)):
        j = (i + 1) % len(a)
        bm.faces.new((a[i], b[i], b[j], a[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if chanfro:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=chanfro, segments=1, affect='EDGES')
    return guarda(bm, nome, m, dens)


def tubo(nome, pontos, r, m, lados=8):
    bm = bmesh.new()
    pts = [Vector(p) for p in pontos]
    aneis = []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        q = d.to_track_quat('Z', 'Y')
        aneis.append([bm.verts.new(p + q @ Vector((r * math.cos(2 * math.pi * k / lados), r * math.sin(2 * math.pi * k / lados), 0))) for k in range(lados)])
    for a, b in zip(aneis, aneis[1:]):
        for k in range(lados):
            bm.faces.new((a[k], a[(k + 1) % lados], b[(k + 1) % lados], b[k]))
    bm.faces.new(aneis[0][::-1]); bm.faces.new(aneis[-1])
    return guarda(bm, nome, m)


# ---------- corpo ----------
for sx in (-1, 1):
    for y in (-.29, .29):
        torno('pe', [(.0, 0), (.036, 0), (.04, .012), (.028, .024), (.024, .09)], CROMO, (sx * .52, y, 0), lados=12, dens=.6)
F, T = -.345, .37  # frente e trás do gabinete
caixa('lado_e', (-.59, -.55), (F, T), (.08, .69), CORAL, .012, sem=('+y',))
caixa('lado_d', (.55, .59), (F, T), (.08, .69), CORAL, .012, sem=('+y',))
caixa('base', (-.56, .56), (F + .005, T), (.08, .115), CORAL, .008, sem=('+y',))
caixa('fundo', (-.56, .56), (.30, .33), (.11, .52), DENTRO, 0, dens=.6, sem=('+y', '+x', '-x', '+z', '-z'))
caixa('divisoria', (-.045, -.005), (F, .33), (.11, .52), CORAL, .01, sem=('+y',))
caixa('forro_e', (-.552, -.548), (F + .03, .31), (.115, .5), DENTRO, 0, dens=.6, sem=('-x', '+y', '-y', '+z', '-z'))
caixa('teto_vao', (-.56, .0), (F + .02, .32), (.5, .52), DENTRO, 0, dens=.4, sem=('+z', '+x', '-x', '+y', '-y'))

# painel dos botões, com moldura
caixa('painel', (-.575, .575), (-.372, -.30), (.505, .69), CREME, .014, dens=1.3, sem=('+y',))
caixa('friso', (-.575, .575), (-.379, -.33), (.495, .513), INOX, .005, 1, sem=('+y',))
for i, x in enumerate((-.36, -.12, .12, .36)):
    z = .592
    torno('espelho', [(.058, 0), (.058, .006), (.05, .010), (0, .010)], INOX, (x, -.371, z), '-Y', 18, 1.2)
    torno('botao', [(.043, 0), (.043, .012), (.036, .020), (.034, .046), (.027, .053), (0, .053)], CORAL_ESC, (x, -.380, z), '-Y', 14, 1.4)
    ang = (.0, .6, -.5, .25)[i]  # cada botão num ponto diferente
    o = caixa('risco', (-.0045, .0045), (-.006, .0), (.004, .033), BRANCO, .0015, 1, 1.4)
    o.data.transform(Matrix.Translation((x, -.430, z)) @ Matrix.Rotation(ang, 4, 'Y'))
    torno('led', [(.011, 0), (.010, .005), (0, .008)], LED, (x + .083, -.371, z + .042), '-Y', 10, 1.4)

# ---------- porta com puxador e pano ----------
caixa('porta', (.005, .54), (-.362, -.32), (.128, .49), CORAL, .014, 2, 1.1, sem=('+y',))
caixa('porta_almofada', (.055, .49), (-.370, -.35), (.175, .405), CORAL_ESC, .010, 2, 1.1, sem=('+y',))
for k in range(4):
    caixa('respiro', (.10, .215), (-.3745, -.36), (.215 + k * .035, .229 + k * .035), PRETO, .004, 1, sem=('+y',))
BARRA = (-.405, .447)
tubo('puxador', [(.06, *BARRA), (.485, *BARRA)], .0115, CROMO, 10)
for x in (.085, .46):
    tubo('suporte', [(x, -.355, BARRA[1]), (x, BARRA[0], BARRA[1])], .009, CROMO, 8)


def pano():
    bm = bmesh.new()
    cam = bm.loops.layers.uv.new('tmp')
    nx, x0, x1, r = 10, .275, .425, .0165
    cy, cz = BARRA
    perfil = [(cy + r, cz - .10), (cy + r, cz - .04), (cy + r, cz)]
    perfil += [(cy + r * math.cos(a), cz + r * math.sin(a)) for a in (math.pi / 3, 2 * math.pi / 3)]
    perfil += [(cy - r, cz - d) for d in (0, .05, .10, .15, .20)]
    comp = [0]
    for a, b in zip(perfil, perfil[1:]):
        comp.append(comp[-1] + math.dist(a, b))
    grade = []
    for j, (y, z) in enumerate(perfil):
        solto = max(0, cz - z) / .2
        lin_ = []
        for i in range(nx + 1):
            u = i / nx
            onda = math.sin(u * math.pi * 5) * .009 * solto
            abre = (u - .5) * .022 * solto
            lin_.append((bm.verts.new((x0 + (x1 - x0) * u + abre, y - abs(solto) * .004 + (onda if y < cy else 0), z + .006 * solto * math.sin(u * 7))), u * (x1 - x0) / .03, comp[j] / .03))
        grade.append(lin_)
    for a, b in zip(grade, grade[1:]):
        for i in range(nx):
            q = (a[i], a[i + 1], b[i + 1], b[i])
            f = bm.faces.new([v[0] for v in q])
            for lp, v in zip(f.loops, q):
                lp[cam].uv = v[1:]
    # espessura: volta pelo avesso
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.004)
    o = guarda(bm, 'pano', PANO, 1.6)
    me = o.data
    at = me.attributes.new('xad', 'FLOAT_VECTOR', 'CORNER')
    uvs = me.uv_layers['tmp']
    for i in range(len(me.loops)):
        c = uvs.uv[i].vector
        at.data[i].vector = (c.x, c.y, 0)
    me.uv_layers.remove(uvs)


pano()

# ---------- botijão no vão ----------
BX, BY = -.30, -.15
torno('botijao', [(.10, .115), (.115, .118), (.118, .14), (.135, .155), (.142, .19), (.142, .30), (.13, .345), (.10, .372), (.05, .385), (0, .387)], AZUL, (BX, BY, 0), lados=18)
torno('faixa', [(.1435, .235), (.1455, .238), (.1455, .262), (.1435, .265)], BRANCO, (BX, BY, 0), lados=18)
torno('gola', [(.088, .355), (.092, .425), (.086, .43), (.080, .425), (.078, .37)], AZUL, (BX, BY, 0), lados=12)
torno('registro', [(.018, .38), (.018, .425), (.034, .428), (.034, .446), (0, .449)], LATAO, (BX, BY, 0), lados=12)
tubo('mangueira', [(BX + .015, BY, .41), (BX + .07, BY - .01, .455), (BX + .13, BY + .03, .45), (BX + .17, BY + .10, .40), (BX + .19, BY + .22, .38), (BX + .20, .31, .40)], .010, LED, 8)

# ---------- tampo ----------
# bandeja: beirada na frente, calha funda, e a placa por cima
FT, TT = -.415, .375
caixa('tampo', (-.6, .6), (-.325, TT), (.685, .80), INOX, .012, 2, 1.2, sem=('+y',))
prisma('beirada', [(-.32, .685), (-.385, .685), (-.408, .70), (FT, .725), (FT, .79), (-.408, .806), (-.396, .806), (-.390, .795), (-.386, .755), (-.32, .755)], -.6, .6, INOX, .0, 1.2)
caixa('calha', (-.57, .57), (-.388, -.318), (.750, .757), CALHA, 0, 1, 1.3, sem=('-z', '+y', '-y', '+x', '-x'))
for x0, x1 in ((-.596, -.545), (.545, .596)):
    caixa('tampa_calha', (x0, x1), (-.402, -.30), (.70, .801), INOX, .003, 1, sem=('-z',))
torno('ralo', [(.022, 0), (.022, .003), (.015, .003), (.013, .0012), (0, .0012)], PRETO, (.47, -.353, .757), lados=14)
caixa('placa', (-.535, .535), (-.322, .312), (.79, .868), PLACA, .011, 2, 2.0, sem=('-z', '+y'))

# proteção de respingo
for sx in (-1, 1):
    x = sorted((sx * .556, sx * .578))
    prisma('lateral', [(-.30, .79), (.36, .79), (.36, 1.0), (.22, 1.0), (-.06, .905), (-.285, .885), (-.30, .87)], x[0], x[1], INOX_V, .004, 1.1)
caixa('costas', (-.578, .578), (.325, .347), (.79, 1.0), INOX, .006, 1, 1.2)
caixa('prateleira', (-.59, .59), (.292, .372), (.998, 1.014), INOX, .006, 2, 1.2)
for x in (-.5, 0, .5):
    torno('rebite', [(.009, 0), (.007, .004), (0, .005)], CROMO, (x, .325, .965), '-Y', 8)
# óleo e sal
torno('oleo', [(.027, 0), (.030, .006), (.030, .085), (.024, .10), (.012, .106)], AMARELO, (.40, .332, 1.014), lados=12, dens=1.3)
torno('bico', [(.016, .104), (.016, .114), (.010, .118), (.004, .150), (0, .151)], VERM, (.40, .332, 1.014), lados=12)
torno('rotulo', [(.0308, .03), (.0312, .032), (.0312, .066), (.0308, .068)], BRANCO, (.40, .332, 1.014), lados=12)
torno('sal', [(.023, 0), (.025, .005), (.020, .058)], BRANCO, (.49, .332, 1.014), lados=14, dens=1.3)
torno('tampa_sal', [(.0215, .056), (.0215, .07), (.012, .082), (0, .085)], CROMO, (.49, .332, 1.014), lados=14)

# ---------- junta tudo, abre UV ----------
for o in partes:
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
bpy.context.view_layer.objects.active = partes[0]
bpy.ops.object.join()
ob = bpy.context.object
ob.name = ob.data.name = 'chapa'
bpy.ops.object.shade_smooth_by_angle(angle=math.radians(50))
for md in list(ob.modifiers):
    bpy.ops.object.modifier_apply(modifier=md.name)
w = ob.modifiers.new('wn', 'WEIGHTED_NORMAL'); w.keep_sharp = True; w.weight = 80
bpy.ops.object.modifier_apply(modifier='wn')
ob.data.uv_layers.new(name='UVMap')
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0, scale_to_bounds=False)
bpy.ops.uv.average_islands_scale()
bm = bmesh.from_edit_mesh(ob.data)
uvl, dens = bm.loops.layers.uv.active, bm.faces.layers.float['dens']
for f in bm.faces:
    for lp in f.loops:
        lp[uvl].uv *= f[dens]
bmesh.update_edit_mesh(ob.data)
bpy.ops.uv.pack_islands(rotate=True, margin_method='FRACTION', margin=.005)
bpy.ops.object.mode_set(mode='OBJECT')
ob.data.calc_loop_triangles()
print('TRIANGULOS', len(ob.data.loop_triangles), 'medidas', [round(v, 3) for v in ob.dimensions])

# ---------- assa: cor, brilho e sombra de contato ----------
cena.render.engine = 'CYCLES'
cena.cycles.device = 'CPU'
cena.render.bake.margin = 6
cena.world = bpy.data.worlds.new('w')
cena.world.light_settings.distance = .22
bpy.ops.mesh.primitive_plane_add(size=6)
chao = bpy.context.object
bpy.context.view_layer.objects.active = ob
chao.select_set(False); ob.select_set(True)


def assar(tipo, amostras):
    img = bpy.data.images.new(tipo, TAM, TAM, float_buffer=True)
    img.colorspace_settings.name = 'Non-Color'
    for m in ob.data.materials:
        t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = img
        m.node_tree.nodes.active = t
    cena.cycles.samples = amostras
    kw = {'pass_filter': {'COLOR'}} if tipo == 'DIFFUSE' else {}
    bpy.ops.object.bake(type=tipo, **kw)
    a = np.empty(TAM * TAM * 4, np.float32); img.pixels.foreach_get(a)
    return a.reshape(TAM, TAM, 4)[..., :3]


cor, rug, ao = assar('DIFFUSE', 8), assar('ROUGHNESS', 4), assar('AO', 64)
ao = np.clip(ao[..., :1], 0, 1)
sombra = np.array([.30, .17, .13])  # sombra quente, nunca preta
final = cor * (sombra + (1 - sombra) * ao ** .9)
srgb = np.where(final <= .0031308, final * 12.92, 1.055 * np.clip(final, 0, 1) ** (1 / 2.4) - .055)


def imagem(nome, rgb, tam, cs):
    im = bpy.data.images.new(nome, TAM, TAM)
    im.colorspace_settings.name = cs
    px = np.ones((TAM, TAM, 4), np.float32); px[..., :3] = np.clip(rgb, 0, 1)
    im.pixels.foreach_set(px.ravel()); im.update()
    if tam != TAM: im.scale(tam, tam)
    im.pack()
    return im


mr = np.zeros((TAM, TAM, 3), np.float32); mr[..., 1] = rug[..., 0]  # G = rugosidade, B = metal (0)
i_cor, i_rug = imagem('chapa_cor', srgb, TAM, 'sRGB'), imagem('chapa_rug', mr, 512, 'Non-Color')

unico = bpy.data.materials.new('chapa_atlas'); unico.use_nodes = True
n, l = unico.node_tree.nodes, unico.node_tree.links
p = next(x for x in n if x.type == 'BSDF_PRINCIPLED')
t = n.new('ShaderNodeTexImage'); t.image = i_cor; l.new(t.outputs[0], p.inputs['Base Color'])
t = n.new('ShaderNodeTexImage'); t.image = i_rug; s = n.new('ShaderNodeSeparateColor')
l.new(t.outputs[0], s.inputs[0]); l.new(s.outputs[1], p.inputs['Roughness']); l.new(s.outputs[2], p.inputs['Metallic'])
ob.data.materials.clear(); ob.data.materials.append(unico)
ob.data.polygons.foreach_set('material_index', [0] * len(ob.data.polygons))
for nome in ('dens', 'xad'):
    if nome in ob.data.attributes: ob.data.attributes.remove(ob.data.attributes[nome])
bpy.data.objects.remove(chao)

for nome, pos in [('ponto_uso', (0, -.65, 0))] + [(f'slot_{i + 1}', (x, 0, .87)) for i, x in enumerate((-.36, -.12, .12, .36))]:
    e = bpy.data.objects.new(nome, None); e.location = pos; e.empty_display_size = .05
    cena.collection.objects.link(e)
bpy.ops.export_scene.gltf(filepath=SAIDA, export_format='GLB', export_yup=True, export_image_format='AUTO', export_animations=False)
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(BLEND), compress=True)
print('OK', os.path.getsize(SAIDA) // 1024, 'KB')
