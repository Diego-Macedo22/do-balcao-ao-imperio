"""Mesas, cadeiras e banquetas do salão. Medidas das fichas do REFERENCIAS_VISUAIS.md.
Uso: /root/ferr/bl/bin/python fontes_blender/estudio/salao.py [ids...]

Mesa e cadeira se repetem na loja: no máximo 4 componentes (cada um é um desenho a mais no celular).
O topo do tampo fica exatamente na altura do catálogo (a grade de pratos usa ela)."""
import sys
import numpy as np
from base import Modelo, contorno, elipse, curva, CROMADO, LATAO

LANCHONETE = "assets/modelos/loja/lanchonete/"
DECO = "assets/modelos/decoracao/"
TOMATE, CREME, CAFE, MOSTARDA, SALVIA, PETROLEO = "#D9512F", "#F3E2C7", "#4A3428", "#F2B33D", "#7FA287", "#2F6F7E"
MEL = ("#C98E5B", 0.0, .5, "madeira_larga")
NOZ = ("#8A5836", 0.0, .45, "madeira_media")
FERRO_ANTIGO = ("#3F3B3A", .35, .55, None)
BORRACHA = "#2B2826"


# --- ajudantes ------------------------------------------------------------------------
def suave(pts, n=5):
    """Curva macia que passa por todos os pontos (Catmull-Rom)."""
    P = [np.array(p, float) for p in pts]
    P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]
    sai = []
    for a, b, c, d in zip(P, P[1:], P[2:], P[3:]):
        for t in np.arange(n) / n:
            sai.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return sai + [P[-2]]


def perna(m, comp, topo, pe, perfil, lados=8, **kw):
    """Perna inclinada com a base cortada na horizontal. perfil: [(t de 0 no topo a 1 no chão, raio)]."""
    a, b = np.array(topo, float), np.array(pe, float)
    t = np.arange(lados) * 2 * np.pi / lados
    kw.setdefault("veio", "y")
    return m.loft(comp, [[a + (b - a) * k + [r * np.cos(x), 0, r * np.sin(x)] for x in t] for k, r in perfil], **kw)


def camadas(m, comp, pts, niveis, **kw):
    """Placa ou almofada de contorno livre: niveis = [(quanto encolhe o contorno (m), altura)] de baixo pra cima."""
    P = np.array(pts, float)
    # encolhe andando pela normal do contorno (a borda fica com a mesma largura em toda a volta)
    d = np.roll(P, -1, 0) - np.roll(P, 1, 0)
    n = np.stack([d[:, 1], -d[:, 0]], 1) / (np.linalg.norm(d, axis=1, keepdims=True) + 1e-9)
    if (n * (P - P.mean(0))).sum() > 0:
        n = -n
    raio = np.linalg.norm(P - P.mean(0), axis=1).min()
    S = []
    for e, y in niveis:
        Q = P + n * e if e < raio * .5 else P.mean(0) + (P - P.mean(0)) * max(1 - e / raio, .02)
        S.append([(x, y, z) for x, z in Q])
    return m.loft(comp, S, **kw)


def tampo(m, pts, y, esp, comp="tampo", cima=.006, baixo=(.014, .012), **kw):
    """Tampo com borda boleada em cima e "faca" por baixo (a borda parece fina, o tampo continua grosso)."""
    bx, by = baixo
    return camadas(m, comp, pts, [(bx + .02, y - esp), (bx, y - esp), (bx * .35, y - esp + by * .45), (0, y - esp + by),
                                  (0, y - cima), (cima * .3, y - cima * .3), (cima, y)], lim=36, **kw)


def pe_arco(m, comp, ang, pts, larg, alt, **kw):
    """Pé de mesa em arco: caminho (raio, altura) no ângulo dado, seção chata que afina. larg/alt: (início, fim)."""
    C = suave(pts, 4)
    d, l = np.array([np.sin(ang), 0, np.cos(ang)]), np.array([np.cos(ang), 0, -np.sin(ang)])
    S = []
    for i, c in enumerate(C):
        k = i / (len(C) - 1)
        w, h = larg[0] + (larg[1] - larg[0]) * k, alt[0] + (alt[1] - alt[0]) * k
        tg = C[min(i + 1, len(C) - 1)] - C[max(i - 1, 0)]
        tg = tg / np.linalg.norm(tg)
        up = d * -tg[1] + np.array([0, tg[0], 0])
        o = d * c[0] + np.array([0, c[1], 0])
        S.append([o + l * w * a + up * h * b for a, b in ((-.5, -.42), (-.5, .2), (-.28, .5), (.28, .5), (.5, .2), (.5, -.42), (.4, -.5), (-.4, -.5))])
    return m.loft(comp, S, lim=48, **kw)


def sapata(m, x, z, r=.024, h=.012):
    m.cilindro("atlas", r, h, (x, 0, z), lados=8, ch=0, cor=BORRACHA, tampas=(False, True))


# --- mesas ----------------------------------------------------------------------------
def mesa():
    """A1: redonda de pedestal. Tampo mel, coluna torneada e quatro pés em arco."""
    m = Modelo("mesa", LANCHONETE + "mesa.glb", {"tampo": MEL, "pes": NOZ})
    tampo(m, elipse(1.10, 1.10, 36), .76, .040, cima=.008, baixo=(.020, .016))
    m.cilindro("pes", .19, .020, (0, .701, 0), lados=20, ch=.006, seg=1)
    m.torno("pes", [(.052, .045), (.062, .062), (.062, .185), (.052, .20), (.043, .215), (.047, .225), (.040, .245), (.038, .33), (.046, .40), (.056, .455),
                    (.054, .505), (.042, .55), (.038, .565), (.047, .578), (.047, .592), (.038, .604), (.044, .65), (.078, .702)], lados=14, lim=50, veio="y")
    for k in range(4):
        a = np.radians(45 + 90 * k)
        pe_arco(m, "pes", a, [(.03, .15), (.11, .165), (.23, .115), (.335, .042), (.385, .026)], (.066, .050), (.058, .030))
        m.cilindro("pes", .030, .024, (np.sin(a) * .372, 0, np.cos(a) * .372), lados=10, ch=.005, seg=1, tampas=(False, True))
    m.exportar()


