import math, random
import bpy, bmesh
from mathutils import Vector
from lib import begin_item, group, CTX, lathe, plain, tube, cyl, sphere, box, extrude_profile, glass, emit, torus, _new, _from_bm, smooth, bevel
from common import steel, chrome

P = math.pi
VERMELHO = '#E4572E'
CREME = '#FFF6E8'
CREME2 = '#F3E2C7'
MENTA = '#8FD3C1'
MOSTARDA = '#F2C94C'
TEXTO = '#4A3428'


def item(nome, rotulo, construir):
    def fn(m):
        r = begin_item(nome, CTX['bcol'], rotulo)
        construir()
        return r
    return fn


def mats():
    return {
        'verm': plain('Vermelho casa', VERMELHO, 0.62),
        'verm_esc': plain('Vermelho costura', '#B23E22', 0.7),
        'creme': plain('Creme', CREME, 0.55),
        'creme2': plain('Creme escuro', CREME2, 0.6),
        'menta': plain('Menta', MENTA, 0.55),
        'mostarda': plain('Mostarda', MOSTARDA, 0.5),
        'inox': steel(),
        'cromo': chrome(),
        'tecido': plain('Tecido branco', '#FBF7EF', 0.85, sheen=0.4),
        'ouro': plain('Ouro', '#E9B13A', 0.22, 1.0),
        'ouro_claro': plain('Ouro claro', '#F7D774', 0.18, 1.0),
        'escuro': plain('Escuro', '#3B2E28', 0.6),
        'borracha': plain('Borracha', '#2E2A28', 0.8),
    }


