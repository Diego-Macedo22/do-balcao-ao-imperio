import math
from lib import begin_item, CTX, plain, group
from cfofo import *


def fiadas(g, nome, x0, x1, z0, z1, mat, passo=0.2, y=0.0, junta=0.5):
    n = int((z1 - z0) / passo)
    dz = (z1 - z0) / n
    for k in range(1, n):
        R(nome, (x1 - x0, 0.02, 0.03), ((x0 + x1) / 2, y - 0.005, z0 + k * dz), mat, r=0.008, seg=1, g=g, det=True)
    for k in range(n):
        off = junta / 2 if k % 2 else 0.0
        x = x0 + off + junta
        while x < x1 - 0.1:
            R(nome + '_j', (0.03, 0.02, dz), (x, y - 0.005, z0 + (k + 0.5) * dz), mat, r=0.008, seg=1, g=g, det=True)
            x += junta


def grades(g, nome, x, z0, w, h, mat, y, passo=0.22):
    nx = max(2, int(w / passo))
    nz = max(2, int(h / passo))
    for i in range(nx + 1):
        R(nome + '_v', (0.05, 0.05, h), (x - w / 2 + i * w / nx, y, z0 + h / 2), mat, r=0.015, seg=1, g=g, det=True)
    for j in range(nz + 1):
        R(nome + '_h', (w, 0.05, 0.05), (x, y, z0 + j * h / nz), mat, r=0.015, seg=1, g=g, det=True)


def palmeira(g, nome, x, y, h, tronco, folha, seed=1):
    RC(nome + '_tr', 0.18, h, (x, y, h / 2), tronco, verts=8, r2=0.12, g=g, bev=0.05)
    for k in range(1, 5):
        RC(nome + '_anel', 0.17 - 0.05 * k / 5, 0.08, (x, y, h * k / 5), tronco, verts=8, g=g, det=True, bev=0.03)
    n = 7
    for i in range(n):
        a = i * 2 * PI / n + seed * 0.3
        L = 1.3
        ESF(nome + '_f', 1.0, (x + math.cos(a) * L * 0.7, y + math.sin(a) * L * 0.7, h - 0.05), folha, g=g, seg=8, aneis=5, esc=(L, 0.3, 0.07), rot=(0, 0.38, a))


def tufo(g, nome, x, y, tronco, folha, flor):
    RC(nome + '_tr', 0.16, 1.0, (x, y, 0.5), tronco, verts=8, r2=0.12, g=g, bev=0.05)
    for i in range(9):
        a = i * 2 * PI / 9
        ESF(nome + '_f', 1.0, (x + math.cos(a) * 0.35, y + math.sin(a) * 0.35, 1.35), folha, g=g, seg=6, aneis=4, esc=(0.65, 0.09, 0.09), rot=(0, -0.9, a))
    ESF(nome + '_c', 0.3, (x, y, 1.2), folha, g=g, seg=8, aneis=5)


