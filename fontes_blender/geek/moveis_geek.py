"""Móveis da loja geek: madeira clara, metal escuro e a marca da loja em `pintura` (pitaya) com o raio de quadrinho e as
luzinhas turquesa. Medidas e vagas são de data/varejo/moveis_geek.json. Uso: python fontes_blender/geek/moveis_geek.py [ids...]"""
import json, sys
from produtos import *  # noqa: F401,F403  (traz estudio e esportes pro caminho)
from produtos import quindim, estrela
from base import RAIZ, Modelo, contorno, curva, giro
from moveis_base import movel_de, cx, placa, ret2 as ret, chapa, disco, etiqueta, cano, prateleira

LOJA = "assets/modelos/loja/geek/"
PECAS = json.load(open(RAIZ / "data/varejo/moveis_geek.json"))["pecas"]
CREME, ESCURO, OURO, LUZ, AMARELO, NOITE = "#F3E7CF", "#2A2733", "#EDB73A", "#4BE0C4", "#FFD23F", "#2E2350"
ACAB = {"madeira": ("#DDBB92", 0.0, .55, "madeira_media"), "tampo": ("#DDBB92", 0.0, .45, "madeira_larga"), "metal": ("#50505F", .35, .42, None),
        "estrutura": ("#37323F", .2, .5, None), "pintura": ("#B8328C", 0.0, .45, None), "detalhe": ("#F6F1E7", 0.0, .5, None), "visor": ("#C9DDE6", .55, .12, None),
        "vidro": ("#CFEAF2", 0.0, .1, None)}
FEITOS = {}
movel = movel_de(LOJA, PECAS, ACAB, FEITOS)


def raio(m, x, y, h, z, comp="detalhe", lado=1, **kw):
    """O raio da loja geek, com a ponta de baixo em y."""
    P = [(.30, 1), (-.26, .44), (-.02, .44), (-.20, 0), (.34, .60), (.08, .60), (.50, 1)]
    ini = len(m.pecas)
    for a, b in (((0, 1, 5, 6), None), ((1, 2, 4, 5), None), ((2, 3, 4), None)):
        chapa(m, comp, [(x + P[i][0] * h * .8 * lado, y + P[i][1] * h) for i in a], z, lado, **kw)
    return ini


def friso(m, x0, x1, y0, y1, z, n, lado=1, comp="pintura", outro="detalhe"):
    """Tarja da marca com a borda de cima em zigue-zague de quadrinho."""
    xs = np.linspace(x0, x1, n * 2 + 1)
    m_ = (y0 + y1) / 2 + (y1 - y0) * .10
    for k in range(n):
        a, b, c = xs[2 * k:2 * k + 3]
        chapa(m, comp, [(a, y0), (c, y0), (c, m_), (b, y1), (a, m_)], z, lado)
    if outro:
        for k in range(n):
            a, b, c = xs[2 * k:2 * k + 3]
            w = (b - a) * .55
            chapa(m, outro, [(b - w, y0 + (y1 - y0) * .16), (b + w, y0 + (y1 - y0) * .16), (b, y0 + (y1 - y0) * .62)], z + lado * .0006, lado)


def testeira(m, x, y, z0, z1, n=3, raios=True):
    """Placa do alto do móvel: moldura arredondada na cor da loja, com raio no meio e estrelas."""
    placa(m, "pintura", ret(x, y, .045), z0, z1, ch=.007)
    c, h = sum(x) / 2, y[1] - y[0]
    chapa(m, "detalhe", ret((c - h * .9, c + h * .9), (y[0] + h * .14, y[1] - h * .14), h * .34, 2), z1 + .0006)
    raio(m, c - .01, y[0] + h * .20, h * .60, z1 + .0014, "pintura")
    for s in (-1, 1):
        for k in range(n):
            chapa(m, "atlas", estrela(h * .16, .5, 5, c + s * (h * 1.35 + k * h * .75), (y[0] + y[1]) / 2), z1 + .0006, cor=(AMARELO, LUZ, "#FFFFFF")[k % 3])


