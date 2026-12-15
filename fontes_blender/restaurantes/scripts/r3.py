from common import *
import lib

TITLE = 'Ref3 Restaurante com plantas'
PHOTO = 'c76986a7-ref3_restaurante_plantas.jpg'
EXPOSURE = 0.0


def mats():
    return dict(
        tampo=vcol_wood('Pinus rústico', '#d2aa78', '#9c7046', 'X', 7.0, 0.65),
        floreira=vcol_wood('Floreira pinus', '#c9a274', '#94693f', 'Z', 7.0, 0.7),
        floreira_x=vcol_wood('Floreira pinus horizontal', '#c9a274', '#94693f', 'X', 7.0, 0.7),
        aco=plain('Aço grafite', '#55575a', 0.45, 0.8),
        verde=plain('Verde garrafa', '#2c463d', 0.45, 0.5),
        concreto=noisy('Concreto', '#8f8d88', '#6f6d69', 3, 0.85, bump=0.08),
    )


def mesa(col):
    m = mats()
    begin_item('R3_Mesa_Rustica', col, 'Mesa rústica de pinus')
    n = 'R3_Mesa'
    W, D, H = 1.4, 0.8, 0.76
    specs = [((0, -D / 2 + (i + 0.5) * D / 4, H - 0.025), (W, D / 4 - 0.008, 0.05)) for i in range(4)]
    boards(n + '_tampo', specs, [m['tampo']], bev=0.006, jit=0.14, seed=2)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(n + f'_perna{sx}{sy}', (0.045, 0.045, H - 0.05), (sx * (W / 2 - 0.12), sy * (D / 2 - 0.1), (H - 0.05) / 2), m['aco'], 0.004)
    for sx in (-1, 1):
        box(n + f'_travessa{sx}', (0.035, D - 0.2, 0.05), (sx * (W / 2 - 0.12), 0, H - 0.08), m['aco'], 0.003)
    for sy in (-1, 1):
        box(n + f'_travessa_longa{sy}', (W - 0.24, 0.035, 0.05), (0, sy * (D / 2 - 0.1), H - 0.08), m['aco'], 0.003)


def cadeira(col):
    m = mats()
    begin_item('R3_Cadeira_Metal', col, 'Cadeira de metal perfurado verde')
    n = 'R3_Cadeira'
    perf = image_mat('Metal perfurado verde', f'{TEX}/perforated.png', 0.45, box_proj=True, scale=(18, 18, 18), metal=0.5)
    sh = 0.46
    seat = [(-0.21, -0.2), (0.21, -0.2), (0.19, 0.2), (-0.19, 0.2)]
    extrude_profile(n + '_assento', seat, 0.012, (0, 0, sh), perf, bev=0.004)
    tube(n + '_aro_assento', [(-0.21, -0.2, sh), (0.21, -0.2, sh), (0.19, 0.2, sh), (-0.19, 0.2, sh)], 0.009, mat=m['verde'], closed=True, bez=False, res=1)
    for sx in (-1, 1):
        tube(n + f'_perna_frente{sx}', [(sx * 0.2, -0.19, sh), (sx * 0.23, -0.24, 0)], 0.011, mat=m['verde'], bez=False, res=1)
        tube(n + f'_perna_tras{sx}', [(sx * 0.2, 0.25, 0), (sx * 0.185, 0.19, sh), (sx * 0.19, 0.25, 0.86)], 0.011, mat=m['verde'], res=8)
    pts = [(-0.2, 0.0), (0.2, 0.0)]
    back = []
    for i in range(13):
        t = i / 12
        x = -0.19 + 0.38 * t
        y = 0.21 + 0.05 * (1 - (2 * t - 1) ** 2)
        back.append((x, y))
    bm = bmesh.new()
    rows = [[bm.verts.new((x, y + 0.03 * (z / 0.2), sh + 0.17 + z)) for (x, y) in back] for z in (0.0, 0.1, 0.2)]
    for r in range(2):
        for i in range(12):
            bm.faces.new((rows[r][i], rows[r][i + 1], rows[r + 1][i + 1], rows[r + 1][i]))
    o = lib._new(n + '_encosto', lib._from_bm(bm, n + '_encosto'), (0, 0, 0), (0, 0, 0), None, perf)
    solidify(o, 0.01)
    smooth(o, None)
    tube(n + '_aro_encosto', [(x, y + 0.03, sh + 0.37) for (x, y) in back[::3]] + [(back[-1][0], back[-1][1] + 0.03, sh + 0.37)], 0.009, mat=m['verde'], res=4)
    for sx in (-1, 1):
        tube(n + f'_travessa{sx}', [(sx * 0.215, -0.22, 0.18), (sx * 0.2, 0.23, 0.18)], 0.007, mat=m['verde'], bez=False, res=1)


