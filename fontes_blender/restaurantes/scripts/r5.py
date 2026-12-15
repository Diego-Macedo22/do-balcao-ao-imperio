from common import *
import lib

TITLE = 'Ref5 Café de madeira com anéis de luz'
PHOTO = '3886ab13-ref5_cafe_madeira_aneis.jpg'
EXPOSURE = -0.6


def mats():
    return dict(
        carvalho=wood('Carvalho claro', '#c49a6c', '#a67e56', 'X', 22.0, 0.45, coat=0.15),
        carvalho_z=wood('Carvalho claro vertical', '#c49a6c', '#a67e56', 'Z', 22.0, 0.45, coat=0.15),
        couro=leather('Couro caramelo', '#a35a22', '#7a3e16', 0.4),
        cinza=plain('Grafite', '#3a3633', 0.5, 0.4),
    )


def anel(col):
    m = mats()
    begin_item('R5_Luminaria_Anel', col, 'Luminária pendente em anel')
    n = 'R5_Anel'
    R = 0.75
    lathe(n + '_carcaca', [(R - 0.035, 0.0), (R + 0.035, 0.0), (R + 0.035, 0.06), (R - 0.035, 0.06)], mat=m['cinza'], segs=96, closed=True, sharp=40)
    lathe(n + '_luz', [(R - 0.037, 0.008), (R - 0.037, 0.05), (R - 0.03, 0.05), (R - 0.03, 0.008)], mat=emit('LED branco quente', '#fff3e2', 18), segs=96, closed=True, sharp=None)
    lathe(n + '_luz_baixo', [(R - 0.025, -0.001), (R + 0.025, -0.001), (R + 0.025, 0.004), (R - 0.025, 0.004)], mat=emit('LED branco quente', '#fff3e2', 18), segs=96, closed=True, sharp=None)
    for i in range(3):
        a = i * math.tau / 3 + 0.3
        tube(n + f'_cabo{i}', [(R * math.cos(a), R * math.sin(a), 0.06), (R * 0.95 * math.cos(a), R * 0.95 * math.sin(a), 2.0)], 0.002, mat=steel(), bez=False, res=1)


def poltrona(col):
    m = mats()
    begin_item('R5_Poltrona_Couro', col, 'Poltrona concha de couro caramelo')
    n = 'R5_Poltrona'
    for i in range(4):
        a = P / 4 + i * P / 2
        cyl(n + f'_pe{i}', 0.022, 0.1, (0.26 * math.cos(a), 0.26 * math.sin(a), 0), m['carvalho_z'], 16, r2=0.028, bev=0.004)
    cyl(n + '_base', 0.37, 0.2, (0, 0, 0.09), m['couro'], 48, bev=0.07, seg=5)
    cyl(n + '_almofada', 0.31, 0.13, (0, -0.03, 0.27), m['couro'], 48, bev=0.06, seg=5)
    o = ring_shell(n + '_encosto', 0.41, 0.16, 0.22, 0.74, -0.55, P + 0.55, 40, mat=m['couro'], bev=0.07)
    o.modifiers['Bevel'].segments = 6
    o.modifiers['Bevel'].limit_method = 'NONE'
    o.modifiers['Bevel'].width = 0.075
    o.modifiers['Bevel'].harden_normals = False
    o.rotation_euler = (0, 0, 0)
    for o2 in (o,):
        smooth(o2, None)


def mesa_redonda(col):
    m = mats()
    begin_item('R5_Mesa_Redonda', col, 'Mesa redonda de carvalho')
    n = 'R5_Mesa_Redonda'
    cyl(n + '_tampo', 0.6, 0.04, (0, 0, 0.72), m['carvalho'], 64, bev=0.015, seg=3)
    cyl(n + '_coluna', 0.075, 0.68, (0, 0, 0.04), m['carvalho_z'], 32, bev=0.01)
    cyl(n + '_base', 0.3, 0.04, (0, 0, 0), m['carvalho'], 48, bev=0.012, seg=3)


def mesa_dupla(col):
    m = mats()
    begin_item('R5_Mesa_Dupla', col, 'Mesa de dois níveis')
    n = 'R5_Mesa_Dupla'
    cyl(n + '_tampo_alto', 0.5, 0.045, (0.2, 0.15, 0.62), m['carvalho'], 64, bev=0.015, seg=3)
    cyl(n + '_tampo_baixo', 0.27, 0.06, (-0.32, -0.35, 0.44), m['carvalho'], 48, bev=0.018, seg=3)
    cyl(n + '_coluna_baixa', 0.1, 0.44, (-0.32, -0.35, 0.0), m['carvalho_z'], 32, bev=0.012)
    cyl(n + '_coluna_alta', 0.09, 0.62, (0.35, 0.3, 0.0), m['carvalho_z'], 32, bev=0.012)
    tube(n + '_haste', [(-0.22, -0.2, 0.15), (0.12, 0.05, 0.6)], 0.012, mat=plain('Metal champanhe', '#b8a58a', 0.3, 1.0), bez=False, res=1)
    tube(n + '_haste2', [(0.27, 0.22, 0.2), (-0.2, -0.2, 0.42)], 0.012, mat=plain('Metal champanhe', '#b8a58a', 0.3, 1.0), bez=False, res=1)


