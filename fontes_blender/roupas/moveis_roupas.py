"""Móveis da loja de roupas: nogueira, latão, sálvia (`pintura`) e rosé (`detalhe`), com o friso de arcos da marca. Medidas e
vagas são de data/varejo/moveis_roupas.json. Uso: /opt/bpyenv/bin/python fontes_blender/roupas/moveis_roupas.py [ids...]"""
import json, pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "geek"))
import numpy as np
from moveis_base import movel_de, cx, placa, ret2 as ret, chapa, disco, etiqueta, cano, prateleira
from base import RAIZ, contorno, curva, giro
from acessorios import saco, move
from pecas_oficina import deitada, estrela
from acessorios import oval

LOJA = "assets/modelos/loja/roupas/"
PECAS = json.load(open(RAIZ / "data/varejo/moveis_roupas.json"))["pecas"]
CREME, ESCURO, OURO, ROSE, SALVIA, NOGUEIRA, VINHO = "#F6EEDF", "#33302F", "#E2B54A", "#D99A93", "#7FA287", "#7A5238", "#7C2F45"
ACAB = {"madeira": ("#A9764F", 0.0, .5, "madeira_media"), "tampo": ("#A9764F", 0.0, .4, "madeira_larga"), "metal": ("#D9B05C", .55, .32, None),
        "estrutura": ("#4A3A33", .1, .55, None), "pintura": (SALVIA, 0.0, .5, None), "detalhe": ("#F3E9DD", 0.0, .55, None), "visor": ("#CFDDE2", .55, .12, None),
        "vidro": ("#E4F1F2", 0.0, .1, None)}
FEITOS = {}
movel = movel_de(LOJA, PECAS, ACAB, FEITOS)
vagas = lambda id: PECAS[id]["expo"]["vagas"]


def arcos(m, x0, x1, y0, y1, z, n, comp="detalhe", lado=1, **kw):
    """O friso da marca: uma fila de arquinhos."""
    w = (x1 - x0) / n
    for k in range(n):
        c, r = x0 + w * (k + .5), w * .40
        t = np.radians(np.linspace(0, 180, 7))
        chapa(m, comp, [(c - r, y0), (c + r, y0)] + [(c + r * np.cos(a), y1 - r + r * np.sin(a)) for a in t], z, lado, **kw)


def cabide(m, comp, x, y, z, h, r=.012, **kw):
    """O cabide da marca em arame: gancho e os dois ombros."""
    P = [(-.13, .86), (-.10, .97), (.03, 1.0), (.10, .90), (.02, .78), (0, .62)]
    cano(m, comp, curva([(x + a * h, y + b * h, z) for a, b in P], .05 * h, 2), r, 6, **kw)
    cano(m, comp, curva([(x, y + .64 * h, z), (x + .74 * h, y + .16 * h, z), (x + .66 * h, y, z), (x - .66 * h, y, z), (x - .74 * h, y + .16 * h, z), (x, y + .64 * h, z)], .05 * h, 2), r, 6, **kw)


def pe_palito(m, x, z, h, r=.018, abre=.0):
    m.torno("madeira", [(r * .62, 0), (r, h)], (x, 0, z), lados=8, lim=60)
    m.torno("metal", [(r * .66, 0), (r * .74, h * .25)], (x, 0, z), lados=8, lim=60)


