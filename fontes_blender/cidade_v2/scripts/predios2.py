import math, random
from lib import begin_item, CTX, text, group, lathe
from cfofo import *
from predios import RC, mats, vidro_m, jdet, vaso, palmeira, caixa_dagua

ROXO = '#8A6BBE'
OURO = '#F2C14E'
CREME = '#FFF6E8'


def letreiro(g, nome, txt, x, y, z, w, h, mfundo, mborda, mletra, tam=None):
    R(nome, (w, 0.22, h), (x, y, z), mfundo, r=min(0.25, h / 3), g=g)
    R(nome + '_b', (w + 0.25, 0.16, h + 0.25), (x, y + 0.06, z), mborda, r=min(0.3, h / 3 + 0.05), g=g)
    t = text(nome + '_t', txt, size=tam or h * 0.55, depth=0.06, loc=(x, y - 0.14, z - (tam or h * 0.55) * 0.36), mat=mletra, fnt='sans', parent=g)
    alto(t)


def coroa(g, nome, x, y, z, s, m):
    R(nome + '_b', (1.4 * s, 0.25 * s, 0.35 * s), (x, y, z + 0.17 * s), m, r=0.08 * s, g=g)
    for i, dx in enumerate((-0.55, 0, 0.55)):
        h = 0.75 if i == 1 else 0.55
        o = R(nome + '_p', (0.32 * s, 0.22 * s, h * s), (x + dx * s, y, z + (0.35 + h / 2) * s), m, r=0.1 * s, g=g)
        ESF(nome + '_e', 0.13 * s, (x + dx * s, y, z + (0.38 + h) * s), m, g=g, seg=8, aneis=4)


def fachada_simples(root, W, D, z0, H, m, vd, ncol=None, nand=1, larg=1.2, alt=1.3, lados=('esq', 'dir', 'tras')):
    for nomef, (loc, rz), ww in (('esq', ((-W / 2, 0, 0), -PI / 2), D), ('dir', ((W / 2, 0, 0), PI / 2), D), ('tras', ((0, D / 2, 0), PI), W)):
        if nomef not in lados:
            continue
        f = face(nomef, loc, rz, g=root)
        n = ncol or max(1, int(ww / 3.2))
        for k in range(nand):
            for c in range(n):
                x = -ww / 2 + ww / n * (c + 0.5)
                jdet(f, 'j' + nomef, x, z0 + k * 3.0 + 0.8, larg, alt, m['moldura'], vd, nx=2, ny=1, mol=0.1, prof=0.1)


def rival_restaurante(nome='rival_restaurante', W=12.0, D=11.0):
    root = begin_item(nome, CTX['bcol'])
    m = mats('rivr', {'corpo': (CREME, 0.04, 0.7), 'roxo': (ROXO, 0.05, 0.6), 'ouro': (OURO, 0.04, 0.4),
                      'moldura': ('#FFFDF7', 0.03, 0.6), 'listra': ('#FFFDF7', 0.03, 0.8), 'pedra': ('#D9CDBB', 0.08, 0.9),
                      'folha': ('#7DC27A', 0.08, 0.8), 'mesa': ('#FFFDF7', 0.03, 0.7), 'ferro': ('#4A3428', 0.05, 0.5)})
    vd = vidro_m('rivr', '#B9D9EE')
    H1, H2 = 4.0, 3.2
    R('base', (W + 0.3, D + 0.3, 0.3), (0, 0, 0.15), m['pedra'], r=0.1, g=root)
    R('terreo', (W, D, H1), (0, 0, 0.3 + H1 / 2), m['roxo'], r=0.25, g=root)
    R('andar', (W - 0.6, D - 0.6, H2), (0, 0, 0.3 + H1 + H2 / 2), m['corpo'], r=0.3, g=root)
    R('cornija', (W + 0.4, D + 0.4, 0.4), (0, 0, 0.3 + H1), m['ouro'], r=0.18, g=root)
    R('platib', (W, D, 0.7), (0, 0, 0.3 + H1 + H2 + 0.35), m['roxo'], r=0.3, g=root)
    R('laje', (W - 0.8, D - 0.8, 0.3), (0, 0, 0.3 + H1 + H2 + 0.6), m['pedra'], r=0.1, g=root)
    f = face('frente', (0, -D / 2, 0), 0, g=root)
    for x in (-3.4, 3.4):
        R('vitr', (3.6, 0.1, 2.4), (x, -0.08, 0.3 + 1.6), vd, r=0.08, g=f, det=True)
        R('vitr_m', (3.8, 0.14, 0.14), (x, -0.1, 0.3 + 2.85), m['ouro'], r=0.05, g=f, det=True)
    R('porta', (2.0, 0.1, 2.9), (0, -0.08, 0.3 + 1.45), vd, r=0.08, g=f, det=True)
    R('porta_m', (2.3, 0.16, 0.16), (0, -0.1, 0.3 + 3.0), m['ouro'], r=0.05, g=f, det=True)
    tz = 0.3 + H1 - 0.6
    TW = W - 0.6
    for i in range(13):
        x = -TW / 2 + (i + 0.5) * TW / 13
        mt = m['roxo'] if i % 2 == 0 else m['listra']
        o = R('toldo', (TW / 13 + 0.01, 1.7, 0.12), (x, -0.85, tz), mt, r=0.05, seg=1, g=f)
        o.rotation_euler = (-0.42, 0, 0)
        ESF('festao', TW / 26, (x, -1.62, tz - 0.36), mt, g=f, seg=8, aneis=4, esc=(1, 0.35, 0.8))
    letreiro(f, 'placa', 'RESTAURANTE', 0, -0.35, 0.3 + H1 + 1.6, 7.4, 1.3, m['roxo'], m['ouro'], m['moldura'], tam=0.8)
    coroa(f, 'coroa', 0, -0.35, 0.3 + H1 + 2.4, 1.2, m['ouro'])
    for x in (-4.0, 4.0):
        jdet(f, 'j2', x, 0.3 + H1 + 0.9, 1.3, 1.5, m['moldura'], vd, nx=2, ny=2, mol=0.1, prof=0.12)
    for i, x in enumerate((-4.2, -1.6, 1.6, 4.2)):
        RC('mesa_p', 0.07, 0.75, (x, -D / 2 - 2.6, 0.0), m['ferro'], verts=6, g=root, bev=0.02)
        RC('mesa', 0.5, 0.08, (x, -D / 2 - 2.6, 0.75), m['mesa'], verts=12, g=root, bev=0.03)
        RC('gs_haste', 0.05, 2.4, (x, -D / 2 - 2.6, 0.8), m['ferro'], verts=6, g=root, bev=0.01)
        RC('gs', 1.3, 0.5, (x, -D / 2 - 2.6, 3.0), m['roxo'] if i % 2 else m['ouro'], verts=10, r2=0.1, g=root, bev=0.08)
    for x in (-W / 2 - 0.5, W / 2 + 0.5):
        vaso(root, 'vaso', (x, -D / 2 - 0.4, 0.0), m['roxo'], m['folha'], r=0.4)
    fachada_simples(root, W, D, 0.3 + H1, H2, m, vd, nand=1)
    return root


