#!/usr/bin/env python3
"""A mesa da manicure e o canto da pedicure: cabine de luz com visor e três tempos, lixadeira com quatro brocas, coletor de pó, molde de
papel do alongamento, bacia do escalda-pés, torneira, potes de sais e toalha. Desenho próprio, sem marca.
Ferramenta: ponta pro -Z, meio no zero. Uso: python3 fontes_dados/salao_cabine_spa_modelos.py"""
import math
from salao_modelos import (Peca, curva, LOJA, PESSEGO, PESSEGO_E, VINHO, VINHO_E, OURO, MENTA, MENTA_E, CREME, BRANCO, METAL, ESCURO)

INOX, INOX_E = "cromado:#DDE3E8", "cromado:#AEB8C0"
ROSA, ROSA_E, LILAS = "#F2C3CF", "#DE93A6", "#CDBDF0"


def tunel(m, larg, alt, z0, z1, cor, esp=0.0, n=3.0, dentro=False, redondo=0.05, lados=40):
    """Casca em arco ao longo do Z: aberta na frente (z1), fechada e arredondada atrás (z0)."""
    passos = [(z1, 0.0)] + [(z0 + redondo * (1 - math.sin(a)), a) for a in (math.radians(g) for g in (0, 22, 45, 65, 80, 90))]
    vs, ts = [], []
    for z, a in passos:
        r = redondo * (1 - math.cos(a))
        w, h = larg / 2 - esp - r, alt - esp - r
        for i in range(lados + 1):
            t = math.pi * i / lados
            c, s = math.cos(t), math.sin(t)
            vs.append((w * math.copysign(abs(c) ** (2 / n), c), h * abs(s) ** (2 / n), z))
    k = lados + 1
    for j in range(len(passos) - 1):
        for i in range(lados):
            a, b = j * k + i, j * k + i + 1
            ts += [a, a + k, b + k, a, b + k, b]
    ult = (len(passos) - 1) * k
    for i in range(1, lados):
        ts += [ult, ult + i + 1, ult + i]
    if dentro:
        ts = [x for t in zip(ts[::3], ts[2::3], ts[1::3]) for x in t]
    # casca aberta: a conta do volume engana, então entrega já virada
    return vs, ts


def casca(m, larg, alt, z0, z1, esp, fora, dentro):
    """Casca de duas faces com beiço na boca."""
    vs, ts = tunel(m, larg, alt, z0, z1, fora)
    vi, ti = tunel(m, larg, alt, z0 + esp, z1, dentro, esp, dentro=True)
    k, lados = len(vs), 40
    beico = []
    for i in range(lados):
        beico += [i, i + 1, k + i + 1, i, k + i + 1, k + i]
    _aberto(m, fora, vs, ts)
    _aberto(m, dentro, vi, ti)
    _aberto(m, fora, vs + vi, beico)


def _aberto(m, cor, vs, ts):
    """Como o liso, mas confia na ordem dos triângulos (serve pra casca que não fecha)."""
    from salao_modelos import _vet, _menos, _mais, _uni, _esc
    faces, em_volta = [], {}
    ch = [tuple(round(x, 5) for x in v) for v in vs]
    for t in zip(ts[::3], ts[1::3], ts[2::3]):
        n = _vet(_menos(vs[t[1]], vs[t[0]]), _menos(vs[t[2]], vs[t[0]]))
        if _esc(n, n) < 1e-18:
            continue
        faces.append((t, n, _uni(n)))
        for i in t:
            em_volta.setdefault(ch[i], []).append(len(faces) - 1)
    nv, nn, nt = [], [], []
    for t, _n, u in faces:
        for i in t:
            s = (0, 0, 0)
            for f in em_volta[ch[i]]:
                if _esc(faces[f][2], u) > .6:
                    s = _mais(s, faces[f][1])
            nt.append(len(nv)); nv.append(vs[i]); nn.append(_uni(s))
    m._por(cor, nv, nn, nt, (0, 0, 0), (0, 0, 0))