# --- expositores -----------------------------------------------------------------------------------
@movel(1250)
def arara_parede(m):
    y = vagas("arara_parede")[0][1] + .022
    cx(m, "pintura", (-.76, .76), (.12, 1.56), (-.215, -.190), ch=0)
    for k in range(4):  # painel almofadado
        x = -.57 + .38 * k
        m.moldura("pintura", (.30, .98), (.27, .95), .012, (x, .86, -.186), ch=0, eixo="z", tom=.82)
    for s in (-1, 1):
        cx(m, "madeira", sorted((s * .755, s * .800)), (0, 1.60), (-.225, .20), ch=.008)
    cx(m, "madeira", (-.76, .76), (0, .12), (-.215, .185), ch=.005)
    arcos(m, -.74, .74, .018, .095, .1862, 14, "detalhe")
    cano(m, "metal", [(-.755, y, .02), (.755, y, .02)], .0145, 7)
    for s in (-1, 1):
        m.cilindro("metal", .030, .010, (s * .750 - .005, y, .02), "x", lados=10, ch=0)
    # prateleira do alto com caixas de chapéu
    prateleira(m, (-.80, .80), 1.60, (-.225, .19), [-.55, -.18, .18, .55], esp=.030)
    m.cilindro("detalhe", .115, .105, (-.56, 1.60, -.02), lados=16, ch=.004, seg=1)
    m.cilindro("pintura", .121, .035, (-.56, 1.690, -.02), lados=16, ch=.004, seg=1)
    m.cilindro("atlas", .095, .085, (-.25, 1.60, 0), lados=14, ch=.004, seg=1, cor=ROSE)
    m.cilindro("detalhe", .100, .030, (-.25, 1.672, 0), lados=14, ch=.004, seg=1)
    for k, (h, c) in enumerate(((.045, "pintura"), (.042, "detalhe"), (.040, "atlas"))):  # tricôs dobrados
        yy = 1.601 + .047 * k
        m.caixa(c, (.27 - .01 * k, h, .22), base=(.40, yy, -.01), ch=.014, seg=1, **({"cor": ROSE} if c == "atlas" else {}))


@movel(950)
def arara_redonda(m):
    y = vagas("arara_redonda")[0][1] + .022
    cano(m, "metal", [(x, y, z) for x, z in contorno(.76, .76, .20, 5)], .0145, 7, fechado=True)
    m.torno("metal", [(.018, .05), (.018, y)], lados=8)
    for a in (0, 90):
        c, s = np.cos(np.radians(a)), np.sin(np.radians(a))
        cano(m, "metal", [(-.38 * c, y, -.38 * s), (.38 * c, y, .38 * s)], .010, 6)
    m.torno("madeira", [(.30, 0), (.315, .012), (.315, .040), (.29, .055), (0, .055)], lados=20, lim=40)
    m.torno("pintura", [(.24, .0552), (.21, .0558)], lados=20)
    # mesinha do alto com o cabide da marca
    m.cilindro("madeira", .20, .022, (0, y + .012, 0), lados=20, ch=.005, seg=1)
    placa(m, "pintura", oval(.20, .072, 16, 0, 1.212, 2.6), -.008, .008, ch=.003)
    for l in (1, -1):
        chapa(m, "detalhe", estrela(.024, .5, 5, 0, 1.212), l * .0086, l)
        for s in (-1, 1):
            disco(m, "detalhe", .008, s * .055, 1.212, l * .0086, 7, l)


@movel(1250)
def gaveteiro_intima(m):
    """Cômoda de lojinha: em cima o tabuleiro com divisórias, na frente o degrau baixo."""
    # fundo alto e degrau da frente (os tabuleiros são abertos: base nas alturas .80 e .56)
    cx(m, "madeira", (-.70, .70), (.10, .795), (-.30, .02), ch=.008)
    cx(m, "madeira", (-.70, .70), (.10, .555), (.02, .30), ch=.008)
    for s in (-1, 1):
        for z in (-.25, .25):
            pe_palito(m, s * .62, z, .10, .026)
    for y, z0, z1 in ((.80, -.29, .035), (.56, .035, .29)):
        cx(m, "detalhe", (-.68, .68), (y - .004, y), (z0 + .008, z1 - .006), ch=0)
        cx(m, "madeira", (-.70, .70), (y - .01, y + .040), (z1 - .012, z1), ch=.004)
        for x in (-.325, 0, .325):
            cx(m, "metal", (x - .004, x + .004), (y, y + .075), (z0 + .010, z1 - .014), ch=0, fora=("y-",))
        for x in (-.488, -.162, .162, .488):
            etiqueta(m, x, y + .008, z1 + .0008, w=.08, h=.024)
        for s in (-1, 1):
            cx(m, "madeira", sorted((s * .686, s * .700)), (y - .01, y + .085), (z0 + .004, z1), ch=.004)
    cx(m, "pintura", (-.70, .70), (.78, .95), (-.30, -.282), ch=.004)
    arcos(m, -.68, .68, .815, .935, -.2814, 16)
    for k in range(4):  # gavetas da frente
        x = -.488 + .3253 * k
        for y0, y1 in ((.125, .325), (.340, .535)):
            cx(m, "pintura", (x - .152, x + .152), (y0, y1), (.296, .306), ch=.004)
            m.caixa("metal", (.080, .012, .012), (x, (y0 + y1) / 2 + .02, .304), ch=0)
    move(m, 0, (0, 0, -.004), esc=.99)


