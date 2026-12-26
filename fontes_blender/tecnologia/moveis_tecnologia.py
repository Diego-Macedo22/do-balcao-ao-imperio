"""Móveis da loja de tecnologia: branco, grafite, roxo (`pintura`) e filetes de luz ciano (`detalhe`). Medidas e vagas são de
data/varejo/moveis_tecnologia.json. Os móveis divididos com outro ramo (gôndola, estante...) saem do molde de esportes nas
cores daqui, na pasta deste ramo. Uso: /opt/bpyenv/bin/python fontes_blender/tecnologia/moveis_tecnologia.py [ids...]"""
import json
from kit import *  # noqa: F403
import moveis as esp  # os de esportes: ferramentas e móveis divididos
from produtos import anel, jogo_na_tela, monitor, paisagem, raio, rato, teclado

PASTA = "assets/modelos/loja/tecnologia/"
DADOS = json.load(open(RAIZ / "data/varejo/moveis_tecnologia.json"))
PECAS = DADOS["pecas"]
ACAB = {"madeira": ("#EDEAE3", 0.0, .5, None), "tampo": ("#F4F2EC", 0.0, .4, None), "metal": ("#4A505C", .35, .42, None), "estrutura": ("#2C303A", .2, .5, None),
        "pintura": ("#6A4BD8", 0.0, .45, None), "detalhe": ("#35D0E2", 0.0, .45, None), "vidro": ("#CFEAF2", 0.0, .1, None), "visor": ("#C9DDE6", .55, .12, None),
        "luz": ("#FFF1D2", 0.0, .5, None)}
FEITOS = {}
cano, etiqueta, prateleira, placa, ret = esp.cano, esp.etiqueta, esp.prateleira, esp.placa, esp.ret


def movel(teto, tam=None, **op):
    def deco(f):
        def faz():
            id = f.__name__
            m = Tec(id, PASTA + id + ".glb", ACAB, sombra=op.get("sombra", .5), alcance=op.get("alcance", .22), chao=op.get("chao", True))
            m.alfa["vidro"] = .3
            f(m)
            tri = m.exportar()
            P = np.concatenate([p["P"] for p in m.pecas])
            a, b = P.min(0), P.max(0)
            t = PECAS[id]["tamanho"] if id in PECAS else tam
            fora = [round(float(x), 3) for x in (b[0] - t[0] / 2, -t[0] / 2 - a[0], b[1] - t[1], -a[1], b[2] - t[2] / 2, -t[2] / 2 - a[2]) if x > .004]
            if tri > teto or fora:
                print(f"   !!! teto {teto}, sai da medida {t}: {fora}")
        FEITOS[f.__name__] = faz
        return f
    return deco


def vagas(id):
    return PECAS[id]["expo"]["vagas"]


def xs(id):
    return sorted({v[0] for v in vagas(id)})


def luz(m, x, y, z):
    """Filete de luz ciano, na frente."""
    cx(m, "detalhe", x, y, z, ch=0)


def testeira(m, w, y, z0, z1, simbolo):
    """Placa roxa no alto do móvel, com o filete embaixo e o símbolo do que se vende."""
    placa(m, "pintura", ret((-w, w), y, .03, 2), z0, z1, ch=.005)
    luz(m, (-w + .02, w - .02), (y[0] - .014, y[0]), (z0 + .01, z1 - .004))
    simbolo(m, (y[0] + y[1]) / 2, z1 + .001, (y[1] - y[0]) * .36)


# --- símbolos (y do meio, z, meia altura) ---------------------------------------------------------------
def s_raio(m, y, z, r):
    raio(m, 0, y, r * 2.2, z, BRANCO)


def s_controle(m, y, z, r):
    ch_frente(m, "atlas", (-r * 1.7, r * 1.7), (y - r * .8, y + r * .8), z, BRANCO, r=r * .7)
    ch_frente(m, "atlas", (-r * 1.25, -r * .35), (y - r * .15, y + r * .15), z + .001, GRAFITE)
    ch_frente(m, "atlas", (-r * .95, -r * .65), (y - r * .45, y + r * .45), z + .001, GRAFITE)
    for a, b, c in ((.5, .15, VERMELHO), (1.05, -.15, CIANO)):
        poli(m, "atlas", bola(r * .24, r * a, y + r * b, 8), z + .001, c)


def s_celular(m, y, z, r):
    ch_frente(m, "atlas", (-r * .6, r * .6), (y - r, y + r), z, BRANCO, r=r * .2)
    ch_frente(m, "atlas", (-r * .45, r * .45), (y - r * .65, y + r * .75), z + .001, TELA)


def s_tela(m, y, z, r):
    ch_frente(m, "atlas", (-r * 1.4, r * 1.4), (y - r * .6, y + r), z, BRANCO, r=r * .15)
    ch_frente(m, "atlas", (-r * 1.2, r * 1.2), (y - r * .42, y + r * .82), z + .001, TELA)
    ch_frente(m, "atlas", (-r * .6, r * .6), (y - r, y - r * .82), z, BRANCO)


def s_caixa(m, y, z, r):
    ch_frente(m, "atlas", (-r, r), (y - r, y + r), z, "#E3B98A", r=r * .1)
    ch_frente(m, "atlas", (-r * .22, r * .22), (y, y + r), z + .001, BRANCO)


