import math, random
from lib import begin_item, CTX, plain, text, group
from cfofo import *

FH = 3.0
_RC = RC


def RC(nome, r, h, loc, mat, *a, rot=(0, 0, 0), **k):
    if rot == (0, 0, 0):
        loc = (loc[0], loc[1], loc[2] + h / 2)
    return _RC(nome, r, h, loc, mat, *a, rot=rot, **k)


def mats(p, cores):
    return {k: suave(p + '_' + k, v[0], v[1] if len(v) > 1 else 0.06, 2.2, v[2] if len(v) > 2 else 0.8) for k, v in cores.items()}


def vidro_m(p, cor='#8FC9E3'):
    return suave(p + '_vidro', cor, 0.1, 1.4, 0.25)


def caixa_dagua(g, nome, x, y, z, m, mt):
    R(nome + '_casa', (3.2, 2.6, 2.2), (x, y, z + 1.1), m, r=0.25, g=g)
    R(nome + '_tampa', (3.5, 2.9, 0.3), (x, y, z + 2.3), mt, r=0.14, g=g)
    RC(nome + '_tanque', 0.9, 1.3, (x + 0.6, y, z + 2.45), mt, verts=14, g=g, bev=0.25)


def vaso(g, nome, loc, mvaso, mfolha, r=0.35):
    RC(nome, r, r * 1.2, loc, mvaso, verts=10, r2=r * 0.8, g=g, bev=0.06)
    ESF(nome + '_f', r * 1.2, (loc[0], loc[1], loc[2] + r * 1.5), mfolha, g=g, seg=8, aneis=5, esc=(1, 1, 0.8))


def jdet(f, *a, **k):
    antes = set(f.children)
    janela(f, *a, **k)
    for o in f.children:
        if o not in antes:
            alto(o)


def fachada_janelas(f, nome, W, z0, n_and, ncol, m, vid, balcao=True, peit=None, larg=1.2, alt=1.35, sacada=None):
    passo = W / ncol
    for k in range(n_and):
        zf = z0 + k * FH
        for c in range(ncol):
            x = -W / 2 + passo * (c + 0.5)
            jdet(f, nome, x, zf + 0.75, larg, alt, m['moldura'], vid, nx=2, ny=1, mol=0.12, prof=0.12)
            for j in range(1, 4):
                R(nome + '_pers', (larg, 0.03, 0.05), (x, -0.13, zf + 0.75 + alt - j * 0.09), m['moldura'], r=0.02, seg=1, g=f, det=True)
            if balcao:
                R(nome + '_bal', (larg + 0.5, 0.36, 0.16), (x, -0.2, zf + 0.62), m['moldura'], r=0.07, seg=1, g=f)
                R(nome + '_cor', (larg + 0.45, 0.07, 0.07), (x, -0.33, zf + 1.45), sacada or m['moldura'], r=0.03, seg=1, g=f, det=True)
                for b in range(7):
                    bx = x - (larg + 0.35) / 2 + b * (larg + 0.35) / 6
                    R(nome + '_bar', (0.05, 0.05, 0.8), (bx, -0.33, zf + 1.05), sacada or m['moldura'], r=0.02, seg=1, g=f, det=True)


