import math, random
import bpy, bmesh
from mathutils import Vector
from lib import begin_item, group, CTX, lathe, plain, tube, cyl, sphere, box, extrude_profile, torus, _new, _from_bm, smooth, bevel, wood, noisy, _mat, _cached, rgb

P = math.pi
VERMELHO = '#E4572E'
CREME = '#FFF6E8'
CREME2 = '#F3E2C7'
MENTA = '#8FD3C1'
MOSTARDA = '#F2C94C'
TEXTO = '#4A3428'
BEGE = '#E9DDBF'
BEGE2 = '#E2D6B8'


def item(nome, rotulo, construir):
    def fn(m):
        r = begin_item(nome, CTX['bcol'], rotulo)
        construir()
        return r
    return fn


def mats():
    return {
        'verm': plain('Vermelho casa', VERMELHO, 0.45, coat=0.3),
        'verm_esc': plain('Vermelho escuro', '#B23E22', 0.6),
        'creme': plain('Creme', CREME, 0.55),
        'creme2': plain('Creme escuro', CREME2, 0.6),
        'menta': plain('Menta', MENTA, 0.45, coat=0.2),
        'menta_esc': plain('Menta escura', '#6BB8A5', 0.5),
        'mostarda': plain('Mostarda', MOSTARDA, 0.5),
        'bege': plain('Plástico bege', BEGE, 0.42),
        'bege2': plain('Plástico bege escuro', BEGE2, 0.5),
        'tecla': plain('Tecla bege', '#F1E8D2', 0.45),
        'fio': plain('Fio bege', '#CDBE9C', 0.55),
        'escuro': plain('Escuro', '#3B2E28', 0.6),
        'madeira': wood('Madeira mel', '#DDAE78', '#C4925E', axis='X', grain=5.0, rough=0.55, rand=0.06),
        'madeira_y': wood('Madeira mel Y', '#DDAE78', '#C4925E', axis='Y', grain=5.0, rough=0.55, rand=0.06),
        'madeira_z': wood('Madeira mel Z', '#DDAE78', '#C4925E', axis='Z', grain=5.0, rough=0.55, rand=0.06),
        'madeira_esc': wood('Madeira escura', '#C99566', '#AD7A4C', axis='Z', grain=5.0, rough=0.6, rand=0.06),
        'cabo': wood('Madeira cabo', '#E2B985', '#C08E5B', axis='Z', grain=3.0, rough=0.5, rand=0.04, stretch=0.08),
        'palha': noisy('Palha', '#EBCB85', '#C99A4E', scale=60.0, rough=0.75, bump=0.08, detail=3.0),
        'algodao': noisy('Algodão', '#FBF4E4', '#E6D9BE', scale=40.0, rough=0.9, bump=0.05, sheen=0.4),
        'agua': plain('Água', '#9FD6E6', 0.08, coat=0.6),
        'tela': plain('Vidro da tela', '#33504D', 0.12, coat=1.0),
        'led': plain('LED verde', '#7CE08A', 0.3),
        'arame': plain('Arame', '#D9DDE0', 0.3, 1.0),
    }


def xadrez(name, c_fundo, c_linha, tam=0.03):
    def f():
        m, nt, b = _mat(name)
        tc = nt.nodes.new('ShaderNodeTexCoord')
        sep = nt.nodes.new('ShaderNodeSeparateXYZ')
        nt.links.new(tc.outputs['Object'], sep.inputs[0])
        faixas = []
        for eixo in ('X', 'Y'):
            mul = nt.nodes.new('ShaderNodeMath')
            mul.operation = 'MULTIPLY'
            mul.inputs[1].default_value = 1.0 / tam
            nt.links.new(sep.outputs[eixo], mul.inputs[0])
            fr = nt.nodes.new('ShaderNodeMath')
            fr.operation = 'FRACT'
            nt.links.new(mul.outputs[0], fr.inputs[0])
            lt = nt.nodes.new('ShaderNodeMath')
            lt.operation = 'LESS_THAN'
            lt.inputs[1].default_value = 0.5
            nt.links.new(fr.outputs[0], lt.inputs[0])
            faixas.append(lt)
        soma = nt.nodes.new('ShaderNodeMath')
        soma.operation = 'ADD'
        nt.links.new(faixas[0].outputs[0], soma.inputs[0])
        nt.links.new(faixas[1].outputs[0], soma.inputs[1])
        meio = nt.nodes.new('ShaderNodeMath')
        meio.operation = 'MULTIPLY'
        meio.inputs[1].default_value = 0.5
        nt.links.new(soma.outputs[0], meio.inputs[0])
        cr = nt.nodes.new('ShaderNodeValToRGB')
        el = cr.color_ramp.elements
        cr.color_ramp.interpolation = 'CONSTANT'
        el[0].position, el[0].color = 0.0, rgb(c_fundo)
        el[1].position, el[1].color = 0.75, rgb(c_linha)
        e = el.new(0.25)
        mix = [a * 0.5 + b * 0.5 for a, b in zip(rgb(c_fundo), rgb(c_linha))]
        e.color = mix
        nt.links.new(meio.outputs[0], cr.inputs['Fac'])
        nt.links.new(cr.outputs['Color'], b.inputs['Base Color'])
        b.inputs['Roughness'].default_value = 0.85
        m.diffuse_color = rgb(c_fundo)
        m['kind'] = 'proc'
        return m
    return _cached(name, f)