def cabine():
    """48 x 20 x 36 cm. A boca olha pro freguês (+Z); o painel fica em cima, virado pra quem trabalha."""
    m = Peca("cabine_luz")
    casca(m, 0.480, 0.200, -0.180, 0.175, 0.016, CREME, "#E9E4F6")
    m.almofada((0.486, 0.018, 0.372), (0, 0.004, -0.004), ROSA_E, 0.008, k=2)
    m.almofada((0.430, 0.006, 0.330), (0, 0.014, 0.006), "cromado:#D9D3EC", 0.003, k=1)
    for s in (-1, 1):  # friso na lateral
        m.varrer([(s * 0.2415, 0.050, 0.150), (s * 0.2420, 0.050, 0.0), (s * 0.2400, 0.050, -0.130)], 0.0045, ROSA_E, 8, 5)
    # o painel, deitado pra frente em cima da casca
    m.almofada((0.300, 0.030, 0.118), (0, 0.205, 0.060), ROSA, 0.014, (10, 0, 0), k=3)
    m.almofada((0.150, 0.010, 0.052), (0, 0.2235, 0.032), ESCURO, 0.005, (10, 0, 0), k=2)
    for k in range(6):  # respiro atrás
        m.almofada((0.120, 0.005, 0.0075), (0, 0.2005, -0.060 - k * 0.015), "#D9CFE0", 0.0025, k=1)
    for k, n in enumerate(("bt_30", "bt_60", "bt_99")):
        m.no(n, (-0.088 + k * 0.088, 0.2130, 0.0905))
        m.almofada((0.068, 0.014, 0.034), (0, 0, 0), "pintura:" + BRANCO, 0.0068, (10, 0, 0), k=3)
    m.no("sensor", (0.118, 0.2235, 0.032))
    m.bola(0.0100, (0, 0.002, 0), "pintura:" + BRANCO, (1, 0.6, 1), (10, 0, 0), 16, 8)
    m.no("leds", (0, 0, 0))
    for j in range(4):  # as lâmpadas no teto e nas laterais, lá dentro
        for i in range(9):
            t = math.pi * (0.10 + 0.80 * i / 8)
            c, s = math.cos(t), math.sin(t)
            p = (0.220 * math.copysign(abs(c) ** (2 / 3), c), 0.181 * abs(s) ** (2 / 3), -0.110 + j * 0.080)
            m.bola(0.0085, p, "pintura:" + LILAS, (1, 1, 1), (0, 0, 0), 10, 6)
    m.salvar("oficina")


def lixadeira():
    """Caneta elétrica, 13 cm. Cada broca é um nó; só uma aparece."""
    m = Peca("lixadeira")
    m.no("corpo", (0, 0, 0))
    eixo = (90, 0, 0)  # o torno sobe no Y: deitado, sobe pro +Z
    m.torno([(0.0042, -0.040), (0.0060, -0.036), (0.0068, -0.024), (0.0095, -0.012), (0.0112, 0.006), (0.0116, 0.040), (0.0104, 0.062), (0.0070, 0.072), (0, 0.073)], (0, 0, 0), ROSA, eixo, 28)
    m.torno([(0.0044, -0.046), (0.0055, -0.044), (0.0058, -0.037)], (0, 0, 0), INOX, eixo, 22)
    for k in range(6):
        m.torno([(0.0100 + k * 0.0002, -0.0012), (0.0113 + k * 0.0001, 0), (0.0100 + k * 0.0002, 0.0012)], (0, 0, -0.008 + k * 0.0042), ROSA_E, eixo, 24)
    m.almofada((0.0070, 0.0040, 0.0160), (0, 0.0108, 0.030), OURO, 0.0019, k=2)
    m.varrer([(0, 0, 0.070), (0.004, -0.002, 0.092), (0.018, -0.006, 0.116), (0.050, -0.010, 0.140), (0.100, -0.012, 0.150)], 0.0030, ESCURO, 8, 6)
    def haste():
        m.torno([(0.0016, 0), (0.0016, 0.012)], (0, 0, -0.056), INOX, eixo, 10)
    m.no("broca_cone", (0, 0, 0)); haste()
    m.torno([(0.0016, -0.0165), (0.0030, -0.0155), (0.0052, 0.0), (0.0042, 0.0015)], (0, 0, -0.058), "#D9A25E", eixo, 20)
    for k in range(5):
        m.torno([(0.0031 + k * 0.00042, -0.0005), (0.0037 + k * 0.00042, 0), (0.0031 + k * 0.00042, 0.0005)], (0, 0, -0.0715 + k * 0.0028), "#B87B3C", eixo, 18)
    m.no("broca_bola", (0, 0, 0)); haste()
    m.bola(0.0046, (0, 0, -0.0615), "#7FB4D8", lados=18, aneis=12)
    m.no("broca_lixa", (0, 0, 0)); haste()
    m.torno([(0.0052, -0.0180), (0.0058, -0.0172), (0.0058, -0.0005), (0.0052, 0)], (0, 0, -0.0565), "#8C5A44", eixo, 22)
    m.torno([(0.0040, -0.0002), (0.0060, 0.0006), (0.0040, 0.0014)], (0, 0, -0.0565), INOX_E, eixo, 18)
    m.no("broca_feltro", (0, 0, 0)); haste()
    m.torno([(0.0, -0.0170), (0.0030, -0.0155), (0.0058, -0.0080), (0.0062, 0.0), (0.0040, 0.0030)], (0, 0, -0.0580), "#F6F1E6", eixo, 22)
    m.salvar("oficina")


