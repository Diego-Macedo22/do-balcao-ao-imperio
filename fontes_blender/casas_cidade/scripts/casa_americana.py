import math
from lib import begin_item, CTX, plain, noisy, group
from cbase import *


def americana():
    root = begin_item('casa_americana', CTX['bcol'])
    azul = plain('am_azul', '#1f6f9c', 0.7)
    azul_t = tinta('am_azul_t', '#2178a8', 0.65)
    branco = plain('am_branco', '#f2f1ec', 0.55)
    branco_t = tinta('am_branco_t', '#f4f3ee', 0.5)
    vidro = plain('am_vidro', '#2b3a45', 0.12)
    cortina = plain('am_cortina', '#c9b48a', 0.8)
    piso = plain('am_piso', '#8d949a', 0.6)
    concreto = noisy('am_concreto', '#a7a49e', '#8f8b84', scale=6, rough=0.9, bump=0)
    telha = tinta('am_telha', '#4a4e55', 0.85)
    porta_m = plain('am_porta', '#23262c', 0.4)
    bronze = plain('am_bronze', '#2a2420', 0.4, metal=0.6)
    W2, Yf, Yb = 3.9, -2.8, 5.0
    zp = 0.62
    B('fund', (7.8, 7.9, 0.55), (0, 1.1, 0.275), concreto)
    B('fund_var', (8.0, 2.45, 0.5), (0, -4.0, 0.25), concreto)
    B('piso_var', (8.1, 2.5, 0.12), (0, -4.02, zp - 0.06), piso)
    B('paredes', (7.8, Yb - Yf, 4.45 - 0.55), (0, (Yf + Yb) / 2, 0.55 + (4.45 - 0.55) / 2), azul)
    B('forro_var', (7.8, 2.3, 0.1), (0, -3.95, 3.9), branco)
    for x in (-3.85, -0.55, 1.95, 3.85):
        B('coluna', (0.26, 0.26, 3.2), (x, -4.95, zp + 1.6), branco)
        B('coluna_base', (0.34, 0.34, 0.95), (x, -4.95, zp + 0.475), branco, det=True, bev=0.01)
        B('coluna_cap', (0.34, 0.34, 0.12), (x, -4.95, 3.7), branco, det=True, bev=0.01)
    B('viga', (8.1, 0.4, 0.45), (0, -5.05, 3.975), azul)
    B('viga_fx1', (8.14, 0.44, 0.1), (0, -5.05, 3.78), branco, det=True, bev=0.005)
    B('viga_fx2', (8.14, 0.44, 0.08), (0, -5.05, 4.16), branco, det=True, bev=0.005)
    gv = group('viga_face', (0, -5.25, 0), (0, 0, 0))
    tabuado(gv, 'viga_tab', -4.05, 4.05, 3.83, 4.12, azul_t, passo=0.15, seed=3)
    for (a, b, y) in ((-3.85, -0.55, -4.95), (1.95, 3.85, -4.95)):
        guarda_corpo('gc', (a + 0.13, y), (b - 0.13, y), zp, 0.95, branco, passo=0.15)
    guarda_corpo('gc', (-0.55 + 0.13, -4.95), (0.05, -4.95), zp, 0.95, branco, passo=0.15)
    guarda_corpo('gc', (1.6, -4.95), (1.95 - 0.13, -4.95), zp, 0.95, branco, passo=0.15)
    for x in (-3.85, 3.85):
        guarda_corpo('gc', (x, -4.82), (x, -2.85), zp, 0.95, branco, passo=0.15)
    for i in range(4):
        B('degrau', (1.6, 0.32, 0.155), (0.85, -5.36 - i * 0.3, zp - 0.155 * (i + 0.5)), piso)
    for x in (0.0, 1.7):
        B('esp_lat', (0.12, 1.25, 0.35), (x, -5.85, 0.2), branco)
        B('corr_esc', (0.08, 1.4, 0.07), (x, -5.7, 1.2), branco, rot=(-0.5, 0, 0))
        B('painel_esc', (0.05, 1.3, 0.62), (x, -5.7, 0.78), branco, rot=(-0.5, 0, 0))
        B('pilar_esc', (0.16, 0.16, 1.05), (x, -6.35, 0.52), branco)
    L = lados(7.8, 0)
    fr = face('f_frente', (0, Yf, 0), 0)
    tabuado(fr, 'tab_fr', -3.9, 3.9, 0.55, 3.9, azul_t, seed=4)
    janela(fr, 'jan_dupla_a', -2.4, 1.55, 0.62, 1.65, branco, vidro, nx=1, ny=2, peit=branco)
    janela(fr, 'jan_dupla_b', -1.55, 1.55, 0.62, 1.65, branco, vidro, nx=1, ny=2)
    B('cort1', (1.3, 0.01, 1.4), (-1.97, -0.015, 2.3), cortina, g=fr, det=True)
    porta(fr, 'porta', 0.0, zp, 0.95, 2.35, branco, porta_m, vid=(0, 1.75, 0.55, 0.6), mvid=vidro)
    B('macaneta', (0.05, 0.06, 0.05), (0.35, -0.09, zp + 1.05), bronze, g=fr, det=True)
    janela(fr, 'jan_dir', 1.55, 1.45, 0.6, 1.85, branco, vidro, nx=1, ny=2, peit=branco)
    B('luminaria', (0.18, 0.18, 0.3), (0.0, -0.2, 3.45), bronze, g=fr, det=True, bev=0.02)
    B('cant', (0.12, 0.12, 3.35), (-3.9, Yf - 0.04, 2.2), branco, det=True)
    B('cant', (0.12, 0.12, 3.35), (3.9, Yf - 0.04, 2.2), branco, det=True)
    for (nm, loc, rz, ws) in (('f_dir', (3.9, 0, 0), PI / 2, ((-1.6, 1.4), (2.2, 1.4))),
                              ('f_esq', (-3.9, 0, 0), -PI / 2, ((-2.4, 1.4), (1.4, 1.4))),
                              ('f_tras', (0, Yb, 0), PI, ((-1.6, 1.5), (1.8, 1.5)))):
        gl = face(nm, loc, rz)
        span = 3.9 if 'tras' in nm else 3.9
        a0, a1 = ((-3.9, 3.9) if 'tras' in nm else (Yf, Yb))
        if 'dir' in nm:
            a0, a1 = Yf, Yb
        elif 'esq' in nm:
            a0, a1 = -Yb, -Yf
        tabuado(gl, nm + '_tab', a0, a1, 0.55, 4.45, azul_t, seed=len(nm))
        for (wx, wz) in ws:
            janela(gl, nm + '_jan', wx, wz, 0.95, 1.6, branco, vidro, nx=2, ny=2, peit=branco)
        if 'tras' not in nm:
            for xx in (a0 + 0.04, a1 - 0.04):
                B('cant', (0.12, 0.12, 3.9), (xx, -0.04, 2.5), branco, g=gl, det=True)
    gg, a, Ls = cobertura('telhado', 4.05, 10.9, 3.3, 0.22, 0.55, branco, (0, -0.2, 4.35))
    oitao('oitao_fr', 4.05, 3.3, 0.22, a, -5.05, 0.22, azul, gg, base=0)
    oitao('oitao_tr', 3.9, 3.3 * 3.9 / 4.05, 0.22, a, 5.15, 0.22, azul, gg)
    go = group('oitao_face', (0, -5.25, 4.35), (0, 0, 0), parent=None)
    tabuado(go, 'oitao_tab', -4.0, 4.0, -0.15, 3.1, azul_t, seed=9, larg_fn=lambda z: (-4.0 * (1 - z / 3.3), 4.0 * (1 - z / 3.3)))
    janela(go, 'jan_oitao', 0.0, 0.95, 0.62, 0.8, branco, vidro, nx=2, ny=1)
    for s in (1, -1):
        ga = agua(gg, 'agua', s, a, 3.3)
        telhas_fileira(ga, 'telhas', Ls, 10.9, telha, passo=0.24, larg=0.36, seed=5 + s)
        B('beira', (0.04, 10.95, 0.26), (Ls + 0.02, 0, -0.12), branco, g=ga, det=True)
        for yy in (-5.47, 5.47):
            B('testeira', (Ls, 0.05, 0.28), (Ls / 2, yy, -0.11), branco, g=ga, det=True)
    cumeeira(gg, 'cumeeira', 10.7, 3.3, telha, r=0.09)
    return root


ITENS = [('casa_americana', americana, 5000, 1024)]
