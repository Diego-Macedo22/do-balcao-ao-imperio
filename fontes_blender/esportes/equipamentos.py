"""Equipamentos da loja de artigos esportivos: academia, bicicletas, raquetes, natação, luta, trilha e rodinhas.
Uso: python fontes_blender/esportes/equipamentos.py [ids...]"""
from acessorios import (produto, rodar, np, giro, contorno, elipse, curva, recorte, ret, oval, bolha, casca, saco, fita, arco, cartela,
                        disco, copia, move, ESCURO, BORRACHA, GRAFITE, ACO, CLARO)
from bolas import redondo
MADEIRA = "#D3A06A"


def cano(m, comp, a, b, r, lados=7, **kw):
    return m.tubo(comp, [a, b], r, lados, **kw)


def espiral(m, r0, r1, voltas, n, pos, larg=.0025, cor=GRAFITE, rot=(0, 0, 0)):
    """Risco em espiral na ponta de um rolo (olha pra +Y antes de girar)."""
    P = []
    for t in np.linspace(0, 1, n + 1):
        a, r = t * voltas * 2 * np.pi, r0 + (r1 - r0) * t
        P += [((r + d) * np.cos(a), 0, (r + d) * np.sin(a)) for d in (-larg / 2, larg / 2)]
    return m.malha("atlas", P, [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) for i in range(n)], pos=pos, rot=rot, cor=cor)


# --- academia ----------------------------------------------------------------------------------
@produto((.24, .10, .20))
def halter(m):
    ini = len(m.pecas)
    hexa = [(.05 * np.cos(a), .05 * np.sin(a)) for a in np.radians(np.arange(6) * 60)]
    for s in (-1, 1):
        S = [[(s * x, .0433 + z * k, y * k) for y, z in hexa] for x, k in ((.045, .80), (.053, .98), (.110, .98), (.120, .80))]
        casca(m, "pintura", S, lim=30)
        S = [[(s * x, .0433 + z * .56, y * .56) for y, z in hexa] for x in (.1205, .1212)]
        casca(m, "detalhe", S, (False, True), lim=30)
    m.tubo("atlas", [(-.046, .0433, 0), (-.022, .0433, 0), (.022, .0433, 0), (.046, .0433, 0)], [.0125, .0155, .0155, .0125], 8, cor=ACO)
    move(m, ini, (0, 0, .051))
    copia(m, ini, (0, 0, -.102))


@produto((.17, .23, .13))
def kettlebell(m):
    m.torno("pintura", [(0, 0), (.050, 0), (.075, .032), (.084, .068), (.078, .102), (.056, .130), (.028, .143), (0, .145)], lados=15, lim=50)
    p = curva([(-.040, .120, 0), (-.058, .175, 0), (-.040, .222, 0), (.040, .222, 0), (.058, .175, 0), (.040, .120, 0)], .03, 2)
    m.tubo("pintura", p, .0135, 7)
    for s in (-1, 1):
        cano(m, "detalhe", (s * .0455, .137, 0), (s * .0515, .155, 0), .0162, 8)
    disco(m, "detalhe", .034, (0, .068, .0855), 12)
    disco(m, "atlas", .012, (0, .068, .0862), 6, cor=GRAFITE)


@produto((.30, .30, .05))
def anilha(m):
    c, R = (0, .149, 0), (90, 0, 0)
    m.torno("pintura", [(.024, .006), (.138, .006), (.149, .013), (.149, .038), (.140, .046), (.112, .046)], c, 20, rot=R, lim=35)
    m.torno("detalhe", [(.112, .046), (.104, .040)], c, 20, rot=R, lim=35)
    m.torno("pintura", [(.104, .040), (.046, .040), (.040, .046), (.024, .046)], c, 20, rot=R, lim=35)
    m.torno("atlas", [(.0245, .0045), (.0245, .0475), (.015, .0475), (.015, .0045)], c, 10, rot=R, cor=ACO, lim=35)
    for k in range(3):  # pegas
        a, d = np.radians(90 + 120 * k), .36
        P = [(np.cos(a + t) * q, .149 + np.sin(a + t) * q) for t, q in ((-d, .060), (d, .060), (d * 1.05, .078), (d * .8, .092), (-d * .8, .092), (-d * 1.05, .078))]
        for z, F in ((.0408, tuple(range(6))[::-1]), (.0054, tuple(range(6)))):
            m.malha("atlas", [(x, y, z) for x, y in P], [F], cor=BORRACHA)


@produto((.10, 1.15, .10))
def barra(m):
    m.torno("pintura", [(0, 0), (.046, 0), (.050, .005), (.050, .022), (.042, .036), (.024, .042), (.022, .080), (.016, .082)], lados=12, lim=40)
    aco = lambda q, cor=ACO: m.torno("atlas", q, lados=8, cor=cor, lim=50)
    aco([(.017, .06), (.017, .27)])
    aco([(.0118, .29), (.0118, .40)]); aco([(.0118, .53), (.0118, .66)]); aco([(.0118, .79), (.0118, .90)])
    for y in (.40, .66):
        aco([(.0128, y), (.0128, y + .13)], GRAFITE)
    for y in (.27, .895):
        m.torno("detalhe", [(.010, y), (.026, y + .002), (.026, y + .022), (.010, y + .024)], lados=10, lim=40)
    aco([(.017, .915), (.017, 1.145), (.013, 1.15), (0, 1.15)])


@produto((.24, .11, .14))
def caneleira_peso(m):
    ini, n = len(m.pecas), 12  # gomos de areia em volta, cinta no meio
    def volta(y, d, gomo=False):
        return [((.058 - d - (.005 if gomo and i % 2 else 0)) * np.cos(a), y, (.068 - d - (.005 if gomo and i % 2 else 0)) * np.sin(a)) for i, a in enumerate(np.arange(n) * 2 * np.pi / n)]
    casca(m, "pintura", [volta(0, .006), volta(.016, -.001, True), volta(.044, .001, True)], (False, False), lim=60)
    casca(m, "pintura", [volta(.064, .001, True), volta(.092, -.001, True), volta(.107, .007), volta(.107, .019), volta(.040, .021)], (False, False), lim=60)
    casca(m, "detalhe", [volta(.040, .0005), volta(.068, .0005)], (False, False), lim=60)
    m.malha("atlas", volta(.050, .0195), [tuple(range(n))[::-1]], cor=BORRACHA)
    recorte(m, "atlas", ret(.026, .036, 0, 0, .054), .006, .0650, 0, fundo=False, cor=ACO)
    recorte(m, "atlas", ret(.012, .034, 0, -.022, .054), .003, .0635, 0, fundo=False, cor=ESCURO)
    move(m, ini, (.061, 0, 0))
    copia(m, ini, (-.122, 0, 0))


@produto((.16, .28, None), gancho=True)
def elasticos(m):
    cartela(m, .15, .06, z=-.004)
    recorte(m, "atlas", ret(.10, .010, 0, 0, -.036), .001, -.002, 0, fundo=False, cor=GRAFITE)
    for comp, cor, x, w, h, l, z in (("pintura", None, -.047, .058, .235, .024, .006), ("atlas", GRAFITE, .004, .044, .20, .018, .010), ("detalhe", None, .050, .050, .222, .012, .006)):
        # cada faixa é uma volta comprida, larga em z
        c = [(x + a, -.040 - h / 2 + b) for a, b in arco(0, h / 2 - w / 2, w / 2, w / 2, 0, 180, 6) + arco(0, -h / 2 + w / 2, w / 2, w / 2, 180, 360, 6)]
        fita(m, comp, [(a, b, z + l / 2 - .006) for a, b in c], l, .0045, (0, 0, 1), True, cor=cor)


def rolo(m, comp, R, h, furo, n=14, **kw):
    """Rolo em pé com as quinas macias e a ponta em espiral."""
    m.torno(comp, [(0, 0), (R - .004, 0), (R, .004), (R, h - .004), (R - .004, h), (0, h)], lados=n, lim=40, **kw)
    espiral(m, furo, R - .006, 2.5, 20, (0, h + .0012, 0), .0045)


