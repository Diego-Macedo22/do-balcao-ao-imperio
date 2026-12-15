from common import *

TITLE = 'Ref2 Balcão Coffee'
PHOTO = '7d0a0661-ref2_balcao_coffee.jpg'
EXPOSURE = -0.2


def mats():
    return dict(
        pinus=vcol_wood('Pinus claro', '#e4c995', '#c9a671', 'X', 9.0),
        escura=wood('Madeira escura', '#4a3123', '#2a1a12', 'X', 10.0, 0.5),
        escura_z=wood('Madeira escura vertical', '#4a3123', '#2a1a12', 'Z', 10.0, 0.5),
        teal=noisy('Veludo teal', '#0f8a86', '#0a6764', 30, 0.75, bump=0.02, sheen=0.6),
        preto=plain('Preto fosco', '#1a1a1a', 0.6),
        branco=plain('Parede branca', '#f0ece6', 0.85),
    )


def balcao(col):
    m = mats()
    begin_item('R2_Balcao_Coffee', col, 'Balcão de pinus com letreiro Coffee')
    n = 'R2_Balcao'
    L = 2.6
    H = 1.02
    box(n + '_corpo', (L, 0.55, H - 0.06), (0, 0.3, (H - 0.06) / 2), m['preto'], 0.0)
    specs = []
    ph = 0.106
    rows = int(H / ph)
    for i in range(rows):
        z = ph * (i + 0.5)
        if 0.6 < z < 0.86:
            specs.append(((-L / 2 + (L - 0.55) / 2, 0, z), (L - 0.55, 0.024, ph * 0.94)))
            specs.append(((L / 2 - 0.05, 0, z), (0.1, 0.024, ph * 0.94)))
        else:
            specs.append(((0, 0, z), (L, 0.024, ph * 0.94)))
    boards(n + '_tabuas', specs, [m['pinus']], bev=0.004, jit=0.12, seed=3)
    box(n + '_nicho', (0.45, 0.2, 0.24), (L / 2 - 0.325, 0.09, 0.74), m['escura'], 0.004)
    for i, x in enumerate((-0.12, 0.0, 0.12)):
        potted_plant(n + f'_planta{i}', (L / 2 - 0.325 + x, 0.04, 0.625), 0.035, 0.05, plain('Vaso branco', '#f4f2ee', 0.3, coat=0.4), 20, 0.05, 0.02, 0.7, seed=i + 2)
    ang = math.radians(35)
    Ls = 0.75
    g = group(n + '_lateral_angulada', (-L / 2, 0, 0), (0, 0, P - ang) if False else (0, 0, ang))
    specs2 = [((-Ls / 2, 0, ph * (i + 0.5)), (Ls, 0.024, ph * 0.94)) for i in range(rows)]
    boards(n + '_tabuas_anguladas', specs2, [m['pinus']], bev=0.004, jit=0.12, seed=4, parent=g)
    box(n + '_corpo_angulado', (Ls, 0.5, H - 0.06), (-Ls / 2, 0.27, (H - 0.06) / 2), m['preto'], 0.0, parent=g)
    tp = [(-L / 2 - 0.04, -0.05), (L / 2 + 0.06, -0.05), (L / 2 + 0.06, 0.6), (-L / 2 + 0.3, 0.6)]
    ex = (-L / 2 - math.cos(ang) * (Ls + 0.05), -math.sin(ang) * (Ls + 0.05))
    tp = [(ex[0] - 0.03, ex[1] - 0.03)] + tp[:3] + [(-L / 2 + 0.3, 0.6), (ex[0] + 0.5 * math.sin(ang), ex[1] + 0.5 * math.cos(ang) * 0.4 + 0.2)]
    tp = [(-L / 2 - 0.04, -0.05), (L / 2 + 0.06, -0.05), (L / 2 + 0.06, 0.6), (-L / 2 + 0.25, 0.6), (ex[0] + 0.36, ex[1] + 0.45), (ex[0] - 0.04, ex[1] - 0.02)]
    extrude_profile(n + '_tampo', tp, 0.06, (0, 0, H - 0.06), m['escura'], bev=0.008)
    box(n + '_pilar', (0.1, 0.62, H + 0.08), (L / 2 + 0.05, 0.27, (H + 0.08) / 2), m['escura_z'], 0.006)
    cola = plain('Letra marrom', '#2e1c12', 0.45)
    text(n + '_letreiro', 'Coffee', 0.42, 0.06, (0.1, -0.04, 0.2), mat=cola, fnt='sans', spacing=0.95)


