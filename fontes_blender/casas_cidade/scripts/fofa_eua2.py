import math
from lib import begin_item, CTX, plain, group
from cfofo import *
from c4 import *


def gable(g, nome, meia, comp, sub, z, mt, mte, mparede, esp=0.24, beiral=0.4, lb=0.3, passo=0.28, y=0.0, tras=True):
    sg = group(nome + '_g', (0, y, 0), parent=g)
    telhado(sg, nome, meia, comp, sub, esp, beiral, mt, z + 0.05, r=0.1, cume=mte, lado_beiral=lb)
    fileiras(sg, nome + '_f', meia, comp, sub, esp, beiral, mte, z + 0.05, passo=passo, alt=0.045, lado_beiral=lb)
    oitao(sg, nome + '_of', meia, sub, -comp / 2, z, mparede, t=0.3)
    if tras:
        oitao_tras(sg, nome + '_ot', meia, sub, comp / 2, z, mparede, t=0.3)
    return sg


def vitoriana():
    root = begin_item('casa_vitoriana', CTX['bcol'])
    m = mats_base('vi')
    am = suave('vi_am', '#F2C45A', 0.07, 2.4)
    am_e = suave('vi_am_e', '#DDAA40', 0.06, 2.4)
    telha = suave('vi_telha', '#7A6A86', 0.08, 2.0)
    telha_e = suave('vi_telha_e', '#655671', 0.06, 2.0)
    porta_c = suave('vi_porta', '#4F7A5C', 0.05, 2.0, 0.5)
    piso_m = suave('vi_piso', '#B98A5E', 0.08, 2.0)
    W, D, z0, H = 7.0, 7.2, 0.8, 5.4
    g = group('corpo_g', (0, 1.2, 0), parent=root)
    R('base', (W + 0.2, D + 0.2, z0), (0, 0, z0 / 2), m['pedra'], r=0.12, g=g)
    R('corpo', (W, D, H), (0, 0, z0 + H / 2), am, r=0.12, g=g)
    ripado(g, 'rip', W, D, z0, z0 + H, am_e, passo=0.28)
    for sx in (-1, 1):
        for sy in (-1, 1):
            R('canto', (0.24, 0.24, H + 0.04), (sx * (W / 2 - 0.07), sy * (D / 2 - 0.07), z0 + H / 2), m['branco'], r=0.07, seg=1, g=g)
    R('cinta', (W + 0.12, D + 0.12, 0.2), (0, 0, z0 + H / 2), m['branco'], r=0.07, seg=1, g=g)
    zt = z0 + H
    sub = 3.0
    gable(g, 'tel', W / 2, D, sub, zt, telha, telha_e, am)
    fg = face('fg', (0, -D / 2 - 0.03, 0), 0, g=g)
    R('faixa_o', (W + 0.15, 0.14, 0.22), (0, -0.06, zt + 0.05), m['branco'], r=0.06, seg=1, g=fg)
    for x in (-0.55, 0.55):
        janela(fg, 'jg', x, zt + 0.45, 0.7, 1.0, m['branco'], m['vidro'], nx=1, ny=2, mol=0.13)
    janela(fg, 'jgo', 0, zt + 2.0, 0.4, 0.3, m['branco'], m['vidro'], arco=True, mol=0.1)
    fr = face('fr', (0, -D / 2, 0), 0, g=g)
    z2 = z0 + H / 2 + 0.25
    porta(fr, 'porta', -1.2, 1.0, 2.25, m['branco'], porta_c, m['ferro'], arco=False, tabuas=3, z0=z0)
    janela(fr, 'jf1', 1.5, z0 + 0.75, 1.5, 1.5, m['branco'], m['vidro'], nx=3, ny=2, mol=0.15)
    janela(fr, 'jf2', -1.9, z2 + 0.4, 0.85, 1.4, m['branco'], m['vidro'], nx=1, ny=2, mol=0.14)
    bw, bd = 2.4, 0.7
    R('bay', (bw, bd, 1.9), (1.3, -bd / 2 + 0.05, z2 + 1.05), am, r=0.1, g=fr)
    R('bay_t', (bw + 0.3, bd + 0.3, 0.22), (1.3, -bd / 2 - 0.05, z2 + 2.1), telha, r=0.08, seg=1, g=fr)
    R('bay_b', (bw + 0.2, bd + 0.2, 0.18), (1.3, -bd / 2, z2 + 0.06), m['branco'], r=0.06, seg=1, g=fr)
    bf = face('bayf', (1.3, -bd + 0.05, 0), 0, g=fr)
    for x in (-0.7, 0.0, 0.7):
        janela(bf, 'jb', x, z2 + 0.45, 0.5, 1.15, m['branco'], m['vidro'], nx=1, ny=2, mol=0.08, prof=0.08)
    for nome, sx in (('esq', -1), ('dir', 1)):
        f = face(nome, (sx * W / 2, 0, 0), sx * PI / 2, g=g)
        for x in (-1.6, 1.6):
            janela(f, 'jl_' + nome, x, z0 + 0.8, 0.85, 1.4, m['branco'], m['vidro'], nx=1, ny=2, mol=0.14)
            janela(f, 'jl2_' + nome, x, z2 + 0.4, 0.85, 1.35, m['branco'], m['vidro'], nx=1, ny=2, mol=0.14)
    tr = face('tras', (0, D / 2, 0), PI, g=g)
    for x in (-1.5, 1.5):
        janela(tr, 'jt', x, z0 + 0.8, 0.85, 1.4, m['branco'], m['vidro'], nx=1, ny=2, mol=0.14)
        janela(tr, 'jt2', x, z2 + 0.4, 0.85, 1.35, m['branco'], m['vidro'], nx=1, ny=2, mol=0.14)
    P = 2.3
    yf = -D / 2 - P
    R('varanda', (W + 0.5, P + 0.1, z0), (0, -D / 2 - P / 2, z0 / 2), m['pedra'], r=0.1, g=g)
    R('piso_v', (W + 0.4, P, 0.1), (0, -D / 2 - P / 2, z0 + 0.02), piso_m, r=0.04, seg=1, g=g)
    hv = 2.3
    xs = (-W / 2 + 0.05, -1.95, -0.45, 1.0, W / 2 - 0.05)
    for x in xs:
        RC('col', 0.13, hv, (x, yf + 0.2, z0 + hv / 2), m['branco'], verts=10, g=g, bev=0.04)
        R('cap', (0.34, 0.34, 0.14), (x, yf + 0.2, z0 + hv - 0.05), m['branco'], r=0.05, seg=1, g=g)
    R('viga', (W + 0.4, 0.22, 0.28), (0, yf + 0.2, z0 + hv + 0.02), m['branco'], r=0.07, seg=1, g=g)
    aba(g, 'teto_v', 0, -D / 2 + 0.1, z0 + hv + 0.75, -D / 2 - P - 0.55, z0 + hv + 0.1, W + 0.7, 0.18, telha, telha_e)
    grade(g, 'gr1', (-W / 2 + 0.1, yf + 0.2), (-1.95, yf + 0.2), z0, 0.85, m['branco'])
    grade(g, 'gr2', (-0.45, yf + 0.2), (W / 2 - 0.1, yf + 0.2), z0, 0.85, m['branco'])
    escada(g, 'deg', -1.2, yf, 1.4, z0, m['branco'], n=3)
    for x in (-3.0, 2.6):
        arbusto(g, 'arb', (x, yf - 0.6, 0.35), 0.5, m['folha'], (m['flor1'], m['flor2']), seed=int(x * 3) + 9)
    RC('poste_cx', 0.06, 1.1, (2.8, yf - 1.6, 0.55), m['tronco'], verts=6, g=g, bev=0.02)
    R('caixa_correio', (0.3, 0.5, 0.3), (2.8, yf - 1.6, 1.2), porta_c, r=0.13, seg=2, g=g)
    return root