def anel_ret(hx, hy, r, z, n=5):
    r = max(0.003, min(r, hx, hy))
    pts = []
    cs = [(hx - r, hy - r, 0), (-hx + r, hy - r, P / 2), (-hx + r, -hy + r, P), (hx - r, -hy + r, 1.5 * P)]
    for cx, cy, a0 in cs:
        for i in range(n):
            a = a0 + (P / 2) * i / (n - 1)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a), z))
    return pts


def loft(nome, aneis, mat, fechar_topo=False, fechar_base=False, parent=None, angulo=None):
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
    smooth(o, angulo)
    return o


def caixa_redonda(nome, sx, sy, sz, r, loc, mat, n=4, parent=None):
    hx, hy = sx / 2, sy / 2
    rz = min(r, sz / 2, sx / 2 - 0.002, sy / 2 - 0.002)
    aneis = []
    m = 3
    for i in range(m + 1):
        a = -P / 2 + (P / 2) * i / m
        aneis.append(anel_ret(hx - rz + rz * math.cos(a), hy - rz + rz * math.cos(a), r - rz + rz * math.cos(a), rz + rz * math.sin(a), n))
    for i in range(m + 1):
        a = (P / 2) * i / m
        aneis.append(anel_ret(hx - rz + rz * math.cos(a), hy - rz + rz * math.cos(a), r - rz + rz * math.cos(a), sz - rz + rz * math.sin(a), n))
    aneis = [[(x + loc[0], y + loc[1], z + loc[2]) for x, y, z in a] for a in aneis]
    return loft(nome, aneis, mat, True, True, parent)



BJ_X, BJ_Y, BJ_Z = 0.42, 0.30, 0.025
BJ_FUNDO = 0.0045


def make_bandeja():
    M = mats()
    hx, hy, R = BJ_X / 2, BJ_Y / 2, 0.04
    perfil = [(-0.012, 0.0), (-0.005, 0.0035), (0.0, 0.019), (-0.0015, BJ_Z), (-0.0075, BJ_Z - 0.001),
              (-0.0135, 0.0075), (-0.019, BJ_FUNDO)]
    aneis = [anel_ret(hx + d, hy + d, R + d, z, 5) for d, z in perfil]
    loft('bandeja_corpo', aneis, M['verm'], fechar_topo=True, fechar_base=True, angulo=55)
    papel = xadrez('Papel xadrez', '#FFF8EA', '#F09A7E', 0.028)
    w, d = 0.34, 0.235
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in [(-w / 2, -d / 2, 0), (w / 2, -d / 2, 0), (w / 2, d / 2, 0), (-w / 2, d / 2, 0)]]
    bm.faces.new(vs)
    _new('bandeja_papel', _from_bm(bm, 'bandeja_papel'), (0.004, 0.003, BJ_FUNDO + 0.0008), (0, 0, math.radians(-2.5)), None, papel)


def pontos_bandeja(me):
    z = BJ_FUNDO + 0.001
    return [('lanche', (-0.095, 0.0, z)), ('fritas', (0.1, 0.055, z)), ('copo', (0.105, -0.065, z))]



MC_X, MC_Y, MC_Z = 1.4, 0.7, 0.8
TELA_C = (0.0, 0.0, 0.0)