@movel(900)
def nicho_bolsas(m):
    cx(m, "pintura", (-.77, .77), (.05, 1.68), (-.198, -.180), ch=0)
    for x in (-.785, -.25, .25, .785):
        cx(m, "madeira", (x - .013, x + .013), (0, 1.70), (-.195, .185), ch=.004)
    for a, b in ((-.772, -.263), (-.237, .237), (.263, .772)):
        c = (a + b) / 2
        for y in (1.22, .66, .10):
            cx(m, "madeira", (a, b), (y - .026, y), (-.180, .180), ch=0)
            cx(m, "metal", (a, b), (y - .030, y + .006), (.180, .190), ch=0)
            etiqueta(m, c, y - .022, .1908, w=.08, h=.022)
            # arco claro no fundo de cada nicho
            t = np.radians(np.linspace(0, 180, 11))
            chapa(m, "detalhe", [(c - .19, y), (c + .19, y)] + [(c + .19 * np.cos(q), y + .26 + .19 * np.sin(q)) for q in t], -.1792)
    cx(m, "madeira", (-.80, .80), (1.665, 1.70), (-.20, .195), ch=.006)
    cx(m, "estrutura", (-.77, .77), (0, .075), (-.17, .15), ch=0, fora=("y-", "y+"))
    placa(m, "pintura", ret((-.36, .36), (1.695, 1.750), .02, 2), -.10, -.075, ch=.003)
    for x in (-.24, -.12, 0, .12, .24):
        disco(m, "detalhe", .010, x, 1.7225, -.0744, 8)


@movel(900)
def arara_luxo(m):
    y = vagas("arara_luxo")[0][1] + .022
    m.prisma("madeira", contorno(1.50, .50, .10, 4), .050, (0, .0, 0), ch=.010, seg=1, veio="x")
    m.prisma("atlas", contorno(1.40, .40, .07, 4), .006, (0, .050, 0), ch=0, cor=VINHO)
    P = curva([(-.66, .05, 0), (-.66, y + .19, 0), (.66, y + .19, 0), (.66, .05, 0)], .18, 5)
    cano(m, "metal", P, .020, 8)
    cano(m, "metal", [(-.66, y, 0), (.66, y, 0)], .0145, 7)
    for s in (-1, 1):
        m.torno("metal", [(.045, .050), (.040, .066), (.022, .076)], (s * .66, 0, 0), lados=12, lim=40)
        m.torno("metal", [(0, -.026), (.026, 0), (0, .026)], (s * .66, y, 0), lados=8, lim=60)
    # brasão: leque de arco e pérola
    for k, a in enumerate(np.radians((40, 65, 90, 115, 140))):
        cano(m, "metal", [(.0, y + .020, 0), (.15 * np.cos(a), y + .165 * np.sin(a) + .012, 0)], .006, 5)
        m.torno("detalhe", [(0, -.014), (.012, -.006), (.012, .006), (0, .014)], (.15 * np.cos(a), y + .165 * np.sin(a) + .012, 0), lados=7, lim=60)