def coletor():
    """Coletor de pó de mesa: a boca com grade e a ventoinha. 20 x 6 x 14 cm."""
    m = Peca("coletor_po")
    m.no("corpo", (0, 0, 0))
    m.almofada((0.200, 0.044, 0.140), (0, 0.024, 0), CREME, 0.020, k=4)
    m.almofada((0.206, 0.014, 0.146), (0, 0.009, 0), MENTA_E, 0.006, k=2)
    m.torno([(0.050, 0), (0.060, 0.001), (0.062, 0.006), (0.056, 0.009), (0.050, 0.008)], (-0.018, 0.042, 0), MENTA, lados=36)
    m.torno([(0.051, 0), (0.051, 0.0015), (0, 0.0016)], (-0.018, 0.0425, 0), ESCURO, lados=32)
    for k in range(4):
        r = 0.012 + k * 0.012
        m.torno([(r - 0.0011, 0), (r, 0.0012), (r + 0.0011, 0)], (-0.018, 0.0520, 0), INOX, lados=30)
    for k in range(3):
        m.caixa((0.104, 0.0016, 0.0024), (-0.018, 0.0515, 0), INOX, 0.0006, (0, k * 60, 0))
    m.almofada((0.030, 0.012, 0.030), (0.068, 0.044, 0.030), OURO, 0.006, k=2)
    m.no("luz", (0.068, 0.0480, -0.020))
    m.bola(0.0055, (0, 0, 0), "pintura:" + BRANCO, (1, 0.6, 1), lados=14, aneis=8)
    m.no("helice", (-0.018, 0.0465, 0))
    for k in range(5):
        a = math.tau * k / 5
        m.almofada((0.038, 0.0022, 0.016), (math.cos(a) * 0.026, 0, -math.sin(a) * 0.026), "#B9D9CF", 0.001, (18, math.degrees(a), 0), k=1)
    m.torno([(0.010, -0.001), (0.010, 0.003), (0, 0.0045)], (0, 0, 0), MENTA_E, lados=18)
    m.salvar("oficina")


def molde():
    """Molde de papel: a borboleta que abraça o dedo, com as linhas de medida. Nas medidas da unha (1 de largura): a cutícula em z = 0."""
    m = Peca("molde_unha")
    fora = curva([(0.50, 0.40, 0), (0.84, 0.30, 0), (1.03, 0.62, 0), (1.00, 1.20, 0), (0.72, 1.70, 0), (0.0, 1.92, 0), (-0.72, 1.70, 0), (-1.00, 1.20, 0), (-1.03, 0.62, 0), (-0.84, 0.30, 0), (-0.50, 0.40, 0)], 5)
    cont = [(x, y) for x, y, _ in fora] + [(-0.5 * math.cos(a), 0.62 + 0.35 * math.sin(a)) for a in (math.radians(g) for g in range(0, 181, 15))]
    m.chapa(cont, 0.018, "#F7E3B2", (0, 0, 0), (-90, 0, 0), 0.006)
    for k in range(6):
        z = 1.06 + k * 0.12
        m.caixa((0.62 - k * 0.07, 0.006, 0.014), (0, 0.011, -z), "#C78E2E" if k % 2 == 0 else "#DDB461", 0.002)
    m.caixa((0.014, 0.006, 0.80), (0, 0.011, -1.36), "#C78E2E", 0.002)
    for s in (-1, 1):
        m.almofada((0.20, 0.012, 0.34), (s * 0.78, 0.008, -0.92), "#D9A441", 0.006, k=1)
    m.salvar("oficina")


def tips():
    """A caixinha de tips (pontas postiças), pra enfeitar a mesa."""
    m = Peca("caixa_tips")
    m.almofada((0.110, 0.014, 0.074), (0, 0.008, 0), "#EBDDF5", 0.006, k=2)
    for i in range(5):
        for j in range(2):
            e = 1 - i * 0.10
            m.almofada((0.0150 * e, 0.0050, 0.026), (-0.040 + i * 0.020, 0.0165, -0.017 + j * 0.034), "#FFF6EA", 0.0024, (8, 0, 0), dobra=lambda x, y, z: (x, y - x * x * 30, z), m=(4, 1, 2), k=1)
    m.salvar("oficina")