def make_computador():
    global TELA_C
    M = mats()
    esp = 0.035
    caixa_redonda('mesa_tampo', MC_X, MC_Y, esp, 0.03, (0, 0, MC_Z - esp), M['madeira'], n=4)
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (MC_X / 2 - 0.06), sy * (MC_Y / 2 - 0.06)
            box(f'mesa_perna{sx}{sy}', (0.045, 0.045, MC_Z - esp), (x, y, (MC_Z - esp) / 2), M['madeira_z'], 0.008, 2)
            cyl(f'mesa_ponteira{sx}{sy}', 0.022, 0.012, (x, y, 0), M['escuro'], 12, bev=0.003)
    for sy in (-1, 1):
        box(f'mesa_saia_x{sy}', (MC_X - 0.17, 0.02, 0.07), (0, sy * (MC_Y / 2 - 0.06), MC_Z - esp - 0.035), M['madeira'], 0.004, 1)
    for sx in (-1, 1):
        box(f'mesa_saia_y{sx}', (0.02, MC_Y - 0.17, 0.07), (sx * (MC_X / 2 - 0.06), 0, MC_Z - esp - 0.035), M['madeira_y'], 0.004, 1)
    box('mesa_trava', (MC_X - 0.17, 0.03, 0.03), (0, MC_Y / 2 - 0.06, 0.16), M['madeira'], 0.005, 1)

    z0 = MC_Z
    mx, my = 0.0, 0.1
    caixa_redonda('crt_pe', 0.22, 0.2, 0.02, 0.04, (mx, my, z0), M['bege2'], n=4)
    cyl('crt_pescoco', 0.05, 0.035, (mx, my, z0 + 0.018), M['bege2'], 16, bev=0.005)
    zb = z0 + 0.05
    fw, fh, fd = 0.40, 0.37, 0.05
    yf = my - 0.17
    caixa_redonda('crt_moldura', fw, fd, fh, 0.02, (mx, yf + fd / 2, zb), M['bege'], n=4)
    aneis = []
    trs = [(0.0, fw * 0.96, fh * 0.94, 0.03), (0.09, fw * 0.92, fh * 0.9, 0.035), (0.22, fw * 0.72, fh * 0.72, 0.045), (0.34, fw * 0.5, fh * 0.52, 0.05)]
    for dy, w, h, r in trs:
        cz = zb + fh / 2 - (fh - h) * 0.25
        aneis.append([(mx + px, yf + fd - 0.005 + dy, cz + py) for px, py, _ in anel_ret(w / 2, h / 2, r, 0, 4)])
    loft('crt_traseira', aneis, M['bege'], fechar_topo=True, angulo=50)
    for i in range(5):
        box(f'crt_respiro{i}', (0.012, 0.18, 0.004), (mx - 0.1 + i * 0.05, yf + fd + 0.2, zb + fh * 0.78), M['bege2'], 0.0015, 1, rot=(math.radians(-14), 0, 0))
    vw, vh = 0.315, 0.255
    cz = zb + fh / 2 + 0.025
    nx, nz = 12, 10
    bm = bmesh.new()
    grid = []
    for j in range(nz + 1):
        lin = []
        for i in range(nx + 1):
            u = -1 + 2 * i / nx
            v = -1 + 2 * j / nz
            x, z = u * vw / 2, v * vh / 2
            bojo = 0.016 * (1 - u * u) * (1 - v * v)
            lin.append(bm.verts.new((mx + x, yf - 0.002 - bojo, cz + z)))
        grid.append(lin)
    for j in range(nz):
        for i in range(nx):
            bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        if f.normal.y > 0:
            f.normal_flip()
    o = _new('crt_vidro', _from_bm(bm, 'crt_vidro'), (0, 0, 0), (0, 0, 0), None, M['tela'])
    smooth(o, None)
    TELA_C = (mx, yf - 0.002 - 0.016, cz)
    yb = yf - 0.0
    for k in range(3):
        cyl(f'crt_botao{k}', 0.008, 0.006, (mx + 0.1 + k * 0.022, yb, zb + 0.022), M['bege2'], 10, bev=0.002, rot=(P / 2, 0, 0))
    cyl('crt_liga', 0.011, 0.007, (mx - 0.15, yb, zb + 0.022), M['bege2'], 12, bev=0.003, rot=(P / 2, 0, 0))
    sphere('crt_led', 0.004, (mx - 0.125, yb - 0.002, zb + 0.022), M['led'], 8, 4)
    box('crt_marca', (0.05, 0.004, 0.008), (mx, yb - 0.001, zb + 0.022), M['bege2'], 0.001, 1)

    kx, ky = 0.0, -0.17
    kw, kd = 0.46, 0.16
    base = caixa_redonda('teclado_base', kw, kd, 0.022, 0.012, (kx, ky, z0), M['bege'], n=3)
    for v in base.data.vertices:
        if v.co.z > z0 + 0.012:
            v.co.z += (v.co.y - (ky - kd / 2)) * 0.12
    linhas = [14, 14, 13, 12]
    tk = 0.026
    for r, n in enumerate(linhas):
        y = ky - kd / 2 + 0.03 + r * 0.03
        x0 = kx - kw / 2 + 0.035 + r * 0.008
        for i in range(n):
            x = x0 + i * (tk + 0.003)
            if x > kx + kw / 2 - 0.035 - 0.07:
                break
            zt = z0 + 0.022 + (y - (ky - kd / 2)) * 0.12
            box(f'tecla{r}_{i}', (tk, 0.025, 0.01), (x + tk / 2, y, zt), M['tecla'], 0.003, 1)
    y = ky - kd / 2 + 0.03 - 0.03
    box('tecla_espaco', (0.16, 0.022, 0.01), (kx - 0.03, ky - kd / 2 + 0.005 + 0.0, z0 + 0.024), M['tecla'], 0.003, 1)
    for r in range(4):
        y = ky - kd / 2 + 0.03 + r * 0.03
        zt = z0 + 0.022 + (y - (ky - kd / 2)) * 0.12
        for i in range(3):
            box(f'tecla_num{r}_{i}', (0.022, 0.025, 0.01), (kx + kw / 2 - 0.085 + i * 0.025, y, zt), M['tecla'], 0.003, 1)
    tube('teclado_fio', [(kx, ky + kd / 2, z0 + 0.012), (kx + 0.02, ky + kd / 2 + 0.06, z0 + 0.006), (mx + 0.08, my - 0.02, z0 + 0.005),
                         (mx + 0.05, my + 0.12, z0 + 0.005), (mx + 0.03, my + 0.24, z0 + 0.004), (0.02, MC_Y / 2 - 0.01, z0 + 0.002),
                         (0.0, MC_Y / 2 - 0.012, z0 - 0.05)], 0.0035, mat=M['fio'], res=6)

    cx, cy = 0.38, -0.16
    caixa_redonda('mousepad', 0.22, 0.19, 0.004, 0.02, (cx, cy, z0), M['menta'], n=4)
    ms = sphere('mouse', 0.035, (cx, cy, z0 + 0.004), M['bege'], 16, 8, scale=(0.8, 1.15, 0.6))
    for v in ms.data.vertices:
        if v.co.z < 0:
            v.co.z *= 0.15
    box('mouse_divisa', (0.002, 0.03, 0.004), (cx, cy + 0.02, z0 + 0.025), M['bege2'], 0.0008, 1)
    tube('mouse_fio', [(cx, cy + 0.04, z0 + 0.012), (cx, cy + 0.09, z0 + 0.008), (cx - 0.04, cy + 0.2, z0 + 0.005),
                       (mx + 0.14, my + 0.16, z0 + 0.004), (0.05, MC_Y / 2 - 0.01, z0 + 0.002), (0.04, MC_Y / 2 - 0.012, z0 - 0.05)], 0.0028, mat=M['fio'], res=6)

    tx, ty = 0.42, 0.04
    caixa_redonda('gabinete', 0.18, 0.42, 0.42, 0.02, (tx, ty, 0.012), M['bege'], n=3)
    yt = ty - 0.21
    for k in range(2):
        box(f'gabinete_baia{k}', (0.14, 0.004, 0.04), (tx, yt - 0.001, 0.36 - k * 0.055), M['bege2'], 0.002, 1)
    box('gabinete_disquete', (0.1, 0.004, 0.012), (tx, yt - 0.001, 0.25), M['bege2'], 0.002, 1)
    box('gabinete_fenda', (0.08, 0.005, 0.004), (tx, yt - 0.003, 0.25), M['escuro'], 0.001, 1)
    cyl('gabinete_liga', 0.014, 0.006, (tx, yt, 0.14), M['bege2'], 12, bev=0.003, rot=(P / 2, 0, 0))
    sphere('gabinete_led', 0.004, (tx + 0.04, yt - 0.002, 0.14), M['led'], 8, 4)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(f'gabinete_pe{sx}{sy}', 0.014, 0.012, (tx + sx * 0.065, ty + sy * 0.17, 0), M['escuro'], 10, bev=0.002)


