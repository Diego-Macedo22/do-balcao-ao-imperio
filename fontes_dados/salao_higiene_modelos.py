#!/usr/bin/env python3
"""A higiene do salão: a estação de esterilização, a autoclave que abre, os instrumentos de inox e o envelope de papel grau cirúrgico.
Desenho próprio, sem marca. Instrumento deitado: ponta pro -Z, meio no zero. Uso: python3 fontes_dados/salao_higiene_modelos.py"""
import math
from salao_modelos import (Peca, painel, tampo, frasco, toalha, LOJA, TOPO, PESSEGO, VINHO, VINHO_E, OURO, MENTA, MENTA_E, CREME, BRANCO, METAL, ESCURO, AGUA)

ACO, ACO_E = "cromado:#A9B5BE", "cromado:#7F8C96"  # dos instrumentos: mais escuro, pra aparecer em cima do papel
INOX, INOX_E, AZUL, PAPEL = "cromado:#DDE3E8", "cromado:#AEB8C0", "#4B86B8", "#F4F7F8"


def alicate():
    m = Peca("inst_alicate")
    for s in (-1, 1):
        m.varrer([(s * 0.0035, 0.007, -0.022), (-s * 0.012, 0.007, -0.002), (-s * 0.020, 0.007, 0.026), (-s * 0.0205, 0.0065, 0.060), (-s * 0.012, 0.0065, 0.088)], lambda t: 0.0052 - 0.0012 * t, ACO, 10, 7, achata=0.8)
        m.chapa([(s * 0.0005, -0.062), (s * 0.0052, -0.050), (s * 0.0135, -0.036), (s * 0.0120, -0.018), (s * 0.0005, -0.014)], 0.010, ACO, (0, 0.007, 0), (90, 0, 0), 0.0016)
        m.chapa([(s * 0.0006, -0.064), (s * 0.0030, -0.052), (s * 0.0006, -0.044)], 0.0112, "cromado:#F4F7F9", (0, 0.007, 0), (90, 0, 0), 0.0008)
    m.torno([(0.0072, 0), (0.0078, 0.002), (0.0078, 0.0125), (0.0062, 0.0145), (0, 0.0150)], (0, 0.0003, -0.021), ACO_E, lados=18)
    m.caixa((0.0095, 0.0006, 0.0013), (0, 0.0154, -0.021), ESCURO, 0.0002, (0, 35, 0))
    m.varrer([(-0.012, 0.007, 0.010), (-0.004, 0.007, 0.022), (0.004, 0.007, 0.010), (0.013, 0.007, 0.024)], 0.0011, ACO_E, 6, 5)  # a molinha
    m.salvar("oficina")


def espatula():
    m = Peca("inst_espatula")
    m.varrer([(0, 0.005, -0.050), (0, 0.005, 0.055)], 0.0036, ACO, 12, 2)
    for k in range(9):  # a pega riscada
        m.torno([(0.0036, -0.0012), (0.0043, 0), (0.0036, 0.0012)], (0, 0.005, -0.020 + k * 0.005), ACO_E, (90, 0, 0), 12)
    m.varrer([(0, 0.005, -0.046), (0, 0.0045, -0.060), (0, 0.004, -0.066)], lambda t: 0.0034 - 0.0010 * t, ACO, 10, 4)
    m.bola(0.0075, (0, 0.0045, -0.073), ACO, (0.95, 0.22, 1.25), (-6, 0, 0), 16, 8)
    m.varrer([(0, 0.005, 0.052), (0, 0.005, 0.070), (0.002, 0.0055, 0.083)], lambda t: 0.0034 - 0.0027 * t, ACO, 10, 4)
    m.salvar("oficina")