def mesa_quadrada():
    """A2a: lanchonete anos 50. Laminado menta, cinta frisada de alumínio e pé em cruz."""
    m = Modelo("mesa_quadrada", DECO + "mesa_quadrada.glb", {"tampo": ("#7DB3A2", 0.0, .42, None), "metal": CROMADO})
    camadas(m, "tampo", contorno(.892, .892, .068, 5), [(0, .752), (.001, .7585), (.004, .76)], tampas=(False, True), lim=30)
    c = contorno(.896, .896, .07, 5)
    camadas(m, "metal", c, [(.02, .722), (.001, .722), (-.002, .725), (-.002, .731), (.002, .733), (.002, .736), (-.002, .738), (-.002, .746), (.002, .748), (.002, .751),
                            (-.002, .753), (-.002, .757), (.002, .7595), (.006, .757)], tampas=(True, False), lim=30)
    m.torno("metal", [(.058, .035), (.060, .055), (.056, .066), (.041, .070), (.040, .68), (.050, .69), (.050, .70)], lados=16)
    for g in (45, -45):
        m.caixa("metal", (.52, .022, .055), (0, .711, 0), ch=.005, seg=1, rot=(0, g, 0))
    for k in range(4):
        a = np.radians(45 + 90 * k)
        pe_arco(m, "metal", a, [(.02, .044), (.16, .042), (.30, .032), (.385, .024)], (.085, .055), (.046, .022))
        sapata(m, np.sin(a) * .355, np.cos(a) * .355, .026, .016)
    m.exportar()


def mesa_madeira():
    """A2b: mesa de fazenda. Tábuas com nós, saia recuada e pés creme que afinam por dentro."""
    m = Modelo("mesa_madeira", DECO + "mesa_madeira.glb", {"tampo": ("#C08A58", 0.0, .62, "madeira_nos"), "pes": ("#EFDFC4", 0.0, .5, None)})
    for i in range(5):
        x = -.36 + i * .18
        l = [.900, .894, .898, .892, .900][i]
        m.caixa("tampo", (.1765, .040, l), (x, .740, 0), ch=.007, seg=2, tom=[1, .93, 1.0, .96, .9][i], veio="z", fora=("y-",))
    m.caixa("tampo", (.86, .012, .86), (0, .718, 0), ch=.003, seg=1, veio="z", tom=.8)
    for z in (-.355, .355):  # travessas que seguram as tábuas
        m.caixa("pes", (.72, .088, .024), (0, .668, z * .985), ch=.005, seg=1)
        m.caixa("pes", (.024, .088, .72), (z * .985, .668, 0), ch=.005, seg=1)
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * .405, sz * .405  # face de fora reta; só as de dentro afinam
            S = []
            for y, w in ((0, .046), (.012, .050), (.60, .078), (.712, .078)):
                q = [(x, z), (x - sx * w, z), (x - sx * w, z - sz * w), (x, z - sz * w)]
                c = .007
                p = []
                for i in range(4):
                    a, b, d = (np.array(q[(i + k) % 4]) for k in (-1, 0, 1))
                    p += [b + (a - b) / np.linalg.norm(a - b) * c, b + (d - b) / np.linalg.norm(d - b) * c]
                S.append([(u, y, v) for u, v in p])
            m.loft("pes", S, lim=30)
    m.exportar()


def mesa_vidro():
    """A2c: vidro sobre dois pórticos de tubo cruzados."""
    m = Modelo("mesa_vidro", DECO + "mesa_vidro.glb", {"vidro": ("#BFE3DA", 0.0, .1, None), "estrutura": LATAO, "detalhe": ("#8FC2B5", 0.0, .2, None)})
    c = contorno(.90, .90, .05, 5)
    camadas(m, "vidro", c, [(.003, .744), (0, .747), (0, .757), (.003, .76)], lim=30)
    m.tubo("detalhe", [(x * .996, .752, z * .996) for x, z in c], .0062, lados=6, fechado=True)
    for g, y in ((1, .712), (-1, .678)):
        pts = curva([(-.36, 0, -.36 * g), (-.33, y, -.33 * g), (.33, y, .33 * g), (.36, 0, .36 * g)], .07, 5)
        m.tubo("estrutura", pts, .019, lados=10)
        for s in (-1, 1):
            h = .744 - y - .015
            m.cilindro("estrutura", .032, .012, (s * .25, .732, s * g * .25), lados=12, ch=.003, seg=1)
            m.cilindro("estrutura", .012, h, (s * .25, y + .01, s * g * .25), lados=8, ch=0, tampas=(False, False))
            sapata(m, s * .36, s * g * .36, .026, .014)
    m.torno("estrutura", [(.0, .650), (.036, .652), (.046, .664), (.046, .722), (.036, .732), (0, .734)], lados=16)
    m.exportar()


def mesa_retangular():
    """A3: jantar escandinavo, pés palito abertos."""
    m = Modelo("mesa_retangular", DECO + "mesa_retangular.glb", {"tampo": ("#D9A871", 0.0, .5, "madeira_fina"), "pes": NOZ})
    tampo(m, contorno(1.30, .80, .06, 6), .76, .042, cima=.008, baixo=(.018, .014), veio="x")
    for s in (-1, 1):
        m.caixa("pes", (1.04, .068, .024), (0, .685, s * .275), ch=.005, seg=1)
        m.caixa("pes", (.024, .068, .55), (s * .50, .685, 0), ch=.005, seg=1)
        for t in (-1, 1):
            perna(m, "pes", (s * .515, .720, t * .285), (s * .585, 0, t * .355), [(0, .030), (.12, .033), (.30, .032), (.72, .024), (.97, .019), (1, .016)], 10)
    m.exportar()


def mesa_oval():
    """A4: oval de cavalete em granilite, com travessa passante e cunha."""
    m = Modelo("mesa_oval", DECO + "mesa_oval.glb", {"tampo": ("#E2D5C2", 0.0, .46, "granilite"), "pes": NOZ})
    tampo(m, elipse(1.50, .95, 44, 2.5), .76, .040, cima=.007, baixo=(.024, .018), veio="x")
    for s in (-1, 1):
        x = s * .40
        cz = lambda y, w: [(-w, y), (w, y)]
        lado = [(.085, .07), (.075, .18), (.056, .34), (.056, .42), (.075, .60), (.085, .69)]  # tábua com cintura
        pts = [(z, y) for z, y in lado] + [(-z, y) for z, y in lado[::-1]]
        m.perfil("pes", pts, .05, x=x, ch=.006, seg=1, veio="y")
        m.perfil("pes", [(-.33, 0), (-.20, 0), (-.18, .012), (.18, .012), (.20, 0), (.33, 0), (.33, .026), (.24, .07), (.10, .082), (-.10, .082), (-.24, .07), (-.33, .026)],
                 .075, x=x, ch=.006, seg=1, veio="z")
        m.perfil("pes", [(-.30, .722), (-.30, .70), (-.22, .682), (.22, .682), (.30, .70), (.30, .722)], .06, x=x, ch=.005, seg=1, veio="z")
        m.caixa("pes", (.018, .075, .024), (s * .452, .235, 0), ch=.004, seg=1, rot=(0, 0, s * 6), tom=1.25)
    m.caixa("pes", (.95, .08, .030), (0, .235, 0), ch=.006, seg=1)
    m.exportar()