def pontos_computador(me):
    return [('ponto_uso', (0.0, -0.7, 0.0)), ('tela', TELA_C)]



PR_X, PR_Y, PR_Z = 1.1, 0.42, 0.9
PR_BAIXO = 0.14


def make_prateleira():
    M = mats()
    e = 0.035
    lat = 0.04
    for sx in (-1, 1):
        caixa_redonda(f'prat_lateral{sx}', lat, PR_Y, PR_Z - e + 0.004, 0.012, (sx * (PR_X / 2 - lat / 2), 0, 0), M['madeira_esc'], n=3)
    tabuas = 3
    tw = PR_Y / tabuas
    for k in range(tabuas):
        caixa_redonda(f'prat_tampo{k}', PR_X, tw - 0.003, e, 0.01, (0, -PR_Y / 2 + tw * (k + 0.5) - 0.004, PR_Z - e), M['madeira'], n=3)
    for k in range(tabuas):
        caixa_redonda(f'prat_baixo{k}', PR_X - 2 * lat, tw - 0.003, 0.028, 0.008, (0, -PR_Y / 2 + tw * (k + 0.5) - 0.006, PR_BAIXO - 0.028), M['madeira'], n=3)
    caixa_redonda('prat_fundo', PR_X - 2 * lat, 0.012, PR_Z - e - PR_BAIXO + 0.004, 0.004, (0, PR_Y / 2 - 0.012, PR_BAIXO - 0.002), M['menta'], n=2)
    for i in range(1, 8):
        x = -PR_X / 2 + lat + i * (PR_X - 2 * lat) / 8
        box(f'prat_friso{i}', (0.004, 0.004, PR_Z - e - PR_BAIXO), (x, PR_Y / 2 - 0.0185, (PR_Z - e + PR_BAIXO) / 2), M['menta_esc'], 0.0, 1)
    box('prat_rodape', (PR_X - 2 * lat, 0.02, PR_BAIXO - 0.03), (0, -PR_Y / 2 + 0.03, (PR_BAIXO - 0.028) / 2), M['madeira_esc'], 0.005, 2)
    caixa_redonda('prat_friso_frente', PR_X - 2 * lat, 0.018, 0.045, 0.006, (0, -PR_Y / 2 + 0.006, PR_Z - e - 0.045), M['madeira'], n=2)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(f'prat_pe{sx}{sy}', 0.018, 0.01, (sx * (PR_X / 2 - lat / 2), sy * (PR_Y / 2 - 0.03), -0.0), M['escuro'], 10, bev=0.002)