@movel(950)
def manequim_luxo(m):
    """Busto de costura de pé: some dentro da roupa, com a tampa de latão no pescoço."""
    m.torno("madeira", [(.255, 0), (.270, .012), (.270, .035), (.23, .055), (.06, .070), (.030, .095), (0, .095)], lados=22, lim=45)
    m.torno("metal", [(.2712, .016), (.2712, .031)], lados=22)
    m.torno("madeira", [(.020, .09), (.020, .60), (.034, .66), (.018, .72), (.018, .84)], lados=10, lim=50)
    def anel(y, a, b, n=14, p=2.3):
        t = np.arange(n) * 2 * np.pi / n
        return [(a * np.sign(np.cos(k)) * abs(np.cos(k)) ** (2 / p), y, b * np.sign(np.sin(k)) * abs(np.sin(k)) ** (2 / p)) for k in t]
    corpo = [(.820, .020, .020), (.830, .092, .050), (.900, .114, .062), (1.000, .100, .056), (1.055, .098, .050), (1.160, .124, .058), (1.225, .096, .044), (1.262, .088, .036), (1.285, .050, .036), (1.330, .042, .038), (1.385, .040, .037)]
    m.loft("detalhe", [anel(y, a, b) for y, a, b in corpo], (True, False), lim=70, uv="cilindro")
    m.torno("metal", [(.046, 1.380), (.050, 1.388), (.050, 1.402), (.040, 1.412), (.012, 1.422), (.010, 1.440), (.020, 1.456), (.016, 1.474), (0, 1.480)], lados=14, lim=50)
    # fita métrica pendurada no pescoço
    cano(m, "metal", [(0, 1.476, 0), (0, 1.520, 0)], .006, 6)
    m.torno("atlas", [(0, 1.512), (.016, 1.528), (.016, 1.540), (0, 1.556)], lados=8, lim=60, cor="#F7F2EA")


@movel(900)
def vitrine_joias(m):
    cx(m, "madeira", (-.60, .60), (.10, .70), (-.25, .2435), ch=.008, seg=1)
    for s in (-1, 1):
        for z in (-.20, .20):
            pe_palito(m, s * .53, z, .10, .026)
    for k in range(3):
        x = -.385 + .385 * k
        cx(m, "pintura", (x - .180, x + .180), (.15, .64), (.242, .2485), ch=0, fora=("z-",))
        m.moldura("metal", (.30, .40), (.286, .386), .003, (x, .395, .2485), ch=0, eixo="z")
        disco(m, "metal", .018, x, .395, .2492, 10)
    cx(m, "atlas", (-.585, .585), (.700, .740), (-.235, .235), ch=.006, cor=VINHO)
    a, b, y0, y1 = .588, .240, .700, .985
    for sx in (-1, 1):
        for sz in (-1, 1):
            cx(m, "metal", (sx * .590 - .008, sx * .590 + .008), (.70, .985), (sz * .240 - .008, sz * .240 + .008), ch=0, fora=("y-", "y+"))
    m.moldura("metal", (1.2, .50), (1.168, .468), .016, (0, .984, 0), ch=.003, seg=1)
    V = [(-a, y0, b), (a, y0, b), (a, y1, b), (-a, y1, b), (-a, y0, -b), (a, y0, -b), (a, y1, -b), (-a, y1, -b)]
    m.malha("vidro", V, [(0, 1, 2, 3), (1, 5, 6, 2), (4, 0, 3, 7), (3, 2, 6, 7)], lim=20, faz_sombra=False)
    for x in (-.398, -.133, .133, .398):
        etiqueta(m, x, .712, .2358, w=.070, h=.020)
    for s in (-1, 1):  # luzinhas embutidas
        cx(m, "atlas", (s * .29 - .20, s * .29 + .20), (.966, .974), (-.225, -.205), ch=0, cor="#FFF0C8")