# --- expositores -----------------------------------------------------------------------------------
@movel(900)
def estante_mangas(m):
    ys = sorted({v[1] for v in PECAS["estante_mangas"]["expo"]["vagas"]})
    cx(m, "madeira", (-.78, .78), (.02, 1.62), (-.178, -.155), ch=0, fora=("y-", "y+"))
    for s in (-1, 1):
        cx(m, "pintura", sorted((s * .772, s * .800)), (0, 1.70), (-.180, .160), ch=.007)
        X = s * .8004
        for y, r in ((1.36, .075), (1.14, .055), (.96, .038), (.82, .026)):  # retícula de quadrinho na lateral
            P = [(X, y + r * np.sin(t), -s * r * np.cos(t)) for t in np.arange(10) * np.pi / 5]
            m.malha("detalhe", P, [tuple(range(10))], faz_sombra=False)
    for x in (-.25, .25):
        cx(m, "madeira", (x - .009, x + .009), (.08, 1.62), (-.155, .130), ch=0, fora=("y-", "y+"))
    for y in ys:
        cx(m, "madeira", (-.772, .772), (y - .024, y), (-.155, .145), ch=.004)
        cx(m, "metal", (-.772, .772), (y - .030, y + .006), (.145, .155), ch=.003)
        for x in (-.5, 0, .5):
            etiqueta(m, x, y - .024, .1558, w=.07, h=.022)
    cx(m, "estrutura", (-.772, .772), (0, .076), (-.150, .130), ch=0, fora=("y-", "y+"))
    testeira(m, (-.80, .80), (1.605, 1.75), -.180, -.120, 3)


@movel(900)
def nicho_figuras(m):
    ys = sorted({v[1] for v in PECAS["nicho_figuras"]["expo"]["vagas"]})
    cx(m, "atlas", (-.78, .78), (.04, 1.62), (-.196, -.176), ch=0, cor=NOITE, fora=("y-", "y+"))
    # estrelinhas no fundo, como um palco
    rng = np.random.default_rng(5)
    for i, x in enumerate(np.linspace(-.70, .70, 15)):
        y = ys[i % 4] + rng.uniform(.10, .34)
        chapa(m, "atlas", [(x, y + .014), (x - .008, y), (x, y - .014), (x + .008, y)], -.1754, cor=(LUZ, "#F7F5F0", "#E0408F")[i % 3])
    for s in (-1, 1):
        cx(m, "estrutura", sorted((s * .770, s * .800)), (0, 1.70), (-.200, .190), ch=.006)
        cx(m, "atlas", sorted((s * .754, s * .770)), (.10, 1.60), (.150, .166), ch=0, cor=LUZ, fora=("y-", "y+"))  # fita de luz
    for x in (-.25, .25):
        cx(m, "estrutura", (x - .007, x + .007), (.08, 1.62), (-.176, .150), ch=0, fora=("y-", "y+"))
    for y in ys + [1.625]:
        cx(m, "detalhe", (-.770, .770), (y - .022, y), (-.176, .176), ch=.004)
        cx(m, "pintura", (-.770, .770), (y - .028, y + .004), (.176, .188), ch=.003)
        if y > .2:  # luz embaixo de cada prateleira
            cx(m, "atlas", (-.745, .745), (y - .030, y - .022), (.120, .140), ch=0, cor="#FFF3C9", fora=("y+",))
        if y < 1.6:
            for x in (-.5, 0, .5):
                etiqueta(m, x, y - .023, .1888, w=.075, h=.020)
    cx(m, "estrutura", (-.77, .77), (0, .056), (-.170, .150), ch=0, fora=("y-", "y+"))
    testeira(m, (-.80, .80), (1.625, 1.75), -.200, .190, 3)


@movel(700)
def cesta_gibis(m):
    V = PECAS["cesta_gibis"]["expo"]["vagas"]
    for sx in (-1, 1):
        m.perfil("pintura", [(-.365, 0), (.365, 0), (.365, .40), (-.060, .82), (-.365, .82)][::-1], .032, x=sx * .634, ch=.007, seg=1)
        X = sx * .6506
        P = [(X, .30 + .10 * np.sin(t), -.06 - sx * .10 * np.cos(t)) for t in np.arange(14) * 2 * np.pi / 14]
        m.malha("detalhe", P, [tuple(range(14))], faz_sombra=False)
        ini = len(m.pecas)
        raio(m, 0, -.065, .13, 0, "pintura")
        move(m, ini, (sx * .6514, .30, -.06), (0, 90 * sx, 0))
    for y, z in ((.60, -.13), (.28, .16)):  # dois degraus com caimento e divisórias
        cx(m, "madeira", (-.618, .618), (y - .024, y), (z - .15, z + .13), ch=.004)
        cx(m, "madeira", (-.618, .618), (y - .03, y + .085), (z + .13, z + .150), ch=.005)
        friso(m, -.60, .60, y - .020, y + .070, z + .1506, 8)
        for x in (-.3, 0, .3):
            cx(m, "metal", (x - .004, x + .004), (y, y + .15), (z - .14, z + .13), ch=0, fora=("y-",))
        cx(m, "madeira", (-.618, .618), (y, y + .20), (z - .165, z - .150), ch=0)
    cx(m, "estrutura", (-.618, .618), (0, .05), (-.33, .33), ch=0, fora=("y-", "y+"))
    cx(m, "madeira", (-.618, .618), (.05, .24), (.300, .318), ch=0, fora=("y-",))
    cx(m, "madeira", (-.618, .618), (.05, .80), (-.360, -.340), ch=0, fora=("y-",))
    # balão de fala em cima
    placa(m, "detalhe", oval(.52, .20, 16, 0, .845, 2.8), -.345, -.320, ch=.005)
    placa(m, "detalhe", [(-.16, .78), (-.10, .74), (-.20, .69)], -.343, -.322, ch=0)
    for x, t in ((-.13, .10), (0, .10), (.13, .10)):
        chapa(m, "pintura", ret((x - t / 2, x + t / 2), (.815, .875), .012, 1), -.3194)