# --- exposição --------------------------------------------------------------------------------------------
@movel(1100)
def mesa_demonstracao(m):
    m.prisma("tampo", contorno(1.9, .70, .07, 3), .040, (0, .580, 0), ch=.010, seg=2)
    luz(m, (-.86, .86), (.566, .580), (.318, .330))
    cx(m, "estrutura", (-.90, .90), (.520, .580), (-.31, .318), ch=0, fora=("y+",))
    for s in (-1, 1):  # pés em chapa inteira, com o raio
        cx(m, "pintura", (s * .78 - .035, s * .78 + .035), (.0, .530), (-.29, .29), ch=.012, seg=2)
        cx(m, "madeira", (min(s * .30, s * .74), max(s * .30, s * .74)), (.10, .125), (-.25, .25), ch=.004)
    cx(m, "madeira", (-.30, .30), (0, .530), (-.27, .27), ch=.010)
    raio(m, 0, .27, .30, .2712, comp="pintura")
    # a tela de demonstração, sempre ligada
    cx(m, "estrutura", (-.12, .12), (.620, .634), (-.25, -.09), ch=.004)
    cx(m, "estrutura", (-.02, .02), (.630, .74), (-.20, -.17), ch=.004)
    monitor(m, .56, .345, .705, jogo_na_tela, "estrutura", .012, .012, -.155)
    for x in xs("mesa_demonstracao"):  # base de cada aparelho
        m.prisma("atlas", contorno(.52, .40, .04, 2), .004, (x, .6185, .04), ch=0, cor="#DAD6EE", fora=("y-",))
        etiqueta(m, x, .590, .3512, w=.09, h=.022)


@movel(900)
def parede_telas(m):
    cx(m, "estrutura", (-.98, .98), (.06, 1.44), (-.198, -.160), ch=0)
    for y0, y1 in ((.10, .70), (.76, 1.38)):  # painéis claros atrás das telas
        cx(m, "madeira", (-.95, .95), (y0, y1), (-.162, -.150), ch=.004)
    for s in (-1, 1):
        cx(m, "metal", (s * .985 - .015, s * .985 + .015), (0, 1.46), (-.20, -.10), ch=.005)
    for y in (1.02, .42):
        prateleira(m, (-.968, .968), y, (-.150, .180), xs("parede_telas"), beira="pintura")
        luz(m, (-.95, .95), (y - .052, y - .040), (-.146, -.120))
    cx(m, "madeira", (-1, 1), (0, .09), (-.20, .19), ch=.010)
    luz(m, (-.96, .96), (.066, .076), (.188, .1935))
    testeira(m, 1.0, (1.43, 1.6), -.20, -.09, s_tela)


@movel(900)
def mostrador_celulares(m):
    cx(m, "estrutura", (-.60, .60), (0, .05), (-.23, .23), ch=0, fora=("y-", "y+"))
    cx(m, "madeira", (-.65, .65), (.045, .330), (-.275, .275), ch=.014, seg=2)
    ch_frente(m, "pintura", (-.58, .58), (.095, .285), .2756, r=.02)
    luz(m, (-.62, .62), (.312, .322), (.272, .2768))
    s_celular(m, .19, .2766, .070)
    cx(m, "atlas", (-.635, .635), (.330, .360), (-.262, .262), ch=.004, cor="#22283A")
    for sx in (-1, 1):
        for sz in (-1, 1):
            cx(m, "metal", (sx * .636 - .010, sx * .636 + .010), (.330, .940), (sz * .262 - .010, sz * .262 + .010), ch=0, fora=("y-", "y+"))
    m.moldura("metal", (1.3, .55), (1.256, .506), .020, (0, .930, 0), ch=.004, seg=1)
    luz(m, (-.62, .62), (.922, .930), (.236, .250))
    a, b, y0, y1 = .636, .264, .360, .938
    V = [(-a, y0, b), (a, y0, b), (a, y1, b), (-a, y1, b), (-a, y0, -b), (a, y0, -b), (a, y1, -b), (-a, y1, -b)]
    m.malha("vidro", V, [(0, 1, 2, 3), (1, 5, 6, 2), (4, 0, 3, 7), (3, 2, 6, 7), (5, 4, 7, 6)], lim=20, faz_sombra=False)
    cx(m, "vidro", (-.625, .625), (.608, .618), (-.20, .16), ch=0, faz_sombra=False)
    cx(m, "detalhe", (-.626, .626), (.606, .619), (.158, .166), ch=0)
    for x in xs("mostrador_celulares"):  # tapetinho de cada aparelho
        ch_topo(m, "atlas", (x - .10, x + .10), (-.06, .14), .3606, "#3A3F55", r=.02)
    ch_frente(m, "pintura", (-.58, .58), (.095, .285), -.2756, r=.02, lado=-1)  # quem passa por trás também vê a marca
    luz(m, (-.62, .62), (.312, .322), (-.2768, -.272))


