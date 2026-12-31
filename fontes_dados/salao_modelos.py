#!/usr/bin/env python3
"""Modelos do salão de beleza (estações, expositores, enfeites e produtos), feitos só com código pela classe Malha dos correios.

Uso: python3 fontes_dados/salao_modelos.py   (depois: godot --headless --import)

Estação: o minijogo acontece num tampo a 0,765 m, em volta de (0, 0.765, 0.06), com 1,0 x 0,6 livres; o que é alto fica atrás
(z < -0,22) e as cadeiras do freguês, dos lados (x = +-0,80). Metros, Y pra cima, frente pro +Z, pé no zero.
"""
import math
from correios_modelos import Malha

PESSEGO, PESSEGO_E, VINHO, VINHO_E, OURO, MENTA, MENTA_E, CREME, BRANCO = "#F4BE98", "#E59E74", "#5F2A42", "#451D31", "#D9A441", "#A9D8C2", "#6FAE95", "#FFF3E6", "#FFFFFF"
MADEIRA, MADEIRA_E, METAL, ESCURO, ESPELHO, AGUA = "#C98F63", "#94603F", "#C3C9CF", "#33303A", "#CFE6EC", "#8FD3DE"
LOJA, PROD = "loja/salao", "produtos/salao"
P, D = "pintura:" + BRANCO, "detalhe:" + BRANCO  # produto: o jogo tinge
TOPO = 0.765


# --- pedaços que se repetem ------------------------------------------------------------------------

def painel(m, larg, alt, cor, z=-0.42, borda=OURO):
    m.caixa((larg, alt, 0.05), (0, alt / 2, z), cor, 0.02)
    m.caixa((larg + 0.02, 0.05, 0.075), (0, alt, z), borda, 0.018)
    m.caixa((larg + 0.01, 0.10, 0.07), (0, 0.05, z), VINHO_E, 0.012)


def tampo(m, larg=1.06, cor=CREME, corpo=PESSEGO, gavetas=True, z=0.0, prof=0.78):
    """A bancada do meio: o minijogo acontece em cima dela."""
    m.caixa((larg, 0.045, prof), (0, TOPO - 0.0225, z), cor, 0.016)
    m.caixa((larg - 0.08, TOPO - 0.13, prof - 0.14), (0, (TOPO - 0.045) / 2 + 0.035, z - 0.02), "pintura:" + corpo, 0.03)
    m.caixa((larg - 0.14, 0.07, prof - 0.20), (0, 0.035, z - 0.02), VINHO_E, 0.01)
    if gavetas:
        for k in range(2):
            for s in (-1, 1):
                w = (larg - 0.20) / 2
                m.caixa((w, 0.25, 0.022), (s * (w / 2 + 0.012), 0.27 + k * 0.28, z + prof / 2 - 0.085), CREME, 0.012)
                m.bola(0.018, (s * (w / 2 + 0.012), 0.27 + k * 0.28, z + prof / 2 - 0.065), OURO, lados=8, aneis=5)


def cadeira(m, x, z=0.08, cor=VINHO, alto=1.08, frente=-1):
    """Cadeira de salão com pé cromado. frente: pra que lado de z a pessoa olha."""
    m.tubo(0.23, 0.035, (x, 0.0175, z), METAL, r2=0.21, lados=18)
    m.tubo(0.04, 0.34, (x, 0.20, z), METAL, lados=10)
    m.caixa((0.50, 0.12, 0.46), (x, 0.44, z), "pintura:" + cor, 0.045)
    m.caixa((0.47, alto - 0.50, 0.11), (x, 0.50 + (alto - 0.50) / 2, z - frente * 0.225), "pintura:" + cor, 0.05, (frente * -7, 0, 0))
    m.caixa((0.30, 0.05, 0.03), (x, alto - 0.14, z - frente * 0.292), OURO, 0.012, (frente * -7, 0, 0))
    for s in (-1, 1):
        m.caixa((0.055, 0.05, 0.34), (x + s * 0.255, 0.66, z + frente * 0.02), CREME, 0.02)
        m.tubo(0.014, 0.17, (x + s * 0.255, 0.56, z + frente * 0.10), METAL, lados=8)
    m.caixa((0.30, 0.03, 0.10), (x, 0.16, z + frente * 0.24), METAL, 0.012)


def frasco(m, x, y, z, cor, alt=0.13, r=0.028, tampa=CREME):
    m.tubo(r, alt, (x, y + alt / 2, z), cor, lados=10)
    m.tubo(r * 0.55, alt * 0.28, (x, y + alt * 1.13, z), tampa, lados=8)


def espelho(m, x, y, larg, alt, z=-0.385):
    m.caixa((larg, alt, 0.03), (x, y, z), OURO, 0.06)
    m.caixa((larg - 0.07, alt - 0.07, 0.012), (x, y, z + 0.016), ESPELHO, 0.005)
    m.caixa((0.035, alt * 0.55, 0.004), (x - larg * 0.22, y + alt * 0.04, z + 0.024), BRANCO, 0.002, (0, 0, -24))
    m.caixa((0.016, alt * 0.45, 0.004), (x - larg * 0.12, y + alt * 0.02, z + 0.024), BRANCO, 0.002, (0, 0, -24))


def lampadas(m, x0, x1, y, n, z=-0.365):
    for i in range(n):
        m.bola(0.027, (x0 + (x1 - x0) * i / (n - 1), y, z), "#FFF0C2", lados=8, aneis=6)


def folhagem(m, x, y, z, e=1.0, vaso=CREME, n=7):
    m.tubo(0.05 * e, 0.09 * e, (x, y + 0.045 * e, z), vaso, r2=0.062 * e, lados=12)
    for k in range(n):
        a = k * 2.4
        inc = 0 if k == 0 else 18 + 9 * (k % 4)
        m.bola(0.075 * e, (x + math.cos(a) * 0.055 * e, y + (0.16 + 0.022 * (k % 3)) * e, z + math.sin(a) * 0.055 * e), MENTA_E if k % 2 else "#4F9379",
               (0.34, 1.0, 0.16), (inc * math.sin(a), 0, -inc * math.cos(a)), 8, 5)


def vela(m, x, y, z, cor=CREME, e=1.0):
    m.tubo(0.03 * e, 0.06 * e, (x, y + 0.03 * e, z), cor, lados=10)
    m.bola(0.011 * e, (x, y + 0.076 * e, z), "#FFB547", (0.8, 1.6, 0.8), lados=6, aneis=5)


def toalha(m, x, y, z, cor, comp=0.22, r=0.042):
    m.tubo(r, comp, (x, y + r, z), cor, (90, 0, 0), lados=12)
    m.tubo(r * 0.55, comp + 0.004, (x, y + r, z), CREME, (90, 0, 0), lados=8)


def bambu(m, larg, alt, z, n=9):
    for i in range(n):
        x = -larg / 2 + larg * (i + 0.5) / n
        m.tubo(larg / n * 0.42, alt, (x, alt / 2, z), "#D9B877" if i % 2 else "#CBA663", lados=8)
    for y in (alt * 0.24, alt * 0.78):
        m.caixa((larg, 0.05, 0.075), (0, y, z), MADEIRA_E, 0.015)


