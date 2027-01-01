#!/usr/bin/env python3
"""As peças da manicure que faltavam no conjunto do Duet: a esponja de molhar, a bolinha de algodão do removedor e a toalha da mesa.
Origem = o lado que trabalha (y = 0), a mão vem de cima. Uso: python3 fontes_dados/salao_unhas_modelos.py"""
import math
from salao_modelos import Peca

CREME = "#FFF3E6"


def esponja():
    m = Peca("unhas_esponja")
    macia = lambda x, y, z: (x * (1 - 0.10 * math.cos(z * 60)), y + 0.0015 * math.sin(x * 190) * math.cos(z * 170), z)
    m.almofada((0.074, 0.016, 0.050), (0, 0.0085, 0), "#7FBFA6", 0.0078, m=(6, 1, 4), dobra=macia)
    m.almofada((0.072, 0.022, 0.048), (0, 0.0265, 0), "#F7C95C", 0.0105, m=(6, 1, 4), dobra=macia)
    for x, z, r in ((-0.020, -0.010, 0.0042), (0.004, 0.009, 0.0034), (0.022, -0.006, 0.0046), (-0.007, -0.014, 0.0028), (-0.026, 0.011, 0.0030), (0.014, 0.014, 0.0026), (0.010, -0.015, 0.0024)):
        m.bola(r, (x, 0.0372, z), "#DFA93C", (1, 0.22, 1), lados=10, aneis=5)
    m.salvar("oficina")


def algodao():
    m = Peca("unhas_algodao")
    for k, (x, y, z, r) in enumerate(((0, 0.015, 0, 0.0165), (0.011, 0.014, 0.004, 0.0125), (-0.011, 0.013, 0.003, 0.0125), (0.002, 0.013, -0.011, 0.0120), (-0.003, 0.013, 0.011, 0.0120), (0.005, 0.024, 0.002, 0.0110), (-0.006, 0.023, -0.003, 0.0105))):
        m.bola(r, (x, y, z), CREME if k % 2 else "#FFFFFF", (1, 0.92, 1), lados=14, aneis=8)
    m.salvar("oficina")


def toalha():
    m = Peca("unhas_toalha")  # 1 x 1: o jogo estica
    onda = lambda x, y, z: (x + 0.006 * math.sin(z * 9), y + (0.0022 * math.sin(x * 21 + z * 5) + 0.0016 * math.sin(z * 24)) * (1 if y > 0.005 else 0), z + 0.005 * math.sin(x * 8))
    m.almofada((1.0, 0.018, 1.0), (0, 0.009, 0), "#FBF1E6", 0.0088, m=(22, 1, 22), dobra=onda, quina=80)
    for z, e in ((-0.415, 0.030), (-0.365, 0.014), (0.415, 0.030), (0.365, 0.014)):
        m.almofada((0.994, 0.0250, e), (0, 0.0126, z), "#EFA79B", 0.0060, m=(22, 1, 1), dobra=onda, quina=80)
    m.salvar("oficina")


if __name__ == "__main__":
    esponja()
    algodao()
    toalha()