def gambrel():
    root = begin_item('casa_gambrel', CTX['bcol'])
    m = mats_base('ga')
    verde = suave('ga_verde', '#8DB38A', 0.07, 2.4)
    verde_e = suave('ga_verde_e', '#759C73', 0.06, 2.4)
    telha = suave('ga_telha', '#6E7F92', 0.08, 2.0)
    telha_e = suave('ga_telha_e', '#5A6A7C', 0.06, 2.0)
    verm = suave('ga_verm', '#C9473A', 0.05, 2.0, 0.5)
    creme = suave('ga_creme', '#F3E2C7', 0.05, 2.5)
    piso_m = suave('ga_piso', '#B98A5E', 0.08, 2.0)
    W, D, z0, H = 6.8, 7.4, 1.0, 2.9
    g = group('corpo_g', (0, 1.0, 0), parent=root)
    R('base', (W + 0.2, D + 0.2, z0), (0, 0, z0 / 2), m['pedra'], r=0.12, g=g)
    R('corpo', (W, D, H), (0, 0, z0 + H / 2), verde, r=0.12, g=g)
    ripado(g, 'rip', W, D, z0, z0 + H, verde_e, passo=0.24)
    zt = z0 + H
    hx = W / 2 + 0.05
    q = (W / 2 * 0.6, 2.5)
    t = (0, 3.6)
    pts_m = [(-hx, 0), (-q[0], q[1]), (0, t[1]), (q[0], q[1]), (hx, 0)]
    R('cinta', (W + 0.15, D + 0.15, 0.22), (0, 0, zt), creme, r=0.07, seg=1, g=g)
    for y0, y1 in ((-D / 2 - 0.03, -D / 2 + 0.3), (D / 2 - 0.3, D / 2 + 0.03)):
        perfil_parede(g, 'empena', pts_m, y0, y1, zt, verde)
    L = D + 0.7
    for (a, b, e0, e1) in (((-hx, 0), (-q[0], q[1]), 0.5, 0.0), ((-q[0], q[1]), (0, t[1]), 0.0, 0.05), ((0, t[1]), (q[0], q[1]), 0.05, 0.0), ((q[0], q[1]), (hx, 0), 0.0, 0.5)):
        laje(g, 'tel', (a[0], a[1] + zt), (b[0], b[1] + zt), L, 0.24, telha, r=0.09, e0=e0, e1=e1, seg=1)
        listras(g, 'tel_l', (a[0], a[1] + zt), (b[0], b[1] + zt), L, telha_e, passo=0.27, esp=0.24)
    RC('cume', 0.14, L + 0.1, (0, 0, zt + t[1] + 0.2), telha_e, verts=10, rot=(PI / 2, 0, 0), g=g)
    fg = face('fg', (0, -D / 2 - 0.03, 0), 0, g=g)
    for x in (-1.0, 1.0):
        janela(fg, 'jg', x, zt + 0.5, 0.8, 1.2, creme, m['vidro'], nx=1, ny=2, mol=0.14)
    janela(fg, 'jgo', 0, zt + 2.55, 0.5, 0.25, creme, m['vidro'], arco=True, mol=0.1)
    fr = face('fr', (0, -D / 2, 0), 0, g=g)
    porta(fr, 'porta', 1.2, 1.0, 2.2, creme, verm, m['ferro'], arco=False, tabuas=3, z0=z0)
    janela(fr, 'jf', -1.5, z0 + 0.75, 1.4, 1.4, creme, m['vidro'], nx=3, ny=2, mol=0.15)
    for nome, sx in (('esq', -1), ('dir', 1)):
        f = face(nome, (sx * W / 2, 0, 0), sx * PI / 2, g=g)
        for x in (-1.8, 1.8):
            janela(f, 'jl_' + nome, x, z0 + 0.8, 0.85, 1.35, creme, m['vidro'], nx=1, ny=2, mol=0.14)
    tr = face('tras', (0, D / 2, 0), PI, g=g)
    for x in (-1.5, 1.5):
        janela(tr, 'jt', x, z0 + 0.8, 0.85, 1.35, creme, m['vidro'], nx=1, ny=2, mol=0.14)
    P = 1.9
    xc = 1.2
    pw = 3.2
    yf = -D / 2 - P
    R('varanda', (pw + 0.2, P + 0.1, z0), (xc, -D / 2 - P / 2, z0 / 2), m['pedra'], r=0.1, g=g)
    R('piso_v', (pw + 0.1, P, 0.1), (xc, -D / 2 - P / 2, z0 + 0.02), piso_m, r=0.04, seg=1, g=g)
    hv = 2.2
    for x in (xc - pw / 2 + 0.15, xc + pw / 2 - 0.15):
        RC('col', 0.12, hv, (x, yf + 0.18, z0 + hv / 2), creme, verts=10, g=g, bev=0.04)
    R('viga', (pw + 0.2, 0.2, 0.26), (xc, yf + 0.18, z0 + hv + 0.02), creme, r=0.07, seg=1, g=g)
    aba(g, 'teto_v', xc, -D / 2 + 0.05, z0 + hv + 0.65, -D / 2 - P - 0.4, z0 + hv + 0.08, pw + 0.6, 0.18, telha, telha_e)
    grade(g, 'gr', (xc - pw / 2 + 0.15, yf + 0.18), (xc - pw / 2 + 0.15, -D / 2), z0, 0.85, verm)
    grade(g, 'gr2', (xc - pw / 2 + 0.15, yf + 0.18), (xc - 0.6, yf + 0.18), z0, 0.85, verm)
    escada(g, 'deg', xc + 0.6, yf, 1.3, z0, m['pedra'], n=4, passo=0.32)
    for s in (-1, 1):
        x = xc + 0.6 + s * 0.7
        aba(g, 'corr_' + str(s), x, yf, z0 + 0.85, yf - 1.28, z0 * 0.25 + 0.85, 0.08, 0.09, verm)
        RC('corr_p', 0.05, 0.9, (x, yf - 1.2, z0 * 0.25 + 0.45), verm, verts=6, g=g, bev=0.02)
    arbusto(g, 'arb', (-2.0, -D / 2 - 0.8, 0.5), 0.9, m['folha_e'], None, esc=(1.2, 0.8, 0.9))
    arbusto(g, 'arb2', (3.4, -D / 2 - 0.6, 0.4), 0.5, m['folha'], (m['flor1'],), seed=4)
    return root