def predio_faixas(nome, faixa, pilar, corpo='#FFF6E8', vid='#9FD3EE', andares=7, W=11.0, D=9.0, seed=1):
    root = begin_item(nome, CTX['bcol'])
    p = nome[-6:]
    m = mats(p, {'corpo': (corpo, 0.04, 0.7), 'faixa': (faixa, 0.06, 0.7), 'pilar': (pilar, 0.06, 0.7),
                 'moldura': ('#FFFDF7', 0.03, 0.6), 'terreo': ('#FFF3E2', 0.05, 0.8), 'telhado': ('#D9D2C6', 0.06, 0.9),
                 'folha': ('#7DC27A', 0.08, 0.8), 'vaso': ('#D9775A', 0.06, 0.8), 'porta': ('#8B6B52', 0.06, 0.7)})
    vd = vidro_m(p, vid)
    Hter = 3.4
    Ht = Hter + andares * FH
    R('terreo', (W - 0.8, D - 0.8, Hter), (0, 0, Hter / 2), m['terreo'], r=0.2, g=root)
    R('corpo', (W, D, andares * FH), (0, 0, Hter + andares * FH / 2), m['corpo'], r=0.3, g=root)
    for k in range(andares + 1):
        z = Hter + k * FH
        R('faixa', (W + 0.45, D + 0.45, 0.6), (0, 0, z + 0.05), m['faixa'], r=0.26, seg=2, g=root)
    R('platib', (W + 0.4, D + 0.4, 0.9), (0, 0, Ht + 0.45), m['faixa'], r=0.3, g=root)
    R('laje', (W - 0.2, D - 0.2, 0.3), (0, 0, Ht + 0.65), m['telhado'], r=0.1, g=root)
    caixa_dagua(root, 'caixa', -1.5, 1.0, Ht + 0.8, m['corpo'], m['faixa'])
    for i, (x, y) in enumerate(((W / 2 - 1.2, -D / 2 + 1.2), (W / 2 - 2.4, -D / 2 + 1.2), (-W / 2 + 1.2, -D / 2 + 1.2))):
        vaso(root, 'vaso', (x, y, Ht + 0.8), m['vaso'], m['folha'])
    for nomef, (loc, rz), ww in (('frente', ((0, -D / 2, 0), 0), W), ('tras', ((0, D / 2, 0), PI), W),
                                 ('esq', ((-W / 2, 0, 0), -PI / 2), D), ('dir', ((W / 2, 0, 0), PI / 2), D)):
        f = face(nomef, loc, rz, g=root)
        ncol = 4 if ww > 10 else 3
        fachada_janelas(f, 'j' + nomef, ww - 0.6, Hter, andares, ncol, m, vd, balcao=nomef == 'frente')
        if nomef == 'frente':
            passo = (ww - 0.6) / ncol
            for c in range(ncol + 1):
                x = -(ww - 0.6) / 2 + passo * c
                R('pilar', (0.55, 0.22, andares * FH), (x, -0.08, Hter + andares * FH / 2), m['pilar'], r=0.1, seg=1, g=f)
    fr = face('terreo_f', (0, -D / 2 + 0.4, 0), 0, g=root)
    R('portaria', (3.0, 0.2, 2.7), (0, -0.05, 1.35), vd, r=0.08, g=fr, det=True)
    R('portaria_m', (3.4, 0.24, 0.3), (0, -0.07, 2.8), m['moldura'], r=0.1, g=fr)
    R('marquise', (4.6, 1.8, 0.28), (0, -0.85, 3.05), m['faixa'], r=0.12, g=fr)
    R('porta_l', (0.06, 0.25, 2.6), (0, -0.12, 1.3), m['moldura'], r=0.02, g=fr, det=True)
    for x in (-3.6, 3.6):
        R('vitrine', (2.2, 0.2, 2.2), (x, -0.05, 1.4), vd, r=0.08, g=fr, det=True)
        R('vitrine_m', (2.5, 0.24, 0.25), (x, -0.07, 2.62), m['moldura'], r=0.08, g=fr, det=True)
    for x in (-2.4, 2.4):
        arbusto(root, 'arb', (x, -D / 2 - 0.1, 0.45), 0.6, m['folha'], None, seed=seed)
    return root