def _losango(a, b, ra, rb, seg=5):
    """Losango de semi-diagonais a (x) e b (z) com as pontas arredondadas."""
    V = [np.array(v, float) for v in ((a, 0), (0, b), (-a, 0), (0, -b))]
    P = []
    for i in range(4):
        r = (ra, rb)[i % 2]
        v, p, q = V[i], V[i - 1], V[(i + 1) % 4]
        u, w = (p - v) / np.linalg.norm(p - v), (q - v) / np.linalg.norm(q - v)
        meio = np.arccos(u @ w) / 2
        c = v + (u + w) / np.linalg.norm(u + w) * r / np.sin(meio)
        t = r / np.tan(meio)
        a0, a1 = (np.arctan2(*(v + k * t - c)[::-1]) for k in (u, w))
        a1 += 2 * np.pi * round((a0 - a1) / (2 * np.pi))
        P += [tuple(c + r * np.array([np.cos(g), np.sin(g)])) for g in np.linspace(a0, a1, seg + 1)]
    return P


def mesa_losango():
    """A5: tampo em losango petróleo com filete, base de duas tábuas encaixadas em X."""
    m = Modelo("mesa_losango", DECO + "mesa_losango.glb", {"tampo": (PETROLEO, 0.0, .42, None), "estrutura": ("#D9A871", 0.0, .5, "madeira_fina"), "detalhe": LATAO})
    P = np.array(_losango(.762, .471, .07, .12))
    P *= np.array([.70, .45]) / np.abs(P).max(0)
    # tampo em dois andares com o filete no meio da borda
    camadas(m, "tampo", P, [(.02, .724), (.008, .724), (0, .730), (0, .738)], tampas=(True, False), lim=36)
    camadas(m, "detalhe", P, [(.004, .7375), (-.0005, .7385), (-.0005, .7455), (.004, .7465)], tampas=(False, False), lim=30)
    camadas(m, "tampo", P, [(0, .746), (0, .753), (.002, .758), (.007, .76)], tampas=(False, True), lim=36)
    for larg, g in ((.92, 0), (.52, 90)):
        w = larg / 2
        arco = [(w - .11 - (1 - np.sin(t)) * .02 - (w - .11) * (1 - np.cos(t)), .22 * np.sin(t)) for t in np.linspace(0, np.pi / 2, 7)]
        lado = [(w, 0), (w - .045, .60), (w - .03, .724)]
        meia = arco[::-1] + lado
        pts = meia + [(-x, y) for x, y in meia[::-1]][:-1]
        m.prisma("estrutura", [(x, -y) for x, y in pts], .042, (0, 0, -.021) if g == 0 else (-.021, 0, 0), eixo="z" if g == 0 else "y", ch=.006, seg=1,
                 veio="x" if g == 0 else "z", **({} if g == 0 else {"rot": (90, 90, 0)}))
    m.exportar()


def mesa_bistro():
    """A7: guéridon de calçada. Mármore com aro de latão e pé de ferro de três garras."""
    m = Modelo("mesa_bistro", DECO + "mesa_bistro.glb", {"tampo": ("#E3DCD2", 0.0, .40, "marmore"), "metal": LATAO, "pes": FERRO_ANTIGO})
    e = elipse(.692, .692, 32)
    camadas(m, "tampo", e, [(0, .752), (.002, .7585), (.006, .76)], tampas=(False, True), lim=30)
    camadas(m, "metal", elipse(.70, .70, 32), [(.02, .728), (.004, .728), (0, .732), (-.0, .752), (.002, .757), (.0045, .757)], tampas=(True, False), lim=40)
    m.torno("pes", [(.0, .085), (.030, .088), (.046, .10), (.048, .125), (.034, .15), (.027, .18), (.025, .30), (.036, .315), (.039, .335), (.036, .355), (.025, .37),
                    (.025, .60), (.034, .625), (.034, .64), (.040, .665), (.10, .718), (.105, .729)], lados=12, lim=50)
    for k in range(3):
        a = np.radians(120 * k)
        pe_arco(m, "pes", a, [(.02, .135), (.10, .165), (.17, .11), (.23, .045), (.285, .034)], (.044, .036), (.040, .026))
        m.torno("pes", [(.026, 0), (.029, .006), (.027, .022), (.016, .036), (0, .040)], (np.sin(a) * .285, 0, np.cos(a) * .285), lados=10)
    m.exportar()


def mesa_alta():
    """A8: mesa alta de bar, com anel pra apoiar o pé."""
    m = Modelo("mesa_alta", DECO + "mesa_alta.glb", {"tampo": ("#8A5836", 0.0, .4, "madeira_espinha"), "metal": ("#3A3A3D", .4, .42, None), "detalhe": LATAO})
    tampo(m, elipse(.70, .70, 32), 1.05, .038, cima=.006, baixo=(.012, .010))
    m.torno("metal", [(.236, 0), (.24, .006), (.236, .014), (.18, .021), (.09, .034), (.056, .052), (.040, .075), (.035, .10), (.035, .93), (.045, .955), (.125, 1.004), (.13, 1.012)], lados=20, lim=40)
    m.tubo("detalhe", [(np.cos(t) * .22, .30, np.sin(t) * .22) for t in np.arange(22) * 2 * np.pi / 22], .0135, lados=8, fechado=True)
    for k in range(4):
        a = np.radians(45 + 90 * k)
        m.tubo("detalhe", [(np.cos(a) * .03, .30, np.sin(a) * .03), (np.cos(a) * .22, .30, np.sin(a) * .22)], .010, lados=6)
    m.torno("detalhe", [(.036, .27), (.046, .276), (.046, .324), (.036, .33)], lados=14)
    m.exportar()