def banqueta(col):
    m = mats()
    begin_item('R2_Banqueta_Teal', col, 'Banqueta alta de veludo teal')
    n = 'R2_Banqueta'
    sz = 0.74
    g = group(n + '_assento', (0, 0, sz))
    o = cyl(n + '_almofada', 0.2, 0.07, (0, 0, 0), m['teal'], 32, bev=0.03, seg=4, parent=g)
    o = ring_shell(n + '_encosto', 0.205, 0.05, 0.04, 0.26, P * 0.15, P * 0.85, 24, mat=m['teal'], parent=g, bev=0.02)
    o.modifiers['Bevel'].segments = 4
    box(n + '_base_assento', (0.26, 0.26, 0.02), (0, 0, -0.01), black_metal(), 0.003, parent=g)
    stool_legs(n, sz - 0.02, 0.12, 0.2, 4, 0.011, ring=(0.28, 0))


def pendente_domo(col):
    begin_item('R2_Pendente_Domo', col, 'Pendente domo branco')
    pendant_dome('R2_Domo', (0, 0, 0), 0.22, 0.17, plain('Cúpula branca', '#f6f4f0', 0.3), drop=0.9)


def pendente_preto(col):
    begin_item('R2_Pendente_Preto', col, 'Pendente cilíndrico preto')
    pendant_dome('R2_Cilindro', (0, 0, 0), 0.06, 0.13, plain('Metal preto fosco', '#161616', 0.5, 0.5), drop=1.1, kind='cyl')


def estante(col):
    m = mats()
    begin_item('R2_Estante_Nichos', col, 'Estante de nichos escura')
    n = 'R2_Estante'
    W, D, H = 0.95, 0.35, 2.2
    cols, rows = 3, 5
    t = 0.03
    specs = []
    for i in range(cols + 1):
        x = -W / 2 + i * (W - t) / cols + t / 2
        specs.append(((x, 0, H / 2), (t, D, H), 1))
    for j in range(rows + 1):
        z = j * (H - t) / rows + t / 2
        specs.append(((0, 0, z), (W, D, t), 0))
    boards(n + '_estrutura', specs, [vcol_wood('Escura nichos', '#4a3123', '#2a1a12', 'X', 10), vcol_wood('Escura nichos vertical', '#4a3123', '#2a1a12', 'Z', 10)], bev=0.003, jit=0.05)
    rnd = random.Random(8)
    cw = (W - t) / cols
    ch = (H - t) / rows
    for j in range(rows):
        for i in range(cols):
            x = -W / 2 + t + cw * (i + 0.5) - t / 2
            z = j * ch + t
            k = (i + j * 2) % 5
            if k == 0:
                for b in range(2):
                    bottle(n + f'_garrafa{i}{j}{b}', (x - 0.05 + b * 0.1, 0, z), 0.03, 0.24, label=plain('Rótulo creme', '#efe6d2', 0.6))
            elif k == 1:
                potted_plant(n + f'_planta{i}{j}', (x, 0, z), 0.06, 0.08, plain('Vaso branco', '#f4f2ee', 0.3, coat=0.4), 25, 0.07, 0.025, seed=i * 7 + j)
            elif k == 2:
                for b in range(3):
                    cup(n + f'_xicara{i}{j}{b}', (x - 0.08 + b * 0.08, 0, z), 0.03, 0.06)
            elif k == 3:
                canister(n + f'_pote{i}{j}', (x, 0, z), 0.06, 0.16, glass('Vidro', '#ffffff'), plain('Tampa madeira', '#8a6040', 0.6))
                lathe(n + f'_graos{i}{j}', [(0, 0), (0.055, 0), (0.055, 0.09), (0, 0.1)], (x, 0, z + 0.008), plain('Grãos de café', '#3a2016', 0.7), 24)