# --- estações --------------------------------------------------------------------------------------

def estacoes():
    m = Malha("cadeira_corte")  # 2,2 x 1,95 x 0,90: penteadeira de camarim com duas cadeiras
    painel(m, 2.16, 1.86, PESSEGO)
    espelho(m, 0, 1.36, 1.86, 0.82)
    lampadas(m, -0.86, 0.86, 1.80, 9)
    tampo(m)
    for x, c, h in ((-0.42, MENTA, 0.13), (-0.34, OURO, 0.10), (0.30, VINHO, 0.12), (0.38, PESSEGO_E, 0.15)):
        frasco(m, x, TOPO, -0.33, c, h)
    m.tubo(0.045, 0.10, (0.0, TOPO + 0.05, -0.33), CREME, lados=12)  # copo dos pentes
    for k, c in enumerate((VINHO, ESCURO, OURO)):
        m.caixa((0.018, 0.16, 0.010), (-0.02 + k * 0.02, TOPO + 0.13, -0.33), c, 0.004, (0, 0, 10 - k * 10))
    for x in (-0.80, 0.80):
        cadeira(m, x)
    m.salvar(LOJA)

    m = Malha("lavatorio")  # cuba atrás da nuca, água e toalhas
    painel(m, 2.16, 1.30, MENTA)
    for i in range(7):  # azulejos em onda
        m.bola(0.13, (-0.93 + i * 0.31, 1.30, -0.415), MENTA_E if i % 2 else MENTA, (1, 0.62, 0.22), lados=12, aneis=6)
    tampo(m, cor=BRANCO, corpo=MENTA)
    m.caixa((1.02, 0.04, 0.18), (0, 1.02, -0.32), MADEIRA, 0.012)
    for i in range(4):
        toalha(m, -0.40 + i * 0.10, 1.04, -0.32, (CREME, PESSEGO, CREME, PESSEGO_E)[i], 0.16)
    for x, c in ((0.12, VINHO), (0.21, PESSEGO_E), (0.30, OURO), (0.39, MENTA_E)):
        frasco(m, x, 1.04, -0.32, c, 0.14)
    for x in (-0.80, 0.80):
        cadeira(m, x, -0.10, PESSEGO_E, 0.80)
        m.tubo(0.07, 0.74, (x, 0.37, 0.31), "pintura:" + MENTA, lados=14)
        m.tubo(0.13, 0.13, (x, 0.80, 0.29), BRANCO, r2=0.215, lados=20)
        m.tubo(0.18, 0.008, (x, 0.862, 0.29), AGUA, lados=18)
        m.tubo(0.014, 0.17, (x, 0.93, 0.455), OURO, lados=8)
        m.caixa((0.026, 0.026, 0.13), (x, 1.01, 0.40), OURO, 0.01)
    m.salvar(LOJA)

    m = Malha("secador_capacete")  # os capacetes de calor, clássicos de salão
    painel(m, 2.16, 0.95, VINHO)
    tampo(m, corpo=VINHO)
    m.tubo(0.13, 0.05, (0, 1.16, -0.38), OURO, (90, 0, 0), lados=20)  # relógio do tempo
    m.tubo(0.11, 0.056, (0, 1.16, -0.38), CREME, (90, 0, 0), lados=20)
    m.caixa((0.012, 0.075, 0.01), (0, 1.19, -0.347), VINHO, 0.003)
    m.caixa((0.055, 0.012, 0.01), (0.024, 1.16, -0.347), VINHO, 0.003)
    for k, c in enumerate((PESSEGO, MENTA, CREME)):  # revistas
        m.caixa((0.20, 0.012, 0.15), (-0.36, TOPO + 0.008 + k * 0.012, -0.29), c, 0.003, (0, 8 * k - 6, 0))
    frasco(m, 0.32, TOPO, -0.32, MENTA, 0.14)
    frasco(m, 0.41, TOPO, -0.32, PESSEGO, 0.11)
    for x in (-0.80, 0.80):
        cadeira(m, x, 0.06, PESSEGO_E, 1.0)
        m.tubo(0.025, 1.76, (x, 0.88, -0.37), METAL, lados=10)
        m.caixa((0.05, 0.05, 0.36), (x, 1.76, -0.21), METAL, 0.015)
        m.bola(0.325, (x, 1.53, 0.04), "pintura:" + MENTA, (1, 0.86, 1.02), lados=18, aneis=10)  # cabe a cabeça grande dos fregueses
        m.tubo(0.329, 0.05, (x, 1.47, 0.04), OURO, lados=20)
        m.tubo(0.312, 0.09, (x, 1.41, 0.04), CREME, r2=0.326, lados=20)
        m.bola(0.035, (x, 1.815, 0.04), OURO, lados=8, aneis=6)
    m.salvar(LOJA)

    m = Malha("bancada_cor")  # o laboratório da cor: parede de tubos e potes de mistura
    painel(m, 2.16, 1.80, CREME)
    tubos = ("#5B3A29", "#8A4F2E", "#B5713C", "#D9A441", "#F0C96A", "#E07B4C", "#B8402F", "#7A2A3F", "#8E5BA6", "#5B7BD0", "#4FA39A", "#6FAE7A")
    for j, y in enumerate((1.04, 1.32, 1.60)):
        m.caixa((2.00, 0.03, 0.15), (0, y - 0.015, -0.34), MADEIRA, 0.01)
        for i in range(12):
            m.caixa((0.075, 0.17, 0.075), (-0.91 + i * 0.165, y + 0.085, -0.34), tubos[(i + j * 5) % 12], 0.014)
            m.bloco((0.055, 0.05, 0.002), (-0.91 + i * 0.165, y + 0.09, -0.3015), CREME)
    tampo(m, corpo=PESSEGO)
    for x, c in ((-0.40, "#B8402F"), (0.0, "#D9A441"), (0.40, "#8E5BA6")):
        m.tubo(0.055, 0.05, (x, TOPO + 0.025, -0.31), BRANCO, r2=0.08, lados=14)
        m.tubo(0.068, 0.006, (x, TOPO + 0.048, -0.31), c, lados=14)
    for x in (-0.80, 0.80):
        cadeira(m, x)
    m.salvar(LOJA)

    m = Malha("mesa_manicure")  # 1,5 x 1,3 x 0,8: usa as banquetas da bancada
    m.caixa((1.5, 0.045, 0.78), (0, TOPO - 0.0225, 0), CREME, 0.02)
    for x in (-0.60, 0.60):
        m.caixa((0.24, 0.70, 0.60), (x, 0.36, -0.03), "pintura:" + PESSEGO, 0.03)
        for k in range(3):
            m.caixa((0.19, 0.17, 0.02), (x, 0.17 + k * 0.20, 0.272), CREME, 0.012)
            m.bola(0.014, (x, 0.17 + k * 0.20, 0.288), OURO, lados=8, aneis=5)
    m.caixa((0.98, 0.36, 0.03), (0, 0.55, -0.28), "pintura:" + PESSEGO, 0.012)
    m.caixa((1.30, 0.42, 0.02), (0, 0.97, -0.375), VINHO, 0.006)
    for y in (0.80, 1.02):
        m.caixa((1.30, 0.03, 0.12), (0, y, -0.32), MADEIRA, 0.01)
    for s in (-1, 1):
        m.caixa((0.03, 0.42, 0.12), (s * 0.65, 0.97, -0.32), MADEIRA, 0.01)
    esmaltes = ("#C8433B", "#F2B33D", "#E8896B", "#7A2A3F", "#A9D8C2", "#8E5BA6", "#FFF3E6", "#4FA39A", "#D9698A", "#5B7BD0", "#D9A441")
    for j, y in enumerate((0.815, 1.035)):
        for i in range(11):
            m.tubo(0.024, 0.055, (-0.55 + i * 0.11, y + 0.0275, -0.315), esmaltes[(i + j * 4) % 11], lados=8)
            m.tubo(0.011, 0.055, (-0.55 + i * 0.11, y + 0.08, -0.315), ESCURO, lados=6)
    m.tubo(0.045, 0.02, (0.66, TOPO + 0.01, -0.12), OURO, lados=12)  # luminária
    m.tubo(0.011, 0.36, (0.66, TOPO + 0.19, -0.12), OURO, lados=8)
    m.caixa((0.02, 0.02, 0.17), (0.66, TOPO + 0.36, -0.05), OURO, 0.006)
    m.tubo(0.075, 0.06, (0.66, TOPO + 0.33, 0.04), "pintura:" + PESSEGO, r2=0.035, lados=14)
    m.bola(0.03, (0.66, TOPO + 0.30, 0.04), "#FFF0C2", lados=8, aneis=5)
    m.salvar(LOJA)

    m = Malha("trono_pedicure")  # dois tronos com bacia de pé, de frente pra loja
    painel(m, 2.16, 0.90, PESSEGO, -0.46)
    tampo(m, corpo=MENTA)
    m.caixa((2.16, 0.07, 0.98), (0, 0.035, 0.0), MADEIRA, 0.02)
    for x in (-0.80, 0.80):
        m.caixa((0.54, 0.30, 0.44), (x, 0.28, -0.17), VINHO_E, 0.04)
        m.caixa((0.50, 0.13, 0.46), (x, 0.47, -0.15), "pintura:" + VINHO, 0.05)
        m.caixa((0.52, 0.78, 0.13), (x, 0.86, -0.36), "pintura:" + VINHO, 0.06)
        m.bola(0.26, (x, 1.24, -0.36), "pintura:" + VINHO, (1, 0.55, 0.26), lados=16, aneis=8)
        m.bola(0.04, (x, 1.41, -0.36), OURO, lados=10, aneis=6)
        for i in range(3):
            for j in range(2):
                m.bola(0.016, (x - 0.13 + i * 0.13, 0.80 + j * 0.20, -0.292), OURO, lados=6, aneis=4)
        for s in (-1, 1):
            m.caixa((0.075, 0.09, 0.42), (x + s * 0.27, 0.62, -0.14), "pintura:" + VINHO, 0.035)
            m.bola(0.035, (x + s * 0.27, 0.62, 0.075), OURO, lados=8, aneis=6)
        m.caixa((0.46, 0.17, 0.32), (x, 0.155, 0.29), BRANCO, 0.05)
        m.caixa((0.36, 0.012, 0.23), (x, 0.237, 0.29), AGUA, 0.004)
        for k in range(5):
            m.bola(0.018 + 0.006 * (k % 3), (x - 0.12 + k * 0.06, 0.245, 0.24 + 0.05 * (k % 3)), BRANCO, lados=7, aneis=5)
    toalha(m, -0.36, TOPO, -0.32, PESSEGO, 0.14)
    toalha(m, -0.26, TOPO, -0.32, CREME, 0.14)
    frasco(m, 0.26, TOPO, -0.32, MENTA_E, 0.12)
    vela(m, 0.38, TOPO, -0.32, PESSEGO)
    m.salvar(LOJA)

    m = Malha("maca_massagem")
    bambu(m, 2.16, 1.45, -0.40, 13)
    m.caixa((2.04, 0.10, 0.70), (0, TOPO - 0.05, 0.06), "pintura:" + CREME, 0.045)
    m.caixa((2.00, 0.05, 0.62), (0, TOPO - 0.125, 0.06), MADEIRA_E, 0.015)
    for x in (-0.86, 0.86):
        for z in (-0.18, 0.30):
            m.caixa((0.08, 0.64, 0.08), (x, 0.32, z), MADEIRA, 0.02)
    m.caixa((1.76, 0.03, 0.46), (0, 0.18, 0.06), MADEIRA, 0.01)
    for i in range(4):
        toalha(m, -0.60 + i * 0.11, 0.195, 0.06, (PESSEGO, CREME)[i % 2], 0.34, 0.05)
    m.caixa((0.34, 0.20, 0.30), (0.45, 0.295, 0.06), "#B98A55", 0.03)
    m.caixa((0.30, 0.085, 0.46), (-0.84, TOPO + 0.042, 0.06), "pintura:" + PESSEGO, 0.04)  # travesseiro
    m.caixa((0.26, 0.018, 0.71), (0.72, TOPO + 0.006, 0.06), VINHO, 0.008)
    m.caixa((1.7, 0.03, 0.12), (0, 1.02, -0.30), MADEIRA, 0.01)
    for x in (-0.62, 0.62):
        folhagem(m, x, 1.035, -0.30, 1.25)
    for x, c in ((-0.25, PESSEGO), (-0.15, CREME), (0.36, MENTA)):
        vela(m, x, 1.035, -0.30, c)
    for k, r in enumerate((0.055, 0.042, 0.030)):  # pedrinhas empilhadas
        m.bola(r, (0.12, 1.055 + k * 0.035, -0.30), ("#6B6570", "#8A8490", "#A9A3AE")[k], (1, 0.45, 0.8), lados=10, aneis=6)
    m.salvar(LOJA)

    m = Malha("ofuro_spa")  # 2,2 x 1,5 x 1,3: tina de madeira com tábua de banho
    bambu(m, 2.10, 1.45, -0.60, 13)
    for s in (-1, 1):
        for i in range(12):  # ripas da frente e de trás
            m.caixa((0.166, 0.66, 0.055), (-0.935 + i * 0.17, 0.35, s * 0.47), MADEIRA if i % 2 else "#B97F55", 0.016)
        for i in range(5):
            m.caixa((0.055, 0.66, 0.178), (s * 1.02, 0.35, -0.36 + i * 0.18), MADEIRA if i % 2 else "#B97F55", 0.016)
        for y in (0.17, 0.55):
            m.caixa((2.12, 0.045, 0.02), (0, y, s * 0.503), OURO, 0.008)
            m.caixa((0.02, 0.045, 1.0), (s * 1.053, y, 0), OURO, 0.008)
    m.caixa((1.96, 0.02, 0.88), (0, 0.55, 0), AGUA, 0.006)
    for k in range(16):  # espuma
        a = k * 2.4
        m.bola(0.05 + 0.02 * (k % 3), (math.cos(a) * 0.86, 0.565, math.sin(a) * 0.34), BRANCO, (1, 0.6, 1), lados=8, aneis=5)
    m.caixa((1.06, 0.045, 1.02), (0, TOPO - 0.0225, 0.0), "pintura:" + MADEIRA, 0.015)  # a tábua: é nela que se prepara
    for s in (-1, 1):
        m.caixa((0.05, 0.10, 1.0), (s * 0.44, TOPO - 0.09, 0.0), MADEIRA_E, 0.012)
    vela(m, -0.42, TOPO, -0.38, PESSEGO)
    vela(m, -0.33, TOPO, -0.40, CREME)
    folhagem(m, 0.42, TOPO, -0.38, 0.9)
    m.caixa((0.50, 0.16, 0.14), (0.0, 0.08, 0.57), MADEIRA_E, 0.02)  # degrau
    m.salvar(LOJA)

    m = Malha("cabine_estetica")  # poltrona, lupa de luz e vapor de ervas
    painel(m, 2.16, 1.40, CREME, borda=MENTA_E)
    for x, y, r, c in ((-0.72, 1.12, 0.16, MENTA), (-0.42, 1.00, 0.10, PESSEGO), (0.42, 1.12, 0.12, MENTA)):
        m.tubo(r, 0.03, (x, y, -0.39), c, (90, 0, 0), lados=20)
    tampo(m, cor=BRANCO, corpo=MENTA)
    for x, c in ((-0.38, MENTA_E), (-0.22, PESSEGO), (-0.06, "#E8D9A8")):
        m.tubo(0.045, 0.045, (x, TOPO + 0.022, -0.31), BRANCO, r2=0.066, lados=14)
        m.tubo(0.056, 0.006, (x, TOPO + 0.044, -0.31), c, lados=12)
    toalha(m, 0.18, TOPO, -0.31, CREME, 0.14)
    toalha(m, 0.28, TOPO, -0.31, PESSEGO, 0.14)
    frasco(m, 0.41, TOPO, -0.32, MENTA_E, 0.13)
    cadeira(m, 0.80, 0.08, MENTA_E, 1.12)
    m.tubo(0.02, 1.44, (0.50, 0.72, -0.35), METAL, lados=8)
    m.caixa((0.42, 0.025, 0.025), (0.64, 1.43, -0.21), METAL, 0.008, (0, -45, 0))
    m.tubo(0.13, 0.035, (0.79, 1.42, -0.06), BRANCO, (20, 0, 0), lados=20)
    m.tubo(0.10, 0.038, (0.79, 1.42, -0.06), "#FFF0C2", (20, 0, 0), lados=20)
    m.caixa((0.34, 0.62, 0.34), (-0.80, 0.36, 0.02), "pintura:" + MENTA, 0.05)
    m.tubo(0.10, 0.16, (-0.80, 0.75, 0.02), BRANCO, r2=0.07, lados=14)
    m.tubo(0.03, 0.26, (-0.80, 0.93, 0.04), OURO, (18, 0, 0), lados=10)
    for k in range(4):
        m.bola(0.045 + 0.018 * k, (-0.80 + 0.03 * (-1) ** k, 1.10 + k * 0.085, 0.10 + 0.02 * k), BRANCO, lados=8, aneis=6)
    m.salvar(LOJA)

    m = Malha("estacao_tatuagem")  # vinho e dourado, desenhos na parede, apoio de braço
    painel(m, 2.16, 1.86, VINHO)
    for i, (x, y) in enumerate(((-0.86, 1.52), (-0.50, 1.52), (0.50, 1.52), (0.86, 1.52), (-0.86, 1.08), (0.86, 1.08))):
        m.caixa((0.30, 0.36, 0.025), (x, y, -0.385), OURO, 0.01)
        m.caixa((0.25, 0.31, 0.012), (x, y, -0.37), CREME, 0.004)
        z = -0.362
        c = (VINHO, MENTA_E, "#C8433B", "#3D6E8C", ESCURO, OURO)[i]
        if i % 3 == 0:  # estrela
            for k in range(5):
                m.caixa((0.035, 0.15, 0.006), (x + 0.035 * math.sin(math.tau * k / 5), y + 0.035 * math.cos(math.tau * k / 5), z), c, 0.002, (0, 0, -72 * k))
        elif i % 3 == 1:  # folha
            m.bola(0.09, (x, y, z), c, (0.5, 1.05, 0.06), (0, 0, -24), 12, 6)
            m.caixa((0.010, 0.22, 0.008), (x, y - 0.01, z + 0.004), ESCURO, 0.002, (0, 0, -24))
        else:  # coração
            for s in (-1, 1):
                m.bola(0.048, (x + s * 0.034, y + 0.025, z), c, (1, 1, 0.12), lados=12, aneis=6)
            m.caixa((0.094, 0.094, 0.010), (x, y - 0.012, z), c, 0.004, (0, 0, 45))
    for k in range(5):  # neon de estrela no meio
        a, b = math.tau * (k * 2) / 5, math.tau * (k * 2 + 2) / 5
        p, q = (0.23 * math.sin(a), 0.23 * math.cos(a)), (0.23 * math.sin(b), 0.23 * math.cos(b))
        m.caixa((math.dist(p, q), 0.022, 0.022), ((p[0] + q[0]) / 2, 1.42 + (p[1] + q[1]) / 2, -0.375), "#FFE2A0", 0.008,
                (0, 0, math.degrees(math.atan2(q[1] - p[1], q[0] - p[0]))))
    tampo(m, cor="#4A3A3F", corpo=VINHO)
    for i, c in enumerate((ESCURO, "#C8433B", "#E8896B", OURO, MENTA_E, "#3D6E8C", "#8E5BA6", CREME)):
        frasco(m, -0.42 + i * 0.075, TOPO, -0.33, c, 0.075, 0.021, ESCURO)
    m.caixa((0.20, 0.09, 0.13), (0.36, TOPO + 0.045, -0.31), METAL, 0.02)
    cadeira(m, 0.80, 0.08, "#4A3A3F", 1.12)
    m.caixa((0.42, 0.70, 0.50), (-0.80, 0.36, 0.0), "pintura:" + VINHO_E, 0.03)
    for k in range(3):
        m.caixa((0.36, 0.18, 0.02), (-0.80, 0.18 + k * 0.21, 0.255), CREME, 0.01)
        m.caixa((0.12, 0.02, 0.02), (-0.80, 0.21 + k * 0.21, 0.272), OURO, 0.006)
    folhagem(m, -0.80, 0.71, 0.0, 1.8, OURO)
    m.salvar(LOJA)

    m = Malha("balcao_piercing")  # 1,5 x 1,6 x 0,8: joalheria pequena; usa as banquetas da bancada
    m.caixa((1.5, 0.04, 0.78), (0, TOPO - 0.02, 0), CREME, 0.018)
    m.caixa((1.42, 0.40, 0.64), (0, 0.24, -0.03), "pintura:" + VINHO, 0.03)
    m.caixa((1.36, 0.02, 0.58), (0, 0.45, -0.03), "#F0D9C0", 0.006)
    m.caixa((1.42, 0.28, 0.02), (0, 0.59, 0.28), "vidro:#DDF1F2", 0.006)
    for s in (-1, 1):
        m.caixa((0.035, 0.30, 0.64), (s * 0.70, 0.59, -0.03), OURO, 0.012)
    for i in range(9):  # joias na vitrine
        x, c = -0.56 + i * 0.14, (OURO, METAL, "#C8433B", MENTA_E)[i % 4]
        m.tubo(0.03, 0.03, (x, 0.475, 0.12), CREME, lados=10)
        m.bola(0.022, (x, 0.51, 0.12), c, lados=8, aneis=6)
    m.caixa((1.42, 0.74, 0.04), (0, 1.17, -0.36), "pintura:" + VINHO, 0.02)
    m.tubo(0.27, 0.03, (0, 1.20, -0.335), OURO, (90, 0, 0), lados=24)
    m.tubo(0.235, 0.036, (0, 1.20, -0.335), ESPELHO, (90, 0, 0), lados=24)
    m.caixa((0.03, 0.26, 0.004), (-0.07, 1.22, -0.314), BRANCO, 0.002, (0, 0, -24))
    for s in (-1, 1):
        for i in range(3):
            for j in range(3):
                x, y = s * (0.42 + i * 0.11), 1.02 + j * 0.16
                m.tubo(0.030, 0.012, (x, y, -0.335), (OURO, METAL, OURO)[(i + j) % 3], (90, 0, 0), lados=12)
                m.tubo(0.019, 0.014, (x, y, -0.335), VINHO_E, (90, 0, 0), lados=10)
    m.salvar(LOJA)