@movel(1300)
def painel_acessorios(m):
    placa(m, "madeira", ret((-.68, .68), (.18, 1.45), .035, 2), -.118, -.096, ch=.005)
    for s in (-1, 1):
        cx(m, "metal", (s * .665 - .018, s * .665 + .018), (.03, 1.5), (-.150, -.116), ch=.005)
        cx(m, "metal", (s * .665 - .024, s * .665 + .024), (0, .035), (-.150, .150), ch=.007)
    cx(m, "pintura", (-.70, .70), (.035, .150), (-.150, .020), ch=.010)
    luz(m, (-.66, .66), (.128, .138), (.018, .0225))
    for i, y in enumerate((1.02, .62, .22)):  # faixas de cor marcam cada fileira
        ch_frente(m, "atlas", (-.64, .64), (y + .06, y + .34), -.0954, ("#E4DEF8", "#D9F3F7", "#E4DEF8")[i], r=.02)
    testeira(m, .70, (1.412, 1.5), -.150, -.080, s_raio)
    for x, y, z, _ in vagas("painel_acessorios"):
        cano(m, "metal", [(x, y - .010, -.096), (x, y - .010, .136), (x, y + .008, .148)], .0050, 4)
        etiqueta(m, x, y + .004, .1492, w=.056, h=.022)


@movel(900)
def estante_jogos(m):
    cx(m, "estrutura", (-.72, .72), (.02, 1.36), (-.172, -.150), ch=0)
    for s in (-1, 1):
        cx(m, "madeira", (s * .735 - .015, s * .735 + .015), (0, 1.38), (-.175, .165), ch=.005)
        luz(m, (s * .735 - .004, s * .735 + .004), (.03, 1.34), (.164, .1705))
    cx(m, "madeira", (-.72, .72), (0, .06), (-.17, .150), ch=.004)
    for x in xs("estante_jogos"):
        etiqueta(m, x, .020, .1512)
    for y in (1.06, .72, .38):
        prateleira(m, (-.72, .72), y, (-.150, .140), xs("estante_jogos"), beira="pintura", comp="madeira")
    for k, c in enumerate((ROSA, AMARELO, VERDE, CIANO)):  # um fundo de cor por fileira
        y = (1.06, .72, .38, .06)[k]
        ch_frente(m, "atlas", (-.71, .71), (y + .02, y + .27), -.1494, ("#4B2C6E", "#5A4A1E", "#1F4D3A", "#1C4660")[k])
    testeira(m, .75, (1.352, 1.5), -.175, .100, s_controle)


@movel(900)
def prateleira_caixas(m):
    cx(m, "estrutura", (-.82, .82), (.03, 1.38), (-.198, -.175), ch=0)
    for s in (-1, 1):
        cx(m, "metal", (s * .835 - .015, s * .835 + .015), (0, 1.40), (-.20, .185), ch=.005)
    cx(m, "madeira", (-.82, .82), (0, .08), (-.19, .175), ch=.006)
    luz(m, (-.80, .80), (.054, .064), (.173, .1785))
    for y in (.98, .52):
        prateleira(m, (-.82, .82), y, (-.175, .165), xs("prateleira_caixas"), beira="pintura")
        ch_frente(m, "atlas", (-.80, .80), (y + .02, y + .32), -.1744, "#DAD6EE")
    ch_frente(m, "atlas", (-.80, .80), (.10, .42), -.1744, "#DAD6EE")
    testeira(m, .85, (1.36, 1.5), -.20, .060, s_caixa)


@movel(900)
def totem_console(m):
    m.prisma("estrutura", contorno(1.0, .50, .08, 3), .045, (0, 0, 0), ch=.008, seg=1)
    cx(m, "madeira", (-.42, .42), (.040, .590), (-.20, .16), ch=.020, seg=2)
    ch_frente(m, "pintura", (-.36, .36), (.10, .53), .1606, r=.03)
    s_controle(m, .315, .1616, .115)
    m.prisma("tampo", [(x, z + .010) for x, z in contorno(.94, .46, .06, 3)], .032, (0, .588, 0), ch=.008, seg=1)
    luz(m, (-.42, .42), (.574, .588), (.160, .190))
    # a TV do totem, com o jogo rodando
    cx(m, "estrutura", (-.05, .05), (.60, .98), (-.235, -.205), ch=.004)
    monitor(m, .92, .56, .890, jogo_na_tela, "estrutura", .02, .018, -.180)
    luz(m, (-.40, .40), (.874, .886), (-.200, -.184))
    # dois controles presos no balcão
    for s in (-1, 1):
        redonda(m, "pintura", .13, .022, .075, .025, (s * .37, .620, .155), ch=.006, cs=2)
        for d, c in ((-.030, PRETO), (.030, AMARELO)):
            poli_topo(m, "atlas", bola(.013, s * .37 + d, .155, 8), .6426, c)