@movel(950)
def expositor_cartas(m):
    ys = sorted({v[1]: v[2] for v in PECAS["expositor_cartas"]["expo"]["vagas"]}.items())
    cx(m, "madeira", (-.58, .58), (.045, .34), (-.24, .24), ch=.010)
    cx(m, "estrutura", (-.54, .54), (0, .05), (-.20, .20), ch=0, fora=("y-", "y+"))
    friso(m, -.56, .56, .09, .24, .2406, 7)
    for s in (-1, 1):
        m.perfil("pintura", [(-.24, .34), (.24, .34), (.24, .50), (.0, 1.02), (-.24, 1.06)][::-1], .024, x=s * .588, ch=.006, seg=1)
    for y, z in ys:  # degraus de arquibancada
        cx(m, "madeira", (-.576, .576), (y - .022, y), (z - .095, z + .085), ch=.004)
        cx(m, "metal", (-.576, .576), (y - .024, y + .022), (z + .085, z + .094), ch=.003)
        for x in (-.367, 0, .367):
            etiqueta(m, x, y - .012, z + .0948, w=.08, h=.026)
        cx(m, "detalhe", (-.576, .576), (y - .26 if y > .5 else .34, y - .022), (z - .10, z - .088), ch=0, fora=("y-", "y+"))
    for x in (-.184, .184):
        for y, z in ys:
            cx(m, "metal", (x - .003, x + .003), (y, y + .10), (z - .09, z + .08), ch=0, fora=("y-",))
    # leque de cartas gigantes no alto
    cx(m, "madeira", (-.576, .576), (.98, 1.05), (-.245, -.225), ch=0)
    for k, g in enumerate((26, 0, -26)):
        ini = len(m.pecas)
        placa(m, "detalhe" if k != 1 else "pintura", ret((-.085, .085), (0, .25), .018, 2), 0, .012, ch=.003)
        chapa(m, "atlas", ret((-.066, .066), (.030, .222), .010, 1), .0126, cor=("#1FA9A6", "#FFF8E7", "#7A55D8")[k])
        if k == 1:
            raio(m, -.012, .062, .13, .0134, "atlas", cor=AMARELO)
        else:
            chapa(m, "atlas", estrela(.040, .5, 5, 0, .126), .0134, cor=AMARELO)
        move(m, ini, (-.07 * (g / 26), 1.035, -.236 + .012 * (k == 1)), (0, 0, g))


@movel(900)
def estante_tabuleiro(m):
    ys = sorted({v[1] for v in PECAS["estante_tabuleiro"]["expo"]["vagas"]})
    cx(m, "madeira", (-.78, .78), (.02, 1.50), (-.208, -.186), ch=0, fora=("y-", "y+"))
    for s in (-1, 1):
        cx(m, "madeira", sorted((s * .770, s * .800)), (0, 1.52), (-.210, .190), ch=.007)
        X = s * .8004  # face de dado na lateral
        q = lambda dy, dz, r, n=10: [(X, 1.0 + dy + r * np.sin(t), -s * (dz + r * np.cos(t))) for t in np.arange(n) * 2 * np.pi / n]
        P = [(X, 1.0 + b, -s * a) for a, b in contorno(.26, .26, .05, 2)[::-1]]
        m.malha("pintura", P, [tuple(range(len(P)))], faz_sombra=False)
        for dy, dz in ((0, 0), (.07, .07), (-.07, -.07), (.07, -.07), (-.07, .07)):
            P = [(a + s * .0006, b, c) for a, b, c in q(dy, dz, .025, 8)]
            m.malha("detalhe", P, [tuple(range(8))], faz_sombra=False)
    for y in ys:
        cx(m, "madeira", (-.770, .770), (y - .026, y), (-.186, .170), ch=.004)
        cx(m, "metal", (-.770, .770), (y - .032, y + .010), (.170, .180), ch=.003)
        for x in (-.5, 0, .5):
            etiqueta(m, x, y - .024, .1808, w=.08, h=.026)
    cx(m, "estrutura", (-.77, .77), (0, .074), (-.170, .150), ch=0, fora=("y-", "y+"))
    testeira(m, (-.80, .80), (1.455, 1.60), -.210, -.140, 3)