# --- balcão, expositores, enfeites -----------------------------------------------------------------

def moveis():
    m = Malha("balcao_salao")  # 2,1 x 0,70 x 0,80; o freguês fica no +Z
    m.caixa((2.1, 0.05, 0.80), (0, 0.675, 0), CREME, 0.018)
    m.caixa((2.0, 0.60, 0.62), (0, 0.35, -0.02), "pintura:" + PESSEGO, 0.05)
    m.caixa((2.04, 0.07, 0.64), (0, 0.035, -0.02), VINHO, 0.02)
    for i in range(13):  # frisos
        m.tubo(0.055, 0.50, (-0.93 + i * 0.155, 0.36, 0.285), "detalhe:" + (PESSEGO_E if i % 2 else PESSEGO), lados=10)
    m.caixa((2.04, 0.03, 0.03), (0, 0.635, 0.325), OURO, 0.01)
    folhagem(m, -0.90, 0.70, -0.20, 1.2, VINHO)
    m.salvar(LOJA)

    m = Malha("prateleira_beleza")  # 1,6 x 1,75 x 0,42: três prateleiras de frascos
    m.caixa((1.6, 1.62, 0.04), (0, 0.83, -0.19), "pintura:" + PESSEGO, 0.02)
    for s in (-1, 1):
        m.caixa((0.05, 1.62, 0.40), (s * 0.775, 0.83, 0), CREME, 0.016)
    for y in (0.18, 0.66, 1.14):
        m.caixa((1.52, 0.035, 0.39), (0, y - 0.0175, 0), CREME, 0.01)
        m.caixa((1.52, 0.03, 0.015), (0, y - 0.015, 0.197), OURO, 0.005)
    m.caixa((1.64, 0.06, 0.42), (0, 1.665, 0), VINHO, 0.02)
    m.caixa((1.56, 0.12, 0.36), (0, 0.07, 0), VINHO, 0.02)
    lampadas(m, -0.66, 0.66, 1.66, 7, 0.215)
    m.salvar(LOJA)

    m = Malha("torre_esmaltes")  # 1,1 x 1,55 x 0,34: escadinha de vidrinhos
    for s in (-1, 1):
        m.caixa((0.045, 1.50, 0.32), (s * 0.53, 0.75, 0), VINHO, 0.016)
    m.caixa((1.06, 1.46, 0.03), (0, 0.75, -0.14), CREME, 0.012)
    for y in (0.40, 0.68, 0.96, 1.24):
        m.caixa((1.02, 0.03, 0.27), (0, y - 0.015, 0), "pintura:" + PESSEGO, 0.01)
    m.caixa((1.02, 0.30, 0.29), (0, 0.17, 0), VINHO, 0.02)
    m.tubo(0.13, 0.05, (0, 1.47, 0), OURO, (90, 0, 0), lados=20)
    m.tubo(0.05, 0.03, (0, 1.455, 0.04), "#C8433B", lados=10)
    m.tubo(0.022, 0.06, (0, 1.50, 0.04), ESCURO, lados=8)
    m.salvar(LOJA)

    m = Malha("sofa_espera")  # 1,5 x 0,85 x 0,75
    m.caixa((1.44, 0.26, 0.66), (0, 0.24, 0.02), "pintura:" + PESSEGO, 0.06)
    m.caixa((1.46, 0.46, 0.18), (0, 0.52, -0.26), "pintura:" + PESSEGO, 0.08)
    for i in range(5):
        m.bola(0.17, (-0.56 + i * 0.28, 0.72, -0.26), "pintura:" + PESSEGO, (0.95, 0.62, 0.55), lados=12, aneis=8)
    for s in (-1, 1):
        m.caixa((0.15, 0.22, 0.60), (s * 0.67, 0.44, 0.02), "pintura:" + PESSEGO, 0.07)
        m.caixa((0.24, 0.24, 0.10), (s * 0.40, 0.48, -0.10), (VINHO, MENTA)[s > 0], 0.045, (-14, 0, s * 8))
        for z in (-0.22, 0.26):
            m.tubo(0.025, 0.12, (s * 0.62, 0.06, z), OURO, r2=0.032, lados=8)
    m.salvar(LOJA)

    m = Malha("carrinho_beleza")  # 0,5 x 0,9 x 0,42
    for y in (0.14, 0.44, 0.74):
        m.caixa((0.46, 0.05, 0.36), (0, y, 0), "pintura:" + MENTA, 0.02)
    for x in (-0.20, 0.20):
        for z in (-0.15, 0.15):
            m.tubo(0.013, 0.72, (x, 0.42, z), OURO, lados=8)
            m.bola(0.035, (x, 0.035, z), ESCURO, lados=8, aneis=6)
    for i, c in enumerate((VINHO, PESSEGO_E, OURO)):
        frasco(m, -0.13 + i * 0.09, 0.765, -0.06, c, 0.11)
    m.tubo(0.02, 0.20, (0.04, 0.79, 0.09), ESCURO, (0, 0, 90), lados=8)
    m.tubo(0.04, 0.13, (-0.09, 0.79, 0.09), VINHO, (0, 0, 90), 0.032, 12)
    toalha(m, -0.08, 0.465, 0, CREME, 0.28, 0.05)
    toalha(m, 0.05, 0.465, 0, PESSEGO, 0.28, 0.05)
    m.caixa((0.30, 0.13, 0.22), (0, 0.23, 0), CREME, 0.02)
    m.salvar(LOJA)

    m = Malha("fonte_zen")  # 0,7 x 1,0 x 0,7: três bacias, água descendo
    m.tubo(0.32, 0.14, (0, 0.07, 0), MADEIRA_E, r2=0.34, lados=20)
    m.tubo(0.30, 0.012, (0, 0.146, 0), AGUA, lados=20)
    for y, r in ((0.40, 0.21), (0.66, 0.15), (0.88, 0.10)):
        m.tubo(r * 0.45, 0.10, (0, y, 0), CREME, r2=r, lados=18)
        m.tubo(r * 0.88, 0.010, (0, y + 0.052, 0), AGUA, lados=16)
        m.tubo(0.022, 0.28, (0.0, y - 0.10, 0), "#BFE9EF", lados=8)
    for k in range(9):
        a = k * 0.70
        m.bola(0.05, (math.cos(a) * 0.27, 0.15, math.sin(a) * 0.27), ("#A9A3AE", "#8A8490", CREME)[k % 3], (1, 0.6, 1), lados=8, aneis=5)
    m.salvar(LOJA)

    m = Malha("tapete_flor")  # 1,9 x 0,02 x 1,9
    for k in range(8):
        a = math.tau * k / 8
        m.tubo(0.36, 0.014, (math.cos(a) * 0.56, 0.007 + 0.0006 * (k % 2), math.sin(a) * 0.56), "pintura:" + PESSEGO, lados=20)
    m.tubo(0.66, 0.017, (0, 0.0085, 0), CREME, lados=28)
    m.tubo(0.44, 0.019, (0, 0.0095, 0), VINHO, lados=26)
    m.tubo(0.36, 0.021, (0, 0.0105, 0), "detalhe:" + PESSEGO, lados=26)
    m.salvar(LOJA)

    m = Malha("quadro_penteados")  # 1,1 x 0,8 x 0,05: três cabelos
    m.caixa((1.1, 0.8, 0.04), (0, 0.4, 0), OURO, 0.014)
    m.caixa((1.02, 0.72, 0.012), (0, 0.4, 0.018), CREME, 0.004)
    for x, c, tipo in ((-0.33, "#8A4F2E", 0), (0.0, VINHO, 1), (0.33, "#D9A441", 2)):
        m.bola(0.085, (x, 0.42, 0.024), "#EBB48F", (0.85, 1.1, 0.06), lados=14, aneis=8)
        m.caixa((0.05, 0.12, 0.006), (x, 0.31, 0.026), "#EBB48F", 0.002)
        if tipo == 2:
            for k in range(7):
                a = math.pi * k / 6
                m.bola(0.05, (x + math.cos(a) * 0.09, 0.45 + math.sin(a) * 0.09, 0.028), c, (1, 1, 0.14), lados=10, aneis=6)
            continue
        m.bola(0.11, (x, 0.49, 0.026), c, (1, 0.70, 0.08), lados=14, aneis=6)
        if tipo == 0:
            m.bola(0.055, (x, 0.60, 0.026), c, (1, 1, 0.12), lados=12, aneis=6)
        else:
            for s in (-1, 1):
                m.bola(0.06, (x + s * 0.085, 0.37, 0.026), c, (0.6, 1.9, 0.12), lados=10, aneis=6)
    m.salvar(LOJA)

    m = Malha("neon_tesoura")  # 1,0 x 0,7 x 0,07
    luz, luz2 = "#FFD9A8", "#A9F0D2"
    for s in (-1, 1):
        m.caixa((0.60, 0.030, 0.030), (0.14, 0.35, 0), luz, 0.01, (0, 0, s * 17))
        for k in range(12):  # argolas
            a = math.tau * k / 12
            m.caixa((0.062, 0.030, 0.030), (-0.24 + 0.11 * math.cos(a), 0.35 - s * 0.155 + 0.11 * math.sin(a), 0), luz2, 0.01, (0, 0, math.degrees(a) + 90))
    m.bola(0.022, (0.02, 0.35, 0.01), OURO, lados=8, aneis=6)
    m.salvar(LOJA)

    m = Malha("letreiro_salao")
    m.caixa((5.0, 0.72, 0.10), (0, 0.38, 0), "pintura:" + PESSEGO, 0.05)
    for y in (0.10, 0.66):
        m.caixa((4.8, 0.05, 0.03), (0, y, 0.05), OURO, 0.01)
    m.tubo(0.24, 0.05, (-2.05, 0.38, 0.06), VINHO, (90, 0, 0), lados=24)
    m.bola(0.10, (-2.05, 0.38, 0.09), CREME, (0.5, 1.4, 0.2), lados=12, aneis=8)
    m.salvar(LOJA)