def tesourinha():
    m = Peca("inst_tesourinha")
    for s in (-1, 1):
        m.chapa([(-s * 0.0010, -0.070), (s * 0.0045, -0.050), (s * 0.0072, -0.020), (s * 0.0060, -0.006), (-s * 0.0050, -0.004), (-s * 0.0022, -0.040)], 0.0032, ACO, (0, 0.0045 + s * 0.0017, 0), (90, 0, 0), 0.0008)
        m.varrer([(-s * 0.002, 0.0045 + s * 0.0015, -0.008), (-s * 0.009, 0.0045, 0.018), (-s * 0.0135, 0.0045, 0.036)], lambda t: 0.0036 - 0.0006 * t, ACO, 10, 6)
        m.varrer([(-s * 0.0190 + 0.0130 * math.cos(a), 0.0045, 0.0520 + 0.0165 * math.sin(a)) for a in (math.tau * k / 10 for k in range(10))], 0.0027, ACO, 8, 3, True)
    m.torno([(0.0040, 0), (0.0044, 0.008), (0.0030, 0.0098), (0, 0.0100)], (0, 0.0, -0.010), ACO_E, lados=14)
    m.salvar("oficina")


def pinca():
    m = Peca("inst_pinca")
    for s in (-1, 1):
        m.varrer([(s * 0.0012, 0.0045, 0.062), (s * 0.0060, 0.0045, 0.040), (s * 0.0095, 0.0045, 0.0), (s * 0.0060, 0.0045, -0.040), (s * 0.0016, 0.0045, -0.066)], lambda t: 0.0044 - 0.0022 * t, ACO, 10, 6, achata=0.55)
    m.almofada((0.0085, 0.0095, 0.016), (0, 0.0050, 0.064), ACO_E, 0.0032, k=1)
    for k in range(5):
        for s in (-1, 1):
            m.caixa((0.0016, 0.0092, 0.0012), (s * 0.0116, 0.0045, -0.006 + k * 0.005), ACO_E, 0.0003)
    m.salvar("oficina")


def envelope():
    """Papel grau cirúrgico: papel branco atrás, filme transparente na frente, solda azul em volta e a seta que muda de cor no calor úmido."""
    L, A = 0.088, 0.150
    m = Peca("hig_envelope")
    onda = lambda x, y, z: (x, y + 0.0006 * math.sin(x * 120 + z * 60), z)
    m.almofada((L, 0.0016, A), (0, 0.0010, 0.006), PAPEL, 0.0008, m=(6, 1, 8), k=1, dobra=onda)
    for s in (-1, 1):
        for k in range(3):
            m.caixa((0.0011, 0.0006, A - 0.004), (s * (L / 2 - 0.0020 - k * 0.0022), 0.0024, 0.006), AZUL, 0.0002)
    for k in range(3):
        m.caixa((L - 0.004, 0.0006, 0.0011), (0, 0.0024, 0.006 + A / 2 - 0.0026 - k * 0.0024), AZUL, 0.0002)
    for k, w in enumerate((0.020, 0.014, 0.018)):  # o impresso da beirada
        m.caixa((w, 0.0005, 0.0016), (-L / 2 + 0.020 + k * 0.024, 0.0024, -0.0615), "#8FB6D6", 0.0002)
    m.no("seta", (0.0, 0.0029, 0.062))
    m.chapa([(-0.0230, 0.0040), (0.0060, 0.0040), (0.0060, 0.0082), (0.0230, 0), (0.0060, -0.0082), (0.0060, -0.0040), (-0.0230, -0.0040)], 0.0010, "pintura:" + BRANCO, (0, 0, 0), (-90, 0, 0), 0.0002)
    m.no("filme", (0, 0.0024, -0.007))
    estufa = lambda x, y, z: (x, y + (0.0085 * max(0, 1 - (x / (L / 2)) ** 2) * max(0, 1 - (z / (A / 2 - 0.012)) ** 2) if y > 0 else 0), z)
    m.almofada((L - 0.012, 0.0012, A - 0.038), (0, 0.0006, 0), "vidro:#BBD8EC", 0.0005, m=(8, 1, 10), k=1, dobra=estufa)
    m.no("aba", (0, 0.0012, -0.069))
    m.almofada((L, 0.0014, 0.026), (0, 0.0002, -0.013), "#DCE9F2", 0.0006, k=1)
    m.caixa((L - 0.006, 0.0005, 0.007), (0, 0.0011, -0.019), "#F2C9A0", 0.0002)
    m.salvar("oficina")