def rival_farmacia(nome='rival_farmacia', W=10.0, D=10.0):
    root = begin_item(nome, CTX['bcol'])
    m = mats('rivf', {'corpo': (CREME, 0.04, 0.7), 'roxo': (ROXO, 0.05, 0.6), 'ouro': (OURO, 0.04, 0.4),
                      'verde': ('#6CC48C', 0.05, 0.6), 'moldura': ('#FFFDF7', 0.03, 0.6), 'pedra': ('#D9CDBB', 0.08, 0.9),
                      'folha': ('#7DC27A', 0.08, 0.8)})
    vd = vidro_m('rivf', '#BFE6F2')
    H = 5.2
    R('base', (W + 0.3, D + 0.3, 0.3), (0, 0, 0.15), m['pedra'], r=0.1, g=root)
    R('corpo', (W, D, H), (0, 0, 0.3 + H / 2), m['corpo'], r=0.3, g=root)
    R('faixa', (W + 0.3, D + 0.3, 1.0), (0, 0, 0.3 + H - 0.6), m['roxo'], r=0.3, g=root)
    R('topo', (W + 0.4, D + 0.4, 0.3), (0, 0, 0.3 + H + 0.05), m['ouro'], r=0.14, g=root)
    R('laje', (W - 0.5, D - 0.5, 0.3), (0, 0, 0.3 + H + 0.2), m['pedra'], r=0.1, g=root)
    f = face('frente', (0, -D / 2, 0), 0, g=root)
    R('vitr', (6.8, 0.1, 2.6), (-0.9, -0.08, 0.3 + 1.6), vd, r=0.1, g=f, det=True)
    R('porta', (1.6, 0.1, 2.8), (3.4, -0.08, 0.3 + 1.4), vd, r=0.08, g=f, det=True)
    R('marq', (W + 0.6, 1.6, 0.25), (0, -0.8, 0.3 + 3.3), m['roxo'], r=0.12, g=f)
    letreiro(f, 'placa', 'FARMÁCIA', -0.8, -0.3, 0.3 + H - 0.6, 6.2, 0.9, m['roxo'], m['ouro'], m['moldura'], tam=0.62)
    R('cruz_fundo', (1.9, 0.2, 1.9), (W / 2 - 1.2, -0.45, 0.3 + H + 0.9), m['moldura'], r=0.5, g=f)
    R('cruz_v', (0.5, 0.25, 1.4), (W / 2 - 1.2, -0.6, 0.3 + H + 0.9), m['verde'], r=0.15, g=f)
    R('cruz_h', (1.4, 0.25, 0.5), (W / 2 - 1.2, -0.6, 0.3 + H + 0.9), m['verde'], r=0.15, g=f)
    vaso(root, 'vaso', (-W / 2 - 0.4, -D / 2 - 0.4, 0.0), m['roxo'], m['folha'], r=0.35)
    fachada_simples(root, W, D, 0.3, H, m, vd, nand=1, larg=1.4, alt=1.6)
    return root


