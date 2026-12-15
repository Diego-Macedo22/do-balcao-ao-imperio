from common import *
import lib

TITLE = 'Ref6 Diner ao entardecer'
PHOTO = 'e4aa65b0-ref6_diner.jpg'
EXPOSURE = 0.3

BL = 1.25


def mats():
    return dict(
        vinil=leather('Vinil vermelho', '#7d1a22', '#4a0c12', 0.32),
        vinil_esc=plain('Vinil vinho', '#4d1016', 0.45, coat=0.3),
        xadrez=image_mat('Toalha xadrez', f'{TEX}/gingham.png', 0.55, box_proj=True, scale=(2.5, 2.5, 2.5)),
        cromo=chrome(),
        preto=black_metal(),
        lambri=plain('Lambri branco', '#e6e1d8', 0.6),
        madeira=wood('Painel madeira diner', '#8a5a36', '#5c381f', 'Z', 14, 0.5, coat=0.2),
        caixilho=plain('Caixilho escuro', '#3b3330', 0.5, 0.3),
    )


def booth(col):
    m = mats()
    begin_item('R6_Booth_Vermelho', col, 'Banco booth de vinil vermelho')
    n = 'R6_Booth'
    box(n + '_base', (BL, 0.5, 0.36), (0, 0.05, 0.18), m['vinil_esc'], 0.01)
    box(n + '_rodape', (BL - 0.02, 0.46, 0.06), (0, 0.06, 0.03), m['preto'], 0.004)
    rbox(n + '_assento', (BL - 0.02, 0.52, 0.12), 0.045, (0, 0.03, 0.42), m['vinil'], 4)
    rbox(n + '_encosto', (BL - 0.02, 0.16, 0.62), 0.06, (0, 0.27, 0.8), m['vinil'], 4, rot=(-0.1, 0, 0))
    box(n + '_costas', (BL, 0.08, 1.1), (0, 0.36, 0.55), m['vinil_esc'], 0.012)
    rbox(n + '_topo', (BL + 0.02, 0.14, 0.1), 0.045, (0, 0.34, 1.12), m['vinil'], 4)
    for sx in (-1, 1):
        box(n + f'_lateral{sx}', (0.03, 0.58, 1.12), (sx * (BL / 2 + 0.005), 0.1, 0.56), m['vinil_esc'], 0.01)
        tube(n + f'_friso{sx}', [(sx * (BL / 2 + 0.022), -0.19, 0.02), (sx * (BL / 2 + 0.022), -0.19, 0.48), (sx * (BL / 2 + 0.022), 0.39, 1.16)], 0.006, mat=m['cromo'], bez=False, res=1)


def mesa(col):
    m = mats()
    begin_item('R6_Mesa_Xadrez', col, 'Mesa com toalha xadrez')
    n = 'R6_Mesa'
    W, D, H = 1.05, 0.72, 0.76
    box(n + '_tampo', (W, D, 0.03), (0, 0, H - 0.015), plain('MDF', '#7a6a5a', 0.6), 0.004)
    cyl(n + '_coluna', 0.04, H - 0.03, (0, 0, 0), m['preto'], 20)
    cyl(n + '_pe', 0.26, 0.025, (0, 0, 0), m['preto'], 32, r2=0.22)
    box(n + '_toalha_topo', (W + 0.04, D + 0.04, 0.006), (0, 0, H + 0.003), m['xadrez'], 0.002)
    drop = 0.26
    pts = []
    for i in range(9):
        t = i / 8
        pts.append((-(D + 0.04) / 2 - 0.006 * math.sin(t * 9), H - t * drop))
    for sy in (-1, 1):
        prof = [(y * sy, z) for (y, z) in pts]
        sheet_x(n + f'_aba{sy}', prof, -(W + 0.04) / 2, (W + 0.04) / 2, mat=m['xadrez'], nx=12, thick=0.004)
    side = [(-(W + 0.04) / 2 - (y + (D + 0.04) / 2), z) for (y, z) in pts]
    for sx in (-1, 1):
        prof = side
        sheet_x(n + f'_abal{sx}', prof, -(D + 0.04) / 2, (D + 0.04) / 2, mat=m['xadrez'], nx=10, thick=0.004, rot=(0, 0, sx * P / 2))
    extrude_profile(n + '_ponta', [(0.0, 0.0), (0.12, -0.18), (0.0, -0.36), (-0.12, -0.18)], 0.004, (-W / 2 - 0.02, -D / 2 - 0.02, H - 0.02), m['xadrez'], rot=(P / 2, 0, -P / 4), bev=0.001, seg=1)