def corpo_autoclave(m, nome="corpo"):
    """46 x 46 x 40 cm, a boca redonda de inox na frente (+Z), painel à direita. Meio da boca: (-0.045, 0.235)."""
    bx, by, zf = -0.045, 0.235, 0.190
    m.no(nome)
    for x in (-0.17, 0.17):
        for z in (-0.13, 0.13):
            m.torno([(0.022, 0), (0.024, 0.012), (0.018, 0.030)], (x, 0, z), ESCURO, lados=12)
    # a casca: a frente é uma moldura com o furo da câmara
    m.almofada((0.46, 0.43, 0.345), (0, 0.240, -0.020), CREME, 0.050, k=4)
    m.almofada((0.475, 0.050, 0.362), (0, 0.055, -0.018), MENTA_E, 0.022, k=3)
    m.torno([(0.150, 0.100), (0.172, 0.100), (0.176, 0.130), (0.170, 0.150), (0.160, 0.155), (0.150, 0.150), (0.147, 0.100)], (bx, by, 0.045), INOX, (90, 0, 0), 40)
    m.torno([(0.1465, 0.153), (0.1465, -0.090), (0.0, -0.100)], (bx, by, 0.045), "cromado:#98A2AA", (90, 0, 0), 36)
    for s in (-1, 1):  # trilhos da bandeja
        m.caixa((0.010, 0.008, 0.225), (bx + s * 0.118, by - 0.078, 0.070), INOX_E, 0.003)
    # painel
    m.almofada((0.088, 0.300, 0.022), (0.172, 0.255, 0.151), "#3C4A52", 0.010, k=3)
    m.torno([(0.036, 0), (0.038, 0.006), (0.034, 0.010), (0.032, 0.008)], (0.172, 0.350, 0.160), INOX, (90, 0, 0), 28)
    m.torno([(0.032, 0.0), (0.032, 0.0075), (0, 0.0078)], (0.172, 0.350, 0.160), BRANCO, (90, 0, 0), 28)
    for k in range(9):  # a régua do manômetro: verde no ponto, vermelho no fim
        a = math.radians(220 - k * 32.5)
        cor = "#4F9F6B" if 4 <= k <= 6 else ("#D8433B" if k > 6 else ESCURO)
        m.caixa((0.0085, 0.0032, 0.0014), (0.172 + math.cos(a) * 0.0265, 0.350 + math.sin(a) * 0.0265, 0.1684), cor, 0.0005, (0, 0, math.degrees(a)))
    m.almofada((0.066, 0.034, 0.008), (0.172, 0.282, 0.163), ESCURO, 0.004, k=2)
    for k, c in enumerate((MENTA_E, OURO, "#D8705A")):
        m.torno([(0.0105, 0), (0.0110, 0.006), (0.0085, 0.009), (0, 0.0095)], (0.148 + k * 0.024, 0.236, 0.160), c, (90, 0, 0), 16)
    m.torno([(0.016, 0), (0.016, 0.040), (0.012, 0.046), (0.012, 0.050)], (0.150, 0.448, -0.050), INOX, lados=18)
    m.almofada((0.24, 0.006, 0.20), (-0.05, 0.4575, -0.03), MENTA, 0.003, k=1)
    for k in range(6):
        m.caixa((0.16, 0.004, 0.008), (-0.05, 0.4620, -0.095 + k * 0.026), MENTA_E, 0.002)
    return bx, by, zf


