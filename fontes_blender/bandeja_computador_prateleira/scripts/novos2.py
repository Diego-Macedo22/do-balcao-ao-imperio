import math, random
import bpy, bmesh
from mathutils import Vector
from lib import cyl, box, lathe, torus, tube, plain, _mat, _cached, rgb, _new, _from_bm, smooth
from novos import item, mats, loft, anel_ret, caixa_redonda, P, VERMELHO, CREME, CREME2, MENTA, MOSTARDA

ES_X, ES_Y, ES_Z = 1.1, 0.42, 1.5
ES_ANDARES = (0.14, 0.58, 1.02, 1.46)
ES_POSTE = 0.0125


def inox_ranhurado(name, c1, c2, passo=0.025):
    def f():
        m, nt, b = _mat(name)
        tc = nt.nodes.new('ShaderNodeTexCoord')
        sep = nt.nodes.new('ShaderNodeSeparateXYZ')
        nt.links.new(tc.outputs['Object'], sep.inputs[0])
        mul = nt.nodes.new('ShaderNodeMath')
        mul.operation = 'MULTIPLY'
        mul.inputs[1].default_value = 1.0 / passo
        nt.links.new(sep.outputs['Z'], mul.inputs[0])
        fr = nt.nodes.new('ShaderNodeMath')
        fr.operation = 'FRACT'
        nt.links.new(mul.outputs[0], fr.inputs[0])
        lt = nt.nodes.new('ShaderNodeMath')
        lt.operation = 'LESS_THAN'
        lt.inputs[1].default_value = 0.22
        nt.links.new(fr.outputs[0], lt.inputs[0])
        mix = nt.nodes.new('ShaderNodeMix')
        mix.data_type = 'RGBA'
        mix.inputs['A'].default_value = rgb(c1)
        mix.inputs['B'].default_value = rgb(c2)
        nt.links.new(lt.outputs[0], mix.inputs['Factor'])
        nt.links.new(mix.outputs['Result'], b.inputs['Base Color'])
        b.inputs['Roughness'].default_value = 0.32
        b.inputs['Metallic'].default_value = 0.55
        m.diffuse_color = rgb(c1)
        m['kind'] = 'proc'
        return m
    return _cached(name, f)


def cerdas_mat(name, c1, c2, ponta, z_ponta=0.035, faixas=260.0):
    def f():
        m, nt, b = _mat(name)
        tc = nt.nodes.new('ShaderNodeTexCoord')
        sep = nt.nodes.new('ShaderNodeSeparateXYZ')
        nt.links.new(tc.outputs['Object'], sep.inputs[0])
        nz = nt.nodes.new('ShaderNodeTexNoise')
        nz.inputs['Scale'].default_value = 1.0
        nz.inputs['Detail'].default_value = 2.0
        comb = nt.nodes.new('ShaderNodeCombineXYZ')
        mx = nt.nodes.new('ShaderNodeMath')
        mx.operation = 'MULTIPLY'
        mx.inputs[1].default_value = faixas
        nt.links.new(sep.outputs['X'], mx.inputs[0])
        my = nt.nodes.new('ShaderNodeMath')
        my.operation = 'MULTIPLY'
        my.inputs[1].default_value = faixas * 0.6
        nt.links.new(sep.outputs['Y'], my.inputs[0])
        nt.links.new(mx.outputs[0], comb.inputs['X'])
        nt.links.new(my.outputs[0], comb.inputs['Y'])
        mz = nt.nodes.new('ShaderNodeMath')
        mz.operation = 'MULTIPLY'
        mz.inputs[1].default_value = 4.0
        nt.links.new(sep.outputs['Z'], mz.inputs[0])
        nt.links.new(mz.outputs[0], comb.inputs['Z'])
        nt.links.new(comb.outputs[0], nz.inputs['Vector'])
        rampa = nt.nodes.new('ShaderNodeValToRGB')
        el = rampa.color_ramp.elements
        el[0].position, el[0].color = 0.35, rgb(c2)
        el[1].position, el[1].color = 0.65, rgb(c1)
        nt.links.new(nz.outputs['Fac'], rampa.inputs['Fac'])
        g = nt.nodes.new('ShaderNodeMapRange')
        g.inputs['From Min'].default_value = z_ponta + 0.012
        g.inputs['From Max'].default_value = z_ponta - 0.008
        nt.links.new(sep.outputs['Z'], g.inputs['Value'])
        mix = nt.nodes.new('ShaderNodeMix')
        mix.data_type = 'RGBA'
        mix.inputs['B'].default_value = rgb(ponta)
        nt.links.new(g.outputs['Result'], mix.inputs['Factor'])
        nt.links.new(rampa.outputs['Color'], mix.inputs['A'])
        nt.links.new(mix.outputs['Result'], b.inputs['Base Color'])
        b.inputs['Roughness'].default_value = 0.7
        m.diffuse_color = rgb(c1)
        m['kind'] = 'proc'
        return m
    return _cached(name, f)