def guardanapo(col):
    m = mats()
    begin_item('R6_Porta_Guardanapo', col, 'Porta-guardanapo cromado')
    n = 'R6_Guard'
    rbox(n + '_corpo', (0.1, 0.12, 0.13), 0.012, (0, 0, 0.065), m['cromo'], 3)
    box(n + '_papel', (0.085, 0.005, 0.1), (0, -0.061, 0.07), plain('Papel', '#f2efe9', 0.8), 0.002)
    box(n + '_papel2', (0.085, 0.005, 0.1), (0, 0.061, 0.07), plain('Papel', '#f2efe9', 0.8), 0.002)


def condimentos(col):
    m = mats()
    begin_item('R6_Saleiro_Pimenteiro', col, 'Saleiro, pimenteiro e açucareiro')
    n = 'R6_Cond'
    pap = noisy('Copo papel', '#efeae2', '#d9d2c6', 30, 0.7, bump=0.02)
    for k, (x, h) in enumerate(((-0.05, 0.14), (0.05, 0.12))):
        lathe(n + f'_pote{k}', [(0, 0), (0.028, 0), (0.03, h * 0.9), (0.028, h), (0, h)], (x, 0, 0), pap, 24, closed=True)
        cyl(n + f'_tampa{k}', 0.029, 0.015, (x, 0, h), m['cromo'], 24)
    for k, x in enumerate((-0.03, 0.03)):
        lathe(n + f'_saleiro{k}', [(0, 0), (0.017, 0), (0.019, 0.05), (0.016, 0.06), (0, 0.06)], (x, 0.07, 0), glass('Vidro', '#ffffff'), 20, closed=True)
        lathe(n + f'_conteudo{k}', [(0, 0.003), (0.015, 0.003), (0.016, 0.035), (0, 0.035)], (x, 0.07, 0), plain('Sal' if k == 0 else 'Pimenta', '#f0eee8' if k == 0 else '#3a2c22', 0.8), 16, closed=True)
        lathe(n + f'_tampinha{k}', [(0, 0), (0.016, 0), (0.016, 0.012), (0.01, 0.02), (0, 0.021)], (x, 0.07, 0.06), m['cromo'], 20, closed=True)


def cardapio(col):
    m = mats()
    begin_item('R6_Porta_Cardapio', col, 'Suporte de cardápio e cardápios')
    n = 'R6_Card'
    box(n + '_base', (0.12, 0.05, 0.012), (0, 0, 0.006), m['cromo'], 0.003)
    box(n + '_moldura', (0.11, 0.008, 0.16), (0, 0, 0.092), glass('Acrílico', '#ffffff', 0.05), 0.002, rot=(-0.08, 0, 0))
    plane(n + '_papel', 0.1, 0.14, (0, -0.006, 0.092), image_mat('Cardápio diner', f'{TEX}/menu_card.png', 0.7), rot=(P / 2 - 0.08, 0, 0))
    cores = ['#8a2a22', '#2e3f5a', '#c8b07a', '#3e5a3a', '#6a4a7a']
    for k, c in enumerate(cores):
        box(n + f'_livro{k}', (0.03, 0.2, 0.28), (0.22 + k * 0.034, 0.1, 0.14), plain(f'Capa {k}', c, 0.6), 0.004, rot=(0, -0.08 * (k == 4), 0))
    plane(n + '_capa_frente', 0.19, 0.27, (0.22, -0.002, 0.14), image_mat('Cartaz 0', f'{TEX}/poster_0.png', 0.6), rot=(P / 2, 0, 0))


def pendente(col):
    m = mats()
    begin_item('R6_Pendente_Diner', col, 'Pendente de prato metálico')
    n = 'R6_Pend'
    lathe(n + '_cupula', [(0.0, 0.12), (0.03, 0.12), (0.045, 0.09), (0.07, 0.05), (0.16, 0.01), (0.2, 0.0)], (0, 0, 0), plain('Metal grafite', '#2c2a28', 0.4, 0.7), 40)
    solidify(bpy.data.objects[n + '_cupula'], 0.004)
    bulb(n + '_lampada', (0, 0, 0.06), 0.045, kind='edison', mat=emit('Lâmpada diner', '#ffc06a', 30))
    cord(n + '_fio', (0, 0, 1.2), (0, 0, 0.12))
    cyl(n + '_canopla', 0.05, 0.03, (0, 0, 1.18), m['preto'], 20)