def porta(m, x, y, z, aberta=0):
    """A tampa redonda, presa do lado esquerdo."""
    m.no("porta", (x - 0.186, y, z + 0.010))
    d = lambda px, py, pz: (px + 0.186, py, pz)
    m.torno([(0.0, 0.0), (0.150, 0.0), (0.172, 0.004), (0.176, 0.014), (0.170, 0.024), (0.120, 0.040), (0.060, 0.049), (0.0, 0.051)], d(0, 0, 0), BRANCO, (90, 0, 0), 40)
    m.torno([(0.0, -0.003), (0.140, -0.003), (0.143, 0.003)], d(0, 0, 0), INOX_E, (90, 0, 0), 36)
    m.torno([(0.1755, 0.010), (0.1795, 0.014), (0.1755, 0.018)], d(0, 0, 0), MENTA_E, (90, 0, 0), 40)
    m.almofada((0.060, 0.036, 0.030), (0.012, 0, 0.014), INOX_E, 0.010, k=2)
    m.torno([(0.030, 0), (0.030, 0.016), (0.022, 0.022)], d(0, 0, 0.046), INOX, (90, 0, 0), 24)
    for k in range(3):
        a = math.radians(90 + k * 120)
        m.varrer([d(0, 0, 0.066), d(math.cos(a) * 0.040, math.sin(a) * 0.040, 0.070), d(math.cos(a) * 0.066, math.sin(a) * 0.066, 0.070)], 0.0070, INOX, 10, 4)
        m.bola(0.0125, d(math.cos(a) * 0.070, math.sin(a) * 0.070, 0.070), VINHO, lados=14, aneis=9)
    m.bola(0.015, d(0, 0, 0.068), INOX, (1, 1, 0.7), lados=14, aneis=8)


def autoclave():
    m = Peca("autoclave")
    bx, by, zf = corpo_autoclave(m)
    porta(m, bx, by, zf)
    m.no("ponteiro", (0.172, 0.350, 0.1695))
    m.caixa((0.024, 0.0030, 0.0016), (0.0095, 0, 0), "#D8433B", 0.0007)
    m.bola(0.0042, (0, 0, 0.0006), ESCURO, (1, 1, 0.5), lados=12, aneis=6)
    m.no("valvula", (0.150, 0.500, -0.050))
    m.torno([(0.013, 0), (0.019, 0.006), (0.019, 0.020), (0.012, 0.028), (0, 0.029)], (0, 0, 0), "#D8705A", lados=20)
    m.varrer([(0, 0.014, 0), (0.030, 0.017, 0.010), (0.056, 0.014, 0.020)], 0.0062, "#D8705A", 10, 4)
    m.bola(0.011, (0.058, 0.014, 0.0205), ESCURO, lados=14, aneis=8)
    m.no("luz", (0.172, 0.262, 0.1665))
    m.caixa((0.050, 0.0035, 0.002), (0, 0, 0), "pintura:" + BRANCO, 0.0008)
    m.salvar("oficina")

    m = Peca("autoclave_bandeja")  # 27 x 30 cm, furadinha
    m.almofada((0.272, 0.005, 0.300), (0, 0.0045, 0), INOX, 0.0025, k=1)
    r, a, b = 0.014, 0.136, 0.150
    vivo = [(sx * (a - r) + r * math.cos(g), 0.010, sz * (b - r) + r * math.sin(g)) for q, (sx, sz) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))) for g in (math.radians(q * 90 + k * 30) for k in range(4))]
    m.varrer(vivo, 0.0045, INOX_E, 8, 1, True)
    for i in range(9):
        for j in range(10):
            m.tubo(0.0042, 0.0006, (-0.104 + i * 0.026, 0.0073, -0.117 + j * 0.026), "#7E8890", lados=8)
    m.varrer([(-0.045, 0.010, 0.150), (-0.040, 0.016, 0.172), (0.040, 0.016, 0.172), (0.045, 0.010, 0.150)], 0.0045, INOX, 8, 4)
    m.salvar("oficina")