@movel(550)
def pedestal_heroi(m):
    """Palco redondo com dois degraus, aro de luz e plaquinha."""
    n = 22
    m.torno("estrutura", [(.48, 0), (.49, .015), (.49, .13), (.47, .15), (0, .15)], lados=n, lim=40)
    m.torno("atlas", [(.492, .055), (.492, .095)], lados=n, cor=LUZ)
    m.torno("pintura", [(.41, .15), (.41, .40), (.385, .425), (0, .425)], lados=n, lim=40)
    m.torno("detalhe", [(.40, .418), (.36, .449), (0, .449)], lados=n, lim=30)
    m.torno("atlas", [(.33, .4495), (.29, .4500)], lados=n, cor=LUZ)
    t = np.arange(12) * 2 * np.pi / 12
    for a in t[::2]:  # retícula em volta
        P = np.array([(p[0], p[1], .411) for p in oval(.11, .11, 10, 0, .28)])
        P[:, 2] = np.sqrt(.411 ** 2 - P[:, 0] ** 2)
        P = P @ giro(0, np.degrees(a), 0).T
        m.malha("detalhe", P, [tuple(range(10))], faz_sombra=False, lim=80)
    m.caixa("atlas", (.24, .075, .02), (0, .085, .492), ch=.006, seg=1, cor=OURO)
    chapa(m, "atlas", ret((-.09, .09), (.078, .098), .004, 1), .5026, cor=ESCURO)


@movel(1100)
def balcao_geek(m):
    m.prisma("tampo", contorno(2.1, .8, .07, 4), .040, (0, .660, 0), ch=.010, seg=2, veio="x")
    cx(m, "estrutura", (-.98, .98), (0, .075), (-.30, .310), ch=0, fora=("y-", "y+"))
    m.prisma("pintura", [(x, z + .285) for x, z in contorno(2.02, .13, (.06, .01, .01, .06), 3)], .585, (0, .075, 0), ch=0, fora=("y+",))
    for a, b in ((-1.01, -.98), (.98, 1.01), (.31, .335)):
        cx(m, "madeira", (a, b), (.075, .660), (-.350, .225), ch=.005 if abs(a) > .5 else 0)
    cx(m, "madeira", (-.98, .98), (.075, .105), (-.345, .225), ch=0)
    z = .3508
    # página de quadrinho na frente: quadros brancos com cena
    Q = [([-.92, -.50], .13, .60), ([-.44, .20], .13, .60), ([.26, .92], .36, .60), ([.26, .56], .13, .32), ([.62, .92], .13, .32)]
    for x, y0, y1 in Q:
        chapa(m, "atlas", ret(x, (y0, y1), .014, 1), z, cor="#FFFFFF")
    C = [("#4BC4DE", 0), (AMARELO, 1), ("#7A55D8", 2), ("#FF7F5F", 3), (NOITE, 4)]
    for c, k in C:
        (a, b), y0, y1 = Q[k]
        chapa(m, "atlas", ret((a + .014, b - .014), (y0 + .014, y1 - .014), .008, 1), z + .0006, cor=c)
    e = z + .0012
    chapa(m, "atlas", [(x * 1.0 - .71, .144 + y) for x, y in onda(.392, 0, .15, .030, 10)], e, cor="#1FA9A6")
    disco(m, "atlas", .055, -.62, .50, e, 14, cor="#FFFFFF")
    chapa(m, "atlas", estrela(.21, .55, 10, -.12, .365), e, cor="#FFFFFF")
    raio(m, -.15, .235, .26, e + .0006, "atlas", cor="#E8443A")
    for x, w, y in ((.36, .16, .52), (.60, .22, .50)):  # balões de fala
        chapa(m, "atlas", oval(w, .085, 14, x, y, 2.6), e, cor="#FFFFFF")
        for d in (-.045, 0, .045):
            disco(m, "atlas", .010, x + d, y, e + .0006, 7, cor=ESCURO)
    chapa(m, "atlas", [(.33, .485), (.37, .482), (.32, .42)], e, cor="#FFFFFF")
    chapa(m, "atlas", [(.64, .465), (.68, .468), (.70, .40)], e, cor="#FFFFFF")
    chapa(m, "atlas", estrela(.070, .5, 5, .41, .225), e, cor="#FFFFFF")
    for dx, dy, r in ((-.09, .06, .012), (.08, .03, .016), (-.02, -.05, .010), (.03, .07, .008)):
        disco(m, "atlas", r, .77 + dx, .225 + dy, e, 7, cor="#FFFFFF")
    # lado de quem atende
    cx(m, "madeira", (-.98, .31), (.36, .382), (-.335, .220), ch=.004)
    for y in ((.11, .355), (.375, .625)):
        cx(m, "madeira", (.34, .975), y, (-.362, -.335), ch=.006)
        cx(m, "metal", (.55, .76), (y[1] - .060, y[1] - .042), (-.380, -.362), ch=.004)