def suburbio():
    root = begin_item('casa_suburbio', CTX['bcol'])
    m = mats_base('su')
    br = suave('su_br', '#FBF7F0', 0.04, 3.0, 0.6)
    br_e = suave('su_br_e', '#E9E2D6', 0.05, 3.0, 0.6)
    telha = suave('su_telha', '#8A6A55', 0.08, 2.0)
    telha_e = suave('su_telha_e', '#735743', 0.06, 2.0)
    preto = suave('su_preto', '#3B3F46', 0.05, 2.0, 0.5)
    asfalto = suave('su_conc', '#D8D3CB', 0.05, 2.0, 0.9)
    madeira_m = suave('su_mad', '#B98A5E', 0.08, 2.0)
    D, z0, H = 7.0, 0.35, 2.9
    g = group('corpo_g', (0, 1.5, 0), parent=root)
    blocos = (('esq', -3.95, 4.1, 2.4, 0.0), ('gar', 2.6, 5.6, 2.9, 0.0))
    for nome, xc, w, sub, yo in blocos:
        b = group(nome, (xc, yo, 0), parent=g)
        R('base', (w + 0.15, D + 0.15, z0), (0, 0, z0 / 2), m['pedra'], r=0.08, g=b)
        R('corpo', (w, D, H), (0, 0, z0 + H / 2), br, r=0.1, g=b)
        gable(b, 'tel', w / 2, D, sub, z0 + H, telha, telha_e, br, beiral=0.35)
        fg = face('fg', (0, -D / 2 - 0.03, 0), 0, g=b)
        ripas(fg, 'rv', -w / 2 + 0.3, w / 2 - 0.3, z0 + H + 0.2, z0 + H + sub * 0.75, br_e, passo=0.32, vertical=True, larg=0.07)
        R('faixa', (w + 0.15, 0.14, 0.2), (0, -0.06, z0 + H + 0.05), br, r=0.06, seg=1, g=fg)
        janela(fg, 'jg', 0, z0 + H + 0.45, 0.75, 1.1, br, m['vidro'], nx=2, ny=2, mol=0.12, venez=preto)
        fr = face('fr', (0, -D / 2, 0), 0, g=b)
        ripas(fr, 'rvf', -w / 2 + 0.3, w / 2 - 0.3, z0 + 0.1, z0 + H - 0.1, br_e, passo=0.4, vertical=True, larg=0.07)
        tr = face('tr', (0, D / 2, 0), PI, g=b)
        janela(tr, 'jt', 0, z0 + 0.8, 1.2, 1.3, br, m['vidro'], nx=2, ny=2, mol=0.12)
    fe = face('fe', (-3.95, -D / 2, 0), 0, g=g)
    janela(fe, 'jfe', 0, z0 + 0.75, 1.3, 1.45, br, m['vidro'], nx=2, ny=2, mol=0.13, venez=preto)
    fga = face('fga', (2.6, -D / 2, 0), 0, g=g)
    gw, gh = 4.3, 2.3
    R('gar_mol', (gw + 0.3, 0.14, gh + 0.15), (0, -0.05, z0 + gh / 2 + 0.07), br, r=0.06, seg=1, g=fga)
    R('gar_p', (gw, 0.06, gh), (0, -0.13, z0 + gh / 2), br_e, r=0.04, seg=1, g=fga)
    for k in range(1, 4):
        R('gar_l', (gw - 0.1, 0.03, 0.04), (0, -0.17, z0 + k * gh / 4), br, r=0.01, seg=1, g=fga, det=True)
    for i in range(8):
        R('gar_v', (0.32, 0.03, 0.2), (-gw / 2 + 0.35 + i * (gw - 0.7) / 7, -0.18, z0 + gh - 0.3), m['vidro'], r=0.03, seg=1, g=fga, det=True)
    for s in (-1, 1):
        RC('luz', 0.09, 0.3, (s * (gw / 2 + 0.4), -0.15, z0 + 1.9), preto, verts=8, g=fga, bev=0.03)
    mw, md = 2.0, D - 1.6
    mg = group('meio', (-0.9, 0.8, 0), parent=g)
    R('base', (mw + 0.4, md, z0), (0, 0, z0 / 2), m['pedra'], r=0.08, g=mg)
    R('corpo', (mw + 0.4, md, H), (0, 0, z0 + H / 2), br, r=0.1, g=mg)
    fm = face('fm', (0, -md / 2, 0), 0, g=mg)
    porta(fm, 'porta', 0, 0.95, 2.2, br, preto, m['ferro'], arco=False, tabuas=2, z0=z0)
    tm = group('tm', (0, 0, 0), (0, 0, PI / 2), parent=mg)
    for s in (-1, 1):
        laje(tm, 'tmeio', (s * (md / 2 + 0.5), z0 + H), (0, z0 + H + 1.3), mw + 0.6, 0.22, telha, r=0.08, seg=1)
    P = 1.6
    yp = 0.8 - md / 2 - P / 2
    R('piso_p', (mw + 0.4, P, z0 + 0.05), (-0.9, yp, (z0 + 0.05) / 2), asfalto, r=0.05, seg=1, g=g)
    for s in (-1, 1):
        R('col', (0.18, 0.18, H), (-0.9 + s * (mw / 2), yp - P / 2 + 0.15, z0 + H / 2), br, r=0.05, seg=1, g=g)
    aba(g, 'teto_p', -0.9, 0.8 - md / 2 - 0.2, z0 + H + 0.45, yp - P / 2 - 0.35, z0 + H - 0.05, mw + 0.5, 0.18, telha, telha_e)
    R('entrada', (5.4, 7.0, 0.06), (2.6, -D / 2 - 3.5, 0.03), asfalto, r=0.03, seg=1, g=g)
    R('calcada', (1.0, 3.2, 0.06), (-0.9, -D / 2 - 1.6, 0.03), asfalto, r=0.03, seg=1, g=g)
    for x in (-5.3, -4.1, -2.7):
        arbusto(g, 'arb', (x, -D / 2 - 0.45, 0.25), 0.33, m['folha'], (m['flor2'],), seed=int(-x * 5))
    return root


