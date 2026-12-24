"""Estilo da chapa v3 (Claude, 23/12) virado biblioteca: paleta, formas e o assar/exportar.
Rodar com o pacote bpy 5.3 (python3 script.py ...), sem abrir o Blender."""
import bpy, bmesh, math, os
import numpy as np
from mathutils import Vector, Matrix

partes, vidros = [], []
P = {}
CATEGORIA = {}
CATS = ['atlas', 'pintura', 'detalhe', 'metal', 'puxador', 'madeira']
# cor que a textura tem em cada categoria (o fator = cor desejada / esta)
BASE = {'pintura': '#F3EFE9', 'detalhe': '#F5F1EB', 'metal': None, 'puxador': '#EDEDED', 'madeira': '#E8DECF'}
# cores padrão neutras
PADRAO = {'pintura': '#CBBFAE', 'detalhe': '#F8F2E6', 'metal': None, 'puxador': '#D9A845', 'madeira': '#C98E5B'}
_grupos = {}


def lin(h):
    h = h.lstrip('#')
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c) + (1,)


def mat(nome, a, b=None, rug=.5, escala=(6, 6, 6), detalhe=3, faixa=(.35, .65)):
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


def xadrez(nome='pano', claro='#FFF3E2', forte='#D64541', meio='#F0A08E'):
    m = mat(nome, claro, None, .9)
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
    r = n.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].color = lin(claro); r.color_ramp.elements[1].color = lin(forte)
    e = r.color_ramp.elements.new(.5); e.color = lin(meio)
    l.new(d.outputs[0], r.inputs[0]); l.new(r.outputs[0], p.inputs['Base Color'])
    return m


def iniciar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    partes.clear(); vidros.clear(); _grupos.clear()
    # pintura/detalhe/puxador/madeira saem quase brancos na textura: a cor vem do fator do material
    # (baseColorFactor), que o jogo pode trocar. metal e o resto ficam com a cor de verdade.
    P.update(
        coral=mat('coral', '#F3EFE9', '#F7F4EF', .38),
        coral_esc=mat('coral_escuro', '#DAD3C9', '#DFD9D0', .42),
        creme=mat('creme', '#F7F4EF', '#F2EEE7', .42),
        inox=mat('inox', '#C6D3DB', '#CDD9E0', .3, (2, 260, 260), 2),
        inox_v=mat('inox_lado', '#C6D3DB', '#CDD9E0', .3, (260, 2, 260), 2),
        inox_z=mat('inox_alto', '#C6D3DB', '#CDD9E0', .3, (260, 260, 2), 2),
        cromo=mat('cromo', '#DCE2E5', None, .22),
        calha=mat('calha', '#7E7A74', '#938C82', .35, (5, 30, 5)),
        dentro=mat('dentro', '#857668', '#8E8072', .7),
        preto=mat('preto', '#3A3230', None, .5),
        azul=mat('azul', '#4F8FC4', '#5B9BCF', .4),
        latao=mat('latao', '#EDEDED', None, .35),
        led=mat('led', '#FFB638', None, .3),
        amarelo=mat('amarelo', '#F2BE3E', '#F6CB58', .35),
        verm=mat('vermelho', '#D64541', None, .4),
        branco=mat('branco', '#FFF6E8', None, .5),
        madeira=mat('madeira', '#EFE6DB', '#DDD0BF', .6, (3, 3, 40), 4),
        madeira_cl=mat('madeira_clara', '#F7F1E9', '#EBE1D3', .6, (3, 40, 3), 4),
        verde=mat('verde', '#7DB46C', '#8CC07A', .5),
        menta=mat('menta', '#A9D8C4', '#B5DECC', .45),
        papel=mat('papel', '#F4E7CF', '#EBDABC', .85),
        tijolo=mat('tijolo', '#B8684A', '#A95C40', .8, (8, 8, 8), 4),
        tijolo2=mat('tijolo_escuro', '#9C5338', '#A85D41', .8, (8, 8, 8), 4),
        reboco=mat('reboco', '#F3EFE9', '#E9E3DA', .85, (14, 14, 14), 5),
        carvao=mat('carvao', '#4A3A33', '#2E2522', .9, (20, 20, 20), 3),
        brasa=mat('brasa', '#FF8A3D', '#FFB638', .6, (16, 16, 16), 3),
        pano=xadrez('pano', '#F5F0E8', '#A99C8C', '#D3C9BC'),
        pano_azul=xadrez('pano_azul', '#FFF3E2', '#4F8FC4', '#A9C6E0'),
    )
    CATEGORIA.clear()
    for k, c in (('coral', 'pintura'), ('coral_esc', 'pintura'), ('reboco', 'pintura'), ('creme', 'detalhe'),
                 ('inox', 'metal'), ('inox_v', 'metal'), ('inox_z', 'metal'), ('cromo', 'metal'),
                 ('latao', 'puxador'), ('madeira', 'madeira'), ('madeira_cl', 'madeira')):
        CATEGORIA[P[k].name] = c
    v = bpy.data.materials.new('vidro')
    v.use_nodes = True
    p = v.node_tree.nodes['Principled BSDF']
    p.inputs['Base Color'].default_value = lin('#E8F4F8')
    p.inputs['Roughness'].default_value = .05
    p.inputs['Alpha'].default_value = .12
    try:
        v.surface_render_method = 'BLENDED'
    except Exception:
        pass
    P['vidro'] = v
    return P