# --- decoração ---------------------------------------------------------------------------------------
@movel(1500)
def mesa_rpg(m):
    """Mesa com partida montada: tabuleiro, peões, dados, cartas e o escudo do mestre."""
    m.prisma("tampo", contorno(1.6, 1.1, .12, 4), .045, (0, .600, 0), ch=.010, seg=1, veio="x")
    m.prisma("atlas", contorno(1.40, .90, .08, 3), .004, (0, .645, 0), ch=0, cor="#3F6B52", fora=("y-",))
    for sx in (-1, 1):
        cx(m, "madeira", (sx * .60 - .05, sx * .60 + .05), (.05, .60), (-.30, .30), ch=.010)
        cx(m, "pintura", (sx * .60 - .07, sx * .60 + .07), (0, .06), (-.42, .42), ch=.012)
    cx(m, "madeira", (-.56, .56), (.24, .32), (-.02, .02), ch=.006)
    y = .6492
    # tabuleiro de hexágonos
    m.prisma("atlas", contorno(.62, .62, .02, 1), .010, (-.08, y, .02), ch=0, cor=CREME, fora=("y-",))
    cores = ("#7FB59A", "#E2B54A", "#6CC3DE", "#C98E5B", "#4E8B6B")
    k = 0
    for i in range(-2, 3):
        for j in range(-2, 3):
            x, z = (i + (j % 2) * .5) * .105, j * .091
            if abs(x) < .27:
                deitada(m, "atlas", [(x - .08 + .054 * np.cos(t), z + .02 + .054 * np.sin(t)) for t in np.pi / 6 + np.arange(6) * np.pi / 3], y + .0106, cor=cores[(i * 2 + j * 3) % 5])
                k += 1
    for x, z, c in ((-.20, -.06, "#E8443A"), (.03, .10, "#2F7FD6"), (-.08, .19, AMARELO), (.10, -.12, "#7A55D8")):
        m.torno("atlas", [(.020, 0), (.017, .010), (.007, .032), (.013, .046), (0, .060)], (x, y + .010, z), lados=8, cor=c, lim=60)
    for x, z, g in ((.36, .12, 20), (.43, .05, 50)):
        m.caixa("atlas", (.034, .034, .034), (x, y + .017, z), ch=.004, seg=1, rot=(0, g, 0), cor="#F7F5F0")
        deitada(m, "atlas", oval(.012, .012, 6, x, z), y + .0346, cor="#E8443A")
    for x, z, g in ((.40, .30, 8), (-.56, .10, 84), (-.10, .40, -4), (-.55, -.18, 95)):  # mãos de cartas
        for q in range(3):
            m.prisma("pintura" if q == 1 else "atlas", contorno(.062, .088, .006, 1), .002, (x + .035 * (q - 1), y + .001 * q, z), ch=0, rot=(0, g + 10 * (1 - q), 0), **({} if q == 1 else {"cor": "#F7F5F0"}))
    # escudo do mestre: três folhas em pé
    for x, z, g in ((.33, -.30, 24), (.11, -.345, 0), (-.11, -.30, -24)):
        m.caixa("pintura", (.225, .17, .006), (x, y + .085, z), ch=.002, seg=1, rot=(0, -g, 0))
        ini = len(m.pecas)
        chapa(m, "detalhe", estrela(.045, .5, 6, 0, .085), .0036)
        chapa(m, "detalhe", estrela(.045, .5, 6, 0, .085), -.0036, -1)
        move(m, ini, (x, y, z), (0, -g, 0))
    # caneca de lápis e copo
    m.torno("atlas", [(.030, 0), (.034, .075), (.029, .073), (.028, .010), (0, .010)], (-.60, y, -.36), lados=10, cor="#1FA9A6", lim=50)
    m.torno("atlas", [(.026, 0), (.032, .085), (0, .080)], (.62, y, .34), lados=10, cor="#E8443A", lim=50)