@produto((.15, .52, .15))
def colchonete(m):
    rolo(m, "pintura", .070, .52, .008)
    fita(m, "atlas", [(.0675, .003, -.018), (.0675, .517, -.018)], .003, .007, (0, 0, 1), cor=GRAFITE)  # beira do rolo
    for y in (.12, .40):
        m.torno("detalhe", [(.070, y - .014), (.0735, y - .013), (.0735, y + .013), (.070, y + .014)], lados=14, lim=40)
    fita(m, "detalhe", [(0, .125, .073), (.0, .16, .084), (0, .26, .090), (0, .36, .084), (0, .395, .073)], .022, .004)
    for y in (.12, .40):
        m.caixa("atlas", (.030, .026, .008), (0, y, .0745), ch=0, cor=ESCURO)


@produto((.16, .24, None), gancho=True)
def corda_pular(m):
    cartela(m, .07, .05, z=-.002)
    for k, (rx, ry, z) in enumerate(((.058, .072, .010), (.050, .064, .016), (.062, .078, .021))):
        p = [(x, y, z + .003 * np.sin(3 * np.radians(i * 36) + k)) for i, (x, y) in enumerate(arco(0, -.104, rx, ry, 0, 324, 10))]
        m.tubo("pintura", p, .0044, 3, True, lim=130)
    for s in (-1, 1):
        a, b = np.array([s * .040, -.140, .024]), np.array([s * .072, -.236, .020])
        q = lambda t: a + (b - a) * t
        m.tubo("detalhe", [q(0), q(.06), q(.8), q(1)], [.008, .0115, .010, .012], 6)
        m.tubo("atlas", [q(.25), q(.32), q(.6), q(.67)], [.0125, .0142, .0138, .0125], 5, cor=ESCURO)
        m.tubo("pintura", [(s * .052, -.095, .022), q(-.05)], .0042, 4, lim=95)
    fita(m, "atlas", [(-.012, -.036, .013), (.012, -.036, .013)], .022, .028, (0, 1, 0), cor=ESCURO)


