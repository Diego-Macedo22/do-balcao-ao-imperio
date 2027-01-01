#!/usr/bin/env python3
"""Modelos dos ofícios: as ferramentas da costura, a joalheria e a arena dos encontros geek (.glb em assets/modelos/).

Uso: python3 fontes_dados/oficios_modelos.py [costura|joias|encontro]     depois: godot --headless --import
"""
import math
import sys

from correios_modelos import Malha, METAL, ESCURO, BRANCO, AMARELO

AGULHA = "#DDE2E8"


def costura():
    m = Malha("cost_tesoura")  # aponta pra +X; as duas metades giram no parafuso, na origem
    for nome, s in (("LaminaA", 1), ("LaminaB", -1)):
        m.no(nome, (0, 0, 0))
        y = 0.004 * s
        m.caixa((0.110, 0.005, 0.013), (0.052, y, 0.003 * s), AGULHA, 0.002, (0, 2.5 * s, 0))
        m.caixa((0.075, 0.009, 0.013), (-0.040, y, 0.006 * s), "pintura:#D9382E", 0.004, (0, -14 * s, 0))
        cx, cz = -0.098, 0.022 * s
        for k in range(12):  # o anel do dedo
            a = k * math.tau / 12
            m.caixa((0.014, 0.011, 0.010), (cx + math.cos(a) * 0.024, y, cz + math.sin(a) * 0.019), "pintura:#D9382E", 0.004, (0, -math.degrees(a) + 90, 0))
    m.no("Eixo", (0, 0, 0))
    m.tubo(0.006, 0.020, (0, 0, 0), METAL, lados=10)
    m.salvar("oficina")

    m = Malha("cost_maquina")  # a agulha desce na origem; o corpo fica atrás e à direita pra não tapar o risco
    m.caixa((0.56, 0.010, 0.30), (0.02, -0.010, -0.06), BRANCO, 0.004)
    m.caixa((0.060, 0.004, 0.075), (0, 0.000, 0.0), METAL, 0.002)
    m.caixa((0.14, 0.24, 0.13), (0.285, 0.115, -0.09), "pintura:#C9607F", 0.030)
    m.caixa((0.40, 0.085, 0.10), (0.145, 0.235, -0.10), "pintura:#C9607F", 0.030)
    m.caixa((0.075, 0.13, 0.075), (0.0, 0.190, -0.055), "pintura:#C9607F", 0.022)
    m.caixa((0.16, 0.012, 0.005), (0.17, 0.238, -0.048), "detalhe:#F6F1E7", 0.002)
    m.tubo(0.020, 0.05, (0.20, 0.303, -0.10), "#F2B33D", lados=12)
    m.tubo(0.026, 0.006, (0.20, 0.281, -0.10), "#8F6038", lados=12)
    m.tubo(0.0018, 0.20, (0.10, 0.300, -0.085), "#F2B33D", (0, 0, 84), lados=6)
    for k, c in enumerate(("#F2B33D", "#4BA3A0", "#F6F1E7")):
        m.tubo(0.009, 0.010, (0.245 + k * 0.030, 0.165, -0.022), c, (90, 0, 0), lados=12)
    m.caixa((0.008, 0.070, 0.008), (0.012, 0.085, -0.018), METAL, 0.002)
    for s in (-1, 1):  # o pé calcador, aberto no meio pra se ver o risco
        m.caixa((0.008, 0.005, 0.045), (0.011 * s, 0.010, 0.006), METAL, 0.002, (-5, 0, 0))
    m.caixa((0.030, 0.006, 0.010), (0, 0.012, -0.016), METAL, 0.002)
    m.no("Agulha", (0, 0, 0))
    m.tubo(0.0022, 0.10, (0, 0.062, 0), AGULHA, lados=8)
    m.tubo(0.0050, 0.034, (0, 0.120, 0), METAL, lados=8)
    m.no("Volante", (0.372, 0.215, -0.10))
    m.tubo(0.048, 0.022, (0, 0, 0), "detalhe:#F6F1E7", (0, 0, 90), lados=20)
    for k in range(4):
        m.caixa((0.024, 0.014, 0.034), (0.002, 0.026 * math.sin(k * math.pi / 2), 0.026 * math.cos(k * math.pi / 2)), METAL, 0.003)
    m.salvar("oficina")

    m = Malha("cost_botao")
    m.tubo(0.074, 0.006, (0, 0.005, 0), "pintura:#F7F2E6", r2=0.078, lados=40)
    m.tubo(0.078, 0.007, (0, 0.0115, 0), "pintura:#F7F2E6", r2=0.072, lados=40)
    for k in range(40):  # o friso da beirada
        a = k * math.tau / 40
        m.caixa((0.0095, 0.004, 0.006), (math.cos(a) * 0.058, 0.0155, math.sin(a) * 0.058), "pintura:#F7F2E6", 0.0, (0, -math.degrees(a) + 90, 0))
    for x in (-0.024, 0.024):
        for z in (-0.024, 0.024):
            m.tubo(0.0095, 0.002, (x, 0.0145, z), "detalhe:#4A3428", lados=14)
    m.salvar("oficina")

    m = Malha("cost_agulha")  # deitada, a ponta na origem
    m.tubo(0.0048, 0.105, (0.040, 0.030, 0.022), AGULHA, (0, 30, 58), r2=0.0014, lados=8)
    m.salvar("oficina")

    m = Malha("cost_alfinete")  # em pé, a ponta na origem
    m.tubo(0.0024, 0.060, (0, 0.030, 0), AGULHA, lados=6)
    m.bola(0.0095, (0, 0.062, 0), "pintura:#D9382E", lados=10, aneis=6)
    m.salvar("oficina")

    m = Malha("cost_carretel")
    m.tubo(0.040, 0.010, (0, 0.005, 0), "detalhe:#C9965B", lados=20)
    m.tubo(0.040, 0.010, (0, 0.095, 0), "detalhe:#C9965B", lados=20)
    for k in range(9):
        m.tubo(0.032 + 0.0012 * (k % 2), 0.0088, (0, 0.0145 + k * 0.0088, 0), "pintura:#F2B33D", lados=20)
    m.tubo(0.012, 0.004, (0, 0.101, 0), ESCURO, lados=12)
    m.salvar("oficina")

    m = Malha("cost_desmanchador")  # a forquilha na origem, o cabo pra perto de quem usa
    m.tubo(0.0026, 0.045, (0.010, 0.014, 0.016), AGULHA, (55, 25, 0), lados=8)
    m.tubo(0.0022, 0.016, (-0.002, 0.005, 0.006), AGULHA, (55, -25, 0), lados=8)
    m.tubo(0.0075, 0.075, (0.032, 0.050, 0.064), "pintura:#2F6FD6", (55, 25, 0), lados=12)
    m.salvar("oficina")