def elipse(m, perfil, cor, rx, rz, em=(0, 0, 0), lados=56, n=2.6, dentro=False):
    """Torno de boca oval (superelipse): perfil [(recuo pra dentro, altura)]."""
    vs, ts = [], []
    for d, y in perfil:
        for i in range(lados):
            a = math.tau * i / lados
            c, s = math.cos(a), math.sin(a)
            vs.append((em[0] + (rx - d) * math.copysign(abs(c) ** (2 / n), c), em[1] + y, em[2] + (rz - d) * math.copysign(abs(s) ** (2 / n), s)))
    for j in range(len(perfil) - 1):
        for i in range(lados):
            a, b = j * lados + i, j * lados + (i + 1) % lados
            ts += [a, a + lados, b + lados, a, b + lados, b]
    _aberto(m, cor, vs, ts)


def tampa_oval(m, cor, rx, rz, y, lados=56, n=2.6):
    vs, ts = [(0, y, 0)], []
    for i in range(lados):
        a = math.tau * i / lados
        c, s = math.cos(a), math.sin(a)
        vs.append((rx * math.copysign(abs(c) ** (2 / n), c), y, rz * math.copysign(abs(s) ** (2 / n), s)))
    for i in range(lados):
        ts += [0, 1 + (i + 1) % lados, 1 + i]
    _aberto(m, cor, vs, ts)


def bacia():
    """Bacia de hidromassagem, 88 x 62 cm por fora e 20 de fundo; os pés (na escala da mesa) cabem lado a lado. Água até 0,145."""
    RX, RZ = 0.440, 0.310
    m = Peca("spa_bacia")
    m.no("corpo", (0, 0, 0))
    elipse(m, [(0.075, 0.0), (0.040, 0.012), (0.020, 0.060), (0.004, 0.160), (0.0, 0.188), (0.004, 0.200), (0.016, 0.206), (0.030, 0.203), (0.038, 0.192)], CREME, RX, RZ)
    elipse(m, [(0.038, 0.192), (0.044, 0.150), (0.056, 0.060), (0.078, 0.026), (0.110, 0.018)], "brilho:#CFE9EA", RX, RZ)
    tampa_oval(m, "brilho:#CFE9EA", RX - 0.110, RZ - 0.110, 0.018)
    elipse(m, [(-0.001, 0.150), (-0.006, 0.156), (-0.006, 0.168), (-0.001, 0.174)], OURO, RX, RZ)
    for i in range(5):  # roletes de massagem no fundo
        for s in (-1, 1):
            m.varrer([(s * 0.155 - 0.060, 0.022, -0.100 + i * 0.045), (s * 0.155 + 0.060, 0.022, -0.100 + i * 0.045)], 0.0080, MENTA, 10, 2)
    for x, z in BICOS:
        d = math.degrees(math.atan2(-x, -z))
        m.torno([(0.017, 0), (0.021, 0.004), (0.020, 0.010), (0.011, 0.011), (0.009, 0.004), (0, 0.004)], (x, 0.075, z), INOX, (90, d, 0), 20)
    # o painel da beirada de trás
    m.almofada((0.250, 0.026, 0.056), (0, 0.205, -0.318), ROSA, 0.012, k=3)
    m.almofada((0.104, 0.008, 0.032), (0, 0.2195, -0.318), ESCURO, 0.003, k=1)
    m.no("luz_hidro", (0.084, 0.2200, -0.318))
    m.bola(0.0085, (0, 0, 0), "pintura:" + BRANCO, (1, 0.6, 1), lados=14, aneis=8)
    m.no("torneira", (0, 0, 0))
    m.torno([(0.030, 0), (0.032, 0.010), (0.022, 0.020), (0.020, 0.060)], (-0.190, 0.196, -0.300), INOX, lados=22)
    m.varrer([(-0.190, 0.250, -0.300), (-0.190, 0.330, -0.300), (-0.170, 0.372, -0.262), (-0.140, 0.366, -0.205), (-0.126, 0.330, -0.178)], 0.0150, INOX, 14, 7)
    m.torno([(0.0175, 0), (0.0190, 0.010), (0.0160, 0.016)], (-0.1265, 0.318, -0.178), INOX_E, lados=18)
    for s, c in ((-1, "#D8433B"), (1, "#4B86B8")):
        m.torno([(0.012, 0), (0.012, 0.022)], (-0.190 + s * 0.052, 0.206, -0.306), INOX, lados=14)
        m.almofada((0.046, 0.012, 0.012), (-0.190 + s * 0.052, 0.234, -0.306), INOX, 0.005, k=2)
        m.bola(0.0080, (-0.190 + s * 0.052, 0.242, -0.306), c, (1, 0.5, 1), lados=12, aneis=6)
    m.salvar("oficina")


