import math, random
from lib import *
from lib import _new, _from_bm
import bmesh
from common import steel, brass, black_metal, ceramic, mason_jar, cord, bulb, plant_tuft
import lib as _lib


def box(name, size, loc=(0, 0, 0), mat=None, bev=0.006, seg=1, rot=(0, 0, 0), parent=None):
    return _lib.box(name, size, loc, mat, bev, seg, rot, parent)


def cyl(name, r, h, loc=(0, 0, 0), mat=None, verts=16, r2=None, bev=0.004, seg=1, rot=(0, 0, 0), parent=None, caps=True):
    return _lib.cyl(name, r, h, loc, mat, verts, r2, bev, seg, rot, parent, caps)


P = math.pi
T = '/home/user/bw/tex/'


def M():
    return {
        'escura': wood('Madeira escura', '#5a3a26', '#2e1c12', 'X', 14.0, 0.45),
        'escura_v': wood('Madeira escura vertical', '#5a3a26', '#2e1c12', 'Z', 14.0, 0.45),
        'carvalho': wood('Carvalho', '#d1a46b', '#94643a', 'X', 14.0, 0.5),
        'tabua': wood('Tábua de pizza', '#c9935a', '#8a5a30', 'Y', 10.0, 0.6),
        'reboco': noisy('Reboco creme', '#e9dcc4', '#cbb898', 18, 0.85, bump=0.05),
        'tijolo': brick('Tijolo aparente', '#a8573a', '#7e3b27', '#cdbfac', 5.0),
        'mosaico': image_mat('Mosaico do forno', T + 'piz_mosaico.png', 0.35, box_proj=True, scale=(0.9, 0.9, 0.9)),
        'ferro': noisy('Ferro fundido', '#2e2d2c', '#1b1a19', 25, 0.65, 0.6),
        'boca': plain('Boca escura', '#120c09', 0.9),
        'brasa': emit('Brasa', '#ff7a2a', 6),
        'cobre': plain('Cobre', '#b8693c', 0.35, 1.0),
        'inox': steel(),
        'latao': plain('Latão escovado', '#c99a52', 0.3, 1.0),
        'farinhas': image_mat('Lousa de farinhas', T + 'piz_farinhas.png', 0.85),
        'caixa_topo': image_mat('Caixa de pizza tampa', T + 'piz_caixa.png', 0.8),
        'caixa_lado': image_mat('Caixa de pizza lateral', T + 'piz_caixa_lado.png', 0.8),
        'papelao': noisy('Papelão', '#d7c4a0', '#b9a17a', 40, 0.9),
        'vermelho': plain('Esmalte vermelho', '#b52a22', 0.3),
        'creme_esm': plain('Esmalte creme', '#efe6d2', 0.3),
        'mostrador': image_mat('Mostrador da balança', T + 'piz_mostrador.png', 0.3),
        'vidro': glass('Vidro'),
        'marmore': marble('Mármore branco', '#efedea', '#a29e98', 0.2),
        'verde_claro': noisy('Pintura verde clara', '#b7cdb0', '#9fb898', 30, 0.55, bump=0.01),
        'palha': rattan('Assento de palha', '#d2b077', '#9c7a45'),
        'placa': image_mat('Placa pizzaria', T + 'piz_placa.png', 0.7),
        'cardapio': image_mat('Cardápio', T + 'piz_cardapio.png', 0.9),
        'luz': emit('Luz quente', '#ffc47a', 6),
        'lamp': emit('Lâmpada quente', '#ffb35a', 10),
        'preto': plain('Preto fosco', '#1e1e1f', 0.5),
        'vime': rattan('Vime', '#caa46c', '#7f5a30'),
        'folha': leafmat('Folha hera', '#5d8f3a', '#2f5a24'),
        'massa': noisy('Massa crua', '#f3e6cc', '#e2cfa8', 20, 0.75, bump=0.03),
        'farinha': noisy('Farinha', '#f5efe4', '#ddd0b8', 40, 0.9),
        'molho': noisy('Molho de tomate', '#b8301e', '#7e1c10', 20, 0.4, bump=0.05),
        'queijo': noisy('Muçarela', '#f4ecd2', '#e2d2a6', 30, 0.6),
        'manjericao': noisy('Manjericão', '#3f7a2a', '#244d17', 30, 0.5),
        'pizza': image_mat('Pizza', T + 'piz_pizza.png', 0.55),
        'borda': noisy('Borda assada', '#d9a35e', '#8e5223', 12, 0.7, bump=0.15),
        'saco': noisy('Saco de farinha', '#e8dcc2', '#c9b690', 60, 0.95),
        'pano': noisy('Pano vermelho', '#b8322a', '#8a1e18', 50, 0.9),
        'tomate': noisy('Tomate', '#d23a26', '#9a1d12', 30, 0.35),
    }