OURO, CRISTAL = "pintura:#F2B632", "detalhe:#EAF6FF"


def _aro(m, raio, esp, n=48, esc=(1, 1), em=(0, 0, 0), alto=1.0, cor=OURO, aneis=12):
    """Aro liso (toro); `alto` estica a seção em pé, pra aliança de chapa larga."""
    vs, ns, ts = [], [], []
    for j in range(aneis + 1):
        t = math.tau * j / aneis
        for i in range(n + 1):
            a = math.tau * i / n
            c, s_, r = math.cos(a), math.sin(a), raio + esp * math.sin(t)
            vs.append((c * r * esc[0], math.cos(t) * esp * alto, s_ * r * esc[1]))
            v = (c * math.sin(t) / esc[0], math.cos(t) / alto, s_ * math.sin(t) / esc[1])
            q = math.sqrt(sum(x * x for x in v)) or 1.0
            ns.append(tuple(x / q for x in v))
    w = n + 1
    for j in range(aneis):
        for i in range(n):
            k = j * w + i
            ts += [k, k + 1, k + w + 1, k, k + w + 1, k + w]
    m._por(cor, vs, ns, ts, (0, 0, 0), em)


def _gema(m, x, z, r, y=0.012, garras=4):
    """Pedra lapidada na garra: mesa chata em cima, coroa e as unhas de metal em volta."""
    m.tubo(r * 1.02, r * 0.5, (x, y - r * 0.1, z), OURO, r2=r * 1.12, lados=12)
    m.tubo(r, r * 0.45, (x, y + r * 0.25, z), CRISTAL, r2=r * 0.62, lados=8)
    m.tubo(r * 0.62, r * 0.06, (x, y + r * 0.50, z), CRISTAL, lados=8)
    for k in range(garras):
        a = (k + 0.5) * math.tau / garras
        m.bola(r * 0.20, (x + math.cos(a) * r * 0.95, y + r * 0.36, z + math.sin(a) * r * 0.95), OURO, lados=8, aneis=5)


