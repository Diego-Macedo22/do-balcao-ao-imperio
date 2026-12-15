from common import *
import lib

TITLE = 'Ref4 Bar verde canelado'
PHOTO = '4473e785-ref4_bar_verde.jpg'
EXPOSURE = -0.5


def mats():
    return dict(
        verde=plain('Verde esmeralda', '#13684a', 0.35, coat=0.35),
        marmore=marble('Mármore branco', '#efedea', '#a8a6a2', 0.16),
        latao=brass(),
        escura=wood('Nogueira', '#4a3224', '#26180f', 'X', 10.0, 0.45),
        cimento=noisy('Cimento queimado', '#c4c2bd', '#8e8b85', 2.5, 0.7, bump=0.05),
        grade=plain('Verde grade', '#2a3b33', 0.55, 0.3),
    )


def flutes(name, pts, r, h, z0, mat, parent=None, segs=10):
    bm = bmesh.new()
    for (x, y, a) in pts:
        g = bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=r, radius2=r, depth=h)['verts']
        M = Matrix.Translation((x, y, z0 + h / 2)) @ Matrix.Rotation(a, 4, 'Z')
        bmesh.ops.transform(bm, matrix=M, verts=g)
    o = lib._new(name, lib._from_bm(bm, name), (0, 0, 0), (0, 0, 0), parent, mat)
    smooth(o, 50)
    return o


def footprint(L, R, D, step):
    pts = []
    x0 = -L / 2 + R
    x = L / 2
    while x > x0:
        pts.append((x, 0.0, 0.0))
        x -= step
    na = int((P / 2) * R / step)
    for i in range(na + 1):
        a = -P / 2 - (P / 2) * i / na
        pts.append((x0 + R * math.cos(a), R + R * math.sin(a), a + P / 2))
    y = R + step
    while y < D:
        pts.append((-L / 2, y, -P / 2))
        y += step
    return pts


def balcao(col):
    m = mats()
    begin_item('R4_Balcao_Verde', col, 'Balcão canelado verde com mármore')
    n = 'R4_Balcao'
    L, R, D, H = 3.4, 0.35, 2.0, 1.08
    pts = footprint(L, R, D, 0.052)
    out = [(x + 0.0, y, a) for (x, y, a) in pts]
    shifted = []
    for (x, y, a) in pts:
        nx, ny = math.sin(a), -math.cos(a)
        shifted.append((x + nx * 0.0, y + ny * 0.0, a))
    flutes(n + '_canelado', shifted, 0.026, H - 0.12, 0.1, m['verde'])
    poly = [(L / 2, 0.02)]
    for i in range(13):
        a = -P / 2 - (P / 2) * i / 12
        poly.append((-L / 2 + R + (R - 0.02) * math.cos(a), R + (R - 0.02) * math.sin(a)))
    poly += [(-L / 2 + 0.02, D), (L / 2, D)]
    extrude_profile(n + '_miolo', poly, H - 0.1, (0, 0, 0.1), plain('Miolo', '#0c3a29', 0.6), bev=0)
    rp = [(L / 2 + 0.03, -0.05)]
    for i in range(17):
        a = -P / 2 - (P / 2) * i / 16
        rp.append((-L / 2 + R + (R + 0.05) * math.cos(a), R + (R + 0.05) * math.sin(a)))
    rp += [(-L / 2 - 0.05, D + 0.03), (L / 2 + 0.03, D + 0.03)]
    extrude_profile(n + '_tampo', rp, 0.045, (0, 0, H - 0.02), m['marmore'], bev=0.006)
    rk = [(L / 2 - 0.02, 0.06)]
    for i in range(13):
        a = -P / 2 - (P / 2) * i / 12
        rk.append((-L / 2 + R + (R - 0.06) * math.cos(a), R + (R - 0.06) * math.sin(a)))
    rk += [(-L / 2 + 0.06, D - 0.02), (L / 2 - 0.02, D - 0.02)]
    extrude_profile(n + '_rodape', rk, 0.1, (0, 0, 0), plain('Rodapé escuro', '#141414', 0.6), bev=0)
    ledpts = []
    for i in range(13):
        a = -P / 2 - (P / 2) * i / 12
        ledpts.append((-L / 2 + R + (R - 0.05) * math.cos(a), R + (R - 0.05) * math.sin(a), 0.05))
    ledpts = [(L / 2 - 0.03, 0.05, 0.05)] + ledpts + [(-L / 2 + 0.05, D - 0.05, 0.05)]
    tube(n + '_led', ledpts, 0.012, mat=emit('LED âmbar', '#ffb661', 120), bez=False, res=1)
    g = group(n + '_emblema', (0.55, -0.035, 0.56))
    lathe(n + '_emblema_aro', [(0.1, -0.01), (0.115, -0.01), (0.115, 0.01), (0.1, 0.01)], mat=m['latao'], segs=40, rot=(P / 2, 0, 0), scale=(0.7, 1.4, 1), parent=g)
    for i in range(3):
        box(n + f'_emblema_barra{i}', (0.012, 0.012, 0.18), (-0.03 + i * 0.03, 0, 0), m['latao'], 0.003, parent=g)
    box(n + '_bancada_trabalho', (L - 0.5, 0.55, 0.06), (0.1, D - 0.35, 0.92), m['marmore'], 0.004)