@produto((.14, .30, .14))
def rolo_liberacao(m):
    n, R = 12, .062
    m.torno("detalhe", [(.040, .001), (R, .001), (R, .299), (.040, .299)], lados=n, lim=30)
    m.torno("detalhe", [(.040, .299), (.036, .296), (.036, .05), (0, .05)], lados=n, lim=30)
    for i in range(n // 2):  # gomos altos, desencontrados
        for a, b, d in ((.0, .092, 0), (.100, .200, .5), (.208, .30, 0)):
            t = np.radians((i + d) * 60 + np.array([4, 30, 56]))
            f = lambda r, y0, y1: [(r * np.cos(k), y, r * np.sin(k)) for y in (y0, y1) for k in t]
            P = f(.060, a, b) + f(.070, a + .005, b - .005)
            m.malha("pintura", P, [(6, 9, 10, 7), (7, 10, 11, 8), (0, 6, 7, 1), (1, 7, 8, 2), (3, 4, 10, 9), (4, 5, 11, 10), (0, 3, 9, 6), (2, 8, 11, 5)], lim=50)


@produto((.42, .42, .42), 500, alcance=.14, sombra=.35)
def bola_pilates(m):
    R = .21
    ponto = lambda t, k=1.0: (0 if abs(t) == 90 else R * k * np.cos(np.radians(t)), R + R * k * np.sin(np.radians(t)))
    for lat in ((-90, -76, -58, -39), (-33, -18, -3), (3, 18, 33), (39, 58, 76, 90)):
        m.torno("pintura", [ponto(t) for t in lat], lados=16, lim=60)
    for a in (-39, -3, 33):  # sulco de verdade: o meio afunda
        m.torno("detalhe", [ponto(a), ponto(a + 3, .965), ponto(a + 6)], lados=16, lim=60)
    disco(m, "atlas", .012, (0, R + R * np.sin(np.radians(18)), R * np.cos(np.radians(18)) + .001), 8, cor=GRAFITE)
    redondo(m, forca=.55)


# --- bicicletas --------------------------------------------------------------------------------
def roda(m, y, z, R, p, n=20, raios=10, aro="atlas", x=0.0):
    t = np.radians(np.linspace(180, 540, 7))
    m.torno("atlas", [(R - p + p * np.cos(a), p * np.sin(a)) for a in t], (x, y, z), n, "x", cor=BORRACHA, lim=65)
    r1, r2 = R - 1.75 * p, R - 1.75 * p - .013
    m.torno(aro, [(r1, .008), (r2, .006), (r2, -.006), (r1, -.008)], (x, y, z), n, "x", cor=ACO if aro == "atlas" else None, lim=40)
    m.cilindro("atlas", .013, .05, (x - .025, y, z), "x", 8, 0, cor=GRAFITE)
    for k in range(raios):
        a, b = 2 * np.pi * k / raios, 2 * np.pi * (k + (.45 if k % 2 else -.45)) / raios
        s = .016 if k % 2 else -.016
        cano(m, "atlas", (x + s, y + .012 * np.cos(b), z + .012 * np.sin(b)), (x, y + (r2 + .002) * np.cos(a), z + (r2 + .002) * np.sin(a)), .0018, 3, cor=ACO, lim=130)


def selim(m, y, z, L=.17, W=.105, comp="atlas"):
    S = []
    for t, w, h in ((-.5, .55, .6), (-.36, 1.0, 1.0), (0, .62, .9), (.38, .30, .75), (.5, .18, .4)):
        S.append([(W / 2 * w * a, y + .036 * h * b + (.006 if t < -.3 else 0), z + L * t) for a, b in ((1, 0), (.85, .7), (.35, 1), (-.35, 1), (-.85, .7), (-1, 0), (-.5, -.3), (.5, -.3))])
    casca(m, comp, S, lim=60, cor=ESCURO if comp == "atlas" else None)


def pedivela(m, y, z, r, braco, traseira, capa=False):
    """Coroa, pedais e corrente do lado direito (x negativo)."""
    ty, tz, tr = traseira
    x = -.036
    if not capa:
        m.torno("atlas", [(r - .012, .004), (r, .003), (r, -.003), (r - .012, -.004), (r - .012, .004)], (x, y, z), 12, "x", cor=GRAFITE, lim=40)
        for s in (-1, 1):
            fita(m, "atlas", [(x, y + s * r * .95, z), (x, ty + s * tr, tz)], .005, .005, cor=ESCURO)
        m.cilindro("atlas", tr, .012, (x - .006, ty, tz), "x", 10, 0, cor=GRAFITE)
    else:
        a = [(z + r * 1.25 * np.sin(t), y + r * 1.25 * np.cos(t)) for t in np.radians(np.linspace(0, 180, 7))] + [(tz, ty - tr * 1.5), (tz - .02, ty), (tz, ty + tr * 1.5)]
        S = [[(xx, b, c) for c, b in a] for xx in (x - .010, x + .006)]
        casca(m, "detalhe", S, lim=30)
    m.cilindro("atlas", .013, .10, (-.05, y, z), "x", 7, 0, cor=GRAFITE)
    for s in (-1, 1):
        d = np.array([0, -.35 * s, .94 * s]) * braco
        a = np.array([-s * .050, y, z])
        fita(m, "atlas", [a, a + d + [-s * .006, 0, 0]], [.018, .013], .008, (0, .94, .35), cor=ACO)
        m.caixa("atlas", (.052, .014, .042), a + d + [-s * .034, 0, 0], ch=0, cor=BORRACHA)


def guidao(m, pts, r=.0095, punho=.085, comp="atlas"):
    """Meio guidão (x positivo) do centro pra ponta, espelhado, com punho e manete."""
    P = [np.array(p, float) for p in pts]
    todo = curva([p * [-1, 1, 1] for p in P[:0:-1]] + P, .03, 1)
    m.tubo("atlas", todo, r, 6, cor=GRAFITE if comp == "atlas" else None)
    d = (P[-2] - P[-1]) / np.linalg.norm(P[-2] - P[-1])
    ini = len(m.pecas)
    m.tubo(comp, [P[-1] - d * .003, P[-1] + d * punho], r * 1.5, 7, cor=BORRACHA if comp == "atlas" else None)
    m.tubo("atlas", [P[-1] + d * (punho + .015), P[-1] + d * (punho - .005) + [0, -.012, .035], P[-1] + d * punho * .4 + [0, -.014, .038]], .0045, 5, cor=ACO)
    copia(m, ini, espelho=True)


@produto((None, None, None), 2200, alcance=.09, sombra=.42)
def bicicleta_mtb(m):
    R, zr, zf = .29, -.35, .35
    for z in (zr, zf):
        roda(m, R, z, R, .029)
        disco(m, "atlas", .050, (.027, R, z), 12, "x", cor=ACO)  # freio a disco
        disco(m, "atlas", .050, (.026, R, z), 12, "x", tras=True, cor=ACO)
    mov, topo, h1, h0 = (0, .265, -.05), (0, .56, -.165), (0, .655, .178), (0, .545, .218)
    cano(m, "pintura", mov, (0, .575, .205), .0215, 8)
    cano(m, "pintura", (0, .535, -.156), (0, .632, .186), .0165, 8)
    cano(m, "pintura", mov, topo, .016, 8)
    cano(m, "pintura", h0, h1, .0205, 8)
    m.cilindro("pintura", .024, .064, (-.032, mov[1], mov[2]), "x", 8, 0)
    for s in (-1, 1):
        m.tubo("pintura", [(s * .018, .268, -.07), (s * .036, .275, -.20), (s * .036, R, zr)], .0095, 6)
        m.tubo("pintura", [(s * .010, .515, -.150), (s * .034, .43, -.22), (s * .036, R, zr)], .0085, 6)
        cano(m, "atlas", (s * .040, .52, .226), (s * .040, .40, .270), .0105, 7, cor=ACO)
        cano(m, "detalhe", (s * .040, .425, .262), (s * .040, R - .012, zf - .004), .0155, 8)
        disco(m, "detalhe", .014, (s * .0465, R, zr), 8, "x", tras=s < 0)
    m.caixa("detalhe", (.105, .030, .040), (0, .525, .226), ch=.007, seg=1, rot=(-20, 0, 0))
    for t in (.30, .52):  # faixas no quadro
        a, b = np.array(mov), np.array((0, .575, .205))
        cano(m, "detalhe", a + (b - a) * t, a + (b - a) * (t + .10), .0225, 8)
    cano(m, "atlas", topo, (0, .70, -.215), .0115, 7, cor=GRAFITE)
    cano(m, "detalhe", (0, .545, -.160), (0, .565, -.167), .0205, 8)
    selim(m, .705, -.215, .20)
    cano(m, "atlas", h1, (0, .69, .166), .015, 7, cor=GRAFITE)
    cano(m, "atlas", (0, .69, .160), (0, .725, .235), .014, 7, cor=GRAFITE)
    guidao(m, [(0, .725, .235), (.075, .728, .235), (.12, .765, .222), (.21, .775, .20)])
    pedivela(m, mov[1], mov[2], .052, .105, (R, zr, .030))
    m.caixa("atlas", (.012, .055, .022), (-.044, R - .055, zr + .015), ch=.003, seg=1, rot=(15, 0, 0), cor=ESCURO)


@produto((None, None, None), 2200, alcance=.09, sombra=.42)
def bicicleta_urbana(m):
    R, zr, zf = .28, -.34, .34
    for z in (zr, zf):
        roda(m, R, z, R - .012, .019, raios=8)
    mov, h1, h0 = (0, .255, -.055), (0, .66, .195), (0, .52, .238)
    m.tubo("pintura", curva([(0, .625, .205), (0, .44, .115), (0, .335, -.02), (0, .30, -.075)], .12, 2), .0165, 6)  # quadro rebaixado
    m.tubo("pintura", curva([(0, .55, .230), (0, .36, .115), mov], .12, 2), .0175, 6)
    cano(m, "pintura", mov, (0, .56, -.165), .016, 8)
    cano(m, "pintura", h0, h1, .020, 8)
    for s in (-1, 1):
        cano(m, "pintura", (s * .016, .255, -.075), (s * .036, R, zr), .0085, 6)
        cano(m, "pintura", (s * .010, .53, -.156), (s * .036, R, zr), .008, 6)
        m.tubo("pintura", [(s * .012, .505, .244), (s * .034, .47, .258), (s * .034, R, zf)], [.013, .012, .008], 7)
    for z, a0, a1 in ((zr, 20, 190), (zf, 35, 175)):  # para-lamas
        t = np.radians(np.linspace(a0, a1, 8))
        c = [(0, R + (R + .012) * np.sin(a), z + (R + .012) * np.cos(a)) for a in t]
        fita(m, "detalhe", c, .046, .005, lim=60)
    # bagageiro
    for s in (-1, 1):
        m.tubo("atlas", curva([(s * .04, .585, -.20), (s * .04, .59, -.46), (s * .036, R, zr)][:2], .02, 1), .006, 4, cor=GRAFITE)
        cano(m, "atlas", (s * .04, .59, -.40), (s * .038, R, zr), .005, 4, cor=GRAFITE)
    for z in (-.23, -.34, -.45):
        cano(m, "atlas", (-.042, .59, z), (.042, .59, z), .005, 4, cor=GRAFITE)
    cano(m, "atlas", (0, .55, -.16), (0, .66, -.195), .011, 7, cor=ACO)
    selim(m, .665, -.20, .19, .135, "detalhe")
    cano(m, "atlas", h1, (0, .79, .155), .012, 7, cor=ACO)
    guidao(m, [(0, .785, .165), (.06, .80, .185), (.15, .84, .14), (.205, .825, .03)], punho=.09, comp="atlas")
    # cestinha de vime
    y0, y1, zc = .575, .735, .315
    q = lambda k, y: [(x * k, y, zc + z * k) for x, z in contorno(.24, .165, .035, 1)]
    casca(m, "atlas", [q(.80, y0), q(.86, y0 + .04), q(.93, y0 + .10), q(1.0, y1)], (True, False), cor=MADEIRA, lim=60)
    casca(m, "atlas", [q(.76, y0 + .008), q(.965, y1)][::1], (True, False), cor="#A87A48", lim=60)
    dentro = m.pecas[-1]; dentro["F"] = dentro["F"][:, ::-1]
    for y, k in ((y0 + .040, .86), (y0 + .100, .93), (y1, 1.0)):
        casca(m, "detalhe" if y == y1 else "atlas", [q(k + .008, y - .010), q(k + .035, y), q(k + .008, y + .008)] + [q(k - .05, y + .006)] * (y == y1), (False, False), cor=None if y == y1 else "#B98852", lim=60)
    for s in (-1, 1):
        cano(m, "atlas", (s * .05, .59, .26), (s * .012, .53, .24), .005, 4, cor=GRAFITE)
    pedivela(m, mov[1], mov[2], .048, .10, (R, zr, .024), capa=True)
    bolha(m, "atlas", (.018, .014, .018), (.075, .82, .185), 6, 2, de=0, cor=ACO)
    bolha(m, "atlas", (.016, .020, .012), (0, .59, -.475), 5, 2, cor="#C8413B")


@produto((None, None, None), 2200, alcance=.07, sombra=.42)
def bicicleta_infantil(m):
    R, zr, zf = .17, -.26, .26
    for z in (zr, zf):
        roda(m, R, z, R, .025, 18, 8, "detalhe")
    mov, h1, h0 = (0, .165, -.03), (0, .425, .145), (0, .335, .175)
    m.tubo("pintura", curva([(0, .395, .150), (0, .285, .02), (0, .30, -.125)], .14, 3), .0195, 8)
    m.tubo("pintura", curva([(0, .345, .168), (0, .20, .09), mov], .08, 3), .018, 8)
    cano(m, "pintura", mov, (0, .355, -.135), .016, 8)
    cano(m, "pintura", h0, h1, .021, 8)
    for s in (-1, 1):
        cano(m, "pintura", (s * .016, .165, -.05), (s * .036, R, zr), .010, 6)
        cano(m, "pintura", (s * .010, .315, -.122), (s * .036, R, zr), .009, 6)
        m.tubo("detalhe", [(s * .014, .33, .178), (s * .038, .305, .188), (s * .038, R, zf)], [.015, .014, .011], 7)
        # rodinhas
        m.tubo("atlas", curva([(s * .045, R, zr), (s * .088, .15, zr - .005), (s * .092, .05, zr - .01)], .03, 2), .0065, 6, cor=ACO)
        m.torno("atlas", [(0, -.011), (.044, -.012), (.050, -.006), (.050, .006), (.044, .012), (0, .011)], (s * .112, .05, zr - .01), 12, "x", cor=BORRACHA, lim=50)
        disco(m, "detalhe", .030, (s * .1242, .05, zr - .01), 10, "x", tras=s < 0)
    cano(m, "atlas", (0, .35, -.133), (0, .40, -.15), .011, 7, cor=GRAFITE)
    selim(m, .405, -.155, .17, .115, "detalhe")
    cano(m, "atlas", h1, (0, .485, .125), .013, 7, cor=GRAFITE)
    guidao(m, [(0, .485, .130), (.045, .49, .13), (.085, .545, .11), (.165, .55, .075)], punho=.07, comp="detalhe")
    recorte(m, "detalhe", ret(.085, .065, .016, 0, 0, 2), .010, 0, .003, pos=(0, .44, .160), rot=(-18, 0, 0))  # plaquinha
    recorte(m, "pintura", [(.024 * np.cos(a) * k, .024 * np.sin(a) * k) for a, k in zip(np.radians(np.arange(10) * 36 + 90), [1, .45] * 5)], .002, .0095, 0, fundo=False, pos=(0, .44, .160), rot=(-18, 0, 0))
    pedivela(m, mov[1], mov[2], .042, .075, (R, zr, .022), capa=True)


def cupula(ax, ay, az):
    """Ponto de um capacete: pólo no eixo X, t da frente (0) pra trás (180), k = folga."""
    return lambda lado, t, k=1.0: np.array([ax * k * np.sin(np.radians(lado)), ay * k * np.cos(np.radians(lado)) * np.sin(np.radians(t)), az * k * np.cos(np.radians(lado)) * np.cos(np.radians(t))])


def tiras_queixo(m, ax, az, y):
    for s in (-1, 1):
        for z in (.45, -.35):
            fita(m, "atlas", [(s * ax * .86, y + .012, az * z), (s * ax * .62, y - .034, az * .06), (s * ax * .18, y - .040, az * .10)], .012, .003, (0, 0, 1), cor=ESCURO)
    m.caixa("atlas", (.03, .008, .018), (0, y - .040, az * .10), ch=0, cor=GRAFITE)


@produto((.19, .14, .26))
def capacete_bike(m):
    ax, ay, az, y0 = .092, .118, .128, .012
    c = cupula(ax, ay, az)
    bolha(m, "atlas", (ax * .95, ay * .92, az * .95), (0, y0, 0), 12, 3, de=0, cor=BORRACHA)
    pf = [(-4, .97), (0, 1.03), (13, 1.04), (24, .985)]
    e = lambda a, k: [(ax * k * np.cos(np.radians(a)) * np.cos(t), y0 + ay * np.sin(np.radians(a)) + .010 * np.sin(t) ** 2 * (a < 10) * (np.sin(t) > 0) + .004 * np.cos(2 * t), az * k * np.cos(np.radians(a)) * np.sin(t)) for t in np.arange(16) * np.pi / 8]
    casca(m, "pintura", [e(a, k) for a, k in pf], (False, False), lim=60)
    for lado, w in ((0, 8.5), (27, 7), (-27, 7), (54, 6.5), (-54, 6.5)):  # nervuras, com os vãos escuros no meio
        ts = np.linspace(16, 164, 7)
        P = []
        for t in ts:
            f = 1 - .35 * ((t - 90) / 74) ** 2
            for d, k in ((-w * 1.15, .94), (-w, 1.05), (w, 1.05), (w * 1.15, .94)):
                P.append(c(lado + d * f, t, k) + [0, y0, 0])
        F = [(4 * i + j, 4 * i + j + 1, 4 * i + j + 5, 4 * i + j + 4) for i in range(6) for j in range(3)]
        m.malha("detalhe" if lado == 0 else "pintura", P, F, lim=60)


@produto((.20, .15, .24), sombra=.3)
def capacete_skate(m):
    ax, ay, az, y0 = .098, .128, .118, .022
    n = 16
    pf = [(-9, 1.02), (12, 1.02), (32, 1.02), (50, 1.02), (66, 1.02), (80, 1.02), (90, 1)]

    def e(a, k):
        r = max(0, 1 - max(0, np.sin(np.radians(a))) ** 2.5) ** (1 / 2.3)
        return [(ax * k * r * np.cos(t), y0 + ay * np.sin(np.radians(a)) + (-.012 * np.cos(2 * t) + .010 * max(0, np.sin(t)) if a < 0 else 0), az * k * r * np.sin(t)) for t in np.arange(n) * 2 * np.pi / n]
    casca(m, "detalhe", [e(-9, 1.0), e(-9, 1.035), e(-2, 1.045), e(4, 1.03)], (False, False), lim=60)
    casca(m, "pintura", [e(a, k) for a, k in pf[:-1]], (True, True), lim=60)
    for t, a in ((90, 42), (55, 50), (125, 50), (270, 42), (235, 50), (305, 50)):  # furos redondos
        T, A = np.radians([t, a])
        q = (1 - np.sin(A) ** 2.5) ** (1 / 2.3) * 1.035
        p = np.array([ax * q * np.cos(T), y0 + ay * np.sin(A) * 1.02, az * q * np.sin(T)])
        N = np.array([np.cos(A) * np.cos(T) / ax, np.sin(A) / ay, np.cos(A) * np.sin(T) / az]); N /= np.linalg.norm(N)
        X = np.cross([0, 1, 0], N); X /= np.linalg.norm(X); Y = np.cross(N, X)
        m.malha("atlas", [p + (X * np.cos(q) + Y * np.sin(q)) * .0125 for q in np.arange(8) * np.pi / 4], [tuple(range(8))], cor=BORRACHA, faz_sombra=False)
    for s in (-1, 1):
        fita(m, "atlas", [(s * .094, .030, .012), (s * .078, .003, .020), (s * .03, .0025, .024)], .014, .004, (0, 0, 1), cor=ESCURO)
    redondo(m, (ax, ay, az), .75)


# --- raquetes e peteca -------------------------------------------------------------------------
def cabo(m, y0, y1, r=.0145, fundo=True):
    """Cabo com fita de empunhadura e o pezinho escondido que segura a raquete em pé."""
    m.torno("atlas", [(0, 0), (.026, 0), (.026, .003), (.004, .006)] if fundo else [(0, 0), (.004, 0)], (0, y0 - .006, 0), 8, cor=BORRACHA, lim=40)
    m.torno("detalhe", [(0, 0), (r * 1.22, .001), (r * 1.22, .012), (r, .018)], (0, y0, 0), 8, lim=50)
    m.torno("atlas", [(r, y0 + .018), (r, y1 - .010), (r * .8, y1)], (0, 0, 0), 8, cor=ESCURO, lim=50)


@produto((.24, .62, .04))
def raquete_tenis(m):
    cy, a, b = .476, .112, .137
    aro = lambda g0, g1, n: [(x, y, 0) for x, y in arco(0, cy, a, b, g0, g1, n)]
    m.tubo("detalhe", aro(40, 140, 8), .0100, 5)
    m.tubo("pintura", aro(140, 400, 14), .0090, 5)
    for s in (-1, 1):
        m.tubo("pintura", [(s * .070, .367, 0), (s * .035, .285, 0), (s * .008, .215, 0)], .0092, 6)
    for i in range(-3, 4):  # cordas
        x = i * .0285
        h = b * (1 - (x / a) ** 2) ** .5
        q = [(x - .0011, cy - h, 0), (x + .0011, cy - h, 0), (x + .0011, cy + h, 0), (x - .0011, cy + h, 0)]
        m.malha("atlas", q + q, [(0, 1, 2, 3), (7, 6, 5, 4)], cor=CLARO)
    for i in range(-3, 4):
        y = i * .034
        w = a * (1 - (y / b) ** 2) ** .5
        q = [(-w, cy + y - .0011, .001), (w, cy + y - .0011, .001), (w, cy + y + .0011, .001), (-w, cy + y + .0011, .001)]
        m.malha("atlas", q + q, [(0, 1, 2, 3), (7, 6, 5, 4)], cor=CLARO)
    cabo(m, .006, .222)


@produto((.22, .46, .04))
def raquete_beach(m):
    c = arco(0, .335, .110, .125, -52, 232, 14) + [(-.022, .165), (.022, .165)]
    ini = len(m.pecas)
    recorte(m, "pintura", c, .013, 0, .005, fundo=False)
    q = dict(m.pecas[ini]); q["P"] = q["P"] * [1, 1, -1]; q["F"] = q["F"][:, ::-1]; m.pecas.append(q)
    S = [[(x * k, .335 + (y - .335) * k, z) for x, y in arco(0, .335, .110, .125, -52, 232, 14)] for z, k in ((-.0075, 1.012), (.0075, 1.012))]
    n = 14
    m.malha("detalhe", S[0] + S[1], [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)], lim=60)
    for y, xs in ((.375, (-.052, -.026, 0, .026, .052)), (.348, (-.039, -.013, .013, .039)), (.402, (-.039, -.013, .013, .039)), (.321, (-.026, 0, .026)), (.429, (-.026, 0, .026))):
        for x in xs:
            for t in (False, True):
                disco(m, "atlas", .0062, (x, y, -.0135 if t else .0135), 5, tras=t, cor=BORRACHA)
    for s in (1, -1):
        p = [(-.030, .235, s * .0134), (.030, .235, s * .0134), (.050, .285, s * .0134), (0, .262, s * .0134), (-.050, .285, s * .0134)]
        m.malha("detalhe", p, [tuple(range(5))[::s]])
    cabo(m, .006, .178, .0150)


