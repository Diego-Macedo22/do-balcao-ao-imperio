"""Portas de dentro da loja: a moldura (fica na parede) e a folha (o código abre). Contrato em OBRA.md, "Portas".
Folha: dobradiça na origem, indo pra +X; a de correr também sai da origem. Moldura: centro do módulo, no chão.
Parede de 15 cm: a moldura tem 19 e cobre a borda do buraco. Uso: python3 fontes_blender/portas/portas.py [ids...]"""
import pathlib, sys
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "estudio"))
from base import Modelo, MADEIRA_MEL, NOGUEIRA, INOX, CROMADO, LATAO, FERRO, PRETO_FOSCO  # noqa: E402

PASTA = "assets/modelos/construcao/"
VIDRO = ("#CFE6EA", 0.0, .08, None)
FUNDO = .19  # da moldura
ESP = .04  # da folha
PECAS = {}


def peca(limite=1500, **acab):
    def deco(f):
        def faz():
            m = Modelo(f.__name__, PASTA + f.__name__ + ".glb", {"vidro": VIDRO, **acab}, sombra=.4, alcance=.08, chao=False)
            m.alfa["vidro"] = .34
            f(m)
            n = m.exportar()
            if n > limite:
                print(f"   AVISO {m.id}: {n} triângulos, limite {limite}")
        PECAS[f.__name__] = faz
        return f
    return deco


def cx(m, comp, x, y, z, ch=.006, seg=1, **kw):
    """Caixa pelos limites (menor, maior)."""
    return m.caixa(comp, (x[1] - x[0], y[1] - y[0], z[1] - z[0]), pos=((x[0] + x[1]) / 2, (y[0] + y[1]) / 2, (z[0] + z[1]) / 2), ch=ch, seg=seg, **kw)


def batente(m, comp, w, h, larg=.07, fundo=FUNDO, cx0=0.0, soleira=None, ch=.008):
    """Dois montantes e a verga em volta do vão w x h."""
    z = (-fundo / 2, fundo / 2)
    for s in (-1, 1):
        cx(m, comp, sorted((cx0 + s * w / 2, cx0 + s * (w / 2 + larg))), (0, h), z, ch, veio="y")
    cx(m, comp, (cx0 - w / 2 - larg, cx0 + w / 2 + larg), (h, h + larg), z, ch, veio="x")
    if soleira:
        cx(m, soleira, (cx0 - w / 2, cx0 + w / 2), (0, .012), (-fundo / 2, fundo / 2), .004)


def dois_lados(f):
    for s in (-1, 1):
        f(s)


def macaneta(m, x, y, comp="puxador", d=1):
    """Alavanca dos dois lados; d: pra que lado ela aponta."""
    def lado(s):
        z = s * ESP / 2
        m.cilindro(comp, .026, .008, base=(x, y, z if s > 0 else z - .008), eixo="z", lados=14, ch=.002, seg=1)
        m.tubo(comp, [(x, y, z), (x, y, z + s * .045), (x + d * .11, y, z + s * .05)], .009, lados=6)
    dois_lados(lado)


def bola(m, x, y, comp="puxador", r=.032):
    def lado(s):
        t = np.linspace(-np.pi / 2, np.pi / 2, 7)
        perfil = [(.024, 0), (.024, .008), (.010, .012), (.010, .026)] + [(max(r * np.cos(a), 0), .026 + r + r * np.sin(a)) for a in t[1:]]
        perfil[-1] = (0, perfil[-1][1])
        m.torno(comp, perfil, base=(x, y, s * ESP / 2), lados=14, rot=(90 * s, 0, 0), lim=60)
    dois_lados(lado)


def barra(m, x, y0, y1, comp="metal", r=.012, sai=.055, z=ESP / 2):
    """Puxador comprido em pé, dos dois lados."""
    def lado(s):
        m.tubo(comp, [(x, y0, s * (z + sai)), (x, y1, s * (z + sai))], r, lados=8)
        for y in (y0 + .1, y1 - .1):
            m.tubo(comp, [(x, y, s * z), (x, y, s * (z + sai))], r * .8, lados=6)
    dois_lados(lado)


