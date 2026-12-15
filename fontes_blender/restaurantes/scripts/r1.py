from common import *

EXPOSURE = -0.1
TITLE = 'Ref1 Quiosque de café'
PHOTO = 'eb9eb85a-ref1_quiosque_cafe.jpg'


def mats():
    return dict(
        tabua=vcol_wood('Tábua quiosque', '#6e4325', '#3c2213', 'X', 22.0),
        tabua_v=vcol_wood('Tábua quiosque vertical', '#6e4325', '#3c2213', 'Z', 22.0),
        verde=plain('Verde limão', '#5fae2c', 0.45),
        preto=plain('Preto brilhante', '#121212', 0.22, coat=0.5),
        fosco=plain('Preto fosco', '#1a1a1a', 0.6),
        led=emit('LED verde', '#7dff3a', 80),
        branco=plain('Branco laca', '#f1efea', 0.35),
    )


def stripes(name, x0, x1, y, z0, z1, m, normal='-Y'):
    specs = []
    n = 8
    hh = (z1 - z0) / n
    for i in range(n):
        z = z0 + hh * (i + 0.5)
        if normal == '-Y':
            specs.append(((0.5 * (x0 + x1), y, z), (x1 - x0, 0.03, hh * 0.9), i % 2))
        else:
            specs.append(((y, 0.5 * (x0 + x1), z), (0.03, x1 - x0, hh * 0.9), i % 2))
    return boards(name, specs, [m['verde'], m['fosco']], bev=0.004, jit=0.03)


def plank_face(name, x0, x1, y, z0, z1, m, normal='-Y', ph=0.095, seed=1):
    specs = []
    n = max(1, int(round((z1 - z0) / ph)))
    hh = (z1 - z0) / n
    for i in range(n):
        z = z0 + hh * (i + 0.5)
        if normal == '-Y':
            specs.append(((0.5 * (x0 + x1), y, z), (x1 - x0, 0.025, hh * 0.96)))
        else:
            specs.append(((y, 0.5 * (x0 + x1), z), (0.025, x1 - x0, hh * 0.96)))
    return boards(name, specs, [m['tabua']], bev=0.005, seed=seed)


def balcao(col):
    m = mats()
    begin_item('R1_Balcao_Quiosque', col, 'Balcão do quiosque')
    n = 'R1_Balcao'
    box(n + '_estrutura_esq', (0.45, 1.5, 0.82), (-0.975, -0.05, 0.43), m['fosco'], 0.004)
    box(n + '_estrutura_vitrine', (1.15, 0.6, 0.58), (-0.175, -0.5, 0.31), m['fosco'], 0.004)
    box(n + '_estrutura_dir', (0.8, 1.25, 0.95), (0.8, -0.175, 0.5), m['fosco'], 0.004)
    box(n + '_rodape', (2.36, 0.5, 0.06), (0, -0.55, 0.03), m['fosco'], 0.0)
    box(n + '_rodape_esq', (0.4, 1.5, 0.06), (-0.98, -0.05, 0.03), m['fosco'], 0.0)
    box(n + '_led_frente', (2.36, 0.012, 0.02), (0, -0.79, 0.03), m['led'], 0.0)
    box(n + '_led_esq', (0.012, 1.5, 0.02), (-1.19, -0.05, 0.03), m['led'], 0.0)
    box(n + '_led_dir', (0.012, 1.2, 0.02), (1.19, -0.17, 0.03), m['led'], 0.0)
    stripes(n + '_faixas_frente', -1.2, 1.2, -0.815, 0.07, 0.4, m)
    stripes(n + '_faixas_esq', -0.8, 0.7, -1.215, 0.07, 0.4, m, normal='X')
    stripes(n + '_faixas_dir', -0.8, 0.45, 1.215, 0.07, 0.4, m, normal='X')
    plank_face(n + '_tabuas_esq', -1.2, -0.75, -0.815, 0.4, 0.82, m, seed=2)
    plank_face(n + '_tabuas_vitrine', -0.75, 0.4, -0.815, 0.4, 0.6, m, seed=3)
    plank_face(n + '_tabuas_dir', 0.4, 1.2, -0.815, 0.4, 0.97, m, seed=4)
    plank_face(n + '_tabuas_lado_esq', -0.8, 0.7, -1.215, 0.4, 0.82, m, normal='X', seed=5)
    plank_face(n + '_tabuas_lado_dir', -0.8, 0.45, 1.215, 0.4, 0.97, m, normal='X', seed=6)
    box(n + '_tampo_esq', (0.5, 1.56, 0.05), (-0.965, -0.06, 0.845), m['preto'], 0.008)
    box(n + '_tampo_dir', (0.86, 1.32, 0.05), (0.8, -0.17, 0.995), m['preto'], 0.008)
    box(n + '_logo_base', (0.44, 0.02, 0.44), (0.82, -0.835, 0.68), m['fosco'], 0.004)
    plane(n + '_logo', 0.4, 0.4, (0.82, -0.847, 0.68), image_mat('Logo lateral', f'{TEX}/r1_sidelogo.png', 0.5, emit_str=0.3))