@produto((.24, .24, .06))
def raquetes_mesa(m):
    def raquete(cor, z, g):
        ini = len(m.pecas)
        c = arco(0, .150, .064, .068, -62, 242, 13)
        recorte(m, "atlas", c, .006, -.003, 0, cor=MADEIRA)
        recorte(m, cor, c[1:-1], .0035, .003, .001, fundo=False)
        m.malha("atlas", [(x, y, -.0033) for x, y in c[1:-1]], [tuple(range(11))[::-1]], cor=BORRACHA)
        recorte(m, "atlas", [(-.0125, .0), (.0125, 0), (.011, .06), (.016, .094), (-.016, .094), (-.011, .06)], .020, -.010, .005, cor="#B9814C")
        move(m, ini, (0, 0, z), (0, 0, g))
        move(m, ini, (np.sin(np.radians(g)) * .085, .012, 0))
    raquete("pintura", .008, 30)
    raquete("detalhe", -.014, -30)
    bolha(m, "atlas", (.020, .020, .020), (.0, .020, .034), 10, 5, cor="#F6F1E6")
    m.caixa("atlas", (.13, .014, .050), base=(0, 0, 0), ch=.004, seg=1, cor=GRAFITE)


@produto((.12, .19, .12))
def peteca(m):
    m.torno("atlas", [(0, 0), (.024, .001), (.036, .009), (.038, .020)], lados=12, cor="#C98E5B", lim=60)
    for k, r in enumerate((.038, .036, .033)):  # rodelas de couro empilhadas
        m.torno("atlas", [(r, .020 + .007 * k), (r, .026 + .007 * k), (.010 if k == 2 else r - .004, .027 + .007 * k)], lados=12, cor=("#A86F42", "#D9A878", "#A86F42")[k], lim=40)
    m.torno("atlas", [(.014, .040), (.011, .058), (0, .060)], lados=8, cor="#7A4B2E", lim=60)
    for g in range(4):
        def f(u, v, g=g):
            w = .0255 * np.interp(v, [0, .2, .5, .8, .93, 1], [.25, .62, .92, 1, .8, .42])
            t = 2 * u - 1
            return np.array([w * t, .046 + .144 * v - .006 * t * t * v, .009 + .046 * v ** 1.2 - .008 * t * t]) @ giro(0, 90 * g + 45, 0).T
        for comp, a, b, n in (("pintura", 0, .66, 3), ("detalhe", .66, 1, 2)):
            for lado in (1, -1):
                m.grade(comp, lambda u, v: f(u if lado > 0 else 1 - u, a + (b - a) * v), 2, n, lim=60)