def cadeira(col):
    m = mats()
    begin_item('R5_Cadeira_Madeira', col, 'Cadeira de carvalho com assento de couro')
    n = 'R5_Cadeira'
    wd = m['carvalho_z']
    sh = 0.46
    for sx in (-1, 1):
        cyl(n + f'_perna_f{sx}', 0.02, sh, (sx * 0.2, -0.18, 0), wd, 20, r2=0.022, bev=0.004)
        cyl(n + f'_perna_t{sx}', 0.02, 0.8, (sx * 0.19, 0.19, 0), wd, 20, r2=0.022, bev=0.004)
    box(n + '_quadro', (0.44, 0.42, 0.05), (0, 0, sh - 0.02), m['carvalho'], 0.01)
    cyl(n + '_assento', 0.22, 0.05, (0, -0.01, sh + 0.005), m['couro'], 40, bev=0.02, seg=3, rot=(0, 0, 0))
    o = ring_shell(n + '_encosto', 0.32, 0.03, 0.66, 0.78, P / 2 - 0.65, P / 2 + 0.65, 24, (0, -0.12, 0), m['carvalho'], bev=0.01)
    for sx in (-1, 1):
        box(n + f'_travessa{sx}', (0.022, 0.36, 0.022), (sx * 0.195, 0.0, 0.17), wd, 0.006)


def mesa_lateral(col):
    m = mats()
    begin_item('R5_Mesa_Lateral', col, 'Mesinha lateral redonda')
    n = 'R5_Mesa_Lateral'
    cyl(n + '_tampo', 0.26, 0.04, (0, 0, 0.5), m['carvalho'], 48, bev=0.012, seg=3)
    cyl(n + '_coluna', 0.11, 0.5, (0, 0, 0.0), m['carvalho_z'], 32, bev=0.01)


def painel(col):
    m = mats()
    begin_item('R5_Painel_Ripado', col, 'Painel ripado de madeira com LED')
    n = 'R5_Painel'
    W, H = 3.2, 2.8
    specs = []
    x = -W / 2
    while x < W / 2:
        specs.append(((x + 0.02, 0, H / 2), (0.04, 0.04, H)))
        x += 0.065
    boards(n + '_ripas', specs, [vcol_wood('Ripa carvalho', '#8a5e3e', '#5e3c24', 'Z', 9)], bev=0.004, jit=0.08)
    box(n + '_fundo', (W, 0.02, H), (0, 0.03, H / 2), plain('Fundo ripado', '#2a1c14', 0.8), 0)
    box(n + '_sanca', (W, 0.25, 0.1), (0, -0.1, H + 0.05), m['carvalho'], 0.005)
    box(n + '_led', (W - 0.1, 0.02, 0.02), (0, -0.05, H - 0.01), emit('LED quente', '#ffd49a', 20), 0)


def menu_digital(col):
    begin_item('R5_Menu_Digital', col, 'Menu digital de quatro telas')
    n = 'R5_Menu'
    box(n + '_barra', (2.7, 0.06, 0.5), (0, 0.03, 0.25), plain('Moldura preta', '#151515', 0.4), 0.006)
    for i in range(4):
        box(n + f'_tela{i}_moldura', (0.64, 0.03, 0.38), (-1.0 + i * 0.665, -0.005, 0.25), plain('Moldura preta', '#151515', 0.4), 0.004)
        plane(n + f'_tela{i}', 0.6, 0.34, (-1.0 + i * 0.665, -0.021, 0.25), image_mat(f'Tela {i}', f'{TEX}/r5_screen_{i}.png', 0.25, emit_str=1.6))


def quadro(col):
    begin_item('R5_Quadro_Paisagem', col, 'Painel pintado de paisagem')
    n = 'R5_Quadro'
    box(n + '_moldura', (1.7, 0.05, 2.15), (0, 0.025, 1.075), plain('Moldura carvalho', '#b98e62', 0.5), 0.008)
    plane(n + '_tela', 1.62, 2.07, (0, -0.002, 1.075), image_mat('Mural paisagem', f'{TEX}/r5_mural.png', 0.8, emit_str=0.15))
    box(n + '_led', (1.6, 0.02, 0.02), (0, -0.06, 2.12), emit('LED quente', '#ffd49a', 15), 0)


def build(col):
    for f in (anel, poltrona, mesa_redonda, mesa_dupla, cadeira, mesa_lateral, painel, menu_digital, quadro):
        f(col)