def vitrine(col):
    m = mats()
    begin_item('R1_Vitrine_Curva', col, 'Vitrine refrigerada curva')
    n = 'R1_Vitrine'
    W = 1.2
    x0, x1 = -W / 2, W / 2
    top_z = 0.66
    yb = 0.3
    box(n + '_base', (W, 0.62, 0.1), (0, 0.0, 0.05), m['preto'], 0.006)
    box(n + '_piso', (W - 0.04, 0.58, 0.01), (0, 0.0, 0.105), m['branco'], 0)
    box(n + '_fundo', (W - 0.04, 0.01, top_z - 0.1), (0, yb - 0.01, 0.1 + (top_z - 0.1) / 2), plain('Branco interno', '#f7f6f2', 0.5), 0)
    gl = glass('Vidro vitrine', '#eef6f4', 0.01)
    arc = [(0.12 - 0.42 * math.cos(a), 0.1 + 0.56 * math.sin(a)) for a in [i * (P / 2) / 18 for i in range(19)]]
    sheet_x(n + '_vidro_curvo', arc, x0 + 0.012, x1 - 0.012, mat=gl, thick=0.008)
    box(n + '_tampo', (W, yb - 0.1, 0.03), (0, (0.12 + yb) / 2, top_z + 0.015), m['preto'], 0.004)
    box(n + '_luz', (W - 0.1, 0.05, 0.006), (0, 0.2, top_z - 0.004), emit('Luz vitrine', '#fff4dc', 14), 0)
    side = [(-0.3, 0.1), (yb, 0.1), (yb, top_z)] + arc[::-1][:-1]
    for s in (-1, 1):
        extrude_profile(n + f'_lateral{s}', side, 0.012, (s * (W / 2 - 0.006) - 0.006, 0, 0), gl, rot=(P / 2, 0, P / 2), bev=0)
        tube(n + f'_friso_curvo{s}', [(s * (W / 2 - 0.004), p[0], p[1]) for p in arc] + [(s * (W / 2 - 0.004), yb, top_z)], 0.009, mat=m['preto'], bez=False, res=1)
    for z, d in ((0.29, 0.42), (0.47, 0.3)):
        box(n + f'_prateleira{z}', (W - 0.06, d, 0.008), (0, yb - 0.02 - d / 2, z), gl, 0.002)
        tube(n + f'_borda{z}', [(x0 + 0.03, yb - 0.02 - d, z), (x1 - 0.03, yb - 0.02 - d, z)], 0.005, mat=chrome(), bez=False, res=1)
    for s in (-1, 1):
        box(n + f'_montante{s}', (0.03, 0.03, top_z - 0.1), (s * (W / 2 - 0.015), yb - 0.03, 0.1 + (top_z - 0.1) / 2), chrome(), 0.004)
    tube(n + '_friso', [(x0, -0.3, 0.1), (x1, -0.3, 0.1)], 0.008, mat=chrome(), bez=False, res=1)
    rnd = random.Random(4)
    cols = ['#c77a3a', '#e8c27a', '#7a4a2a', '#f0e0c0', '#b5563a', '#d9a05b']
    for zz, yy, cnt in ((0.11, 0.05, 7), (0.298, 0.1, 6), (0.478, 0.15, 6)):
        for i in range(cnt):
            x = x0 + 0.1 + i * (W - 0.2) / (cnt - 1)
            c = rnd.choice(cols)
            if rnd.random() < 0.5:
                lathe(n + f'_doce{zz}_{i}', [(0, 0), (0.05, 0), (0.055, 0.02), (0.05, 0.045), (0.02, 0.05), (0, 0.05)], (x, yy, zz), plain(f'Doce {c}', c, 0.55), 20)
            else:
                torus(n + f'_donut{zz}_{i}', 0.04, 0.02, (x, yy, zz + 0.02), plain(f'Doce {c}', c, 0.5), 24, 10)