def floreira(col):
    m = mats()
    begin_item('R3_Floreira_Samambaia', col, 'Floreira alta com samambaia-açu')
    n = 'R3_Floreira'
    W, H = 0.62, 0.95
    specs = []
    k = 6
    for side in range(4):
        for i in range(k):
            t = -W / 2 + (i + 0.5) * W / k
            if side == 0:
                specs.append(((t, -W / 2, H / 2), (W / k - 0.006, 0.025, H)))
            elif side == 1:
                specs.append(((t, W / 2, H / 2), (W / k - 0.006, 0.025, H)))
            elif side == 2:
                specs.append(((-W / 2, t, H / 2), (0.025, W / k - 0.006, H)))
            else:
                specs.append(((W / 2, t, H / 2), (0.025, W / k - 0.006, H)))
    boards(n + '_tabuas', specs, [m['floreira']], bev=0.003, jit=0.12, seed=5)
    post = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            post.append(((sx * (W / 2 + 0.005), sy * (W / 2 + 0.005), (H + 0.55) / 2), (0.06, 0.06, H + 0.55)))
    boards(n + '_postes', post, [m['floreira']], bev=0.004, jit=0.08, seed=6)
    ring = []
    for z in (H, H + 0.52):
        ring += [((0, -W / 2 - 0.005, z), (W + 0.06, 0.06, 0.05)), ((0, W / 2 + 0.005, z), (W + 0.06, 0.06, 0.05)),
                 ((-W / 2 - 0.005, 0, z), (0.06, W, 0.05)), ((W / 2 + 0.005, 0, z), (0.06, W, 0.05))]
    boards(n + '_molduras', ring, [m['floreira_x']], bev=0.004, jit=0.08, seed=7)
    cyl(n + '_terra', W / 2 - 0.02, 0.02, (0, 0, H - 0.05), plain('Terra', '#3b2a1e', 0.95), 4, bev=0, rot=(0, 0, P / 4))
    trunk = plain('Tronco fibroso', '#4a3424', 0.9)
    tr = tube(n + '_tronco', [(0, 0, H - 0.05), (0.03, 0.02, H + 0.5), (0.0, 0.05, H + 1.0)], 0.05, mat=noisy('Tronco samambaia', '#5a3e28', '#2e1f14', 25, 0.9, bump=0.4), res=8)
    fern(n + '_copa', (0.0, 0.05, H + 1.0), 22, 1.7, seed=8, up=0.75, leaflet=0.16)


def lanterna(col):
    begin_item('R3_Lanterna_Pendente', col, 'Luminária lanterna de vidro')
    n = 'R3_Lanterna'
    cu = plain('Cobre envelhecido', '#a8744a', 0.35, 1.0)
    lathe(n + '_tampa', [(0.0, 0.3), (0.02, 0.3), (0.075, 0.27), (0.075, 0.255), (0.0, 0.255)], mat=cu, segs=24)
    lathe(n + '_base', [(0.0, 0.0), (0.072, 0.0), (0.075, 0.02), (0.06, 0.03), (0.0, 0.03)], mat=cu, segs=24)
    lathe(n + '_vidro', [(0.065, 0.03), (0.07, 0.14), (0.065, 0.255), (0.062, 0.255), (0.067, 0.14), (0.062, 0.03)], mat=glass('Vidro âmbar', '#f6e7cf', 0.05), segs=28, sharp=None)
    for i in range(6):
        a = i * math.tau / 6
        tube(n + f'_grade{i}', [(0.076 * math.cos(a), 0.076 * math.sin(a), 0.02), (0.08 * math.cos(a), 0.08 * math.sin(a), 0.14), (0.076 * math.cos(a), 0.076 * math.sin(a), 0.26)], 0.003, mat=cu, res=4)
    bulb(n + '_lampada', (0, 0, 0.25), 0.026, kind='edison')
    tube(n + '_corrente', [(0, 0, 0.3), (0, 0, 1.8)], 0.004, mat=black_metal(), bez=False, res=1)