def predio_artdeco(nome='predio_artdeco', andares=6, W=13.0, D=11.0, rc=4.0, cor='#FFF6E8', faixa='#CDB8E6', vid='#9FD3EE'):
    root = begin_item(nome, CTX['bcol'])
    p = 'adeco'
    m = mats(p, {'corpo': (cor, 0.035, 0.7), 'faixa': (faixa, 0.05, 0.7), 'moldura': ('#FFFDF7', 0.03, 0.6),
                 'terreo': ('#F3E2C7', 0.05, 0.8), 'telhado': ('#D9D2C6', 0.06, 0.9), 'folha': ('#7DC27A', 0.08, 0.8),
                 'porta': ('#8B6B52', 0.06, 0.7), 'toldo': ('#A8DCC5', 0.05, 0.8)})
    vd = vidro_m(p, vid)
    Ht = andares * FH + 3.4
    cx, cy = W / 2 - rc, -D / 2 + rc

    def volume(nm, mat, z0, h, cres=0.0, r=0.25, det=False):
        R(nm + '_a', (W - rc + cres * 2, D + cres * 2, h), (-rc / 2, 0, z0 + h / 2), mat, r=r, g=root, det=det)
        R(nm + '_b', (rc + 2 * r, D - rc + cres, h + 0.03), (W / 2 - rc / 2 + cres - r, rc / 2 + cres / 2, z0 + (h + 0.03) / 2), mat, r=r, g=root, det=det)
        RC(nm + '_c', rc + cres, h + 0.06, (cx, cy, z0), mat, verts=24, g=root, bev=min(r, 0.2), det=det)

    volume('corpo', m['corpo'], 0, Ht)
    for k in range(andares):
        z = 3.4 + k * FH
        volume('faixa%d' % k, m['faixa'], z + 0.1, 0.32, cres=0.12, r=0.12, det=k % 2 == 1)
    volume('coroa', m['corpo'], Ht, 1.2, cres=0.2, r=0.3)
    R('torreao', (3.6, 3.6, 3.4), (cx - 0.6, cy + 0.6, Ht + 1.2 + 1.7), m['corpo'], r=0.5, g=root)
    R('torreao_f', (3.9, 3.9, 0.35), (cx - 0.6, cy + 0.6, Ht + 1.2 + 3.2), m['faixa'], r=0.15, g=root)
    RC('mastro', 0.07, 2.0, (cx - 0.6, cy + 0.6, Ht + 4.75), m['moldura'], verts=8, g=root, bev=0.02)
    ESF('mastro_b', 0.22, (cx - 0.6, cy + 0.6, Ht + 6.8), m['faixa'], g=root)
    for k in range(andares):
        z = 3.4 + k * FH
        for i in range(7):
            a = -PI / 2 + (i + 0.5) * (PI / 2) / 7
            px, py = cx + math.cos(a) * (rc + 0.02), cy + math.sin(a) * (rc + 0.02)
            o = R('jc', (0.9, 0.08, 1.3), (px, py, z + 1.4), vd, r=0.04, seg=1, g=root, det=True)
            o.rotation_euler = (0, 0, a + PI / 2)
            o2 = R('jcm', (1.0, 0.06, 0.08), (px + math.cos(a) * 0.04, py + math.sin(a) * 0.04, z + 1.4), m['moldura'], r=0.02, seg=1, g=root, det=True)
            o2.rotation_euler = (0, 0, a + PI / 2)
    for nomef, (loc, rz), x0, x1 in (('frente', ((0, -D / 2, 0), 0), -W / 2 + 0.6, W / 2 - rc - 0.3),
                                     ('dir', ((W / 2, 0, 0), PI / 2), -D / 2 + rc + 0.3, D / 2 - 0.6),
                                     ('tras', ((0, D / 2, 0), PI), -W / 2 + 0.6, W / 2 - 0.6),
                                     ('esq', ((-W / 2, 0, 0), -PI / 2), -D / 2 + 0.6, D / 2 - 0.6)):
        f = face(nomef, loc, rz, g=root)
        n = max(2, int((x1 - x0) / 2.6))
        for k in range(andares):
            z = 3.4 + k * FH
            for c in range(n):
                x = x0 + (c + 0.5) * (x1 - x0) / n
                jdet(f, 'j' + nomef, x, z + 0.8, 1.4, 1.3, m['moldura'], vd, nx=3, ny=2, mol=0.1, prof=0.1)
                if nomef in ('frente', 'dir'):
                    R('sobrancelha', (2.0, 0.75, 0.16), (x, -0.4, z + 2.35), m['corpo'], r=0.07, seg=2, g=f)
    if True:
        f = face('terreo_f', (0, -D / 2, 0), 0, g=root)
        R('porta', (1.8, 0.14, 2.6), (-2.5, -0.05, 1.3), vd, r=0.06, g=f, det=True)
        R('porta_m', (2.4, 0.2, 0.5), (-2.5, -0.08, 2.85), m['faixa'], r=0.1, g=f)
        for x in (-W / 2 + 1.5, 0.6):
            R('vit', (2.4, 0.12, 2.0), (x if x > -2 else x, -0.05, 1.4), vd, r=0.06, g=f, det=True)
        R('toldo', (3.4, 1.4, 0.25), (0.6, -0.7, 3.0), m['toldo'], r=0.1, g=f)
    for i, (x, y) in enumerate(((-W / 2 - 0.6, -D / 2 - 0.6), (W / 2 + 0.3, D / 2 - 1.0))):
        arbusto(root, 'arb', (x, y, 0.5), 0.7, m['folha'], None)
    return root