def lavagem():
    m = Peca("hig_cuba")  # cuba funda de inox com a torneira de trás; a água é o nó "agua"
    a, b, r = 0.165, 0.115, 0.040
    def volta(k, e, y): return [(sx * (a - r) + (r - e) * math.cos(g), y, sz * (b - r) + (r - e) * math.sin(g)) for q, (sx, sz) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))) for g in (math.radians(q * 90 + j * 90 / k) for j in range(k + 1))]
    camadas = [volta(5, e, y) for e, y in ((0.004, 0.0), (0.0, 0.004), (0.0, 0.066), (0.002, 0.070), (0.010, 0.070), (0.012, 0.066), (0.014, 0.014), (0.022, 0.006))]
    n, vs, ts = len(camadas[0]), [p for c in camadas for p in c], []
    for j in range(len(camadas) - 1):
        for i in range(n):
            p, q = j * n + i, j * n + (i + 1) % n
            ts += [p, p + n, q + n, p, q + n, q]
    vs.append((0, 0.006, 0))
    for i in range(n):
        ts += [len(vs) - 1, (len(camadas) - 1) * n + (i + 1) % n, (len(camadas) - 1) * n + i]
    m.liso(INOX, vs, ts)
    m.torno([(0.016, 0.0), (0.018, 0.0015), (0.012, 0.002), (0, 0.0015)], (0.10, 0.0068, 0.05), INOX_E, lados=16)
    m.torno([(0.016, 0), (0.016, 0.010), (0.011, 0.016)], (0, 0.070, -0.125), INOX, lados=16)
    m.varrer([(0, 0.080, -0.125), (0, 0.145, -0.125), (0, 0.172, -0.100), (0, 0.168, -0.066), (0, 0.150, -0.056)], 0.0085, INOX, 12, 6)
    m.almofada((0.046, 0.030, 0.012), (0, 0.058, -0.1215), INOX_E, 0.005, k=1)
    for s, c in ((-1, "#D8433B"), (1, "#4B86B8")):
        m.torno([(0.011, 0), (0.013, 0.004), (0.012, 0.014), (0, 0.016)], (s * 0.045, 0.070, -0.122), c, lados=14)
    m.no("agua", (0, 0.050, 0))
    m.chapa([(x, z) for x, _y, z in volta(5, 0.0125, 0)], 0.002, "vidro:#8FD3DE", (0, 0, 0), (90, 0, 0), 0.0004)
    m.salvar("oficina")

    m = Peca("hig_escova")  # cerdas em y = 0, cabo pra trás
    m.almofada((0.030, 0.011, 0.062), (0, 0.0215, 0), MENTA_E, 0.005, k=2)
    m.varrer([(0, 0.023, 0.026), (0, 0.028, 0.060), (0, 0.040, 0.105), (0, 0.047, 0.140)], lambda t: 0.0072 - 0.0012 * t, MENTA_E, 12, 6)
    for i in range(4):
        for j in range(8):
            m.tubo(0.0026, 0.018, (-0.0102 + i * 0.0068, 0.0085, -0.0255 + j * 0.0073), CREME if (i + j) % 2 else BRANCO, (3 * (j - 3.5) * 0.6, 0, -4 * (i - 1.5)), 0.0021, 6)
    m.salvar("oficina")

    m = Peca("hig_bandeja")  # a cuba rim de plástico pros usados
    m.almofada((0.235, 0.008, 0.300), (0, 0.005, 0), "#E9A08E", 0.004, k=1)
    r, a, b = 0.026, 0.1165, 0.149
    vivo = [(sx * (a - r) + r * math.cos(g), 0.013, sz * (b - r) + r * math.sin(g)) for q, (sx, sz) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))) for g in (math.radians(q * 90 + k * 30) for k in range(4))]
    m.varrer(vivo, 0.0085, "#D8705A", 10, 1, True, achata=1.0)
    m.salvar("oficina")