@movel(1500)
def maquina_brindes(m):
    """Máquina de cápsulas: redoma cheia de bolinhas, manivela e boca de saída."""
    m.prisma("pintura", contorno(.42, .42, .05, 2), .10, (0, 0, 0), ch=.012, seg=1)
    m.caixa("detalhe", (.34, .52, .34), base=(0, .10, 0), ch=.02, seg=1, topo=(.94, .94))
    m.prisma("pintura", contorno(.46, .46, .07, 3), .06, (0, .62, 0), ch=.012, seg=1)
    # redoma de vidro cheia de cápsulas
    m.torno("vidro", [(.185, .68), (.195, .76), (.185, .92), (.10, 1.06), (0, 1.075)], lados=14, lim=70)
    rng = np.random.default_rng(8)
    cores = ("#E8443A", AMARELO, "#2F7FD6", "#E0408F", "#3FAE6A", "#FF9A3C", "#7A55D8")
    for k, (n, y, r) in enumerate(((7, .722, .118), (7, .795, .122), (6, .866, .105), (1, .870, 0), (3, .925, .045))):
        for a in range(n):
            t = 2 * np.pi * (a + .5 * k) / n
            G = giro(rng.uniform(-60, 60), 0, rng.uniform(-60, 60))
            for perfil, c in (([(0, -1), (.8, -.6), (1, 0)], "#F4F1EA"), ([(1, 0), (.8, .6), (0, 1)], cores[(a + 2 * k) % 7])):
                q = m.torno("atlas", perfil, lados=6, cor=c, lim=80, faz_sombra=False)
                q["P"] = (q["L"] * .046) @ G.T + [r * np.cos(t), y, r * np.sin(t)]
    m.torno("pintura", [(.115, 1.045), (.12, 1.065), (.09, 1.10), (0, 1.11)], lados=14, lim=50)
    m.torno("atlas", [(.03, 1.105), (.045, 1.14), (.03, 1.175), (0, 1.182)], lados=10, cor=AMARELO, lim=70)
    # frente: placa, manivela e saída
    placa(m, "metal", ret((-.10, .10), (.36, .56), .02, 2), .150, .176, ch=.005)
    m.cilindro("atlas", .055, .012, (0, .46, .176), "z", lados=14, ch=.003, seg=1, cor="#C6CCD2")
    m.caixa("atlas", (.095, .022, .018), (0, .46, .196), ch=.006, seg=1, rot=(0, 0, 25), cor=AMARELO)
    placa(m, "pintura", ret((-.085, .085), (.15, .31), .03, 2), .150, .182, ch=.005)
    chapa(m, "atlas", ret((-.060, .060), (.17, .275), .02, 2), .1826, cor=ESCURO)
    chapa(m, "atlas", estrela(.045, .55, 8, .115, .345), .1715, cor=AMARELO)


@movel(2600)
def totem_quindim(m):
    """Robô Quindim de tamanho de gente, num tablado."""
    m.prisma("estrutura", contorno(.78, .58, .10, 3), .07, (0, 0, 0), ch=.012, seg=1)
    m.prisma("atlas", contorno(.795, .595, .108, 3), .022, (0, .022, 0), ch=0, cor=LUZ, fora=("y-", "y+"))
    ini = len(m.pecas)
    quindim(m, 2, base=False)
    move(m, ini, (0, .07, 0), (0, 0, 0), 6.1)
    for p in m.pecas[ini:]:  # cor de fábrica do robô: o totem não segue a tinta da loja
        p["comp"], p["cor"] = {"pintura": ("atlas", "#F4B62A"), "detalhe": ("atlas", "#263B73")}.get(p["comp"], (p["comp"], p["cor"]))


@movel(500)
def puff_leitura(m):
    """Pufe de pano com um mangá aberto em cima."""
    S = []
    for y, a, b, dz in ((0, .33, .33, 0), (.05, .42, .41, 0), (.17, .44, .43, 0), (.30, .39, .36, -.03), (.42, .30, .24, -.10), (.52, .20, .13, -.17), (.565, .08, .05, -.19)):
        S.append([(a * np.cos(t) * (1 + .02 * np.cos(4 * t)), y, dz + b * np.sin(t)) for t in np.arange(14) * 2 * np.pi / 14])
    m.loft("pintura", S, lim=70)
    for t in np.arange(4) * np.pi / 2 + .5:  # costura
        m.tubo("detalhe", [(a * 1.012 * np.cos(t), y, dz + b * 1.012 * np.sin(t)) for y, a, b, dz in ((.05, .42, .41, 0), (.17, .44, .43, 0), (.30, .39, .36, -.03), (.42, .30, .24, -.10), (.52, .20, .13, -.17))], .006, 4)
    ini = len(m.pecas)
    for s in (-1, 1):
        m.caixa("atlas", (.115, .010, .165), (s * .056, .014, 0), ch=0, rot=(0, 0, s * 14), cor="#F7F2E4")
        m.caixa("atlas", (.122, .003, .172), (s * .058, .006, 0), ch=0, rot=(0, 0, s * 14), cor="#1FA9A6")
        for k in range(3):
            P = np.array([(s * .056 - .035, .0196, -.055 + k * .045), (s * .056 - .035, .0196, -.022 + k * .045), (s * .056 + .035, .0196, -.022 + k * .045), (s * .056 + .035, .0196, -.055 + k * .045)])
            P = (P - [s * .056, .014, 0]) @ giro(0, 0, s * 14).T + [s * .056, .014, 0]
            m.malha("atlas", P, [(0, 1, 2, 3)], cor=("#B9AE9C", "#8D8578")[k % 2], faz_sombra=False)
    move(m, ini, (.0, .372, .235), (47, 0, 0), 1.35)