def joias():
    m = Malha("joia_anel")
    _aro(m, 0.062, 0.0075, 40)
    _gema(m, 0, 0.064, 0.019, 0.013)
    for s in (-1, 1):
        _gema(m, s * 0.026, 0.057, 0.0075, 0.011, 3)
    m.salvar("oficina")

    m = Malha("joia_alianca")
    _aro(m, 0.063, 0.0058, 56, em=(0, 0.012, 0), alto=2.3)
    for y in (0.004, 0.020):  # os dois frisos da borda
        _aro(m, 0.0675, 0.0016, 56, em=(0, y, 0))
    m.salvar("oficina")

    m = Malha("joia_colar")
    for k in range(46):  # elos alternados, de chapa e de quina
        a = (k + 0.5) * math.tau / 46
        x, z = math.cos(a) * 0.088, math.sin(a) * 0.082 - 0.006
        g = math.degrees(math.atan2(math.cos(a) * 0.082, -math.sin(a) * 0.088))
        m.caixa((0.0135, 0.0030 if k % 2 else 0.0075, 0.0075 if k % 2 else 0.0030), (x, 0.005, z), OURO, 0.0014, (0, -g, 0))
    m.tubo(0.0035, 0.012, (0, 0.006, 0.079), OURO, (90, 0, 0), lados=8)
    _gema(m, 0, 0.096, 0.015, 0.011)
    m.caixa((0.016, 0.006, 0.007), (0, 0.005, -0.088), OURO, 0.002)  # o fecho, onde vai o carimbo
    m.salvar("oficina")

    m = Malha("joia_brincos")
    for s in (-1, 1):
        _aro(m, 0.017, 0.0030, 18, em=(s * 0.045, 0.005, -0.040))
        m.tubo(0.0026, 0.040, (s * 0.045, 0.006, -0.004), OURO, (90, 0, 0), lados=8)
        _gema(m, s * 0.045, 0.034, 0.016, 0.011)
        m.bola(0.0055, (s * 0.045, 0.006, 0.058), OURO, lados=10, aneis=6)
    m.salvar("oficina")

    m = Malha("joia_relogio")
    m.tubo(0.046, 0.016, (0, 0.010, 0), OURO, lados=36)
    m.tubo(0.040, 0.003, (0, 0.019, 0), "#FBF6EA", lados=36)
    _aro(m, 0.043, 0.0035, 36, em=(0, 0.019, 0))
    for k in range(12):
        a = k * math.tau / 12
        m.caixa((0.0016, 0.001, 0.007 if k % 3 == 0 else 0.0035), (math.sin(a) * 0.034, 0.0212, math.cos(a) * 0.034), "#2A2D33", 0.0, (0, math.degrees(a), 0))
    m.caixa((0.0028, 0.0012, 0.020), (0.006, 0.0220, -0.007), "#2A2D33", 0.0, (0, -40, 0))
    m.caixa((0.0020, 0.0012, 0.030), (-0.010, 0.0222, -0.010), "#2A2D33", 0.0, (0, 45, 0))
    m.tubo(0.006, 0.010, (0.050, 0.010, 0), OURO, (0, 0, 90), lados=12)
    for s in (-1, 1):  # a pulseira de elos
        for k in range(5):
            w = 0.036 - k * 0.0022
            m.caixa((w, 0.008, 0.0105), (0, 0.006, s * (0.051 + k * 0.0115)), OURO, 0.003)
            m.caixa((w * 0.34, 0.0095, 0.0105), (0, 0.006, s * (0.051 + k * 0.0115)), OURO, 0.003)
    m.no("Segundos", (0, 0.0240, 0))
    m.caixa((0.0013, 0.0010, 0.042), (0, 0, -0.012), "#D9382E", 0.0)
    m.tubo(0.0025, 0.002, (0, 0.001, 0), "#D9382E", lados=10)
    m.salvar("oficina")

    # os instrumentos: de mão (a ponta que trabalha fica na origem) e os de mesa
    m = Malha("jo_lupa")
    _aro(m, 0.041, 0.0055, 40, em=(0, 0.006, 0), cor="#2A2D33")
    m.tubo(0.037, 0.003, (0, 0.006, 0), "vidro:#CFE8F5", lados=28)
    m.tubo(0.009, 0.070, (0.052, 0.007, 0.052), "pintura:#2F6FD6", (90, 45, 0), r2=0.007, lados=12)
    m.salvar("oficina")

    m = Malha("jo_luz")
    m.tubo(0.020, 0.030, (0, 0.022, 0.012), METAL, (62, 0, 0), r2=0.014, lados=16)
    m.tubo(0.017, 0.004, (0, 0.016, -0.001), "#FFF3B8", (62, 0, 0), lados=16)
    m.tubo(0.013, 0.070, (0, 0.046, 0.056), "pintura:#2F6FD6", (62, 0, 0), lados=14)
    m.caixa((0.010, 0.006, 0.014), (0, 0.055, 0.048), "#D9382E", 0.002, (-28, 0, 0))
    m.salvar("oficina")

    m = Malha("jo_ima")
    for k in range(15):  # a ferradura, com as pontas prateadas pra peça
        a = math.pi * (k + 0.5) / 15
        m.caixa((0.016, 0.018, 0.012), (math.cos(a) * 0.028, 0.012, 0.018 + math.sin(a) * 0.028), "#D9382E", 0.003, (0, -math.degrees(a) + 90, 0))
    for s in (-1, 1):
        m.caixa((0.016, 0.018, 0.026), (s * 0.028, 0.012, 0.006), "#D9382E", 0.003)
        m.caixa((0.0165, 0.0185, 0.016), (s * 0.028, 0.012, -0.014), METAL, 0.003)
    m.salvar("oficina")

    m = Malha("jo_medidor")
    m.tubo(0.0022, 0.030, (0, 0.006, 0.014), METAL, (80, 0, 0), r2=0.0008, lados=8)
    m.caixa((0.030, 0.020, 0.030), (0, 0.012, 0.040), ESCURO, 0.006)
    m.caixa((0.046, 0.024, 0.085), (0, 0.014, 0.092), "detalhe:#F6F1E7", 0.008)
    m.caixa((0.040, 0.004, 0.022), (0, 0.026, 0.072), ESCURO, 0.002)
    m.tubo(0.007, 0.004, (0, 0.027, 0.108), "#1F9D5C", lados=12)
    m.salvar("oficina")

    m = Malha("jo_balanca")
    m.caixa((0.20, 0.026, 0.17), (0, 0.013, 0), "detalhe:#F6F1E7", 0.008)
    m.tubo(0.070, 0.008, (0, 0.038, -0.006), METAL, lados=36)
    m.tubo(0.030, 0.010, (0, 0.030, -0.006), ESCURO, lados=20)
    m.caixa((0.080, 0.004, 0.022), (-0.03, 0.027, 0.071), "#9FD8C0", 0.002)
    for k in range(2):
        m.tubo(0.007, 0.004, (0.045 + k * 0.024, 0.027, 0.071), ("#1F9D5C", "#D9382E")[k], lados=12)
    m.salvar("oficina")

    m = Malha("jo_toque")
    m.caixa((0.17, 0.012, 0.12), (0, 0.006, 0), "tampo:#8F6038", 0.004)
    m.caixa((0.125, 0.018, 0.085), (-0.008, 0.019, -0.004), "#23252B", 0.005)
    m.tubo(0.014, 0.036, (0.068, 0.030, -0.034), "vidro:#CFE8D5", lados=14)
    m.tubo(0.011, 0.022, (0.068, 0.024, -0.034), "#7FC86A", lados=14)
    m.tubo(0.009, 0.014, (0.068, 0.054, -0.034), ESCURO, lados=12)
    m.salvar("oficina")

    # o balcão da joalheria: gavetas de veludo, expositor com colar, luminária e letreiro
    cor, mad = "#4A3B7C", "#8F6038"
    m = Malha("est_joias")
    l = 1.7
    m.caixa((l, 0.05, 0.76), (0, 0.735, 0.0), "tampo:" + mad, 0.018)
    for s in (-1, 1):
        m.caixa((0.34, 0.62, 0.62), (s * (l / 2 - 0.20), 0.38, -0.02), "pintura:" + cor, 0.025)
        for y in (0.22, 0.42, 0.60):
            m.caixa((0.27, 0.15, 0.02), (s * (l / 2 - 0.20), y, 0.30), "detalhe:" + BRANCO, 0.012)
            m.tubo(0.014, 0.022, (s * (l / 2 - 0.20), y + 0.02, 0.318), AMARELO, (90, 0, 0), lados=12)
        m.caixa((0.36, 0.06, 0.58), (s * (l / 2 - 0.20), 0.035, -0.02), ESCURO, 0.012)
    m.caixa((l, 0.62, 0.045), (0, 1.07, -0.355), "pintura:" + cor, 0.02)
    m.caixa((l - 0.10, 0.52, 0.02), (0, 1.07, -0.332), "#E9DDF7", 0.015)
    for s in (-1, 1):  # bustos de veludo com colar
        x = s * 0.60
        m.caixa((0.20, 0.03, 0.12), (x, 0.775, -0.25), mad, 0.01)
        m.tubo(0.050, 0.17, (x, 0.875, -0.25), "#2B2F4A", r2=0.085, lados=18)
        m.bola(0.085, (x, 0.965, -0.25), "#2B2F4A", (1.05, 0.55, 0.7), lados=18, aneis=10)
        m.tubo(0.034, 0.09, (x, 1.03, -0.25), "#2B2F4A", lados=16)
        for k in range(15):
            a = math.pi * (k + 0.5) / 15
            m.bola(0.0085, (x + math.cos(a) * 0.066, 1.000 - math.sin(a) * 0.055, -0.182 + 0.012 * math.sin(a)), AMARELO if s < 0 else "#E6EAF0", lados=10, aneis=6)
        m.bola(0.016, (x, 0.930, -0.168), "#D0103A" if s < 0 else "#12935A", (1, 1.2, 0.7), lados=8, aneis=5)
    for k in range(3):  # bandejas de anéis na parede
        m.caixa((0.22, 0.13, 0.03), (-0.25 + k * 0.25, 1.18, -0.315), "#2B2F4A", 0.008)
        for q in range(6):
            m.tubo(0.016, 0.008, (-0.325 + k * 0.25 + (q % 3) * 0.075, 1.21 - (q // 3) * 0.055, -0.296), AMARELO if (q + k) % 3 else "#E6EAF0", (90, 0, 0), lados=14)
            m.bola(0.0075, (-0.325 + k * 0.25 + (q % 3) * 0.075, 1.227 - (q // 3) * 0.055, -0.290), ("#EAF6FF", "#D0103A", "#12935A")[(q + k) % 3], lados=8, aneis=5)
    m.tubo(0.010, 0.34, (0.30, 0.92, -0.27), METAL, lados=10)
    m.tubo(0.010, 0.22, (0.24, 1.10, -0.20), METAL, (60, -30, 0), lados=10)
    m.tubo(0.060, 0.060, (0.18, 1.12, -0.13), AMARELO, r2=0.030, lados=18)
    m.tubo(0.050, 0.008, (0.18, 1.088, -0.13), "#FFF3B8", lados=18)
    m.tubo(0.055, 0.016, (0.30, 0.768, -0.27), ESCURO, lados=18)
    m.caixa((0.30, 0.08, 0.02), (0, 0.84, -0.318), "#2B2F4A", 0.006)
    m.tubo(0.030, 0.020, (0, 1.375, -0.345), "#EAF6FF", (90, 0, 0), r2=0.018, lados=8)  # o brilhante do letreiro
    m.salvar("loja/roupas")


def encontro():
    """A arena dos encontros geek: mesa, palco, placar, troféu e o jogo de cada mesa (origem no tampo)."""
    ROXO, CLARO, MAD = "pintura:#7A3FB0", "detalhe:#F6F1E7", "tampo:#C08A55"
    m = Malha("enc_mesa")
    m.caixa((1.00, 0.05, 0.80), (0, 0.695, 0), MAD, 0.018)
    m.caixa((0.88, 0.008, 0.66), (0, 0.722, 0), "tecido:#3A2C5E", 0.003)
    m.caixa((0.94, 0.06, 0.74), (0, 0.645, 0), ROXO, 0.012)
    for x in (-0.44, 0.44):
        m.caixa((0.055, 0.62, 0.055), (x, 0.31, -0.33), ROXO, 0.012)
        m.caixa((0.055, 0.62, 0.055), (x, 0.31, 0.33), ROXO, 0.012)
        m.caixa((0.04, 0.04, 0.62), (x, 0.14, 0), METAL, 0.008)
    for z in (-0.375, 0.375):  # a etiqueta do lado de cada um
        m.caixa((0.22, 0.045, 0.012), (0, 0.645, z), AMARELO, 0.005)
    m.salvar("oficina")

    m = Malha("enc_palco")
    m.caixa((2.00, 0.13, 1.60), (0, 0.065, 0), ROXO, 0.02)
    m.caixa((1.94, 0.03, 1.54), (0, 0.145, 0), MAD, 0.012)
    m.tubo(0.52, 0.006, (0, 0.161, 0), "tecido:#E0457B", lados=40)
    m.tubo(0.44, 0.008, (0, 0.161, 0), "tecido:#F4C7D6", lados=40)
    m.caixa((0.80, 0.075, 0.26), (0, 0.0375, 0.92), ROXO, 0.012)
    m.caixa((0.74, 0.012, 0.22), (0, 0.078, 0.92), AMARELO, 0.004)
    for x in (-0.93, 0.93):
        m.caixa((0.08, 2.05, 0.08), (x, 1.15, -0.72), CLARO, 0.015)
        m.bola(0.065, (x, 2.22, -0.72), AMARELO)
    m.caixa((1.96, 0.16, 0.07), (0, 2.08, -0.72), CLARO, 0.02)
    for k in range(18):  # a cortina em pregas
        m.caixa((0.110, 1.84, 0.045 + 0.022 * (k % 2)), (-0.875 + k * 0.103, 1.09, -0.735), "tecido:#8E2F6B" if k % 2 else "tecido:#A83A80", 0.018)
    for k in range(9):
        m.bola(0.030, (-0.80 + k * 0.20, 2.08, -0.675), "#FFE9A8", lados=10, aneis=6)
    for k in range(10):  # a beira do palco acesa
        m.bola(0.022, (-0.90 + k * 0.20, 0.105, 0.805), "#FFE9A8", lados=8, aneis=5)
    m.salvar("oficina")

    m = Malha("enc_placar")
    m.caixa((1.84, 1.28, 0.05), (0, 1.36, 0), "#16213A", 0.012)
    for y in (0.71, 2.01):
        m.caixa((1.92, 0.07, 0.085), (0, y, 0), ROXO, 0.02)
    for x in (-0.935, 0.935):
        m.caixa((0.07, 1.36, 0.085), (x, 1.36, 0), ROXO, 0.02)
        m.caixa((0.07, 0.70, 0.07), (x * 0.86, 0.36, 0), METAL, 0.015)
        m.caixa((0.09, 0.05, 0.48), (x * 0.86, 0.025, 0), METAL, 0.015)
        m.bola(0.055, (x, 2.07, 0), AMARELO)
    for s in (-1, 1):
        m.caixa((1.70, 0.010, 0.006), (0, 1.745, 0.027 * s), AMARELO, 0.002)
    m.caixa((0.34, 0.10, 0.07), (0, 2.09, 0), AMARELO, 0.025)
    m.salvar("oficina")

    m = Malha("enc_trofeu")
    O = "pintura:#F2B632"
    m.caixa((0.17, 0.07, 0.17), (0, 0.035, 0), "#5A3424", 0.012)
    m.caixa((0.09, 0.028, 0.005), (0, 0.036, 0.087), O, 0.002)
    m.tubo(0.055, 0.025, (0, 0.082, 0), O, r2=0.030, lados=20)
    m.tubo(0.018, 0.09, (0, 0.135, 0), O, lados=14)
    m.bola(0.028, (0, 0.165, 0), O, esc=(1, 0.7, 1))
    m.tubo(0.040, 0.07, (0, 0.210, 0), O, r2=0.088, lados=24)
    m.tubo(0.088, 0.08, (0, 0.285, 0), O, r2=0.100, lados=24)
    m.tubo(0.084, 0.006, (0, 0.322, 0), "#8A5A12", lados=24)
    for s in (-1, 1):  # as alças
        for k in range(7):
            a = math.radians(-80 + k * 27)
            m.caixa((0.016, 0.030, 0.016), (s * (0.090 + 0.050 * math.cos(a)), 0.265 + 0.052 * math.sin(a), 0), O, 0.005, (0, 0, s * math.degrees(a)))
    m.bola(0.030, (0, 0.285, 0.088), "#FFF3B8", esc=(1, 1, 0.5))
    m.salvar("oficina")

    m = Malha("enc_cartas")
    for z, c in ((0.22, "#D9382E"), (-0.22, "#2F6FD6")):
        m.caixa((0.62, 0.005, 0.30), (0, 0.004, z), "tecido:" + c, 0.002)
        m.caixa((0.085, 0.045, 0.115), (0.24, 0.028, z), c, 0.005)
        m.caixa((0.066, 0.004, 0.090), (0.24, 0.052, z), AMARELO, 0.002)
        for k in range(4):  # a mão em leque
            s = 1 if z > 0 else -1
            m.caixa((0.070, 0.085, 0.004), (-0.06 + 0.042 * k, 0.050, s * (0.335 + 0.003 * k)), CLARO, 0.002, (-18 * s, 0, 12 - 8 * k))
    m.caixa((0.090, 0.016, 0.120), (-0.40, 0.010, 0), ESCURO, 0.004)
    for k in range(5):
        m.tubo(0.014, 0.008, (0.40, 0.006 + 0.0085 * k, 0.03), (AMARELO, "#4BA3A0")[k % 2], lados=14)
    m.salvar("oficina")

    m = Malha("enc_tabuleiro")
    m.caixa((0.66, 0.012, 0.48), (0, 0.006, 0), "pintura:#2E7D5B", 0.004)
    m.caixa((0.60, 0.003, 0.42), (0, 0.0125, 0), CLARO, 0.001)
    for z, c in ((0.10, "#D9382E"), (-0.10, "#2F6FD6")):
        for k in range(4):
            m.caixa((0.125, 0.003, 0.125), (-0.24 + 0.16 * k, 0.0145, z), c if k < 3 else AMARELO, 0.002)
            m.caixa((0.095, 0.003, 0.095), (-0.24 + 0.16 * k, 0.0155, z), "#FFF3D6", 0.001)
    for k in range(3):
        m.caixa((0.060, 0.018 + 0.006 * k, 0.085), (0.40, 0.010 + 0.003 * k, -0.24 + 0.12 * k), ("#8C4FB0", "#4BA3A0", AMARELO)[k], 0.004)
    for n, z, c in (("Peao1", 0.10, "pintura:#D9382E"), ("Peao2", -0.10, "pintura:#2F6FD6")):
        m.no(n, (-0.24, 0.018, z))
        m.tubo(0.030, 0.014, (0, 0.007, 0), c, lados=18)
        m.tubo(0.022, 0.050, (0, 0.038, 0), c, r2=0.010, lados=18)
        m.bola(0.019, (0, 0.070, 0), c)
    m.no("Dado", (0.0, 0.036, 0.0))
    m.caixa((0.040, 0.040, 0.040), (0, 0, 0), CLARO, 0.007)
    for e in ((0, 0.0205, 0), (0.010, 0.010, 0.0205), (-0.010, -0.010, 0.0205), (0.0205, 0.010, 0.010), (0.0205, 0, 0), (0.0205, -0.010, -0.010)):
        m.bola(0.0042, e, ESCURO, lados=6, aneis=4)
    m.salvar("oficina")

    def controle(x, z, c, s):
        m.caixa((0.105, 0.024, 0.055), (x, 0.020, z), "pintura:" + c, 0.010)
        for d in (-1, 1):
            m.caixa((0.032, 0.026, 0.050), (x + d * 0.046, 0.017, z + 0.022 * s), "pintura:" + c, 0.011, (0, 14 * d * s, 0))
            m.tubo(0.009, 0.010, (x + d * 0.020, 0.036, z + 0.010 * s), ESCURO, lados=10)
        for k in range(3):
            m.tubo(0.0045, 0.006, (x + 0.030 + 0.010 * k, 0.034, z - 0.012 * s), (AMARELO, "#4BE0C4", "#F06AA0")[k], lados=8)

    m = Malha("enc_console")
    m.caixa((0.56, 0.34, 0.060), (0, 0.27, 0), ESCURO, 0.012)
    m.caixa((0.09, 0.09, 0.040), (0, 0.060, 0), METAL, 0.008)
    m.caixa((0.28, 0.018, 0.17), (0, 0.010, 0), ESCURO, 0.006)
    m.caixa((0.16, 0.042, 0.19), (0.37, 0.022, 0), "pintura:#F6F1E7", 0.010)
    m.caixa((0.10, 0.006, 0.006), (0.37, 0.030, 0.096), "#4BE0C4", 0.001)
    controle(-0.04, 0.29, "#D9382E", 1)
    controle(0.04, -0.29, "#2F6FD6", -1)
    m.salvar("oficina")

    m = Malha("enc_pc")
    for s, c in ((1, "#D9382E"), (-1, "#2F6FD6")):
        m.caixa((0.46, 0.30, 0.034), (0, 0.24, 0.055 * s), ESCURO, 0.010)
        m.caixa((0.050, 0.10, 0.030), (0, 0.060, 0.045 * s), METAL, 0.006)
        m.caixa((0.20, 0.014, 0.10), (0, 0.008, 0.065 * s), ESCURO, 0.005)
        m.caixa((0.30, 0.016, 0.105), (-0.03 * s, 0.010, 0.26 * s), ESCURO, 0.005)
        for l in range(3):
            for k in range(9):
                m.caixa((0.026, 0.008, 0.024), (-0.03 * s - 0.124 + 0.031 * k, 0.021, (0.230 + 0.030 * l) * s), c if (k + l) % 4 == 0 else "#4A4F5C", 0.003)
        m.bola(0.026, (0.19 * s, 0.014, 0.26 * s), c, esc=(0.8, 0.6, 1.25))
    m.caixa((0.14, 0.34, 0.24), (0.41, 0.17, 0), "pintura:#2A2D33", 0.012)
    for s in (-1, 1):
        m.tubo(0.040, 0.006, (0.41, 0.24, 0.122 * s), "#4BE0C4", (90, 0, 0), lados=18)
        m.tubo(0.040, 0.006, (0.41, 0.12, 0.122 * s), "#F06AA0", (90, 0, 0), lados=18)
    m.salvar("oficina")

    m = Malha("enc_mobile")
    g = math.degrees(0.9)
    for s, c in ((1, "#D9382E"), (-1, "#2F6FD6")):
        m.caixa((0.175, 0.100, 0.014), (0, 0.0795, 0.2155 * s), "pintura:" + c, 0.006, (-g * s, 0, 0))
        m.caixa((0.11, 0.050, 0.014), (0, 0.030, 0.180 * s), METAL, 0.004, (20 * s, 0, 0))
        m.caixa((0.13, 0.010, 0.09), (0, 0.006, 0.20 * s), ESCURO, 0.004)
    m.caixa((0.16, 0.045, 0.085), (0.34, 0.024, 0), "pintura:#F6F1E7", 0.008)  # a tomada da bateria
    for k in range(4):
        m.caixa((0.022, 0.006, 0.022), (0.28 + 0.040 * k, 0.049, 0), ("#4BE0C4", AMARELO)[k % 2], 0.002)
    m.tubo(0.032, 0.085, (-0.36, 0.043, 0.06), "pintura:#E0457B", r2=0.038, lados=16)
    m.tubo(0.004, 0.10, (-0.35, 0.115, 0.06), CLARO, (0, 0, -12), lados=6)
    m.salvar("oficina")

    m = Malha("enc_colecionadores")
    m.caixa((0.74, 0.006, 0.52), (0, 0.004, 0), "tecido:#2E6B7A", 0.002)
    for x, c in ((-0.30, "#F2B33D"), (0.30, "#8C4FB0")):  # as caixas abertas
        m.caixa((0.13, 0.17, 0.10), (x, 0.092, 0), "pintura:" + c, 0.006)
        for s in (-1, 1):
            m.caixa((0.10, 0.12, 0.004), (x, 0.095, 0.051 * s), "#CFE3EC", 0.002)
            m.caixa((0.045, 0.075, 0.004), (x, 0.082, 0.053 * s), ("#D9382E", "#2F6FD6")[s > 0], 0.004)
    m.no("Figura1", (0, 0.008, 0.20))  # um robozinho
    m.tubo(0.050, 0.012, (0, 0.006, 0), ESCURO, lados=20)
    for d in (-1, 1):
        m.caixa((0.026, 0.050, 0.030), (0.020 * d, 0.038, 0), "pintura:#8E98A6", 0.005)
        m.caixa((0.020, 0.060, 0.024), (0.052 * d, 0.092, 0), "pintura:#D9382E", 0.006, (0, 0, 10 * d))
    m.caixa((0.075, 0.062, 0.050), (0, 0.092, 0), "pintura:#D9382E", 0.008)
    m.caixa((0.060, 0.046, 0.048), (0, 0.150, 0), "pintura:#DCE2EA", 0.010)
    for d in (-1, 1):
        for z in (-0.025, 0.025):
            m.bola(0.007, (0.014 * d, 0.154, z), "#4BE0C4", lados=8, aneis=5)
    m.tubo(0.003, 0.030, (0, 0.187, 0), METAL, lados=6)
    m.bola(0.008, (0, 0.205, 0), AMARELO, lados=8, aneis=5)
    m.no("Figura2", (0, 0.008, -0.20))  # um dragãozinho
    m.tubo(0.050, 0.012, (0, 0.006, 0), ESCURO, lados=20)
    V = "pintura:#3FA76B"
    m.bola(0.042, (0, 0.056, 0), V, esc=(0.9, 1.1, 0.9))
    m.bola(0.028, (0, 0.056, -0.018), "#F4E3A8", esc=(0.9, 1.1, 0.9))
    m.bola(0.034, (0, 0.118, -0.006), V, esc=(0.9, 0.85, 1.05))
    m.bola(0.018, (0, 0.110, -0.036), V, esc=(1.1, 0.8, 0.9))
    for d in (-1, 1):
        m.bola(0.007, (0.016 * d, 0.126, -0.032), ESCURO, lados=8, aneis=5)
        m.tubo(0.007, 0.026, (0.016 * d, 0.150, 0.004), AMARELO, (0, 0, -14 * d), r2=0.001, lados=8)
        m.caixa((0.055, 0.045, 0.005), (0.055 * d, 0.085, 0.022), "#F2B33D", 0.004, (0, 20 * d, 25 * d))
        m.bola(0.016, (0.022 * d, 0.022, -0.016), V)
    m.salvar("oficina")


if __name__ == "__main__":
    quais = sys.argv[1:] or [n for n in ("costura", "joias", "encontro") if n in globals()]
    for q in quais:
        globals()[q]()