def almofadada(m, comp, w, h, linhas, colunas=1, y0=.01, esp=ESP, m_lado=.095, travessa=.10, fundo_tom=.86, base=.0, almofada=True):
    """Folha de travessas e almofadas. linhas: alturas relativas de baixo pra cima."""
    z = (-esp / 2, esp / 2)
    for x in ((0, m_lado), (w - m_lado, w)):
        cx(m, comp, x, (y0, y0 + h), z, .004, veio="y")
    util = h - travessa * (len(linhas) + 1) - base
    y = y0
    meio = m_lado * .8 if colunas > 1 else 0
    larg = (w - 2 * m_lado - meio * (colunas - 1)) / colunas
    cx(m, comp, (m_lado, w - m_lado), (y, y + travessa + base), z, .004, veio="x")
    y += travessa + base
    for fr in linhas:
        alto = util * fr / sum(linhas)
        for c in range(colunas):
            x0 = m_lado + c * (larg + meio)
            cx(m, comp, (x0 - .004, x0 + larg + .004), (y - .004, y + alto + .004), (-.007, .007), 0, tom=fundo_tom, veio="y")
            if almofada:
                cx(m, comp, (x0 + .022, x0 + larg - .022), (y + .022, y + alto - .022), (-.015, .015), .008, veio="y")
            if c:
                cx(m, comp, (x0 - meio, x0), (y, y + alto), z, .004, veio="y")
        y += alto
        cx(m, comp, (m_lado, w - m_lado), (y, y + travessa), z, .004, veio="x")
        y += travessa


def dobradicas(m, h, comp="puxador"):
    for y in (.25, h / 2, h - .25):
        m.cilindro(comp, .011, .09, base=(0, y, ESP / 2 + .002), lados=8, ch=.002, seg=1)


# --- 1 m ---------------------------------------------------------------------------------------------
W, H = .84, 2.27


@peca()
def porta_vaivem_moldura(m):
    batente(m, "madeira", W, H, soleira="metal")


@peca(1800)
def porta_madeira_folha(m):
    almofadada(m, "madeira", .83, 2.24, (1.0, 1.25, .5), 2)
    bola(m, .765, 1.0)
    dobradicas(m, 2.24)


@peca()
def porta_madeira_moldura(m):
    batente(m, "madeira", W, H, soleira="madeira")
    dois_lados(lambda s: cx(m, "madeira", (-.5, .5), (H + .07, H + .105), sorted((s * .06, s * .115)), .008, veio="x"))


@peca(estrutura=PRETO_FOSCO, madeira=("#D8B48A", 0, .5, "madeira_media"), metal=PRETO_FOSCO)
def porta_moderna_folha(m):
    # folha lisa de carvalho claro com frisos deitados e um rasgo de vidro em pé
    x0, x1 = .60, .68
    z = (-ESP / 2, ESP / 2)
    n = 6
    for i in range(n):
        y = (.01 + 2.24 * i / n + .005, .01 + 2.24 * (i + 1) / n - .005)
        cx(m, "madeira", (0, x0), y, z, .003, veio="x", tom=1 - .03 * (i % 2))
        cx(m, "madeira", (x1, .83), y, z, .003, veio="x", tom=1 - .03 * (i % 2))
    cx(m, "estrutura", (.004, x0 - .004), (.02, 2.24), (-.012, .012), 0)
    cx(m, "estrutura", (x1 + .004, .826), (.02, 2.24), (-.012, .012), 0)
    cx(m, "vidro", (x0, x1), (.012, 2.248), (-.006, .006), 0)
    barra(m, .755, .55, 1.65, "metal", .013)


@peca(estrutura=PRETO_FOSCO)
def porta_moderna_moldura(m):
    batente(m, "estrutura", .86, 2.29, larg=.045, fundo=.17, soleira="estrutura", ch=.003)