def pontos_prateleira(me):
    p = []
    xs = [-0.39, -0.13, 0.13, 0.39]
    for i, x in enumerate(xs):
        p.append((f'slot_{i + 1}', (x, -0.02, PR_Z)))
    for i, x in enumerate(xs):
        p.append((f'slot_{i + 5}', (x, -0.02, PR_BAIXO)))
    return p



VS_Z = 1.3


def make_vassoura():
    M = mats()
    zc = 0.42
    aneis = []
    n = 14
    rnd = random.Random(3)
    for k in range(9):
        t = k / 8
        z = zc * (1 - t)
        largura = 0.085 + 0.235 * t ** 0.85
        esp = 0.042 - 0.012 * t
        anel = []
        for i in range(n):
            a = i * math.tau / n
            x = math.cos(a) * largura / 2
            y = math.sin(a) * esp / 2
            zz = z
            if k == 8:
                zz = 0.006 * math.sin(i * 2.3) + 0.004
            anel.append((x, y * (1.0 + 0.1 * math.cos(a)), zz))
        aneis.append(anel)
    aneis = aneis[::-1]
    loft('vassoura_palha', aneis, M['palha'], fechar_topo=True, fechar_base=True, angulo=None)
    for i in range(22):
        x = -0.15 + 0.3 * i / 21 + rnd.uniform(-0.004, 0.004)
        tube(f'vassoura_fio{i}', [(x * 0.55, -0.02, 0.24), (x * 0.85, -0.022, 0.12), (x, -0.017, 0.01 + rnd.uniform(0, 0.01))], 0.0022, mat=M['palha'], res=2)
    for zz, w, ee in ((0.255, 0.2, 0.038), (0.31, 0.165, 0.04), (0.365, 0.128, 0.041)):
        aneis = []
        for dz in (-0.006, 0.006):
            aneis.append([(math.cos(a) * (w / 2 + 0.003), math.sin(a) * (ee / 2 + 0.003), zz + dz) for a in (i * math.tau / 16 for i in range(16))])
        loft(f'vassoura_costura{zz}', aneis, M['verm'], angulo=None)
    lathe('vassoura_amarra', [(0.0, zc - 0.03), (0.045, zc - 0.03), (0.04, zc + 0.02), (0.022, zc + 0.09), (0.017, zc + 0.11), (0.0, zc + 0.11)], (0, 0, 0), M['palha'], 16, scale=(1, 0.55, 1))
    torus('vassoura_arame', 0.02, 0.004, (0, 0, zc + 0.085), M['verm'], 16, 6, scale=(1, 0.8, 1))
    cyl('vassoura_cabo', 0.0145, VS_Z - zc - 0.1 - 0.035, (0, 0, zc + 0.1), M['cabo'], 14, bev=0.0)
    lathe('vassoura_ponta', [(0.0, 0.0), (0.0165, 0.0), (0.019, 0.012), (0.017, 0.028), (0.008, 0.036), (0.0, 0.037)], (0, 0, VS_Z - 0.037), M['verm'], 14, sharp=None)
    torus('vassoura_furo', 0.012, 0.0035, (0, 0, VS_Z - 0.05), M['verm_esc'], 14, 5, rot=(P / 2, 0, 0))