@movel(1650)
def balcao_roupas(m):
    m.prisma("tampo", contorno(2.1, .8, .09, 5), .040, (0, .660, 0), ch=.010, seg=2, veio="x")
    cx(m, "estrutura", (-.96, .96), (0, .06), (-.30, .30), ch=0, fora=("y-", "y+"))
    m.prisma("pintura", [(x, z + .255) for x, z in contorno(2.00, .19, (.09, .01, .01, .09), 4)], .600, (0, .06, 0), ch=0, fora=("y+",))
    for a, b in ((-1.00, -.975), (.975, 1.00)):
        cx(m, "madeira", (a, b), (.06, .660), (-.350, .18), ch=0)
    cx(m, "madeira", (-.975, .975), (.06, .09), (-.345, .17), ch=0)
    z = .3508
    for k in range(20):  # ripado curto entre os arcos
        x = -.88 + .0926 * k
        cx(m, "pintura", (x - .030, x + .030), (.10, .63), (.349, .358), ch=0, fora=("z-", "y-"), tom=1.06)
    for x in (-.60, 0, .60):  # três arcos com o fundo claro
        t = np.radians(np.linspace(0, 180, 11))
        chapa(m, "detalhe", [(x - .20, .10), (x + .20, .10)] + [(x + .20 * np.cos(q), .40 + .20 * np.sin(q)) for q in t], z + .0082)
        cano(m, "metal", [(x - .20, .10, z + .008), (x - .20, .40, z + .008)] + [(x - .20 * np.cos(q), .40 + .20 * np.sin(q), z + .008) for q in t] + [(x + .20, .10, z + .008)], .007, 5)
    move_z = z + .0090
    # o cabide no meio, laço e botão dos lados
    cabide(m, "metal", 0, .22, z + .013, .21, .0075)
    for s in (-1, 1):
        chapa(m, "atlas", [(-.60, .36), (-.60 + s * .105, .43), (-.60 + s * .115, .29)], move_z, cor=ROSE)
        chapa(m, "atlas", [(-.60, .355), (-.60 + s * .040, .345), (-.60 + s * .085, .17), (-.60 + s * .045, .155)], move_z, cor=ROSE)
    disco(m, "atlas", .026, -.60, .36, move_z + .0006, 10, cor=VINHO)
    disco(m, "atlas", .115, .60, .34, move_z, 18, cor=ROSE)
    disco(m, "atlas", .085, .60, .34, move_z + .0006, 16, cor="#E9B7AF")
    for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        disco(m, "atlas", .016, .60 + a * .030, .34 + b * .030, move_z + .0012, 8, cor=VINHO)
    # lado de quem atende
    cx(m, "madeira", (-.975, .30), (.36, .382), (-.335, .16), ch=.004)
    for y in ((.11, .355), (.375, .625)):
        cx(m, "madeira", (.32, .970), y, (-.362, -.335), ch=.006)
        cx(m, "metal", (.54, .75), (y[1] - .060, y[1] - .042), (-.380, -.362), ch=.004)


# --- decoração ---------------------------------------------------------------------------------------
def arco_pts(w, h, y0, n=12):
    r = w / 2
    return [(-r, y0), (r, y0)] + [(r * np.cos(t), y0 + h - r + r * np.sin(t)) for t in np.linspace(0, np.pi, n)]