@peca(metal=INOX, detalhe=("#FFFFFF", 0, .6, None))
def porta_vidro_folha(m):
    cx(m, "vidro", (.012, .825), (.09, 2.16), (-.007, .007), .002)
    cx(m, "metal", (0, .83), (.012, .11), (-.018, .018), .004)
    cx(m, "metal", (0, .83), (2.14, 2.245), (-.018, .018), .004)
    barra(m, .74, .62, 1.62, "metal", .015, .06, .007)
    for k in range(3):  # faixa de segurança: três tiras que afinam
        e = .034 - .010 * k
        y = 1.30 - .055 * k
        dois_lados(lambda s: cx(m, "detalhe", (.05, .68), (y, y + e), sorted((s * .007, s * .0085)), 0))


@peca(metal=INOX)
def porta_vidro_moldura(m):
    batente(m, "metal", .86, 2.28, larg=.05, fundo=.17, soleira="metal", ch=.003)


@peca(1900, madeira=NOGUEIRA)
def porta_saloon_folha(m):
    # meia folha de bangue-bangue: topo em curva, venezianas e ponta torneada
    w, y0, y1 = .415, .62, 1.72
    z = (-.018, .018)
    topo = lambda x: y1 - .20 * (np.sin(np.pi / 2 * x / w) ** 1.6)
    xs = np.linspace(0, w, 9)
    cx(m, "madeira", (0, .055), (y0, topo(0) - .02), z, .004, veio="y")
    cx(m, "madeira", (w - .055, w), (y0, topo(w) - .01), z, .004, veio="y")
    cx(m, "madeira", (.055, w - .055), (y0, y0 + .10), z, .004, veio="x")
    pts = [(x, topo(x)) for x in xs] + [(x, topo(x) - .10) for x in xs[::-1]]
    m.prisma("madeira", [(x, -y) for x, y in pts], .036, base=(0, 0, -.018), ch=.004, seg=1, rot=(90, 0, 0), veio="x")
    y = y0 + .125
    while y < topo(w / 2) - .13:
        m.caixa("madeira", (w - .11, .052, .008), pos=(w / 2, y, 0), ch=0, rot=(38, 0, 0), tom=.92, veio="x")
        y += .052
    for x in (.0275, w - .0275):
        m.torno("puxador", [(.012, 0), (.02, .012), (.02, .02), (.008, .03), (.016, .045), (0, .06)], base=(x, topo(x) - .02, 0), lados=10, lim=60)


@peca(madeira=NOGUEIRA)
def porta_saloon_moldura(m):
    batente(m, "madeira", W, H, soleira="madeira")
    # cabeceira recortada
    xs = np.linspace(-.5, .5, 21)
    pts = [(x, H + .10 + .10 * np.cos(np.pi * x) ** 2 - .03 * np.cos(6 * np.pi * x)) for x in xs] + [(.5, H + .02), (-.5, H + .02)]
    m.prisma("madeira", [(x, -y) for x, y in pts], .05, base=(0, 0, .075), ch=.005, seg=1, rot=(90, 0, 0), veio="x")
    m.prisma("madeira", [(x, -y) for x, y in pts], .05, base=(0, 0, -.125), ch=.005, seg=1, rot=(90, 0, 0), veio="x")


# --- 2 m ---------------------------------------------------------------------------------------------
W2 = 1.80


def envidracada(m, comp, w, h, linhas, colunas, base, vid="vidro", y0=.01, lado=.09, trav=.09, barra_=.022):
    z = (-ESP / 2, ESP / 2)
    for x in ((0, lado), (w - lado, w)):
        cx(m, comp, x, (y0, y0 + h), z, .004, veio="y")
    cx(m, comp, (lado, w - lado), (y0, y0 + trav + .04), z, .004)
    cx(m, comp, (lado, w - lado), (y0 + base, y0 + base + trav), z, .004)
    cx(m, comp, (lado, w - lado), (y0 + h - trav, y0 + h), z, .004)
    cx(m, comp, (lado - .004, w - lado + .004), (y0 + trav, y0 + base + .01), (-.007, .007), 0, tom=.88)
    cx(m, comp, (lado + .025, w - lado - .025), (y0 + trav + .065, y0 + base - .025), (-.016, .016), .008)
    a, b = y0 + base + trav, y0 + h - trav
    cx(m, vid, (lado - .004, w - lado + .004), (a - .004, b + .004), (-.004, .004), 0)
    for i in range(1, linhas):
        y = a + (b - a) * i / linhas
        cx(m, comp, (lado, w - lado), (y - barra_ / 2, y + barra_ / 2), (-.014, .014), .003)
    for i in range(1, colunas):
        x = lado + (w - 2 * lado) * i / colunas
        cx(m, comp, (x - barra_ / 2, x + barra_ / 2), (a, b), (-.013, .013), .003)