def torre_orla(nome='torre_orla', andares=10, W=14.0, D=11.0, rc=2.6, vid='#9FD3EE', laje='#FFF6E8', destaque='#7FCFDA'):
    root = begin_item(nome, CTX['bcol'])
    p = 'torre'
    m = mats(p, {'laje': (laje, 0.03, 0.6), 'dest': (destaque, 0.05, 0.6), 'terreo': ('#F3E2C7', 0.05, 0.8),
                 'telhado': ('#D9D2C6', 0.06, 0.9), 'folha': ('#7DC27A', 0.08, 0.8), 'agua': ('#7FD8E6', 0.05, 0.2),
                 'guarda': ('#F7DC8E', 0.05, 0.7), 'guarda2': ('#F5B5C8', 0.05, 0.7)})
    vd = vidro_m(p, vid)
    Hter = 4.2
    Ht = Hter + andares * FH

    def volume(nm, mat, z0, h, cres=0.0, det=False, r=0.2):
        w, d, rr = W + 2 * cres, D + 2 * cres, rc + cres
        R(nm + '_a', (w - 2 * rr, d, h), (0, 0, z0 + h / 2), mat, r=r, g=root, det=det)
        R(nm + '_b', (w, d - 2 * rr, h + 0.03), (0, 0, z0 + (h + 0.03) / 2), mat, r=r, g=root, det=det)
        for sx in (-1, 1):
            for sy in (-1, 1):
                RC(nm + '_c', rr, h + 0.06, (sx * (w / 2 - rr), sy * (d / 2 - rr), z0), mat, verts=12, g=root, bev=min(r, 0.15), det=det)

    R('terreo', (W - 2, D - 2, Hter), (0, 0, Hter / 2), vd, r=0.3, g=root)
    for sx in (-1, 1):
        for sy in (-1, 1):
            RC('pilotis', 0.45, Hter, (sx * (W / 2 - 1.6), sy * (D / 2 - 1.6), 0), m['laje'], verts=12, g=root)
    volume('vidro', vd, Hter, andares * FH, cres=-0.15)
    for k in range(andares + 1):
        volume('laje%d' % k, m['laje'], Hter + k * FH - 0.2, 0.42, cres=0.15, r=0.12, det=0 < k < andares and k % 2 == 1)
    for k in range(andares):
        z = Hter + k * FH
        for c in range(9):
            x = -W / 2 + rc + (c + 0.5) * (W - 2 * rc) / 9
            R('mont', (0.08, 0.12, FH - 0.4), (x, -D / 2 + 0.05, z + FH / 2), m['laje'], r=0.03, seg=1, g=root, det=True)
            R('mont', (0.08, 0.12, FH - 0.4), (x, D / 2 - 0.05, z + FH / 2), m['laje'], r=0.03, seg=1, g=root, det=True)
        for c in range(6):
            y = -D / 2 + rc + (c + 0.5) * (D - 2 * rc) / 6
            for sx in (-1, 1):
                R('mont', (0.12, 0.08, FH - 0.4), (sx * (W / 2 - 0.05), y, z + FH / 2), m['laje'], r=0.03, seg=1, g=root, det=True)
        gm = m['guarda'] if k % 2 == 0 else m['guarda2']
        R('guarda', (W - 2 * rc, 0.1, 0.9), (0, -D / 2 - 0.28, z + 0.65), gm, r=0.04, seg=1, g=root, det=True)
    volume('coroa', m['dest'], Ht + 0.2, 1.1, cres=0.15, r=0.3)
    R('casa_maq', (5.0, 4.0, 2.6), (2.4, 2.0, Ht + 1.3 + 1.3), m['laje'], r=0.4, g=root)
    R('piscina_b', (5.6, 3.4, 0.5), (-2.8, -1.6, Ht + 1.55), m['laje'], r=0.5, g=root)
    R('piscina', (4.8, 2.6, 0.12), (-2.8, -1.6, Ht + 1.82), m['agua'], r=0.4, g=root, det=True)
    for x, cor in ((-5.6, m['guarda']), (0.6, m['guarda2'])):
        RC('ombr_h', 0.06, 2.0, (x, -3.6, Ht + 1.3), m['laje'], verts=6, g=root, bev=0.02)
        RC('ombr', 1.2, 0.5, (x, -3.6, Ht + 3.0), cor, verts=12, r2=0.1, g=root, bev=0.1)
    R('marquise', (8.0, 3.0, 0.4), (0, -D / 2 - 0.8, Hter - 0.3), m['dest'], r=0.2, g=root)
    for x in (-4.5, 4.5):
        arbusto(root, 'arb', (x, -D / 2 - 0.4, 0.5), 0.75, m['folha'], None)
    return root