def africana():
    root = begin_item('casa_africana', CTX['bcol'])
    tijolo = suave('af_tijolo', '#D9824F', 0.1, 2.2, 0.85)
    tijolo_e = suave('af_tijolo_e', '#C47E44', 0.07, 2.2)
    rejunte = plain('af_rejunte', '#F3E2C7', 0.8)
    creme = suave('af_creme', '#F3E2C7', 0.05, 2.6, 0.8)
    creme_e = suave('af_creme_e', '#E6CFA9', 0.05, 2.6)
    telha = suave('af_telha', '#D0603F', 0.09, 2.0)
    telha_e = suave('af_telha_e', '#AE4B30', 0.07, 2.0)
    laranja = suave('af_laranja', '#F29E2E', 0.05, 2.0, 0.5)
    piso = suave('af_piso', '#E8C7A0', 0.08, 1.6, 0.9)
    piso_e = suave('af_piso_e', '#D7A884', 0.08, 1.6, 0.9)
    vidro = plain('af_vidro', '#3E5560', 0.2)
    solar = plain('af_solar', '#2F4F7A', 0.25)
    prata = plain('af_prata', '#D9DCE0', 0.35)
    tronco = suave('af_tronco', '#9C7A58', 0.1, 2.0)
    folha = suave('af_folha', '#6FAE5E', 0.08, 2.5)
    folha2 = suave('af_folha2', '#8DBF7A', 0.08, 2.5)
    lavanda = plain('af_lavanda', '#B79BD9', 0.6)
    flor = plain('af_flor', '#FFD166', 0.6)
    lamp = plain('af_lamp', '#FFF3E2', 0.4)
    madeira_p = suave('af_porta', '#9A6440', 0.08, 2.0)
    W, D, H = 8.8, 6.0, 2.9
    z0 = 0.3
    yc = 0.8
    g = group('casa_g', (0, yc, 0), parent=root)
    R('piso', (W + 1.2, D + 3.6, 0.12), (0, -1.0, 0.06), piso, r=0.05, seg=1, g=g)
    for k in range(5):
        R('faixa_piso', (W + 1.1, 0.25, 0.02), (0, -D / 2 - 0.6 - k * 0.55, 0.12), piso_e, r=0.01, seg=1, g=g, det=True)
    R('base', (W + 0.2, D + 0.2, z0), (0, 0, z0 / 2), tijolo_e, r=0.1, g=g)
    R('corpo', (W, D, H), (0, 0, z0 + H / 2), tijolo, r=0.12, g=g)
    zt = z0 + H
    R('beiral', (W + 0.3, D + 0.3, 0.3), (0, 0, zt - 0.08), creme, r=0.08, seg=1, g=g)
    sub = 1.55
    rg = group('telhado_g', (0, 0, 0), (0, 0, PI / 2), parent=g)
    telhado(rg, 'telhado', D / 2, W, sub, 0.22, 0.55, telha, zt + 0.05, r=0.1, cume=telha_e, lado_beiral=0.4)
    canais(rg, 'canal', D / 2, W, sub, 0.22, 0.55, telha_e, zt + 0.05, passo=0.32, lado_beiral=0.4)
    oitao(rg, 'oitao_a', D / 2, sub, -W / 2, zt, creme, t=0.3)
    oitao_tras(rg, 'oitao_b', D / 2, sub, W / 2, zt, creme, t=0.3)
    xa, Wa, Pa = -1.6, 4.6, 2.0
    ya = -D / 2 - Pa / 2 + 0.3
    R('ala_base', (Wa + 0.2, Pa + 0.6, z0), (xa, ya, z0 / 2), tijolo_e, r=0.1, g=g)
    R('ala', (Wa, Pa + 0.6, H), (xa, ya, z0 + H / 2), tijolo, r=0.12, g=g)
    R('ala_beiral', (Wa + 0.3, Pa + 0.7, 0.3), (xa, ya - 0.05, zt - 0.08), creme, r=0.08, seg=1, g=g)
    ag = group('ala_tg', (xa, -D / 2 - Pa + (Pa + 2.0) / 2, 0), parent=g)
    suba = 1.4
    telhado(ag, 'telhado_a', Wa / 2, Pa + 2.0, suba, 0.22, 0.5, telha, zt + 0.05, r=0.1, cume=telha_e, lado_beiral=0.3)
    canais(ag, 'canal_a', Wa / 2, Pa + 2.0, suba, 0.22, 0.5, telha_e, zt + 0.05, passo=0.32, lado_beiral=0.3)
    oitao(ag, 'oitao_ala', Wa / 2, suba, -(Pa + 2.0) / 2, zt, creme, t=0.3)
    fg = face('ala_gf', (xa, -D / 2 - Pa - 0.03, 0), 0, g=g)
    ripas(fg, 'ripa_g', -Wa / 2 + 0.4, Wa / 2 - 0.4, zt + 0.15, zt + 1.2, creme_e, passo=0.28, larg=0.05)
    R('respiro', (0.5, 0.06, 0.25), (0, -0.04, zt + 0.75), creme_e, r=0.04, seg=1, g=fg)
    fa = face('ala_f', (xa, -D / 2 - Pa, 0), 0, g=g)
    fiadas(fa, 'fiada_a', -Wa / 2 + 0.1, Wa / 2 - 0.1, z0, zt - 0.2, rejunte)
    R('jan_mol', (3.1, 0.14, 1.75), (0, -0.05, z0 + 1.45), creme, r=0.06, seg=2, g=fa)
    R('jan_v', (2.85, 0.03, 1.5), (0, -0.12, z0 + 1.45), vidro, r=0.03, seg=1, g=fa, det=True)
    for x in (-0.48, 0.48):
        R('jan_m', (0.07, 0.04, 1.5), (x, -0.14, z0 + 1.45), creme, r=0.015, seg=1, g=fa, det=True)
    grades(fa, 'grade', 0, z0 + 0.65, 3.0, 1.6, laranja, -0.2)
    R('peit', (3.3, 0.35, 0.12), (0, -0.18, z0 + 0.6), creme, r=0.05, seg=1, g=fa)
    RC('lamp', 0.16, 0.12, (1.85, -0.08, zt - 0.55), lamp, verts=10, rot=(PI / 2, 0, 0), g=fa, bev=0.04)
    fr = face('frente', (0, -D / 2, 0), 0, g=g)
    fiadas(fr, 'fiada_f', 0.7, W / 2 - 0.1, z0, zt - 0.2, rejunte)
    porta(fr, 'porta', 1.5, 1.0, 2.2, creme, madeira_p, laranja, arco=False, tabuas=3, z0=z0)
    grades(fr, 'portao', 1.5, z0 + 0.05, 1.05, 2.15, laranja, -0.3, passo=0.2)
    R('portao_q', (1.15, 0.06, 2.25), (1.5, -0.3, z0 + 1.12), laranja, r=0.03, seg=1, g=fr)
    janela(fr, 'jf', 3.3, z0 + 0.9, 1.2, 1.3, creme, vidro, cruz=creme, nx=2, ny=2, mol=0.12)
    grades(fr, 'grade_f', 3.3, z0 + 0.85, 1.35, 1.45, laranja, -0.24)
    R('alpendre', (1.9, 1.2, 0.14), (1.5, -0.6, z0 + 2.55), creme, r=0.05, seg=1, g=fr)
    for nome, sx in (('esq', -1), ('dir', 1)):
        f = face(nome, (sx * W / 2, 0, 0), sx * PI / 2, g=g)
        fiadas(f, 'fiada_' + nome, -D / 2 + 0.1, D / 2 - 0.1, z0, zt - 0.2, rejunte)
        janela(f, 'jl_' + nome, 0, z0 + 0.9, 1.2, 1.3, creme, vidro, cruz=creme, nx=2, ny=2, mol=0.12)
        grades(f, 'gl_' + nome, 0, z0 + 0.85, 1.35, 1.45, laranja, -0.24)
        fgl = face(nome + '_g', (sx * (W / 2 + 0.03), 0, 0), sx * PI / 2, g=g)
        R('respiro_' + nome, (0.5, 0.06, 0.25), (0, -0.04, zt + 0.6), creme_e, r=0.04, seg=1, g=fgl)
    tr = face('tras', (0, D / 2, 0), PI, g=g)
    fiadas(tr, 'fiada_t', -W / 2 + 0.1, W / 2 - 0.1, z0, zt - 0.2, rejunte)
    for x in (-2.5, 0.0, 2.5):
        janela(tr, 'jt', x, z0 + 0.9, 1.1, 1.2, creme, vidro, cruz=creme, nx=2, ny=2, mol=0.12)
    a = math.atan2(sub, D / 2)
    pg = group('placas', (2.2, -D / 4 + 0.05, zt + 0.05 + sub / 2 + 0.2), (a, 0, 0), parent=g)
    for x in (-0.6, 0.6):
        R('placa', (1.1, 1.6, 0.08), (x, 0, 0), solar, r=0.03, seg=1, g=pg)
        R('placa_m', (1.12, 0.04, 0.1), (x, 0, 0.01), prata, r=0.01, seg=1, g=pg, det=True)
        R('placa_b', (1.16, 1.66, 0.06), (x, 0, -0.04), prata, r=0.02, seg=1, g=pg)
    pz = 0.12
    px, py = 2.5, -D / 2 - 2.0
    R('canteiro', (3.4, 1.4, 0.6), (px, py, pz + 0.3), tijolo, r=0.08, g=g)
    R('canteiro_t', (3.5, 1.5, 0.08), (px, py, pz + 0.62), tijolo_e, r=0.03, seg=1, g=g)
    ESF('terra', 1.0, (px, py, pz + 0.6), folha, g=g, seg=10, aneis=5, esc=(1.6, 0.6, 0.18))
    for i, x in enumerate((-1.1, -0.3, 0.5, 1.2)):
        arbusto(g, 'canteiro_pl', (px + x, py + (0.15 if i % 2 else -0.15), pz + 0.8), 0.33, folha2, (lavanda, flor) if i % 2 else (lavanda,), seed=i + 2)
    tufo(g, 'tufo', -4.6, -D / 2 - 1.6, tronco, folha, flor)
    palmeira(g, 'palma', W / 2 + 0.7, -D / 2 - 0.7, 4.8, tronco, folha, seed=2)
    for x in (-3.2, -0.2):
        arbusto(g, 'arb', (x, -D / 2 - Pa - 0.45, 0.4), 0.42, folha, (flor,), seed=int(abs(x) * 5) % 6 + 1, esc=(1.2, 0.8, 0.85))
    R('muro', (0.4, 3.6, 1.1), (W / 2 + 0.5, D / 2 - 1.4, 0.55), creme, r=0.1, g=g)
    for k in range(8):
        R('palito', (0.05, 0.05, 0.6), (W / 2 + 0.5, D / 2 - 3.0 + k * 0.45, 1.4), laranja, r=0.02, seg=1, g=g, det=True)
    R('palito_h', (0.06, 3.5, 0.06), (W / 2 + 0.5, D / 2 - 1.4, 1.5), laranja, r=0.02, seg=1, g=g)
    return root


ITENS = [('casa_africana', africana, 5000, 1024)]