def pendente(col):
    m = mats()
    begin_item('R4_Pendente_Tubo', col, 'Pendente tubo de vidro com latão')
    n = 'R4_Pendente'
    cyl(n + '_tubo', 0.042, 0.34, (0, 0, 0.03), emit('Vidro leitoso aceso', '#fff3dd', 9), 32, bev=0.01)
    cyl(n + '_capa_base', 0.046, 0.03, (0, 0, 0.0), m['latao'], 32, bev=0.006)
    lathe(n + '_capa_topo', [(0, 0.37), (0.046, 0.37), (0.046, 0.4), (0.02, 0.43), (0, 0.43)], mat=m['latao'], segs=32)
    cyl(n + '_haste', 0.006, 0.9, (0, 0, 0.43), m['latao'], 12, bev=0)
    cyl(n + '_canopla', 0.05, 0.02, (0, 0, 1.33), m['latao'], 24)


def adega(col):
    m = mats()
    begin_item('R4_Adega_Parede', col, 'Adega de parede com garrafas')
    n = 'R4_Adega'
    W, H, D = 1.1, 1.9, 0.26
    box(n + '_fundo', (W, 0.02, H), (0, D / 2, H / 2), plain('Fundo espelhado', '#3a2a22', 0.3, 0.6), 0.003)
    for s in (-1, 1):
        box(n + f'_lateral{s}', (0.03, D, H), (s * (W / 2 - 0.015), 0, H / 2), m['escura'], 0.004)
    rnd = random.Random(4)
    glass_cols = ['#2a1a12', '#1f3a22', '#3a1220', '#2d2416', '#5a2a18']
    labels = ['#efe6d2', '#d9c7a0', '#f4f0e8', '#c9a56a']
    for j in range(6):
        z = 0.08 + j * 0.31
        box(n + f'_prateleira{j}', (W - 0.04, D, 0.025), (0, 0, z), m['escura'], 0.004)
        tube(n + f'_barra{j}', [(-W / 2 + 0.03, -D / 2 + 0.01, z + 0.06), (W / 2 - 0.03, -D / 2 + 0.01, z + 0.06)], 0.005, mat=m['latao'], bez=False, res=1)
        for i in range(9):
            x = -W / 2 + 0.08 + i * (W - 0.16) / 8
            bottle(n + f'_garrafa{j}_{i}', (x + rnd.uniform(-0.01, 0.01), rnd.uniform(-0.03, 0.03), z + 0.0125), 0.033, rnd.uniform(0.27, 0.3),
                   plain(f'Vidro {glass_cols[(i + j) % 5]}', glass_cols[(i * 3 + j) % 5], 0.12, coat=0.6), plain(f'Rótulo {labels[(i + j) % 4]}', labels[(i + 2 * j) % 4], 0.6), plain('Cápsula', '#6a1a1a', 0.4, 0.4))
    box(n + '_luz', (W - 0.08, 0.02, 0.01), (0, -0.05, H - 0.04), emit('LED quente', '#ffd49a', 12), 0)