def prato(col):
    begin_item('R3_Prato', col, 'Prato de cerâmica verde-acinzentado')
    plate('R3_Prato_corpo', (0, 0, 0), 0.13, plain('Cerâmica sálvia', '#b9b7a4', 0.35, coat=0.3))


def taca(col):
    begin_item('R3_Taca', col, 'Taça de vinho')
    wine_glass('R3_Taca_vidro', (0, 0, 0), 0.042, 0.21)


def pote(col):
    begin_item('R3_Pote_Vidro', col, 'Pote de vidro (copo mason)')
    mason_jar('R3_Pote', (0, 0, 0), 0.04, 0.12, lid=False)
    lathe('R3_Pote_agua', [(0, 0), (0.036, 0), (0.036, 0.075), (0, 0.075)], (0, 0, 0.012), glass('Água', '#eaf4f6', 0.0, 1.33), 24)


def talheres(col):
    begin_item('R3_Talheres', col, 'Guardanapo de linho com garfo e faca')
    n = 'R3_Talheres'
    linho = noisy('Linho', '#d9d2c4', '#c2b9a8', 60, 0.85, bump=0.15, detail=3)
    rbox(n + '_guardanapo', (0.13, 0.22, 0.012), 0.004, (0, 0, 0.006), linho, 2)
    st = steel()
    g = group(n + '_garfo', (-0.03, 0, 0.013))
    box(n + '_garfo_cabo', (0.014, 0.12, 0.004), (0, -0.04, 0.002), st, 0.0015, parent=g)
    box(n + '_garfo_cabeca', (0.024, 0.03, 0.004), (0, 0.035, 0.002), st, 0.0015, parent=g)
    for i in range(4):
        box(n + f'_garfo_dente{i}', (0.0035, 0.04, 0.003), (-0.009 + i * 0.006, 0.07, 0.0025), st, 0.0008, parent=g)
    g2 = group(n + '_faca', (0.03, 0, 0.013))
    box(n + '_faca_cabo', (0.016, 0.1, 0.006), (0, -0.05, 0.003), st, 0.002, parent=g2)
    extrude_profile(n + '_faca_lamina', [(-0.008, 0.0), (0.008, 0.0), (0.006, 0.1), (-0.006, 0.12), (-0.009, 0.06)], 0.003, (0, 0, 0.0), st, parent=g2, bev=0.0008)


def arranjo(col):
    begin_item('R3_Arranjo_Flores', col, 'Arranjo de flores do campo')
    n = 'R3_Arranjo'
    mason_jar(n + '_pote', (0, 0, 0), 0.035, 0.09, lid=False)
    rnd = random.Random(12)
    stems = []
    tips = []
    for i in range(14):
        a = rnd.uniform(0, math.tau)
        r = rnd.uniform(0.02, 0.12)
        h = rnd.uniform(0.18, 0.3)
        tip = (r * math.cos(a), r * math.sin(a), h)
        tube(n + f'_haste{i}', [(0.01 * math.cos(a), 0.01 * math.sin(a), 0.02), (tip[0] * 0.5, tip[1] * 0.5, h * 0.6), tip], 0.0018, mat=plain('Haste verde', '#4f6e33', 0.6), res=4)
        tips.append(tip)
    pl = []
    for t in tips:
        for k in range(4):
            off = (rnd.uniform(-0.015, 0.015), rnd.uniform(-0.015, 0.015), rnd.uniform(-0.02, 0.01))
            p = (t[0] + off[0], t[1] + off[1], t[2] + off[2])
            pl.append((p, (rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0.4), (0, 0, 1), rnd.uniform(0.7, 1.1)))
    scatter(n + '_flores', pl, L=0.014, W=0.008, fold=0.1, petals=5, mat=leafmat('Flor lilás', '#8a5fb0', '#5e3a85', 0.5, 0.2), seed=3)
    leaves = [((rnd.uniform(-0.05, 0.05), rnd.uniform(-0.05, 0.05), rnd.uniform(0.08, 0.18)), (rnd.uniform(-1, 1), rnd.uniform(-1, 1), 0.3), (0, 0, 1), rnd.uniform(0.6, 1)) for _ in range(30)]
    scatter(n + '_folhas', leaves, L=0.05, W=0.012, mat=leafmat('Folha fina', '#6b8a45', '#3d5a2a'), seed=4)