def loja_toldo(nome, cor='#7FB3E0', toldo='#7FCFDA', corpo='#FFF6E8', telha='#D9775A', W=7.0, D=8.0):
    root = begin_item(nome, CTX['bcol'])
    p = nome[-5:]
    m = mats(p, {'cor': (cor, 0.05, 0.7), 'toldo': (toldo, 0.05, 0.8), 'corpo': (corpo, 0.04, 0.7),
                 'moldura': ('#FFFDF7', 0.03, 0.6), 'telha': (telha, 0.07, 0.8), 'ferro': ('#4A3428', 0.05, 0.5),
                 'luz': ('#F7DC8E', 0.04, 0.4), 'folha': ('#7DC27A', 0.08, 0.8), 'pedra': ('#D9CDBB', 0.08, 0.9),
                 'listra': ('#FFFDF7', 0.03, 0.8)})
    vd = vidro_m(p, '#9FD3EE')
    H1, H2 = 3.6, 3.0
    R('base', (W + 0.2, D + 0.2, 0.3), (0, 0, 0.15), m['pedra'], r=0.1, g=root)
    R('corpo', (W, D, H1 + H2), (0, 0, 0.3 + (H1 + H2) / 2), m['corpo'], r=0.18, g=root)
    R('cornija', (W + 0.3, D + 0.3, 0.3), (0, 0, 0.3 + H1 + H2), m['moldura'], r=0.12, g=root)
    rg = group('tg', (0, 0, 0), (0, 0, PI / 2), parent=root)
    telhado(rg, 'telhado', D / 2, W, 2.2, 0.26, 0.45, m['telha'], 0.3 + H1 + H2, r=0.12, cume=m['telha'], lado_beiral=0.25)
    fileiras(rg, 'telha_f', D / 2, W, 2.2, 0.26, 0.45, escurece_m(m['telha']), 0.3 + H1 + H2, passo=0.34, alt=0.05, lado_beiral=0.25)
    oitao(rg, 'oit', D / 2, 2.2, -W / 2, 0.3 + H1 + H2, m['corpo'], t=0.3)
    oitao_tras(rg, 'oit2', D / 2, 2.2, W / 2, 0.3 + H1 + H2, m['corpo'], t=0.3)
    f = face('frente', (0, -D / 2, 0), 0, g=root)
    R('loja', (W + 0.12, 0.3, H1), (0, -0.1, 0.3 + H1 / 2), m['cor'], r=0.12, g=f)
    R('vitrine', (3.4, 0.1, 2.0), (-1.3, -0.3, 0.3 + 1.5), vd, r=0.06, g=f, det=True)
    R('vitrine_m', (3.6, 0.12, 0.12), (-1.3, -0.32, 0.3 + 2.55), m['moldura'], r=0.04, g=f, det=True)
    R('peitoril', (3.6, 0.4, 0.18), (-1.3, -0.38, 0.3 + 0.45), m['moldura'], r=0.06, g=f)
    R('porta', (1.3, 0.1, 2.5), (2.0, -0.3, 0.3 + 1.25), vd, r=0.05, g=f, det=True)
    R('porta_m', (1.5, 0.12, 0.12), (2.0, -0.32, 0.3 + 2.55), m['moldura'], r=0.04, g=f, det=True)
    ESF('mac', 0.07, (2.45, -0.38, 0.3 + 1.2), m['ferro'], g=f, det=True)
    R('placa', (4.6, 0.12, 0.6), (-0.4, -0.3, 0.3 + H1 - 0.5), m['moldura'], r=0.08, g=f)
    for i in range(5):
        RC('placa_d', 0.12, 0.05, (-2.2 + i * 0.9, -0.38, 0.3 + H1 - 0.5), m['cor'], verts=8, rot=(PI / 2, 0, 0), g=f, det=True, bev=0.02)
    tz = 0.3 + 2.9
    TW = 3.9
    R('toldo_topo', (TW, 0.2, 0.2), (-1.3, -0.4, tz + 0.55), m['toldo'], r=0.08, g=f)
    for i in range(9):
        x = -1.3 - TW / 2 + (i + 0.5) * TW / 9
        mt = m['toldo'] if i % 2 == 0 else m['listra']
        o = R('toldo', (TW / 9 + 0.01, 1.5, 0.12), (x, -1.05, tz + 0.2), mt, r=0.05, seg=1, g=f)
        o.rotation_euler = (-0.45, 0, 0)
        ESF('festao', TW / 18, (x, -1.72, tz - 0.12), mt, g=f, seg=8, aneis=4, esc=(1, 0.35, 0.8))
    R('janela_cx', (1.9, 0.3, 1.9), (-1.0, -0.1, 0.3 + H1 + 1.4), m['cor'], r=0.1, g=f)
    janela(f, 'j2', -1.0, 0.3 + H1 + 0.6, 1.3, 1.5, m['moldura'], vd, nx=2, ny=3, mol=0.1, prof=0.32)
    floreira(f, 'flor', -1.0, 0.3 + H1 + 0.55, 1.6, m['cor'], m['folha'], (m['luz'], m['listra']), seed=3)
    janela(f, 'j3', 1.9, 0.3 + H1 + 0.6, 1.0, 1.5, m['moldura'], vd, nx=2, ny=3, mol=0.1, prof=0.12)
    R('braco', (0.08, 0.6, 0.08), (0.6, -0.35, 0.3 + H1 + 1.9), m['ferro'], r=0.03, seg=1, g=f, det=True)
    RC('lanterna', 0.17, 0.42, (0.6, -0.65, 0.3 + H1 + 1.4), m['luz'], verts=8, g=f, bev=0.05)
    RC('lanterna_t', 0.22, 0.12, (0.6, -0.65, 0.3 + H1 + 1.82), m['ferro'], verts=8, r2=0.05, g=f, bev=0.03)
    for nomef, (loc, rz) in (('esq', ((-W / 2, 0, 0), -PI / 2)), ('dir', ((W / 2, 0, 0), PI / 2)), ('tras', ((0, D / 2, 0), PI))):
        fl = face(nomef, loc, rz, g=root)
        for x in (-1.6, 1.6):
            jdet(fl, 'jl', x, 0.3 + H1 + 0.6, 1.0, 1.4, m['moldura'], vd, nx=2, ny=2, mol=0.1, prof=0.1)
    vaso(root, 'vaso', (2.9, -D / 2 - 0.55, 0.3), m['cor'], m['folha'], r=0.3)
    return root


def escurece_m(mat):
    return mat