def trelica(col):
    m = mats()
    begin_item('R4_Trelica_Hera', col, 'Treliça com hera e lâmpadas')
    n = 'R4_Trelica'
    W, H = 1.3, 1.7
    specs = []
    for i in range(8):
        specs.append(((-W / 2 + i * W / 7, 0, H / 2), (0.022, 0.022, H + 0.25)))
    for j in range(9):
        specs.append(((0, 0, j * H / 8), (W + 0.25, 0.022, 0.022)))
    boards(n + '_grade', specs, [plain('Metal preto fosco', '#161616', 0.5, 0.5)], bev=0.003, jit=0.0)
    ivy_wall(n + '_hera', (0, -0.02, 0), W - 0.1, H, 420, seed=7, L=0.055, depth=0.07)
    rnd = random.Random(3)
    for k in range(22):
        x = -W / 2 + rnd.randint(0, 7) * W / 7
        z = rnd.randint(1, 7) * H / 8
        g = group(n + f'_ponto{k}', (x, -0.05, z))
        cyl(n + f'_soquete{k}', 0.012, 0.04, (0, 0.03, 0), m['latao'], 12, rot=(P / 2, 0, 0), parent=g)
        bulb(n + f'_lampada{k}', (0, -0.015, 0), 0.034, parent=g)


def maquina(col):
    begin_item('R4_Maquina_Espresso_Preta', col, 'Máquina de espresso preta')
    espresso('R4_Maquina', (0, 0, 0), plain('Preto piano', '#111111', 0.2, coat=0.6), plain('Preto fosco', '#1a1a1a', 0.6), steel(), groups=2, w=0.8)


def moedor(col):
    begin_item('R4_Moedor', col, 'Moedor de café')
    n = 'R4_Moedor'
    bk = plain('Preto piano', '#111111', 0.2, coat=0.6)
    rbox(n + '_base', (0.2, 0.26, 0.05), 0.02, (0, 0, 0.025), bk, 3)
    rbox(n + '_corpo', (0.17, 0.2, 0.32), 0.03, (0, 0.03, 0.21), bk, 3)
    box(n + '_bica', (0.04, 0.06, 0.03), (0, -0.09, 0.2), steel(), 0.006)
    cyl(n + '_colar', 0.06, 0.03, (0, 0.03, 0.37), steel(), 32)
    lathe(n + '_funil', [(0.0, 0.4), (0.05, 0.4), (0.1, 0.6), (0.098, 0.6), (0.047, 0.403), (0.0, 0.403)], mat=glass('Vidro fumê', '#d8c8b0', 0.05), segs=32, sharp=None, loc=(0, 0.03, 0))
    lathe(n + '_graos', [(0, 0.403), (0.046, 0.403), (0.085, 0.53), (0, 0.55)], mat=noisy('Grãos', '#4a2a18', '#2a160c', 80, 0.6, bump=0.5), segs=32, loc=(0, 0.03, 0))
    cyl(n + '_tampa', 0.103, 0.02, (0, 0.03, 0.6), bk, 32)