# --- natação -----------------------------------------------------------------------------------
@produto((.28, .42, .04))
def prancha_natacao(m):
    c = [(-.128, .004), (.128, .004), (.140, .018), (.140, .24)] + arco(0, .24, .140, .18, 14, 166, 11) + [(-.140, .24), (-.140, .018)]
    ini = len(m.pecas)
    recorte(m, "pintura", c, .016, 0, .007, fundo=False)
    q = dict(m.pecas[ini]); q["P"] = q["P"] * [1, 1, -1]; q["F"] = q["F"][:, ::-1]; m.pecas.append(q)
    for z, s in ((.0163, 1), (-.0163, -1)):  # faixas em V e a pega vazada, dos dois lados
        for y, h in ((.075, .045), (.142, .018)):
            m.malha("detalhe", [(-.133, y + .05, z), (0, y, z), (.133, y + .05, z), (.133, y + .05 + h, z), (0, y + h, z), (-.133, y + .05 + h, z)], [(0, 1, 4, 5)[::s], (1, 2, 3, 4)[::s]])
        m.malha("detalhe", [(a, b, z) for a, b in oval(.124, .050, 14, 0, .340, 2.8)], [tuple(range(14))[::s]])
        m.malha("atlas", [(a, b, z + s * .0004) for a, b in oval(.106, .032, 14, 0, .340, 2.8)], [tuple(range(14))[::s]], cor=ESCURO)
    m.caixa("atlas", (.16, .008, .040), base=(0, 0, 0), ch=.003, seg=1, cor=GRAFITE)


@produto((.25, .37, .058), 720, gancho=True)
def nadadeira(m):
    """Par pendurado pelo calcanhar: sapata de borracha com o pé vazado em cima e pá curta com trilhos e canais."""
    cartela(m, .10, .05, z=-.012)
    ini = len(m.pecas)
    # pá: alarga pra baixo e termina em onda, com a barriga levemente curvada
    pa = [(.034, -.150), (.040, -.180), (.049, -.225), (.056, -.275), (.060, -.325)]
    fim = [(.060, -.352), (.040, -.366), (.018, -.360), (0, -.350), (-.018, -.360), (-.040, -.366), (-.060, -.352)]
    recorte(m, "pintura", pa + fim + [(-x, y) for x, y in pa[::-1]], .010, -.006, .003)
    for s in (-1, 1):  # trilhos grossos dos lados
        fita(m, "detalhe", [(s * .036, -.140, .006), (s * .047, -.215, .005), (s * .061, -.350, .001)], [.013, .012, .008], .022)
        fita(m, "detalhe", [(s * .013, -.185, .004), (s * .024, -.330, .003)], [.007, .004], .010)  # canais
    # sapata: bico, peito do pé e calcanhar, com a boca escura inclinada
    saco(m, "detalhe", [(-.205, .040, .014, 2.6, 0, .002), (-.188, .064, .030, 2.6, 0, .006), (-.150, .078, .048, 2.6, 0, .012), (-.108, .078, .054, 2.6, 0, .013), (-.066, .068, .050, 2.6, 0, .009), (-.036, .058, .042, 2.6, 0, .005)], 9, (True, False))
    saco(m, "pintura", [(-.050, .067, .050, 2.6, 0, .007), (-.034, .064, .047, 2.6, 0, .005)], 9, (False, False))  # aba da boca
    m.malha("atlas", [(x, -.038, z + .005) for x, z in elipse(.056, .038, 9, 2.6)], [tuple(range(9))[::-1]], cor=ESCURO)
    for y in (-.142, -.114):  # frisos do peito do pé
        fita(m, "pintura", [(-.024, y + .004, .036), (0, y, .0405), (.024, y + .004, .036)], .007, .004, (0, 1, 0))
    move(m, ini, (.064, 0, 0))
    copia(m, ini, espelho=True)