def quiosque(nome='quiosque_orla', cor='#7FCFDA', teto='#FFF6E8'):
    root = begin_item(nome, CTX['bcol'])
    p = 'quiosq'
    m = mats(p, {'cor': (cor, 0.05, 0.7), 'teto': (teto, 0.03, 0.7), 'balcao': ('#C99A6A', 0.07, 0.7),
                 'ferro': ('#4A3428', 0.05, 0.5), 'folha': ('#6FBF73', 0.08, 0.8), 'tronco': ('#B98A5E', 0.08, 0.9),
                 'banco': ('#F7DC8E', 0.05, 0.7), 'coco': ('#8DBA5A', 0.06, 0.7), 'mesa': ('#FFFDF7', 0.03, 0.7),
                 'guarda': ('#F5B5C8', 0.05, 0.7)})
    vd = vidro_m(p, '#9FD3EE')
    RC('piso', 4.6, 0.2, (0, 0, 0), m['teto'], verts=24, g=root, bev=0.08)
    RC('cabine', 1.7, 2.8, (0, 0, 0.2), m['cor'], verts=8, g=root, bev=0.15)
    RC('balcao', 2.0, 0.18, (0, 0, 1.25), m['balcao'], verts=8, g=root, bev=0.07)
    for i in range(8):
        a = (i + 0.5) * PI / 4
        o = R('jan', (1.0, 0.08, 0.7), (math.cos(a) * 1.66, math.sin(a) * 1.66, 2.0), vd, r=0.04, seg=1, g=root, det=True)
        o.rotation_euler = (0, 0, a + PI / 2)
    RC('coluna', 0.3, 0.5, (0, 0, 3.0), m['cor'], verts=10, g=root, bev=0.08)
    RC('teto', 4.4, 0.35, (0, 0, 3.4), m['teto'], verts=24, g=root, bev=0.15)
    RC('teto_b', 4.5, 0.18, (0, 0, 3.35), m['cor'], verts=24, g=root, bev=0.07)
    RC('teto_c', 2.0, 0.6, (0, 0, 3.75), m['teto'], verts=16, r2=0.6, g=root, bev=0.15)
    ESF('teto_bola', 0.4, (0, 0, 4.5), m['cor'], g=root)
    for i in range(6):
        a = i * PI / 3
        x, y = math.cos(a) * 3.3, math.sin(a) * 3.3
        RC('mesa_p', 0.08, 0.75, (x, y, 0.2), m['ferro'], verts=6, g=root, bev=0.02)
        RC('mesa', 0.5, 0.08, (x, y, 0.95), m['mesa'], verts=12, g=root, bev=0.03)
        for s in (-1, 1):
            b = a + s * 0.32
            RC('banq', 0.22, 0.5, (math.cos(b) * 3.5 + math.cos(a) * 0.2, math.sin(b) * 3.5 + math.sin(a) * 0.2, 0.2), m['banco'], verts=8, g=root, bev=0.06)
    for i in range(3):
        a = i * 2.1 + 0.3
        ESF('coco', 0.13, (math.cos(a) * 1.85, math.sin(a) * 1.85, 1.5), m['coco'], g=root, det=True)
    palmeira(root, 'palm', (4.0, 2.6, 0.2), m['tronco'], m['folha'], h=7.0)
    return root


def palmeira(g, nome, loc, mt, mf, h=8.0, seed=2, folhas=9):
    rnd = random.Random(seed)
    x, y, z = loc
    n = 6
    for i in range(n):
        t = i / n
        dx = 0.6 * t * t
        RC(nome + '_t', 0.32 - 0.12 * t, h / n + 0.08, (x + dx, y, z + i * h / n), mt, verts=10, g=g, bev=0.08)
    tx, tz = x + 0.6, z + h
    ESF(nome + '_cop', 0.45, (tx, y, tz), mf, g=g, seg=8, aneis=5)
    for i in range(folhas):
        a = i * 2 * PI / folhas + rnd.random() * 0.3
        L = 2.6 + rnd.random() * 0.6
        for j in range(3):
            t = (j + 0.5) / 3
            px = tx + math.cos(a) * L * t
            py = y + math.sin(a) * L * t
            pz = tz + 0.5 * math.sin(t * PI) - 0.9 * t * t
            ESF(nome + '_f', 0.45 - 0.08 * j, (px, py, pz), mf, g=g, seg=8, aneis=4, esc=(1.6, 0.8, 0.35), rot=(0, 0, a))


def arvore(nome='arvore', cor='#7DC27A', seed=3):
    root = begin_item(nome, CTX['bcol'])
    m = mats(nome[-4:], {'tronco': ('#B98A5E', 0.08, 0.9), 'folha': (cor, 0.08, 0.8), 'flor': ('#F5B5C8', 0.05, 0.7)})
    RC('tronco', 0.3, 3.0, (0, 0, 0), m['tronco'], verts=10, r2=0.22, g=root, bev=0.08)
    rnd = random.Random(seed)
    ESF('copa', 2.2, (0, 0, 4.4), m['folha'], g=root, seg=12, aneis=8, esc=(1, 1, 0.85))
    for i in range(5):
        a = i * 2 * PI / 5 + rnd.random()
        ESF('copa2', 1.3, (math.cos(a) * 1.6, math.sin(a) * 1.6, 3.8 + rnd.random() * 1.2), m['folha'], g=root, seg=10, aneis=6)
    return root