def vaso_suspenso(col):
    begin_item('R4_Vaso_Suspenso', col, 'Vaso suspenso com planta pendente')
    n = 'R4_Vaso_Suspenso'
    lathe(n + '_cesto', [(0, 0), (0.08, 0.0), (0.13, 0.06), (0.14, 0.13), (0.13, 0.13), (0.12, 0.07), (0, 0.02)], mat=plain('Vaso terracota escuro', '#3a2e26', 0.7), segs=28)
    for i in range(3):
        a = i * math.tau / 3
        tube(n + f'_corda{i}', [(0.135 * math.cos(a), 0.135 * math.sin(a), 0.13), (0, 0, 0.75)], 0.003, mat=plain('Corda', '#8a7a5a', 0.8), bez=False, res=1)
    plant_tuft(n + '_topo', (0, 0, 0.1), 50, 0.07, 0.04, 0.22, 0.25, seed=31, droop=0.2)
    trailing(n + '_pendente', (0, 0, 0.12), 14, 0.9, seed=32, L=0.055, spread=0.13)


def cadeira(col):
    begin_item('R4_Cadeira_Rattan', col, 'Cadeira de rattan com madeira')
    n = 'R4_Cadeira'
    wd = wood('Faia clara', '#c19a6b', '#8a6440', 'Z', 8, 0.5)
    rt = rattan('Rattan', '#d4b07a', '#8a6538')
    sh = 0.46
    for sx in (-1, 1):
        tube(n + f'_perna_f{sx}', [(sx * 0.21, -0.2, 0), (sx * 0.2, -0.19, sh)], 0.017, mat=wd, bez=False, res=1)
        tube(n + f'_perna_t{sx}', [(sx * 0.2, 0.22, 0), (sx * 0.19, 0.2, sh), (sx * 0.18, 0.24, 0.82)], 0.017, mat=wd, res=8)
    rbox(n + '_assento', (0.42, 0.42, 0.04), 0.012, (0, 0.0, sh), rt, 2)
    tube(n + '_aro_assento', [(-0.21, -0.21, sh + 0.02), (0.21, -0.21, sh + 0.02), (0.21, 0.21, sh + 0.02), (-0.21, 0.21, sh + 0.02)], 0.014, mat=wd, closed=True, bez=False, res=1)
    bm = bmesh.new()
    rows = []
    for z in (0.58, 0.68, 0.78):
        rows.append([bm.verts.new((0.19 * math.sin(t), 0.2 + 0.08 * math.cos(t) - 0.08, z)) for t in [-1.2 + 2.4 * i / 12 for i in range(13)]])
    for r in range(2):
        for i in range(12):
            bm.faces.new((rows[r][i], rows[r][i + 1], rows[r + 1][i + 1], rows[r + 1][i]))
    o = lib._new(n + '_encosto', lib._from_bm(bm, n + '_encosto'), (0, 0, 0), (0, 0, 0), None, rt)
    solidify(o, 0.012)
    smooth(o, None)
    tube(n + '_aro_encosto', [(0.19 * math.sin(t), 0.2 + 0.08 * math.cos(t) - 0.08, 0.8) for t in [-1.25 + 2.5 * i / 10 for i in range(11)]], 0.016, mat=wd, res=4)
    for sx in (-1, 1):
        tube(n + f'_travessa{sx}', [(sx * 0.205, -0.2, 0.18), (sx * 0.2, 0.21, 0.18)], 0.01, mat=wd, bez=False, res=1)


def forro(col):
    m = mats()
    begin_item('R4_Forro_Grade', col, 'Módulo de forro em grelha verde')
    n = 'R4_Forro'
    S = 2.4
    specs = []
    k = 8
    for i in range(k + 1):
        t = -S / 2 + i * S / k
        specs.append(((t, 0, 0), (0.04, S, 0.12)))
        specs.append(((0, t, 0), (S, 0.04, 0.12)))
    boards(n + '_grelha', specs, [m['grade']], bev=0.004, jit=0.0)
    box(n + '_fundo', (S, S, 0.02), (0, 0, 0.07), plain('Fundo forro', '#c9c6be', 0.7), 0)
    for sgn in (-1, 1):
        box(n + f'_viga{sgn}', (S, 0.2, 0.3), (0, sgn * S / 2, -0.05), m['grade'], 0.006)


def build(col):
    for f in (balcao, pendente, adega, trelica, maquina, moedor, vaso_suspenso, cadeira, forro):
        f(col)