def parede(col):
    m = mats()
    begin_item('R6_Parede_Lambri', col, 'Módulo de parede com lambri e janela')
    n = 'R6_Parede'
    L, H = 2.4, 3.0
    k = 0
    for i in range(int(L / 0.1)):
        box(n + f'_ripa{i}', (0.012, 0.098, 0.92), (0, -L / 2 + 0.05 + i * 0.1, 0.46), m['lambri'], 0.003)
    box(n + '_peitoril', (0.16, L, 0.04), (-0.06, 0, 0.94), plain('Peitoril', '#ece7df', 0.5), 0.006)
    box(n + '_baguete', (0.03, L, 0.04), (-0.012, 0, 0.04), m['lambri'], 0.004)
    for z0, z1 in ((0.96, 1.02), (2.3, 2.42)):
        box(n + f'_trav{z0}', (0.1, L, z1 - z0), (0.03, 0, (z0 + z1) / 2), m['caixilho'], 0.006)
    for y in (-L / 2 + 0.04, L / 2 - 0.04):
        box(n + f'_mont{y:.2f}', (0.1, 0.08, 1.4), (0.03, y, 1.66), m['caixilho'], 0.006)
    for i in range(6):
        box(n + f'_painel{i}', (0.02, L / 6 - 0.01, H - 2.42), (-0.01, -L / 2 + (i + 0.5) * L / 6, (H + 2.42) / 2), m['madeira'], 0.004)
    box(n + '_moldura_teto', (0.05, L, 0.05), (-0.03, 0, H - 0.03), m['caixilho'], 0.005)


def poster(col):
    begin_item('R6_Quadro_Poster', col, 'Quadros de pôster vintage')
    n = 'R6_Poster'
    fr = plain('Moldura preta', '#1c1a18', 0.5)
    for k in range(3):
        y = (k - 1) * 0.5
        box(n + f'_moldura{k}', (0.03, 0.42, 0.58), (0, y, 0.29), fr, 0.004)
        plane(n + f'_arte{k}', 0.38, 0.54, (-0.017, y, 0.29), image_mat(f'Cartaz {k}', f'{TEX}/poster_{k}.png', 0.6), rot=(P / 2, 0, -P / 2))


def neon(col):
    begin_item('R6_Letreiro_Neon', col, 'Letreiro neon genérico DINER')
    n = 'R6_Neon'
    cyl(n + '_fundo', 0.3, 0.04, (0, 0, 0), plain('Placa preta', '#1a1416', 0.4), 40, rot=(P / 2, 0, 0))
    torus(n + '_anel', 0.27, 0.012, (0, -0.045, 0), emit('Neon azul', '#3f7bff', 40), 48, 8, rot=(P / 2, 0, 0))
    torus(n + '_anel2', 0.2, 0.008, (0, -0.045, 0), emit('Neon vermelho', '#ff2a3a', 40), 48, 8, rot=(P / 2, 0, 0))
    text(n + '_texto', 'DINER', 0.11, 0.01, (0, -0.05, -0.05), mat=emit('Neon branco', '#fff2f0', 25), fnt='sans')
    text(n + '_sub', 'aberto', 0.05, 0.006, (0, -0.05, -0.13), mat=emit('Neon vermelho', '#ff2a3a', 40), fnt='sans_med')


def vaso(col):
    begin_item('R6_Vaso_Seco', col, 'Vaso com flores secas')
    n = 'R6_Vaso'
    pot(n + '_vaso', (0, 0, 0), 0.06, 0.1, plain('Cerâmica bege', '#cbb79a', 0.6))
    rnd = random.Random(4)
    pl = []
    for i in range(70):
        a = rnd.uniform(0, math.tau)
        u = rnd.uniform(0.3, 1)
        d = (math.cos(a) * u * 0.6, math.sin(a) * u * 0.6, 1)
        r = rnd.uniform(0.05, 0.16)
        pl.append(((math.cos(a) * 0.03, math.sin(a) * 0.03, 0.09 + r), d, (0, 0, 1), rnd.uniform(0.8, 1.3)))
    scatter(n + '_capim', pl, L=0.12, W=0.025, fold=0.1, mat=leafmat('Capim seco', '#d8b878', '#9a7a48'), seed=3)


def build(col):
    for f in (booth, mesa, guardanapo, condimentos, cardapio, pendente, parede, poster, neon, vaso):
        f(col)