# --- cadeiras -------------------------------------------------------------------------
def _contorno_assento(w1, w2, z1, z2, r=.09, n=5):
    """Assento de frente larga (w1, em z1) e trás estreito (w2, em z2), cantos redondos."""
    q = [np.array(p, float) for p in ((w1 / 2, z1), (w2 / 2, z2), (-w2 / 2, z2), (-w1 / 2, z1))]
    P = []
    for i in range(4):
        a, b, c = q[i - 1], q[i], q[(i + 1) % 4]
        p0, p1 = b + (a - b) / np.linalg.norm(a - b) * r, b + (c - b) / np.linalg.norm(c - b) * r
        P += [(1 - t) ** 2 * p0 + 2 * t * (1 - t) * b + t * t * p1 for t in np.linspace(0, 1, n)]
        prox = c + (b - c) / np.linalg.norm(b - c) * r  # lado reto cortado: senão a almofada fica com estrela
        P += [p1 + (prox - p1) * t for t in (.25, .5, .75)]
    return [tuple(p) for p in P]


def _macio(k, e=8):
    """1 no meio da almofada, 0 na beirada (k de -1 a 1)."""
    return np.sqrt(max(0, 1 - abs(k) ** e))


def cadeira_madeira():
    """A11: palito (Windsor). Arco vazado com sete palitos, assento cavado e pés torneados abertos."""
    m = Modelo("cadeira_madeira", DECO + "cadeira_madeira.glb", {"assento": ("#CF9763", 0.0, .5, "madeira_media"), "encosto": NOZ, "pes": NOZ})
    P = _contorno_assento(.45, .38, .22, -.20)
    camadas(m, "assento", P, [(.035, .455), (.018, .457), (.004, .472), (0, .482), (0, .492), (.004, .498), (.012, .50), (.045, .495), (.10, .4895), (.19, .4885)], lim=60, veio="z")
    incl = np.tan(np.radians(8))
    meia = [(.170, -.015), (.190, .14), (.202, .27), (.197, .365), (.172, .445), (.122, .505), (.062, .531), (0, .538)]
    arco2 = suave(meia + [(-x, y) for x, y in meia[-2::-1]], 3)
    z = lambda y: -.150 - max(y, 0) * incl
    m.tubo("encosto", [(p[0], .5 + p[1], z(p[1])) for p in arco2], .0135, lados=8, veio="y")
    ax, ay = np.array([p[0] for p in arco2]), np.array([p[1] for p in arco2])
    cima = ay > .25
    for i in range(-3, 4):
        xt = i * .054
        yt = np.interp(-xt, -ax[cima], ay[cima])
        xb = i * .046
        zb = -.158 + abs(i) * .002
        m.tubo("encosto", [(xb, .485, zb), (xb + (xt - xb) * .4, .5 + yt * .4, z(yt * .4) - .002), (xt, .5 + yt, z(yt))], [.0075, .0092, .0062], lados=6, veio="y")
    tor = [(0, .014), (.10, .016), (.30, .021), (.36, .0185), (.385, .0225), (.41, .0185), (.50, .0205), (.80, .0155), (1, .0135)]
    pes = {}
    for s in (-1, 1):
        for n, a, b in (("f", (s * .145, .475, .125), (s * .213, 0, .213)), ("t", (s * .135, .475, -.125), (s * .200, 0, -.218))):
            perna(m, "pes", a, b, tor, 8)
            pes[s, n] = lambda y, a=np.array(a), b=np.array(b): a + (b - a) * (a[1] - y) / a[1]
        p, q = pes[s, "f"](.20), pes[s, "t"](.20)
        m.tubo("pes", [p, p + (q - p) * .3, (p + q) / 2, p + (q - p) * .7, q], [.009, .0115, .0145, .0115, .009], lados=6, veio="z")
        pes[s, "m"] = (p + q) / 2
    p, q = pes[-1, "m"], pes[1, "m"]
    m.tubo("pes", [p, p + (q - p) * .3, (p + q) / 2, p + (q - p) * .7, q], [.009, .0115, .0145, .0115, .009], lados=6, veio="x")
    m.exportar()


def cadeira_colorida():
    """A12: lanchonete. Tubo cromado contínuo e dois estofados de vinil com vivo creme."""
    m = Modelo("cadeira_colorida", DECO + "cadeira_colorida.glb", {"assento": ("#D9512F", 0.0, .44, "couro"), "metal": CROMADO, "detalhe": ("#F8EEDC", 0.0, .4, None)})
    c = _contorno_assento(.44, .41, .225, -.185, .075)
    camadas(m, "assento", c, [(.02, .438), (.004, .442), (0, .452), (0, .478), (.006, .492), (.022, .4965), (.06, .4995), (.12, .50), (.18, .50)], lim=60)
    m.tubo("detalhe", [(x * 1.004, .486, z * 1.004) for x, z in c], .0055, lados=6, fechado=True)
    # encosto: almofada de dois gomos, inclinada, que abraça as costas
    incl = np.tan(np.radians(8))
    def enc(u, v, frente=True):
        k = u * 2 - 1
        y0, y1 = .752 + .035 * abs(k) ** 7, 1.045 - .075 * abs(k) ** 5
        x, y = k * .205, y0 + (y1 - y0) * v
        meio = -.176 - (y - .5) * incl + 1.1 * x * x
        d = _macio(k) * _macio(v * 2 - 1) * (.012 + .020 * abs(np.sin(v * 2 * np.pi)) ** .5) if frente else -_macio(k) * _macio(v * 2 - 1) * .016
        return x, y, meio + d
    m.grade("assento", enc, 12, 12, tras=lambda u, v: enc(u, v, False), lim=75)
    # tubo de trás: pé, sobe, volta em cima; o da frente entra por baixo do assento
    arco = curva([(-.205, 0, -.222), (-.192, .44, -.150), (-.188, .98, -.226), (.188, .98, -.226), (.192, .44, -.150), (.205, 0, -.222)], .08, 4)
    m.tubo("metal", arco, .0135, lados=8)
    for s in (-1, 1):
        m.tubo("metal", curva([(s * .205, 0, .218), (s * .19, .43, .172), (s * .19, .43, -.150)], .05, 4), .0135, lados=8)
        for z in (.218, -.222):
            m.cilindro("detalhe", .019, .018, (s * .205, 0, z), lados=8, ch=0, cor="#4A4543", tampas=(False, True))
    m.tubo("metal", [(-.196, .24, .192), (.196, .24, .192)], .009, lados=6)
    m.tubo("metal", [(-.196, .24, -.184), (.196, .24, -.184)], .009, lados=6)
    m.exportar()