# --- caixa e teste ------------------------------------------------------------------------------------------
@movel(900)
def balcao_tecnologia(m):
    m.prisma("tampo", contorno(2.1, .8, .07, 4), .040, (0, .660, 0), ch=.010, seg=2)
    cx(m, "estrutura", (-.98, .98), (0, .075), (-.30, .310), ch=0, fora=("y-", "y+"))
    m.prisma("madeira", [(x, z + .285) for x, z in contorno(2.02, .13, (.06, .01, .01, .06), 3)], .585, (0, .075, 0), ch=0, fora=("y+",))
    for a, b in ((-1.01, -.98), (.98, 1.01), (.31, .335)):
        cx(m, "madeira", (a, b), (.075, .660), (-.350, .225), ch=.005 if abs(a) > .5 else 0)
    cx(m, "madeira", (-.98, .98), (.075, .105), (-.345, .225), ch=0)
    luz(m, (-.94, .94), (.632, .644), (.345, .3560))
    luz(m, (-.94, .94), (.090, .102), (.345, .3560))
    # frente: painel roxo com circuito e o raio
    ch_frente(m, "pintura", (-.90, .90), (.145, .600), .3510, r=.04)
    for y, x0, x1, d in ((.23, -.86, -.26, .05), (.33, -.86, -.36, -.0), (.43, -.86, -.26, -.05), (.23, .86, .26, .05), (.33, .86, .36, 0), (.43, .86, .26, -.05)):
        k = np.sign(x0)
        ch_frente(m, "detalhe", (min(x0, x1), max(x0, x1)), (y - .006, y + .006), .3520)
        poli(m, "detalhe", bola(.017, x0, y, 8), .3525)
        if d:
            q = x1 - k * .09
            poli(m, "detalhe", [(x1, y - .006), (x1, y + .006), (q, y + d + .006), (q, y + d - .006)], .3520)
    poli(m, "atlas", bola(.135, 0, .335, 20), .3530, BRANCO)
    raio(m, 0, .335, .200, .3540, comp="pintura")
    # lado de quem atende
    cx(m, "madeira", (-.98, .31), (.36, .382), (-.335, .220), ch=.004)
    for y in ((.11, .355), (.375, .625)):
        cx(m, "madeira", (.34, .975), y, (-.362, -.335), ch=.006)
        cx(m, "metal", (.55, .76), (y[1] - .060, y[1] - .042), (-.380, -.362), ch=.004)


@movel(2200)
def mesa_gamer(m):
    m.prisma("estrutura", contorno(1.6, .78, .06, 3), .036, (0, .590, 0), ch=.008, seg=1)
    luz(m, (-.76, .76), (.596, .610), (.384, .3955))
    for s in (-1, 1):  # pés em Z
        m.perfil("pintura", [(-.34, 0), (.34, 0), (.34, .05), (-.16, .54), (.30, .54), (.30, .592), (-.34, .592), (-.34, .54), (.12, .05), (-.34, .05)][::-1], .055, x=s * .68, ch=.006, seg=1)
    cx(m, "metal", (-.66, .66), (.30, .34), (-.12, -.08), ch=.004)
    ch_topo(m, "atlas", (-.52, .28), (-.02, .34), .6268, "#3B2E78", r=.03)  # mousepad que toma a mesa
    ch_topo(m, "atlas", (-.505, .265), (-.005, .325), .6272, "#23252D", r=.025)
    # tela larga, teclado, mouse, caixinhas e o computador aceso
    cx(m, "metal", (-.24, .0), (.626, .638), (-.32, -.14), ch=.004)
    cx(m, "metal", (-.14, -.10), (.63, .76), (-.26, -.23), ch=.004)
    _tela_larga(m)
    i = len(m.pecas)
    teclado(m, .36, .13, "estrutura", "pintura")
    move(m, i, (-.20, .628, .17))
    i = len(m.pecas)
    rato(m, .85)
    move(m, i, (.12, .628, .17), (0, 180, 0))
    for x in (-.62, .36):
        cx(m, "estrutura", (x - .05, x + .05), (.626, .80), (-.26, -.16), ch=.008)
        for y, r in ((.685, .034), (.762, .020)):
            poli(m, "detalhe", bola(r, x, y, 12), -.159)
            poli(m, "atlas", bola(r * .75, x, y, 12), -.158, PRETO)
    cx(m, "estrutura", (.48, .74), (.626, 1.06), (-.34, .16), ch=.012, seg=1)
    for k in range(3):
        anel(m, .61, .715 + k * .125, .1612, .052, "pintura" if k == 1 else "detalhe")
    # headset pendurado no canto da mesa
    a = np.linspace(-.2, np.pi + .2, 10)
    m.tubo("pintura", [(.60 + .075 * np.cos(t), .70 + .08 * np.sin(t), .27) for t in a], .010, 5)
    for s in (-1, 1):
        m.cilindro("detalhe", .034, .030, (.60 + s * .075 - .015, .665, .27), "x", lados=10, ch=.006, seg=1)
    # latinha
    m.cilindro("atlas", .024, .085, (-.68, .626, .10), lados=10, ch=.004, seg=1, cor=VERDE)


def _tela_larga(m):
    X, Y = monitor(m, .84, .37, .715, lambda *a: None, "estrutura", .012, .010, -.200)
    z = -.197
    paisagem(m, X, Y, z, 2)
    ch_frente(m, "atlas", (X[0] + .02, X[0] + .20), (Y[1] - .035, Y[1] - .018), z + .003, VERMELHO)
    ch_frente(m, "atlas", (X[1] - .14, X[1] - .02), (Y[1] - .035, Y[1] - .018), z + .003, AMARELO)
    i = len(m.pecas)  # um carrinho visto de trás
    ch_frente(m, "atlas", (-.13, .13), (0, .07), 0, VERMELHO, r=.02)
    poli(m, "atlas", [(-.09, .07), (.09, .07), (.065, .12), (-.065, .12)], 0, VERMELHO)
    poli(m, "atlas", [(-.07, .073), (.07, .073), (.052, .110), (-.052, .110)], .001, "#22283A")
    for s in (-1, 1):
        ch_frente(m, "atlas", (s * .10 - .022, s * .10 + .022), (-.02, .012), 0, PRETO)
        ch_frente(m, "atlas", (s * .09 - .022, s * .09 + .022), (.030, .048), .001, AMARELO)
    move(m, i, (-.02, Y[0] + .035, z + .004))