def estante(col):
    m = mats()
    begin_item('R1_Estante_Latas', col, 'Estante com latas e jarras')
    n = 'R1_Estante'
    W, D, H = 0.65, 0.35, 2.25
    specs = [((0, 0, 0.45), (W, 0.02, 0.9))]
    plank_face(n + '_armario', -W / 2, W / 2, -D / 2, 0.02, 0.9, m, seed=7)
    box(n + '_armario_corpo', (W, D - 0.03, 0.9), (0, 0.01, 0.45), m['fosco'], 0.003)
    box(n + '_bancada', (W + 0.02, D + 0.02, 0.04), (0, 0, 0.92), m['preto'], 0.006)
    for s in (-1, 1):
        boards(n + f'_lateral{s}', [((s * (W / 2 - 0.02), 0, 0.94 + (H - 0.94) / 2), (0.04, D, H - 0.94))], [m['tabua_v']], seed=8 + s)
    boards(n + '_topo', [((0, 0, H - 0.02), (W, D, 0.04))], [m['tabua']], seed=10)
    box(n + '_fundo', (W - 0.08, 0.02, H - 0.94), (0, D / 2 - 0.01, 0.94 + (H - 0.94) / 2), m['branco'], 0.002)
    shelves = [1.3, 1.62, 1.95]
    for z in shelves:
        box(n + f'_prateleira{z}', (W - 0.08, D - 0.03, 0.025), (0, 0.0, z), m['branco'], 0.004)
    for i, x in enumerate((-0.15, 0.13)):
        canister(n + f'_lata_grande{i}', (x, -0.02, 0.94), 0.075, 0.24)
    tin = plain('Lata verde', '#4f9a2b', 0.35, 0.3)
    for i in range(4):
        g = canister(n + f'_lata_verde{i}', (-0.22 + i * 0.145, -0.02, 1.315), 0.045, 0.1, tin, steel(), knob=False)
    for i in range(3):
        canister(n + f'_jarra{i}', (-0.18 + i * 0.18, -0.02, 1.635), 0.055, 0.17)
    for i in range(3):
        canister(n + f'_jarra_alta{i}', (-0.18 + i * 0.18, -0.02, 1.965), 0.05, 0.16)


def painel(col):
    m = mats()
    begin_item('R1_Painel_Cardapio', col, 'Parede de fundo com cardápio e letreiro')
    n = 'R1_Painel'
    W = 1.85
    plank_face(n + '_tabuas', -W / 2, W / 2, 0.0, 0.0, 2.3, m, seed=12)
    box(n + '_header', (2.6, 0.24, 0.52), (-0.28, -0.08, 2.56), m['fosco'], 0.01)
    plane(n + '_header_arte', 2.25, 0.48, (-0.28, -0.202, 2.56), image_mat('Letreiro quiosque', f'{TEX}/r1_header.png', 0.4, emit_str=0.6))
    box(n + '_led_header', (2.3, 0.03, 0.012), (-0.29, -0.17, 2.3), emit('LED quente', '#ffd49a', 12), 0)
    box(n + '_quadro', (1.75, 0.04, 1.1), (0.0, -0.03, 1.72), m['fosco'], 0.006)
    for i in range(3):
        plane(n + f'_menu{i}', 0.56, 1.02, (-0.575 + i * 0.575, -0.052, 1.72), image_mat(f'Menu quiosque {i}', f'{TEX}/r1_menu_{i}.png', 0.7, emit_str=0.15))
    box(n + '_bancada_corpo', (1.3, 0.38, 0.86), (0.05, -0.2, 0.43), m['fosco'], 0.004)
    plank_face(n + '_bancada_frente', -0.6, 0.7, -0.4, 0.05, 0.86, m, seed=13)
    box(n + '_bancada_tampo', (1.34, 0.42, 0.04), (0.05, -0.2, 0.88), m['preto'], 0.006)
    box(n + '_cuba', (0.32, 0.26, 0.01), (0.55, -0.2, 0.901), steel(), 0.0)
    tube(n + '_torneira', [(0.55, -0.05, 0.9), (0.55, -0.06, 1.12), (0.55, -0.15, 1.16), (0.55, -0.2, 1.08)], 0.012, mat=chrome())
    cyl(n + '_registro', 0.016, 0.06, (0.61, -0.06, 0.9), chrome(), 16)


def maquina(col):
    begin_item('R1_Maquina_Espresso', col, 'Máquina de espresso creme')
    espresso('R1_Maquina', (0, 0, 0), plain('Preto fosco', '#1a1a1a', 0.6), plain('Preto fosco', '#1a1a1a', 0.6), plain('Bege dourado', '#d8c08a', 0.35, 0.3))


def batedeira(col):
    begin_item('R1_Batedeira', col, 'Batedeira planetária')
    n = 'R1_Batedeira'
    bd = plain('Prata acetinado', '#cfd1d3', 0.3, 0.8)
    rbox(n + '_base', (0.22, 0.32, 0.06), 0.025, (0, 0, 0.03), bd, 4)
    rbox(n + '_coluna', (0.12, 0.1, 0.3), 0.04, (0, 0.11, 0.2), bd, 4)
    o = rbox(n + '_cabeca', (0.13, 0.34, 0.13), 0.06, (0, 0.02, 0.38), bd, 5)
    cyl(n + '_eixo', 0.02, 0.04, (0, -0.06, 0.28), chrome(), 16)
    lathe(n + '_tigela', [(0, 0), (0.05, 0), (0.1, 0.05), (0.11, 0.16), (0.115, 0.165), (0.105, 0.165), (0.095, 0.05), (0.04, 0.008), (0, 0.008)], (0, -0.06, 0.06), steel(), 32, sharp=None)
    tube(n + '_batedor', [(0, -0.06, 0.27), (0.03, -0.06, 0.12), (0, -0.06, 0.08), (-0.03, -0.06, 0.12), (0, -0.06, 0.27)], 0.004, mat=chrome())