def arco(w, h, n=10):
    r = w / 2
    pts = [(-r, 0)]
    for i in range(n + 1):
        a = P - P * i / n
        pts.append((r * math.cos(a), h - r + r * math.sin(a)))
    pts.append((r, 0))
    return pts


def arco_moldura(w, h, t, n=10):
    out = arco(w, h, n)
    inn = arco(w - 2 * t, h - t, n)
    return out + inn[::-1]


def forno_cupula(m):
    r = begin_item('forno_cupula', CTX['bcol'])
    W, D, Hb = 1.36, 1.3, 0.92
    box('base', (W, D, Hb - 0.06), (0, 0, (Hb - 0.06) / 2), m['reboco'], 0.02, 2)
    box('rodape', (W + 0.02, D + 0.02, 0.08), (0, 0, 0.04), m['tijolo'], 0.006)
    extrude_profile('nicho_moldura', arco_moldura(0.62, 0.5, 0.06), 0.03, (0, -D / 2 + 0.005, 0.1), m['tijolo'], (P / 2, 0, 0), bev=0.004)
    extrude_profile('nicho', arco(0.5, 0.44), 0.01, (0, -D / 2 - 0.002, 0.1), m['boca'], (P / 2, 0, 0), bev=0)
    rnd = random.Random(3)
    for k in range(9):
        x = -0.18 + (k % 4) * 0.12 + rnd.uniform(-0.01, 0.01)
        z = 0.145 + (k // 4) * 0.085
        if k >= 8:
            x, z = 0.0, 0.33
        cyl(f'lenha_{k}', 0.04, 0.03, (x + (0.06 if 4 <= k < 8 else 0), -D / 2 - 0.008, z), m['carvalho'], 8, rot=(P / 2, 0, 0), bev=0.006)
    box('laje', (W + 0.08, D + 0.08, 0.07), (0, 0, Hb - 0.035), m['tijolo'], 0.01, 2)
    R = 0.6
    prof = [(0, 0.56)] + [(R * math.sin(a), 0.56 * math.cos(a)) for a in [i * (P / 2) / 9 for i in range(1, 10)]] + [(R + 0.03, 0)]
    lathe('cupula', prof, (0, 0.06, Hb), m['mosaico'], 28, sharp=None)
    lathe('anel', [(R + 0.05, 0), (R + 0.06, 0.04), (R + 0.02, 0.07), (R - 0.02, 0.07)], (0, 0.06, Hb), m['tijolo'], 28)
    box('entrada', (0.68, 0.42, 0.5), (0, -0.48, Hb + 0.25), m['mosaico'], 0.02, 2)
    extrude_profile('boca_ferro', arco_moldura(0.58, 0.42, 0.055), 0.05, (0, -0.69, Hb + 0.0), m['ferro'], (P / 2, 0, 0), bev=0.006)
    extrude_profile('boca', arco(0.47, 0.36), 0.01, (0, -0.688, Hb + 0.0), m['boca'], (P / 2, 0, 0), bev=0)
    for k in range(5):
        sphere(f'brasa_{k}', 0.03, (-0.12 + k * 0.06, -0.71, Hb + 0.02), m['brasa'], 8, 4, (1.3, 1, 0.5))
    box('soleira', (0.66, 0.12, 0.04), (0, -0.72, Hb - 0.01), m['tijolo'], 0.006)
    cyl('chamine_base', 0.11, 0.06, (0, -0.45, Hb + 0.5), m['ferro'], 16, bev=0.006)
    cyl('chamine', 0.075, 0.62, (0, -0.45, Hb + 0.56), m['cobre'], 16, bev=0.004)
    lathe('chapeu', [(0, 0.1), (0.15, 0.0), (0.14, -0.01), (0, 0.08)], (0, -0.45, Hb + 1.24), m['cobre'], 16)
    for sx in (-1, 1):
        cyl(f'haste_{sx}', 0.006, 0.07, (sx * 0.09, -0.45, Hb + 1.18), m['cobre'], 6, bev=0)
    return r


def balcao_farinhas(m):
    r = begin_item('balcao_farinhas', CTX['bcol'])
    W, D, H = 1.6, 0.62, 0.82
    box('corpo', (W - 0.06, D - 0.06, H - 0.12), (0, 0.01, 0.08 + (H - 0.12) / 2), m['escura'], 0.006)
    box('rodape', (W - 0.04, D - 0.1, 0.08), (0, 0.03, 0.04), m['preto'], 0.004)
    for sx in (-1, 1):
        box(f'montante_{sx}', (0.06, D - 0.02, H - 0.08), (sx * (W / 2 - 0.03), 0, (H - 0.08) / 2 + 0.02), m['escura_v'], 0.008)
    box('travessa_alta', (W - 0.1, 0.03, 0.06), (0, -D / 2 + 0.015, H - 0.11), m['escura'], 0.005)
    box('travessa_meio', (W - 0.1, 0.03, 0.03), (0, -D / 2 + 0.015, 0.39), m['escura'], 0.004)
    box('travessa_baixa', (W - 0.1, 0.03, 0.04), (0, -D / 2 + 0.015, 0.1), m['escura'], 0.004)
    for k in range(2):
        box(f'divisoria_{k}', (0.03, 0.03, 0.56), (-W / 2 + 0.06 + (W - 0.12) * (k + 1) / 3, -D / 2 + 0.015, 0.39), m['escura_v'], 0.004)
    plane('lousas', W - 0.12, 0.56, (0, -D / 2 + 0.008, 0.12 + 0.27), m['farinhas'])
    for i in range(3):
        for j in range(2):
            x = -W / 2 + 0.06 + (W - 0.12) / 6 + i * (W - 0.12) / 3
            z = 0.12 + 0.07 + j * 0.28
            cyl(f'puxador_{i}_{j}', 0.012, 0.025, (x, -D / 2 - 0.004, z), m['latao'], 10, rot=(P / 2, 0, 0), bev=0.003)
    box('tampo', (W + 0.04, D + 0.04, 0.05), (0, 0, H - 0.025), m['escura'], 0.01)
    box('friso', (W + 0.02, 0.01, 0.02), (0, -D / 2 - 0.016, H - 0.065), m['latao'], 0.003)
    g = group('cesto_1', (-0.48, 0.02, H))
    lathe('cesto_1_corpo', [(0, 0), (0.13, 0), (0.17, 0.12), (0.172, 0.13), (0.16, 0.13), (0.12, 0.012), (0, 0.012)], (0, 0, 0), m['vime'], 18, parent=g)
    for k in range(5):
        a = k * math.tau / 5
        sphere(f'tomate_{k}', 0.045, (0.07 * math.cos(a), 0.07 * math.sin(a), 0.07), m['tomate'], 9, 6, (1, 1, 0.85), parent=g)
    sphere('tomate_c', 0.045, (0, 0, 0.1), m['tomate'], 9, 6, (1, 1, 0.85), parent=g)
    g2 = group('cesto_2', (0.1, 0.05, H))
    lathe('cesto_2_corpo', [(0, 0), (0.12, 0), (0.13, 0.16), (0.135, 0.17), (0.125, 0.17), (0.11, 0.012), (0, 0.012)], (0, 0, 0), m['vime'], 18, parent=g2)
    tube('alca', [(-0.12, 0, 0.17), (-0.08, 0, 0.3), (0.08, 0, 0.3), (0.12, 0, 0.17)], 0.008, mat=m['vime'], parent=g2)
    sphere('pano_cesto', 0.12, (0, 0, 0.16), m['pano'], 12, 6, (1, 1, 0.3), parent=g2)
    for i in range(3):
        x = 0.42 + i * 0.13
        mason_jar(f'pote_{i}', (x, 0.08, H), 0.05, 0.16 + 0.03 * (i % 2))
        cyl(f'massa_pote_{i}', 0.044, 0.1 + 0.02 * (i % 2), (x, 0.08, H + 0.006), m['farinha'] if i == 1 else m['borda'], 14, bev=0, seg=1)
    return r


def pilha_caixas_pizza(m):
    r = begin_item('pilha_caixas_pizza', CTX['bcol'])
    s, h = 0.34, 0.045
    rnd = random.Random(5)
    for st, (cx, n, base_rot) in enumerate(((-0.19, 7, 0.0), (0.19, 4, 0.12))):
        for k in range(n):
            a = base_rot + rnd.uniform(-0.06, 0.06)
            dx, dy = rnd.uniform(-0.008, 0.008), rnd.uniform(-0.008, 0.008)
            box(f'caixa_{st}_{k}', (s, s, h - 0.004), (cx + dx, dy, k * h + h / 2), m['caixa_lado'], 0.003, rot=(0, 0, a))
            if k == n - 1:
                plane(f'tampa_{st}', s - 0.006, s - 0.006, (cx + dx, dy, n * h - 0.0015), m['caixa_topo'], (0, 0, a))
    return r


def balanca_antiga(m):
    r = begin_item('balanca_antiga', CTX['bcol'])
    box('base', (0.36, 0.26, 0.05), (0, 0, 0.025), m['vermelho'], 0.012, 2)
    box('friso_base', (0.37, 0.27, 0.012), (0, 0, 0.006), m['preto'], 0.003)
    lathe('pescoco', [(0, 0), (0.09, 0), (0.07, 0.04), (0.05, 0.12), (0.055, 0.16), (0, 0.16)], (0, 0.03, 0.05), m['vermelho'], 16, scale=(1.3, 0.8, 1))
    cyl('cabeca', 0.14, 0.09, (0, 0.075, 0.34), m['vermelho'], 24, rot=(P / 2, 0, 0), bev=0.012, seg=2)
    torus('aro_vidro', 0.115, 0.008, (0, -0.024, 0.34), m['inox'], 28, 6, rot=(P / 2, 0, 0))
    cyl('mostrador', 0.112, 0.004, (0, -0.015, 0.34), m['mostrador'], 28, rot=(P / 2, 0, 0), bev=0)
    box('ponteiro', (0.006, 0.003, 0.09), (0.02, -0.0205, 0.365), m['preto'], 0.001, rot=(0, -0.45, 0))
    cyl('eixo', 0.008, 0.008, (0, -0.019, 0.34), m['latao'], 10, rot=(P / 2, 0, 0), bev=0)
    cyl('vidro', 0.11, 0.003, (0, -0.023, 0.34), m['vidro'], 24, rot=(P / 2, 0, 0), bev=0)
    cyl('suporte_prato', 0.025, 0.06, (0, 0.03, 0.43), m['inox'], 12)
    lathe('prato', [(0, 0), (0.06, 0), (0.15, 0.035), (0.17, 0.06), (0.165, 0.062), (0.145, 0.04), (0.058, 0.006), (0, 0.006)], (0, 0.03, 0.49), m['latao'], 28)
    for sx in (-1, 1):
        sphere(f'pe_{sx}_f', 0.016, (sx * 0.15, -0.1, 0.0), m['preto'], 8, 4, (1, 1, 0.6))
        sphere(f'pe_{sx}_t', 0.016, (sx * 0.15, 0.1, 0.0), m['preto'], 8, 4, (1, 1, 0.6))
    return r


def mesa_marmore(m):
    r = begin_item('mesa_marmore', CTX['bcol'])
    S, H = 0.7, 0.75
    box('tampo', (S, S, 0.03), (0, 0, H - 0.015), m['marmore'], 0.008, 2)
    box('aro', (S + 0.012, S + 0.012, 0.012), (0, 0, H - 0.036), m['ferro'], 0.003)
    cyl('suporte', 0.12, 0.02, (0, 0, H - 0.052), m['ferro'], 16, bev=0.004)
    lathe('coluna', [(0, 0), (0.035, 0), (0.03, 0.06), (0.024, 0.2), (0.026, 0.5), (0.034, 0.6), (0.03, 0.64), (0.0, 0.64)], (0, 0, 0.05), m['ferro'], 16)
    for k in range(4):
        a = P / 4 + k * P / 2
        g = group(f'pe_{k}', (0, 0, 0), (0, 0, a))
        tube(f'pe_{k}_curva', [(0.02, 0, 0.12), (0.12, 0, 0.06), (0.25, 0, 0.025), (0.28, 0, 0.02)], 0.016, mat=m['ferro'], parent=g)
        sphere(f'pe_{k}_sapata', 0.022, (0.28, 0, 0.012), m['ferro'], 8, 4, (1, 1, 0.55), parent=g)
    return r


def cadeira_x_verde(m):
    r = begin_item('cadeira_x_verde', CTX['bcol'])
    W, D, Hs, Hb = 0.44, 0.42, 0.46, 0.86
    c = m['verde_claro']
    for sx in (-1, 1):
        box(f'perna_f_{sx}', (0.036, 0.036, Hs - 0.02), (sx * (W / 2 - 0.02), -D / 2 + 0.02, (Hs - 0.02) / 2), c, 0.005)
        box(f'poste_{sx}', (0.036, 0.036, Hb), (sx * (W / 2 - 0.02), D / 2 - 0.02, Hb / 2), c, 0.005, rot=(-0.06, 0, 0))
        box(f'trav_lado_{sx}', (0.018, D - 0.06, 0.022), (sx * (W / 2 - 0.02), 0, 0.15), c, 0.003)
    box('trav_frente', (W - 0.06, 0.018, 0.022), (0, -D / 2 + 0.02, 0.2), c, 0.003)
    box('trav_tras', (W - 0.06, 0.018, 0.022), (0, D / 2 - 0.02, 0.15), c, 0.003)
    box('quadro_assento', (W, D, 0.04), (0, 0, Hs - 0.02), c, 0.006)
    box('assento', (W - 0.05, D - 0.05, 0.03), (0, 0, Hs + 0.005), m['palha'], 0.01, 2)
    yb = D / 2 - 0.02 + 0.03
    zb0, zb1 = Hs + 0.06, Hb - 0.08
    box('travessa_encosto', (W - 0.04, 0.03, 0.07), (0, yb + 0.012, Hb - 0.04), c, 0.008, rot=(-0.06, 0, 0))
    box('travessa_base_enc', (W - 0.04, 0.025, 0.03), (0, yb - 0.006, zb0), c, 0.004, rot=(-0.06, 0, 0))
    L = math.hypot(W - 0.07, zb1 - zb0)
    ang = math.atan2(zb1 - zb0, W - 0.07)
    for s in (-1, 1):
        box(f'x_{s}', (L, 0.02, 0.032), (0, yb + 0.003, (zb0 + zb1) / 2), c, 0.004, rot=(-0.06, s * ang, 0))
    return r


def placa_pizzaria(m):
    r = begin_item('placa_pizzaria', CTX['bcol'])
    W, H = 1.1, 0.26
    box('fundo', (W, 0.03, H), (0, 0, H / 2), m['escura'], 0.006)
    for sz in (0, 1):
        box(f'moldura_h_{sz}', (W + 0.06, 0.045, 0.04), (0, -0.008, sz * H), m['carvalho'], 0.008)
    for sx in (-1, 1):
        box(f'moldura_v_{sx}', (0.04, 0.045, H + 0.04), (sx * (W / 2 + 0.01), -0.008, H / 2), m['carvalho'], 0.008)
    plane('letreiro', W - 0.02, H - 0.04, (0, -0.0155, H / 2), m['placa'])
    for sx in (-1, 1):
        cyl(f'parafuso_{sx}', 0.01, 0.008, (sx * (W / 2 + 0.01), -0.033, H / 2), m['latao'], 10, rot=(P / 2, 0, 0), bev=0.002)
    return r


def pa_pizza(name, x, lamina, cabo, ferro, comp, redonda):
    g = group(name, (x, -0.04, 0))
    if redonda:
        cyl(name + '_lamina', 0.16, 0.006, (0, 0.003, 0.17), lamina, 24, rot=(P / 2, 0, 0), bev=0.002, parent=g)
        box(name + '_colar', (0.04, 0.02, 0.06), (0, 0, 0.35), ferro, 0.004, parent=g)
    else:
        extrude_profile(name + '_lamina', [(-0.16, 0), (0.16, 0), (0.17, 0.22), (0.12, 0.3), (0.05, 0.34), (-0.05, 0.34), (-0.12, 0.3), (-0.17, 0.22)], 0.012, (0, 0.006, 0.0), lamina, (P / 2, 0, 0), parent=g, bev=0.003)
    cyl(name + '_cabo', 0.016, comp, (0, 0, 0.34), cabo, 10, bev=0.004, parent=g)
    torus(name + '_argola', 0.025, 0.004, (0, 0, 0.34 + comp + 0.02), ferro, 12, 4, rot=(P / 2, 0, 0), parent=g)
    return g


def suporte_pas(m):
    r = begin_item('suporte_pas', CTX['bcol'])
    Hr = 1.36
    box('trilho', (0.95, 0.03, 0.09), (0, 0.0, Hr), m['escura'], 0.008)
    for i, x in enumerate((-0.32, 0.0, 0.32)):
        cyl(f'gancho_{i}', 0.008, 0.06, (x, -0.015, Hr - 0.01), m['ferro'], 8, rot=(P / 2, 0, 0), bev=0)
        sphere(f'ponta_{i}', 0.012, (x, -0.08, Hr - 0.01), m['ferro'], 8, 4)
    pa_pizza('pa_madeira', -0.32, m['tabua'], m['tabua'], m['ferro'], 0.95, False)
    pa_pizza('pa_inox', 0.0, m['inox'], m['carvalho'], m['ferro'], 0.95, True)
    pa_pizza('pa_inox2', 0.32, m['inox'], m['carvalho'], m['ferro'], 0.95, False)
    return r


def cardapio_luminaria(m):
    r = begin_item('cardapio_luminaria', CTX['bcol'])
    W, H = 0.56, 0.82
    box('fundo', (W, 0.025, H), (0, 0, H / 2), m['escura'], 0.006)
    for sz in (0, 1):
        box(f'moldura_h_{sz}', (W + 0.08, 0.04, 0.05), (0, -0.01, sz * H), m['escura'], 0.01, 2)
    for sx in (-1, 1):
        box(f'moldura_v_{sx}', (0.05, 0.04, H + 0.05), (sx * (W / 2 + 0.015), -0.01, H / 2), m['escura'], 0.01, 2)
    plane('menu', W - 0.02, H - 0.04, (0, -0.0135, H / 2), m['cardapio'])
    zl = H + 0.08
    cyl('base_braco', 0.03, 0.02, (0, 0.0, H + 0.04), m['latao'], 14, rot=(P / 2, 0, 0), bev=0.003)
    tube('braco', [(0, -0.01, H + 0.04), (0, -0.08, H + 0.1), (0, -0.18, H + 0.1)], 0.008, mat=m['latao'])
    cyl('cupula', 0.05, 0.36, (-0.18, -0.2, H + 0.08), m['latao'], 16, rot=(0, P / 2, 0), bev=0.004, caps=True)
    box('luz', (0.32, 0.03, 0.012), (0, -0.19, H + 0.045), m['luz'], 0.002)
    for sx in (-1, 1):
        cyl(f'tampa_{sx}', 0.052, 0.006, (sx * 0.183 - 0.003, -0.2, H + 0.08), m['latao'], 16, rot=(0, P / 2, 0), bev=0.001)
    return r


def varal_luzes(m):
    r = begin_item('varal_luzes', CTX['bcol'])
    W, sag, top = 2.0, 0.28, 0.4
    n = 24
    pts = []
    for i in range(n + 1):
        x = -W / 2 + W * i / n
        t = x / (W / 2)
        pts.append((x, 0, top - sag * (1 - t * t)))
    tube('fio', pts, 0.004, mat=m['preto'], bez=False, res=1)
    for sx in (-1, 1):
        cyl(f'gancho_{sx}', 0.012, 0.03, (sx * W / 2, 0.01, top), m['ferro'], 8, rot=(P / 2, 0, 0), bev=0)
    nb = 9
    for k in range(nb):
        x = -W / 2 + W * (k + 0.5) / nb
        t = x / (W / 2)
        z = top - sag * (1 - t * t)
        cyl(f'soquete_{k}', 0.014, 0.035, (x, 0, z - 0.04), m['preto'], 8, bev=0.002)
        bulb(f'lamp_{k}', (x, 0, z - 0.045), 0.03, mat=m['lamp'], kind='edison')
    rnd = random.Random(8)
    pl = []
    for i in range(70):
        x = rnd.uniform(-W / 2 + 0.03, W / 2 - 0.03)
        t = x / (W / 2)
        z = top - sag * (1 - t * t) + rnd.uniform(-0.03, 0.03)
        a = rnd.uniform(0, math.tau)
        d = Vector((math.cos(a) * 0.6, rnd.uniform(-0.6, 0.2), math.sin(a) * 0.6 - 0.3)).normalized()
        pl.append(((x, rnd.uniform(-0.02, 0.02), z), d, (0, -1, 0.2), rnd.uniform(0.7, 1.1)))
    scatter('hera', pl, L=0.075, W=0.045, mat=m['folha'], seed=8)
    return r


def bancada_massa(m):
    r = begin_item('bancada_massa', CTX['bcol'])
    W, D, H = 1.4, 0.7, 0.9
    box('tampo', (W, D, 0.06), (0, 0, H - 0.03), m['carvalho'], 0.008, 2)
    for i in range(7):
        box(f'linha_{i}', (W - 0.01, 0.004, 0.061), (0, -D / 2 + D * (i + 1) / 8, H - 0.03), m['tabua'], 0)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(f'perna_{sx}_{sy}', (0.04, 0.04, H - 0.06), (sx * (W / 2 - 0.04), sy * (D / 2 - 0.04), (H - 0.06) / 2), m['inox'], 0.004)
            cyl(f'pe_{sx}_{sy}', 0.022, 0.02, (sx * (W / 2 - 0.04), sy * (D / 2 - 0.04), 0.01), m['preto'], 10, bev=0.003)
    box('prateleira', (W - 0.05, D - 0.05, 0.02), (0, 0, 0.2), m['inox'], 0.003)
    box('cinta', (W - 0.06, D - 0.06, 0.06), (0, 0, H - 0.09), m['inox'], 0.003)
    for k, x in enumerate((-0.4, -0.05)):
        g = group(f'saco_{k}', (x, 0.02, 0.21), (0, 0, 0.15 * (1 - 2 * k)))
        rbox(f'saco_{k}_corpo', (0.3, 0.2, 0.36), 0.05, (0, 0, 0.18), m['saco'], 2, parent=g)
        box(f'saco_{k}_dobra', (0.28, 0.16, 0.04), (0, 0, 0.37), m['saco'], 0.015, parent=g)
        box(f'saco_{k}_faixa', (0.31, 0.205, 0.04), (0, 0, 0.18), m['vermelho'], 0.01, parent=g)
    box('caixote', (0.36, 0.3, 0.16), (0.42, 0.05, 0.29), m['escura'], 0.006)
    for k in range(5):
        sphere(f'tomate_cx_{k}', 0.045, (0.32 + (k % 3) * 0.1, 0.0 + (k // 3) * 0.1, 0.39), m['tomate'], 9, 6, (1, 1, 0.85))
    box('assadeira', (0.5, 0.36, 0.02), (-0.36, -0.06, H + 0.01), m['inox'], 0.004)
    for i in range(3):
        for j in range(2):
            sphere(f'bola_{i}_{j}', 0.065, (-0.52 + i * 0.16, -0.14 + j * 0.16, H + 0.05), m['massa'], 14, 8, (1, 1, 0.62))
    plane('farinha_tampo', 0.42, 0.34, (0.18, -0.12, H + 0.0015), m['farinha'], (0, 0, 0.3))
    sphere('massa_aberta', 0.15, (0.18, -0.12, H + 0.004), m['massa'], 20, 6, (1, 1, 0.04))
    g = group('rolo', (0.2, 0.14, H + 0.03), (0, 0, 0.25))
    cyl('rolo_corpo', 0.03, 0.3, (-0.15, 0, 0), m['carvalho'], 14, rot=(0, P / 2, 0), parent=g)
    for sx in (-1, 1):
        cyl(f'rolo_cabo_{sx}', 0.014, 0.09, (sx * 0.15 + (0 if sx > 0 else -0.09), 0, 0), m['carvalho'], 10, rot=(0, P / 2, 0), parent=g)
    box('suporte_potes', (0.46, 0.16, 0.02), (0.38, 0.22, H + 0.01), m['inox'], 0.003)
    for i, mt in enumerate((m['molho'], m['queijo'], m['manjericao'])):
        x = 0.24 + i * 0.14
        box(f'pote_{i}', (0.12, 0.13, 0.1), (x, 0.22, H + 0.07), m['inox'], 0.006, rot=(0, 0, 0))
        box(f'conteudo_{i}', (0.105, 0.115, 0.01), (x, 0.22, H + 0.115), mt, 0.003)
    cyl('concha', 0.006, 0.18, (0.24, 0.24, H + 0.11), m['inox'], 8, rot=(0.6, 0, 0), bev=0)
    return r


def tabua_pizza(m):
    r = begin_item('tabua_pizza', CTX['bcol'])
    cyl('tabua', 0.22, 0.022, (0, 0, 0), m['tabua'], 28, bev=0.006, seg=1)
    box('cabo', (0.1, 0.14, 0.022), (0, 0.27, 0.011), m['tabua'], 0.01, 2)
    cyl('furo', 0.016, 0.024, (0, 0.31, -0.001), m['escura'], 10, bev=0)
    cyl('pizza', 0.185, 0.012, (0, 0, 0.022), m['pizza'], 28, bev=0.003, seg=1)
    torus('borda', 0.18, 0.016, (0, 0, 0.036), m['borda'], 28, 6, scale=(1, 1, 0.7))
    for k in range(6):
        a = k * P / 3 + 0.2
        box(f'corte_{k}', (0.17, 0.003, 0.004), (0.085 * math.cos(a), 0.085 * math.sin(a), 0.0355), m['molho'], 0, rot=(0, 0, a))
    cyl('cortador_disco', 0.04, 0.004, (0.21, -0.17, 0.045), m['inox'], 18, rot=(P / 2, 0, 0.6), bev=0.001)
    tube('cortador_cabo', [(0.21, -0.17, 0.045), (0.27, -0.24, 0.03), (0.33, -0.3, 0.02)], 0.011, mat=m['escura'])
    return r


ITENS = [
    ('forno_cupula', forno_cupula, 5000, 1024),
    ('balcao_farinhas', balcao_farinhas, 5000, 1024),
    ('pilha_caixas_pizza', pilha_caixas_pizza, 800, 512),
    ('balanca_antiga', balanca_antiga, 2000, 512),
    ('mesa_marmore', mesa_marmore, 2000, 512),
    ('cadeira_x_verde', cadeira_x_verde, 2000, 512),
    ('placa_pizzaria', placa_pizzaria, 800, 512),
    ('suporte_pas', suporte_pas, 2000, 512),
    ('cardapio_luminaria', cardapio_luminaria, 2000, 512),
    ('varal_luzes', varal_luzes, 2000, 256),
    ('bancada_massa', bancada_massa, 5000, 1024),
    ('tabua_pizza', tabua_pizza, 800, 512),
]