def rival_supermercado(nome='rival_supermercado', W=30.0, D=22.0, P=10.0):
    root = begin_item(nome, CTX['bcol'])
    m = mats('rivs', {'corpo': (CREME, 0.04, 0.7), 'roxo': (ROXO, 0.05, 0.6), 'ouro': (OURO, 0.04, 0.4),
                      'moldura': ('#FFFDF7', 0.03, 0.6), 'pedra': ('#D9CDBB', 0.08, 0.9), 'asf': ('#9AA0B2', 0.06, 0.95),
                      'faixa': ('#FFF6E8', 0.03, 0.8), 'folha': ('#7DC27A', 0.08, 0.8), 'carr': ('#C7CCD8', 0.03, 0.4)})
    vd = vidro_m('rivs', '#BFE6F2')
    H = 7.5
    y0 = P / 2
    R('patio', (W + 4, P, 0.1), (0, -D / 2 - P / 2 + y0, 0.05), m['asf'], r=0.04, g=root)
    for i in range(9):
        x = -W / 2 + 2 + i * (W - 4) / 8
        R('vaga', (0.18, 4.6, 0.02), (x, -D / 2 - P + 3.0 + y0, 0.11), m['faixa'], r=0.02, seg=1, g=root, det=True)
    R('base', (W + 0.3, D + 0.3, 0.3), (0, y0, 0.15), m['pedra'], r=0.1, g=root)
    R('corpo', (W, D, H), (0, y0, 0.3 + H / 2), m['corpo'], r=0.4, g=root)
    R('faixa_r', (W + 0.3, D + 0.3, 1.4), (0, y0, 0.3 + H - 0.8), m['roxo'], r=0.4, g=root)
    R('laje', (W - 0.6, D - 0.6, 0.3), (0, y0, 0.3 + H + 0.05), m['pedra'], r=0.1, g=root)
    f = face('frente', (0, -D / 2 + y0, 0), 0, g=root)
    R('vitr', (W - 6, 0.1, 3.2), (0, -0.08, 0.3 + 1.9), vd, r=0.1, g=f, det=True)
    for x in range(-12, 13, 4):
        R('mont', (0.2, 0.16, 3.3), (x, -0.12, 0.3 + 1.9), m['moldura'], r=0.05, seg=1, g=f, det=True)
    R('entrada', (8.0, 3.0, 0.4), (0, -1.5, 0.3 + 4.0), m['roxo'], r=0.2, g=f)
    for x in (-3.7, 3.7):
        RC('col', 0.22, 4.0, (x, -2.8, 0.0), m['ouro'], verts=10, g=f, bev=0.06)
    letreiro(f, 'placa', 'SUPERMERCADO', 0, -0.3, 0.3 + H + 1.1, 13.0, 1.8, m['roxo'], m['ouro'], m['moldura'], tam=1.2)
    coroa(f, 'coroa', 7.8, -0.3, 0.3 + H + 0.5, 1.3, m['ouro'])
    for i in range(3):
        x = W / 2 - 3 - i * 0.9
        R('carrinho', (0.7, 1.0, 0.6), (x, -D / 2 - 1.6 + y0, 0.8), m['carr'], r=0.08, g=root)
        RC('carr_p', 0.05, 0.6, (x, -D / 2 - 1.6 + y0, 0.1), m['carr'], verts=6, g=root, bev=0.01)
    for x in (-W / 2 - 1, W / 2 + 1):
        ESF('arbusto', 0.9, (x, -D / 2 - P + 1.5 + y0, 0.1), m['folha'], g=root, seg=8, aneis=5, esc=(1.2, 1.2, 0.8))
    fachada_simples(root, W, D, 0.3 + 2.5, H, m, vd, lados=('esq', 'dir'), larg=1.6, alt=1.1)
    root.location = (0, 0, 0)
    return root