@movel(1500)
def fliperama(m):
    """Fliperama "JACARÉ": lateral recortada, tela acesa, dois manches e a fenda da ficha."""
    f = [(-.36, 0), (.30, 0), (.32, .50), (.39, .66), (.36, .72), (.10, .80), (.02, 1.28), (.20, 1.34), (.20, 1.58), (-.36, 1.58)]
    for s in (-1, 1):
        m.perfil("pintura", f, .030, x=s * .330, ch=.004, seg=1)
        L = [(s * .3458, y, z) for z, y in ((-.30, .10), (.10, .10), (-.05, .70), (-.05, 1.10), (-.30, 1.42))]
        m.malha("detalhe", L, [tuple(range(5))[::1 if s < 0 else -1]], faz_sombra=False)
        L = [(s * .3462, y, z) for z, y in ((-.24, .30), (.0, .30), (-.10, .56), (-.02, .56), (-.22, .90), (-.16, .64), (-.24, .64))]
        m.malha("atlas", L, [(0, 1, 2, 5, 6)[::1 if s < 0 else -1], (2, 3, 4, 5)[::1 if s < 0 else -1]], cor=AMARELO, faz_sombra=False)
    cx(m, "estrutura", (-.316, .316), (.02, .56), (-.34, .27), ch=0)
    cx(m, "estrutura", (-.316, .316), (.56, 1.56), (-.34, -.06), ch=0)
    # porta da ficha
    ch_frente(m, "atlas", (-.15, .15), (.12, .44), .2710, "#3D424C", r=.02)
    for x in (-.06, .06):
        ch_frente(m, "atlas", (x - .032, x + .032), (.30, .39), .2720, "#1A1C22", r=.008)
        ch_frente(m, "atlas", (x - .006, x + .006), (.325, .368), .2730, AMARELO)
    ch_frente(m, "atlas", (-.07, .07), (.17, .23), .2720, "#1A1C22", r=.006)
    # painel dos comandos: chapa inclinada
    P = [(-.316, .652, .382), (.316, .652, .382), (.316, .715, .352), (-.316, .715, .352), (.316, .790, .098), (-.316, .790, .098), (.316, .52, .30), (-.316, .52, .30)]
    m.malha("estrutura", P, [(0, 1, 2, 3), (3, 2, 4, 5), (7, 6, 1, 0)], lim=20)
    i = len(m.pecas)
    for s, c in ((-1, VERMELHO), (1, CIANO)):
        m.torno("atlas", [(.026, 0), (.008, .010), (.007, .060), (0, .060)], (s * .17 - .07, 0, 0), 10, cor=PRATA)
        m.torno("atlas", [(0, .050), (.022, .056), (.030, .074), (.022, .092), (0, .098)], (s * .17 - .07, 0, 0), 10, cor=c)
        for k, (x, z) in enumerate(((.0, -.03), (.055, -.045), (.0, .03), (.055, .015))):
            m.cilindro("atlas", .019, .012, (s * .17 + x, 0, z), lados=10, ch=.004, seg=1, cor=(c, AMARELO)[k % 2])
    move(m, i, (0, .754, .226), (16.4, 0, 0))
    # tela inclinada, com o jogo
    i = len(m.pecas)
    ch_frente(m, "atlas", (-.316, .316), (0, .50), 0, "#15161C")
    jogo_na_tela(m, (-.262, .262), (.035, .455), .002)
    move(m, i, (0, .795, .095), (-9.3, 0, 0))
    # letreiro aceso com o jacaré
    cx(m, "atlas", (-.316, .316), (1.345, 1.575), (-.06, .192), ch=0, cor="#2F8F5B")
    ch_frente(m, "atlas", (-.30, .30), (1.36, 1.56), .1930, "#8FE07A", r=.012)
    poli(m, "atlas", [(-.20, 1.42), (.16, 1.42), (.16, 1.455), (-.04, 1.47), (-.20, 1.47)], .1940, "#1F6B3E")
    poli(m, "atlas", [(-.20, 1.475), (-.04, 1.475), (.16, 1.46), (.16, 1.49), (.02, 1.51), (-.02, 1.535), (-.07, 1.535), (-.09, 1.51), (-.20, 1.505)], .1940, "#1F6B3E")
    for k in range(6):
        x = .0 + k * .026
        poli(m, "atlas", [(x - .009, 1.4585), (x + .009, 1.4585), (x, 1.474)], .1945, BRANCO)
    poli(m, "atlas", bola(.012, -.045, 1.518, 8), .1950, AMARELO)
    poli(m, "atlas", bola(.005, -.042, 1.518, 6), .1955, PRETO)
    cx(m, "atlas", (-.35, .35), (1.575, 1.6), (-.37, .21), ch=.004, cor=AMARELO)
    for s in (-1, 1):
        for z in (-.30, .24):
            m.cilindro("atlas", .020, .02, (s * .26, 0, z), lados=6, ch=0, cor=PRETO)