def toronto():
    root = begin_item('casa_toronto', CTX['bcol'])
    m = mats_base('to')
    tij = suave('to_tij', '#C0583F', 0.08, 2.6)
    junta = suave('to_junta', '#E3C9B4', 0.05, 2.0)
    pedra_c = suave('to_pedrac', '#E8DCC6', 0.05, 2.0)
    ard = suave('to_ard', '#6D7480', 0.07, 2.0)
    ard_e = suave('to_ard_e', '#5A606B', 0.06, 2.0)
    escuro = suave('to_esc', '#3C4148', 0.05, 2.0, 0.5)
    porta_c = suave('to_porta', '#2F5D50', 0.05, 2.0, 0.5)
    W, D, z0, H = 6.2, 8.0, 0.9, 5.6
    g = group('corpo_g', (0, 1.0, 0), parent=root)
    R('base', (W + 0.2, D + 0.2, z0), (0, 0, z0 / 2), m['pedra'], r=0.1, g=g)
    R('corpo', (W, D, H), (0, 0, z0 + H / 2), tij, r=0.1, g=g)
    ripado(g, 'jun', W, D, z0, z0 + H, junta, passo=0.17, larg=0.025)
    zt = z0 + H
    sub = 3.4
    gable(g, 'tel', W / 2, D, sub, zt, ard, ard_e, tij, beiral=0.35, passo=0.25)
    fg = face('fg', (0, -D / 2 - 0.03, 0), 0, g=g)
    R('faixa_o', (W + 0.1, 0.14, 0.2), (0, -0.06, zt + 0.05), pedra_c, r=0.06, seg=1, g=fg)
    janela(fg, 'jg', 0, zt + 0.5, 0.8, 1.3, escuro, m['vidro'], nx=1, ny=2, mol=0.13, arco=True)
    for s in (-1, 1):
        laje(fg, 'barge', (s * (W / 2 + 0.2), zt - 0.05), (0, zt + sub + 0.1), 0.12, 0.12, pedra_c, r=0.04, seg=1, y=-0.05)
    fr = face('fr', (0, -D / 2, 0), 0, g=g)
    z2 = z0 + H / 2 + 0.2
    R('cinta', (W + 0.12, 0.12, 0.18), (0, -0.04, z2 - 0.1), pedra_c, r=0.05, seg=1, g=fr)
    porta(fr, 'porta', -1.6, 1.0, 2.3, escuro, porta_c, m['ferro'], arco=False, tabuas=2, z0=z0)
    for x, w in ((-1.6, 0.9), (1.2, 0.9)):
        janela(fr, 'jf2', x, z2 + 0.35, w, 1.5, escuro, m['vidro'], nx=1, ny=2, mol=0.12)
        R('verga', (w + 0.5, 0.12, 0.22), (x, -0.12, z2 + 2.05), pedra_c, r=0.05, seg=1, g=fr, det=True)
    bw, bd = 2.6, 0.75
    R('bay', (bw, bd, 2.3), (1.3, -bd / 2 + 0.05, z0 + 1.15), tij, r=0.1, g=fr)
    R('bay_t', (bw + 0.3, bd + 0.3, 0.2), (1.3, -bd / 2 - 0.05, z0 + 2.4), escuro, r=0.07, seg=1, g=fr)
    bf = face('bayf', (1.3, -bd + 0.05, 0), 0, g=fr)
    for x in (-0.75, 0.0, 0.75):
        janela(bf, 'jb', x, z0 + 0.6, 0.55, 1.4, escuro, m['vidro'], nx=1, ny=2, mol=0.08, prof=0.08)
    for nome, sx in (('esq', -1), ('dir', 1)):
        f = face(nome, (sx * W / 2, 0, 0), sx * PI / 2, g=g)
        for x in (-2.2, 0.2, 2.4):
            janela(f, 'jl_' + nome, x, z0 + 0.8, 0.8, 1.4, escuro, m['vidro'], nx=1, ny=2, mol=0.12)
            janela(f, 'jl2_' + nome, x, z2 + 0.35, 0.8, 1.35, escuro, m['vidro'], nx=1, ny=2, mol=0.12)
        if sx < 0:
            chamine(g, 'cham', sx * (W / 2 - 0.2), 2.4, zt - 0.3, 3.0, 0.7, tij, pedra_c)
    tr = face('tras', (0, D / 2, 0), PI, g=g)
    for x in (-1.4, 1.4):
        janela(tr, 'jt', x, z0 + 0.8, 0.85, 1.4, escuro, m['vidro'], nx=1, ny=2, mol=0.12)
        janela(tr, 'jt2', x, z2 + 0.35, 0.85, 1.35, escuro, m['vidro'], nx=1, ny=2, mol=0.12)
    P = 1.9
    xc, pw = -1.6, 2.6
    yf = -D / 2 - P
    R('varanda', (pw + 0.2, P + 0.1, z0), (xc, -D / 2 - P / 2, z0 / 2), m['pedra'], r=0.1, g=g)
    hv = 2.4
    for x in (xc - pw / 2 + 0.15, xc + pw / 2 - 0.15):
        R('col', (0.22, 0.22, hv), (x, yf + 0.18, z0 + hv / 2), escuro, r=0.05, seg=1, g=g)
        R('col_t', (0.22, 0.22, hv), (x, -D / 2 - 0.1, z0 + hv / 2), escuro, r=0.05, seg=1, g=g)
    pg = group('pg', (xc, -D / 2 - P / 2 - 0.1, 0), parent=g)
    R('viga', (pw + 0.3, P + 0.3, 0.3), (0, 0, z0 + hv + 0.1), escuro, r=0.07, seg=1, g=pg)
    gable(pg, 'ptel', pw / 2 + 0.15, P + 0.3, 1.0, z0 + hv + 0.25, ard, ard_e, escuro, beiral=0.15, lb=0.1, tras=False)
    grade(g, 'gr', (xc - pw / 2 + 0.15, yf + 0.18), (xc - 0.6, yf + 0.18), z0, 0.8, escuro)
    escada(g, 'deg', xc + 0.4, yf, 1.2, z0, m['pedra'], n=3)
    grade(g, 'cerca_f', (-W / 2, yf - 1.6), (W / 2, yf - 1.6), 0, 0.75, escuro, passo=0.2)
    for x in (-2.8, 2.7, 0.6):
        RC('pinheiro', 0.5, 2.4, (x, yf - 0.8, 1.2), m['folha_e'], verts=10, r2=0.05, g=g, bev=0.05)
    return root