def shopping(nome='shopping', W=72.0, D=48.0):
    root = begin_item(nome, CTX['bcol'])
    m = mats('shop', {'corpo': (CREME, 0.04, 0.7), 'corpo2': ('#F6E3D0', 0.04, 0.7), 'roxo': (ROXO, 0.05, 0.6),
                      'ouro': (OURO, 0.04, 0.4), 'moldura': ('#FFFDF7', 0.03, 0.6), 'pedra': ('#D9CDBB', 0.08, 0.9),
                      'folha': ('#7DC27A', 0.08, 0.8), 'teto': ('#E2D8CB', 0.06, 0.9)})
    vd = vidro_m('shop', '#A8D8F0')
    H = 14.0
    R('base', (W + 0.6, D + 0.6, 0.4), (0, 0, 0.2), m['pedra'], r=0.15, g=root)
    R('bloco_a', (W * 0.42, D, H), (-W * 0.29, 0, 0.4 + H / 2), m['corpo'], r=0.6, g=root)
    R('bloco_b', (W * 0.42, D * 0.9, H - 2), (W * 0.29, D * 0.05, 0.4 + (H - 2) / 2), m['corpo2'], r=0.6, g=root)
    R('miolo', (W * 0.18, D * 0.8, H - 3), (0, D * 0.06, 0.4 + (H - 3) / 2), vd, r=0.3, g=root)
    RC('domo_b', 9.0, 1.2, (0, -2.0, 0.4 + H - 3), m['ouro'], verts=24, g=root, bev=0.3)
    ESF('domo', 8.4, (0, -2.0, 0.4 + H - 1.8), vd, g=root, seg=20, aneis=8, esc=(1, 1, 0.55))
    for s, w, h in ((-1, W * 0.42, H), (1, W * 0.42, H - 2)):
        R('faixa', (w + 0.3, (D if s < 0 else D * 0.9) + 0.3, 1.6), (s * W * 0.29, 0 if s < 0 else D * 0.05, 0.4 + h - 1.0), m['roxo'], r=0.6, g=root)
        R('laje', (w - 1, (D if s < 0 else D * 0.9) - 1, 0.3), (s * W * 0.29, 0 if s < 0 else D * 0.05, 0.4 + h + 0.05), m['teto'], r=0.2, g=root)
    f = face('frente', (0, -D / 2, 0), 0, g=root)
    for x0 in (-W * 0.29, W * 0.29):
        for k in range(2):
            R('vitr', (W * 0.36, 0.1, 3.0), (x0, -0.1 + (0 if x0 < 0 else D * 0.1), 0.4 + 1.8 + k * 5.0), vd, r=0.1, g=f, det=True)
    R('entrada', (16.0, 5.0, 0.6), (0, -2.5, 0.4 + 5.5), m['roxo'], r=0.3, g=f)
    for x in (-7.5, 7.5):
        RC('col', 0.4, 5.5, (x, -4.6, 0.0), m['ouro'], verts=12, g=f, bev=0.1)
    letreiro(f, 'placa', 'SHOPPING', -W * 0.29, -0.4, 0.4 + H - 3.6, 18.0, 3.0, m['roxo'], m['ouro'], m['moldura'], tam=2.2)
    coroa(f, 'coroa', -W * 0.29 + 11.0, -0.4, 0.4 + H - 4.8, 2.4, m['ouro'])
    for x in (-W / 2 - 1.5, W / 2 + 1.5, -12, 12):
        ESF('arbusto', 1.3, (x, -D / 2 - 2.5, 0.1), m['folha'], g=root, seg=8, aneis=5, esc=(1.2, 1.2, 0.8))
    for nomef, (loc, rz), ww in (('esq', ((-W / 2, 0, 0), -PI / 2), D), ('dir', ((W / 2, D * 0.05, 0), PI / 2), D * 0.9)):
        fl = face(nomef, loc, rz, g=root)
        R('vitr_l', (ww * 0.7, 0.1, 2.4), (0, -0.1, 0.4 + 6.5), vd, r=0.1, g=fl, det=True)
    return root


def estadio(nome='estadio', A=58.0, B=44.0):
    root = begin_item(nome, CTX['bcol'])
    m = mats('esta', {'muro': (CREME, 0.04, 0.7), 'roxo': ('#7FB3E0', 0.05, 0.6), 'arq': ('#F6B26B', 0.05, 0.6),
                      'grama': ('#8DCB6E', 0.06, 0.9), 'linha': ('#FFFFFF', 0.02, 0.7), 'teto': ('#FFFDF7', 0.03, 0.6),
                      'ferro': ('#B9C0CC', 0.04, 0.4), 'luz': ('#FFF3C4', 0.03, 0.3), 'pista': ('#E8A07A', 0.06, 0.9)})
    import bpy, bmesh
    def anel(nm, a0, b0, a1, b1, z0, z1, mt, seg=40, det=False):
        bm = bmesh.new()
        vs = []
        for (a, b, z) in ((a0, b0, z0), (a1, b1, z1)):
            vs.append([bm.verts.new((a * math.cos(2 * PI * k / seg), b * math.sin(2 * PI * k / seg), z)) for k in range(seg)])
        for k in range(seg):
            k2 = (k + 1) % seg
            bm.faces.new((vs[0][k], vs[0][k2], vs[1][k2], vs[1][k]))
        me = bpy.data.meshes.new(nm)
        bm.to_mesh(me)
        bm.free()
        o = bpy.data.objects.new(nm, me)
        root.users_collection[0].objects.link(o)
        o.parent = root
        o.data.materials.append(mt)
        for p in o.data.polygons:
            p.use_smooth = True
        if det:
            alto(o)
        return o
    def disco(nm, a, b, z, mt, seg=40, det=False):
        bm = bmesh.new()
        vs = [bm.verts.new((a * math.cos(2 * PI * k / seg), b * math.sin(2 * PI * k / seg), z)) for k in range(seg)]
        bm.faces.new(vs)
        me = bpy.data.meshes.new(nm)
        bm.to_mesh(me)
        bm.free()
        o = bpy.data.objects.new(nm, me)
        root.users_collection[0].objects.link(o)
        o.parent = root
        o.data.materials.append(mt)
        if det:
            alto(o)
        return o
    disco('pista', A - 6, B - 6, 0.25, m['pista'])
    R('campo', (2 * (A - 14), 2 * (B - 12), 0.2), (0, 0, 0.2), m['grama'], r=0.1, g=root)
    for x in range(-int(A - 18), int(A - 14), 8):
        R('faixa_gr', (4.0, 2 * (B - 12) - 0.2, 0.02), (x + 2, 0, 0.31), m['grama'], r=0.0, seg=1, g=root, det=True)
    Lc, Bc = A - 16, B - 14
    for (sx, sy, w, d) in ((0, -Bc, 2 * Lc, 0.3), (0, Bc, 2 * Lc, 0.3), (-Lc, 0, 0.3, 2 * Bc), (Lc, 0, 0.3, 2 * Bc), (0, 0, 0.3, 2 * Bc)):
        R('linha', (w, d, 0.03), (sx, sy, 0.33), m['linha'], r=0.0, seg=1, g=root, det=True)
    anel('circ', 6.0, 6.0, 6.3, 6.3, 0.34, 0.34, m['linha'], seg=24, det=True)
    for s in (-1, 1):
        R('gol', (0.25, 7.3, 2.4), (s * (Lc + 0.4), 0, 0.3 + 1.2), m['linha'], r=0.08, g=root)
    anel('arq_baixa', A - 6, B - 6, A + 2, B + 4, 0.3, 7.0, m['arq'])
    anel('arq_alta', A + 2, B + 4, A + 8, B + 10, 7.0, 13.0, m['roxo'])
    anel('muro', A + 8, B + 10, A + 8.2, B + 10.2, 13.0, 0.0, m['muro'])
    anel('borda', A + 8, B + 10, A + 8.6, B + 10.6, 13.0, 13.6, m['teto'])
    anel('teto', A + 1, B + 3, A + 9.5, B + 11.5, 15.5, 14.0, m['teto'])
    for k in range(16):
        a = 2 * PI * k / 16
        RC('pilar', 0.35, 15.5, ((A + 8.4) * math.cos(a), (B + 10.4) * math.sin(a), 0.0), m['ferro'], verts=8, g=root, bev=0.08)
    for k in range(4):
        a = PI / 4 + k * PI / 2
        x, y = (A + 12) * math.cos(a), (B + 14) * math.sin(a)
        RC('torre', 0.5, 22.0, (x, y, 0.0), m['ferro'], verts=8, g=root, bev=0.1)
        R('refl', (3.6, 0.8, 2.2), (x, y, 22.5), m['luz'], r=0.3, g=root)
    for k in range(6):
        a = PI / 2 + (k - 2.5) * 0.12
        R('entrada', (4.0, 1.0, 3.2), ((A + 8.6) * math.cos(-a), (B + 10.6) * math.sin(-a), 1.6), m['arq'], r=0.4, g=root)
    return root