@movel(300)
def poster_marola(m):
    m.moldura("estrutura", (.90, 1.20), (.820, 1.120), .050, (0, .60, -.025), ch=.008, seg=1, eixo="z")
    cx(m, "estrutura", (-.41, .41), (.04, 1.16), (-.025, -.018), ch=0)
    z = .003
    chapa(m, "atlas", [(-.412, .038), (.412, .038), (.412, 1.162), (-.412, 1.162)], z, cor="#FFD98A")
    for k in range(10):  # raios de sol
        a, b = np.radians([18 * k, 18 * k + 9])
        P = [(0, .52)]
        for t in (a, b):
            r = min(.412 / max(abs(np.cos(t)), 1e-6), .642 / max(np.sin(t), 1e-6))
            P.append((r * np.cos(t), .52 + r * np.sin(t)))
        chapa(m, "atlas", P, z + .0006, cor="#FFB45C")
    disco(m, "atlas", .30, 0, .66, z + .0012, 20, cor="#FFF3D6")
    for y, a, c in ((.40, .040, "#1FA9A6"), (.30, -.035, "#17807E"), (.20, .030, "#0F5E66")):
        chapa(m, "atlas", [(x, .038 + q) for x, q in onda(.824, 0, y, a, 12)], z + .0018 + (.4 - y) * .004, cor=c)
    # a heroína de frente, em recortes
    e, H = z + .0036, lambda pts, c, k: chapa(m, "atlas", pts, e + k * .0005, cor=c)
    H([(-.10, .66), (.10, .66), (.27, .34), (.10, .38), (-.02, .33), (-.16, .39), (-.29, .36)], "#FF6F59", 0)
    H([(-.060, .40), (.060, .40), (.085, .66), (.050, .70), (-.050, .70), (-.085, .66)], "#1FA9A6", 1)
    for s in (-1, 1):
        H([(s * .055, .42), (s * .010, .42), (s * .015, .20), (s * .070, .20)], "#1FA9A6", 1)
        H([(s * .012, .28), (s * .012, .19), (s * .085, .19), (s * .072, .28)], "#FF6F59", 2)
    H([(-.064, .41), (.064, .41), (.062, .445), (-.062, .445)], "#EDB73A", 2)
    H([(.07, .67), (.15, .55), (.075, .46), (.060, .49), (.105, .55), (.06, .62)], "#1FA9A6", 2)
    H([(-.07, .68), (-.05, .63), (-.15, .66), (-.18, .75), (-.145, .76), (-.13, .70)], "#1FA9A6", 2)
    H(oval(.056, .056, 9, -.168, .770), "#FF6F59", 3)
    H([(-.185, .79), (-.160, .80), (-.235, 1.05), (-.252, 1.06), (-.250, 1.04)], "#CFE9F2", 2)
    H([(-.215, .80), (-.135, .83), (-.140, .805), (-.205, .78)], "#FF6F59", 3)
    H(oval(.25, .235, 16, 0, .82), "#3B2437", 2)
    H(oval(.200, .190, 14, 0, .795), "#A9683F", 3)
    H([(-.110, .84), (-.120, .92), (-.05, .985), (.06, .965), (.115, .88), (.105, .83), (.02, .885)], "#3B2437", 4)
    H([(-.11, .855), (.108, .845), (.108, .862), (-.11, .872)], "#EDB73A", 5)
    for s in (-1, 1):
        H(oval(.030, .046, 8, s * .042, .790), "#2A1E2B", 4)
        H(oval(.010, .014, 5, s * .042 - .005, .803), "#FFFFFF", 5)
    H([(-.022, .750), (0, .742), (.022, .750), (0, .735)], "#8E3A3A", 4)
    H(ret((-.36, .36), (1.02, 1.12), .02, 2), "#B8328C", 6)
    for x, w in ((-.24, .13), (-.09, .11), (.07, .15), (.24, .13)):
        H(ret((x - w / 2, x + w / 2), (1.045, 1.095), .012, 1), "#FFFFFF", 7)