# ---------- formas ----------
def guarda(bm, nome, m, densidade=1.0, grupo=None, recalc=True):
    if recalc:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me); bm.free()
    me.materials.append(m)
    o = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(o)
    for pol in me.polygons:
        pol.use_smooth = True
    if m is P.get('vidro'):
        vidros.append(o)
        return o
    a = me.attributes.new('dens', 'FLOAT', 'FACE')
    a.data.foreach_set('value', [densidade] * len(me.polygons))
    t = me.attributes.new('tinta', 'INT', 'FACE')
    t.data.foreach_set('value', [CATS.index(CATEGORIA.get(m.name, 'atlas'))] * len(me.polygons))
    g = me.attributes.new('grupo', 'INT', 'FACE')
    k = 0
    if grupo:
        k = _grupos.setdefault(grupo, len(_grupos) + 1)
    g.data.foreach_set('value', [k] * len(me.polygons))
    partes.append(o)
    return o


def caixa(nome, x, y, z, m, chanfro=.01, seg=2, dens=1.0, sem=(), grupo=None):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        v.co = Vector([l[0] + (c + .5) * (l[1] - l[0]) for c, l in zip(v.co, (x, y, z))])
    if chanfro:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=chanfro, segments=seg, profile=.5, affect='EDGES')
    bm.normal_update()
    fora = [f for f in bm.faces for s in sem if f.normal['xyz'.index(s[1])] * (1 if s[0] == '+' else -1) > .99]
    bmesh.ops.delete(bm, geom=fora, context='FACES')
    return guarda(bm, nome, m, dens, grupo, recalc=not fora)


def torno(nome, perfil, m, centro=(0, 0, 0), eixo='Z', lados=20, dens=1.0, grupo=None):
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
    giro = {'Z': Matrix(), '-Y': Matrix.Rotation(math.pi / 2, 4, 'X'), 'Y': Matrix.Rotation(-math.pi / 2, 4, 'X'),
            'X': Matrix.Rotation(math.pi / 2, 4, 'Y')}[eixo]
    bm.transform(Matrix.Translation(centro) @ giro)
    return guarda(bm, nome, m, dens, grupo)


def prisma(nome, contorno, x0, x1, m, chanfro=.004, dens=1.0, grupo=None):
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
    return guarda(bm, nome, m, dens, grupo)


def prisma_x(nome, contorno, y0, y1, m, chanfro=.004, dens=1.0):
    """Contorno (x, z) esticado em Y."""
    o = prisma(nome, [(-x, z) for x, z in contorno], y0, y1, m, chanfro, dens)
    o.data.transform(Matrix.Rotation(-math.pi / 2, 4, 'Z'))
    return o


def tubo(nome, pontos, r, m, lados=8, dens=1.0, grupo=None):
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
    return guarda(bm, nome, m, dens, grupo)


def esfera(nome, centro, raios, m, seg=12, aneis=8, dens=1.0):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=aneis, radius=1)
    bm.transform(Matrix.Translation(centro) @ Matrix.Diagonal((*raios, 1)))
    return guarda(bm, nome, m, dens)


def pe_cromo(x, y, alt=.09):
    """O pé da chapa: sapata cromada redonda."""
    torno('pe', [(.0, 0), (.036, 0), (.04, .012), (.028, .024), (.024, alt)], P['cromo'], (x, y, 0), lados=12, dens=.6)


def respiro(x0, x1, z0, n, y, passo=.035, alt=.014):
    for k in range(n):
        caixa('respiro', (x0, x1), (y - .0145, y), (z0 + k * passo, z0 + k * passo + alt), P['preto'], .004, 1, sem=('+y',))