@movel(1250)
def espelho_triplo(m):
    """Três folhas em arco: a do meio de frente, as do lado um pouco fechadas."""
    def folha(w, h):
        ini = len(m.pecas)
        fora, dentro = arco_pts(w, h, .10), arco_pts(w - .09, h - .09, .145)
        placa(m, "madeira", fora, -.022, .010, ch=.006)
        cano(m, "metal", [(x, y, .012) for x, y in dentro], .008, 5, fechado=True)
        chapa(m, "pintura", dentro, -.0226, -1)  # as costas aparecem na vitrine
        chapa(m, "detalhe", arco_pts(w - .20, h - .20, .20), -.0232, -1)
        chapa(m, "visor", dentro, .0112)
        chapa(m, "atlas", [(-w * .22, .55), (-w * .10, .55), (w * .12, 1.15), (0, 1.15)], .0118, cor="#EAF3F5")
        chapa(m, "atlas", [(-w * .04, .55), (w * .0, .55), (w * .22, 1.15), (w * .18, 1.15)], .0118, cor="#EAF3F5")
        return ini
    i = folha(.66, 1.74)
    move(m, i, (0, 0, -.225))
    for s in (-1, 1):
        i = folha(.46, 1.52)
        move(m, i, (s * .23, 0, 0))
        move(m, i, (0, 0, 0), (0, -s * 32, 0))
        move(m, i, (s * .335, 0, -.215))
    for x, z in ((-.29, -.24), (.29, -.24), (-.66, .03), (.66, .03)):
        cx(m, "metal", (x - .020, x + .020), (0, .11), (z - .020, z + .020), ch=.004)
    m.caixa("madeira", (.66, .050, .07), (0, .025, -.235), ch=.008, seg=1)


@movel(850)
def poltrona_prova(m):
    """Poltrona concha de veludo rosé."""
    n = 15
    def casca(u, v, e=0.0):  # u: volta (de braço a braço), v: altura
        a = np.radians(-118 + 236 * u)
        k = np.cos(a) * .5 + .5
        alto = .53 + .30 * k ** 1.4
        r = .335 + .055 * v - e
        return r * 1.05 * np.sin(a), .22 + (alto - .22) * v, -r * .98 * np.cos(a) + .0
    m.grade("atlas", lambda u, v: casca(1 - u, v), n, 3, esp=.050, lim=75, cor=ROSE)
    for k in range(1, 8):  # gomos
        u = k / 8
        m.tubo("atlas", [np.array(casca(u, v, .054)) for v in (.25, .6, .97)], .006, 4, cor="#B9766F")
    m.torno("atlas", [(.30, .20), (.325, .25), (.325, .36), (.29, .405), (.18, .42), (0, .42)], (0, 0, .015), lados=18, lim=60, cor=ROSE)
    m.torno("atlas", [(.31, .395), (.30, .412)], (0, 0, .015), lados=18, cor="#B9766F")
    m.cilindro("estrutura", .30, .04, (0, .175, 0), lados=16, ch=0)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.torno("metal", [(.012, 0), (.020, .20)], (sx * .22, 0, sz * .22), lados=7, lim=60)
    m.caixa("pintura", (.30, .27, .09), (.05, .555, -.135), ch=.040, seg=2, rot=(-16, 0, 10))


@movel(400)
def tapete_oval(m):
    f = lambda w, d, n=30: [(w / 2 * np.cos(t), d / 2 * np.sin(t)) for t in np.arange(n) * 2 * np.pi / n]
    m.prisma("detalhe", f(2.4, 1.6), .014, (0, 0, 0), ch=.004, seg=1, fora=("y-",))
    deitada(m, "pintura", f(2.20, 1.42), .0146)
    deitada(m, "detalhe", f(2.06, 1.29), .0152)
    deitada(m, "atlas", f(1.98, 1.22), .0158, cor="#EBC7BF")
    for k in range(14):  # pétalas em volta do meio
        a = k * 2 * np.pi / 14
        c = np.array([np.cos(a), np.sin(a)])
        t = np.array([-c[1], c[0]])
        e = np.array([1.0, .62])
        P = [tuple((c * r + t * w) * e) for r, w in ((.26, 0), (.46, .065), (.68, .085), (.84, 0), (.68, -.085), (.46, -.065))]
        deitada(m, "detalhe" if k % 2 else "pintura", P, .0164)
    deitada(m, "atlas", f(.40, .25, 18), .0164, cor=ROSE)