def cadeira_fofa():
    """A13: estofada de bistrô. Encosto em gomos com topo redondo, assento gordo e pés cônicos."""
    m = Modelo("cadeira_fofa", DECO + "cadeira_fofa.glb", {"assento": ("#6F9A86", 0.0, .92, "tecido"), "encosto": ("#6F9A86", 0.0, .92, "tecido"), "pes": NOZ, "detalhe": LATAO})
    c = _contorno_assento(.47, .44, .235, -.20, .09)
    camadas(m, "assento", c, [(.03, .392), (.006, .398), (0, .415), (0, .462), (.008, .486), (.028, .4985), (.07, .50), (.14, .497), (.20, .496)], lim=70)
    incl = np.tan(np.radians(6))
    larg = lambda y: np.interp(y, [.44, .60, .80, 1.05], [.41, .435, .468, .474]) / 2
    alto = lambda k: 1.046 - .185 * abs(k) ** 2.6  # topo em arco
    def enc(u, v, frente=True):
        k = u * 2 - 1
        y = .44 + v * (alto(k) - .44)
        x = k * larg(y)
        meio = -.176 - (y - .5) * incl + .35 * x * x
        borda = _macio(k, 10) * (_macio(v * 2 - 1, 12) if v > .5 else 1)
        return x, y, meio + (borda * (.004 + .030 * abs(np.sin(u * 5 * np.pi)) ** .6) if frente else -borda * .018)
    m.grade("encosto", enc, 20, 8, tras=lambda u, v: enc(u, v, False), lim=75)
    borda = [enc(0, .06), enc(0, .5)] + [enc(u, 1) for u in np.linspace(0, 1, 15)] + [enc(1, .5), enc(1, .06)]
    m.tubo("detalhe", borda, .0062, lados=5)
    for s in (-1, 1):
        for a, b in (((s * .165, .40, .165), (s * .205, 0, .205)), ((s * .150, .40, -.150), (s * .195, 0, -.208))):
            perna(m, "pes", a, b, [(0, .022), (.30, .021), (.86, .0145)], 8)
            a, b = np.array(a), np.array(b)
            perna(m, "detalhe", a + (b - a) * .85, b, [(0, .0155), (1, .0125)], 8)
    m.exportar()


def _pe_chapa(m, comp, topo, pe, w1, w2, e=.010, **kw):
    """Pé de chapa em cantoneira: duas abas que afinam até o chão."""
    a, b = np.array(topo, float), np.array(pe, float)
    sx, sz = np.sign(b[0]), np.sign(b[2])
    S = []
    for k, w in ((0, w1), (.5, (w1 + w2) / 2 * .97), (1, w2)):
        o = a + (b - a) * k
        q = [(0, 0), (-w, 0), (-w, -e), (-e * 1.6, -e), (-e, -e * 1.6), (-e, -w), (0, -w)]
        S.append([o + [sx * x, 0, sz * z] for x, z in q])
    return m.loft(comp, S, lim=30, **kw)


def cadeira_aco():
    """A14: industrial de chapa, empilhável. Pés em cantoneira e encosto em arco com régua."""
    m = Modelo("cadeira_aco", DECO + "cadeira_aco.glb", {"pintura": ("#F2B33D", .15, .42, None), "atlas": ("#FFFFFF", 0.0, .7, None)})
    c = _contorno_assento(.40, .36, .215, -.175, .06)
    camadas(m, "pintura", c, [(.006, .415), (0, .417), (0, .448), (.004, .456), (.014, .46), (.034, .459), (.046, .453), (.12, .452), (.17, .452)], lim=34, tampas=(False, True))
    camadas(m, "pintura", c, [(.007, .444), (.007, .416)], tampas=(True, False), tom=.6)
    for k in range(6):  # furinhos de escorrer
        a = k * np.pi / 3
        m.cilindro("atlas", .0085, .0008, (np.cos(a) * .042, .452, .02 + np.sin(a) * .042), lados=8, ch=0, cor="#3A2E1E", tampas=(False, True))
    for s in (-1, 1):
        _pe_chapa(m, "pintura", (s * .178, .452, .194), (s * .215, .012, .235), .070, .038)
        _pe_chapa(m, "pintura", (s * .165, .452, -.156), (s * .213, .012, -.240), .070, .038)
        for z in (.222, -.227):
            m.caixa("atlas", (.044, .016, .044), base=(s * .198, 0, z), ch=.003, seg=1, cor=BORRACHA, fora=("y-",))
    for z1, y in ((.205, .30), (-.182, .30)):
        m.caixa("pintura", (.335, .030, .008), (0, y, z1), ch=.002, seg=1)
    incl = np.tan(np.radians(12))
    z = lambda y: -.150 - (y - .46) * incl
    pts = curva([(-.172, .43, -.148), (-.172, .845, z(.845)), (.172, .845, z(.845)), (.172, .43, -.148)], .11, 6)
    m.tubo("pintura", pts, .0135, lados=8)
    def regua(u, v):
        y = .455 + v * .385
        w = .125 + (.098 - .125) * v
        x = (u - .5) * w
        f = .008 if .3 < u < .7 else 0
        return x, y, z(y) + f + .004
    m.grade("pintura", regua, 6, 3, esp=.008, lim=32)
    m.exportar()