def loft(nome, aneis, mat, fechar_topo=False, fechar_base=False, parent=None):
    bm = bmesh.new()
    rs = [[bm.verts.new(p) for p in anel] for anel in aneis]
    n = len(rs[0])
    for a, b in zip(rs, rs[1:]):
        for j in range(n):
            k = (j + 1) % n
            bm.faces.new((a[j], a[k], b[k], b[j]))
    if fechar_base:
        bm.faces.new(rs[0][::-1])
    if fechar_topo:
        bm.faces.new(rs[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    o = _new(nome, _from_bm(bm, nome), (0, 0, 0), (0, 0, 0), parent, mat)
    smooth(o, None)
    return o


def fundir(nome, objs, voxel=0.004):
    bpy.context.view_layer.update()
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.convert(target='MESH')
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    m = o.modifiers.new('r', 'REMESH')
    m.mode = 'VOXEL'
    m.voxel_size = voxel
    m.use_smooth_shade = True
    bpy.ops.object.modifier_apply(modifier='r')
    o.name = nome
    return o


def hamburguer_bordado(nome, M, s=1.0):
    g = group(nome)
    def perfil(pts, z0, esp, m, d):
        return extrude_profile(nome + d, [(x * s, (z + z0) * s) for x, z in pts], esp * s, (0, 0, 0), m, rot=(P / 2, 0, 0), parent=g, bev=0.0015 * s)
    pao_cima = [(-0.035 + 0.07 * i / 12, 0.004 + 0.026 * math.sin(P * i / 12) ** 0.7) for i in range(13)] + [(0.035, 0.0), (-0.035, 0.0)]
    perfil(pao_cima[:13] + [(0.035, 0.0), (-0.035, 0.0)], 0.006, 0.006, M['mostarda'], '_pao_cima')
    alface = [(-0.039 + 0.078 * i / 10, 0.004 * (i % 2)) for i in range(11)] + [(0.037, -0.006), (-0.037, -0.006)]
    perfil(alface, 0.004, 0.0065, plain('Verde alface', '#6FAE5E', 0.6), '_alface')
    perfil([(-0.04, 0.0), (0.04, 0.0), (0.03, -0.006), (0.0, -0.011), (-0.03, -0.006)], -0.001, 0.007, M['mostarda'], '_queijo')
    perfil([(-0.037, 0.0), (0.037, 0.0), (0.038, -0.011), (-0.038, -0.011)], -0.006, 0.0075, plain('Carne', '#6B3A26', 0.7), '_carne')
    pao_baixo = [(-0.034, 0.0), (0.034, 0.0), (0.032, -0.009), (-0.032, -0.009)]
    perfil(pao_baixo, -0.019, 0.006, M['mostarda'], '_pao_baixo')
    for i, (x, z) in enumerate([(-0.015, 0.024), (0.0, 0.03), (0.016, 0.024), (-0.006, 0.019), (0.01, 0.018)]):
        sphere(nome + f'_gergelim{i}', 0.0028 * s, (x * s, -0.0075 * s, (z + 0.006) * s), M['creme'], 8, 4, scale=(1.3, 0.7, 0.8), parent=g)
    return g


def make_bone():
    M = mats()
    rx, ry, h = 0.15, 0.16, 0.15
    n = 18
    pr = [(rx * math.cos(t), h * math.sin(t)) for t in (i * (P / 2) / n for i in range(n + 1))]
    pr[-1] = (0.0, h)
    pr = [(0.0, 0.008), (rx * 0.94, 0.008), (rx * 0.985, 0.0)] + pr
    copa = lathe('bone_copa', pr, (0, 0, 0), M['verm'], 36, scale=(1, ry / rx, 1), sharp=None)
    for k in range(6):
        a = k * math.tau / 6 + P / 6
        pts = []
        for i in range(10):
            t = i * (P / 2) / 9
            pts.append((rx * math.cos(t) * math.cos(a) * 1.012, ry * math.cos(t) * math.sin(a) * 1.012, h * math.sin(t) * 1.012))
        tube(f'bone_costura{k}', pts, 0.0026, mat=M['verm_esc'], res=3)
    botao = sphere('bone_botao', 0.016, (0, 0, h + 0.002), M['verm'], 14, 7, scale=(1, 1, 0.55))
    for k in range(3):
        a = k * P / 3 + P / 2.2
        pts = []
        t = 0.55
        cx, cy = rx * 0.98 * math.cos(a), ry * 0.98 * math.sin(a)
        for i in range(3):
            tt = 0.25 + 0.6 * i / 2
            pts.append((rx * math.cos(tt) * math.cos(a) * 1.01, ry * math.cos(tt) * math.sin(a) * 1.01, h * math.sin(tt) * 1.01))
        cyl(f'bone_ilhos{k}', 0.006, 0.003, pts[1], M['verm_esc'], 10, bev=0.0008, rot=(0, (P / 2 - 0.85), a))
    a0, a1 = math.radians(198), math.radians(342)
    m = 24
    def borda(a):
        return rx * math.cos(a), ry * math.sin(a)
    fora, dentro = [], []
    for i in range(m + 1):
        a = a0 + (a1 - a0) * i / m
        x, y = borda(a)
        t = math.sin(P * i / m) ** 0.75
        dentro.append((x * 0.995, y * 0.995))
        fora.append((x * (1 + 0.08 * t), y - 0.135 * t))
    pts = fora + dentro[::-1]
    aba = extrude_profile('bone_aba', pts, 0.015, (0, 0, 0.0), M['verm'], bev=0.0035, seg=2)
    for v in aba.data.vertices:
        x, y = v.co.x, v.co.y
        dist = max(0.0, -y - 0.12)
        v.co.z += -0.03 * (x / 0.17) ** 2 - 0.12 * dist + 0.004
    fundir('bone_tecido', [copa, botao, aba], 0.0035)
    phi = math.radians(32)
    y = -ry * math.cos(phi) - 0.002
    z = h * math.sin(phi)
    nrm = Vector((0, -math.cos(phi) / ry, math.sin(phi) / h)).normalized()
    ang = math.atan2(nrm.z, -nrm.y)
    g = hamburguer_bordado('bone_logo', M, 1.15)
    g.location = (0, y, z)
    g.rotation_euler = (-ang, 0, 0)


def toque(prefixo, M, mfaixa, mcorpo, mpuff, estrela=False):
    rb = 0.138
    n = 40
    aneis = []
    for z, r in [(0.0, rb * 0.985), (0.004, rb), (0.105, rb * 1.025), (0.112, rb * 1.035)]:
        aneis.append([(r * math.cos(i * math.tau / n), r * math.sin(i * math.tau / n), z) for i in range(n)])
    aneis.append([(rb * 0.9 * math.cos(i * math.tau / n), rb * 0.9 * math.sin(i * math.tau / n), 0.112) for i in range(n)])
    partes = [loft(prefixo + '_faixa', aneis, mfaixa, fechar_topo=True, fechar_base=True)]
    partes.append(torus(prefixo + '_debrum', rb * 1.03, 0.006, (0, 0, 0.108), mfaixa, 40, 6))
    pregas = 14
    aneis = []
    nz = 6
    for iz in range(nz + 1):
        t = iz / nz
        z = 0.11 + 0.11 * t
        r0 = rb * (1.0 + 0.16 * t * t)
        anel = []
        for i in range(n * 2):
            a = i * math.tau / (n * 2)
            r = r0 * (1 + 0.035 * (0.4 + t) * math.cos(pregas * a))
            anel.append((r * math.cos(a), r * math.sin(a), z))
        aneis.append(anel)
    partes.append(loft(prefixo + '_corpo', aneis, mcorpo, fechar_topo=True, fechar_base=True))
    partes.append(sphere(prefixo + '_puff_centro', 0.118, (0, 0, 0.268), mpuff, 22, 12, scale=(1, 1, 0.82)))
    for k in range(6):
        a = k * math.tau / 6 + 0.3
        partes.append(sphere(prefixo + f'_puff{k}', 0.09, (0.105 * math.cos(a), 0.105 * math.sin(a), 0.235), mpuff, 18, 10, scale=(1, 1, 0.85)))
    fundir(prefixo + '_tecido', partes, 0.004)
    if estrela:
        pts = []
        for i in range(10):
            a = P / 2 + i * P / 5
            r = 0.026 if i % 2 == 0 else 0.011
            pts.append((r * math.cos(a), r * math.sin(a)))
        ang = math.atan2(0.0035, 0.101)
        extrude_profile(prefixo + '_estrela', pts, 0.006, (0, -rb * 1.012, 0.057), M['ouro_claro'], rot=(P / 2 - ang, 0, 0), bev=0.0018)


def make_chef():
    M = mats()
    toque('chef', M, M['tecido'], M['tecido'], M['tecido'])


def make_dourado():
    M = mats()
    toque('dourado', M, M['ouro'], M['ouro'], M['ouro'], estrela=True)


def make_estufa():
    M = mats()
    W, D, H = 0.8, 0.5, 0.6
    zb, zt = 0.125, 0.515
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(f'estufa_pe{sx}{sy}', 0.022, 0.022, (sx * (W / 2 - 0.06), sy * (D / 2 - 0.06), 0), M['borracha'], 16, r2=0.026, bev=0.004)
    box('estufa_base', (W, D, zb - 0.022), (0, 0, 0.022 + (zb - 0.022) / 2), M['verm'], 0.03, 3)
    box('estufa_painel', (W * 0.62, 0.01, 0.06), (0, -D / 2 - 0.002, 0.075), M['creme'], 0.012, 2)
    cyl('estufa_botao', 0.022, 0.022, (-0.17, -D / 2 - 0.004, 0.075), M['creme2'], 20, bev=0.005, rot=(P / 2, 0, 0))
    box('estufa_botao_marca', (0.005, 0.006, 0.022), (-0.17, -D / 2 - 0.027, 0.084), M['verm_esc'], 0.002, 1)
    cyl('estufa_mostrador', 0.03, 0.01, (0.0, -D / 2 - 0.001, 0.075), M['creme2'], 24, bev=0.003, rot=(P / 2, 0, 0))
    cyl('estufa_mostrador_face', 0.024, 0.004, (0.0, -D / 2 - 0.011, 0.075), M['creme'], 24, bev=0.0, rot=(P / 2, 0, 0))
    box('estufa_ponteiro', (0.003, 0.003, 0.018), (0.005, -D / 2 - 0.016, 0.082), M['verm_esc'], 0.0, 1, rot=(0, -0.6, 0))
    sphere('estufa_luzinha', 0.011, (0.16, -D / 2 - 0.003, 0.075), emit('Luz ligada', '#7BD36A', 6), 12, 6)
    for i, x in enumerate((0.21, 0.245, 0.28)):
        box(f'estufa_grade{i}', (0.008, 0.006, 0.04), (x, -D / 2 - 0.002, 0.075), M['verm_esc'], 0.002, 1)
    box('estufa_piso', (W - 0.08, D - 0.08, 0.01), (0, 0, zb + 0.005), M['inox'], 0.003, 1)
    box('estufa_fundo_interno', (W - 0.08, 0.012, zt - zb), (0, D / 2 - 0.05, (zb + zt) / 2), plain('Interno quente', '#FBE3A8', 0.5), 0.004, 1)
    hp = zt - zb
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(f'estufa_poste{sx}{sy}', (0.04, 0.04, hp + 0.01), (sx * (W / 2 - 0.035), sy * (D / 2 - 0.035), zb + hp / 2), M['verm'], 0.014, 2)
    vid = glass('Vidro estufa', '#fff7ea', 0.02)
    box('estufa_vidro_frente', (W - 0.1, 0.008, hp - 0.01), (0, -D / 2 + 0.035, zb + hp / 2), vid, 0.0, 1)
    for sx in (-1, 1):
        box(f'estufa_vidro_lado{sx}', (0.008, D - 0.1, hp - 0.01), (sx * (W / 2 - 0.035), 0, zb + hp / 2), vid, 0.0, 1)
    for k, sx in enumerate((-1, 1)):
        box(f'estufa_porta_tras{k}', (W / 2 - 0.06, 0.008, hp - 0.02), (sx * (W / 4 - 0.02), D / 2 - 0.03 + k * 0.012, zb + hp / 2), vid, 0.0, 1)
        box(f'estufa_puxador{k}', (0.012, 0.02, 0.07), (sx * 0.06, D / 2 - 0.012 + k * 0.012, zb + hp / 2), M['creme'], 0.004, 1)
    for i, z in enumerate((0.165, 0.33)):
        box(f'estufa_prateleira{i}', (W - 0.1, D - 0.14, 0.008), (0, 0.005, z), M['inox'], 0.002, 1)
        box(f'estufa_aba{i}', (W - 0.1, 0.008, 0.018), (0, -(D - 0.14) / 2 + 0.005, z + 0.009), M['inox'], 0.002, 1)
        for sx in (-1, 1):
            box(f'estufa_suporte{i}{sx}', (0.012, D - 0.14, 0.012), (sx * (W / 2 - 0.058), 0.005, z - 0.01), M['inox'], 0.003, 1)
    box('estufa_teto', (W + 0.02, D + 0.02, 0.085), (0, 0, zt + 0.0425), M['verm'], 0.032, 3)
    box('estufa_faixa_teto', (W + 0.024, D + 0.024, 0.016), (0, 0, zt + 0.012), M['creme'], 0.007, 2)
    box('estufa_lampada', (W - 0.16, 0.05, 0.012), (0, 0.06, zt - 0.006), emit('Luz quente', '#FFC266', 9), 0.005, 1)
    box('estufa_lampada_frente', (W - 0.16, 0.025, 0.012), (0, -D / 2 + 0.07, zt - 0.006), emit('Luz quente', '#FFC266', 9), 0.005, 1)
    box('estufa_brilho', (W - 0.16, D - 0.16, 0.004), (0, 0.0, zb + 0.012), plain('Reflexo quente', '#F9DFA6', 0.4, 0.6), 0.0, 1)
    for i in range(5):
        box(f'estufa_respiro{i}', (0.012, 0.16, 0.008), (-0.06 + i * 0.03, 0.06, zt + 0.087), M['verm_esc'], 0.004, 1)


SLOTS_ESTUFA = [(-0.27 + 0.18 * i, -0.01, z) for z in (0.17, 0.335) for i in range(4)]


def pontos_estufa(me):
    p = [('ponto_uso', (0, -0.85, 0))]
    for i, s in enumerate(SLOTS_ESTUFA):
        p.append((f'slot_{i + 1}', s))
    return p


def make_pia():
    M = mats()
    W, D = 1.2, 0.6
    zt = 0.85
    box('pia_rodape', (W - 0.08, D - 0.1, 0.07), (0, 0.02, 0.035), M['escuro'], 0.01, 1)
    box('pia_armario', (W - 0.04, D - 0.05, zt - 0.05 - 0.07), (0, 0.0, 0.07 + (zt - 0.12) / 2), M['creme'], 0.03, 3)
    for k, x in enumerate((-0.29, 0.29)):
        box(f'pia_porta{k}', (0.52, 0.02, 0.58), (x, -(D - 0.05) / 2 - 0.006, 0.43), M['menta'], 0.025, 3)
        box(f'pia_almofada{k}', (0.4, 0.01, 0.44), (x, -(D - 0.05) / 2 - 0.018, 0.43), plain('Menta clara', '#A9E0D1', 0.55), 0.02, 2)
        cyl(f'pia_puxador{k}', 0.018, 0.022, (x + (0.2 if x < 0 else -0.2), -(D - 0.05) / 2 - 0.022, 0.6), M['mostarda'], 18, r2=0.012, bev=0.005, rot=(P / 2, 0, 0))
    bx0, bx1 = -0.53, -0.07
    by0, by1 = -0.2, 0.17
    esp = 0.045
    zc = zt - esp / 2
    box('pia_tampo_esq', (bx0 + W / 2 + 0.01, D + 0.02, esp), ((-W / 2 - 0.01 + bx0) / 2, 0, zc), M['inox'], 0.012, 2)
    box('pia_tampo_dir', (W / 2 + 0.01 - bx1, D + 0.02, esp), ((W / 2 + 0.01 + bx1) / 2, 0, zc), M['inox'], 0.012, 2)
    box('pia_tampo_frente', (bx1 - bx0 + 0.02, by0 + D / 2 + 0.01, esp), ((bx0 + bx1) / 2, (-D / 2 - 0.01 + by0) / 2, zc), M['inox'], 0.012, 2)
    box('pia_tampo_tras', (bx1 - bx0 + 0.02, D / 2 + 0.01 - by1, esp), ((bx0 + bx1) / 2, (D / 2 + 0.01 + by1) / 2, zc), M['inox'], 0.012, 2)
    prof = 0.2
    zf = zt - prof
    cuba = plain('Inox cuba', '#b9bdc2', 0.3, 1.0)
    box('pia_cuba_fundo', (bx1 - bx0, by1 - by0, 0.01), ((bx0 + bx1) / 2, (by0 + by1) / 2, zf), cuba, 0.004, 1)
    for k, (sz, lc) in enumerate([((0.01, by1 - by0, prof), (bx0 + 0.005, (by0 + by1) / 2, zf + prof / 2)),
                                  ((0.01, by1 - by0, prof), (bx1 - 0.005, (by0 + by1) / 2, zf + prof / 2)),
                                  ((bx1 - bx0, 0.01, prof), ((bx0 + bx1) / 2, by0 + 0.005, zf + prof / 2)),
                                  ((bx1 - bx0, 0.01, prof), ((bx0 + bx1) / 2, by1 - 0.005, zf + prof / 2))]):
        box(f'pia_cuba_parede{k}', sz, lc, cuba, 0.003, 1)
    cyl('pia_ralo', 0.032, 0.006, ((bx0 + bx1) / 2, (by0 + by1) / 2, zf + 0.004), M['cromo'], 20, bev=0.002)
    cyl('pia_ralo_furo', 0.02, 0.004, ((bx0 + bx1) / 2, (by0 + by1) / 2, zf + 0.008), M['escuro'], 20, bev=0.0)
    box('pia_espelho', (W + 0.02, 0.035, 0.09), (0, D / 2 - 0.006, zt + 0.045), M['creme2'], 0.014, 2)
    for i in range(10):
        box(f'pia_azulejo{i}', (0.1, 0.006, 0.06), (-W / 2 + 0.07 + i * 0.118, D / 2 - 0.026, zt + 0.045), M['menta'] if i % 2 else M['creme'], 0.008, 1)
    fx, fy = (bx0 + bx1) / 2, by1 + 0.07
    cyl('pia_torneira_base', 0.03, 0.03, (fx, fy, zt), M['cromo'], 20, bev=0.006)
    tube('pia_torneira_bico', [(fx, fy, zt + 0.02), (fx, fy, zt + 0.17), (fx, fy - 0.05, zt + 0.22), (fx, fy - 0.12, zt + 0.19), (fx, fy - 0.15, zt + 0.15)], 0.014, mat=M['cromo'], res=6)
    cyl('pia_torneira_ponta', 0.017, 0.02, (fx, fy - 0.15, zt + 0.135), M['cromo'], 16, bev=0.004)
    for k, (dx, cor) in enumerate([(-0.085, '#D64541'), (0.085, '#5B9BD5')]):
        cyl(f'pia_registro{k}', 0.018, 0.04, (fx + dx, fy, zt), M['cromo'], 16, bev=0.004)
        sphere(f'pia_manopla{k}', 0.022, (fx + dx, fy, zt + 0.05), M['cromo'], 14, 7, scale=(1, 1, 0.7))
        cyl(f'pia_tampinha{k}', 0.012, 0.006, (fx + dx, fy, zt + 0.062), plain(f'Tampinha {k}', cor, 0.5), 14, bev=0.002)
    for i in range(7):
        x = 0.02 + i * 0.075
        box(f'pia_canelura{i}', (0.035, 0.36, 0.006), (x + 0.05, -0.01, zt + 0.002), M['inox'], 0.002, 1)
    rx0, rx1, ry0, ry1 = 0.1, 0.55, -0.17, 0.15
    zr = zt + 0.03
    ar = plain('Arame escorredor', '#dfe3e6', 0.3, 1.0)
    for z in (zr, zr + 0.05):
        tube(f'pia_escorredor_aro{z:.2f}', [(rx0, ry0, z), (rx1, ry0, z), (rx1, ry1, z), (rx0, ry1, z)], 0.005, mat=ar, bez=False, res=1, closed=True)
    for sx in (rx0, rx1):
        for sy in (ry0, ry1):
            tube(f'pia_escorredor_pe{sx}{sy}', [(sx, sy, zt + 0.006), (sx, sy, zr + 0.05)], 0.005, mat=ar, bez=False, res=1)
    for i in range(9):
        x = rx0 + 0.04 + i * (rx1 - rx0 - 0.08) / 8
        for sy, alt in ((ry0 + 0.03, 0.09), (ry1 - 0.03, 0.13)):
            tube(f'pia_dente{i}{sy:.2f}', [(x, sy, zr), (x, sy, zr + alt)], 0.0035, mat=ar, bez=False, res=1)
    for i in range(5):
        y = ry0 + 0.03 + i * (ry1 - ry0 - 0.06) / 4
        tube(f'pia_grade{i}', [(rx0, y, zr), (rx1, y, zr)], 0.0035, mat=ar, bez=False, res=1)
    cyl('pia_porta_talher', 0.045, 0.11, (rx1 + 0.012, ry1 - 0.06, zt), ar, 16, bev=0.004)
    for i, (dx, dy) in enumerate([(-0.012, 0.0), (0.01, 0.012), (0.012, -0.012)]):
        tube(f'pia_talher{i}', [(rx1 + 0.012 + dx, ry1 - 0.06 + dy, zt + 0.06), (rx1 + 0.012 + dx * 1.6, ry1 - 0.06 + dy * 1.6, zt + 0.17)], 0.005, mat=M['cromo'], bez=False, res=1)
    box('pia_esponja', (0.09, 0.055, 0.03), (bx0 + 0.02, by0 - 0.06, zt + 0.015), M['mostarda'], 0.01, 2)
    box('pia_esponja_verde', (0.09, 0.055, 0.012), (bx0 + 0.02, by0 - 0.06, zt + 0.036), plain('Verde esponja', '#6FAE5E', 0.7), 0.005, 1)
    lathe('pia_detergente', [(0, 0), (0.032, 0), (0.034, 0.01), (0.034, 0.11), (0.02, 0.135), (0.012, 0.14), (0.012, 0.16), (0, 0.16)], (-0.025, by1 + 0.06, zt), M['menta'], 18)
    cyl('pia_detergente_tampa', 0.014, 0.025, (-0.025, by1 + 0.06, zt + 0.155), M['verm'], 12, bev=0.003)
    box('pia_detergente_rotulo', (0.04, 0.004, 0.045), (-0.025, by1 + 0.06 - 0.034, zt + 0.06), M['creme'], 0.002, 1)


PIA_TORNEIRA = (-0.3, 0.24 - 0.15, 0.85 + 0.125)


def pontos_pia(me):
    p = [('ponto_uso', (0, -0.75, 0)), ('pilha_suja', (-0.3, -0.015, 0.66)), ('torneira', PIA_TORNEIRA)]
    for i in range(6):
        x = 0.1 + 0.04 + (i + 1) * (0.45 - 0.08) / 8 + (0.45 - 0.08) / 16
        p.append((f'prato_limpo_{i + 1}', (x, -0.01, 0.85 + 0.03 + 0.135)))
    return p


ROT_PRATOS = (0, P / 2, 0)


def make_trilho():
    M = mats()
    W = 0.9
    zb = 0.42
    for sx in (-1, 1):
        x = sx * (W / 2 - 0.03)
        cyl(f'trilho_pe{sx}', 0.045, 0.012, (x, 0, 0), M['inox'], 20, bev=0.004)
        cyl(f'trilho_haste{sx}', 0.011, zb - 0.012, (x, 0, 0.012), M['inox'], 14, bev=0.002)
        cyl(f'trilho_tampa{sx}', 0.017, 0.012, (x, 0, zb - 0.006), M['inox'], 14, bev=0.003)
    u = [(-0.018, 0.016), (-0.018, -0.016), (0.018, -0.016), (0.018, 0.016), (0.012, 0.016), (0.012, -0.01), (-0.012, -0.01), (-0.012, 0.016)]
    extrude_profile('trilho_barra', u, W, (-W / 2, 0, zb), M['inox'], rot=(0, P / 2, 0), bev=0.0025)
    rnd = random.Random(4)
    for i in range(16):
        x = -W / 2 + 0.05 + i * (W - 0.1) / 15
        sphere(f'trilho_bolinha{i}', 0.0095, (x, -0.003, zb - 0.017), M['cromo'], 10, 6)
    cores = [VERMELHO, MENTA, MOSTARDA]
    for k, x in enumerate((-0.215, 0.0, 0.215)):
        madeira = plain(f'Pregador {k}', cores[k], 0.55)
        for s in (-1, 1):
            box(f'trilho_pregador{k}{s}', (0.016, 0.008, 0.072), (x, -0.026 + s * 0.006, zb - 0.045), madeira, 0.003, 1)
        torus(f'trilho_mola{k}', 0.008, 0.0022, (x, -0.026, zb - 0.032), M['cromo'], 12, 5, rot=(0, P / 2, 0))


def pontos_trilho(me):
    zb = 0.42
    p = [('barra', (0, 0, zb))]
    for k, x in enumerate((-0.215, 0.0, 0.215)):
        p.append((f'prendedor_{k + 1}', (x, -0.026, zb - 0.08)))
    return p


def make_prato():
    r = 0.131
    pr = [(0, 0), (r * 0.58, 0), (r * 0.62, 0.006), (r * 0.66, 0.012), (r * 0.92, 0.026), (r, 0.036), (r * 0.985, 0.04), (r * 0.9, 0.031), (r * 0.64, 0.016), (0, 0.015)]
    lathe('prato_limpo', pr, (0, 0, 0), plain('Porcelana branca', '#FFFDF6', 0.18, coat=0.6), 40, sharp=None)
    torus('prato_filete', r * 0.95, 0.0016, (0, 0, 0.0335), plain('Filete creme', CREME2, 0.4), 40, 4)


ITENS = [
    ('chapeu_bone', item('chapeu_bone', 'Boné da casa', make_bone), 800, 512, None, 'produtos/uniforme'),
    ('chapeu_chef', item('chapeu_chef', 'Chapéu de chef', make_chef), 800, 512, None, 'produtos/uniforme'),
    ('chapeu_dourado', item('chapeu_dourado', 'Chapéu dourado', make_dourado), 800, 512, None, 'produtos/uniforme'),
    ('estufa_carnes', item('estufa_carnes', 'Estufa de carnes', make_estufa), 5000, 1024, pontos_estufa, 'cozinha'),
    ('pia_cozinha', item('pia_cozinha', 'Pia com escorredor', make_pia), 5000, 1024, pontos_pia, 'cozinha'),
    ('trilho_comandas', item('trilho_comandas', 'Trilho de comandas', make_trilho), 2000, 512, pontos_trilho, 'loja/lanchonete'),
    ('prato_limpo', item('prato_limpo', 'Prato limpo', make_prato), 400, 256, None, 'produtos/lanchonete'),
]

ROTACOES = {('pia_cozinha', 'prato_limpo_%d' % i): ROT_PRATOS for i in range(1, 7)}