def cerquinha():
    root = begin_item('casa_cerquinha', CTX['bcol'])
    m = mats_base('ce')
    br = suave('ce_br', '#FBF7F0', 0.04, 3.0, 0.6)
    br_e = suave('ce_br_e', '#E5DDD0', 0.05, 3.0, 0.6)
    telha = suave('ce_telha', '#5D6470', 0.08, 2.0)
    telha_e = suave('ce_telha_e', '#4C525D', 0.06, 2.0)
    azul = suave('ce_azul', '#3E5E8C', 0.05, 2.0, 0.5)
    porta_c = suave('ce_porta', '#9AA5AE', 0.05, 2.0, 0.6)
    piso_m = suave('ce_piso', '#A9A39A', 0.06, 2.0)
    W, D, z0, H = 6.0, 7.0, 0.6, 2.8
    g = group('corpo_g', (0, 1.0, 0), parent=root)
    R('base', (W + 0.2, D + 0.2, z0), (0, 0, z0 / 2), m['pedra'], r=0.1, g=g)
    R('corpo', (W, D, H), (0, 0, z0 + H / 2), br, r=0.1, g=g)
    ripado(g, 'rip', W, D, z0, z0 + H, br_e, passo=0.26)
    zt = z0 + H
    sub = 3.0
    gable(g, 'tel', W / 2, D, sub, zt, telha, telha_e, br, beiral=0.4)
    fg = face('fg', (0, -D / 2 - 0.03, 0), 0, g=g)
    for k in range(7):
        zz = zt + 0.35 + k * 0.3
        half = (W / 2) * (1 - (zz - zt) / sub) - 0.3
        n = int(2 * half / 0.24)
        for i in range(n + 1):
            x = -half + i * 2 * half / max(n, 1)
            RC('esc', 0.12, 0.04, (x, -0.04, zz), br_e, verts=8, rot=(PI / 2, 0, 0), g=fg, det=True, bev=0.01)
    janela(fg, 'jg', 0, zt + 0.5, 0.85, 1.15, br, m['vidro'], nx=2, ny=2, mol=0.12, venez=azul)
    fr = face('fr', (0, -D / 2, 0), 0, g=g)
    porta(fr, 'porta', -1.0, 0.95, 2.15, br, porta_c, m['ferro'], arco=False, tabuas=3, z0=z0)
    janela(fr, 'jf', 1.3, z0 + 0.7, 1.0, 1.4, br, m['vidro'], nx=2, ny=2, mol=0.12, venez=azul)
    for nome, sx in (('esq', -1), ('dir', 1)):
        f = face(nome, (sx * W / 2, 0, 0), sx * PI / 2, g=g)
        for x in (-1.6, 1.6):
            janela(f, 'jl_' + nome, x, z0 + 0.75, 0.8, 1.3, br, m['vidro'], nx=2, ny=2, mol=0.12, venez=azul)
    tr = face('tras', (0, D / 2, 0), PI, g=g)
    janela(tr, 'jt', 0, z0 + 0.75, 1.0, 1.3, br, m['vidro'], nx=2, ny=2, mol=0.12)
    P = 1.8
    yf = -D / 2 - P
    R('varanda', (W + 0.2, P + 0.1, z0), (0, -D / 2 - P / 2, z0 / 2), m['pedra'], r=0.1, g=g)
    R('piso_v', (W + 0.1, P, 0.1), (0, -D / 2 - P / 2, z0 + 0.02), piso_m, r=0.04, seg=1, g=g)
    hv = 2.15
    for x in (-W / 2 + 0.15, 0.1, W / 2 - 0.15):
        RC('col', 0.09, hv, (x, yf + 0.18, z0 + hv / 2), br, verts=8, g=g, bev=0.03)
        for zz in (0.5, 1.2, 1.7):
            ESF('torn', 0.14, (x, yf + 0.18, z0 + zz), br, g=g, seg=8, aneis=4, esc=(1, 1, 0.7))
    aba(g, 'teto_v', 0, -D / 2 + 0.05, z0 + hv + 0.6, -D / 2 - P - 0.4, z0 + hv + 0.05, W + 0.6, 0.16, telha, telha_e)
    R('viga', (W + 0.3, 0.16, 0.2), (0, yf + 0.18, z0 + hv + 0.02), br, r=0.05, seg=1, g=g)
    R('banco', (1.4, 0.4, 0.1), (1.6, -D / 2 - 0.5, z0 + 0.5), azul, r=0.04, seg=1, g=g)
    R('banco_c', (1.4, 0.08, 0.5), (1.6, -D / 2 - 0.3, z0 + 0.8), azul, r=0.03, seg=1, g=g)
    escada(g, 'deg', -1.0, yf, 1.3, z0, m['pedra'], n=2)
    yc = yf - 2.6
    cerca(g, 'cerca_e', (-W / 2 - 0.5, yc), (-1.6, yc), br)
    cerca(g, 'cerca_d', (-0.4, yc), (W / 2 + 0.5, yc), br)
    R('caminho', (1.0, 2.6, 0.05), (-1.0, yf - 1.3, 0.025), piso_m, r=0.03, seg=1, g=g)
    arbusto(g, 'arb', (2.2, yf - 0.8, 0.4), 0.55, m['folha'], (m['flor1'], m['flor2']), seed=3)
    arbusto(g, 'arb2', (-2.4, yf - 0.8, 0.35), 0.45, m['folha'], (m['flor3'],), seed=7)
    return root