def cadeira_concha():
    """A15: concha única creme com pés palito e trama de arame."""
    m = Modelo("cadeira_concha", DECO + "cadeira_concha.glb", {"assento": ("#F3E6CF", 0.0, .42, None), "pes": ("#D09A66", 0.0, .5, "madeira_fina"), "estrutura": ("#2F2C2B", .3, .5, None)})
    secs = np.array([(.255, .418, .37, 0), (.238, .437, .41, .002), (.17, .456, .455, .010), (.02, .446, .475, .024), (-.10, .452, .475, .042), (-.160, .492, .47, .047), (-.190, .575, .455, .042), (-.213, .690, .415, .024),
                     (-.234, .790, .375, .012), (-.241, .826, .345, .004)])
    S = np.array(suave(secs, 2))
    # topo e frente redondos na largura
    def f(u, v):
        i = v * (len(S) - 1)
        s = S[min(int(round(i)), len(S) - 1)]
        k = (u - .5) * 2
        x = k * s[2] / 2
        sobe = s[3] * abs(k) ** 2.2
        alto = np.clip((s[1] - .47) / .10, 0, 1) if s[0] < 0 else 0  # do ombro pra cima a lateral vem pra frente
        fim = max(0, v - .72) / .28
        return x, s[1] + sobe * (1 - alto) - .040 * fim ** 2 * abs(k) ** 3, s[0] + sobe * 1.25 * alto + (0 if v > .15 else -.03 * abs(k) ** 3 * (1 - v / .15))
    m.grade("assento", f, 12, len(S) - 1, esp=-.012, lim=80)
    cant = {}
    for s in (-1, 1):
        for t in (-1, 1):
            a, b = (s * .13, .44, t * .115), (s * .207, 0, .215 if t > 0 else -.215)
            perna(m, "pes", a, b, [(0, .0165), (.25, .018), (.75, .0145), (1, .012)], 8)
            cant[s, t] = (np.array(a, float), np.array(b, float))
    pt = lambda s, t, y: cant[s, t][0] + (cant[s, t][1] - cant[s, t][0]) * (.44 - y) / .44
    for a, b in (((-1, 1), (1, 1)), ((-1, -1), (1, -1)), ((-1, -1), (-1, 1)), ((1, -1), (1, 1))):
        m.tubo("estrutura", [pt(*a, .14), pt(*b, .37)], .005, lados=5)
        m.tubo("estrutura", [pt(*a, .37), pt(*b, .14)], .005, lados=5)
    for s in (-1, 1):
        m.caixa("estrutura", (.03, .014, .26), (s * .125, .430, 0), ch=.003, seg=1)
    m.exportar()


def cadeira_plastico():
    """A16: a cadeira de boteco. Peça única de plástico com o encosto de ripas vazadas."""
    m = Modelo("cadeira_plastico", DECO + "cadeira_plastico.glb", {"assento": ("#C93F2C", 0.0, .4, None), "detalhe": ("#FFF6E8", 0.0, .45, None)})
    c = _contorno_assento(.44, .39, .225, -.185, .06)
    camadas(m, "assento", c, [(.004, .392), (0, .394), (0, .428), (.006, .443), (.020, .4495), (.05, .446), (.12, .442), (.18, .442)], lim=50, tampas=(False, True))
    camadas(m, "assento", c, [(.007, .436), (.007, .393)], tampas=(True, False), tom=.6)
    for x in (-.075, 0, .075):
        m.caixa("detalhe", (.010, .0015, .16), (x, .4425, .01), ch=0, cor="#5A1D12")
    for s in (-1, 1):
        _pe_chapa(m, "assento", (s * .212, .430, .212), (s * .222, 0, .250), .066, .042, .012)
        _pe_chapa(m, "assento", (s * .188, .430, -.172), (s * .222, 0, -.250), .066, .042, .012)
    incl = np.tan(np.radians(12))
    def dobra(x, y):  # encosto inclinado e curvo na largura
        return x, y, -.168 - (y - .45) * incl + .55 * x * x
    # moldura em arco + ripas verticais: cada uma é uma tira de chapa curva
    def tira(x0a, x1a, y0, y1, n=5, nx=1):
        """x0a/x1a: função da altura (0 a 1) pra esquerda e direita da tira."""
        def g(u, v):
            y = y0 + (y1 - y0) * v
            return dobra(x0a(v) + (x1a(v) - x0a(v)) * u, y)
        m.grade("assento", g, nx, n, esp=.013, lim=40)
    W = lambda v: .188 + .012 * np.sin(v * np.pi)
    tira(lambda v: -W(v), lambda v: -W(v) + .045, .42, .765)
    tira(lambda v: W(v) - .045, lambda v: W(v), .42, .765)
    for k in range(4):
        x = (-.096 + k * .064)
        tira(lambda v, x=x: x - .019, lambda v, x=x: x + .019, .50, .765, 4)
    m.grade("assento", lambda u, v: dobra((u - .5) * .376, .765 + v * (.073 - .05 * abs(u * 2 - 1) ** 3)), 12, 2, esp=.013, lim=40)
    m.grade("assento", lambda u, v: dobra((u - .5) * .30, .455 + v * .05), 6, 1, esp=.013, lim=40)
    p = dobra(0, .800)
    m.cilindro("detalhe", .030, .005, (0, .800, p[2] - .001), lados=16, ch=.002, seg=1, eixo="z")
    m.exportar()


# --- banquetas e sofá -----------------------------------------------------------------
def banqueta():
    """A17a: giratória de balcão. Assento de vinil com cinta cromada e encosto baixo em arco."""
    m = Modelo("banqueta", DECO + "banqueta.glb", {"assento": ("#2F7B86", 0.0, .36, "couro"), "metal": CROMADO})
    e = elipse(.40, .40, 24)
    camadas(m, "assento", e, [(.0, .688), (-.004, .70), (-.004, .722), (.004, .738), (.024, .749), (.07, .75), (.13, .747), (.17, .746)], tampas=(False, True), lim=70)
    m.torno("metal", [(.0, .655), (.19, .655), (.206, .660), (.206, .667), (.201, .669), (.201, .674), (.206, .676), (.206, .686), (.196, .690)], lados=24, lim=34)
    m.torno("metal", [(.275, 0), (.28, .006), (.276, .013), (.20, .024), (.10, .038), (.058, .056), (.040, .085), (.0325, .11), (.0325, .58), (.042, .60), (.08, .655)], lados=20, lim=40)
    m.tubo("metal", [(np.cos(t) * .205, .28, np.sin(t) * .205) for t in np.arange(20) * 2 * np.pi / 20], .013, lados=8, fechado=True)
    for k in range(4):
        a = np.radians(45 + 90 * k)
        m.tubo("metal", [(np.cos(a) * .025, .28, np.sin(a) * .025), (np.cos(a) * .205, .28, np.sin(a) * .205)], .0095, lados=6)
    def enc(u, v, frente=True):
        k, t = u * 2 - 1, np.radians(-90 + (u - .5) * 128)
        y0, y1 = .965 + .03 * abs(k) ** 6, 1.12 - .045 * abs(k) ** 5
        r = .246 + _macio(k) * _macio(v * 2 - 1) * (-.022 if frente else .016)
        return np.cos(t) * r, y0 + (y1 - y0) * v, np.sin(t) * r
    m.grade("assento", enc, 14, 7, tras=lambda u, v: enc(u, v, False), lim=75)
    for s in (-1, 1):
        a = np.radians(-90 + s * 40)
        c, z = np.cos(a), np.sin(a)
        m.tubo("metal", curva([(c * .15, .665, z * .15), (c * .262, .69, z * .262), (c * .268, 1.04, z * .268)], .04, 4), .011, lados=8)
    m.exportar()