def pano_pendurado(x0, x1, barra, nx=10, comp=.2, m=None, frente=-1):
    """Pano de prato xadrez dobrado numa barra (cy, cz) que corre em X."""
    bm = bmesh.new()
    cam = bm.loops.layers.uv.new('tmp')
    r = .0165
    cy, cz = barra
    s = frente
    perfil = [(cy - s * r, cz - comp * .5), (cy - s * r, cz - .04), (cy - s * r, cz)]
    perfil += [(cy - s * r * math.cos(a), cz + r * math.sin(a)) for a in (math.pi / 3, 2 * math.pi / 3)]
    perfil += [(cy + s * r, cz - d) for d in np.linspace(0, comp, 5)]
    dist = [0]
    for a, b in zip(perfil, perfil[1:]):
        dist.append(dist[-1] + math.dist(a, b))
    grade = []
    for j, (y, z) in enumerate(perfil):
        solto = max(0, cz - z) / comp
        lin_ = []
        for i in range(nx + 1):
            u = i / nx
            onda = math.sin(u * math.pi * 5) * .009 * solto
            abre = (u - .5) * .022 * solto
            frente_ = (y - cy) * s > 0
            lin_.append((bm.verts.new((x0 + (x1 - x0) * u + abre, y + s * abs(solto) * .004 + (s * onda if frente_ else 0), z + .006 * solto * math.sin(u * 7))),
                         u * (x1 - x0) / .03, dist[j] / .03))
        grade.append(lin_)
    for a, b in zip(grade, grade[1:]):
        for i in range(nx):
            q = (a[i], a[i + 1], b[i + 1], b[i])
            f = bm.faces.new([v[0] for v in q])
            for lp, v in zip(f.loops, q):
                lp[cam].uv = v[1:]
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.004)
    o = guarda(bm, 'pano', m or P['pano'], 1.6)
    marcar_xadrez(o)
    return o


def marcar_xadrez(o, uv='tmp'):
    me = o.data
    at = me.attributes.new('xad', 'FLOAT_VECTOR', 'CORNER')
    uvs = me.uv_layers[uv]
    for i in range(len(me.loops)):
        c = uvs.uv[i].vector
        at.data[i].vector = (c.x, c.y, 0)
    me.uv_layers.remove(uvs)


def xadrez_plano(nome, x, y, z, m=None, quad=.03):
    """Caixa fina com o xadrez projetado de cima (toalha, tapetinho)."""
    o = caixa(nome, x, y, z, m or P['pano'], .003, 1, 1.4)
    me = o.data
    at = me.attributes.new('xad', 'FLOAT_VECTOR', 'CORNER')
    for lp in me.loops:
        v = me.vertices[lp.vertex_index].co
        at.data[lp.index].vector = (v.x / quad, v.y / quad, 0)
    return o