def igreja_barroca(nome='igreja_barroca', W=16.0, D=26.0):
    root = begin_item(nome, CTX['bcol'])
    m = mats('igre', {'corpo': ('#FFF3E2', 0.04, 0.7), 'ocre': ('#F2C77F', 0.05, 0.6), 'pedra': ('#D9CDBB', 0.08, 0.9),
                      'telha': ('#D9775A', 0.07, 0.8), 'domo': ('#7FCFDA', 0.05, 0.5), 'porta': ('#8B6B52', 0.06, 0.7),
                      'moldura': ('#FFFDF7', 0.03, 0.6), 'ouro': (OURO, 0.04, 0.4)})
    vd = vidro_m('igre', '#9FD3EE')
    H = 12.0
    R('base', (W + 1, D + 1, 0.6), (0, 0, 0.3), m['pedra'], r=0.15, g=root)
    R('nave', (W - 4, D, H), (0, 0, 0.6 + H / 2), m['corpo'], r=0.4, g=root)
    telhado(root, 'telhado', (W - 4) / 2, D - 2, 3.2, 0.3, 0.5, m['telha'], 0.6 + H, r=0.14, cume=m['telha'])
    yt = -D / 2 + 1.85
    for s in (-1, 1):
        x = s * (W / 2 - 2.2)
        R('torre', (4.4, 4.4, H + 6), (x, yt, 0.6 + (H + 6) / 2), m['corpo'], r=0.35, g=root)
        R('torre_c', (4.9, 4.9, 0.5), (x, yt, 0.6 + H + 6), m['ocre'], r=0.2, g=root)
        R('sino_cx', (3.4, 3.4, 3.0), (x, yt, 0.6 + H + 7.7), m['corpo'], r=0.3, g=root)
        R('sino_v', (1.4, 3.5, 2.0), (x, yt, 0.6 + H + 7.6), m['ocre'], r=0.5, g=root)
        R('sino_v2', (3.5, 1.4, 2.0), (x, yt, 0.6 + H + 7.6), m['ocre'], r=0.5, g=root)
        ESF('domo', 1.9, (x, yt, 0.6 + H + 9.3), m['domo'], g=root, seg=14, aneis=6, esc=(1, 1, 1.2))
        ESF('domo_p', 0.35, (x, yt, 0.6 + H + 11.6), m['ouro'], g=root, seg=8, aneis=4)
        RC('cruz', 0.08, 1.3, (x, yt, 0.6 + H + 11.8), m['ouro'], verts=6, g=root, bev=0.02)
        for k in range(3):
            R('pil', (0.5, 0.4, H + 6), (x + (k - 1) * 1.9, yt - 2.3, 0.6 + (H + 6) / 2), m['ocre'], r=0.15, g=root)
    f = face('frente', (0, -D / 2, 0), 0, g=root)
    R('frontao', (W - 4.6, 0.6, 4.0), (0, 0.0, 0.6 + H + 1.6), m['corpo'], r=1.2, g=f)
    R('frontao_b', (W - 4.0, 0.4, 0.5), (0, -0.2, 0.6 + H - 0.1), m['ocre'], r=0.2, g=f)
    for s in (-1, 1):
        ESF('voluta', 1.1, (s * (W / 2 - 4.6), -0.25, 0.6 + H + 0.9), m['ocre'], g=f, seg=10, aneis=6, esc=(1, 0.5, 1))
    ESF('topo', 0.7, (0, -0.2, 0.6 + H + 3.9), m['ocre'], g=f, seg=8, aneis=5)
    RC('rosacea_m', 1.6, 0.3, (0, -0.1, 0.6 + H - 2.5), m['ocre'], verts=20, rot=(PI / 2, 0, 0), g=f, bev=0.08)
    RC('rosacea', 1.2, 0.3, (0, -0.2, 0.6 + H - 2.5), vd, verts=20, rot=(PI / 2, 0, 0), g=f, det=True, bev=0.05)
    porta(f, 'porta', 0, 3.0, 4.6, m['ocre'], m['porta'], m['ouro'], arco=True, prof=0.3, mol=0.3, tabuas=4, z0=0.6)
    for x in (-3.0, 3.0):
        janela(f, 'jf', x, 0.6 + 5.6, 1.2, 2.4, m['ocre'], vd, arco=True, mol=0.18, prof=0.2)
    for nomef, (loc, rz) in (('esq', ((-(W - 4) / 2, 0, 0), -PI / 2)), ('dir', (((W - 4) / 2, 0, 0), PI / 2))):
        fl = face(nomef, loc, rz, g=root)
        for k in range(4):
            jdet(fl, 'jl', -D / 2 + 7 + k * 5.0, 0.6 + 4.5, 1.4, 3.6, m['ocre'], vd, mol=0.16, prof=0.16)
    return root