def palmeira_item(nome='palmeira'):
    root = begin_item(nome, CTX['bcol'])
    m = mats('palm', {'tronco': ('#B98A5E', 0.08, 0.9), 'folha': ('#6FBF73', 0.08, 0.8)})
    palmeira(root, 'p', (0, 0, 0), m['tronco'], m['folha'], h=8.0)
    return root


def banca(nome='banca_jornal', cor='#8FCB9B'):
    root = begin_item(nome, CTX['bcol'])
    m = mats('banca', {'cor': (cor, 0.05, 0.7), 'teto': ('#FFF6E8', 0.03, 0.7), 'rev1': ('#F5B5C8', 0.04, 0.6),
                       'rev2': ('#F7DC8E', 0.04, 0.6), 'rev3': ('#A9CFEF', 0.04, 0.6), 'rev4': ('#E4572E', 0.04, 0.6)})
    W, D, H = 3.4, 2.2, 2.6
    R('corpo', (W, D, H), (0, 0, H / 2 + 0.1), m['cor'], r=0.18, g=root)
    R('teto', (W + 0.8, D + 0.6, 0.25), (0, -0.2, H + 0.25), m['teto'], r=0.12, g=root)
    R('aba', (W + 0.8, 0.9, 0.12), (0, -D / 2 - 0.6, H + 0.05), m['cor'], r=0.05, g=root)
    revs = [m['rev1'], m['rev2'], m['rev3'], m['rev4']]
    for k in range(3):
        for i in range(6):
            R('rev', (0.42, 0.05, 0.55), (-W / 2 + 0.35 + i * 0.54, -D / 2 - 0.03, 0.7 + k * 0.62), revs[(i + k) % 4], r=0.02, seg=1, g=root, det=True)
    R('balcao', (W - 0.4, 0.5, 0.15), (0, -D / 2 - 0.25, 0.65), m['teto'], r=0.06, g=root)
    return root


def posto_salva_vidas(nome='posto_salva_vidas'):
    root = begin_item(nome, CTX['bcol'])
    m = mats('posto', {'cor': ('#F7DC8E', 0.05, 0.7), 'det': ('#E4572E', 0.05, 0.7), 'branco': ('#FFF6E8', 0.03, 0.7),
                       'madeira': ('#C99A6A', 0.07, 0.8)})
    vd = vidro_m('posto', '#9FD3EE')
    for sx in (-1, 1):
        for sy in (-1, 1):
            RC('perna', 0.18, 3.0, (sx * 1.4, sy * 1.4, 0), m['madeira'], verts=8, g=root, bev=0.05)
    R('deck', (4.4, 4.4, 0.25), (0, 0, 3.1), m['madeira'], r=0.1, g=root)
    R('cabine', (3.2, 3.2, 2.4), (0, 0.2, 3.25 + 1.2), m['cor'], r=0.3, g=root)
    R('faixa', (3.3, 3.3, 0.4), (0, 0.2, 4.1), m['det'], r=0.15, g=root)
    R('janela', (2.4, 0.1, 0.8), (0, -1.42, 4.9), vd, r=0.05, g=root, det=True)
    R('teto', (4.2, 4.2, 0.35), (0, 0.2, 5.75), m['branco'], r=0.15, g=root)
    RC('teto_c', 1.6, 0.7, (0, 0.2, 5.9), m['det'], verts=4, r2=0.2, rot=(0, 0, PI / 4), g=root, bev=0.1)
    for i in range(6):
        o = R('degrau', (1.2, 0.35, 0.12), (0, -2.4 + i * 0.12, 0.4 + i * 0.5), m['madeira'], r=0.04, g=root)
    RC('mastro', 0.06, 2.6, (1.8, -1.8, 3.2), m['branco'], verts=6, g=root, bev=0.02)
    R('bandeira', (0.9, 0.05, 0.6), (2.25, -1.8, 5.4), m['det'], r=0.03, g=root)
    return root