# ---------- junta, abre UV, assa e exporta ----------
def finalizar(nome, empties, saida, blend, tam=1024, ao_amostras=64, chao=True, mostrar_tri=True, cores=None):
    cena = bpy.context.scene
    for o in bpy.context.scene.objects:
        o.select_set(False)
    for o in partes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = partes[0]
    bpy.ops.object.join()
    ob = bpy.context.object
    ob.name = ob.data.name = nome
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
    print('TRIANGULOS', nome, len(ob.data.loop_triangles), 'medidas', [round(v, 3) for v in ob.dimensions], flush=True)

    cena.render.engine = 'CYCLES'
    cena.cycles.device = 'CPU'
    cena.render.bake.margin = 6
    cena.world = bpy.data.worlds.new('w')
    cena.world.light_settings.distance = .22
    plano = None
    if chao:
        bpy.ops.mesh.primitive_plane_add(size=6)
        plano = bpy.context.object
    for o in vidros:
        o.hide_render = True
    bpy.context.view_layer.objects.active = ob
    for o in cena.objects:
        o.select_set(False)
    ob.select_set(True)

    def assar(tipo, amostras):
        img = bpy.data.images.new(tipo, tam, tam, float_buffer=True)
        img.colorspace_settings.name = 'Non-Color'
        for m in ob.data.materials:
            t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = img
            m.node_tree.nodes.active = t
        cena.cycles.samples = amostras
        kw = {'pass_filter': {'COLOR'}} if tipo == 'DIFFUSE' else {}
        bpy.ops.object.bake(type=tipo, **kw)
        a = np.empty(tam * tam * 4, np.float32); img.pixels.foreach_get(a)
        return a.reshape(tam, tam, 4)[..., :3]

    cor, rug, ao = assar('DIFFUSE', 8), assar('ROUGHNESS', 4), assar('AO', ao_amostras)
    ao = np.clip(ao[..., :1], 0, 1)
    sombra = np.array([.30, .17, .13])
    final = cor * (sombra + (1 - sombra) * ao ** .9)
    srgb = np.where(final <= .0031308, final * 12.92, 1.055 * np.clip(final, 0, 1) ** (1 / 2.4) - .055)

    def imagem(n, rgb, t, cs):
        im = bpy.data.images.new(n, tam, tam)
        im.colorspace_settings.name = cs
        px = np.ones((tam, tam, 4), np.float32); px[..., :3] = np.clip(rgb, 0, 1)
        im.pixels.foreach_set(px.ravel()); im.update()
        if t != tam: im.scale(t, t)
        im.pack()
        return im

    mr = np.zeros((tam, tam, 3), np.float32); mr[..., 1] = rug[..., 0]
    i_cor, i_rug = imagem(f'{nome}_cor', srgb, tam, 'sRGB'), imagem(f'{nome}_rug', mr, tam // 2, 'Non-Color')
    tv = [0] * len(ob.data.polygons); ob.data.attributes['tinta'].data.foreach_get('value', tv)
    presentes = sorted(set(tv))
    padrao = dict(PADRAO); padrao.update(cores or {})
    ob.data.materials.clear()
    for ci in presentes:
        cat = CATS[ci]
        mt = bpy.data.materials.new(f'{nome}_{cat}'); mt.use_nodes = True
        n, l = mt.node_tree.nodes, mt.node_tree.links
        p = next(x for x in n if x.type == 'BSDF_PRINCIPLED')
        t = n.new('ShaderNodeTexImage'); t.image = i_cor
        if BASE.get(cat) and padrao.get(cat):
            fator = [min(1.0, a_ / max(b_, 1e-4)) for a_, b_ in zip(lin(padrao[cat])[:3], lin(BASE[cat])[:3])]
            mx = n.new('ShaderNodeMix'); mx.data_type = 'RGBA'; mx.blend_type = 'MULTIPLY'
            mx.inputs['Factor'].default_value = 1.0
            l.new(t.outputs[0], mx.inputs[6]); mx.inputs[7].default_value = (*fator, 1)
            l.new(mx.outputs[2], p.inputs['Base Color'])
        else:
            l.new(t.outputs[0], p.inputs['Base Color'])
        t2 = n.new('ShaderNodeTexImage'); t2.image = i_rug; s_ = n.new('ShaderNodeSeparateColor')
        l.new(t2.outputs[0], s_.inputs[0]); l.new(s_.outputs[1], p.inputs['Roughness']); l.new(s_.outputs[2], p.inputs['Metallic'])
        ob.data.materials.append(mt)
    ob.data.polygons.foreach_set('material_index', [presentes.index(v) for v in tv])
    if plano:
        bpy.data.objects.remove(plano)

    # grupos com nome próprio (o código acha a peça pelo nome)
    grupos = ob.data.attributes['grupo']
    gvals = [0] * len(ob.data.polygons); grupos.data.foreach_get('value', gvals)
    for gnome, k in _grupos.items():
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='DESELECT')
        bpy.ops.object.mode_set(mode='OBJECT')
        gv = [0] * len(ob.data.polygons); ob.data.attributes['grupo'].data.foreach_get('value', gv)
        ob.data.polygons.foreach_set('select', [v == k for v in gv])
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.separate(type='SELECTED')
        bpy.ops.object.mode_set(mode='OBJECT')
        novo = [o for o in bpy.context.selected_objects if o is not ob][0]
        novo.name = novo.data.name = gnome
        novo.select_set(False)
        bpy.context.view_layer.objects.active = ob
    for o in [ob] + [bpy.data.objects[g] for g in _grupos]:
        for a in ('dens', 'xad', 'grupo', 'tinta'):
            if a in o.data.attributes: o.data.attributes.remove(o.data.attributes[a])

    if vidros:
        for o in cena.objects:
            o.select_set(False)
        for o in vidros:
            o.hide_render = False
            o.select_set(True)
        ob.select_set(True)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.object.join()
        ob.data.calc_loop_triangles()
        print('COM_VIDRO', len(ob.data.loop_triangles), flush=True)
    for e_nome, pos in empties:
        e = bpy.data.objects.new(e_nome, None); e.location = pos; e.empty_display_size = .05
        cena.collection.objects.link(e)
    total = sum(len(o.data.loop_triangles) for o in cena.objects if o.type == 'MESH' and (o.data.calc_loop_triangles() or True))
    print('TOTAL_TRI', nome, total, flush=True)
    os.makedirs(os.path.dirname(os.path.abspath(saida)), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=saida, export_format='GLB', export_yup=True, export_image_format='AUTO', export_animations=False)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(blend), compress=True)
    print('OK', nome, os.path.getsize(saida) // 1024, 'KB', flush=True)
    return ob