@movel(2200, tam=(1.8, 1.25, .8))
def bancada_servico(m):
    """Assistência técnica: a mesma pegada da bancada das outras lojas (tampo a 0,76 m; o minijogo usa o meio dele)."""
    cx(m, "tampo", (-.90, .90), (.705, .760), (-.34, .40), ch=.012, seg=2)
    luz(m, (-.86, .86), (.722, .734), (.398, .4012))
    ch_topo(m, "atlas", (-.46, .46), (-.17, .33), .7604, "#2C5E8C", r=.03)  # manta antiestática
    ch_topo(m, "atlas", (-.445, .445), (-.155, .315), .7608, "#3B7DB8", r=.025)
    for x in (-.82, .82):
        cx(m, "pintura", (x - .035, x + .035), (0, .705), (-.30, .36), ch=.012, seg=2)
    cx(m, "madeira", (-.785, .785), (.14, .165), (-.27, .33), ch=.005)
    cx(m, "estrutura", (.30, .76), (.190, .690), (-.25, .32), ch=.010)
    for k in range(3):
        cx(m, "madeira", (.33, .73), (.205 + k * .160, .350 + k * .160), (.318, .334), ch=.005)
        luz(m, (.46, .60), (.318 + k * .160, .328 + k * .160), (.333, .3375))
    # fila de consertos embaixo: gabinete, caixa de peças e um console velho
    cx(m, "atlas", (-.70, -.48), (.165, .560), (-.20, .24), ch=.010, cor=GRAFITE)
    for k in range(2):
        anel(m, -.59, .27 + k * .16, .2412, .055, "detalhe")
    cx(m, "atlas", (-.38, .16), (.165, .330), (-.18, .24), ch=.008, cor="#E3B98A")
    ch_frente(m, "atlas", (-.17, -.05), (.20, .29), .2412, BRANCO, r=.008)
    cx(m, "atlas", (-.30, .08), (.330, .390), (-.12, .20), ch=.012, cor="#B7A98F")
    ch_frente(m, "atlas", (-.26, -.10), (.350, .365), .2012, VERMELHO)
    # painel: gavetinhas de peças, ferramentas e o osciloscópio ligado
    cx(m, "pintura", (-.90, .90), (.760, 1.250), (-.395, -.355), ch=.010)
    cx(m, "madeira", (-.84, .84), (.815, 1.195), (-.356, -.344), ch=.004)
    luz(m, (-.84, .84), (1.205, 1.217), (-.356, -.350))
    cx(m, "estrutura", (-.80, -.36), (.830, 1.180), (-.346, -.270), ch=.006)
    cores = (CIANO, AMARELO, ROSA, "#8A6EEA", VERDE, LARANJA)
    for j in range(4):
        for i in range(4):
            x, y = -.780 + i * .101, .848 + j * .082
            ch_frente(m, "atlas", (x, x + .090), (y, y + .068), -.2692, cores[(i * 2 + j * 3) % 6], r=.008)
            ch_frente(m, "atlas", (x + .030, x + .060), (y + .040, y + .050), -.2684, BRANCO)
    z = -.342
    for x, c in ((-.27, VERMELHO), (-.20, AMARELO), (-.13, CIANO)):  # chaves de precisão
        cx(m, "atlas", (x - .013, x + .013), (.985, 1.120), (z, z + .024), ch=.004, cor=c)
        cx(m, "atlas", (x - .004, x + .004), (.860, .985), (z + .006, z + .014), ch=0, cor=PRATA)
    m.tubo("atlas", [(-.05, 1.13, z + .010), (-.03, .99, z + .010), (-.06, .87, z + .010)], .007, 5, cor=PRATA)  # pinça e alicate
    m.tubo("atlas", [(-.01, 1.13, z + .010), (-.03, .99, z + .010), (.00, .87, z + .010)], .007, 5, cor=PRATA)
    cx(m, "atlas", (.09, .47), (.850, 1.150), (-.346, -.250), ch=.012, cor="#D8D4C8")
    ch_frente(m, "atlas", (.11, .34), (.900, 1.130), -.2492, "#123A33", r=.012)
    t = np.linspace(.12, .33, 15)
    onda = [1.015 + .070 * np.sin((x - .12) * 60) for x in t]
    m.malha("detalhe", [(x, y + d, -.2484) for d in (-.006, .006) for x, y in zip(t, onda)], [(i, i + 1, 16 + i, 15 + i) for i in range(14)], faz_sombra=False)
    for k, c in enumerate((VERMELHO, AMARELO, PRETO)):
        m.cilindro("atlas", .020, .014, (.405, 1.090 - k * .075, -.250), "z", lados=10, ch=.003, seg=1, cor=c)
    # ferro de solda no suporte
    cx(m, "atlas", (.60, .74), (.760, .800), (-.28, -.12), ch=.008, cor="#2C5E8C")
    ch_topo(m, "atlas", (.685, .725), (-.24, -.16), .8005, AMARELO, r=.006)
    m.tubo("atlas", [(.63, .800, -.20), (.66, .900, -.24)], .014, 7, cor=LARANJA)
    m.tubo("atlas", [(.66, .900, -.24), (.675, .955, -.262)], .005, 5, cor=PRATA)
    # luminária de anel
    m.tubo("metal", [(.84, .76, -.30), (.84, 1.08, -.30), (.72, 1.20, -.20)], .010, 6)
    m.torno("estrutura", [(.050, -.012), (.078, -.012), (.078, .012), (.050, .012), (.050, -.012)], (.67, 1.19, -.16), 16)
    m.torno("atlas", [(.074, -.0125), (.054, -.0125)], (.67, 1.19, -.16), 16, cor="#FFF1C2")