def guarda_sol(nome='guarda_sol'):
    root = begin_item(nome, CTX['bcol'])
    m = mats('gsol', {'a': ('#F5B5C8', 0.04, 0.7), 'b': ('#7FCFDA', 0.04, 0.7), 'c': (OURO, 0.04, 0.7), 'branco': ('#FFFDF7', 0.03, 0.7),
                      'haste': ('#C99A6A', 0.06, 0.8), 'toalha': ('#F6B26B', 0.04, 0.8)})
    for (x, y, ma) in ((-1.4, 0.0, m['a']), (1.6, 0.6, m['b'])):
        RC('haste', 0.06, 2.4, (x, y, 0.0), m['haste'], verts=6, g=root, bev=0.02)
        RC('pano', 1.5, 0.55, (x, y, 2.2), ma, verts=12, r2=0.08, g=root, bev=0.1)
        RC('pano_b', 1.52, 0.1, (x, y, 2.16), m['branco'], verts=12, g=root, bev=0.04)
        o = R('cadeira', (0.7, 1.6, 0.12), (x + 0.2, y - 1.4, 0.35), m['branco'], r=0.05, g=root)
        o2 = R('encosto', (0.7, 0.7, 0.12), (x + 0.2, y - 0.5, 0.65), ma, r=0.05, g=root)
        o2.rotation_euler = (0.9, 0, 0)
        for dx in (-0.28, 0.28):
            RC('pe', 0.04, 0.3, (x + 0.2 + dx, y - 1.4, 0.0), m['haste'], verts=6, g=root, bev=0.01)
    R('toalha', (1.0, 1.9, 0.04), (0.1, -1.9, 0.02), m['toalha'], r=0.02, g=root)
    ESF('bola', 0.25, (0.8, -2.6, 0.25), m['c'], g=root, seg=10, aneis=6)
    return root


def quadra_volei(nome='quadra_volei'):
    root = begin_item(nome, CTX['bcol'])
    m = mats('volei', {'linha': ('#FFFDF7', 0.03, 0.7), 'poste': ('#7FB3E0', 0.04, 0.6), 'rede': ('#FFFFFF', 0.02, 0.7),
                       'bola': (OURO, 0.04, 0.7), 'areia': ('#F6DDA8', 0.07, 0.95)})
    R('areia', (17.5, 9.5, 0.06), (0, 0, 0.03), m['areia'], r=0.02, seg=1, g=root)
    for (w, d, x, y) in ((16.0, 0.12, 0, -4.0), (16.0, 0.12, 0, 4.0), (0.12, 8.0, -8.0, 0), (0.12, 8.0, 8.0, 0)):
        R('linha', (w, d, 0.03), (x, y, 0.07), m['linha'], r=0.0, seg=1, g=root, det=True)
    for y in (-4.8, 4.8):
        RC('poste', 0.09, 2.5, (0, y, 0.0), m['poste'], verts=8, g=root, bev=0.03)
    R('rede', (0.05, 9.6, 0.9), (0, 0, 2.0), m['rede'], r=0.02, seg=1, g=root, det=True)
    R('rede_f', (0.08, 9.6, 0.08), (0, 0, 2.45), m['poste'], r=0.03, seg=1, g=root)
    ESF('bola', 0.22, (3.0, 1.5, 0.22), m['bola'], g=root, seg=10, aneis=6)
    return root