def vaso_parede(col):
    begin_item('R3_Vaso_Parede', col, 'Vaso de parede de concreto com planta')
    n = 'R3_Vaso_Parede'
    m = mats()
    box(n + '_suporte', (0.04, 0.02, 0.18), (0, 0.06, 0.12), black_metal(), 0.003)
    pot(n + '_vaso', (0, 0, 0), 0.07, 0.12, m['concreto'], taper=0.85, rim=False)
    plant_tuft(n + '_planta', (0, 0, 0.1), 45, 0.11, 0.035, 0.18, 0.4, seed=21, droop=0.3)


def parede(col):
    begin_item('R3_Parede_Diagonal', col, 'Painel de madeira com tábuas diagonais')
    n = 'R3_Parede_Diagonal'
    W, H = 1.5, 2.6
    specs = []
    step = 0.13
    c = 0.0
    while c < W + H + 0.2:
        specs.append(((-W / 2 - H / 2 + c, 0, H / 2), (4.0, 0.025, step - 0.012), 0, (0, -P / 4, 0)))
        c += step * math.sqrt(2)
    bm = bmesh.new()
    o = boards(n + '_tabuas_tmp', specs, [vcol_wood('Madeira diagonal', '#8a6446', '#4f3524', 'X', 9)], bev=0, jit=0.18, seed=9)
    me = o.data
    bm.from_mesh(me)
    for plane_co, plane_no in (((-W / 2, 0, 0), (-1, 0, 0)), ((W / 2, 0, 0), (1, 0, 0)), ((0, 0, 0), (0, 0, -1)), ((0, 0, H), (0, 0, 1))):
        r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=plane_co, plane_no=plane_no, clear_outer=True)
        bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
    bm.to_mesh(me)
    bm.free()
    o.name = n + '_tabuas'
    bevel(o, 0.004, 2)
    box(n + '_fundo', (W, 0.02, H), (0, 0.02, H / 2), plain('Fundo escuro', '#2a1e16', 0.8), 0)


def build(col):
    for f in (mesa, cadeira, floreira, lanterna, prato, taca, pote, talheres, arranjo, vaso_parede, parede):
        f(col)


def table_set(it, name, x, y, rot, seats, seed):
    rnd = random.Random(seed)
    instance(name + '_mesa', it['R3_Mesa_Rustica'], (x, y, 0), (0, 0, rot))
    c, s = math.cos(rot), math.sin(rot)
    def T(px, py):
        return (x + px * c - py * s, y + px * s + py * c)
    for i, (px, py, a) in enumerate(seats):
        X, Y = T(px, py)
        instance(name + f'_cadeira{i}', it['R3_Cadeira_Metal'], (X, Y, 0), (0, 0, rot + a + rnd.uniform(-0.25, 0.25)))
    for i, px in enumerate((-0.4, 0.0, 0.4)):
        for sy in (-1, 1):
            X, Y = T(px, sy * 0.22)
            instance(name + f'_prato{i}{sy}', it['R3_Prato'], (X, Y, 0.76), (0, 0, 0))
            X2, Y2 = T(px + 0.17, sy * 0.3)
            instance(name + f'_taca{i}{sy}', it['R3_Taca'], (X2, Y2, 0.76))
            X3, Y3 = T(px - 0.17, sy * 0.22)
            instance(name + f'_talher{i}{sy}', it['R3_Talheres'], (X3, Y3, 0.76), (0, 0, rot))
    X, Y = T(0.2, 0.0)
    instance(name + '_arranjo', it['R3_Arranjo_Flores'], (X, Y, 0.76))
    X, Y = T(-0.2, 0.05)
    instance(name + '_pote', it['R3_Pote_Vidro'], (X, Y, 0.76))