def liquidificador(col):
    begin_item('R1_Liquidificador', col, 'Liquidificador')
    n = 'R1_Liquidificador'
    rbox(n + '_base', (0.17, 0.17, 0.12), 0.02, (0, 0, 0.06), plain('Base clara', '#e4e4e0', 0.35), 3)
    cyl(n + '_botao', 0.02, 0.012, (0, -0.088, 0.06), black_metal(), 16, rot=(P / 2, 0, 0))
    lathe(n + '_copo', [(0, 0), (0.06, 0), (0.085, 0.24), (0.08, 0.24), (0.055, 0.01), (0, 0.01)], (0, 0, 0.12), glass('Vidro liquidificador', '#f4f7f4', 0.05), 8, rot=(0, 0, P / 8), sharp=30)
    lathe(n + '_suco', [(0, 0), (0.055, 0), (0.075, 0.15), (0, 0.15)], (0, 0, 0.13), plain('Suco verde', '#8dbf3a', 0.3), 8, rot=(0, 0, P / 8))
    cyl(n + '_tampa', 0.088, 0.025, (0, 0, 0.36), plain('Tampa preta', '#202020', 0.4), 8, rot=(0, 0, P / 8))


def copos(col):
    begin_item('R1_Copos_Para_Levar', col, 'Bandeja de copos para levar')
    n = 'R1_Copos'
    box(n + '_bandeja', (0.42, 0.16, 0.02), (0, 0, 0.01), plain('Preto fosco', '#1a1a1a', 0.6), 0.004)
    for i in range(5):
        takeaway_cup(n + f'_copo{i}', (-0.17 + i * 0.085, 0.0, 0.02), 0.035, 0.11)
    g = group(n + '_pilha', (0.28, 0, 0))
    for k in range(6):
        lathe(n + f'_pilha{k}', [(0, 0), (0.025, 0), (0.036, 0.11), (0, 0.11)], (0, 0, k * 0.012), plain('Copo papel verde', '#6bb83a', 0.5), 24, parent=g)


def build(col):
    for f in (balcao, vitrine, estante, painel, maquina, batedeira, liquidificador, copos):
        f(col)


def scene(col, it, cena):
    CTX['col'] = cena
    instance('C_Balcao', it['R1_Balcao_Quiosque'], (0, 0, 0))
    instance('C_Vitrine', it['R1_Vitrine_Curva'], (-0.175, -0.5, 0.6), (0, 0, 0), 1.0)
    instance('C_Estante', it['R1_Estante_Latas'], (-0.875, 0.62, 0))
    instance('C_Painel', it['R1_Painel_Cardapio'], (0.275, 0.8, 0))
    instance('C_Maquina', it['R1_Maquina_Espresso'], (0.82, 0.1, 1.02), (0, 0, -0.35), 0.8)
    instance('C_Batedeira', it['R1_Batedeira'], (-0.45, 0.62, 0.9))
    instance('C_Liquidificador', it['R1_Liquidificador'], (-0.1, 0.64, 0.9))
    instance('C_Copos', it['R1_Copos_Para_Levar'], (0.55, 0.3, 1.02), (0, 0, -0.1))
    box('Piso', (30, 30, 0.02), (0, 0, -0.01), plain('Piso estúdio', '#e4dfe2', 0.7), 0, parent=None)
    box('Fundo', (30, 0.02, 12), (0, 7, 6), plain('Fundo estúdio', '#e8e2e6', 0.8), 0, parent=None)
    box('Fundo_lado', (0.02, 30, 12), (6, 0, 6), plain('Fundo estúdio', '#e8e2e6', 0.8), 0, parent=None)
    world('#f1ecef', 0.9)
    light('Sol', 'SUN', (-2, -3, 6), 2.2, '#fff6ec', 0.25, (0, 0, 0), cena)
    light('Area_frente', 'AREA', (-3, -5, 3.5), 900, '#ffffff', 5, (0, 0, 1), cena)
    light('Area_alto', 'AREA', (0, -0.5, 4.5), 600, '#fff4e8', 3, (0, 0, 0), cena)
    cam = camera('Cam_Ref1', (-2.55, -4.3, 2.9), (0.18, -0.05, 1.2), 44, cena)
    return cam, (500, 500)