def banqueta_aco():
    """A17b: industrial sem encosto, chapa petróleo e assento de madeira."""
    m = Modelo("banqueta_aco", DECO + "banqueta_aco.glb", {"pintura": (PETROLEO, .15, .42, None), "assento": ("#C98E5B", 0.0, .5, "madeira_nos")})
    c = contorno(.33, .33, .055, 5)
    camadas(m, "assento", c, [(.006, .722), (0, .727), (0, .742), (.004, .748), (.010, .75), (.05, .7475), (.12, .7465)], tampas=(False, True), lim=50, veio="x")
    camadas(m, "pintura", contorno(.322, .322, .05, 5), [(.002, .672), (0, .674), (0, .716), (.006, .7225), (.02, .7225)], tampas=(True, False), lim=34)
    for sx in (-1, 1):
        for sz in (-1, 1):
            _pe_chapa(m, "pintura", (sx * .150, .715, sz * .150), (sx * .22, 0, sz * .22), .060, .036)
    d = lambda y: .150 + (.22 - .150) * (1 - y / .715) - .006
    for s in (-1, 1):
        w = d(.24)
        m.caixa("pintura", (w * 2 - .03, .032, .010), (0, .24, s * w), ch=.003, seg=1)
        w = d(.33)
        m.caixa("pintura", (.010, .032, w * 2 - .03), (s * w, .33, 0), ch=.003, seg=1)
    for g in (1, -1):
        w = d(.52) - .01
        m.tubo("pintura", [(-w, .52, -w * g), (w, .52, w * g)], .010, lados=6, achata=.5)
    m.exportar()


def booth():
    """Sofá de lanchonete: encosto alto em gomos, assento com vivo e base com faixa cromada."""
    m = Modelo("booth", DECO + "booth.glb", {"assento": ("#D9512F", 0.0, .48, "couro"), "pintura": ("#F3E2C7", 0.0, .45, None), "metal": CROMADO, "atlas": ("#FFFFFF", 0.0, .6, None)})
    m.caixa("atlas", (1.12, .09, .52), base=(0, 0, .02), ch=.004, seg=1, cor=CAFE, fora=("y-",))
    m.caixa("pintura", (1.18, .235, .60), base=(0, .085, .02), ch=.012)
    m.caixa("metal", (1.186, .024, .606), (0, .150, .02), ch=.006, seg=1)
    def ass(u, v, frente=True):
        k, w = u * 2 - 1, v * 2 - 1
        x, z = k * .585, .328 - .03 * abs(k) ** 14 - v * .47
        if not frente:
            return x, .322, z
        return x, .335 + _macio(k, 18) * (_macio(w, 10) if w < 0 else 1) * (.085 + .030 * abs(np.sin(u * 2 * np.pi)) ** .4), z
    m.grade("assento", ass, 24, 8, tras=lambda u, v: ass(u, v, False), lim=75)
    incl = np.tan(np.radians(5))
    def enc(u, v, frente=True):
        k = u * 2 - 1
        x, y = k * .582, .40 + v * .825
        z = -.225 - (y - .45) * incl
        return x, y, z + (_macio(k, 24) * (_macio(v * 2 - 1, 14) if v > .5 else 1) * (.022 + .034 * abs(np.sin(u * 8 * np.pi)) ** .55) if frente else -.02)
    m.grade("assento", enc, 40, 6, tras=lambda u, v: enc(u, v, False), lim=75)
    m.caixa("pintura", (1.18, 1.16, .045), base=(0, .085, -.305), ch=.010)
    # arremate de cima, arredondado
    m.perfil("pintura", [(-.332, 1.215), (-.215, 1.215), (-.208, 1.23), (-.215, 1.262), (-.24, 1.275), (-.31, 1.275), (-.328, 1.262)], 1.20, ch=0, lim=50)
    m.perfil("metal", [(-.21, 1.222), (-.2045, 1.226), (-.2045, 1.238), (-.21, 1.242)], 1.202, ch=0)
    for s in (-1, 1):  # laterais
        m.perfil("pintura", [(-.328, .085), (.30, .085), (.31, .10), (.31, .36), (.25, .40), (-.10, .46), (-.17, .60), (-.20, 1.22), (-.328, 1.22)], .022, x=s * .589, ch=.006, seg=1)
    m.exportar()


# --- mesas de turma e salão VIP -------------------------------------------------------
VINHO = ("#7A1F35", 0.0, .85, "tecido")


def mesa_familia():
    """Mesa de família: tampo mel comprido, saia com filete e quatro pés torneados."""
    m = Modelo("mesa_familia", DECO + "mesa_familia.glb", {"tampo": MEL, "pes": ("#EFDFC4", 0.0, .5, None), "detalhe": LATAO})
    tampo(m, contorno(2.00, 1.00, .10, 7), .76, .046, cima=.010, baixo=(.020, .016), veio="x")
    for s in (-1, 1):
        m.caixa("pes", (1.62, .085, .026), (0, .672, s * .375), ch=.005, seg=1)
        m.caixa("pes", (.026, .085, .70), (s * .845, .672, 0), ch=.005, seg=1)
        m.caixa("detalhe", (1.60, .007, .004), (0, .650, s * .389), ch=0)
        for t in (-1, 1):
            m.torno("pes", [(.0, 0), (.030, 0), (.034, .010), (.034, .030), (.024, .045), (.028, .085), (.040, .20), (.046, .34), (.042, .45), (.030, .515), (.030, .53),
                            (.046, .545), (.046, .560), (.034, .572), (.050, .60), (.052, .716)], (s * .845, 0, t * .375), lados=14, lim=50)
    m.exportar()