@peca(2000, pintura=("#7FA287", 0, .5, None))
def porta_dupla_folha(m):
    envidracada(m, "pintura", .893, 2.24, 4, 2, .62)
    macaneta(m, .845, 1.02, d=-1)
    dobradicas(m, 2.24)


@peca(pintura=("#7FA287", 0, .5, None))
def porta_dupla_moldura(m):
    batente(m, "pintura", W2, H, soleira="metal")
    dois_lados(lambda s: cx(m, "pintura", (-.99, .99), (H + .07, H + .115), sorted((s * .06, s * .125)), .010))


@peca(1700, madeira=("#B4774A", 0, .6, "madeira_nos"), estrutura=FERRO, metal=FERRO)
def porta_correr_folha(m):
    # celeiro: tábuas em pé, travessas e um Z, pendurada em duas roldanas. A origem é a beira esquerda, de frente
    w, h, z = 1.0, 2.33, (.0, .028)
    n = 7
    for i in range(n):
        cx(m, "madeira", (w * i / n + .002, w * (i + 1) / n - .002), (.03, h), z, .003, veio="y", tom=[1, .93, 1.04, .96, 1.0, .91, 1.02][i])
    f = (.028, .05)
    for y in (.09, 1.10, h - .20):
        cx(m, "madeira", (.02, w - .02), (y, y + .13), f, .004, veio="x", tom=.84)
    for y0, y1 in ((.22, 1.10), (1.23, h - .20)):
        L = np.hypot(w - .12, y1 - y0) - .06
        ang = np.degrees(np.arctan2(y1 - y0, w - .12))
        m.caixa("madeira", (L, .11, .02), pos=(w / 2, (y0 + y1) / 2, .039), ch=.003, seg=1, rot=(0, 0, ang), veio="x", tom=.84)
    for x in (.2, .8):
        cx(m, "estrutura", (x - .025, x + .025), (h - .32, h + .13), (.05, .058), .002)
        m.cilindro("estrutura", .048, .022, base=(x, h + .135, .012), eixo="z", lados=16, ch=.004, seg=1)
        m.cilindro("estrutura", .013, .06, base=(x, h + .135, .005), eixo="z", lados=8, ch=.002, seg=1)
    m.tubo("metal", [(.10, .95, .028), (.10, .95, .09), (.10, 1.35, .09), (.10, 1.35, .028)], .012, lados=6)


@peca(madeira=("#B4774A", 0, .6, "madeira_nos"), estrutura=FERRO)
def porta_correr_moldura(m):
    batente(m, "madeira", W, H, cx0=-.48, soleira="madeira", larg=.06)
    # trilho por cima do vão e do pedaço de parede onde a folha descansa
    cx(m, "estrutura", (-.97, .97), (2.385, 2.425), (.115, .125), .002)
    for x in (-.9, -.3, .3, .9):
        cx(m, "estrutura", (x - .02, x + .02), (2.385, 2.425), (.07, .125), .002)
    for x in (-.965, .965):
        cx(m, "estrutura", (x - .012, x + .012), (2.37, 2.50), (.10, .16), .003)


@peca(metal=INOX, detalhe=("#2E8B80", 0, .5, None))
def porta_automatica_folha(m):
    z = (-.016, .016)
    w = .455
    for x in ((0, .035), (w - .035, w)):
        cx(m, "metal", x, (.012, 2.20), z, .003)
    for y in ((.012, .075), (2.14, 2.20)):
        cx(m, "metal", (.035, w - .035), y, z, .003)
    cx(m, "vidro", (.03, w - .03), (.07, 2.145), (-.005, .005), 0)
    dois_lados(lambda s: cx(m, "detalhe", (.035, w - .035), (1.18, 1.27), sorted((s * .005, s * .0065)), 0))