def prateleira(col):
    m = mats()
    begin_item('R2_Prateleira_Parede', col, 'Prateleira de parede com potes')
    n = 'R2_Prateleira'
    box(n + '_tabua', (0.9, 0.2, 0.035), (0, 0, 0), m['escura'], 0.004)
    for s in (-1, 1):
        box(n + f'_mao_francesa{s}a', (0.02, 0.02, 0.15), (s * 0.32, 0.09, -0.09), black_metal(), 0.003)
        box(n + f'_mao_francesa{s}b', (0.02, 0.18, 0.02), (s * 0.32, 0.0, -0.028), black_metal(), 0.003)
    for i in range(4):
        canister(n + f'_pote{i}', (-0.3 + i * 0.13, -0.01, 0.018), 0.04, 0.1 + 0.03 * (i % 2), glass('Vidro', '#ffffff'), plain('Tampa madeira', '#8a6040', 0.6))
        lathe(n + f'_conteudo{i}', [(0, 0), (0.036, 0), (0.036, 0.06), (0, 0.065)], (-0.3 + i * 0.13, -0.01, 0.024), plain(f'Conteúdo {i}', ['#3a2016', '#e8dcc2', '#6a3a22', '#c9a36a'][i], 0.7), 20)
    potted_plant(n + '_planta', (0.33, 0, 0.018), 0.045, 0.06, plain('Vaso branco', '#f4f2ee', 0.3, coat=0.4), 22, 0.06, 0.022, seed=11)


def vitrine(col):
    m = mats()
    begin_item('R2_Vitrine_Doces', col, 'Vitrine de doces com base de madeira')
    n = 'R2_Vitrine'
    box(n + '_movel', (0.8, 0.62, 0.82), (0, 0, 0.41), m['escura'], 0.008)
    for i in range(2):
        box(n + f'_porta{i}', (0.37, 0.02, 0.7), (-0.195 + i * 0.39, -0.315, 0.42), m['escura_z'], 0.006)
        cyl(n + f'_puxador{i}', 0.008, 0.12, (-0.03 + i * 0.06, -0.33, 0.6), black_metal(), 12, rot=(0, 0, 0))
    glass_case(n + '_expositor', 0.8, 0.6, 0.48, black_metal(), shelves=(0.24,), parent=group(n + '_topo', (0, 0, 0.82)))


def lousa(col):
    begin_item('R2_Lousa_Cardapio', col, 'Lousa de cardápio alta')
    n = 'R2_Lousa'
    box(n + '_placa', (0.9, 0.04, 1.95), (0, 0, 0.975), plain('Lousa', '#191919', 0.8), 0.006)
    plane(n + '_arte', 0.84, 1.82, (0, -0.021, 0.975), image_mat('Lousa Caffe Latte', f'{TEX}/r2_chalk.png', 0.85, emit_str=0.05))


def parede_tijolo(col):
    begin_item('R2_Parede_Tijolo', col, 'Painel de tijolinho aparente')
    box('R2_Parede_Tijolo_painel', (3.0, 0.06, 2.4), (0, 0, 1.2), brick('Tijolo', '#7a3522', '#5a2517', '#6e625a', 2.3), 0.004)


def teto(col):
    m = mats()
    begin_item('R2_Teto_Ripado', col, 'Sanca preta com forro ripado e LED')
    n = 'R2_Teto'
    W, D, H = 3.4, 1.7, 0.32
    pf = [(-W / 2, -D / 2 + 0.25), (-W / 2 + 0.25, -D / 2), (W / 2 - 0.25, -D / 2), (W / 2, -D / 2 + 0.25), (W / 2, D / 2), (-W / 2, D / 2)]
    o = extrude_profile(n + '_sanca', pf, H, (0, 0, 0), m['preto'], bev=0.006)
    ins = [(-W / 2 + 0.18, -D / 2 + 0.32), (-W / 2 + 0.32, -D / 2 + 0.18), (W / 2 - 0.32, -D / 2 + 0.18), (W / 2 - 0.18, -D / 2 + 0.32), (W / 2 - 0.18, D / 2 - 0.1), (-W / 2 + 0.18, D / 2 - 0.1)]
    extrude_profile(n + '_rebaixo', ins, 0.02, (0, 0, -0.005), plain('Interno preto', '#0d0d0d', 0.7), bev=0)
    specs = []
    k = 0
    x = -W / 2 + 0.22
    while x < W / 2 - 0.22:
        specs.append(((x + 0.04, 0, 0.01), (0.08, D - 0.42, 0.02)))
        x += 0.1
    boards(n + '_ripas', specs, [vcol_wood('Ripa teto', '#b57a45', '#7a4a26', 'Y', 12)], loc=(0, 0.04, -0.012), bev=0.003)
    for i in range(4):
        box(n + f'_led{i}', (0.7, 0.03, 0.012), (-1.1 + i * 0.75, -0.05 + 0.15 * (i % 2), -0.03), emit('LED frio', '#f4f6ff', 20), 0, rot=(0, 0, 0.12))