BE_ESF = (0.07, 0.0, 0.10)
BE_TOPO = 1.553


def make_balde():
    M = mats()
    h = 0.42
    rt, rb = 0.19, 0.15
    e = 0.012
    pr = [(0.0, 0.0), (rb - 0.01, 0.0), (rb, 0.012), (rt * 0.985, h - 0.02), (rt + 0.012, h - 0.012), (rt + 0.012, h), (rt - e, h),
          (rt - e - 0.002, h - 0.02), (rb - e, 0.03), (0.0, 0.03)]
    lathe('balde_corpo', pr, (0, 0, 0), M['menta'], 40, sharp=40)
    for zz in (0.12, 0.26):
        r = rb + (rt - rb) * zz / h
        torus(f'balde_friso{zz}', r + 0.0005, 0.0028, (0, 0, zz), M['menta_esc'], 40, 5)
    zag = 0.3
    rag = rb + (rt - rb) * zag / h
    cyl('balde_agua', rag - 0.01, 0.003, (0, 0, zag - 0.003), M['agua'], 40, bev=0.0)
    for k in range(5):
        a = k * 1.3 + 0.4
        sphere(f'balde_espuma{k}', 0.018 + 0.006 * (k % 2), (0.11 * math.cos(a) * (0.6 + 0.08 * k), 0.11 * math.sin(a) * (0.6 + 0.08 * k), zag), M['creme'], 10, 5, scale=(1, 1, 0.5))
    for sx in (-1, 1):
        x = sx * (rt + 0.006)
        box(f'balde_orelha{sx}', (0.02, 0.05, 0.05), (x, 0, h - 0.05), M['menta_esc'], 0.008, 2)
    pts = []
    for i in range(13):
        t = i / 12
        a = P * t
        pts.append(((rt + 0.012) * math.cos(a), 0.02 + 0.14 * math.sin(a) * 0.2 + (rt * 0.9) * math.sin(a), h - 0.045 + 0.015 * math.sin(a)))
    tube('balde_alca', pts, 0.0045, mat=M['arame'], res=3)
    pts_p = [((rt + 0.012) * math.cos(a), 0.02 + (rt * 0.9 + 0.028) * math.sin(a), h - 0.045 + 0.015 * math.sin(a)) for a in (P * (0.35 + 0.3 * i / 6) for i in range(7))]
    tube('balde_pega', pts_p, 0.011, mat=M['verm'], res=3)
    _pano(M, rt, h)