@peca(1500, metal=INOX, estrutura=PRETO_FOSCO, detalhe=("#2E8B80", 0, .5, None))
def porta_automatica_moldura(m):
    batente(m, "metal", W2, 2.40, larg=.05, fundo=.19, soleira="metal", ch=.003)
    # caixa do motor em cima, com o sensor
    cx(m, "metal", (-.90, .90), (2.21, 2.40), (-.075, .075), .004)
    dois_lados(lambda s: cx(m, "estrutura", (-.07, .07), (2.235, 2.285), sorted((s * .07, s * .092)), .008))
    # os vidros fixos dos lados
    for s in (-1, 1):
        a, b = sorted((s * .45, s * .90))
        for x in ((a, a + .03), (b - .03, b)):
            cx(m, "metal", x, (.012, 2.21), (-.052, -.028), .003)
        cx(m, "metal", (a, b), (.012, .075), (-.052, -.028), .003)
        cx(m, "vidro", (a + .025, b - .025), (.07, 2.215), (-.044, -.036), 0)


@peca(2600, pintura=("#5B2333", 0, .42, None), detalhe=LATAO)
def porta_gala_folha(m):
    almofadada(m, "pintura", .893, 2.24, (.8, 1.5), 1, m_lado=.12, travessa=.12)
    # filete dourado em volta das almofadas
    util = 2.24 - .12 * 3
    y = .01 + .12
    for fr in (.8, 1.5):
        alto = util * fr / 2.3
        a, b, c, d = .12 + .055, .893 - .12 - .055, y + .055, y + alto - .055
        dois_lados(lambda s: m.tubo("detalhe", [(a, c, s * .015), (b, c, s * .015), (b, d, s * .015), (a, d, s * .015)], .007, lados=5, fechado=True))
        y += alto + .12
    # puxador de argola comprida
    dois_lados(lambda s: m.torno("puxador", [(.0, 0), (.034, 0), (.034, .006), (.012, .012), (.010, .03), (0, .034)], base=(.835, 1.34, s * ESP / 2), lados=12, rot=(90 * s, 0, 0), lim=60))
    barra(m, .835, .82, 1.32, "puxador", .013, .05)
    dobradicas(m, 2.24)


@peca(3000, pintura=("#5B2333", 0, .42, None), detalhe=LATAO)
def porta_gala_moldura(m):
    batente(m, "pintura", W2, 2.28, larg=.06)
    cx(m, "detalhe", (-.90, .90), (0, .012), (-.095, .095), .004)
    # bandeira em meia-lua com raios dourados
    h0, alto = 2.34, .34
    n = 18
    arco = [(.86 * np.cos(t), h0 + .02 + alto * np.sin(t)) for t in np.linspace(0, np.pi, n + 1)]
    pts = [(-.96, h0), (-.96, h0 + .45), (.96, h0 + .45), (.96, h0)] + arco
    for i in range(n):  # o tímpano em volta da meia-lua, em fatias
        (x0, y0), (x1, y1) = arco[i], arco[i + 1]
        P = [(x, y, z) for z in (-.06, .06) for x, y in ((x0, y0), (x1, y1), (x1, h0 + .45), (x0, h0 + .45))]
        F = [(4, 5, 6, 7)[::-1], (0, 1, 2, 3), (0, 4, 5, 1)[::-1], (3, 2, 6, 7)[::-1], (0, 3, 7, 4)[::-1], (1, 5, 6, 2)[::-1]]
        m.malha("pintura", P, F, lim=30, faz_sombra=False)
    for a, b in ((-.96, -.86), (.86, .96)):
        cx(m, "pintura", (a, b), (h0, h0 + .45), (-.06, .06), 0)
    cx(m, "vidro", (-.86, .86), (h0, h0 + alto + .02), (-.004, .004), 0)
    dois_lados(lambda s: m.tubo("detalhe", [(x, y, s * .06) for x, y in arco], .010, lados=5))
    for t in np.radians([30, 60, 90, 120, 150]):
        m.tubo("detalhe", [(.12 * np.cos(t), h0 + .01 + .10 * np.sin(t), 0), (.86 * np.cos(t), h0 + .02 + alto * np.sin(t), 0)], .008, lados=5)
    m.tubo("detalhe", [(.13 * np.cos(t), h0 + .005 + .11 * np.sin(t), 0) for t in np.linspace(0, np.pi, 9)], .009, lados=5)
    # pilastras com base e capitel, e a cornija
    for s in (-1, 1):
        for f in (-1, 1):
            z = sorted((f * .07, f * .125))
            x = sorted((s * .90, s * .99))
            cx(m, "pintura", x, (0, 2.62), z, .006)
            cx(m, "detalhe", (x[0] - .008 if s < 0 else x[0], x[1] if s < 0 else x[1] + .008), (.16, .185), sorted((f * .07, f * .132)), .004)
            cx(m, "detalhe", (x[0] - .008 if s < 0 else x[0], x[1] if s < 0 else x[1] + .008), (2.56, 2.60), sorted((f * .07, f * .135)), .004)
    dois_lados(lambda s: cx(m, "pintura", (-1.0, 1.0), (2.79, 2.86), sorted((s * .05, s * .15)), .012))
    dois_lados(lambda s: cx(m, "detalhe", (-1.0, 1.0), (2.765, 2.79), sorted((s * .05, s * .135)), .006))