# --- o que se vende --------------------------------------------------------------------------------

def cartela(m, alt=0.17, larg=0.12):
    """Pendurado: a origem é o gancho, no alto, e a peça desce."""
    m.caixa((larg, alt, 0.006), (0, -alt / 2 - 0.01, 0), CREME, 0.003)
    m.caixa((larg, 0.035, 0.008), (0, -0.0275, 0), D, 0.003)


def produtos():
    m = Malha("frasco_xampu")
    m.caixa((0.075, 0.15, 0.05), (0, 0.078, 0), P, 0.02)
    m.caixa((0.055, 0.07, 0.003), (0, 0.075, 0.026), D, 0.001)
    m.tubo(0.012, 0.035, (0, 0.168, 0), CREME, lados=8)
    m.caixa((0.055, 0.016, 0.022), (0.012, 0.192, 0), CREME, 0.007)
    m.salvar(PROD)
    m = Malha("pote_creme")
    m.tubo(0.055, 0.06, (0, 0.03, 0), P, lados=16)
    m.tubo(0.058, 0.028, (0, 0.074, 0), D, lados=16)
    m.bola(0.014, (0, 0.09, 0), OURO, (1, 0.6, 1), lados=8, aneis=5)
    m.salvar(PROD)
    m = Malha("oleo_capilar")
    m.tubo(0.034, 0.085, (0, 0.0425, 0), P, lados=12)
    m.tubo(0.034, 0.02, (0, 0.095, 0), P, r2=0.014, lados=12)
    m.tubo(0.013, 0.05, (0, 0.125, 0), D, lados=8)
    m.bola(0.017, (0, 0.155, 0), D, (1, 1.2, 1), lados=8, aneis=6)
    m.salvar(PROD)
    m = Malha("caixa_tintura")
    m.caixa((0.085, 0.16, 0.055), (0, 0.08, 0), CREME, 0.006)
    m.caixa((0.087, 0.05, 0.057), (0, 0.028, 0), P, 0.006)
    m.bola(0.028, (0, 0.105, 0.027), P, (1, 1.25, 0.2), lados=12, aneis=6)
    m.caixa((0.03, 0.008, 0.002), (0, 0.062, 0.029), D, 0.001)
    m.salvar(PROD)
    m = Malha("secador_mao")
    m.tubo(0.045, 0.13, (0.0, 0.17, 0), P, (0, 0, 90), 0.038, 14)
    m.tubo(0.032, 0.05, (-0.088, 0.17, 0), D, (0, 0, 90), 0.036, 12)
    m.caixa((0.036, 0.13, 0.036), (0.03, 0.085, 0), P, 0.014, (0, 0, 8))
    m.caixa((0.09, 0.02, 0.07), (0.025, 0.01, 0), D, 0.008)
    m.salvar(PROD)
    m = Malha("vela_aroma")
    m.tubo(0.045, 0.075, (0, 0.0375, 0), P, lados=14)
    m.tubo(0.038, 0.004, (0, 0.077, 0), CREME, lados=12)
    m.tubo(0.003, 0.016, (0, 0.086, 0), ESCURO, lados=5)
    m.caixa((0.05, 0.03, 0.004), (0, 0.036, 0.044), D, 0.001)
    m.salvar(PROD)
    m = Malha("sais_banho")
    m.tubo(0.045, 0.10, (0, 0.05, 0), P, lados=14)
    m.tubo(0.03, 0.022, (0, 0.111, 0), MADEIRA, lados=10)
    m.caixa((0.06, 0.045, 0.004), (0, 0.05, 0.045), D, 0.001)
    m.salvar(PROD)
    m = Malha("roupao_rolo")
    m.tubo(0.062, 0.19, (0, 0.062, 0), P, (0, 0, 90), lados=16)
    m.tubo(0.034, 0.194, (0, 0.062, 0), D, (0, 0, 90), lados=12)
    m.tubo(0.0645, 0.022, (0, 0.062, 0), D, (0, 0, 90), lados=16)
    m.salvar(PROD)
    m = Malha("esmalte_vidro")
    m.tubo(0.026, 0.045, (0, 0.0225, 0), P, lados=12)
    m.tubo(0.026, 0.008, (0, 0.049, 0), P, r2=0.012, lados=12)
    m.tubo(0.012, 0.055, (0, 0.08, 0), D, r2=0.010, lados=10)
    m.salvar(PROD)
    m = Malha("escova_cabelo")
    cartela(m, 0.22, 0.11)
    m.caixa((0.058, 0.095, 0.022), (0, -0.095, 0.013), P, 0.01)
    m.caixa((0.020, 0.085, 0.018), (0, -0.18, 0.013), P, 0.008)
    for i in range(3):
        for j in range(4):
            m.bola(0.006, (-0.016 + i * 0.016, -0.065 - j * 0.02, 0.026), D, lados=5, aneis=4)
    m.salvar(PROD)
    m = Malha("kit_pentes")
    cartela(m, 0.18, 0.13)
    for k in range(2):
        x = -0.03 + k * 0.06
        m.caixa((0.012, 0.125, 0.008), (x - 0.014, -0.115, 0.009), P if k else D, 0.003)
        for j in range(8):
            m.bloco((0.022, 0.006, 0.005), (x + 0.002, -0.062 - j * 0.015, 0.009), P if k else D)
    m.salvar(PROD)
    m = Malha("kit_lixas")
    cartela(m, 0.18, 0.11)
    for k in range(3):
        m.caixa((0.022, 0.12, 0.006), (-0.032 + k * 0.032, -0.115, 0.008), (P, D, P)[k], 0.003)
    m.salvar(PROD)
    m = Malha("unhas_postica")
    cartela(m, 0.16, 0.14)
    for i in range(5):
        for j in range(2):
            m.bola(0.011, (-0.048 + i * 0.024, -0.075 - j * 0.045, 0.006), P if (i + j) % 2 else D, (1, 1.6, 0.4), lados=8, aneis=5)
    m.salvar(PROD)
    m = Malha("presilhas")
    cartela(m, 0.15, 0.13)
    for k in range(3):
        y = -0.065 - k * 0.032
        m.caixa((0.07, 0.012, 0.010), (0, y, 0.008), P, 0.004)
        for s in (-1, 1):
            m.bola(0.013, (s * 0.012, y, 0.016), D, (1.2, 1, 0.5), lados=8, aneis=5)
    m.salvar(PROD)
    m = Malha("mascara_sache")
    m.caixa((0.11, 0.15, 0.014), (0, -0.085, 0), P, 0.006)
    m.bola(0.036, (0, -0.085, 0.006), D, (0.85, 1.15, 0.15), lados=12, aneis=6)
    for s in (-1, 1):
        m.caixa((0.016, 0.004, 0.002), (s * 0.013, -0.078, 0.0125), P, 0.001)
    m.salvar(PROD)
    m = Malha("tatuagem_adesiva")
    m.caixa((0.12, 0.16, 0.005), (0, -0.09, 0), CREME, 0.002)
    m.caixa((0.12, 0.03, 0.007), (0, -0.025, 0), D, 0.002)
    for k in range(5):
        a = math.tau * k / 5
        m.caixa((0.014, 0.05, 0.003), (-0.025 + 0.012 * math.sin(a), -0.07 + 0.012 * math.cos(a), 0.004), P, 0.001, (0, 0, -72 * k))
    m.bola(0.018, (0.028, -0.125, 0.003), P, (0.6, 1.2, 0.1), (0, 0, -24), 8, 5)
    m.salvar(PROD)
    m = Malha("touca_cetim")
    m.bola(0.065, (0, -0.075, 0), P, (1, 0.9, 0.42), lados=14, aneis=8)
    m.tubo(0.058, 0.014, (0, -0.125, 0), D, lados=14)
    m.bola(0.012, (0, -0.012, 0), D, lados=6, aneis=5)
    m.salvar(PROD)
    m = Malha("joia_argola")
    m.caixa((0.075, 0.03, 0.06), (0, 0.015, 0), D, 0.008)
    for k in range(12):
        a = math.tau * k / 12
        m.bola(0.0075, (0.024 * math.cos(a), 0.056 + 0.024 * math.sin(a), 0), P, lados=6, aneis=4)
    m.bola(0.010, (0, 0.032, 0), "#BFE6EE", lados=8, aneis=5)
    m.salvar(PROD)