def terreno(nome='terreno_vende', W=14.0, D=18.0):
    root = begin_item(nome, CTX['bcol'])
    m = mats('terr', {'terra': ('#D8B98A', 0.1, 0.95), 'grama': ('#A9D58F', 0.1, 0.9), 'cerca': ('#FFF6E8', 0.03, 0.7),
                      'placa': ('#FFFDF7', 0.02, 0.6), 'letra': ('#E4572E', 0.03, 0.6), 'poste': ('#C99A6A', 0.07, 0.8),
                      'pedra': ('#B9B2A6', 0.1, 0.9), 'faixa': ('#E4572E', 0.03, 0.6)})
    R('chao', (W, D, 0.12), (0, 0, 0.06), m['terra'], r=0.05, g=root)
    rnd = random.Random(5)
    for i in range(16):
        x, y = rnd.uniform(-W / 2 + 1, W / 2 - 1), rnd.uniform(-D / 2 + 1, D / 2 - 1)
        ESF('tufo', 0.35 + rnd.random() * 0.3, (x, y, 0.12), m['grama'], g=root, seg=8, aneis=4, esc=(1.3, 1.1, 0.6), det=True)
    for i in range(5):
        x, y = rnd.uniform(-W / 2 + 1, W / 2 - 1), rnd.uniform(-D / 2 + 1, D / 2 - 1)
        ESF('pedra', 0.3, (x, y, 0.12), m['pedra'], g=root, seg=6, aneis=4, esc=(1.2, 0.9, 0.6), det=True)
    cont = [(-W / 2, -D / 2), (W / 2, -D / 2), (W / 2, D / 2), (-W / 2, D / 2)]
    for i in range(4):
        (x0, y0), (x1, y1) = cont[i], cont[(i + 1) % 4]
        L = math.hypot(x1 - x0, y1 - y0)
        n = int(L / 2.0)
        ang = math.atan2(y1 - y0, x1 - x0)
        for j in range(n):
            t = j / n
            px, py = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            if i == 0 and abs(px) < 1.4:
                continue
            RC('poste', 0.13, 1.3, (px, py, 0.1), m['cerca'], verts=6, g=root, bev=0.04)
            ESF('poste_b', 0.16, (px, py, 1.42), m['cerca'], g=root, seg=6, aneis=3)
        for zz in (0.65, 1.15):
            if i == 0:
                for s in (-1, 1):
                    xs = s * (1.4 + (W / 2 - 1.4) / 2)
                    R('trilho', (W / 2 - 1.4, 0.08, 0.1), (xs, y0, zz), m['cerca'], r=0.04, seg=1, g=root)
            else:
                o = R('trilho', (L, 0.08, 0.1), ((x0 + x1) / 2, (y0 + y1) / 2, zz), m['cerca'], r=0.04, seg=1, g=root)
                o.rotation_euler = (0, 0, ang)
    for s in (-1, 1):
        RC('portao', 0.16, 1.6, (s * 1.4, -D / 2, 0.2), m['faixa'], verts=8, g=root, bev=0.05)
        ESF('portao_b', 0.2, (s * 1.4, -D / 2, 1.85), m['faixa'], g=root, seg=8, aneis=4)
    px, py = W / 2 - 3.6, -D / 2 + 1.8
    for s in (-1, 1):
        RC('placa_p', 0.14, 3.4, (px + s * 1.7, py, 0.1), m['poste'], verts=8, g=root, bev=0.05)
    R('placa', (4.4, 0.2, 2.0), (px, py, 2.6), m['placa'], r=0.2, g=root)
    R('placa_b', (4.65, 0.14, 2.25), (px, py + 0.06, 2.6), m['faixa'], r=0.24, g=root)
    text('letras', 'VENDE-SE', size=0.82, depth=0.05, loc=(px, py - 0.12, 2.28), mat=m['letra'], fnt='sans', parent=root)
    RC('bandeira_m', 0.08, 4.2, (-W / 2 + 0.6, -D / 2 + 0.6, 0.1), m['cerca'], verts=6, g=root, bev=0.03)
    R('bandeira', (1.5, 0.06, 0.95), (-W / 2 + 1.38, -D / 2 + 0.6, 3.75), m['faixa'], r=0.06, g=root)
    for o in root.children:
        if o.name.startswith('letras'):
            alto(o)
    return root


ITENS = [
    ('predio_faixas_amarelo', lambda: predio_faixas('predio_faixas_amarelo', '#F7DC8E', '#F6B26B', andares=7), 5000, 1024),
    ('predio_faixas_menta', lambda: predio_faixas('predio_faixas_menta', '#A8DCC5', '#7FCFB0', vid='#BFE6F2', andares=8, W=10.0, D=9.0, seed=2), 5000, 1024),
    ('predio_faixas_rosa', lambda: predio_faixas('predio_faixas_rosa', '#F5B5C8', '#F6B99A', andares=5, W=12.0, D=10.0, seed=3), 5000, 1024),
    ('predio_artdeco', predio_artdeco, 6000, 1024),
    ('torre_orla', torre_orla, 6000, 1024),
    ('loja_toldo_azul', lambda: loja_toldo('loja_toldo_azul'), 4000, 1024),
    ('loja_toldo_tomate', lambda: loja_toldo('loja_toldo_tomate', cor='#F08A6C', toldo='#E4572E', corpo='#FFF3E2', telha='#C9A06A'), 4000, 1024),
    ('quiosque_orla', quiosque, 3500, 1024),
    ('banca_jornal', banca, 1200, 512),
    ('posto_salva_vidas', posto_salva_vidas, 1500, 512),
    ('terreno_vende', terreno, 2500, 1024),
    ('arvore', arvore, 600, 256),
    ('palmeira', palmeira_item, 900, 256),
]
