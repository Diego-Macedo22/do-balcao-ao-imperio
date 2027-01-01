#!/usr/bin/env python3
"""Aspirador de pó manual (vertical, com copo transparente). Desenho próprio, sem marca. A boca anda pro +Z, pé no zero.
Nós que o jogo mexe: `cabeca` (fica rente ao chão quando o cabo inclina) e `po` (cresce no copo conforme enche).
Uso: python3 fontes_dados/equipamentos_modelos.py   (depois: godot --headless --import)"""
import math
from correios_modelos import Malha, VERDE, VERDE_E, CREME, LARANJA, ESCURO, METAL

TINTA, TINTA_E, CROMO, BORRACHA = "mttinta:" + VERDE, "mttinta:" + VERDE_E, "mtmetal:" + METAL, "mtborracha:#2B2F36"


def aspirador():
    m = Malha("aspirador")
    m.tubo(0.014, 0.50, (0, 0.33, 0), CROMO, lados=14)
    m.tubo(0.020, 0.05, (0, 0.56, 0), TINTA_E, lados=14)
    # copo do pó, com o filtro dentro
    m.tubo(0.030, 0.05, (0, 0.605, 0.012), TINTA_E, r2=0.052, lados=20)
    m.tubo(0.052, 0.17, (0, 0.715, 0.012), "vidro:#CFEFF2", lados=20)
    m.tubo(0.020, 0.13, (0, 0.735, 0.012), "mttela:" + CREME, r2=0.030, lados=14)
    m.tubo(0.055, 0.018, (0, 0.805, 0.012), LARANJA, lados=20)
    # motor com a grade de saída
    m.tubo(0.054, 0.12, (0, 0.872, 0.012), TINTA, r2=0.046, lados=20)
    for k in range(7):
        a = math.radians(-60 + k * 20)
        m.caixa((0.006, 0.06, 0.006), (math.sin(a) * 0.052, 0.87, 0.012 + math.cos(a) * 0.052), ESCURO, 0.002)
    m.bola(0.046, (0, 0.932, 0.012), TINTA_E, (1, 0.45, 1), lados=18, aneis=8)
    # alça em arco, atrás
    pts = []
    for k in range(11):
        a = math.radians(-80 + k * 20)
        pts.append((0, 0.955 + math.sin(a) * 0.085, -0.055 - math.cos(a) * 0.045))
    for a, b in zip(pts, pts[1:]):
        d = [b[i] - a[i] for i in range(3)]
        c = math.sqrt(sum(x * x for x in d))
        m.tubo(0.013, c + 0.010, tuple((a[i] + b[i]) / 2 for i in range(3)), BORRACHA, (math.degrees(math.atan2(d[2], d[1])), 0, 0), lados=10)
    m.caixa((0.030, 0.030, 0.070), (0, 0.865, -0.045), TINTA_E, 0.010)
    m.caixa((0.030, 0.026, 0.070), (0, 1.030, -0.045), TINTA_E, 0.010)
    m.bola(0.010, (0, 1.045, -0.012), LARANJA, lados=10, aneis=6)  # o botão
    m.no("po", (0, 0.632, 0.012))
    m.tubo(0.047, 0.10, (0, 0.05, 0), "#9A8266", lados=16)
    for k in range(6):
        a = math.tau * k / 6
        m.bola(0.017, (math.cos(a) * 0.026, 0.10, math.sin(a) * 0.026), "#85705A" if k % 2 else "#B0987A", (1, 0.6, 1), lados=8, aneis=5)
    m.no("cabeca", (0, 0.055, 0))
    m.bola(0.026, (0, 0.010, 0), BORRACHA, lados=12, aneis=8)
    m.caixa((0.27, 0.046, 0.115), (0, -0.020, 0.045), TINTA, 0.020)
    m.caixa((0.255, 0.016, 0.020), (0, -0.012, 0.100), LARANJA, 0.006)
    m.caixa((0.275, 0.012, 0.120), (0, -0.046, 0.045), BORRACHA, 0.005)
    for s in (-1, 1):
        m.bola(0.011, (s * 0.085, -0.004, 0.103), "#FFF6CC", (1, 0.7, 0.5), lados=10, aneis=6)  # farolzinho
        m.tubo(0.020, 0.016, (s * 0.105, -0.035, -0.020), BORRACHA, (0, 0, 90), lados=12)
    m.salvar("ferramentas")


aspirador()