def estacao():
    m = Peca("est_esterilizacao")  # 1,8 x 1,55 x 0,80; tampo livre de x = -0,38 a 0,62
    m.caixa((1.78, 1.50, 0.05), (0, 0.75, -0.42), MENTA, 0.02)
    for i in range(7):
        for j in range(3):  # azulejo
            m.caixa((0.232, 0.212, 0.010), (-0.72 + i * 0.24, 0.90 + j * 0.222, -0.392), BRANCO if (i + j) % 2 else "#E3F2EB", 0.005)
    m.caixa((1.80, 0.045, 0.80), (0, TOPO - 0.0225, 0), CREME, 0.016)
    m.caixa((1.70, TOPO - 0.13, 0.64), (0, (TOPO - 0.045) / 2 + 0.035, -0.02), "pintura:" + MENTA, 0.03)
    m.caixa((1.62, 0.07, 0.56), (0, 0.035, -0.02), VINHO_E, 0.01)
    for k in range(3):  # portas: usado (salmão), limpo (menta), papel
        x = -0.55 + k * 0.55
        m.caixa((0.50, 0.53, 0.022), (x, 0.42, 0.305), CREME, 0.014)
        m.caixa((0.42, 0.10, 0.010), (x, 0.60, 0.318), ("#E9A08E", MENTA_E, AZUL)[k], 0.006)
        m.varrer([(x - 0.06, 0.50, 0.318), (x - 0.055, 0.50, 0.338), (x + 0.055, 0.50, 0.338), (x + 0.06, 0.50, 0.318)], 0.008, INOX, 8, 3)
    # armário de vidro dos envelopes prontos
    m.caixa((1.02, 0.026, 0.17), (0.26, 1.045, -0.315), BRANCO, 0.010)
    m.caixa((1.02, 0.026, 0.17), (0.26, 1.385, -0.315), BRANCO, 0.010)
    for x in (-0.24, 0.76):
        m.caixa((0.022, 0.34, 0.17), (x, 1.215, -0.315), BRANCO, 0.008)
    m.caixa((0.98, 0.31, 0.008), (0.26, 1.215, -0.236), "vidro:#DDF1F2", 0.003)
    m.caixa((0.010, 0.09, 0.016), (0.26, 1.215, -0.228), INOX, 0.004)
    # relógio de ciclo e frascos
    m.torno([(0.085, 0), (0.088, 0.016), (0.078, 0.022), (0.076, 0.016)], (-0.66, 1.34, -0.396), MENTA_E, (90, 0, 0), 28)
    m.torno([(0.076, 0), (0.076, 0.016), (0, 0.0165)], (-0.66, 1.34, -0.396), BRANCO, (90, 0, 0), 28)
    m.caixa((0.008, 0.052, 0.004), (-0.66, 1.362, -0.378), VINHO, 0.0015)
    m.caixa((0.038, 0.008, 0.004), (-0.643, 1.34, -0.378), VINHO, 0.0015)
    for x, c, h in ((0.70, MENTA_E, 0.12), (0.78, PESSEGO, 0.10)):
        frasco(m, x, TOPO, -0.28, c, h)
    for k in range(6):
        m.no("kit_%d" % k, (-0.15 + k * 0.164, 1.062, -0.305))
        m.caixa((0.108, 0.190, 0.007), (0, 0.097, 0), PAPEL, 0.002, (-7, 0, 0))
        m.caixa((0.088, 0.145, 0.006), (0, 0.093, 0.005), "#C9DFEE", 0.003, (-7, 0, 0))
        m.caixa((0.008, 0.10, 0.006), (-0.016, 0.090, 0.0095), INOX, 0.003, (-7, 0, 8))
        m.caixa((0.008, 0.10, 0.006), (0.016, 0.090, 0.0095), INOX, 0.003, (-7, 0, -8))
        m.caixa((0.096, 0.008, 0.006), (0, 0.175, 0.0045), AZUL, 0.002, (-7, 0, 0))
        m.caixa((0.022, 0.012, 0.006), (0.030, 0.022, 0.0055), "#6B4A2E", 0.002, (-7, 0, 0))
    k0 = dict(m.nos)
    a = Peca("x")
    bx, by, zf = corpo_autoclave(a, "autoclave")
    porta(a, bx, by, zf)
    a.nos.pop("corpo", None)
    for nome, no in a.nos.items():  # a mesma máquina, no canto esquerdo
        for mat, (vs, ns, ts) in no["mats"].items():
            g = m.nos.setdefault("autoclave", {"pos": (-0.64, TOPO, -0.14), "mats": {}})["mats"].setdefault(mat, ([], [], []))
            b = len(g[0])
            d = no["pos"]
            g[0].extend(tuple(v[i] + d[i] for i in range(3)) for v in vs); g[1].extend(ns); g[2].extend(b + t for t in ts)
    m.salvar(LOJA)


if __name__ == "__main__":
    alicate(); espatula(); tesourinha(); pinca(); envelope(); autoclave(); lavagem(); estacao()