def scene(col, it, cena):
    root = group('Ambiente_R6', parent=None)
    box('Piso', (8, 16, 0.02), (-3, 4, -0.01), noisy('Piso vinílico escuro', '#3a3436', '#2a2527', 6, 0.5, bump=0.02), 0, parent=root)
    tiles = [((-x * 0.6 - 0.3, y * 0.6, 3.0), (0.585, 0.585, 0.02)) for x in range(0, 8) for y in range(-4, 16)]
    boards('Teto_placas', tiles, [plain('Placa forro', '#5a4048', 0.8)], bev=0.004, jit=0.06, parent=root)
    box('Teto_grade', (6, 14, 0.01), (-2.4, 4, 3.02), plain('Grade forro', '#2a2024', 0.6), 0, parent=root)
    box('Parede_fundo', (6, 0.2, 3.2), (-2.6, 9.2, 1.6), plain('Parede bege', '#cdb89a', 0.8), 0, parent=root)
    box('Parede_esq', (0.2, 14, 3.2), (-3.6, 3, 1.6), plain('Parede bege', '#cdb89a', 0.8), 0, parent=root)
    for i in range(5):
        instance(f'C_Parede{i}', it['R6_Parede_Lambri'], (0, -2.4 + i * 2.4, 0))
    for i in range(3):
        y = i * 2.2
        instance(f'C_Booth_frente{i}', it['R6_Booth_Vermelho'], (-BL / 2, y - 0.78, 0), (0, 0, P))
        instance(f'C_Booth_tras{i}', it['R6_Booth_Vermelho'], (-BL / 2, y + 0.78, 0))
        instance(f'C_Mesa{i}', it['R6_Mesa_Xadrez'], (-0.55, y, 0))
        instance(f'C_Pend{i}', it['R6_Pendente_Diner'], (-0.75, y, 1.8))
        instance(f'C_Guard{i}', it['R6_Porta_Guardanapo'], (-0.12, y - 0.15, 0.766), (0, 0, P / 2))
        instance(f'C_Cond{i}', it['R6_Saleiro_Pimenteiro'], (-0.25, y + 0.1, 0.766), (0, 0, 0.3))
        instance(f'C_Card{i}', it['R6_Porta_Cardapio'], (-0.08, y + 0.08, 0.766), (0, 0, -P / 2))
    instance('C_Vaso', it['R6_Vaso_Seco'], (-0.2, 4.6, 0.766))
    for i in range(4):
        instance(f'C_Poster{i}', it['R6_Quadro_Poster'], (-0.03, -1.2 + i * 2.4, 2.5))
    instance('C_Neon', it['R6_Letreiro_Neon'], (-0.06, 8.3, 2.35), (0, 0, P / 2))
    box('Porta_vidro', (0.04, 1.0, 2.1), (-0.02, 8.6, 1.05), plain('Porta escura', '#3a2e34', 0.3, coat=0.6), 0.004, parent=root)
    sky = image_mat('Céu entardecer', f'{TEX}/sunset.png', 1.0, emit_str=2.2)
    plane('Ceu', 140, 34, (26, 30, 8.5), sky, rot=(P / 2, 0, P / 2), parent=root)
    box('Asfalto', (26, 140, 0.02), (13.2, 30, -0.05), noisy('Asfalto', '#4a3c48', '#2e2630', 4, 0.35, bump=0.02), 0, parent=root)
    pm = plain('Poste escuro', '#2a2426', 0.5, 0.4)
    cyl('Placa_poste', 0.04, 3.2, (4.5, 5.5, 0), pm, 12, parent=root)
    box('Placa_seta1', (0.04, 0.9, 0.2), (4.48, 5.6, 2.9), plain('Placa verde', '#1e3a2e', 0.5), 0.004, parent=root)
    box('Placa_seta2', (0.04, 0.8, 0.18), (4.48, 5.4, 2.6), plain('Placa verde', '#1e3a2e', 0.5), 0.004, parent=root)
    cyl('Poste_luz', 0.06, 7.5, (10, 9.5, 0), pm, 12, parent=root)
    sphere('Poste_lampada', 0.15, (10, 9.2, 7.4), emit('Luz rua', '#ffd8a0', 30), parent=root)
    for k, (x, y, c) in enumerate(((9, 3.0, '#b8b2b8'), (12, 8.6, '#d8d4d4'))):
        rbox(f'Carro{k}', (1.8, 4.2, 0.9), 0.3, (x, y, 0.55), plain(f'Carro {k}', c, 0.3, 0.4, coat=0.5), 3, parent=root)
        rbox(f'Carro{k}_cab', (1.6, 2.2, 0.6), 0.25, (x, y - 0.2, 1.2), glass('Vidro carro', '#404850'), 3, parent=root)
    world('#6a4a6a', 0.35)
    light('Sol_poente', 'SUN', (10, 6, 2), 1.2, '#ff9a8a', 2.5, (0, 3, 0.5), cena)
    light('Ambiente_interno', 'AREA', (-2.2, 3, 2.9), 420, '#ffcf9a', 3, (-2.2, 3, 0), cena, size_y=10)
    light('Spot_teto', 'POINT', (-2.8, -0.5, 2.85), 60, '#ffd6a8', 0.1, None, cena)
    cyl('Spot_teto_aro', 0.1, 0.02, (-2.8, -0.5, 2.98), emit('Spot', '#fff0dc', 20), 24, parent=root)
    cam = camera('Cam_Ref6', (-1.3, -1.6, 1.62), (1.4, 3.6, 1.3), 20, cena)
    return cam, (500, 839)
