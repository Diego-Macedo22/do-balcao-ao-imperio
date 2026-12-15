from common import *
import lib

TITLE = 'Ref7 Fachada de café com primavera'
PHOTO = 'f363c2a4-ref7_fachada_cafe.jpg'
EXPOSURE = 0.0

BW, BD, BH = 7.0, 7.0, 7.3
GF = 3.75
T = 0.25
VW, VH = 4.6, 2.65


def mats():
    return dict(
        reboco=noisy('Reboco branco', '#f1eee8', '#dcd8d0', 4, 0.85, bump=0.03),
        madeira=wood('Madeira teca', '#c07a3e', '#8a4f22', 'Z', 10, 0.45, coat=0.15),
        madeira_x=wood('Madeira teca horizontal', '#c07a3e', '#8a4f22', 'X', 10, 0.45, coat=0.15),
        vidro=glass('Vidro vitrine', '#e8f0f2', 0.02, 1.2),
        preto=black_metal(),
        interior=plain('Interior quente', '#6a4a32', 0.7),
    )


def wall(name, axis, c, u0, u1, z0, z1, holes, mat, parent=None):
    us = sorted(set([u0, u1] + [h[0] for h in holes] + [h[1] for h in holes]))
    k = 0
    for a, b in zip(us, us[1:]):
        mid = (a + b) / 2
        cut = sorted([(h[2], h[3]) for h in holes if h[0] <= mid <= h[1]])
        z = z0
        spans = []
        for (h0, h1) in cut:
            if h0 > z:
                spans.append((z, h0))
            z = max(z, h1)
        if z < z1:
            spans.append((z, z1))
        for (s0, s1) in spans:
            size = (b - a, T, s1 - s0) if axis == 'X' else (T, b - a, s1 - s0)
            loc = (mid, c, (s0 + s1) / 2) if axis == 'X' else (c, mid, (s0 + s1) / 2)
            box(f'{name}_{k}', size, loc, mat, 0.004, parent=parent)
            k += 1


def window_frame(n, W, H, cols, m, loc, rot, transom=0.0):
    g = group(n, loc, rot)
    f = 0.08
    box(n + '_topo', (W, 0.14, f), (0, 0, H - f / 2), m['madeira_x'], 0.006, parent=g)
    box(n + '_base', (W, 0.16, 0.1), (0, -0.01, 0.05), m['madeira_x'], 0.006, parent=g)
    for i in range(cols + 1):
        x = -W / 2 + f / 2 + i * (W - f) / cols
        box(n + f'_mont{i}', (f, 0.14, H), (x, 0, H / 2), m['madeira'], 0.006, parent=g)
    if transom:
        box(n + '_trav', (W, 0.12, 0.07), (0, 0, H - transom), m['madeira_x'], 0.005, parent=g)
    plane(n + '_vidro', W - 0.04, H - 0.04, (0, 0.02, H / 2), m['vidro'], parent=g)
    return g