def mesa_grande():
    """Mesa de banquete: tampo de nogueira com faixa clara no meio e dois cavaletes ligados por travessa."""
    m = Modelo("mesa_grande", DECO + "mesa_grande.glb", {"tampo": ("#8A5836", 0.0, .42, "madeira_larga"), "pes": ("#3A3A3D", .35, .45, None), "detalhe": ("#E2B277", 0.0, .5, "madeira_fina")})
    tampo(m, contorno(2.60, 1.05, .12, 7), .76, .050, cima=.010, baixo=(.022, .018), veio="x")
    m.caixa("detalhe", (2.36, .003, .20), (0, .7605, 0), ch=.001, seg=1, veio="x", fora=("y-",))
    for s in (-1, 1):
        x = s * .92
        for t in (-1, 1):
            m.tubo("pes", curva([(x, .705, t * .12), (x, .40, t * .16), (x, .012, t * .40)], .16, 5), .030, lados=10)
            m.cilindro("pes", .040, .016, (x, 0, t * .40), lados=12, ch=.004, seg=1, tampas=(False, True))
        m.caixa("pes", (.10, .022, .78), (x, .700, 0), ch=.005, seg=1)
        m.tubo("pes", [(x, .30, -.205), (x, .30, .205)], .018, lados=8)
    m.tubo("detalhe", [(-.92, .30, 0), (.92, .30, 0)], .028, lados=10, veio="x")
    for s in (-1, 1):
        m.cilindro("pes", .036, .05, (s * .92 - .025, .30, 0), eixo="x", lados=12, ch=.004, seg=1)
    m.exportar()


def mesa_vip():
    """Mesa VIP: oval de mármore claro, cinta e anéis dourados sobre dois pés de taça escuros."""
    m = Modelo("mesa_vip", DECO + "mesa_vip.glb", {"tampo": ("#F0E9E0", 0.0, .22, "marmore"), "detalhe": LATAO, "pes": ("#2E2430", .1, .3, None)})
    e = elipse(1.90, 1.10, 48, 2.4)
    camadas(m, "tampo", e, [(.010, .742), (.004, .748), (.002, .755), (.012, .762)], tampas=(False, True), lim=30)
    camadas(m, "detalhe", e, [(.06, .700), (.012, .700), (.002, .706), (0, .714), (.006, .722), (0, .730), (-.002, .742), (.004, .750), (.012, .750)], tampas=(True, False), lim=50)
    miolo = elipse(1.46, .70, 44, 2.4)
    m.tubo("detalhe", [(x, .7615, z) for x, z in miolo], .0045, lados=5, fechado=True, achata=.5)
    for s in (-1, 1):
        b = (s * .46, 0, 0)
        m.torno("detalhe", [(0, 0), (.255, 0), (.260, .008), (.256, .024), (.235, .032)], b, lados=28, lim=40)
        m.torno("pes", [(.235, .030), (.20, .050), (.11, .085), (.066, .14), (.052, .22), (.050, .34)], b, lados=24, lim=60)
        m.torno("detalhe", [(.050, .335), (.074, .345), (.080, .362), (.074, .380), (.050, .390)], b, lados=20, lim=60)
        m.torno("pes", [(.050, .385), (.056, .46), (.085, .57), (.145, .66), (.205, .702)], b, lados=24, lim=60)
    m.exportar()


def cadeira_vip():
    """Cadeira VIP: veludo vinho com capitonê, moldura dourada com coroa e pés dourados."""
    m = Modelo("cadeira_vip", DECO + "cadeira_vip.glb", {"assento": VINHO, "encosto": VINHO, "detalhe": LATAO, "pes": LATAO})
    c = _contorno_assento(.50, .46, .245, -.205, .10)
    camadas(m, "assento", c, [(.02, .418), (.004, .424), (0, .440), (0, .470), (.008, .490), (.028, .500), (.07, .503), (.14, .500), (.20, .498)], lim=70)
    camadas(m, "detalhe", c, [(.012, .384), (-.004, .388), (-.006, .404), (-.002, .420), (.010, .424)], tampas=(True, False), lim=50)
    incl = np.tan(np.radians(7))
    larg = lambda y: np.interp(y, [.46, .62, .90, 1.16], [.40, .44, .48, .44]) / 2
    alto = lambda k: 1.165 - .16 * abs(k) ** 2.4
    botoes = [(u, v) for v, us in ((.34, (.3, .7)), (.56, (.5, .16, .84)), (.78, (.3, .7))) for u in us]
    def enc(u, v, frente=True):
        k = u * 2 - 1
        y = .46 + v * (alto(k) - .46)
        x = k * larg(y)
        meio = -.182 - (y - .5) * incl + .30 * x * x
        borda = _macio(k, 10) * _macio(v * 2 - 1, 12)
        fundo = sum(np.exp(-(((u - a) * .46) ** 2 + ((v - b) * .68) ** 2) / .0016) for a, b in botoes)
        return x, y, meio + (borda * (.040 - .026 * min(fundo, 1)) if frente else -borda * .020)
    m.grade("encosto", enc, 22, 20, tras=lambda u, v: enc(u, v, False), lim=75)
    for u, v in botoes:
        x, y, z = enc(u, v)
        m.cilindro("detalhe", .0095, .006, (x, y, z - .001), lados=8, ch=.002, seg=1, eixo="z", tampas=(False, True))
    aro = [enc(0, v) for v in (.0, .25, .5, .75)] + [enc(u, 1) for u in np.linspace(0, 1, 19)] + [enc(1, v) for v in (.75, .5, .25, .0)]
    m.tubo("detalhe", aro, .0135, lados=8)
    x, y, z = enc(.5, 1)  # coroinha no alto do encosto
    m.prisma("detalhe", [(-.055, 0), (.055, 0), (.066, -.062), (.030, -.034), (0, -.078), (-.030, -.034), (-.066, -.062)], .014, (0, y - .002, z - .007), eixo="z", ch=.003, seg=1)
    for dx, dy in ((-.066, .066), (0, .082), (.066, .066)):
        m.torno("detalhe", [(0, -.010), (.009, -.004), (.009, .004), (0, .010)], (dx, y + dy, z), lados=8, lim=60)
    for s in (-1, 1):
        for a, b in (((s * .185, .392, .185), (s * .215, 0, .220)), ((s * .165, .392, -.160), (s * .205, 0, -.225))):
            perna(m, "pes", a, b, [(0, .026), (.12, .028), (.30, .020), (.80, .012), (.92, .017), (1, .013)], 10)
    m.exportar()


TODOS = [mesa, mesa_quadrada, mesa_madeira, mesa_vidro, mesa_retangular, mesa_oval, mesa_losango, mesa_bistro, mesa_alta,
         cadeira_madeira, cadeira_colorida, cadeira_fofa, cadeira_aco, cadeira_concha, cadeira_plastico, banqueta, banqueta_aco, booth,
         mesa_familia, mesa_grande, mesa_vip, cadeira_vip]
if __name__ == "__main__":
    for f in TODOS:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