def build(col):
    for f in (balcao, banqueta, pendente_domo, pendente_preto, estante, prateleira, vitrine, lousa, parede_tijolo, teto):
        f(col)


def scene(col, it, cena):
    CTX['col'] = cena
    m = mats()
    root = group('Ambiente_R2', parent=None)
    floor = [((r * 0.14 - 3.0, x * 1.2 + (0.6 if r % 2 else 0) + (0.37 * (r % 3)), -0.01), (0.135, 1.18, 0.02)) for r in range(46) for x in range(-3, 6)]
    boards('Piso_madeira', floor, [vcol_wood('Piso carvalho', '#7a4a2c', '#4a2a16', 'Y', 28, 0.45)], bev=0.003, jit=0.15, parent=root)
    box('Parede_fundo', (8, 0.1, 3.2), (0, 2.0, 1.6), m['branco'], 0, parent=root)
    box('Parede_esq', (0.1, 6, 3.2), (-2.6, 0, 1.6), m['branco'], 0, parent=root)
    box('Teto', (8, 7, 0.1), (0, 0, 3.15), plain('Teto branco', '#f2f0ec', 0.9), 0, parent=root)
    box('Pilar_esq', (0.12, 0.6, 3.1), (-1.55, 1.55, 1.55), m['branco'], 0, parent=root)
    instance('C_Tijolo', it['R2_Parede_Tijolo'], (0.2, 1.93, 0))
    instance('C_Balcao', it['R2_Balcao_Coffee'], (0.05, 0.0, 0))
    for i, (x, y, r) in enumerate(((-2.0, -0.55, 0.4), (-1.7, -0.25, 0.2), (-1.45, -0.62, 0.0))):
        instance(f'C_Banqueta{i}', it['R2_Banqueta_Teal'], (x, y, 0), (0, 0, P + r))
    instance('C_Lousa', it['R2_Lousa_Cardapio'], (-1.95, 1.4, 0.55), (0, 0, 0.0))
    instance('C_Domo', it['R2_Pendente_Domo'], (-1.65, 0.55, 1.88))
    instance('C_Preto', it['R2_Pendente_Preto'], (-1.15, 0.85, 1.85))
    instance('C_Estante', it['R2_Estante_Nichos'], (1.05, 1.72, 0))
    instance('C_Prateleira1', it['R2_Prateleira_Parede'], (-0.55, 1.78, 1.55))
    instance('C_Prateleira2', it['R2_Prateleira_Parede'], (0.15, 1.78, 1.75))
    instance('C_Vitrine', it['R2_Vitrine_Doces'], (1.95, 0.3, 0), (0, 0, 0.0))
    instance('C_Teto', it['R2_Teto_Ripado'], (-0.2, 0.9, 2.62))
    world('#e8ddd2', 0.5)
    light('Area_teto', 'AREA', (0, 0.3, 2.6), 300, '#fff1de', 3, (0, 0.3, 0), cena)
    light('Area_frente', 'AREA', (1.5, -3.5, 2.2), 500, '#fff6ea', 3, (0, 0.5, 1), cena)
    light('Spot_letreiro', 'SPOT', (0.3, -1.8, 2.4), 200, '#ffe9c8', 0.2, (0.2, 0, 0.4), cena, spot=0.9)
    cam = camera('Cam_Ref2', (-0.95, -3.3, 1.55), (0.4, 0.7, 1.2), 24, cena)
    return cam, (500, 525)