def fachada(col):
    m = mats()
    begin_item('R7_Fachada_Esquina', col, 'Prédio de esquina branco (fachada)')
    n = 'R7_Fach'
    front_holes = [(-5.4, -0.8, 0.35, 0.35 + VH), (-4.6, -2.0, 4.4, 5.95)]
    side_holes = [(0.8, 5.4, 0.35, 0.35 + VH), (1.0, 2.8, 4.4, 5.95), (3.6, 5.4, 4.4, 5.95)]
    wall(n + '_frente', 'X', T / 2, -BW, 0, 0, BH, front_holes, m['reboco'])
    wall(n + '_lado', 'Y', -T / 2, T, BD, 0, BH, side_holes, m['reboco'])
    box(n + '_laje_frente', (BW + 0.12, 0.3, 0.16), (-BW / 2 + 0.06, -0.05, GF), m['reboco'], 0.02)
    box(n + '_laje_lado', (0.3, BD, 0.16), (0.05, BD / 2, GF), m['reboco'], 0.02)
    box(n + '_platibanda_f', (BW + 0.1, 0.32, 0.12), (-BW / 2 + 0.05, 0.1, BH + 0.06), m['reboco'], 0.02)
    box(n + '_platibanda_l', (0.32, BD + 0.1, 0.12), (-0.1, BD / 2, BH + 0.06), m['reboco'], 0.02)
    box(n + '_miolo', (BW - 0.6, BD - 0.6, 0.2), (-BW / 2, BD / 2, GF + 0.2), plain('Forro', '#e9e4dc', 0.8), 0.0)
    box(n + '_teto', (BW - 0.5, BD - 0.5, 0.2), (-BW / 2, BD / 2, BH - 0.1), m['reboco'], 0.0)
    for k, (u0, u1) in enumerate(((-4.6, -2.0),)):
        window_frame(n + f'_janela_f{k}', u1 - u0, 1.55, 3, m, ((u0 + u1) / 2, 0.12, 4.4), (0, 0, 0))
    for k, (u0, u1) in enumerate(((1.0, 2.8), (3.6, 5.4))):
        window_frame(n + f'_janela_l{k}', u1 - u0, 1.55, 3, m, (-0.12, (u0 + u1) / 2, 4.4), (0, 0, P / 2))
    box(n + '_quarto', (BW - 0.6, BD - 0.6, 3.2), (-BW / 2, BD / 2, GF + 0.3 + 1.6), plain('Quarto escuro', '#3a302a', 0.8), 0.0)
    box(n + '_piso_int', (BW - 0.4, BD - 0.4, 0.05), (-BW / 2, BD / 2, 0.3), wood('Piso interno', '#8a5a36', '#6a4026', 'X', 8, 0.5), 0.0)
    box(n + '_parede_int', (BW - 0.6, 0.1, 3.0), (-BW / 2, BD - 0.5, 1.8), m['interior'], 0.0)
    box(n + '_parede_int2', (0.1, BD - 0.6, 3.0), (-BW + 0.5, BD / 2, 1.8), m['interior'], 0.0)
    for i in range(6):
        box(n + f'_prat{i}', (0.08, 1.4, 0.03), (-BW + 0.6, 2.0 + (i % 2) * 2.2, 1.3 + (i // 2) * 0.45), m['madeira_x'], 0.004)
    box(n + '_balcao_int', (2.4, 0.6, 1.0), (-3.6, 5.6, 0.8), m['madeira'], 0.01)
    box(n + '_soleira', (BW, 0.4, 0.3), (-BW / 2, -0.05, 0.15), plain('Soleira cinza', '#bdb8b0', 0.7), 0.01)
    box(n + '_soleira_l', (0.4, BD, 0.3), (0.05, BD / 2, 0.15), plain('Soleira cinza', '#bdb8b0', 0.7), 0.01)


def vitrine(col):
    m = mats()
    begin_item('R7_Vitrine_Madeira', col, 'Vitrine com caixilho de madeira')
    n = 'R7_Vitr'
    g = window_frame(n + '_quadro', VW, VH, 4, m, (0, 0, 0), (0, 0, 0), transom=0.6)
    for i in range(4):
        x = -VW / 2 + 0.04 + (i + 0.5) * (VW - 0.08) / 4
        box(n + f'_bandeira{i}', ((VW - 0.08) / 4 - 0.1, 0.03, 0.04), (x, -0.06, VH - 0.32), m['madeira_x'], 0.003)
    box(n + '_peitoril', (VW + 0.1, 0.3, 0.05), (0, -0.12, 0.02), m['madeira_x'], 0.006)


def bougainvillea(col):
    begin_item('R7_Bougainvillea', col, 'Primavera (bougainvillea) florida')
    n = 'R7_Boug'
    rnd = random.Random(11)
    flores, folhas = [], []
    W, Hh, D = 3.8, 1.2, 1.0
    for i in range(2600):
        while True:
            x, y, z = rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1)
            if x * x + y * y + z * z < 1:
                break
        lump = 0.75 + 0.25 * math.sin(x * 7 + 1.3) * math.cos(y * 5)
        p = (x * W / 2 * lump, y * D / 2, z * Hh / 2 * lump + Hh / 2)
        a = rnd.uniform(0, math.tau)
        d = (math.cos(a), math.sin(a) - 0.4, rnd.uniform(-0.5, 0.8))
        if rnd.random() < 0.72:
            flores.append((p, d, (0, -1, 0.3), rnd.uniform(0.7, 1.3)))
        else:
            folhas.append((p, d, (0, -1, 0.5), rnd.uniform(0.8, 1.2)))
    for s in range(14):
        x0 = rnd.uniform(-W / 2, W / 2)
        ln = rnd.uniform(0.4, 1.1)
        for k in range(int(ln / 0.05)):
            p = (x0 + rnd.uniform(-0.05, 0.05), -D / 2 + rnd.uniform(-0.05, 0.1), -k * 0.05 + 0.1)
            a = rnd.uniform(0, math.tau)
            d = (math.cos(a), math.sin(a) - 0.5, rnd.uniform(-0.6, 0.4))
            (flores if rnd.random() < 0.65 else folhas).append((p, d, (0, -1, 0.3), rnd.uniform(0.6, 1.1)))
    scatter(n + '_flores', flores, L=0.055, W=0.032, fold=0.35, mat=leafmat('Bráctea magenta', '#f24bab', '#c4288a', 0.5, 0.35), seed=2, petals=3, color_jit=0.2)
    scatter(n + '_folhas', folhas, L=0.07, W=0.035, fold=0.2, mat=leafmat('Folha primavera', '#4f8a34', '#2a5420'), seed=4)
    for b in range(4):
        pts = [(rnd.uniform(-W / 3, W / 3), rnd.uniform(0.0, 0.2), rnd.uniform(0.3, Hh * 0.7)) for _ in range(3)]
        tube(n + f'_galho{b}', pts, 0.012, mat=plain('Galho', '#6a4a30', 0.8), res=4)


def placa(col):
    m = mats()
    begin_item('R7_Placa_Bandeira', col, 'Placa bandeira com braço de ferro')
    n = 'R7_Placa'
    box(n + '_base_parede', (0.04, 0.12, 0.25), (0, 0, 0), m['preto'], 0.004)
    box(n + '_braco', (0.025, 0.7, 0.025), (0, -0.35, 0.1), m['preto'], 0.003)
    tube(n + '_mao', [(0, 0, -0.1), (0, -0.25, 0.08)], 0.008, mat=m['preto'], bez=False, res=1)
    for y in (-0.15, -0.55):
        cyl(n + f'_gancho{y}', 0.006, 0.08, (0, y, 0.02), m['preto'], 8)
    box(n + '_quadro', (0.04, 0.5, 0.65), (0, -0.35, -0.33), plain('Placa preta', '#1e1b19', 0.5), 0.008)
    tx = image_mat('Placa café', f'{TEX}/blade_sign.png', 0.6)
    plane(n + '_arte1', 0.46, 0.6, (0.021, -0.35, -0.33), tx, rot=(P / 2, 0, P / 2))
    plane(n + '_arte2', 0.46, 0.6, (-0.021, -0.35, -0.33), tx, rot=(P / 2, 0, -P / 2))


def letreiro(col):
    begin_item('R7_Letreiro_Coffee', col, 'Letreiro COFFEE em letras caixa')
    text('R7_Letras', 'COFFEE', 0.34, 0.05, (0, -0.03, 0), mat=plain('Letra marrom', '#6e3c1c', 0.45, 0.3), fnt='serif', spacing=1.05)


def banqueta(col):
    m = mats()
    begin_item('R7_Banqueta_Madeira', col, 'Banqueta de madeira')
    n = 'R7_Banq'
    S, H = 0.36, 0.46
    box(n + '_assento', (S, S, 0.04), (0, 0, H - 0.02), m['madeira_x'], 0.008)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(n + f'_perna{sx}{sy}', (0.04, 0.04, H - 0.04), (sx * (S / 2 - 0.04), sy * (S / 2 - 0.04), (H - 0.04) / 2), m['madeira'], 0.005, rot=(sy * 0.03, -sx * 0.03, 0))
    for k, z in enumerate((0.14, 0.32)):
        box(n + f'_trav_x{k}', (S - 0.08, 0.025, 0.035), (0, -(S / 2 - 0.04) * (1 if k else -1), z), m['madeira_x'], 0.003)
        box(n + f'_trav_y{k}', (0.025, S - 0.08, 0.035), ((S / 2 - 0.04) * (1 if k else -1), 0, z), m['madeira'], 0.003)


def mesa_bar(col):
    m = mats()
    begin_item('R7_Mesa_Bar_Madeira', col, 'Mesa de madeira para calçada')
    n = 'R7_Mesa'
    W, D, H = 1.1, 0.45, 0.72
    box(n + '_tampo', (W, D, 0.045), (0, 0, H - 0.022), m['madeira_x'], 0.008)
    for sx in (-1, 1):
        box(n + f'_lateral{sx}', (0.05, D - 0.06, H - 0.045), (sx * (W / 2 - 0.06), 0, (H - 0.045) / 2), m['madeira'], 0.006)
    box(n + '_trav', (W - 0.16, 0.04, 0.08), (0, 0, 0.2), m['madeira_x'], 0.004)


def vaso(col):
    begin_item('R7_Vaso_Branco', col, 'Vaso branco com arbusto')
    n = 'R7_Vaso'
    lathe(n + '_vaso', [(0, 0), (0.2, 0), (0.24, 0.42), (0.26, 0.44), (0.26, 0.46), (0.22, 0.46), (0.2, 0.43), (0, 0.43)], (0, 0, 0), plain('Vaso cimento branco', '#ecebe6', 0.7), 36, closed=True)
    cyl(n + '_terra', 0.21, 0.02, (0, 0, 0.42), plain('Terra', '#3a2a1e', 0.95), 24)
    tube(n + '_tronco', [(0, 0, 0.42), (0.02, 0.01, 0.7), (-0.01, 0.0, 0.95)], 0.018, mat=plain('Tronco', '#5a4630', 0.8), res=4)
    rnd = random.Random(8)
    pl = []
    for i in range(520):
        while True:
            x, y, z = rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1)
            if x * x + y * y + z * z < 1:
                break
        p = (x * 0.32, y * 0.32, 1.05 + z * 0.28)
        d = (x + rnd.uniform(-0.5, 0.5), y + rnd.uniform(-0.5, 0.5), z + 0.3)
        pl.append((p, d, (0, 0, 1), rnd.uniform(0.8, 1.2)))
    scatter(n + '_copa', pl, L=0.07, W=0.03, fold=0.2, mat=leafmat('Oliveira', '#7a9a58', '#4a6a34'), seed=6)


def balizador(col):
    begin_item('R7_Balizador', col, 'Balizador de calçada')
    n = 'R7_Bal'
    lathe(n + '_poste', [(0, 0), (0.055, 0), (0.055, 0.72), (0.045, 0.78), (0.02, 0.8), (0, 0.8)], (0, 0, 0), plain('Ferro preto', '#1c1c1c', 0.4, 0.6), 24, closed=True)
    torus(n + '_anel', 0.056, 0.008, (0, 0, 0.65), plain('Ferro preto', '#1c1c1c', 0.4, 0.6), 24, 6)


def build(col):
    for f in (fachada, vitrine, bougainvillea, placa, letreiro, banqueta, mesa_bar, vaso, balizador):
        f(col)


def scene(col, it, cena):
    root = group('Ambiente_R7', parent=None)
    instance('C_Fachada', it['R7_Fachada_Esquina'], (0, 0, 0))
    instance('C_Vitrine_f', it['R7_Vitrine_Madeira'], (-3.1, 0.12, 0.35))
    instance('C_Vitrine_l', it['R7_Vitrine_Madeira'], (-0.12, 3.1, 0.35), (0, 0, P / 2))
    instance('C_Letreiro', it['R7_Letreiro_Coffee'], (-3.9, -0.02, 3.2))
    instance('C_Placa', it['R7_Placa_Bandeira'], (0.0, 0.35, 3.3), (0, 0, P / 2))
    boug = [
        ((-5.8, -0.25, 3.75), (0, 0, 0), 1.0), ((-3.4, -0.25, 3.8), (0, 0, 0), 1.0), ((-1.2, -0.25, 3.75), (0, 0, 0), 1.0),
        ((0.25, 1.4, 3.75), (0, 0, P / 2), 1.0), ((0.25, 3.6, 3.8), (0, 0, P / 2), 1.0), ((0.25, 5.8, 3.75), (0, 0, P / 2), 0.9),
        ((-2.8, -0.2, 5.0), (0, 0, 0), 0.85), ((-0.7, -0.25, 5.0), (0, 0, -0.3), 0.95), ((0.2, 1.2, 5.1), (0, 0, P / 2 + 0.3), 0.95),
        ((0.2, 3.9, 5.1), (0, 0, P / 2), 0.75), ((-0.5, -0.2, 6.3), (0, 0, -0.4), 0.8), ((0.2, 1.9, 6.4), (0, 0, P / 2), 0.75),
        ((-3.8, -0.2, 6.2), (0, 0, 0), 0.6), ((-6.7, -0.3, 1.7), (0, P / 2, 0), 0.85), ((0.3, 6.6, 1.6), (0, P / 2, P / 2), 0.8),
    ]
    for k, (p, r, s) in enumerate(boug):
        instance(f'C_Boug{k}', it['R7_Bougainvillea'], p, r, s)
    for k, x in enumerate((-5.0, -4.5, -2.3, -1.8)):
        instance(f'C_Banq_f{k}', it['R7_Banqueta_Madeira'], (x, -0.55, 0.12))
    instance('C_Mesa_f', it['R7_Mesa_Bar_Madeira'], (-3.3, -0.45, 0.12))
    for k, y in enumerate((1.2, 1.7, 3.2, 3.7, 5.0)):
        instance(f'C_Banq_l{k}', it['R7_Banqueta_Madeira'], (0.55, y, 0.12), (0, 0, 0.2 * k))
    instance('C_Mesa_l1', it['R7_Mesa_Bar_Madeira'], (0.48, 2.45, 0.12), (0, 0, P / 2))
    instance('C_Mesa_l2', it['R7_Mesa_Bar_Madeira'], (0.48, 4.4, 0.12), (0, 0, P / 2))
    for k, (x, y) in enumerate(((-2.0, 1.5), (-4.5, 2.2), (-1.5, 3.8), (-3.0, 4.5))):
        instance(f'C_Mesa_int{k}', it['R7_Mesa_Bar_Madeira'], (x, y, 0.32), (0, 0, P / 2 * (k % 2)))
        instance(f'C_Banq_int{k}', it['R7_Banqueta_Madeira'], (x + 0.4, y + 0.4, 0.32))
    instance('C_Vaso1', it['R7_Vaso_Branco'], (0.55, -0.55, 0.12))
    instance('C_Vaso2', it['R7_Vaso_Branco'], (0.7, 6.3, 0.12), (0, 0, 1), 1.1)
    instance('C_Vaso3', it['R7_Vaso_Branco'], (-6.5, -0.6, 0.12), (0, 0, 2), 0.9)
    for k in range(5):
        instance(f'C_Bal_f{k}', it['R7_Balizador'], (-6.5 + k * 1.6, -1.9, 0.12))
    for k in range(5):
        instance(f'C_Bal_l{k}', it['R7_Balizador'], (2.0, 0.0 + k * 1.6, 0.12))
    calc = noisy('Calçada', '#d9d4ca', '#c4bfb4', 3, 0.8, bump=0.03)
    box('Calcada_f', (14.4, 2.3, 0.12), (-4.8, -1.15, 0.06), calc, 0.01, parent=root)
    box('Calcada_l', (2.4, 12, 0.12), (1.2, 6.0, 0.06), calc, 0.01, parent=root)
    box('Asfalto', (40, 40, 0.02), (0, 0, -0.01), noisy('Asfalto claro', '#8f8b86', '#77736e', 5, 0.7, bump=0.02), 0, parent=root)
    box('Faixa', (16, 0.12, 0.005), (-2, -3.4, 0.005), plain('Faixa amarela', '#e0b23a', 0.6), 0, parent=root)
    box('Faixa2', (0.12, 16, 0.005), (3.6, 3, 0.005), plain('Faixa amarela', '#e0b23a', 0.6), 0, parent=root)
    box('Vizinho_dir', (6, 6, 6.4), (-3.0, 10.0, 3.2), noisy('Reboco creme', '#e8dfcf', '#d6ccba', 4, 0.85, bump=0.02), 0.01, parent=root)
    box('Vizinho_dir_toldo', (0.9, 3.0, 0.08), (0.4, 9.0, 2.6), plain('Toldo branco', '#f2efe8', 0.6), 0.01, rot=(0.25, 0, 0), parent=root)
    box('Vizinho_esq', (6, 6, 5.2), (-10.2, 3.0, 2.6), noisy('Reboco cinza', '#c9c5be', '#b5b0a8', 4, 0.85, bump=0.02), 0.01, parent=root)
    box('Vizinho_esq_porta', (2.0, 0.05, 2.4), (-9.0, -0.01, 1.2), plain('Porta de aço', '#8a8884', 0.5, 0.5), 0.01, parent=root)
    world('#3f86d6', 0.9)
    light('Sol', 'SUN', (6, -8, 10), 6.0, '#fff1dc', 1.0, (-2, 2, 2), cena)
    light('Interior', 'AREA', (-3.5, 3.5, 3.1), 600, '#ffc27a', 5, (-3.5, 3.5, 0), cena, size_y=5)
    cam = camera('Cam_Ref7', (9.6, -8.8, 1.6), (-1.7, 1.9, 3.5), 47, cena)
    return cam, (500, 500)