def parquinho(nome='parquinho'):
    root = begin_item(nome, CTX['bcol'])
    m = mats('parq', {'areia': ('#F3D9A4', 0.06, 0.95), 'azul': ('#7FB3E0', 0.04, 0.6), 'rosa': ('#F5B5C8', 0.04, 0.6),
                      'amar': (OURO, 0.04, 0.6), 'mad': ('#C99A6A', 0.06, 0.8), 'verde': ('#8DCB9B', 0.04, 0.6)})
    RC('caixa', 5.5, 0.15, (0, 0, 0.0), m['areia'], verts=20, g=root, bev=0.06)
    R('torre', (1.6, 1.6, 0.2), (-2.0, 0.5, 1.4), m['mad'], r=0.05, g=root)
    for dx in (-0.7, 0.7):
        for dy in (-0.7, 0.7):
            RC('perna', 0.08, 2.6, (-2.0 + dx, 0.5 + dy, 0.0), m['azul'], verts=6, g=root, bev=0.02)
    R('teto', (1.9, 1.9, 0.5), (-2.0, 0.5, 2.8), m['rosa'], r=0.25, g=root)
    o = R('escorr', (0.9, 3.0, 0.1), (-2.0, -1.6, 0.75), m['amar'], r=0.05, g=root)
    o.rotation_euler = (-0.5, 0, 0)
    for x in (1.0, 3.6):
        o = R('bal_p', (0.12, 0.12, 2.6), (x, 1.6, 1.15), m['verde'], r=0.04, g=root)
        o.rotation_euler = (0, 0.25 if x < 2 else -0.25, 0)
    R('bal_t', (3.0, 0.14, 0.14), (2.3, 1.6, 2.4), m['verde'], r=0.05, g=root)
    for x in (1.8, 2.8):
        R('assento', (0.5, 0.3, 0.06), (x, 1.6, 0.55), m['rosa'], r=0.03, g=root)
        R('corrente', (0.03, 0.03, 1.8), (x, 1.6, 1.5), m['mad'], r=0.0, seg=1, g=root, det=True)
    return root


def banco_praca(nome='banco_praca'):
    root = begin_item(nome, CTX['bcol'])
    m = mats('banc', {'mad': ('#C99A6A', 0.06, 0.8), 'ferro': ('#5E6B7A', 0.04, 0.5)})
    R('assento', (1.8, 0.5, 0.08), (0, 0, 0.45), m['mad'], r=0.03, g=root)
    o = R('encosto', (1.8, 0.08, 0.45), (0, 0.25, 0.75), m['mad'], r=0.03, g=root)
    for x in (-0.75, 0.75):
        R('pe', (0.08, 0.5, 0.45), (x, 0, 0.22), m['ferro'], r=0.02, g=root)
    return root


def piscina(nome='piscina'):
    root = begin_item(nome, CTX['bcol'])
    m = mats('pisc', {'deck': ('#E9D7BE', 0.05, 0.85), 'agua': ('#7FD3E8', 0.04, 0.2), 'borda': ('#FFFDF7', 0.03, 0.7),
                      'cad': ('#FFFDF7', 0.03, 0.7), 'gs': ('#F5B5C8', 0.04, 0.7)})
    R('deck', (10.0, 6.0, 0.15), (0, 0, 0.075), m['deck'], r=0.05, g=root)
    R('borda', (7.4, 3.6, 0.2), (0, 0, 0.1), m['borda'], r=0.6, g=root)
    R('agua', (7.0, 3.2, 0.05), (0, 0, 0.18), m['agua'], r=0.55, g=root)
    for x in (-3.5, -2.2):
        R('esp', (0.7, 1.6, 0.12), (x, -2.4, 0.35), m['cad'], r=0.05, g=root)
    RC('gs_h', 0.05, 2.2, (3.8, -2.2, 0.15), m['cad'], verts=6, g=root, bev=0.01)
    RC('gs', 1.2, 0.45, (3.8, -2.2, 2.2), m['gs'], verts=10, r2=0.08, g=root, bev=0.08)
    return root


def guarita(nome='guarita'):
    root = begin_item(nome, CTX['bcol'])
    m = mats('guar', {'corpo': (CREME, 0.04, 0.7), 'teto': ('#7FB3E0', 0.05, 0.7), 'cancela': ('#E4572E', 0.04, 0.6),
                      'branco': ('#FFFDF7', 0.03, 0.6)})
    vd = vidro_m('guar', '#BFE6F2')
    R('cabine', (2.6, 2.6, 2.6), (0, 0, 1.3), m['corpo'], r=0.25, g=root)
    R('teto', (3.4, 3.4, 0.3), (0, 0, 2.75), m['teto'], r=0.15, g=root)
    for a in range(4):
        f = face('f%d' % a, (0, 0, 0), a * PI / 2, g=root)
        R('jan', (1.8, 0.08, 1.0), (0, -1.32, 1.7), vd, r=0.05, g=f, det=True)
    RC('cancela_p', 0.18, 1.1, (2.0, -1.0, 0.0), m['branco'], verts=8, g=root, bev=0.04)
    for i in range(6):
        R('cancela', (0.8, 0.12, 0.12), (2.5 + i * 0.8, -1.0, 1.05), m['cancela'] if i % 2 == 0 else m['branco'], r=0.04, seg=1, g=root)
    return root