BICOS = [(-0.375, 0.060), (0.375, 0.060), (-0.375, -0.080), (0.375, -0.080), (-0.130, -0.247), (0.130, -0.247)]


def sais():
    """O pote de sais, com a tampa de rolha; "pintura" é a cor da essência."""
    m = Peca("spa_sais")
    m.torno([(0.030, 0), (0.036, 0.004), (0.037, 0.030), (0.036, 0.056), (0.029, 0.066), (0.028, 0.072)], (0, 0, 0), "vidro:#E4F1F2", lados=28)
    m.torno([(0.028, 0.004), (0.033, 0.008), (0.034, 0.030), (0.033, 0.048), (0.020, 0.054), (0, 0.055)], (0, 0, 0), "pintura:" + BRANCO, lados=26)
    for k in range(14):
        a = k * 2.4
        r = 0.006 + 0.0062 * math.sqrt(k)
        m.caixa((0.0085, 0.0075, 0.0080), (math.cos(a) * r, 0.0540, math.sin(a) * r), "pintura:" + BRANCO, 0.0018, (20 * k, 37 * k, 11 * k))
    m.almofada((0.040, 0.022, 0.0016), (0, 0.030, 0.0372), CREME, 0.0007, k=1, dobra=lambda x, y, z: (x, y, z - x * x * 14), m=(6, 1, 1))
    m.varrer([(-0.012, 0.030, 0.0365), (0, 0.034, 0.0392), (0.012, 0.030, 0.0365)], 0.0012, MENTA_E, 6, 4)
    m.salvar("oficina")


def colher():
    m = Peca("spa_colher")
    m.varrer([(0, 0.010, -0.040), (0, 0.013, 0.0), (0, 0.016, 0.060)], lambda t: 0.0045 - 0.0012 * t, "#C98F63", 10, 5)
    m.torno([(0.0, 0.0), (0.014, 0.003), (0.019, 0.010), (0.018, 0.0115), (0.013, 0.005), (0.0, 0.003)], (0, 0.0, -0.055), "#B57C50", lados=20)
    m.no("sal", (0, 0.008, -0.055))
    for k in range(9):
        a = k * 2.4
        r = 0.0042 * math.sqrt(k)
        m.caixa((0.0068, 0.0060, 0.0064), (math.cos(a) * r, 0.002, math.sin(a) * r), "pintura:" + BRANCO, 0.0014, (20 * k, 37 * k, 11 * k))
    m.salvar("oficina")


def toalha_spa():
    """A toalha na mão: dobrada, com a barra colorida."""
    m = Peca("spa_toalha")
    onda = lambda x, y, z: (x, y + 0.006 * math.sin(x * 46) * math.cos(z * 38) + (0.010 if y > 0 else 0) * math.cos(z * 20), z)
    m.almofada((0.170, 0.030, 0.125), (0, 0.016, 0), "#FFF6EE", 0.014, dobra=onda, m=(10, 1, 8), k=3)
    m.almofada((0.174, 0.032, 0.018), (0, 0.016, 0.036), MENTA, 0.013, dobra=onda, m=(10, 1, 2), k=2)
    m.almofada((0.174, 0.032, 0.006), (0, 0.016, 0.016), ROSA_E, 0.003, dobra=onda, m=(10, 1, 1), k=1)
    m.salvar("oficina")