# --- luta --------------------------------------------------------------------------------------
@produto((.30, .32, .14), gancho=True)
def luva_boxe(m):
    ini = len(m.pecas)
    saco(m, "detalhe", [(-.072, .092, .082, 2.4), (-.122, .092, .082, 2.4)], 10, (False, False))
    m.malha("atlas", [(x, -.074, z) for x, z in elipse(.092, .082, 10, 2.4)], [tuple(range(10))[::-1]], cor=BORRACHA)
    saco(m, "pintura", [(-.120, .088, .080, 2.3), (-.142, .104, .098, 2.3, 0, .004), (-.185, .132, .126, 2.4, .002, .010), (-.240, .142, .134, 2.5, .002, .012), (-.285, .128, .116, 2.4, .002, .010), (-.312, .088, .074, 2.2, .002, .008)], 10, (False, True))
    m.tubo("pintura", [(-.050, -.160, .030), (-.066, -.195, .044), (-.066, -.235, .050), (-.056, -.262, .050)], [.016, .027, .027, .013], 6)
    recorte(m, "atlas", ret(.050, .024, 0, .006, -.098), .004, .039, 0, fundo=False, cor=CLARO)
    m.tubo("atlas", [(0, -.080, .030), (-.030, -.045, .012), (-.068, -.004, 0)], .0036, 3, cor=CLARO, lim=130)
    m.tubo("atlas", [(0, -.080, -.030), (-.030, -.045, -.012), (-.074, -.006, 0)], .0036, 3, cor=CLARO, lim=130)
    move(m, ini, (.074, 0, 0), (0, 0, 0))
    copia(m, ini, espelho=True)


@produto((.20, .22, .20))
def capacete_luta(m):
    bolha(m, "atlas", (.078, .098, .080), (0, .115, -.004), 8, 4, cor=BORRACHA)

    def pele(a, y, k=1.0):  # a: volta em graus (90 = frente)
        r = (1 - abs(np.clip((y - .115) / .108, -1, 1)) ** 2.6) ** .5
        return np.array([.094 * k * r * np.cos(np.radians(a)), y, .094 * k * r * np.sin(np.radians(a)) - .004])
    # casco: dá a volta por trás e deixa o rosto aberto
    m.grade("pintura", lambda u, v: pele(135 + 270 * (1 - u), np.interp(v, [0, .5, 1], [.018, .07, .145]), 1 - .05 * (v == 0)), 10, 2, esp=.014, lim=60)
    testa = [[pele(a, y, k) for a in np.arange(13) * 360 / 13] for y, k in ((.141, .93), (.147, 1.06), (.180, 1.06), (.186, .90))]
    casca(m, "detalhe", testa, (False, False), lim=60)
    for r in (0, 90):  # tiras do topo
        fita(m, "pintura", [np.array([.086 * np.cos(t), .165 + .054 * np.sin(t), 0]) @ giro(0, r, 0).T for t in np.radians(np.linspace(12, 168, 5))], .042, .012, giro(0, r, 0) @ [0, 0, 1])
    for s in (-1, 1):
        bolha(m, "pintura", (.017, .046, .034), (s * .066, .088, .052), 7, 4, (0, -s * 42, s * 8))  # bochecha
        disco(m, "atlas", .013, (s * .0955, .108, -.010), 7, "x", tras=s < 0, cor=ESCURO)
    fita(m, "atlas", [(-.062, .050, .052), (-.034, .012, .050), (.034, .012, .050), (.062, .050, .052)], .016, .005, (0, 0, 1), cor=ESCURO)


@produto((.30, .95, .30), 700, alcance=.12)
def saco_pancada(m):
    m.torno("atlas", [(0, 0), (.143, 0), (.150, .008), (.150, .050), (.136, .072), (.070, .094), (.052, .098), (.046, .15)], lados=16, cor=ESCURO, lim=40)
    m.torno("detalhe", [(.1508, .022), (.1508, .036)], lados=16)
    R = .100
    m.torno("atlas", [(.046, .150), (.060, .178), (.09, .181)], lados=12, cor=GRAFITE, lim=40)
    m.torno("pintura", [(.03, .180), (R - .012, .180), (R, .194), (R, .34)], lados=15, lim=45)
    m.torno("detalhe", [(R, .34), (R + .003, .342), (R + .003, .388), (R, .39)], lados=15, lim=45)
    m.torno("pintura", [(R, .39), (R, .74)], lados=15, lim=45)
    m.torno("detalhe", [(R, .74), (R + .003, .742), (R + .003, .788), (R, .79)], lados=15, lim=45)
    m.torno("pintura", [(R, .79), (R, .91), (R - .010, .934), (R - .035, .948), (0, .950)], lados=15, lim=50)


# --- trilha e acampamento ----------------------------------------------------------------------
@produto((.245, .365, .20), 1400, alcance=.08)
def mochila_trilha(m):
    """Cargueira de ataque: cabe em pé na prateleira da gôndola (.38 de vão)."""
    e = 3.0
    saco(m, "pintura", [(.075, .205, .120, e), (.09, .232, .140, e), (.18, .240, .150, e), (.32, .236, .142, e), (.40, .222, .132, e), (.425, .200, .118, e)], 14)
    saco(m, "detalhe", [(.402, .236, .150, e, 0, .004), (.414, .250, .164, e, 0, .006), (.450, .240, .158, e, 0, .006), (.478, .200, .126, 2.8, 0, .002), (.488, .13, .08, 2.6)], 14)  # tampa
    recorte(m, "detalhe", ret(.165, .165, .030, 0, .200, 3), .040, .062, .012)
    fita(m, "atlas", [(-.066, .262, .1025), (0, .270, .1025), (.066, .262, .1025)], .005, .003, (0, 1, 0), cor=ESCURO)
    recorte(m, "pintura", [(-.034, .150), (0, .204), (.034, .150)], .002, .1015, 0, fundo=False)
    recorte(m, "pintura", [(-.012, .150), (.016, .193), (.044, .150)], .003, .1018, 0, fundo=False)
    for s in (-1, 1):
        fita(m, "atlas", [(s * .070, .458, .070), (s * .070, .425, .091), (s * .070, .33, .080), (s * .070, .285, .078)], .014, .005, cor=ESCURO)
        m.caixa("atlas", (.024, .020, .010), (s * .070, .345, .083), ch=.002, seg=1, cor=GRAFITE)
        saco(m, "detalhe", [(.10, .040, .080, 2.6, s * .124), (.11, .054, .098, 2.6, s * .124), (.20, .054, .098, 2.6, s * .124), (.215, .046, .090, 2.6, s * .124)], 8)
        for y in (.26, .36):
            fita(m, "atlas", [(s * .1195, y, -.05), (s * .1225, y, 0), (s * .1185, y, .05)], .010, .003, (0, 1, 0), cor=ESCURO)
        fita(m, "detalhe", [(s * .050, .405, -.055), (s * .062, .395, -.094), (s * .078, .30, -.112), (s * .088, .19, -.098), (s * .102, .10, -.062)], [.034, .044, .042, .030, .018], .012)
        fita(m, "atlas", [(s * .09, .105, -.066), (s * .118, .092, -.070), (s * .138, .085, -.02)], .034, .010, (0, 1, 0), cor=ESCURO)  # barrigueira
    m.torno("atlas", [(0, 0), (.012, .01), (.013, .05), (.011, .055), (.011, .068), (0, .070)], (.126, .205, 0), 8, cor=ACO, lim=50)  # garrafinha
    # isolante enrolado embaixo
    m.torno("atlas", [(0, 0), (.040, 0), (.044, .004), (.044, .306), (.040, .31), (0, .31)], (-.155, .044, .010), 14, "x", cor="#6E94A3", lim=40)
    for s in (-1, 1):
        espiral(m, .006, .036, 2.5, 18, (s * .1556, .044, .010), .003, "#41606C", rot=(0, 0, -90 * s))
        m.torno("detalhe", [(.0445, 0), (.0475, .001), (.0475, .017), (.0445, .018)], (s * .075 - .009, .044, .010), 14, "x", lim=40)
    fita(m, "atlas", curva([(-.030, .484, -.030), (-.026, .520, -.034), (.026, .520, -.034), (.030, .484, -.030)], .02, 2), .016, .006, (0, 0, 1), cor=ESCURO)