def scene(col, it, cena):
    m = mats()
    root = group('Ambiente_R3', parent=None)
    box('Piso_concreto', (14, 20, 0.02), (0, 4, -0.01), noisy('Piso concreto', '#8a8783', '#6c6a66', 1.5, 0.55, bump=0.03), 0, parent=root)
    box('Parede_fundo', (14, 0.2, 5), (0, 10, 2.5), m['concreto'], 0, parent=root)
    box('Parede_esq', (0.2, 20, 5), (-3.2, 4, 2.5), m['concreto'], 0, parent=root)
    box('Teto', (14, 20, 0.2), (0, 4, 4.6), plain('Teto escuro', '#3a3a3a', 0.8), 0, parent=root)
    tube('Duto', [(3.5, -2, 3.9), (1.5, 4, 3.9), (1.2, 10, 3.9)], 0.35, mat=plain('Duto alumínio', '#b9bcbf', 0.4, 1.0), parent=root)
    box('Janela_luz', (0.05, 6, 3.4), (3.3, 5, 2.0), emit('Janela luz', '#f4f7ee', 3.5), 0, parent=root)
    for i in range(7):
        box(f'Janela_montante{i}', (0.08, 0.06, 3.4), (3.25, 2.2 + i * 0.95, 2.0), plain('Ferro preto', '#202020', 0.5), 0.003, parent=root)
    for j in range(5):
        box(f'Janela_travessa{j}', (0.08, 6, 0.05), (3.25, 5, 0.3 + j * 0.85), plain('Ferro preto', '#202020', 0.5), 0.003, parent=root)
    instance('C_Parede', it['R3_Parede_Diagonal'], (0.6, 9.8, 0.3), (0, 0, 0), 1.3)
    seats = [(-0.4, -0.55, 0), (0.4, -0.55, 0), (-0.4, 0.55, P), (0.4, 0.55, P)]
    table_set(it, 'T1', 0.25, -1.05, 0.0, [(-0.35, 0.6, P), (0.4, 0.6, P)], 1)
    table_set(it, 'T2', -1.7, 1.2, 0.25, seats, 2)
    table_set(it, 'T3', 0.0, 2.6, 0.1, seats, 3)
    table_set(it, 'T4', 1.5, 4.5, 0.0, seats, 4)
    table_set(it, 'T5', -1.6, 5.5, 0.05, seats, 5)
    instance('C_Floreira1', it['R3_Floreira_Samambaia'], (1.4, -0.3, 0), (0, 0, 0.1), 1.1)
    instance('C_Floreira2', it['R3_Floreira_Samambaia'], (-0.9, 4.0, 0), (0, 0, 0.3), 1.1)
    instance('C_Floreira3', it['R3_Floreira_Samambaia'], (-2.6, 2.6, 0), (0, 0, 0.6), 1.2)
    rnd = random.Random(9)
    for i, (x, y, z) in enumerate(((-0.3, 1.8, 2.3), (0.5, 3.0, 2.5), (-1.3, 3.4, 2.1), (1.1, 5.2, 2.3), (-2.2, 1.0, 2.2), (0.2, 6.5, 2.4))):
        instance(f'C_Lanterna{i}', it['R3_Lanterna_Pendente'], (x, y, z))
    for i in range(10):
        instance(f'C_VasoParede{i}', it['R3_Vaso_Parede'], (-3.05, 2.5 + (i % 5) * 1.1, 1.6 + (i // 5) * 0.8 + rnd.uniform(-0.2, 0.2)), (0, 0, -P / 2))
    world('#cfd4cc', 0.9)
    light('Sol_janela', 'SUN', (6, 2, 5), 3.0, '#fff3dc', 0.08, (0, 3, 0), cena)
    light('Area_janela', 'AREA', (3.1, 4, 2.2), 2500, '#f2f6ff', 5, (-2, 4, 1), cena, size_y=3)
    light('Area_teto', 'AREA', (0, 2, 4.2), 800, '#fff1de', 5, (0, 2, 0), cena)
    cam = camera('Cam_Ref3', (0.75, -2.9, 1.4), (-0.7, 3.5, 1.05), 22, cena)
    return cam, (500, 683)