@peca(3200, detalhe=("#C46A4A", 0, .8, None), pintura=("#E9DCC3", 0, .8, None))
def porta_arco_moldura(m):
    # arco de tijolinho sem folha: as aduelas em leque e as laterais em amarração
    r, pe = .78, 1.62  # raio do arco e a altura onde ele nasce
    z = (-.10, .10)
    rng = np.random.default_rng(5)
    tom = lambda: float(rng.uniform(.84, 1.10))
    n = 17
    fora = lambda t: min(.965 / max(abs(np.cos(t)), 1e-6), (2.72 - pe) / max(np.sin(t), 1e-6))
    for i in range(n):
        a, b = np.pi * i / n + .008, np.pi * (i + 1) / n - .008
        ra, rb = min(fora(a), r + .20), min(fora(b), r + .20)
        P = [(q * np.cos(t), pe + q * np.sin(t), w) for w in z for q, t in ((r, a), (ra, a), (rb, b), (r, b))]
        F = [(0, 1, 2, 3)[::-1], (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
        m.malha("detalhe", P, F, tom=tom(), lim=30, faz_sombra=False)
    # reboco nos cantos de cima
    k = 8
    for s in (-1, 1):
        for i in range(k):
            t0, t1 = np.pi / 2 * i / k, np.pi / 2 * (i + 1) / k
            q = [((r + .19) * np.cos(t), pe + (r + .19) * np.sin(t)) for t in (t0, t1)]
            (x0, y0), (x1, y1) = q
            P = [(s * min(x, .97), min(y, 2.74), w) for w in (-.078, .078) for x, y in ((x0, y0), (x0, 2.74), (x1, 2.74), (x1, y1))]
            F = [(0, 1, 2, 3)[::-1], (4, 5, 6, 7), (0, 3, 7, 4)[::-1]]
            F = [f if s > 0 else f[::-1] for f in F]
            m.malha("pintura", P, F, lim=30, faz_sombra=False)
    # laterais: fiada inteira e fiada partida
    alt = .09
    for s in (-1, 1):
        for i in range(int(round(pe / alt))):
            y = (i * alt + .004, (i + 1) * alt - .004)
            cortes = [r, .97] if i % 2 else [r, r + .10, .97]
            for a, b in zip(cortes, cortes[1:]):
                x = sorted((s * (a + (.003 if a > r else 0)), s * b))
                cx(m, "detalhe", x, y, z, 0, tom=tom())
        cx(m, "pintura", sorted((s * (r + .012), s * .965)), (0, pe), (-.092, .092), 0)


if __name__ == "__main__":
    for id in sys.argv[1:] or PECAS:
        PECAS[id]()