@produto((1.30, .82, 1.00), 2200, alcance=.35)
def barraca(m):
    W, D, H = .58, .455, .80
    porta, col, L = 30, 24, [0, .34, .68, 1.0]

    def ponto(f, e, k=1.0):
        c, s = np.cos(np.radians(f)), np.sin(np.radians(f))
        ex = 3.6 - 1.4 * np.sin(np.radians(e))
        r = (abs(c / W) ** ex + abs(s / D) ** ex) ** (-1 / ex)
        q = max(np.cos(np.radians(e)), 0) ** .80
        return np.array([r * q * c * k, .008 + H * np.sin(np.radians(e)) * (1 + (k - 1) * .6), r * q * s * k])

    def arcada(f):  # altura da fileira que passa por cima da porta
        d = min(1, abs(f - 90) / porta)
        return 50 - 19 * d ** 3
    fil = lambda f, j: arcada(f) * L[j] if j < 4 else arcada(f) + (62 - arcada(f)) * (j - 3) / 2 if j < 6 else 62 + (90 - 62) * (j - 5) / 2
    fs = [90 + porta + i * 360 / col for i in range(col + 1)]
    vao = lambda i: fs[i] >= 90 + 360 - porta - .1
    comps = {"pintura": [], "detalhe": []}
    P = [ponto(f, fil(((f - 90 + 180) % 360) - 180 + 90, j)) for j in range(8) for f in fs]
    n = col + 1
    for j in range(7):
        for i in range(col):
            if vao(i) and j < 3:
                continue
            comps["detalhe" if j == 0 else "pintura"].append((j * n + i, (j + 1) * n + i, (j + 1) * n + i + 1, j * n + i + 1))
    for comp, F in comps.items():
        usa = sorted({v for q in F for v in q}); novo = {v: k for k, v in enumerate(usa)}
        m.malha(comp, [P[v] for v in usa], [[novo[v] for v in q] for q in F], lim=50)
    # sobreteto
    es = [58, 62, 74, 90]
    Q = [ponto(f, e + (5 * np.cos(np.radians(4 * f - 180)) if k == 0 else 0), 1.045) for k, e in enumerate(es) for f in fs]
    m.malha("detalhe", Q, [(j * n + i, (j + 1) * n + i, (j + 1) * n + i + 1, j * n + i + 1) for j in range(3) for i in range(col)], lim=50)
    # por dentro: escuro, com chão e um colchonete
    I = [ponto(f, e, .975) for e in (0, 30, 60, 88) for f in fs[::2]]
    k = col // 2 + 1
    m.malha("atlas", I, [(j * k + i, j * k + i + 1, (j + 1) * k + i + 1, (j + 1) * k + i) for j in range(3) for i in range(k - 1) if not (j == 0 and fs[2 * i] >= 90 + 360 - porta - .1)], cor="#4A4642", lim=60)
    m.malha("atlas", [ponto(f, 0, .985) + [0, .002, 0] for f in fs[:-1]], [tuple(range(col))[::-1]], cor="#5A5650")
    m.caixa("atlas", (.24, .035, .56), base=(.08, .012, .08), ch=.012, seg=1, cor="#8FA7AE")
    # beira da porta e o pano enrolado do lado
    borda = [ponto(90 - porta, arcada(90 - porta) * t, 1.006) for t in L] + [ponto(f, arcada(f), 1.006) for f in (75, 90, 105)] + [ponto(90 + porta, arcada(90 + porta) * t, 1.006) for t in L[::-1]]
    m.tubo("detalhe", borda, .011, 5)
    p = [ponto(90 + porta + 1.5, arcada(90 + porta) * t, 1.04) for t in (.04, .4, .75, 1.08)]
    m.tubo("pintura", p, [.022, .034, .032, .016], 7)
    m.tubo("detalhe", [p[1] + (p[2] - p[1]) * t for t in (.3, .5)], .038, 7)
    # varetas cruzadas, por fora
    ang = np.degrees(np.arctan2(D, W))
    for a in (ang, 180 - ang):
        v = [ponto(a, e, 1.015) for e in (0, 14, 28, 42, 54, 66, 78)] + [np.array([0, H * 1.03, 0])] + [ponto(a + 180, e, 1.015) for e in (78, 66, 54, 42, 28, 14, 0)]
        m.tubo("atlas", v, .0085, 5, cor=GRAFITE)
    for sx in (-1, 1):
        for sz in (-1, 1):  # estacas e cordinhas
            a = np.degrees(np.arctan2(sz * D, sx * W))
            pe = np.array([sx * .635, .012, sz * .485])
            cano(m, "atlas", pe + [sx * .012, .020, sz * .010], pe - [sx * .008, .012, sz * .006], .008, 5, cor=ACO)
            cano(m, "atlas", ponto(a, 30, 1.02), pe + [0, .012, 0], .003, 3, cor=CLARO, lim=130)


@produto((.10, .19, .10))
def lanterna_camping(m):
    m.torno("pintura", [(0, 0), (.042, 0), (.047, .006), (.047, .030), (.038, .042), (.030, .043)], lados=11, lim=40)
    m.torno("detalhe", [(.0475, .012), (.0475, .022)], lados=11)
    m.torno("atlas", [(.031, .042), (.034, .060), (.034, .092), (.031, .108)], lados=10, cor="#FFF0BF", lim=60)
    m.torno("pintura", [(.036, .106), (.044, .110), (.044, .118), (.030, .134), (.012, .141), (.010, .149), (0, .149)], lados=11, lim=40)
    for k in range(4):
        a = np.radians(45 + 90 * k)
        x, z = np.cos(a), np.sin(a)
        m.tubo("atlas", [(.038 * x, .038, .038 * z), (.043 * x, .075, .043 * z), (.040 * x, .112, .040 * z)], .0030, 3, cor=GRAFITE, lim=130)
    m.tubo("atlas", [(x, y, 0) for x, y in arco(0, .118, .045, .070, -2, 182, 7)], .0032, 4, cor=GRAFITE, lim=95)
    m.tubo("detalhe", [(-.018, .1835, 0), (.018, .1835, 0)], .0065, 5)
    m.cilindro("atlas", .009, .008, (0, .026, .044), "z", 6, 0, cor=GRAFITE)


@produto((.08, .26, .08))
def garrafa_termica(m):
    n = 14
    m.torno("atlas", [(0, 0), (.034, 0), (.037, .004), (.037, .016)], lados=n, cor=ACO, lim=40)
    m.torno("pintura", [(.038, .016), (.038, .160), (.036, .172), (.0305, .182)], lados=n, lim=40)
    m.torno("detalhe", [(.0385, .052), (.0385, .066)], lados=n)
    m.torno("atlas", [(.0305, .182), (.0305, .190)], lados=n, cor=ACO)
    m.torno("detalhe", [(.032, .189), (.034, .191), (.032, .246), (.029, .257), (.024, .260), (0, .260)], lados=n, lim=40)
    m.torno("atlas", [(.0345, .194), (.0342, .202)], lados=n, cor=ACO)