def _pano(M, rt, h):
    a0 = math.radians(-125)
    largura = 0.13
    nu, nv = 8, 10
    bm = bmesh.new()
    vs = []
    for j in range(nv + 1):
        v = j / nv
        lin = []
        for i in range(nu + 1):
            u = (i / nu - 0.5) * largura
            ang = a0 + u / rt
            s = -0.09 + v * 0.30
            if s < 0:
                z = h - 0.02 + s * 1.4
                r = rt - 0.025 + s * 0.25
            elif s < 0.035:
                k = s / 0.035
                r = rt - 0.025 + 0.06 * k
                z = h + 0.012 * math.sin(P * k)
            else:
                k = s - 0.035
                r = rt + 0.035 + 0.02 * math.sin(k * 9) * 0.4 - k * 0.12
                z = h - k * 1.0
            r += 0.006 * math.sin(i * 1.7 + j * 0.9)
            lin.append(bm.verts.new((r * math.cos(ang), r * math.sin(ang), z)))
        vs.append(lin)
    for j in range(nv):
        for i in range(nu):
            bm.faces.new((vs[j][i], vs[j][i + 1], vs[j + 1][i + 1], vs[j + 1][i]))
    me = _from_bm(bm, 'balde_pano')
    o = _new('balde_pano', me, (0, 0, 0), (0, 0, 0), None, xadrez('Pano listrado', '#FFF4DE', VERMELHO, 0.035))
    m = o.modifiers.new('s', 'SOLIDIFY')
    m.thickness = 0.004
    smooth(o, None)


def make_esfregao():
    M = mats()
    x0, y0, z0 = BE_ESF
    rnd = random.Random(7)
    zh = 0.36
    for i in range(18):
        a = i * math.tau / 18 + rnd.uniform(-0.1, 0.1)
        rr = 0.035 + rnd.uniform(-0.006, 0.006)
        pts = [(x0 + 0.016 * math.cos(a), y0 + 0.016 * math.sin(a), zh),
               (x0 + rr * math.cos(a), y0 + rr * math.sin(a), zh - 0.08),
               (x0 + (rr * 0.8) * math.cos(a + 0.2), y0 + (rr * 0.8) * math.sin(a + 0.2), z0 + 0.05),
               (x0 + (rr * 0.55) * math.cos(a + 0.35), y0 + (rr * 0.55) * math.sin(a + 0.35), z0 + rnd.uniform(0.0, 0.012))]
        tube(f'tira_{i + 1}', pts, 0.0075, mat=M['algodao'], res=3)
    lathe('cabeca_esfregao', [(0.0, zh - 0.015), (0.03, zh - 0.015), (0.034, zh), (0.03, zh + 0.04), (0.02, zh + 0.07), (0.0, zh + 0.07)], (x0, y0, 0), M['verm'], 20)
    torus('cabeca_anel', 0.031, 0.005, (x0, y0, zh + 0.012), M['verm_esc'], 20, 5)
    cyl('cabo_esfregao', 0.0135, BE_TOPO - (zh + 0.06) - 0.17, (x0, y0, zh + 0.06), M['cabo'], 14, bev=0.0)
    cyl('cabo_empunhadura', 0.019, 0.14, (x0, y0, BE_TOPO - 0.17), M['menta'], 14, bev=0.004)
    lathe('cabo_ponta', [(0.0, 0.0), (0.0195, 0.0), (0.02, 0.012), (0.012, 0.028), (0.0, 0.03)], (x0, y0, BE_TOPO - 0.03), M['verm'], 14, sharp=None)


ITENS = [
    ('bandeja_lanche', item('bandeja_lanche', 'Bandeja de lanchonete', make_bandeja), 300, 512, pontos_bandeja, 'produtos/lanchonete'),
    ('mesa_computador', item('mesa_computador', 'Computador de tubo com mesinha', make_computador), 3500, 1024, pontos_computador, 'loja/lanchonete'),
    ('prateleira_cozinha', item('prateleira_cozinha', 'Prateleira baixa da cozinha', make_prateleira), 1500, 1024, pontos_prateleira, 'loja/lanchonete'),
    ('vassoura', item('vassoura', 'Vassoura de palha', make_vassoura), 1400, 512, None, 'ferramentas'),
]

BALDE = [
    ('balde', item('balde_esfregao_balde', 'Balde com pano', make_balde), 1300, 512),
    ('cabo_esfregao', item('balde_esfregao_esfregao', 'Esfregão', make_esfregao), 800, 512),
]

ROTACOES = {}