def quadra_poli(nome='quadra_poli'):
    root = begin_item(nome, CTX['bcol'])
    m = mats('qpol', {'piso': ('#7FB3E0', 0.05, 0.85), 'borda': ('#8DCB9B', 0.05, 0.85), 'linha': ('#FFFDF7', 0.02, 0.7),
                      'poste': ('#F2C14E', 0.04, 0.5), 'tabela': ('#FFFDF7', 0.03, 0.6), 'aro': ('#E4572E', 0.04, 0.5), 'grade': ('#9AA6B2', 0.04, 0.5)})
    R('borda', (31.0, 18.0, 0.1), (0, 0, 0.05), m['borda'], r=0.03, seg=1, g=root)
    R('piso', (28.0, 15.0, 0.06), (0, 0, 0.12), m['piso'], r=0.03, seg=1, g=root)
    for (w, d, x, y) in ((28.0, 0.12, 0, -7.4), (28.0, 0.12, 0, 7.4), (0.12, 15.0, -13.9, 0), (0.12, 15.0, 13.9, 0), (0.12, 15.0, 0, 0)):
        R('linha', (w, d, 0.02), (x, y, 0.16), m['linha'], r=0.0, seg=1, g=root, det=True)
    import bpy, bmesh
    for cx, r in ((0, 1.8), (-13.9, 4.8), (13.9, 4.8)):
        for k in range(24):
            a0, a1 = 2 * PI * k / 24, 2 * PI * (k + 1) / 24
            if cx < 0 and math.cos((a0 + a1) / 2) < 0:
                continue
            if cx > 0 and math.cos((a0 + a1) / 2) > 0:
                continue
            xm, ym = cx + r * math.cos((a0 + a1) / 2), r * math.sin((a0 + a1) / 2)
            o = R('arco', (0.12, 2 * r * math.sin(PI / 24) + 0.02, 0.02), (xm, ym, 0.16), m['linha'], r=0.0, seg=1, rot=(0, 0, (a0 + a1) / 2), g=root, det=True)
    for s in (-1, 1):
        RC('poste', 0.1, 3.0, (s * 14.8, 0, 0.1), m['poste'], verts=8, g=root, bev=0.03)
        R('tabela', (0.08, 1.8, 1.1), (s * 14.2, 0, 3.2), m['tabela'], r=0.04, g=root)
        R('braco', (0.8, 0.12, 0.12), (s * 14.5, 0, 2.9), m['poste'], r=0.04, seg=1, g=root)
        RC('aro', 0.24, 0.05, (s * 13.9, 0, 2.95), m['aro'], verts=12, g=root, bev=0.01)
        R('gol', (0.1, 3.0, 2.0), (s * 14.0, 0, 1.1), m['grade'], r=0.04, seg=1, g=root, det=True)
    return root


def fonte(nome='fonte'):
    root = begin_item(nome, CTX['bcol'])
    m = mats('font', {'pedra': ('#F4EBDD', 0.05, 0.8), 'agua': ('#8FD3EE', 0.04, 0.2), 'ouro': (OURO, 0.04, 0.4), 'flor': ('#F5B5C8', 0.05, 0.7), 'folha': ('#7DC27A', 0.08, 0.8)})
    RC('bacia', 5.0, 0.7, (0, 0, 0.0), m['pedra'], verts=24, g=root, bev=0.15)
    RC('agua', 4.5, 0.06, (0, 0, 0.7), m['agua'], verts=24, g=root, bev=0.03)
    RC('pe', 0.6, 2.2, (0, 0, 0.6), m['pedra'], verts=12, r2=0.4, g=root, bev=0.1)
    RC('prato', 1.8, 0.35, (0, 0, 2.7), m['pedra'], verts=16, r2=1.2, g=root, bev=0.12)
    RC('agua2', 1.55, 0.05, (0, 0, 3.0), m['agua'], verts=16, g=root, bev=0.02)
    RC('topo', 0.25, 1.1, (0, 0, 3.0), m['pedra'], verts=8, g=root, bev=0.06)
    ESF('bola', 0.35, (0, 0, 4.25), m['ouro'], g=root, seg=10, aneis=6)
    for k in range(8):
        a = k * PI / 4
        ESF('flor', 0.55, (6.2 * math.cos(a), 6.2 * math.sin(a), 0.35), m['flor'] if k % 2 else m['folha'], g=root, seg=8, aneis=5, esc=(1, 1, 0.7))
    return root


ITENS = [
    ('rival_restaurante', rival_restaurante, 4500, 1024),
    ('rival_farmacia', rival_farmacia, 3000, 1024),
    ('rival_supermercado', rival_supermercado, 4000, 1024),
    ('shopping', shopping, 7000, 1024),
    ('estadio', estadio, 9000, 1024),
    ('igreja_barroca', igreja_barroca, 7000, 1024),
    ('guarda_sol', guarda_sol, 900, 256),
    ('quadra_volei', quadra_volei, 400, 256),
    ('parquinho', parquinho, 1500, 512),
    ('banco_praca', banco_praca, 120, 128),
    ('piscina', piscina, 600, 256),
    ('guarita', guarita, 900, 256),
    ('quadra_poli', quadra_poli, 700, 512),
    ('fonte', fonte, 900, 256),
]