@movel(1400)
def vaso_costela(m):
    """Costela-de-adão num cesto com pés."""
    m.torno("detalhe", [(.17, .06), (.215, .16), (.225, .30), (.205, .36), (.190, .36), (.18, .31), (0, .31)], lados=16, lim=50)
    for y, r in ((.13, .204), (.23, .224), (.33, .219)):
        m.torno("atlas", [(r, y), (r * 1.022, y + .012), (r, y + .024)], lados=16, cor="#C79A63", lim=60)
    m.torno("atlas", [(.183, .322), (0, .330)], lados=12, cor="#5A4030")
    for a in np.radians((30, 150, 270)):
        m.torno("madeira", [(.013, 0), (.019, .10)], (.13 * np.cos(a), 0, .13 * np.sin(a)), lados=6, lim=60)
    r = np.random.default_rng(5)
    # meia folha: contorno com os recortes
    MEIA = [(0, 0), (.10, -.10), (.24, -.10), (.36, .02), (.22, .10), (.42, .12), (.44, .26), (.22, .26), (.41, .32), (.37, .48), (.18, .42), (.31, .54), (.22, .70), (.10, .60), (.12, .82), (0, 1.0)]
    for k in range(9):
        a = np.radians(k * 137.5)
        alto = (1.17, .98, 1.05, .80, .90, .70, .74, .60, 1.10)[k]
        abre = (.05, .14, .13, .19, .18, .22, .20, .22, .04)[k]
        pe = np.array([.05 * np.cos(a), .33, .05 * np.sin(a)])
        q = np.array([abre * np.cos(a), alto, abre * np.sin(a)])
        m.tubo("atlas", curva([pe, (pe + q) / 2 + [-.03 * np.cos(a), .06, -.03 * np.sin(a)], q], .10, 2), .007, 5, cor="#4F7F43")
        L = (.24, .26, .24, .25, .24, .21, .21, .19, .22)[k]
        d = np.array([np.cos(a), -.55 if k % 3 else -.20, np.sin(a)])
        d /= np.linalg.norm(d)
        l = np.array([-np.sin(a), 0, np.cos(a)])
        nr = np.cross(l, d)
        nr *= np.sign(nr[1])
        cor = ("#4E8F4A", "#5FA357", "#3F7D45")[k % 3]
        for s in (-1, 1):
            P = [q + d * (y * L - .02) + l * (s * x * L) + nr * (abs(x) * L * .30 - y * y * L * .18) for x, y in MEIA]
            c = q + d * (.35 * L) - nr * (.02 * L)
            ids = list(range(len(P)))
            F = [(ids[i], ids[i + 1], len(P)) for i in range(len(P) - 1)]
            vira = np.dot(np.cross(P[2] - P[1], c - P[1]), nr) < 0
            Q = P + [c]
            m.malha("atlas", Q + [p - nr * .002 for p in Q], [f[::-1] if vira else f for f in F] + [tuple(i + len(Q) for i in (f if vira else f[::-1])) for f in F], cor=cor, lim=50, tom=1.0 if s > 0 else .93)
    move(m, 0, (0, 0, -.016))