def scene(col, it, cena):
    m = mats()
    root = group('Ambiente_R5', parent=None)
    tiles = [((x * 0.6, y * 0.6, -0.01), (0.595, 0.595, 0.02)) for x in range(-10, 11) for y in range(-6, 18)]
    boards('Piso_porcelanato', tiles, [plain('Porcelanato areia', '#b5aa99', 0.35, coat=0.2)], bev=0.002, jit=0.04, parent=root)
    box('Parede_fundo', (12, 0.2, 6), (0, 7.6, 3), plain('Parede clara', '#e9e6e0', 0.85), 0, parent=root)
    box('Parede_dir', (0.2, 14, 6), (3.4, 3, 3), plain('Parede clara', '#e9e6e0', 0.85), 0, parent=root)
    box('Teto', (12, 14, 0.2), (0, 3, 5.0), plain('Teto cinza', '#c9c4bc', 0.8), 0, parent=root)
    for i in range(4):
        box(f'Viga{i}', (12, 0.18, 0.3), (0, i * 3.0 - 1, 4.8), plain('Viga escura', '#4a3a30', 0.6), 0.01, parent=root)
    box('Balcao_fundo', (4.6, 0.7, 1.0), (-1.0, 6.5, 0.5), wood('Madeira balcão', '#9a6a44', '#6a4428', 'X', 9, 0.5), 0.01, parent=root)
    box('Balcao_tampo', (4.7, 0.75, 0.05), (-1.0, 6.5, 1.02), plain('Tampo claro', '#e2dbd0', 0.3), 0.005, parent=root)
    instance('C_Painel', it['R5_Painel_Ripado'], (-1.6, 7.45, 0.0), (0, 0, 0), 1.25)
    instance('C_Painel2', it['R5_Painel_Ripado'], (2.4, 7.45, 0.0), (0, 0, 0), 1.25)
    instance('C_Menu', it['R5_Menu_Digital'], (-1.0, 7.35, 2.2))
    instance('C_Quadro', it['R5_Quadro_Paisagem'], (3.27, 5.0, 0.6), (0, 0, -P / 2))
    instance('C_Anel1', it['R5_Luminaria_Anel'], (-1.3, 1.8, 3.55), (0.12, 0.0, 0.3))
    instance('C_Anel2', it['R5_Luminaria_Anel'], (-1.9, 5.5, 3.2), (0.05, 0, 0), 0.75)
    instance('C_Anel3', it['R5_Luminaria_Anel'], (1.3, 5.8, 3.25), (0.05, 0, 0), 0.75)
    instance('C_Mesa_frente', it['R5_Mesa_Redonda'], (0.0, -0.4, 0))
    instance('C_Cadeira_frente', it['R5_Cadeira_Madeira'], (0.0, 0.45, 0), (0, 0, P))
    instance('C_Cadeira_dir', it['R5_Cadeira_Madeira'], (1.35, 0.1, 0), (0, 0, P / 2 + 0.3))
    instance('C_Mesa_dupla', it['R5_Mesa_Dupla'], (-1.3, 1.6, 0), (0, 0, 0.2))
    instance('C_Poltrona1', it['R5_Poltrona_Couro'], (-0.35, 1.7, 0), (0, 0, 2.4))
    instance('C_Poltrona2', it['R5_Poltrona_Couro'], (-1.55, 2.7, 0), (0, 0, P - 0.3))
    instance('C_Poltrona3', it['R5_Poltrona_Couro'], (1.3, 3.6, 0), (0, 0, P + 0.4))
    instance('C_Poltrona4', it['R5_Poltrona_Couro'], (2.8, 2.6, 0), (0, 0, P / 2 + 0.6))
    instance('C_Lateral1', it['R5_Mesa_Lateral'], (2.4, 4.0, 0))
    instance('C_Lateral2', it['R5_Mesa_Lateral'], (2.6, 1.8, 0))
    rnd = random.Random(5)
    k = 0
    for (x, y) in ((-2.0, 4.0), (-0.8, 4.4), (0.4, 4.2), (-2.4, 5.4), (-0.6, 5.5), (0.8, 5.3), (1.8, 4.9)):
        instance(f'C_MesaF{k}', it['R5_Mesa_Redonda'], (x, y, 0), (0, 0, 0), 0.75)
        for j in range(2):
            a = rnd.uniform(0, math.tau)
            instance(f'C_CadF{k}{j}', it['R5_Cadeira_Madeira'], (x + 0.6 * math.cos(a), y + 0.6 * math.sin(a), 0), (0, 0, a + P / 2))
        k += 1
    world('#e8e4dc', 0.8)
    light('Sol_claraboia', 'SUN', (0, 4, 6), 2.0, '#fff6ea', 0.3, (0.5, 3, 0), cena)
    light('Area_teto', 'AREA', (0, 3, 4.6), 900, '#fff3e6', 6, (0, 3, 0), cena, size_y=8)
    light('Area_frente', 'AREA', (0, -3, 2.5), 400, '#fff3e6', 4, (0, 3, 1), cena)
    cam = camera('Cam_Ref5', (0.55, -1.75, 1.3), (-0.3, 6.0, 2.0), 20, cena)
    return cam, (500, 666)