def moveis():
    """O carrinho da lixadeira e a coluna do coletor: o que se compra e fica no salão."""
    m = Peca("carrinho_lixadeira")
    for x in (-0.20, 0.20):
        for z in (-0.15, 0.15):
            m.torno([(0.022, -0.012), (0.030, -0.008), (0.030, 0.008), (0.022, 0.012)], (x, 0.030, z), ESCURO, (0, 0, 90), 18)
            m.varrer([(x, 0.050, z), (x, 0.780, z)], 0.0120, INOX, 12, 2)
    for y, c in ((0.110, PESSEGO), (0.420, PESSEGO), (0.740, CREME)):
        m.almofada((0.500, 0.030, 0.400), (0, y, 0), c, 0.014, k=3)
    m.almofada((0.440, 0.150, 0.340), (0, 0.205, 0), VINHO, 0.020, k=3)
    m.almofada((0.160, 0.014, 0.014), (0, 0.215, 0.176), OURO, 0.006, k=2)
    for k in range(4):  # as toalhinhas
        m.almofada((0.190, 0.032, 0.150), (-0.110, 0.452 + k * 0.032, 0.0), [BRANCO, MENTA, ROSA, BRANCO][k], 0.014, k=3)
    m.almofada((0.170, 0.110, 0.120), (0.120, 0.490, 0.020), MENTA, 0.018, k=3)
    # a caixinha de força, com o visor, e a caneta no descanso
    m.almofada((0.210, 0.120, 0.170), (-0.105, 0.815, -0.050), ROSA, 0.030, k=4)
    m.almofada((0.100, 0.044, 0.010), (-0.105, 0.838, 0.036), ESCURO, 0.005, k=2)
    m.caixa((0.060, 0.008, 0.004), (-0.105, 0.838, 0.042), "#8CE0C0", 0.001)
    m.torno([(0.020, 0), (0.020, 0.012), (0.015, 0.016), (0, 0.016)], (-0.160, 0.782, 0.034), OURO, (90, 0, 0), 20)
    m.torno([(0.0090, 0), (0.0130, 0.020), (0.0150, 0.080), (0.0130, 0.120), (0, 0.124)], (0.060, 0.775, 0.095), ROSA_E, (62, 90, 0), 22)
    m.varrer([(0.165, 0.840, 0.095), (0.200, 0.850, 0.060), (0.180, 0.790, -0.050), (0.060, 0.775, -0.110), (-0.010, 0.800, -0.110)], 0.0055, ESCURO, 8, 6)
    for k, c in enumerate(("#D9A25E", "#7FB4D8", "#8C5A44", "#F6F1E6")):  # as brocas no suporte
        x = 0.060 + k * 0.036
        m.torno([(0.0035, 0), (0.0035, 0.040)], (x, 0.760, -0.040), INOX, lados=10)
        m.torno([(0.0110, 0), (0.0130, 0.006), (0.0080, 0.032), (0, 0.036)], (x, 0.796, -0.040), c, lados=16)
    m.almofada((0.165, 0.022, 0.050), (0.114, 0.762, -0.040), ESCURO, 0.008, k=2)
    m.salvar(LOJA)

    m = Peca("coletor_coluna")
    m.almofada((0.420, 0.500, 0.360), (0, 0.290, 0), CREME, 0.060, k=4)
    m.almofada((0.436, 0.060, 0.376), (0, 0.070, 0), MENTA_E, 0.026, k=3)
    for x in (-0.15, 0.15):
        for z in (-0.12, 0.12):
            m.bola(0.032, (x, 0.030, z), ESCURO, lados=14, aneis=8)
    for k in range(7):
        m.almofada((0.250, 0.012, 0.010), (0, 0.200 + k * 0.030, 0.182), MENTA_E, 0.005, k=1)
    m.almofada((0.130, 0.050, 0.012), (0, 0.460, 0.180), ESCURO, 0.006, k=2)
    m.caixa((0.070, 0.009, 0.004), (-0.014, 0.460, 0.188), "#8CE0C0", 0.001)
    m.varrer([(0.0, 0.530, -0.060), (0.0, 0.720, -0.075), (0.030, 0.900, -0.060), (0.120, 1.030, 0.000), (0.230, 1.020, 0.080)], 0.040, METAL, 16, 8)
    for k in range(16):  # a mangueira sanfonada
        t = k / 15
        m.torno([(0.040, -0.006), (0.046, 0), (0.040, 0.006)], (0.0 if t < .5 else (t - .5) * .03, 0.550 + t * 0.300, -0.062 - 0.012 * math.sin(t * 2.4)), "#9AA4AB", lados=18)
    m.torno([(0.040, 0.0), (0.050, 0.030), (0.105, 0.110), (0.112, 0.122), (0.104, 0.124), (0.045, 0.036)], (0.225, 1.022, 0.076), MENTA, (112, 42, 0), 30)
    m.salvar(LOJA)


if __name__ == "__main__":
    for f in (cabine, lixadeira, coletor, molde, tips, bacia, sais, colher, toalha_spa, moveis):
        f()