@movel(300)
def quadro_moda(m):
    m.moldura("metal", (.90, 1.20), (.850, 1.150), .040, (0, .60, -.020), ch=.006, seg=1, eixo="z")
    cx(m, "estrutura", (-.43, .43), (.02, 1.18), (-.028, -.018), ch=0)
    H = lambda pts, c, k: chapa(m, "atlas", pts, -.014 + k * .0008, cor=c)
    H([(-.427, .023), (.427, .023), (.427, 1.177), (-.427, 1.177)], "#F6E7DD", 0)
    H([(x, y + .10) for x, y in arco_pts(.60, .92, 0)], "#E9B7AF", 1)
    disco(m, "atlas", .10, .20, .86, -.014 + 2 * .0008, 16, cor="#F6E7DD")
    # croqui: mulher de chapelão e vestido
    H([(-.055, .62), (.055, .62), (.25, .13), (.10, .10), (-.08, .115), (-.22, .10)], SALVIA, 3)
    H([(.02, .60), (.055, .62), (.25, .13), (.13, .105)], "#6A8E74", 4)
    H([(-.055, .62), (.055, .62), (.085, .76), (.035, .80), (-.035, .80), (-.085, .76)], SALVIA, 3)
    H([(-.055, .605), (.055, .605), (.055, .635), (-.055, .635)], VINHO, 4)
    H([(-.022, .79), (.022, .79), (.018, .86), (-.018, .86)], "#8E5A3C", 3)
    H([(-.080, .765), (-.062, .775), (-.13, .60), (-.050, .60), (-.050, .585), (-.155, .585)], "#8E5A3C", 5)
    H([(.080, .765), (.062, .775), (.155, .64), (.235, .72), (.245, .71), (.160, .612)], "#8E5A3C", 5)
    H(oval(.105, .125, 14, 0, .895), "#8E5A3C", 4)
    H([(-.052, .86), (-.060, .92), (0, .955), (.060, .92), (.052, .86), (.040, .915), (-.030, .925)], ESCURO, 5)
    H([(-.018, .862), (0, .857), (.018, .862), (0, .848)], VINHO, 5)
    H([(x * np.cos(.2) - (y - .945) * np.sin(.2), .945 + x * np.sin(.2) + (y - .945) * np.cos(.2)) for x, y in oval(.34, .070, 18, 0, .945)], CREME, 6)
    H([(-.070, .940), (.062, .968), (.040, 1.030), (-.060, 1.010)], CREME, 7)
    H([(-.072, .942), (.063, .969), (.060, .988), (-.071, .962)], VINHO, 8)
    H(ret((-.30, .30), (.045, .075), .005, 1), VINHO, 3)


@movel(950, alcance=.1)
def neon_cabide(m):
    """Neon do cabide com um coração."""
    placa(m, "estrutura", oval(1.18, .68, 22, 0, .35, 2.8), -.040, -.022, ch=.004)
    cabide(m, "atlas", 0, .115, 0, .50, .013, cor="#FFD9A8")
    c = [(16 * np.sin(t) ** 3, 13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t)) for t in np.arange(16) * np.pi / 8]
    cano(m, "atlas", [(x * .0042, .225 + y * .0042, 0) for x, y in c], .009, 5, fechado=True, cor="#FF8FA0")
    for s in (-1, 1):
        cano(m, "atlas", [(s * .47 + x, .50 + y, 0) for x, y in estrela(.055, .42, 4)], .007, 5, fechado=True, cor="#BFF2D2")
        for x in (.20, .42):
            m.cilindro("metal", .010, .030, (s * x, .35, -.030), "z", lados=6, ch=0)


@movel(1200, alcance=.3)
def letreiro_roupas(m):
    """Placa sálvia de cantos redondos com o cabide de latão na ponta."""
    placa(m, "metal", ret((-2.06, 2.50), (.07, .73), .20, 6), -.066, .022, ch=.010)
    placa(m, "pintura", ret((-2.02, 2.46), (.11, .69), .17, 6), -.060, .038, ch=0)
    for x in (-1.2, .4, 1.8):
        cx(m, "metal", (x - .04, x + .04), (.20, .60), (-.074, -.058), ch=0)
    m.cilindro("detalhe", .395, .108, (-2.08, .40, -.070), "z", lados=28, ch=.010, seg=1)
    t = np.arange(28) * 2 * np.pi / 28
    cano(m, "metal", [(-2.08 + .345 * np.cos(a), .40 + .345 * np.sin(a), .040) for a in t], .010, 5, fechado=True)
    cabide(m, "atlas", -2.08, .235, .052, .38, .018, cor=VINHO)


if __name__ == "__main__":
    for i in sys.argv[1:] or FEITOS:
        try:
            FEITOS[i]()
        except Exception:
            import traceback
            q = traceback.format_exc().splitlines()
            print("!!!", i, q[-1], "|", [x.strip() for x in q if "moveis_roupas.py" in x][-1])