# --- identidade -------------------------------------------------------------------------------------------------
@movel(1500)
def robo_lata(m):
    m.torno("estrutura", [(.24, 0), (.25, .012), (.24, .050), (0, .052)], lados=20)
    m.torno("detalhe", [(.225, .0522), (.205, .0524)], lados=20)
    for s in (-1, 1):  # pernas, pés e braços de sanfona
        m.cilindro("atlas", .034, .16, (s * .08, .10, 0), lados=8, ch=0, cor=CINZA)
        cx(m, "pintura", (s * .08 - .055, s * .08 + .055), (.052, .115), (-.06, .10), ch=.018, seg=2)
        B = [(s * .165, .52, 0), (s * .235, .50, 0), (s * .255, .40, .04), (s * .235, .32, .10)] if s < 0 else [(.165, .52, 0), (.235, .56, 0), (.262, .68, .03), (.250, .78, .06)]
        m.tubo("atlas", curva(B, .05, 3), .024, 7, cor=CINZA)
        m.torno("detalhe", [(0, -.036), (.030, -.022), (.036, 0), (.030, .022), (0, .036)], B[-1], 8)
    cx(m, "pintura", (-.170, .170), (.24, .60), (-.12, .12), ch=.040, seg=2)
    ch_frente(m, "atlas", (-.110, .110), (.32, .52), .1206, "#22283A", r=.02)
    P = [(-.055, .44), (-.028, .475), (0, .455), (.028, .475), (.055, .44), (0, .365)]  # coração na tela da barriga
    m.malha("atlas", [(x, y, .1216) for x, y in P], [(0, 5, 2, 1), (2, 5, 4, 3)], cor=ROSA, faz_sombra=False)
    m.cilindro("atlas", .050, .05, (0, .585, 0), lados=10, ch=0, cor=CINZA)
    cx(m, "pintura", (-.200, .200), (.63, .98), (-.150, .150), ch=.055, seg=2)
    ch_frente(m, "atlas", (-.150, .150), (.70, .92), .1506, "#22283A", r=.04)
    for s in (-1, 1):
        poli(m, "detalhe", bola(.034, s * .070, .825, 12), .1516)
        poli(m, "atlas", bola(.012, s * .070 - .010, .838, 6), .1526, BRANCO)
        m.cilindro("detalhe", .050, .030, (s * .215 - .015, .80, 0), "x", lados=12, ch=.010, seg=1)
    t = np.radians(np.linspace(205, 335, 8))
    S = [(.058 * np.cos(a), .800 + .058 * np.sin(a)) for a in t] + [(.044 * np.cos(a), .800 + .044 * np.sin(a)) for a in t]
    m.malha("detalhe", [(x, y, .1516) for x, y in S], [(i, i + 1, 9 + i, 8 + i) for i in range(7)], faz_sombra=False)
    m.cilindro("atlas", .009, .12, (0, .975, 0), lados=6, ch=0, cor=CINZA)
    m.torno("atlas", [(0, -.038), (.028, -.026), (.038, 0), (.028, .026), (0, .038)], (0, 1.13, 0), 10, cor=AMARELO)


@movel(300)
def poster_jogo(m):
    placa(m, "estrutura", ret((-.45, .45), (0, 1.2), .02, 1), -.030, .012, ch=.004)
    z = .0125
    ch_frente(m, "atlas", (-.42, .42), (.03, 1.17), z, "#2B1F63")
    ch_frente(m, "atlas", (-.42, .42), (.03, .42), z + .001, "#4A35A8")
    poli(m, "atlas", bola(.27, 0, .68, 22), z + .0015, AMARELO)
    for k in range(4):  # sol listrado
        ch_frente(m, "atlas", (-.28, .28), (.445 + k * .055, .461 + k * .053), z + .002, "#2B1F63")
    for x in (-.42, -.21, 0, .21, .42):  # chão em perspectiva
        poli(m, "atlas", [(x - .006, .03), (x + .006, .03), (x * .35 + .003, .42), (x * .35 - .003, .42)], z + .002, ROSA)
    for y in (.09, .19, .28, .35, .40):
        ch_frente(m, "atlas", (-.42, .42), (y - .004, y + .004), z + .002, ROSA)
    # a capivara ninja no meio do sol
    c = [(-.17, .30), (.16, .30), (.18, .52), (.14, .66), (.20, .70), (.20, .82), (.10, .87), (-.02, .84), (-.08, .72), (-.18, .62)]
    m.malha("atlas", [(x, y, z + .003) for x, y in c], [(0, 1, 2, 9), (2, 3, 8, 9), (3, 4, 5, 6), (3, 6, 7, 8)], cor="#7A4E2D", faz_sombra=False)
    poli(m, "atlas", [(-.05, .765), (.205, .765), (.205, .805), (-.04, .820)], z + .004, VERMELHO)
    poli(m, "atlas", [(-.045, .80), (-.16, .86), (-.14, .79), (-.05, .765)], z + .004, VERMELHO)
    ch_frente(m, "atlas", (.095, .150), (.778, .798), z + .005, BRANCO)
    ch_frente(m, "atlas", (.125, .143), (.778, .798), z + .006, PRETO)
    ch_frente(m, "atlas", (.165, .200), (.725, .745), z + .005, "#3B2413")
    poli(m, "atlas", bola(.026, .02, .862, 8), z + .002, "#5E3A20")
    ch_frente(m, "atlas", (-.32, .32), (1.06, 1.12), z + .002, BRANCO)
    ch_frente(m, "atlas", (-.22, .22), (1.00, 1.035), z + .002, CIANO)