@produto((.34, .18, .18))
def saco_dormir(m):
    R, n = .086, 14
    r = lambda k, i: k * (1 - .035 * (i % 2))
    S = [[(x, .088 + r(k, i) * np.sin(a) * R, r(k, i) * np.cos(a) * R) for i, a in enumerate(np.arange(n) * 2 * np.pi / n)] for x, k in ((-.158, .74), (-.140, 1.0), (0, 1.02), (.130, .98), (.150, .74), (.158, .36))]
    casca(m, "pintura", S, lim=60)
    m.torno("detalhe", [(R * .60, 0), (0, .001)], (-.1595, .088, 0), n, rot=(0, 0, 90))
    m.tubo("detalhe", [(.150, .088, 0), (.160, .088, 0), (.172, .092, .003), (.180, .098, .006)], [.028, .013, .024, .030], 6)  # boca amarrada
    for x in (-.075, .075):
        m.torno("detalhe", [(R * 1.02, 0), (R * 1.05, .002), (R * 1.05, .018), (R * 1.02, .02)], (x - .01, .088, 0), n, "x", lim=40)
        m.caixa("atlas", (.028, .020, .008), (x, .118, .086), ch=.0, rot=(-20, 0, 0), cor=ESCURO)
    fita(m, "atlas", [(-.075, .178, 0), (-.045, .196, 0), (.045, .196, 0), (.075, .178, 0)], .020, .004, (0, 0, 1), cor=ESCURO)


@produto((.46, .60, .44), 1200, alcance=.1)
def cadeira_dobravel(m):
    ax, zf, zt = .205, .175, -.165
    for s in (-1, 1):
        cano(m, "atlas", (s * ax, .385, zf), (s * ax, .02, zf + .01), .0105, 7, cor=GRAFITE)
        cano(m, "atlas", (s * ax, .02, zt), (s * ax, .60, zt - .045), .0105, 7, cor=GRAFITE)
        for z in (zf + .01, zt):
            m.cilindro("atlas", .017, .022, (s * ax, 0, z), "y", 8, .003, 1, cor=BORRACHA)
        cano(m, "atlas", (s * (ax + .006), .03, zf), (s * (ax + .006), .24, zt), .008, 6, cor=ACO)
        cano(m, "atlas", (s * (ax - .008), .03, zt), (s * (ax - .008), .25, zf), .008, 6, cor=ACO)
        for z, d in ((zf - .008, 0), (zt + .006, .006)):
            cano(m, "atlas", (s * ax, .03, z + s * .008), (-s * ax, .25, z + s * .008), .008, 6, cor=ACO)
        # braço de lona
        m.grade("detalhe", lambda u, v, s=s: (s * ax + .062 * (u - .5) * (1 - .25 * v), .392 - .010 * np.sin(np.pi * v) + .022 * v, zf + .022 + (zt - zf - .044) * v)[:3], 1, 4, esp=.008, lim=60)
    m.torno("atlas", [(.024, 0), (.027, -.001), (.027, .004), (.022, .004), (.021, -.05), (0, -.05)], (ax, .392, .10), 10, cor=ESCURO, lim=40)  # porta-copo
    m.grade("pintura", lambda u, v: ((u - .5) * (.40 - .02 * v), .262 - .045 * np.sin(np.pi * u) * (1 - .35 * v) - .015 * v, zf + .015 - .34 * v), 6, 4, esp=.012, lim=60)
    m.grade("pintura", lambda u, v: ((u - .5) * .418, .255 + .345 * v - .022 * np.sin(np.pi * u) * v, zt + .010 - .052 * v - .040 * np.sin(np.pi * u)), 6, 4, esp=.012, lim=60)
    m.grade("detalhe", lambda u, v: ((u - .5) * .418, .505 + .050 * v - .022 * np.sin(np.pi * u) * (.80 + .1 * v), zt + .0125 - .052 * (.725 + .145 * v) - .040 * np.sin(np.pi * u)), 6, 1, lim=60)


# --- rodinhas ----------------------------------------------------------------------------------
@produto((.20, .12, .62), 620)
def skate(m):
    vs = np.array([-1, -.965, -.88, -.72, -.62, -.3, .3, .62, .72, .88, .965, 1])
    lar = np.array([.35, .66, .90, 1, 1, 1, 1, 1, 1, .90, .66, .35])

    def shape(u, v, k=1.0, dy=0.0):
        t = v * (len(vs) - 1); i = min(int(t), len(vs) - 2)
        z, w = np.interp(t, range(len(vs)), vs), np.interp(t, range(len(vs)), lar)
        y = .084 + .036 * max(0, (abs(z) - .62) / .38) ** 1.4
        x = (2 * u - 1) * .10 * w * k
        return (-x, y + .006 * (2 * u - 1) ** 2 + dy, .31 * z * (1 - (1 - k) * .4))
    m.grade("pintura", shape, 2, 11, esp=.012, lim=50)
    m.grade("atlas", lambda u, v: shape(u, v, .92, .0012), 2, 11, cor=ESCURO, lim=50)
    for a, b in ((.545, .585), (.605, .62)):
        q = [shape(u, .5, .92, .002) for u in (0, .5, 1)]
        m.malha("detalhe", [(x, y, z0 + x * .5) for z0 in (.31 * (a * 2 - 1), .31 * (b * 2 - 1)) for x, y, _ in q], [(0, 3, 4, 1), (1, 4, 5, 2)], lim=60)
    for z in (-.185, .185):
        m.caixa("atlas", (.055, .030, .05), (0, .060, z), ch=0, topo=(1.1, 1.5), cor=ACO)
        cano(m, "atlas", (-.088, .030, z), (.088, .030, z), .0085, 6, cor=ACO)
        for s in (-1, 1):
            m.torno("detalhe", [(.012, -.017), (.024, -.017), (.028, -.012), (.028, .012), (.024, .017), (.0, .017)][1:], (s * .072, .028, z), 10, "x", lim=50)
            disco(m, "atlas", .013, (s * .0888, .028, z), 6, "x", tras=s < 0, cor=ESCURO)


@produto((.11, .27, .29), 750)
def patins(m):
    n = 12
    pe = [(.088, .074, .238, 3, 0, .006), (.106, .084, .252, 3, 0, .006), (.130, .082, .236, 2.8, 0, .0), (.152, .076, .185, 2.5, 0, -.022), (.180, .072, .138, 2.4, 0, -.044), (.268, .078, .126, 2.4, 0, -.052)]
    saco(m, "pintura", pe, n, (False, False))
    saco(m, "atlas", [(.264, .081, .129, 2.4, 0, -.052), (.274, .073, .119, 2.4, 0, -.052), (.262, .056, .098, 2.4, 0, -.052)], n, (False, False), cor=ESCURO)
    m.malha("atlas", [(x, .262, z - .052) for x, z in elipse(.056, .098, n, 2.4)], [tuple(range(n))[::-1]], cor=BORRACHA)
    saco(m, "detalhe", [(.178, .080, .146, 2.4, 0, -.042), (.186, .090, .150, 2.4, 0, -.046), (.236, .092, .144, 2.4, 0, -.050), (.244, .080, .130, 2.4, 0, -.051)], n, (False, False))  # colarinho rígido
    saco(m, "atlas", [(.080, .078, .246, 3, 0, .006), (.096, .087, .260, 3, 0, .006), (.103, .084, .254, 3, 0, .006)], n, (True, False), cor=BORRACHA)
    for y, z, w, g in ((.212, .026, .092, 0), (.158, .062, .076, -30)):  # fivelas
        fita(m, "atlas", [(-w * .5, y - .004, z - .046), (-w * .38, y, z - .010), (0, y + .002, z + .002), (w * .38, y, z - .010), (w * .5, y - .004, z - .046)], .015, .006, (0, 1, 0), cor=GRAFITE)
        m.caixa("atlas", (.009, .017, .022), (w * .5, y - .002, z - .034), ch=0, cor=ACO)
    for s in (-1, 1):  # trilho
        p = [(-.118, .040), (.112, .040), (.100, .060), (.085, .084), (-.095, .084), (-.110, .062)]
        casca(m, "detalhe", [[(s * x, y, z) for z, y in p] for x in (.013, .019)], lim=30)
    for z in (-.099, -.033, .033, .099):
        m.torno("atlas", [(0, -.009), (.029, -.010), (.034, 0), (.029, .010), (0, .009)], (0, .034, z), 9, "x", cor="#D8DEE2", lim=60)
        for s in (-1, 1):
            disco(m, "atlas", .009, (s * .0195, .040, z), 5, "x", tras=s < 0, cor=GRAFITE)
    m.caixa("atlas", (.026, .032, .026), (0, .038, -.142), ch=0, cor=BORRACHA)  # freio


if __name__ == "__main__":
    rodar()