def _barra(nome, a, b, r, mat, lados=6, tampa=True):
    a, b = Vector(a), Vector(b)
    d = (b - a)
    eixo = d.normalized()
    ref = Vector((0, 0, 1)) if abs(eixo.z) < 0.9 else Vector((1, 0, 0))
    u = eixo.cross(ref).normalized()
    v = eixo.cross(u).normalized()
    bm = bmesh.new()
    an = []
    for p in (a, b):
        an.append([bm.verts.new(p + (u * math.cos(i * math.tau / lados) + v * math.sin(i * math.tau / lados)) * r) for i in range(lados)])
    for j in range(lados):
        k = (j + 1) % lados
        bm.faces.new((an[0][j], an[0][k], an[1][k], an[1][j]))
    if tampa:
        bm.faces.new(an[0][::-1])
        bm.faces.new(an[1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = _new(nome, _from_bm(bm, nome), (0, 0, 0), (0, 0, 0), None, mat)
    smooth(o, 50)
    return o


def make_estante():
    M = mats()
    inox = plain('Inox claro', '#DCDDDB', 0.3, 0.55)
    inox_esc = plain('Inox sombra', '#B9BCBB', 0.38, 0.5)
    poste = inox_ranhurado('Inox poste', '#E2E3E1', '#A9ADAC')
    pe = plain('Pé menta', MENTA, 0.45, coat=0.2)
    px, py = ES_X / 2 - 0.0205, ES_Y / 2 - 0.0205
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * px, sy * py
            cyl(f'est_poste{sx}{sy}', ES_POSTE, ES_Z - 0.045, (x, y, 0.03), poste, 16, bev=0.0)
            lathe(f'est_pe{sx}{sy}', [(0.0, 0.0), (0.019, 0.0), (0.02, 0.008), (0.016, 0.022), (0.0135, 0.034), (0.0, 0.034)], (x, y, 0.0), pe, 16, sharp=None)
            lathe(f'est_tampa{sx}{sy}', [(0.0, 0.0), (0.015, 0.0), (0.0155, 0.006), (0.012, 0.014), (0.0, 0.017)], (x, y, ES_Z - 0.017), pe, 16, sharp=None)
    largura = ES_X - 2 * ES_POSTE - 0.03
    fundo = ES_Y - 2 * ES_POSTE - 0.03
    for k, z in enumerate(ES_ANDARES):
        zt = z - 0.005
        for sx in (-1, 1):
            for sy in (-1, 1):
                lathe(f'est_colar{k}{sx}{sy}', [(0.0, 0.0), (0.0205, 0.0), (0.0175, 0.032), (0.0145, 0.036)], (sx * px, sy * py, zt - 0.03), inox_esc, 10, sharp=None)
        aro = 0.007
        hx, hy = ES_X / 2 - 0.022, ES_Y / 2 - 0.022
        for sy in (-1, 1):
            _barra(f'est_frente{k}{sy}', (-hx, sy * hy, zt), (hx, sy * hy, zt), aro, inox, 8)
            _barra(f'est_frente_b{k}{sy}', (-hx, sy * hy, zt - 0.03), (hx, sy * hy, zt - 0.03), aro * 0.6, inox, 5)
            n = 10
            for i in range(n):
                x0 = -hx + 2 * hx * i / n
                x1 = -hx + 2 * hx * (i + 1) / n
                za, zb = (zt, zt - 0.03) if i % 2 == 0 else (zt - 0.03, zt)
                _barra(f'est_zig{k}{sy}{i}', (x0, sy * hy, za), (x1, sy * hy, zb), 0.0028, inox, 4, False)
        for sx in (-1, 1):
            _barra(f'est_lado{k}{sx}', (sx * hx, -hy, zt), (sx * hx, hy, zt), aro, inox, 8)
            _barra(f'est_lado_b{k}{sx}', (sx * hx, -hy, zt - 0.03), (sx * hx, hy, zt - 0.03), aro * 0.6, inox, 5)
        nfios = 28
        for i in range(nfios):
            x = -hx + 0.02 + (2 * hx - 0.04) * i / (nfios - 1)
            _barra(f'est_fio{k}_{i}', (x, -hy, zt + 0.0035), (x, hy, zt + 0.0035), 0.0024, inox, 4, False)
        for t in (-0.18, 0.18):
            _barra(f'est_trave{k}{t}', (t * hx / 0.5 * 0.5 - 0.0, -hy, zt - 0.005), (t * hx / 0.5 * 0.5, hy, zt - 0.005), 0.0045, inox_esc, 5, False)
        for sy in (-0.5, 0.0, 0.5):
            _barra(f'est_long{k}{sy}', (-hx, sy * hy, zt - 0.002), (hx, sy * hy, zt - 0.002), 0.0028, inox_esc, 4, False)


def pontos_estante(me):
    p = []
    xs = [-0.39, -0.13, 0.13, 0.39]
    n = 1
    for z in ES_ANDARES[::-1]:
        for x in xs:
            p.append((f'slot_{n}', (x, -0.01, z)))
            n += 1
    return p


VM_Z = 1.28
VM_CERDA_TOPO = 0.145
VM_CERDA_LARG = 0.27
VM_ANGULO = 0.04


def make_vassoura_moderna():
    M = mats()
    verm = plain('Plástico vermelho', VERMELHO, 0.38, coat=0.25)
    verm_esc = plain('Plástico vermelho escuro', '#C24A27', 0.45)
    creme = plain('Etiqueta creme', CREME, 0.5)
    cabo = plain('Cabo creme', '#F4EBDA', 0.28, coat=0.5)
    grip = plain('Empunhadura menta', MENTA, 0.6)
    cerda = cerdas_mat('Cerdas menta', MENTA, '#6FBCA9', CREME, z_ponta=0.03)
    aneis = []
    rnd = random.Random(7)
    nx, ny = 16, 6
    zt = VM_CERDA_TOPO + 0.012
    for k in range(7):
        t = k / 6
        z0 = zt * (1 - t)
        w = VM_CERDA_LARG / 2 + 0.018 * t
        e = 0.024 + 0.008 * t
        anel = []
        for i in range(nx):
            anel.append((-w + 2 * w * i / (nx - 1), -e, 0))
        for j in range(1, ny):
            anel.append((w, -e + 2 * e * j / ny, 0))
        for i in range(nx):
            anel.append((w - 2 * w * i / (nx - 1), e, 0))
        for j in range(1, ny):
            anel.append((-w, e - 2 * e * j / ny, 0))
        pts = [(x, y, z0) for x, y, _ in anel]
        aneis.append(pts)
    aneis2 = []
    for k, pts in enumerate(aneis):
        t = k / 6
        novo = []
        for x, y, _ in pts:
            w = VM_CERDA_LARG / 2 + 0.018 * t
            corte = VM_ANGULO * (0.5 - x / (2 * w))
            z = zt + (corte - zt) * t
            if k == 6:
                z += rnd.uniform(0.0, 0.004)
            novo.append((x, y, z))
        aneis2.append(novo)
    loft('vassoura_cerdas', aneis2[::-1], cerda, True, True, angulo=None)
    for i in range(14):
        x = -0.13 + 0.26 * i / 13 + rnd.uniform(-0.003, 0.003)
        lado = -1 if i % 2 else 1
        y = lado * (0.03 + rnd.uniform(0.0, 0.004))
        xt = x * 1.12 + rnd.uniform(-0.006, 0.006)
        w = VM_CERDA_LARG / 2 + 0.018
        zb = VM_ANGULO * (0.5 - xt / (2 * w)) + rnd.uniform(-0.006, 0.002)
        tube(f'vassoura_fio{i}', [(x, y * 0.85, zt - 0.03), (x * 1.06, y, (zt + zb) / 2), (xt, y * 1.06, max(0.002, zb))], 0.0018, mat=cerda, res=2)
    hz = VM_CERDA_TOPO
    caixa_redonda('vassoura_base', VM_CERDA_LARG + 0.03, 0.062, 0.045, 0.02, (0, 0, hz), verm, n=4)
    caixa_redonda('vassoura_etiqueta', VM_CERDA_LARG - 0.07, 0.004, 0.022, 0.008, (0, -0.0325, hz + 0.011), creme, n=3)
    aneis = []
    for k in range(6):
        t = k / 5
        z = hz + 0.04 + 0.06 * t
        hx = (VM_CERDA_LARG / 2 - 0.02) * (1 - t) ** 1.6 + 0.02
        hy = 0.026 * (1 - t) + 0.017
        aneis.append(anel_ret(hx, hy, min(hx, hy) * 0.95, z, 5))
    loft('vassoura_ombro', aneis, verm, fechar_topo=True, angulo=None)
    lathe('vassoura_rosca', [(0.0, 0.0), (0.02, 0.0), (0.02, 0.006), (0.018, 0.008), (0.02, 0.012), (0.018, 0.014), (0.02, 0.018), (0.018, 0.02), (0.0155, 0.032), (0.0, 0.032)], (0, 0, hz + 0.095), verm_esc, 16, sharp=None)
    cyl('vassoura_cabo', 0.0115, VM_Z - hz - 0.12 - 0.03, (0, 0, hz + 0.115), cabo, 16, bev=0.0)
    lathe('vassoura_grip', [(0.0, 0.0), (0.0125, 0.0), (0.014, 0.008), (0.0145, 0.03), (0.0138, 0.06), (0.0145, 0.09), (0.014, 0.142), (0.0125, 0.15), (0.0, 0.15)], (0, 0, VM_Z - 0.2), grip, 16, sharp=None)
    for i in range(6):
        torus(f'vassoura_grip_anel{i}', 0.0146, 0.0016, (0, 0, VM_Z - 0.19 + 0.024 * i), grip, 16, 4)
    lathe('vassoura_ponta', [(0.0, 0.0), (0.0135, 0.0), (0.0145, 0.012), (0.013, 0.03), (0.008, 0.042), (0.0, 0.044)], (0, 0, VM_Z - 0.044), verm, 16, sharp=None)
    torus('vassoura_furo', 0.0085, 0.0028, (0, 0, VM_Z - 0.022), verm_esc, 14, 5, rot=(P / 2, 0, 0))


ITENS = [
    ('prateleira_cozinha', item('prateleira_cozinha', 'Estante de restaurante', make_estante), 5000, 1024, pontos_estante, 'loja/lanchonete'),
]
VASSOURA = ('vassoura', item('vassoura', 'Vassoura moderna', make_vassoura_moderna), 1150, 512)
ROTACOES = {}