@movel(500, chao=False)
def neon_raio(m):
    placa(m, "estrutura", ret((-.60, .60), (0, .60), .05, 2), -.040, -.026, ch=.004)
    P = [(.10, .53), (-.16, .27), (-.02, .27), (-.10, .07), (.16, .33), (.02, .33)]
    m.tubo("atlas", [(x, y, 0) for x, y in P], .013, 6, fechado=True, cor=AMARELO)
    for s in (-1, 1):  # colchetes de quem programa
        m.tubo("detalhe", [(s * .30, .46, 0), (s * .46, .30, 0), (s * .30, .14, 0)], .013, 6)
    m.tubo("atlas", curva([(-.54, .05, -.006), (.54, .05, -.006), (.54, .55, -.006), (-.54, .55, -.006), (-.54, .10, -.006)], .06, 3), .008, 5, cor=ROSA)


@movel(400)
def tapete_pixel(m):
    m.prisma("atlas", contorno(2.4, 1.6, .06, 2), .014, (0, 0, 0), ch=.004, seg=1, cor="#2B2550")
    ch_topo(m, "pintura", (-1.12, 1.12), (-.72, .72), .0150, r=.03)
    ch_topo(m, "atlas", (-1.06, 1.06), (-.66, .66), .0156, "#2B2550", r=.02)
    D = [".XX...XX.", "XXXX.XXXX", "XXXXXXXXX", "XXXXXXXXX", ".XXXXXXX.", "..XXXXX..", "...XXX...", "....X...."]
    q = .118
    for j, l in enumerate(D):  # um coração de vida extra, em tiras
        i = 0
        while i < len(l):
            if l[i] == "X":
                k = i
                while k < len(l) and l[k] == "X":
                    k += 1
                ch_topo(m, "atlas", ((i - 4.5) * q, (k - 4.5) * q), ((j - 4) * q, (j - 3) * q), .0164, ROSA)
                i = k
            i += 1
    ch_topo(m, "atlas", (-3.5 * q, -1.5 * q), (-2 * q, -q), .0170, BRANCO)
    ch_topo(m, "atlas", (-3.5 * q, -2.5 * q), (-q, 0), .0170, BRANCO)
    for x, z, c in ((-.92, -.5, AMARELO), (.92, .5, AMARELO), (.92, -.5, CIANO), (-.92, .5, CIANO)):
        ch_topo(m, "atlas", (x - .06, x + .06), (z - .06, z + .06), .0164, c)


@movel(700, alcance=.3)
def letreiro_tecnologia(m):
    placa(m, "pintura", ret((-1.95, 2.42), (.10, .70), .06, 3), -.060, .038, ch=0)
    m.tubo("detalhe", [(x, y, .040) for x, y in ret((-1.90, 2.44), (.065, .735), .09, 3)], .020, 6, fechado=True)
    # chip com o raio, na ponta
    for k in range(4):
        for s in (-1, 1):
            cx(m, "atlas", (-2.265 + k * .11 - .022, -2.265 + k * .11 + .022), (.40 + s * .355 - .035, .40 + s * .355 + .035), (-.03, .01), ch=0, cor=AMARELO)
            cx(m, "atlas", (-2.10 + s * .355 - .035, -2.10 + s * .355 + .035), (.235 + k * .11 - .022, .235 + k * .11 + .022), (-.03, .01), ch=0, cor=AMARELO)
    placa(m, "estrutura", ret((-2.43, -1.77), (.07, .73), .07, 3), -.074, .050, ch=.010)
    ch_frente(m, "detalhe", (-2.37, -1.83), (.13, .67), .0510, r=.05)
    ch_frente(m, "atlas", (-2.34, -1.86), (.16, .64), .0520, "#22283A", r=.04)
    raio(m, -2.10, .40, .42, .0530, AMARELO)
    for x in (-1.2, .4, 1.8):
        cx(m, "metal", (x - .04, x + .04), (.20, .60), (-.074, -.058), ch=0)


def compartilhado(id):
    """Móvel de esportes nas cores daqui. O jogo deixa transparente todo material com "vitrine" no nome: só o vidro pode ser."""
    deles = esp.Modelo
    esp.Modelo = lambda i, arq, a, **k: deles(i.replace("vitrine", "mostrador"), PASTA + arq.split("/")[-1], ACAB, **k)
    next(f for f in esp.FEITOS if f.__name__ == id)()
    esp.Modelo = deles


if __name__ == "__main__":
    for i in sys.argv[1:] or [*FEITOS, *DADOS["compartilha"]]:
        FEITOS[i]() if i in FEITOS else compartilhado(i)