def craftsman():
    root = begin_item('casa_craftsman', CTX['bcol'])
    m = mats_base('cr')
    tel_m = suave('cr_tel', '#C5674A', 0.07, 2.4)
    tel_e = suave('cr_tel_e', '#AD573D', 0.06, 2.4)
    telha = suave('cr_telha', '#7A4E3C', 0.08, 2.0)
    telha_e = suave('cr_telha_e', '#653F30', 0.06, 2.0)
    creme = suave('cr_creme', '#F3E2C7', 0.05, 2.5)
    pedra = suave('cr_pedra', '#B8A992', 0.09, 1.4, 0.9)
    porta_c = suave('cr_porta', '#7A5236', 0.05, 2.0, 0.5)
    piso_m = suave('cr_piso', '#B98A5E', 0.08, 2.0)
    W, D, z0, H = 7.6, 8.0, 1.0, 2.9
    g = group('corpo_g', (0, 1.3, 0), parent=root)
    R('base', (W + 0.2, D + 0.2, z0), (0, 0, z0 / 2), pedra, r=0.1, g=g)
    R('corpo', (W, D, H), (0, 0, z0 + H / 2), tel_m, r=0.1, g=g)
    ripado(g, 'rip', W, D, z0, z0 + H, tel_e, passo=0.22)
    zt = z0 + H
    sub = 3.0
    gable(g, 'tel', W / 2, D, sub, zt, telha, telha_e, tel_m, beiral=0.8, lb=0.6)
    fg = face('fg', (0, -D / 2 - 0.03, 0), 0, g=g)
    ripas(fg, 'rg', -2.6, 2.6, zt + 0.2, zt + 2.2, tel_e, passo=0.22, vertical=False, larg=0.05)
    for x in (-0.6, 0.6):
        janela(fg, 'jg', x, zt + 0.5, 0.75, 1.0, creme, m['vidro'], nx=1, ny=2, mol=0.12)
    for s in (-1, 1):
        for k in (0.35, 0.7):
            x = s * (W / 2 + 0.6) * (1 - k)
            R('mao_f', (0.14, 0.6, 0.14), (x, -0.2, zt + sub * k - 0.05), creme, r=0.04, seg=1, g=fg, det=True)
    fr = face('fr', (0, -D / 2, 0), 0, g=g)
    porta(fr, 'porta', 0.4, 1.0, 2.2, creme, porta_c, m['ferro'], arco=False, tabuas=3, z0=z0)
    janela(fr, 'jf', -2.0, z0 + 0.7, 1.6, 1.4, creme, m['vidro'], nx=3, ny=2, mol=0.14)
    janela(fr, 'jf2', 2.4, z0 + 0.7, 1.2, 1.4, creme, m['vidro'], nx=2, ny=2, mol=0.14)
    for nome, sx in (('esq', -1), ('dir', 1)):
        f = face(nome, (sx * W / 2, 0, 0), sx * PI / 2, g=g)
        for x in (-2.0, 0.4, 2.6):
            janela(f, 'jl_' + nome, x, z0 + 0.8, 0.8, 1.3, creme, m['vidro'], nx=1, ny=2, mol=0.12)
    tr = face('tras', (0, D / 2, 0), PI, g=g)
    for x in (-1.8, 1.8):
        janela(tr, 'jt', x, z0 + 0.8, 0.9, 1.3, creme, m['vidro'], nx=2, ny=2, mol=0.12)
    chamine(g, 'cham', W / 2 - 0.1, 1.5, z0 + 0.5, H + 2.6, 0.8, pedra, creme)
    P = 2.4
    yf = -D / 2 - P
    R('varanda', (W + 0.3, P + 0.1, z0), (0, -D / 2 - P / 2, z0 / 2), pedra, r=0.1, g=g)
    R('piso_v', (W + 0.2, P, 0.1), (0, -D / 2 - P / 2, z0 + 0.02), piso_m, r=0.04, seg=1, g=g)
    hp, hc = 1.1, 1.3
    xs = (-W / 2 + 0.3, -0.9, 1.7, W / 2 - 0.3)
    for x in xs:
        R('pilar', (0.62, 0.62, hp), (x, yf + 0.35, z0 + hp / 2), pedra, r=0.08, seg=1, g=g)
        RC('coluna', 0.22, hc, (x, yf + 0.35, z0 + hp + hc / 2), tel_m, verts=4, r2=0.15, g=g, bev=0.03, rot=(0, 0, PI / 4))
    zv = z0 + hp + hc
    R('viga', (W + 0.5, 0.36, 0.42), (0, yf + 0.35, zv + 0.2), tel_m, r=0.08, seg=1, g=g)
    for i in range(len(xs) - 1):
        a, b = xs[i] + 0.25, xs[i + 1] - 0.25
        w = b - a
        pts = [(-w / 2, 0.0), (w / 2, 0.0), (w / 2, -0.45)] + [(w / 2 * math.cos(t), -0.45 + 0.3 * math.sin(t)) for t in [k * PI / 8 for k in range(1, 8)]] + [(-w / 2, -0.45)]
        PERFIL('arco', pts, 0.3, ((a + b) / 2, yf + 0.5, zv), tel_m, g=g, bev=0.03)
    aba(g, 'teto_v', 0, -D / 2 + 0.05, zv + 1.1, -D / 2 - P - 0.6, zv + 0.35, W + 0.9, 0.2, telha, telha_e)
    grade(g, 'gr', (xs[0] + 0.3, yf + 0.35), (xs[1] - 0.3, yf + 0.35), z0, 0.8, creme)
    grade(g, 'gr2', (xs[2] + 0.3, yf + 0.35), (xs[3] - 0.3, yf + 0.35), z0, 0.8, creme)
    escada(g, 'deg', 0.4, yf, 2.0, z0, pedra, n=4, passo=0.34)
    for s in (-1, 1):
        R('mureta', (0.5, 1.4, z0 * 0.7), (0.4 + s * 1.2, yf - 0.7, z0 * 0.35), pedra, r=0.08, seg=1, g=g)
    arbusto(g, 'arb', (-2.6, yf - 0.6, 0.4), 0.6, m['folha'], (m['flor1'],), seed=2)
    arbusto(g, 'arb2', (2.9, yf - 0.6, 0.4), 0.6, m['folha_e'], None)
    return root


ITENS = [('casa_vitoriana', vitoriana, 5000, 1024), ('casa_gambrel', gambrel, 5000, 1024), ('casa_suburbio', suburbio, 5000, 1024),
         ('casa_toronto', toronto, 5000, 1024), ('casa_cerquinha', cerquinha, 5000, 1024), ('casa_craftsman', craftsman, 5000, 1024)]