@movel(900, alcance=.1)
def neon_balao(m):
    """Neon em forma de balão de fala com o raio dentro."""
    placa(m, "estrutura", oval(1.20, .50, 20, 0, .34, 3.0), -.040, -.022, ch=.004)
    P = [(x, y, 0) for x, y in oval(1.12, .42, 26, 0, .34, 3.0)]
    cano(m, "atlas", P[:17], .013, 6, cor="#FF7FD0")
    cano(m, "atlas", [P[17], (-.40, .02, 0), P[19]], .013, 6, cor="#FF7FD0")
    cano(m, "atlas", P[19:] + P[:1], .013, 6, cor="#FF7FD0")
    R = [(.06, .50), (-.07, .33), (.01, .33), (-.05, .18), (.10, .37), (.02, .37), (.10, .50)]
    cano(m, "atlas", [(x, y, 0) for x, y in R], .012, 6, fechado=True, cor="#FFF3A8")
    for s in (-1, 1):
        S = [(s * .30 + x, .34 + y, 0) for x, y in estrela(.095, .48, 5)]
        cano(m, "atlas", S, .009, 5, fechado=True, cor="#8FF5E4")
        for x in (.12, .44):
            m.cilindro("metal", .010, .030, (s * x, .34, -.030), "z", lados=6, ch=0)


@movel(300)
def tapete_hex(m):
    m.prisma("pintura", contorno(2.2, 1.6, .14, 3), .014, (0, 0, 0), ch=.004, seg=1, fora=("y-",))
    y = .0146
    for j in range(-2, 3):
        for i in range(-3, 4):
            x, z = (i + (j % 2) * .5) * .32, j * .277
            if abs(x) < 1.0 and abs(z) < .62:
                r = .150
                c = "detalhe" if (i + 2 * j) % 4 == 0 else ("atlas" if (i + 2 * j) % 4 == 2 else "pintura")
                kw = {"cor": NOITE} if c == "atlas" else ({"tom": .80} if c == "pintura" else {})
                deitada(m, c, [(x + r * np.cos(t), z + r * np.sin(t)) for t in np.pi / 6 + np.arange(6) * np.pi / 3], y, **kw)


@movel(900, alcance=.3)
def letreiro_geek(m):
    """Balão de fala comprido com o robô Quindim espiando na ponta."""
    corpo = [(-1.98, .12), (2.36, .12), (2.44, .20), (2.44, .62), (2.36, .70), (-1.98, .70)]
    placa(m, "detalhe", [(-2.02, .06), (2.40, .06), (2.50, .17), (2.50, .65), (2.40, .76), (-2.02, .76)], -.066, .020, ch=.010)
    placa(m, "pintura", corpo, -.060, .038, ch=0)
    placa(m, "detalhe", [(1.62, .08), (1.98, .08), (2.10, .0)], -.050, .020, ch=0)  # rabinho do balão
    for x in (-1.2, .4, 1.8):
        cx(m, "metal", (x - .04, x + .04), (.20, .60), (-.074, -.058), ch=0)
    # emblema: explosão amarela e a cabeça do robô
    placa(m, "atlas", estrela(.40, .74, 12, -2.08, .40), -.070, .040, ch=0, cor=AMARELO)
    placa(m, "estrutura", oval(.56, .56, 18, -2.08, .40), .030, .046, ch=0)
    C = np.array([-2.08, .375, .046])
    m.caixa("atlas", (.38, .25, .050), C + [0, 0, .024], ch=.016, seg=2, cor="#F4B62A")
    m.caixa("atlas", (.30, .15, .012), C + [0, 0, .052], ch=.004, seg=1, cor=ESCURO)
    for s in (-1, 1):
        chapa(m, "atlas", oval(.060, .075, 10, C[0] + s * .07, C[1] + .005), C[2] + .0586, cor="#FFF3A8")
        m.cilindro("atlas", .040, .030, (C[0] + s * .19 - (.03 if s < 0 else 0), C[1], C[2] + .024), "x", lados=8, ch=0, cor="#263B73")
    chapa(m, "atlas", [(C[0] - .03, C[1] - .04), (C[0], C[1] - .052), (C[0] + .03, C[1] - .04), (C[0], C[1] - .066)], C[2] + .0586, cor="#FFF3A8")
    m.caixa("atlas", (.22, .05, .046), C + [0, .145, .024], ch=0, cor="#FFFFFF")
    placa(m, "atlas", [(-2.23, .54), (-1.93, .54), (-1.90, .60), (-1.95, .67), (-2.03, .665), (-2.08, .695), (-2.13, .665), (-2.21, .67), (-2.26, .60)], .045, .095, ch=.012, cor="#FFFFFF")


if __name__ == "__main__":
    for i in sys.argv[1:] or FEITOS:
        FEITOS[i]()