def bonecos():
    """O que o minijogo põe no tampo, visto de cima (fundo = -Z): mão, pés, rosto, costas, braço, bobes, bacia e pedras. A pele é `pintura`."""
    m = Malha("boneco_mao")
    m.caixa((0.20, 0.045, 0.15), (0, 0.0225, 0.04), P, 0.022)
    m.caixa((0.17, 0.052, 0.040), (0, 0.026, 0.125), VINHO, 0.015)
    for x, comp, a in ((-0.075, 0.125, 9), (-0.026, 0.155, 3), (0.026, 0.150, -3), (0.074, 0.115, -10)):
        r = math.radians(a)
        m.caixa((0.047, 0.038, comp), (x - math.sin(r) * comp / 2, 0.020, -0.03 - math.cos(r) * comp / 2), P, 0.017, (0, a, 0))
        m.bola(0.018, (x - math.sin(r) * (comp - 0.020), 0.038, -0.03 - math.cos(r) * (comp - 0.020)), D, (0.88, 0.32, 1.2), (0, a, 0), 10, 6)
    m.caixa((0.048, 0.040, 0.12), (0.125, 0.020, 0.035), P, 0.018, (0, -38, 0))
    m.bola(0.018, (0.150, 0.039, -0.002), D, (0.9, 0.35, 1.2), (0, -38, 0), 10, 6)
    m.salvar("oficina")
    m = Malha("boneco_cabeca")  # de frente, com a capa: as mechas da tinta caem por cima dela
    m.bola(0.155, (0, 0.0, 0.10), VINHO, (1.35, 0.06, 1.0), lados=26, aneis=7)
    m.bola(0.112, (0, 0.012, -0.12), D, (1.18, 0.24, 0.90), lados=24, aneis=9)
    m.bola(0.080, (0, 0.026, -0.105), P, (0.98, 0.34, 1.08), lados=20, aneis=10)
    m.bola(0.088, (0, 0.036, -0.170), D, (1.05, 0.34, 0.50), lados=18, aneis=9)
    for s in (-1, 1):
        for k in range(3):
            m.caixa((0.011, 0.004, 0.005), (s * 0.032 + (k - 1) * 0.009, 0.052 - 0.001 * abs(k - 1), -0.100 - 0.004 * abs(k - 1)), "#3A2A2A", 0.0015, (0, -(k - 1) * 30, 0))
        m.bola(0.014, (s * 0.045, 0.046, -0.074), "#E8806A", (1, 0.22, 0.7), lados=8, aneis=5)
    for k in range(5):
        m.caixa((0.009, 0.004, 0.005), ((k - 2) * 0.0075, 0.047, -0.058 - 0.002 * (k - 2) ** 2), "#9E3D3D", 0.0015, (0, (k - 2) * 18, 0))
    m.salvar("oficina")
    m = Malha("boneco_pes")
    for s in (-1, 1):
        x = s * 0.095
        m.caixa((0.120, 0.060, 0.13), (x, 0.030, -0.04), P, 0.028)
        m.caixa((0.098, 0.074, 0.10), (x, 0.037, 0.045), P, 0.034)
        m.caixa((0.112, 0.080, 0.035), (x, 0.040, 0.092), VINHO, 0.015)
        m.bola(0.021, (x - s * 0.036, 0.036, -0.112), P, (1.05, 1, 1.2), lados=10, aneis=7)
        m.bola(0.011, (x - s * 0.036, 0.055, -0.118), D, (1, 0.35, 1), lados=8, aneis=5)
        for k in range(4):
            q = 0.0155 - k * 0.0014
            m.bola(q, (x - s * (0.006 - k * 0.0225), 0.032, -0.112 + 0.004 * k * k), P, (0.95, 1, 1.2), lados=8, aneis=6)
            m.bola(q * 0.5, (x - s * (0.006 - k * 0.0225), 0.032 + q * 0.88, -0.117 + 0.004 * k * k), D, (1, 0.4, 1), lados=8, aneis=5)
    m.salvar("oficina")
    m = Malha("boneco_rosto")
    m.bola(0.13, (0, 0.022, 0), P, (0.92, 0.32, 1.08), lados=22, aneis=11)
    m.bola(0.135, (0, 0.018, -0.105), D, (0.98, 0.30, 0.42), lados=18, aneis=9)
    m.caixa((0.215, 0.05, 0.03), (0, 0.035, -0.075), CREME, 0.014)
    for s in (-1, 1):
        m.bola(0.025, (s * 0.122, 0.020, 0.010), P, (0.7, 0.6, 1.1), lados=10, aneis=6)
        for k in range(3):
            m.caixa((0.014, 0.004, 0.006), (s * 0.048 + (k - 1) * 0.012, 0.0610 - 0.0012 * abs(k - 1), -0.002 - 0.005 * abs(k - 1)), "#3A2A2A", 0.0015, (0, -(k - 1) * 30, 0))
        m.bola(0.020, (s * 0.066, 0.053, 0.040), "#E8806A", (1, 0.22, 0.7), lados=10, aneis=5)
    m.bola(0.012, (0, 0.062, 0.030), P, (1, 0.8, 1.3), lados=8, aneis=6)
    for k in range(5):
        m.caixa((0.013, 0.004, 0.006), ((k - 2) * 0.011, 0.0580 - 0.0008 * abs(k - 2), 0.073 - 0.003 * (k - 2) ** 2), "#9E3D3D", 0.0015, (0, (k - 2) * 18, 0))
    m.salvar("oficina")
    m = Malha("boneco_costas")
    m.caixa((0.52, 0.020, 0.30), (0, 0.010, 0), CREME, 0.009)
    m.caixa((0.25, 0.055, 0.23), (-0.01, 0.040, 0), P, 0.026)
    m.caixa((0.075, 0.050, 0.27), (-0.105, 0.040, 0), P, 0.024)
    m.bola(0.055, (-0.195, 0.045, 0), ESCURO, (1, 0.75, 1), lados=14, aneis=8)
    m.caixa((0.15, 0.064, 0.25), (0.165, 0.042, 0), D, 0.022)
    m.salvar("oficina")
    m = Malha("boneco_braco")
    m.caixa((0.70, 0.022, 0.30), (0, 0.011, 0), VINHO, 0.010)
    m.caixa((0.52, 0.055, 0.235), (-0.04, 0.0495, 0), P, 0.026)
    m.caixa((0.13, 0.066, 0.265), (-0.29, 0.052, 0), D, 0.026)
    m.caixa((0.13, 0.044, 0.150), (0.265, 0.044, 0), P, 0.021)
    for k in range(4):
        m.caixa((0.065, 0.026, 0.028), (0.345, 0.040, -0.052 + k * 0.034), P, 0.012)
    m.caixa((0.026, 0.060, 0.175), (0.205, 0.050, 0), OURO, 0.012)
    m.salvar("oficina")
    m = Malha("boneco_bobes")
    m.bola(0.15, (0, 0.012, 0), P, (1.1, 0.26, 0.85), lados=20, aneis=10)
    for i in range(3):
        for j in range(3):
            x, z = (i - 1) * 0.092, (j - 1) * 0.070
            m.tubo(0.027, 0.080, (x, 0.050 - 0.012 * abs(i - 1), z), D, (0, 0, 90), lados=12)
            m.tubo(0.030, 0.012, (x, 0.050 - 0.012 * abs(i - 1), z), P, (0, 0, 90), lados=12)
    m.salvar("oficina")
    m = Malha("boneco_bacia")
    m.tubo(0.17, 0.070, (0, 0.035, 0), P, r2=0.20, lados=24)
    m.tubo(0.180, 0.006, (0, 0.069, 0), D, lados=24)
    for k in range(9):
        a = k * 2.4
        m.bola(0.017, (0.045 * math.sqrt(k + 0.5) * math.cos(a), 0.073, 0.045 * math.sqrt(k + 0.5) * math.sin(a)), ("#C8433B", BRANCO, "#F4BE98")[k % 3], (1.2, 0.25, 0.8), (0, k * 40, 0), 8, 5)
    m.salvar("oficina")
    m = Malha("boneco_pedras")
    m.caixa((0.34, 0.018, 0.24), (0, 0.009, 0), "#C98F63", 0.008)
    m.caixa((0.29, 0.010, 0.19), (0, 0.021, 0), D, 0.005)
    for x, z, r in ((-0.09, -0.035, 0.042), (0.005, -0.045, 0.036), (0.09, -0.025, 0.045), (-0.045, 0.045, 0.038), (0.050, 0.050, 0.040)):
        m.bola(r, (x, 0.040, z), P, (1.1, 0.5, 0.85), (0, x * 400, 0), 14, 8)
    m.salvar("oficina")


if __name__ == "__main__":
    bonecos()
    estacoes()
    moveis()
    produtos()