def scene(col, it, cena):
    m = mats()
    root = group('Ambiente_R4', parent=None)
    floor = [((x * 1.4 + (0.7 if r % 2 else 0), r * 0.18 - 3, -0.01), (1.38, 0.175, 0.02)) for r in range(42) for x in range(-5, 6)]
    boards('Piso_madeira_cinza', floor, [vcol_wood('Piso cinza', '#6a655d', '#3a3631', 'X', 10, 0.55)], bev=0.003, jit=0.25, parent=root, seed=3)
    box('Parede_fundo', (9, 0.2, 4), (0, 2.6, 2), m['cimento'], 0, parent=root)
    box('Parede_esq', (0.2, 8, 4), (-3.6, 0.5, 2), m['cimento'], 0, parent=root)
    box('Parede_dir', (0.2, 8, 4), (3.6, 0.5, 2), m['cimento'], 0, parent=root)
    box('Pilar', (0.5, 0.5, 4), (-0.6, 2.3, 2), m['cimento'], 0.01, parent=root)
    for i in range(-1, 2):
        for j in range(-1, 2):
            instance(f'C_Forro{i}{j}', it['R4_Forro_Grade'], (i * 2.4, 0.6 + j * 2.4, 3.6))
    instance('C_Balcao', it['R4_Balcao_Verde'], (0.35, 0.0, 0), (0, 0, 0))
    instance('C_Maquina', it['R4_Maquina_Espresso_Preta'], (0.2, 0.95, 1.08), (0, 0, P), 0.9)
    instance('C_Maquina2', it['R4_Maquina_Espresso_Preta'], (-0.8, 0.95, 1.08), (0, 0, P), 0.9)
    instance('C_Moedor', it['R4_Moedor'], (1.1, 0.95, 1.08), (0, 0, P))
    instance('C_Adega', it['R4_Adega_Parede'], (0.75, 2.35, 1.0))
    instance('C_Trelica_esq', it['R4_Trelica_Hera'], (-3.45, 1.0, 1.1), (0, 0, -P / 2), 1.2)
    instance('C_Trelica_dir', it['R4_Trelica_Hera'], (2.6, 2.45, 1.4), (0, 0, 0), 0.9)
    for i, (x, y) in enumerate(((-2.0, -1.2), (-0.9, -0.3), (0.0, -0.9), (0.9, 0.2), (1.8, -0.6), (-1.6, 0.6), (2.5, 0.8))):
        instance(f'C_Pendente{i}', it['R4_Pendente_Tubo'], (x, y, 2.1 + 0.15 * (i % 3)))
    instance('C_Vaso1', it['R4_Vaso_Suspenso'], (-2.7, -0.6, 2.85))
    instance('C_Vaso2', it['R4_Vaso_Suspenso'], (-1.6, 0.6, 2.95))
    instance('C_Cadeira1', it['R4_Cadeira_Rattan'], (-2.6, -1.2, 0), (0, 0, 2.2))
    instance('C_Cadeira2', it['R4_Cadeira_Rattan'], (1.2, -1.6, 0), (0, 0, -2.4))
    gold = brass()
    text('Letreiro_cafe', 'CAFÉ', 0.16, 0.02, (-0.8, 2.48, 1.85), mat=gold, fnt='serif', parent=root)
    world('#3a3a36', 0.5)
    light('Area_teto', 'AREA', (0, 0, 3.4), 900, '#ffe8cc', 5, (0, 0, 0), cena, size_y=4)
    light('Area_frente', 'AREA', (0.5, -5, 2.2), 900, '#fff0dd', 4, (0, 1, 1), cena)
    light('Area_parede', 'AREA', (0, 1.0, 3.3), 300, '#ffe0b8', 4, (0, 2.6, 1.5), cena)
    cam = camera('Cam_Ref4', (-2.15, -2.25, 1.45), (0.4, 1.5, 1.85), 19, cena)
    return cam, (500, 622)
