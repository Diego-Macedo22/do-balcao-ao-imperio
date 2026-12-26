"""Os produtos da loja de roupas (assets/modelos/produtos/roupas/). `pintura` e `detalhe` brancos, o resto em `atlas`; pivôs de
ESPORTES.md (cabide: y=0 na gola/cós, desce, peito +Z; calçado: bico +Z; intima/bolsa/vidro: centro da base; gancho: y=0 no alto).
Uso: /opt/bpyenv/bin/python fontes_blender/roupas/produtos_roupas.py [ids...]"""
import pathlib, sys
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "geek"))
import produtos as pg
from produtos import *  # noqa: F401,F403
from pecas_oficina import bolsa, scarpin
import acessorios, calcados, roupas
from roupas import capuz, cordao, pernas, vies, COS, LADO, ANG, atlas
from calcados import Forma, monta_cabedal, monta_sola, corte_peito, lingua, cadarco, laco, cinta, garra, lisa, GELO, BORRACHA, CARAMELO

pg.PASTA = roupas.PASTA = "assets/modelos/produtos/roupas/"
pg.PRODUTOS.clear()
PRODUTOS = pg.PRODUTOS
CREME, ESCURO, OURO, PRATA, NOGUEIRA = "#F6EEDF", "#2A2B30", "#E2B54A", "#C9CED6", "#6B4630"
fpano = roupas.fita  # fita pousada no pano (a de acessorios é outra)
TIRA = [-x for x in roupas.XS[:0:-1]] + list(roupas.XS)
CURTA_XS = (0, .038, G, .105, .17)
YS = (-.46, -.30, -.18, -.105, -.045, 0)


def botoes(m, xs, ys, cor=CREME, r=.007):
    for x in xs if isinstance(xs, (list, tuple)) else [xs]:
        for y in ys:
            q, n = m.toca((x, y, .5), (0, 0, -1))
            c = q + n * .0055
            m.malha("atlas", [c + [r * np.cos(t), r * np.sin(t), 0] for t in np.arange(6) * np.pi / 3], [tuple(range(6))], cor=cor, faz_sombra=False)


def risco(m, pts, comp="detalhe", larg=.0055, lado=(0, 0, 1), **kw):
    """Costura aparente."""
    kw.setdefault("alt", .002), kw.setdefault("borda", .002)
    return fpano(m, comp, pts, larg, lado, gordo=False, **kw)


def colarinho(m, comp="pintura", w=.054, desce=.052, abre=.040, y=.012, z=.052, **kw):
    """Duas pontas de colarinho viradas, encostadas no peito."""
    for s in (-1, 1):
        P = [(s * .006, y - .018, z + .020), (s * abre, y - desce - .012, z + .026), (s * (w + .026), y - .026, z - .006), (s * w, y + .012, z - .044), (s * w * .5, y + .012, z - .010)]
        Q = [(a, b, c - .007) for a, b, c in P]
        n = len(P)
        F = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)]
        m.malha(comp, P + Q, F if s > 0 else [f[::-1] for f in F], lim=40, faz_sombra=False, **kw)
    t = np.radians(np.linspace(-35, 215, 9))  # pé do colarinho atrás do pescoço
    m.fita_ = None
    P = [(w * 1.04 * np.cos(a), y - .020 + .030 * k, -.044 * np.sin(a) + .004) for k in (0, 1) for a in t]
    n = len(t)
    F = [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)]
    m.malha(comp, P + [np.array(p) * [.93, 1, .93] for p in P], [f[::-1] for f in F] + [tuple(2 * n + i for i in f) for f in F], lim=70, faz_sombra=False, **kw)


def saia(m, secoes, comp="pintura", n=20, onda=(9, .0), barra=None, tom=1.0, forro=.16):
    """Saia aberta embaixo. secoes: [(y, meia largura, meia profundidade, amplitude da onda)] de cima pra baixo; barra: componente do último anel."""
    k = onda[0]
    def anel(y, a, b, o, e=0.0):
        L = []
        for t in np.arange(n) * 2 * np.pi / n:
            q = o * np.cos(k * t + onda[1])
            L.append(((a - e + q) * np.sin(t), y, (b - e + q) * np.cos(t)))
        return L
    p = Pano()
    S = [anel(*s) for s in secoes]
    y, a, b, o = secoes[-1]
    y2, a2, b2, o2 = secoes[0]
    tags = [(comp, None, tom)] * (len(S) - 1)
    if barra:
        tags[-1] = (barra, None, 1.0)
    esc = (comp, None, forro)
    p.aneis([anel(y2 - .02, a2, b2, o2, .008)] + S + [anel(y + .05, a, b, o, .012)], [esc] + tags + [esc], (None, esc))
    p.solta(m, lim=66)
    return p


def corpete(m, barra=-.30, larg=None, frente=.085, costas=.045, g=.056, tag=PINT, xs=(0, .022, .042, .056, .088, .150), borda="detalhe", lb=.009, fundo=None, **kw):
    """Corpo sem manga (regata ajustada), com a cava e o decote debruados."""
    larg = larg or reta((barra, .118), (-.215, .148), (-.165, .116), (-.115, .096), (-.05, .092), (0, .090))
    t = Tronco(larg, fundo or FUNDO, v_gola(frente, g, 2.2), v_gola(costas, g, 2.2), (barra, -.215, -.165, -.115, -.05, 0), xs, p=3.2, lateral=.028, pivo=-.215, g=g, cava=-.215, onda=0)
    volta, nf = monta(t, m, tag, **kw)
    gola(m, volta, nf, lb, borda, alt=.004)
    vies(m, t, lb, borda, alt=.004)
    return t


def flor(m, x, y, r=.016, lado=1, comp="detalhe", miolo=OURO):
    P = [(x + r * (1 if i % 2 else .55) * np.cos(t), y + r * (1 if i % 2 else .55) * np.sin(t)) for i, t in enumerate(np.arange(10) * np.pi / 5 + x * 40)]
    q, n = m.toca((x, y, lado * .5), (0, 0, -lado))
    if q is None:
        return
    ex = np.cross([0, 1, 0], n)
    ex /= np.linalg.norm(ex)
    ey = np.cross(n, ex)
    f = lambda pts, a: [q + n * a + ex * (u - x) + ey * (v - y) for u, v in pts]
    m.malha(comp, f(P, .0045), [tuple(range(10))], faz_sombra=False)
    m.malha("atlas", f([(x + r * .32 * np.cos(t), y + r * .32 * np.sin(t)) for t in np.arange(5) * 2 * np.pi / 5], .0060), [tuple(range(5))], cor=miolo, faz_sombra=False)


def abaixa(m, ini, y, esc=1.0, dz=0.0):
    """Leva as peças feitas a partir de `ini` pra baixo (o conjunto pendurado embaixo da blusa)."""
    for p in m.pecas[ini:]:
        p["P"] = p["P"] * esc + [0, y, dz]


def crianca(m, k=.66):
    abaixa(m, 0, 0, k)


# --- camisetas -----------------------------------------------------------------------------------
@vestido
def camiseta_basica():
    m = Peca("camiseta_basica")
    t = Tronco(LARG, FUNDO, v_gola(.046, pot=2.2), v_gola(.014, pot=2), YS, CURTA_XS)
    volta, nf = monta(t, m, extra=lambda p: mangas(p, CURTA, PINT))
    gola(m, volta, nf, .012, "detalhe")
    remendo(m, "pintura", [(.045, -.120), (.100, -.120), (.100, -.176), (.0725, -.194), (.045, -.176)], alt=.005, tom=.93)  # bolsinho
    risco(m, [(.044, -.128), (.101, -.128)], alt=.007, borda=.006)
    m.exportar()


@vestido
def camiseta_listrada():
    m = Peca("camiseta_listrada")
    ys = (-.46, -.425, -.390, -.352, -.314, -.276, -.238, -.200, -.160, -.105, -.045, 0)
    t = Tronco(LARG, FUNDO, v_gola(.034, G, 3), v_gola(.014, pot=2), ys, (0, G, .115, .17), pivo=-.16)
    curta = [CURTA[0], ((.140, -.096, 0), .059, .057), ((.160, -.109, 0), .061, .058), ((.182, -.130, 0), .059, .056), ((.199, -.147, 0), .057, .054), ((.211, -.159, 0), .058, .055)]
    volta, nf = monta(t, m, lambda i, j, s: DET if j in (1, 3, 5, 7) else PINT, extra=lambda p: mangas(p, curta, DET))
    gola(m, volta, nf, .011, "detalhe")
    m.exportar()


@vestido
def polo():
    m = Peca("polo")
    t = Tronco(LARG, FUNDO, v_gola(.030, pot=2), v_gola(.012, pot=2), YS, CURTA_XS)
    volta, nf = monta(t, m, extra=lambda p: mangas(p, CURTA, DET))
    fpano(m, "pintura", [(0, -.030), (0, -.160)], .026, alt=.005, borda=.003, tom=.93)
    colarinho(m, "detalhe", desce=.044, abre=.046)
    botoes(m, 0, (-.066, -.100, -.134))
    remendo(m, "detalhe", poli(5, .014, .078, -.130, 90), alt=.004)
    m.desce = .024
    m.exportar()


@vestido
def regata_alca():
    """Alcinha fina, com renda no peito."""
    m = Peca("regata_alca")
    larg = reta((-.42, .152), (-.30, .134), (-.20, .150), (-.165, .148), (-.140, .118), (-.125, .100))
    p = Pano()
    n = 20
    S = []
    for y in (-.42, -.31, -.22, -.150):
        w, d = larg(y), FUNDO(y, 1)
        S.append([(np.sign(np.sin(a)) * w * abs(np.sin(a)) ** .85, y + (.030 * max(np.cos(a), 0) ** .5 * (abs(np.sin(a)) ** .8) if y == -.150 else 0) + (.004 * np.cos(5 * a) if y == -.42 else 0), d * np.sign(np.cos(a)) * abs(np.cos(a)) ** .8) for a in np.arange(n) * 2 * np.pi / n])
    dentro = [(x * .95, y - .03, z * .9) for x, y, z in S[-1]]
    baixo = [(x * .95, y + .03, z * .9) for x, y, z in S[0]]
    p.aneis([baixo] + S + [dentro], [ESC, PINT, PINT, PINT, ESC], (ESC, ESC))
    p.solta(m, lim=66)
    for i in range(n):  # renda: bainha recortada em volta do decote
        a, b = np.array(S[-1][i]), np.array(S[-1][(i + 1) % n])
        o = np.array([a[0] + b[0], 0, a[2] + b[2]])
        o /= np.linalg.norm(o)
        m.malha("detalhe", [a + o * .003 + [0, .004, 0], b + o * .003 + [0, .004, 0], (a + b) / 2 + o * .008 - [0, .022, 0]], [(0, 2, 1)], lim=20, faz_sombra=False)
    for s in (-1, 1):
        m.tubo("detalhe", [(s * .070, -.128, .064), (s * .062, -.050, .040), (s * .056, -.003, 0), (s * .062, -.060, -.040), (s * .072, -.148, -.062)], .0038, 4)
    m.exportar()


@vestido
def blusa_babado():
    """Blusa de ombro de fora: elástico no colo e o babado que cai por cima."""
    m = Peca("blusa_babado")
    m.teto = 900
    saia(m, [(-.090, .128, .056, 0), (-.20, .146, .070, 0), (-.30, .138, .066, .002), (-.42, .160, .078, .006)], n=18, onda=(6, 0))
    saia(m, [(-.052, .150, .058, 0), (-.095, .176, .076, .004), (-.175, .205, .096, .011)], n=30, onda=(10, 0), barra="detalhe")
    for s in (-1, 1):  # alcinha de amarrar
        m.tubo("detalhe", [(s * .085, -.056, .050), (s * .070, -.018, .030), (s * .058, -.002, 0), (s * .070, -.018, -.030), (s * .085, -.056, -.048)], .004, 4)
    m.tubo("detalhe", [(-.030, -.082, .072), (-.012, -.058, .070), (0, -.066, .066), (.012, -.058, .070), (.030, -.082, .072)], .004, 4)
    m.exportar()


# --- calças e shorts ------------------------------------------------------------------------------
CINTURA = [(0, .150, .064, .062), (-.032, .152, .066, .064), (-.046, .158, .070, .070)]
QUADRIL = [(-.11, .167, .076, .080), (-.175, .170, .078, .082)]


def passantes(m, comp="pintura", tom=.86):
    for x, l in ((-.090, 1), (.090, 1), (-.080, -1), (0, -1), (.080, -1)):
        fpano(m, comp, [(x, -.002), (x, -.036)], .012, (0, 0, l), alt=.005, borda=.003, gordo=False, tom=tom)


def bolsos_jeans(m, y0=-.052):
    for s in (-1, 1):
        risco(m, [(s * .072, y0), (s * .084, y0 - .030), (s * .112, y0 - .046), (s * .150, y0 - .050)])
        remendo(m, "pintura", [(s * x, y) for x, y in ((.030, -.080), (.108, -.080), (.106, -.138), (.069, -.162), (.032, -.138))], alt=.006, lado=(0, 0, -1), tom=.92)
        risco(m, [(s * .034, -.098), (s * .069, -.114), (s * .104, -.098)], lado=(0, 0, -1), alt=.008, borda=.007)
    risco(m, [(.004, -.040), (.030, -.060), (.030, -.110), (.004, -.140)])  # braguilha


@vestido
def calca_jeans():
    m = Peca("calca_jeans")
    m.teto = 900
    pernas(m, CINTURA + QUADRIL, [(-.215, .087, .079, .074), (-.36, .086, .066, .065), (-.50, .085, .058, .060), (-.575, .085, .060, .062), (-.578, .085, .067, .069), (-.62, .085, .067, .069)],
           lambda k, i, s: ("pintura", None, 1.0) if k < 8 else atlas("#BFD0E2"))  # barra dobrada mostra o avesso claro
    passantes(m)
    bolsos_jeans(m)
    botoes(m, 0, (-.018,), OURO, .009)
    remendo(m, "atlas", [(.058, -.008), (.112, -.008), (.112, -.036), (.058, -.036)], alt=.006, lado=(0, 0, -1), cor="#B8763A")
    m.exportar()


@vestido
def calca_sarja():
    m = Peca("calca_sarja")
    pernas(m, CINTURA + QUADRIL, [(-.215, .087, .080, .076), (-.36, .086, .069, .068), (-.50, .085, .058, .060), (-.59, .085, .053, .056), (-.62, .085, .053, .056)],
           lambda k, i, s: DET if k == 0 else PINT)
    for s in (-1, 1):
        risco(m, [(s * .098, -.052), (s * .140, -.150)], "atlas", .007, cor=ESCURO)
    risco(m, [(.004, -.040), (.028, -.060), (.028, -.110), (.004, -.140)], "pintura", tom=.7)
    for s in (-1, 1):
        fpano(m, "pintura", [(s * .032, -.098), (s * .104, -.098)], .014, (0, 0, -1), alt=.005, borda=.003, gordo=False, tom=.8)
    botoes(m, 0, (-.018,), CREME, .008)
    m.exportar()


@vestido
def bermuda_jeans():
    m = Peca("bermuda_jeans")
    m.teto = 900
    pernas(m, CINTURA + QUADRIL, [(-.215, .090, .083, .078), (-.310, .094, .083, .078), (-.345, .095, .084, .079)], PINT)
    passantes(m)
    bolsos_jeans(m)
    botoes(m, 0, (-.018,), OURO, .009)
    for s in (-1, 1):  # barra desfiada
        n = 16
        a = np.arange(n) * 2 * np.pi / n
        P = [(s * .095 + .0845 * np.cos(t), -.344, .0795 * np.sin(t)) for t in a] + [(s * .095 + .086 * np.cos(t), -.352 - .012 * (i % 2), .081 * np.sin(t)) for i, t in enumerate(a)]
        F = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
        m.malha("detalhe", P + P, F + [tuple(2 * n + q for q in f[::-1]) for f in F], lim=70, faz_sombra=False)
    m.exportar()


@vestido
def saia_rodada():
    m = Peca("saia_rodada")
    saia(m, [(-.004, .140, .058, 0), (-.036, .142, .060, 0)], "detalhe", 20)
    saia(m, [(-.034, .142, .060, 0), (-.12, .164, .084, .006), (-.30, .196, .112, .016), (-.355, .204, .118, .019), (-.380, .208, .121, .020)], n=30, onda=(10, 0), barra="detalhe")
    m.exportar()


# --- vestidos ------------------------------------------------------------------------------------
@vestido
def vestido_florido():
    m = Peca("vestido_florido")
    m.teto = 1200
    corpete(m, -.29)
    saia(m, [(-.265, .118, .062, 0), (-.36, .152, .086, .006), (-.56, .190, .112, .014), (-.70, .208, .124, .019)], n=27, onda=(9, 0))
    for i, (x, y) in enumerate(((-.09, -.40), (.02, -.38), (.10, -.47), (-.03, -.50), (-.13, -.55), (.05, -.60), (.14, -.63), (-.06, -.66))):
        flor(m, x, y, .021)
        if i % 2:
            flor(m, -x, y, .021, -1)
    # faixa na cintura com laço atrás
    saia(m, [(-.262, .121, .067, 0), (-.292, .124, .069, 0)], "detalhe", 18, forro=.8)
    for s in (-1, 1):
        m.caixa("detalhe", (.046, .032, .012), (s * .026, -.276, -.078), ch=.005, seg=1, rot=(0, 0, s * 14))
        m.caixa("detalhe", (.018, .110, .006), (s * .020, -.345, -.084), ch=.002, seg=1, rot=(-6, 0, s * 10))
    m.exportar()


@vestido
def vestido_longo():
    m = Peca("vestido_longo")
    m.teto = 950
    corpete(m, -.29, frente=.115, borda="pintura")
    saia(m, [(-.262, .118, .062, 0), (-.40, .146, .080, .004), (-.66, .166, .096, .010), (-.82, .178, .104, .014), (-.87, .182, .107, .015)], n=24, onda=(8, 0), barra="detalhe")
    for k, (x, y) in enumerate(((.045, -.37), (.080, -.46), (.040, -.54), (.095, -.62), (.055, -.71), (.110, -.77))):  # ramo bordado subindo do lado
        flor(m, x, y, .022 + .002 * k)
    saia(m, [(-.258, .121, .067, 0), (-.285, .123, .069, 0)], "detalhe", 18, forro=.8)
    m.exportar()


# --- íntima: dobradinha em pé na gaveta ou na caixa -------------------------------------------------
def dobradinho(m, w, h, d, y0=0.0, comp="pintura", **kw):
    """Peça dobrada em três, em pé."""
    for k, (dz, hh) in enumerate(((-d * .30, h * .95), (d * .02, h), (d * .33, h * .93))):
        saco(m, comp, [(y0, w * .47, d * .13, 5, 0, dz), (y0 + .010, w * .5, d * .17, 5, 0, dz), (y0 + hh - .012, w * .5, d * .17, 5, 0, dz), (y0 + hh, w * .47, d * .10, 5, 0, dz)], 10, lim=50, **({**kw, "tom": 1 - .05 * k}))


def _saco2(m, comp, S, n=10, **kw):
    """saco com meias medidas: (y, meia largura, meia fundura, expoente, x, z)."""
    return acessorios.saco(m, comp, [(y, 2 * a, 2 * b, e, x, z) for y, a, b, e, x, z in S], n, **kw)


def pacotinho(m, w, h, d, comp="pintura", dobras=3, **kw):
    e = d / dobras
    for k in range(dobras):
        z = -d / 2 + e * (k + .5)
        hh = h * (1 - .05 * (k % 2))
        _saco2(m, comp, [(0, w * .47, e * .34, 5, 0, z), (.008, w * .5, e * .50, 5, 0, z), (hh - .010, w * .5, e * .50, 5, 0, z), (hh, w * .475, e * .22, 5, 0, z)], 10, lim=55, tom=1 - .05 * (k % 2), **kw)
    return d / 2


@produto(450)
def cueca(m):
    z = pacotinho(m, .17, .105, .048)
    # elástico em volta do alto e a costura da frente
    _saco2(m, "detalhe", [(.078, .087, .0262, 5, 0, 0), (.100, .087, .0262, 5, 0, 0)], 10, lim=55)
    for k in (-1, 0, 1):
        chapa(m, "atlas", ret(.018, .007, .001, k * .044, .089), z + .0026, cor=CREME)
    chapa(m, "detalhe", [(-.003, .012), (.003, .012), (.003, .076), (-.003, .076)], z + .0006)
    chapa(m, "detalhe", [(.003, .014), (.024, .034), (.024, .040), (.003, .021)], z + .0006)


@produto(450)
def calcinha(m):
    z = pacotinho(m, .15, .090, .044)
    _saco2(m, "detalhe", [(.074, .0765, .0236, 5, 0, 0), (.087, .0765, .0236, 5, 0, 0)], 10, lim=55)
    for k in range(7):  # biquinho de renda
        x = (k - 3) * .021
        chapa(m, "detalhe", [(x - .0105, .0745), (x, .062), (x + .0105, .0745)], z + .0010)
    for s in (-1, 1):  # lacinho
        chapa(m, "detalhe", [(0, .056), (s * .014, .064), (s * .014, .047)], z + .0016, 1)
    m.caixa("atlas", (.006, .006, .004), (0, .056, z + .002), ch=.001, cor=OURO)


@produto(450)
def sutia(m):
    """Caixinha com janela redonda: dentro, só a pontinha de renda dobrada."""
    w, h, d = .185, .150, .048
    m.caixa("pintura", (w, h, d), base=(0, 0, 0), ch=.004, seg=1)
    z = d / 2
    chapa(m, "atlas", ret(.150, .092, .012, 0, .092), z + .0006, cor=CREME)
    for s in (-1, 1):
        chapa(m, "pintura", [(s * .003, .078), (s * .008, .064), (s * .026, .057), (s * .046, .061), (s * .056, .076), (s * .046, .092), (s * .034, .101), (s * .016, .090)], z + .0012, tom=.86)
        chapa(m, "detalhe", [(s * .046, .092), (s * .034, .101), (s * .016, .090), (s * .003, .078), (s * .004, .073), (s * .018, .084), (s * .034, .094), (s * .044, .087)], z + .0018)
        chapa(m, "pintura", [(s * .032, .099), (s * .036, .099), (s * .030, .132), (s * .026, .132)], z + .0010, tom=.86)
        chapa(m, "pintura", [(s * .052, .066), (s * .070, .072), (s * .070, .078), (s * .055, .079)], z + .0010, tom=.86)
    chapa(m, "detalhe", ret(.007, .007, .003, 0, .078, 2), z + .0024)
    chapa(m, "detalhe", ret(.120, .020, .004, 0, .024), z + .0006)
    chapa(m, "pintura", ret(.060, .006, .001, 0, .024), z + .0012)


@produto(500)
def meia_par(m):
    """O par dobrado no meio, com a tirinha de papel."""
    for s in (-1, 1):
        z = s * .013
        S = [(0, .030, .008, 3, .020, z), (.012, .044, .012, 3, .012, z), (.036, .046, .013, 3, .006, z), (.054, .036, .013, 3, -.004, z), (.104, .034, .012, 3, -.006, z), (.110, .034, .012, 3, -.006, z),
             (.116, .034, .012, 3, -.006, z), (.122, .034, .012, 3, -.006, z), (.140, .035, .012, 3, -.006, z), (.144, .031, .009, 3, -.006, z)]
        for k, c in enumerate(("detalhe", "pintura", "pintura", "pintura", "detalhe", "pintura", "detalhe", "pintura", "pintura")):
            _saco2(m, c, S[k:k + 2], 10, tampas=(k == 0, k == 8), lim=60)
    _saco2(m, "atlas", [(.060, .037, .0275, 6, -.0045, 0), (.090, .037, .0275, 6, -.0055, 0)], 10, tampas=(False, False), cor=CREME, lim=60)
    chapa(m, "detalhe", ret(.040, .012, .003, -.005, .075), .0282)


@vestido
def pijama():
    """Camisa de pijama com viés e o shortinho pendurado junto."""
    m = Peca("pijama")
    m.teto = 1100
    pernas(m, [(0, .140, .056, .054), (-.05, .150, .064, .064), (-.10, .158, .070, .072)], [(-.135, .082, .076, .068), (-.225, .086, .079, .070)], lambda k, i, s: DET if k == 3 and 0 else PINT)
    for s in (-1, 1):
        risco(m, [(s * .030, -.216), (s * .085, -.220), (s * .140, -.216)])
    abaixa(m, 0, -.385, .98)
    t = Tronco(LARG, FUNDO, v_gola(.080, pot=1.0), v_gola(.012, pot=2), YS, CURTA_XS)
    volta, nf = monta(t, m, extra=lambda p: mangas(p, CURTA, DET))
    fpano(m, "detalhe", [(0, -.080), (0, -.452)], .012, alt=.004, borda=.002, gordo=False)
    for s in (-1, 1):  # gola aberta com viés
        fpano(m, "pintura", [(s * .058, -.010), (s * .052, -.050), (s * .006, -.092)], [.030, .044, .010], alt=.010, borda=.002, tom=.93)
        risco(m, [(s * .076, -.028), (s * .072, -.066), (s * .010, -.102)], alt=.008, borda=.006)
    botoes(m, .020, (-.14, -.22, -.30, -.38))
    remendo(m, "pintura", [(.052, -.125), (.108, -.125), (.108, -.185), (.052, -.185)], alt=.005, tom=.94)
    risco(m, [(.050, -.130), (.110, -.130)], alt=.008, borda=.006)
    m.exportar()


# --- social --------------------------------------------------------------------------------------
@vestido
def camisa_social():
    m = Peca("camisa_social")
    t = Tronco(LARG, FUNDO, v_gola(.030, pot=2), v_gola(.012, pot=2), YS, CURTA_XS, barra=lambda x: -.46 + .05 * min(abs(x) / .17, 1) ** 2)
    volta, nf = monta(t, m, extra=lambda p: mangas(p, LONGA, DET, n=7))
    fpano(m, "pintura", [(0, y) for y in (-.030, -.17, -.31, -.455)], .026, alt=.004, borda=.002, gordo=False, tom=.94)
    colarinho(m, "detalhe")
    botoes(m, 0, (-.075, -.135, -.195, -.255, -.315, -.375, -.43), ESCURO, .0055)
    remendo(m, "pintura", [(.050, -.122), (.106, -.122), (.106, -.172), (.078, -.188), (.050, -.172)], alt=.004, tom=.95)
    m.desce = .024
    m.exportar()


def pousa(m, comp, linhas, alt, **kw):
    """Pano pousado no peito: linhas = [(y, [x...])] com o mesmo número de pontos; alt: um valor por coluna."""
    P, n = [], len(alt)
    for y, xs in linhas:
        for x, h in zip(xs, alt):
            q, u = m.toca((x, y, .5), (0, 0, -1))
            P.append(q + u * h)
    F = [(i * n + j, (i + 1) * n + j, (i + 1) * n + j + 1, i * n + j + 1) for i in range(len(linhas) - 1) for j in range(n - 1)]
    m.malha(comp, P, F if linhas[0][1][0] < linhas[0][1][-1] else [f[::-1] for f in F], lim=50, faz_sombra=False, **kw)


def peito_v(m, comp, alto, meia, funda, alt=.006, **kw):
    """O triângulo da camisa que aparece no decote do paletó."""
    L = []
    for y in np.linspace(alto, funda, 9):
        w = max(meia * (funda - y) / (funda - alto), .002)
        L.append((y, [w * x for x in (-1, -.5, 0, .5, 1)]))
    pousa(m, comp, L, [alt] * 5, **kw)


def lapelas(m, comp, funda=-.215, larg=.046, tom=.90, **kw):
    """Lapelas em V com o dente, pousadas no peito."""
    for s in (-1, 1):
        L = []
        for y in (-.028, -.050, -.070, -.090, -.0905, -.106, -.1065, -.130, -.155, -.180, -.200, funda):
            if y < funda:
                continue
            k = (funda - y) / (funda + .028)
            w = larg * (.62 if y > -.0903 else .34 if y > -.1063 else 1.0 * min(1, (y - funda) / .085) ** .8)
            x = .052 * k
            L.append((y, [s * x, s * (x + w * .5 + .001), s * (x + w + .002), s * (x + w + .005)]))
        pousa(m, comp, L, (.009, .011, .010, .001), tom=tom, **kw)


def paleto(m, barra=-.50, tag=PINT, camisa=CREME, mangas_=LONGA, folga=1.05):
    larg = lambda y, s=1: LARG(max(y, -.46), s) * folga * (1 if y > -.30 else 1 - .02 * (y + .30))
    fundo = lambda y, s: FUNDO(max(y, -.46), s) + .008
    t = Tronco(larg, fundo, v_gola(.020, pot=2), v_gola(.010, pot=2), (barra, -.33, -.18, -.105, -.045, 0), (0, .038, G, .115, .180), barra=lambda x: barra + .035 * max(0, 1 - abs(x) / .03) ** 1)
    volta, nf = monta(t, m, tag, extra=lambda p: mangas(p, [(q, a * 1.06, b * 1.06) for q, a, b in mangas_], tag, n=7))
    return t


@vestido
def blazer():
    m = Peca("blazer")
    paleto(m)
    peito_v(m, "atlas", -.027, .052, -.212, cor=CREME)
    lapelas(m, "pintura", tom=.78)
    risco(m, [(.002, -.215), (.010, -.34), (.008, -.450)], "pintura", .006, tom=.55)
    botoes(m, .016, (-.245, -.300), OURO, .009)
    for s in (-1, 1):
        remendo(m, "pintura", [(s * .058, -.325), (s * .132, -.318), (s * .132, -.350), (s * .058, -.357)], alt=.006, tom=.86)
    remendo(m, "detalhe", [(.070, -.150), (.112, -.146), (.106, -.128), (.094, -.136), (.084, -.124), (.076, -.136)], alt=.006)  # lencinho
    for s in (-1, 1):
        q, n = m.toca((s * .5, -.375, .015), (-s, 0, 0))
        for k in range(2):
            m.caixa("atlas", (.004, .010, .010), q + [s * .003, k * .022, 0], ch=0, cor=OURO, faz_sombra=False)
    m.exportar()


@vestido
def calca_social():
    m = Peca("calca_social")
    pernas(m, CINTURA + QUADRIL, [(-.215, .087, .079, .076), (-.36, .086, .070, .070), (-.50, .085, .062, .064), (-.62, .085, .057, .060)],
           lambda k, i, s: DET if k == 0 else PINT)
    for s in (-1, 1):  # vinco
        risco(m, [(s * .082, y) for y in (-.09, -.22, -.36, -.50, -.612)], "pintura", .005, tom=.62, alt=.003, borda=.003)
        risco(m, [(s * .100, -.052), (s * .144, -.140)], "atlas", .006, cor=ESCURO)
    risco(m, [(.004, -.040), (.026, -.060), (.026, -.110), (.004, -.140)], "pintura", tom=.7)
    m.caixa("atlas", (.018, .012, .005), (0, -.018, .069), ch=.002, seg=1, cor=PRATA)
    m.exportar()


@produto(400, gancho=True)
def gravata(m):
    m.tubo("atlas", [(-.022, -.012, 0), (-.012, -.002, 0), (.012, -.002, 0), (.022, -.012, 0)], .004, 4, cor=PRATA)
    L = lambda y: float(np.interp(y, (-.44, -.405, -.09, -.055), (.002, .043, .017, .014)))
    ys = (-.055, -.105, -.130, -.185, -.210, -.265, -.290, -.345, -.370, -.405, -.44)
    for k, (a, b) in enumerate(zip(ys, ys[1:])):
        c = "detalhe" if k % 2 and k < 9 else "pintura"
        d = .020 if 0 < k < 9 else 0  # listra inclinada
        inc = lambda y, x: y + (d * x / .043 if y not in (-.055, -.44, -.405) else 0)
        P = []
        for y in (a, b):
            for x in (-1, 0, 1):
                w = L(y) * x
                P.append((w, inc(y, w), .010 - .006 * abs(x)))
        F = [(0, 3, 4, 1), (1, 4, 5, 2)]
        Q = [(x, y, -z * .2) for x, y, z in P]
        m.malha(c, P + Q, F + [tuple(6 + i for i in f[::-1]) for f in F], lim=50)
    m.loft("pintura", [[(x * w, y, z * w * .6 + .004) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for y, w in ((-.060, .013), (-.018, .021), (-.012, .019))], lim=40)
    m.loft("pintura", [[(x + .012, y, z - .010) for x, z in ((-w, -.003), (w, -.003), (w, .003), (-w, .003))] for y, w in ((-.375, .001), (-.355, .020), (-.05, .010))], lim=40, tom=.8)


# --- casacos -------------------------------------------------------------------------------------
@vestido
def jaqueta_jeans():
    m = Peca("jaqueta_jeans")
    m.teto = 1050
    larg = reta((-.40, .160), (-.36, .164), (-.34, .178), (-.17, .180), (-.10, .168), (-.045, .142), (0, .140))
    fundo = lambda y, s: FUNDO(y, s) + (.009 if y > -.36 else .002)
    t = Tronco(larg, fundo, v_gola(.030, pot=2), v_gola(.012, pot=2), (-.40, -.360, -.338, -.18, -.105, -.045, 0), CURTA_XS, onda=0)
    volta, nf = monta(t, m, extra=lambda p: mangas(p, [(q, a * 1.05, b * 1.05) for q, a, b in LONGA[:3]] + [((.208, -.350, .014), .044, .046), ((.210, -.395, .016), .042, .044)], PINT, n=7))
    fpano(m, "pintura", [(0, y) for y in (-.030, -.16, -.28, -.395)], .030, alt=.005, borda=.003, gordo=False, tom=.88)
    colarinho(m, "atlas", w=.058, desce=.056, abre=.052, cor="#E9DCC4")  # gola de pelinho
    risco(m, [(-.165, -.350), (-.08, -.352), (0, -.352), (.08, -.352), (.165, -.350)])
    for s in (-1, 1):
        risco(m, [(s * .020, -.130), (s * .080, -.130), (s * .150, -.126)])
        remendo(m, "pintura", [(s * .044, -.136), (s * .110, -.136), (s * .110, -.158), (s * .077, -.172), (s * .044, -.158)], alt=.007, tom=.88)
        botoes(m, s * .077, (-.158,), OURO, .006)
        risco(m, [(s * .044, -.165), (s * .052, -.340)])
        risco(m, [(s * .108, -.165), (s * .092, -.340)])
    risco(m, [(-.150, -.130), (0, -.136), (.150, -.130)], lado=(0, 0, -1))
    botoes(m, 0, (-.085, -.150, -.215, -.280, -.372), OURO, .007)
    m.desce = .026
    m.exportar()


@vestido
def moletom():
    m = Peca("moletom")
    m.teto = 900
    larg = reta((-.46, .176), (-.425, .178), (-.40, .189), (-.30, .184), (-.17, .180), (-.10, .168), (-.045, .142), (0, .140))
    fundo = lambda y, s: FUNDO(y, s) + (.010 if y > -.42 else 0)
    t = Tronco(larg, fundo, v_gola(.040, pot=1.6), v_gola(.012, pot=2), (-.46, -.422, -.395, -.245, -.175, -.105, -.045, 0), (0, .038, G, .115, .182), onda=0, pivo=-.175)
    gorda = [(p, a * 1.06, b * 1.06) for p, a, b in LONGA[:3]] + [((.208, -.352, .014), .047, .049), ((.210, -.398, .016), .035, .037)]
    volta, nf = monta(t, m, lambda i, j, s: DET if j == 3 else (("pintura", None, .86) if j == 0 else PINT), extra=lambda p: mangas(p, gorda, ("pintura", None, .86), n=7))
    capuz(m, 1.12)
    gola(m, volta, nf, .012, "detalhe", alt=.007)
    remendo(m, "pintura", [(-.100, -.402), (.100, -.402), (.100, -.372), (.064, -.290), (-.064, -.290), (-.100, -.372)], alt=.013, tom=.93)
    for s in (-1, 1):
        q, _ = m.toca((s * .026, -.10, .5), (0, 0, -1))
        m.tubo("atlas", [(s * .032, -.058, q[2] + .008), (s * .030, -.10, q[2] + .007), (s * .027, -.170, q[2] + .006)], .0042, lados=5, cor=CREME, faz_sombra=False)
    m.desce = .016
    m.exportar()


@vestido
def sueter():
    """Tricô de gola alta, com a barra canelada e um ponto de losangos no peito."""
    m = Peca("sueter")
    m.teto = 900
    larg = reta((-.45, .164), (-.41, .168), (-.385, .184), (-.17, .180), (-.10, .168), (-.045, .142), (0, .140))
    fundo = lambda y, s: FUNDO(y, s) + (.010 if y > -.40 else .002)
    t = Tronco(larg, fundo, v_gola(.018, pot=2), v_gola(.010, pot=2), (-.45, -.405, -.38, -.18, -.105, -.045, 0), (0, .038, G, .115, .182), onda=0)
    gorda = [(p, a * 1.08, b * 1.08) for p, a, b in LONGA[:3]] + [((.208, -.350, .014), .048, .050), ((.210, -.396, .016), .036, .038)]
    volta, nf = monta(t, m, lambda i, j, s: DET if j == 0 else PINT, extra=lambda p: mangas(p, gorda, DET, n=7))
    m.torno("pintura", [(.056, -.012), (.060, .010), (.057, .034), (.050, .040), (.046, .030)], lados=14, lim=60, faz_sombra=False)
    for p in m.pecas[-1:]:
        p["P"] = p["P"] * [1.0, 1, .86]
    for y0 in (-.150, -.232):  # duas carreiras em zigue-zague
        risco(m, [(-.150 + .025 * i, y0 - .020 * (i % 2)) for i in range(13)], larg=.010, alt=.0035, borda=.003)
    for x in (-.10, -.05, 0, .05, .10):
        remendo(m, "detalhe", [(x - .014, -.201), (x, -.218), (x + .014, -.201), (x, -.184)], alt=.0035)
    m.desce = .038
    m.exportar()


@vestido
def sobretudo():
    m = Peca("sobretudo")
    m.teto = 950
    paleto(m, -.80, folga=1.08)
    lapelas(m, "pintura", -.190, .062, .84)
    peito_v(m, "detalhe", -.027, .050, -.186)
    risco(m, [(.030, -.215), (.034, -.45), (.030, -.79)], "pintura", .006, tom=.55)
    for x in (-.018, .062):
        botoes(m, x, (-.225, -.285, -.420, -.480), "#5A3A28", .011)
    # cinto com fivela
    n = 18
    w, d = LARG(-.35) * 1.08 + .004, FUNDO(-.35, 1) + .013
    A = np.arange(n) * 2 * np.pi / n
    an = lambda y, e: [((w + e) * np.sign(np.sin(a)) * abs(np.sin(a)) ** .74, y, (d + e) * np.sign(np.cos(a)) * abs(np.cos(a)) ** .74) for a in A]
    m.loft("detalhe", [an(-.372, 0), an(-.369, .006), an(-.334, .006), an(-.331, 0)], tampas=(False, False), lim=60)
    m.moldura("atlas", (.046, .046), (.030, .030), .006, (.020, -.351, d + .008), ch=0, eixo="z", cor=OURO)
    m.caixa("detalhe", (.024, .120, .006), (.052, -.415, d + .012), ch=.002, seg=1, rot=(-3, 0, 10))
    for s in (-1, 1):
        remendo(m, "pintura", [(s * .062, -.470), (s * .136, -.462), (s * .136, -.495), (s * .062, -.503)], alt=.007, tom=.84)
    m.exportar()


@produto(500, gancho=True)
def cachecol(m):
    acessorios.cachecol_torcida(m)


# --- infantil ------------------------------------------------------------------------------------
@vestido
def body_bebe():
    m = Peca("body_bebe")
    barra = lambda x: -.44 + .150 * np.clip((abs(x) - .040) / .11, 0, 1) ** .7
    t = Tronco(reta((-.44, .150), (-.30, .160), (-.17, .160), (-.10, .156), (-.045, .140), (0, .138)), lambda y, s: float(np.interp(y, (-.44, -.34, -.14, 0), (.026, .070, .074, .062))),
               v_gola(.040, pot=2.6), v_gola(.014, pot=2), (-.44, -.33, -.25, -.18, -.105, -.045, 0), CURTA_XS, barra=barra, onda=0)
    volta, nf = monta(t, m, extra=lambda p: mangas(p, [(q, a * 1.05, b * 1.05) for q, a, b in CURTA], DET))
    gola(m, volta, nf, .013, "detalhe")
    # ursinho no peito e os botões de pressão
    remendo(m, "detalhe", oval(.090, .078, 12, 0, -.205), alt=.004)
    for s in (-1, 1):
        remendo(m, "detalhe", oval(.034, .034, 7, s * .036, -.166), alt=.0035)
        remendo(m, "atlas", oval(.010, .013, 6, s * .018, -.198), alt=.0065, borda=.005, cor=ESCURO)
    remendo(m, "atlas", oval(.018, .012, 7, 0, -.214), alt=.0065, borda=.005, cor="#D9816B")
    botoes(m, [-.022, 0, .022], (-.420,), PRATA, .007)
    crianca(m, .62)
    m.exportar()


@vestido
def conjunto_infantil():
    m = Peca("conjunto_infantil")
    m.teto = 950
    pernas(m, COS + [(-.046, .160, .072, .072), (-.12, .168, .078, .082)], [(-.155, .090, .083, .076), (-.25, .094, .084, .078)], lambda k, i, s: DET if k != 0 else ("detalhe", None, .8))
    cordao(m, -.018)
    abaixa(m, 0, -.400)
    t = Tronco(LARG, FUNDO, v_gola(.040, pot=2.6), v_gola(.014, pot=2), YS, CURTA_XS)
    volta, nf = monta(t, m, extra=lambda p: mangas(p, CURTA, DET))
    gola(m, volta, nf, .013, "detalhe")
    # dinossauro no peito
    D = [(-.088, -.262), (-.062, -.236), (-.050, -.196), (-.020, -.180), (.016, -.188), (.030, -.160), (.058, -.150), (.082, -.166), (.080, -.182), (.054, -.190), (.050, -.228), (.036, -.262), (.018, -.262), (.014, -.240), (-.016, -.240), (-.022, -.262), (-.040, -.262), (-.046, -.244)]
    q = [m.toca((x, y, .5), (0, 0, -1))[0] for x, y in D]
    m.malha("detalhe", [p + [0, 0, .005] for p in q][::-1], [tuple(range(len(q)))], lim=60, faz_sombra=False)
    remendo(m, "atlas", oval(.009, .010, 6, .058, -.163), alt=.006, borda=.005, cor=ESCURO)
    crianca(m, .64)
    m.exportar()


@vestido
def vestido_infantil():
    m = Peca("vestido_infantil")
    m.teto = 1000
    t = Tronco(reta((-.26, .134), (-.17, .150), (-.10, .150), (-.045, .138), (0, .136)), FUNDO, v_gola(.030, pot=2.4), v_gola(.014, pot=2), (-.26, -.18, -.105, -.045, 0), CURTA_XS, onda=0, pivo=-.18)
    fofa = [((.108, -.080, 0), .050, .052), ((.145, -.098, 0), .070, .068), ((.176, -.124, 0), .066, .064), ((.192, -.142, 0), .046, .046)]
    volta, nf = monta(t, m, extra=lambda p: mangas(p, fofa, DET))
    saia(m, [(-.236, .136, .068, 0), (-.34, .176, .104, .008), (-.50, .212, .130, .016), (-.535, .218, .134, .017)], n=27, onda=(9, 0), barra="detalhe")
    saia(m, [(-.232, .138, .072, 0), (-.262, .141, .074, 0)], "detalhe", 16, forro=.8)
    colarinho(m, "detalhe", desce=.034, abre=.050)
    for s in (-1, 1):
        m.caixa("detalhe", (.044, .034, .014), (s * .026, -.247, .080), ch=.006, seg=1, rot=(0, 0, s * 12))
    m.caixa("atlas", (.014, .018, .016), (0, -.247, .084), ch=.004, seg=1, cor=OURO)
    crianca(m, .64)
    m.desce = .010
    m.exportar()


# --- calçados ------------------------------------------------------------------------------------
def lona(m, tira=False):
    y = lambda z: .026
    f = Forma(y, n=16, larg=((-.13, .035), (-.08, .037), (-.02, .039), (.05, .048), (.09, .047), (.13, .040)), bico=2.8, alt=(.094, .070, .090), peito=.056, meio=.032, puxa=.34)
    cs, dentro = corte_peito(-.03, .048, .016)
    c = [((0, 0, .072), (0, -.25, .97), None)]
    monta_cabedal(m, f, cortes=cs + c, pinta=lambda q, n, t: t if t != PINT else atlas(GELO) if (q[2] - .072) * .97 - q[1] * .25 > 0 else ("pintura", None, .82) if dentro(q, n) else t)
    monta_sola(m, f, lambda z: 0, y, [(.0, 0, CARAMELO), (.003, .10, GELO), (.003, .62, DET), (.003, .80, GELO), (-.004, 1.02, GELO)])
    return f


@vestido
def tenis_lona():
    m = Peca("tenis_lona", chao=True)
    f = lona(m)
    lingua(m, f, .012, .028, ("pintura", None, .82))
    cadarco(m, (.044, .028, .012, -.004), .034, esp=.008)
    laco(m, -.010)
    q, n = m.toca((.3, .052, -.045), (-1, 0, 0))  # selo redondo do lado
    m.torno("detalhe", [(.015, 0), (.014, .003), (0, .003)], lados=10, lim=30)
    m.pecas[-1]["P"] = m.pecas[-1]["P"] @ giro(0, 0, -90).T + q
    m.exportar()


@vestido
def sapatinho():
    m = Peca("sapatinho", chao=True)
    lona(m)
    for z in (.030, .000):
        cinta(m, "detalhe", z, .022, torce=0, n=6)
    crianca(m, .72)
    m.exportar()


def palmilha(m, f, y, tag=DET):
    p = Pano()
    A = f.pegada(-.003)
    p.aneis([[(x, y(z) - .0002, z) for x, z in A], [(x * .92, y(z) - .003, z * .965) for x, z in A], [(x * .5, y(z) - .004, z * .72) for x, z in A]], [tag, tag], (None, tag))
    if np.mean([np.cross(np.subtract(p.P[b], p.P[a]), np.subtract(p.P[c], p.P[a]))[1] for a, b, c, *_ in p.F]) < 0:
        p.F = [q[::-1] for q in p.F]
    p.solta(m, lim=60)


@vestido
def sandalia():
    m = Peca("sandalia", chao=True)
    y = lambda z: .024 + .030 * lisa(.03, -.09, z)
    f = Forma(y, n=18, larg=((-.13, .030), (-.08, .033), (-.02, .034), (.05, .043), (.09, .042), (.13, .034)), bico=2.6, salto=2.8)
    monta_sola(m, f, lambda z: .004 * lisa(.09, .14, z), y, [(-.003, 0, CARAMELO), (.0015, .15, CARAMELO), (.0015, .92, CARAMELO), (-.003, 1.0, CARAMELO)])
    palmilha(m, f, y, atlas("#E6CBA2"))
    def arco(z0, l, alt, w, comp, torce=0.0):
        def g(u, v):
            a = np.pi * (1 - u)
            zz = z0 + (v - .5) * l + torce * np.cos(a)
            return w * np.sign(np.cos(a)) * abs(np.cos(a)) ** .62 - .002, y(zz) - .008 + alt * np.sin(a) ** .75, zz
        m.grade(comp, g, 12, 1, esp=.005, lim=60)
    arco(.074, .020, .036, .0445, "pintura")
    arco(.030, .018, .052, .0425, "pintura", .016)
    arco(.030, .018, .054, .0425, "pintura", -.016)
    # tira do tornozelo com fivela
    t = np.radians(np.linspace(0, 360, 15)[:-1])
    m.loft("pintura", [[(.037 * r * np.sin(a), h + .010 * np.cos(a), -.076 + .046 * r * np.cos(a)) for a in t] for h, r in ((.092, .96), (.092, 1.06), (.108, 1.03), (.108, .93))], tampas=(False, False), lim=60)
    for s in (-1, 1):
        m.caixa("pintura", (.004, .062, .014), (s * .034, .074, -.080), ch=0, rot=(0, 0, s * -4))
    m.moldura("atlas", (.022, .020), (.013, .011), .004, (.0385, .100, -.068), ch=0, eixo="x", cor=OURO)
    m.exportar()


@vestido
def bota_cano():
    m = Peca("bota_cano", chao=True)
    m.teto = 800
    y = lambda z: .016 + .022 * lisa(.0, -.07, z)
    f = Forma(y, larg=((-.13, .033), (-.08, .035), (-.02, .036), (.05, .045), (.09, .042), (.13, .030)), bico=2.2, alt=(.158, .150, .160), peito=.058, meio=.058, boca=(-.068, .036, .046), puxa=.08, incha=.003, cano=.056)
    c = [((0, 0, z), (0, 0, 1), lambda q, n: q[1] > .07) for z in (-.088, -.052)] + [((0, .075, 0), (0, 1, 0), lambda q, n: abs(q[2] + .070) < .03)]
    monta_cabedal(m, f, (0, .20, .46, .74, 1), cortes=c, pinta=lambda q, n, t: DET if t == PINT and -.088 < q[2] < -.052 and q[1] > .075 and abs(n[0]) > .3 else t, gola=PINT)
    monta_sola(m, f, lambda z: y(z) - .012, y, [(-.002, 0, ESCURO), (.002, .30, ESCURO), (.002, .9, ESCURO), (-.003, 1.05, ESCURO)])
    m.loft("atlas", [[(x * w, h, z * d - .079) for x, z in ((-1, -1), (1, -1), (1, .9), (-1, .9))] for h, w, d in ((0, .024, .026), (.028, .027, .034))], cor=NOGUEIRA, lim=40)
    fita_z = [(-.012, .160), (0, .186), (.012, .160)]
    m.tubo("pintura", [(x, h, -.116) for x, h in fita_z], .004, 4, tom=.8)
    m.exportar()


@vestido
def sapato_couro():
    m = Peca("sapato_couro", chao=True)
    m.teto = 800
    y = lambda z: .013 + .012 * lisa(-.02, -.05, z)
    f = Forma(y, larg=((-.13, .031), (-.08, .033), (-.02, .034), (.05, .043), (.09, .040), (.13, .028)), bico=2.05, alt=(.082, .060, .076), peito=.044, meio=.026, boca=(-.068, .027, .048))
    cs, dentro = corte_peito(-.03, .040, .010)
    c = [((0, 0, .070), (0, -.12, .99), None), ((0, 0, .075), (0, -.12, .99), None)]
    def cor(q, n, t):
        k = (q[2] - .070) * .99 - q[1] * .12
        return t if t != PINT else ("pintura", None, .45) if dentro(q, n) else ("pintura", None, .55) if 0 < k < .005 else t
    monta_cabedal(m, f, cortes=cs + c, pinta=cor, gola=PINT)
    monta_sola(m, f, lambda z: y(z) - .008, y, [(.001, 0, ESCURO), (.0035, .4, ESCURO), (.0035, .9, ("detalhe", None, 1.0)), (-.003, 1.05, ESCURO)])
    m.loft("atlas", [[(x * w, h, z * d - .076) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for h, w, d in ((0, .026, .032), (.018, .028, .035))], cor=ESCURO, lim=40)
    lingua(m, f, .008, .020, ("pintura", None, .6))
    cadarco(m, (.026, .013, .000, -.013), .024, cor=ESCURO, esp=.0055, alt=.003)
    m.exportar()


@produto(600)
def salto_festa(m):
    scarpin(m, "pintura", "detalhe", .082)
    # tira com brilho no tornozelo
    for s in (-1, 1):
        m.caixa("pintura", (.004, .050, .012), (s * .021, .144, -.094), ch=0)
    t = np.arange(12) * 2 * np.pi / 12
    m.loft("detalhe", [[(.032 * r * np.sin(a), h, -.074 + .038 * r * np.cos(a)) for a in t] for h, r in ((.160, .95), (.160, 1.06), (.171, 1.06), (.171, .95))], tampas=(False, False), lim=60)
    m.torno("atlas", [(.009, 0), (.005, .005), (0, .006)], (.033, .1655, -.070), lados=6, eixo="x", cor="#EAF6FA", lim=20)


# --- acessórios ----------------------------------------------------------------------------------
@produto(400, gancho=True)
def cinto(m):
    """Cinto pendurado pela fivela, com a tira dando a volta."""
    m.moldura("detalhe", (.064, .056), (.044, .034), .008, (0, -.028, .006), ch=.002, seg=1, eixo="z")
    m.caixa("detalhe", (.005, .034, .005), (0, -.026, .012), ch=0)
    w = .021
    def tira(pts, tom):
        m.loft("pintura", [[(x - w, y, z - .0025), (x + w, y, z - .0025), (x + w, y, z + .0025), (x - w, y, z + .0025)] for x, y, z in pts], lim=40, tom=tom)
    tira([(0, -.034, -.002), (0, -.20, .008), (.004, -.36, .010), (.006, -.40, .002), (.004, -.36, -.010), (.002, -.20, -.012), (0, -.07, -.012)], 1)
    for y in (-.235, -.262, -.289):
        chapa(m, "atlas", poli(6, .0036, .002, y), .0120, cor=ESCURO)
    for s in (-1, 1):
        chapa(m, "detalhe", [(s * .0165 - .001, -.05), (s * .0165 + .001, -.05), (s * .0165 + .003, -.35), (s * .0165 + .001, -.35)], .0130)
    m.caixa("pintura", (.050, .014, .014), (0, -.078, .002), ch=.002, seg=1, tom=.8)


@produto(520)
def chapeu(m):
    """Aba ondulada, copa amassada e a fita."""
    def aba(u, v):
        t = 2 * np.pi * u
        r = .078 + .072 * v
        return r * 1.0 * np.sin(t), .016 + v * (.012 * np.cos(2 * t) + .004), r * 1.08 * np.cos(t)
    m.grade("pintura", lambda u, v: aba(u, 1 - v), 22, 2, esp=.004, lim=75)
    def copa(y, r, amassa):
        L = []
        for t in np.arange(18) * 2 * np.pi / 18:
            x, z = r * np.sin(t), r * 1.10 * np.cos(t)
            k = amassa * np.exp(-(x / .030) ** 2)
            L.append((x * (1 - .16 * amassa * 20 * max(np.cos(t), 0) ** 3), y - k, z))
        return L
    m.loft("detalhe", [copa(.012, .080, 0), copa(.030, .080, 0), copa(.046, .079, 0)], tampas=(False, False), lim=70)
    m.loft("pintura", [copa(.046, .0775, 0), copa(.085, .074, 0), copa(.112, .062, .012), copa(.108, .034, .020)], tampas=(False, True), lim=60)
    m.caixa("detalhe", (.010, .030, .030), (.080, .030, .010), ch=.003, seg=1)


@produto(500)
def bolsa_pano(m):
    """Sacola de tecido em pé, com a folha estampada e as duas alças."""
    w, h = .25, .26
    acessorios.saco(m, "pintura", [(0, w * .84, .060, 4), (.012, w * .92, .080, 4), (.13, w, .074, 4), (.235, w * .98, .040, 5), (h, w * .97, .030, 5)], 16, lim=60, tampas=(True, False))
    acessorios.saco(m, "pintura", [(h - .05, w * .90, .020, 5), (h, w * .97, .030, 5)], 16, lim=60, tampas=(True, False), tom=.4)
    zf = lambda y: float(np.interp(y, (0, .012, .13, .235, h), (.030, .040, .037, .020, .015)))
    for s in (-1, 1):  # alças
        fpts = [(-.060, .215, s * (zf(.215) + .003)), (-.058, h + .02, s * .016), (-.040, h + .085, s * .010), (.040, h + .085, s * .010), (.058, h + .02, s * .016), (.060, .215, s * (zf(.215) + .003))]
        acessorios.fita(m, "detalhe", fpts, .020, .004, (1, 0, 0) if False else (0, 0, 1))
    f = lambda x, y: (x, y, zf(y) + .0022)
    folha = [(0, .055), (.030, .080), (.046, .115), (.040, .155), (0, .195), (-.040, .155), (-.046, .115), (-.030, .080)]
    P = [f(*p) for p in folha] + [f(0, .115), f(0, .155)]
    m.malha("detalhe", P, [(0, 1, 2, 8), (8, 2, 3, 9), (9, 3, 4), (9, 4, 5), (8, 9, 5, 6), (0, 8, 6, 7)], lim=60, faz_sombra=False)
    g = lambda x, y: (x, y, zf(y) + .0030)
    m.malha("pintura", [g(-.0025, .045), g(.0025, .045), g(.0015, .180), g(-.0015, .180)], [(0, 1, 2, 3)], faz_sombra=False)
    for s in (-1, 1):
        for y in (.090, .120, .150):
            m.malha("pintura", [g(0, y - .003), g(s * .030, y + .018), g(s * .028, y + .022), g(0, y + .003)], [(0, 1, 2, 3) if s > 0 else (3, 2, 1, 0)], faz_sombra=False)


@produto(600)
def oculos_sol(m):
    """Óculos gatinho aberto, apoiado num suporte baixo."""
    m.prisma("atlas", contorno(.115, .060, .010, 2), .012, (0, 0, -.012), ch=.002, seg=1, cor=CREME)
    m.caixa("atlas", (.012, .032, .018), (0, .024, .012), ch=.003, seg=1, cor=CREME)
    z = .024
    for s in (-1, 1):
        aro = [(s * (.034 + a), .040 + b) for a, b in ((-.024, .010), (-.021, -.008), (-.008, -.019), (.010, -.018), (.024, -.006), (.031, .016), (.012, .019), (-.010, .017))]
        dentro = [(x + (s * .034 - x) * .20, y + (.041 - y) * .20) for x, y in aro]
        placa(m, "pintura", aro if s > 0 else aro[::-1], .008, z - .004, ch=.0015)
        chapa(m, "atlas", dentro if s < 0 else dentro, z + .0046, cor="#2B3038")
        chapa(m, "atlas", [(s * .034 + a, .040 + b) for a, b in ((-.012, -.004), (-.006, -.008), (.010, .010), (.004, .012))], z + .0052, cor="#6F8494")
        m.tubo("pintura", [(s * .063, .056, z), (s * .068, .055, z - .010), (s * .066, .053, -.030), (s * .064, .038, -.052)], .0032, 5)
        chapa(m, "detalhe", poli(5, .0042, s * .058, .053), z + .0050)
    m.tubo("pintura", [(-.012, .046, z), (0, .050, z + .002), (.012, .046, z)], .0036, 5)


# --- premium -------------------------------------------------------------------------------------
@vestido
def vestido_gala():
    """Sereia de gala: corpo ajustado, saia que abre em cauda, brilho espalhado e luvinha de tule no ombro."""
    m = Peca("vestido_gala", alcance=.08)
    m.teto = 1300
    larg = reta((-.30, .112), (-.215, .146), (-.165, .124), (-.115, .102), (-.05, .094), (0, .092))
    corpete(m, -.30, larg, frente=.120, costas=.17)
    saia(m, [(-.272, .114, .062, 0), (-.40, .150, .086, 0), (-.58, .132, .078, .002), (-.74, .160, .100, .012), (-.93, .226, .150, .026), (-.965, .234, .156, .028)], n=30, onda=(10, 0), barra="detalhe")
    saia(m, [(-.262, .116, .067, 0), (-.292, .118, .069, 0)], "detalhe", 18, forro=.8)
    r = np.random.default_rng(2)
    for k in range(26):  # pedrinhas, mais juntas em cima
        y = -.32 - .56 * (k / 26) ** 1.2
        l = 1 if k % 3 else -1
        x = r.uniform(-.8, .8) * float(np.interp(y, (-.93, -.74, -.58, -.40, -.30), (.17, .13, .11, .13, .10)))
        q, n = m.toca((x, y, l * .5), (0, 0, -l))
        if q is None:
            continue
        e = .008 if k % 2 else .0055
        c = q + n * .0045
        m.malha("detalhe", [c + [0, e, 0], c + [-e * l * .7, 0, 0], c - [0, e, 0], c + [e * l * .7, 0, 0]], [(0, 1, 2, 3)], faz_sombra=False)
    m.malha("atlas", [(0, -.262, .076), (-.013, -.277, .078), (0, -.292, .076), (.013, -.277, .078), (0, -.277, .086)], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], cor="#EAF6FA", lim=10)
    m.exportar()


@vestido
def terno():
    m = Peca("terno")
    m.teto = 1200
    pernas(m, [(0, .140, .050, .050), (-.11, .150, .060, .062), (-.175, .156, .066, .070)], [(-.215, .080, .073, .068), (-.40, .080, .062, .062), (-.62, .080, .054, .056)], ("pintura", None, .92))
    for s in (-1, 1):
        risco(m, [(s * .078, y) for y in (-.24, -.42, -.612)], "pintura", .005, tom=.6, alt=.003, borda=.003)
    abaixa(m, 0, -.300)
    paleto(m, -.49)
    peito_v(m, "atlas", -.027, .052, -.215, cor="#F7F4EC")
    peito_v(m, "pintura", -.150, .021, -.224, .009, tom=.80)  # colete
    fpano(m, "detalhe", [(0, -.045), (0, -.120), (0, -.175)], [.014, .022, .022], alt=.013, borda=.007)
    remendo(m, "detalhe", [(-.014, -.026), (.014, -.026), (.009, -.050), (-.009, -.050)], alt=.016, borda=.007)
    lapelas(m, "pintura", tom=.72)
    risco(m, [(.002, -.215), (.010, -.34), (.008, -.440)], "pintura", .006, tom=.5)
    botoes(m, .016, (-.245, -.300), ESCURO, .009)
    for s in (-1, 1):
        remendo(m, "pintura", [(s * .058, -.325), (s * .132, -.318), (s * .132, -.350), (s * .058, -.357)], alt=.006, tom=.78)
    remendo(m, "detalhe", [(.070, -.150), (.112, -.146), (.106, -.126), (.094, -.136), (.084, -.122), (.076, -.136)], alt=.006)
    m.exportar()


@produto(900)
def bolsa_couro(m):
    bolsa(m, "pintura", "pintura", .235, .165, .090)
    for x0, x1 in ((-.080, -.074), (.074, .080)):  # costura clara na frente
        chapa(m, "detalhe", [(x0, .012), (x1, .012), (x1, .060), (x0, .060)], .0465)
    m.torno("detalhe", [(.017, 0), (.016, .004), (0, .005)], (0, .078, .052), lados=12, eixo="z", lim=40)
    m.tubo("detalhe", [(.058, .172, .004), (.066, .150, .030), (.068, .120, .052)], .0022, 4)  # berloque
    m.torno("detalhe", [(0, -.012), (.010, 0), (0, .012)], (.068, .108, .054), lados=6, lim=20)


@produto(900)
def colar(m):
    """Busto baixo de veludo com o colar e a gota."""
    m.prisma("atlas", contorno(.120, .085, .020, 3), .010, (0, 0, -.006), ch=.002, seg=1, cor="#3A2A33")
    acessorios.saco(m, "atlas", [(.010, .118, .056, 2.2, 0, -.006), (.040, .140, .060, 2.4, 0, -.006), (.075, .150, .052, 2.6, 0, -.010), (.100, .110, .046, 2.3, 0, -.014), (.118, .052, .044, 2, 0, -.016), (.150, .046, .042, 2, 0, -.016), (.156, .038, .036, 2, 0, -.016)], 14, lim=70, cor="#4A3440")
    zf = lambda x, y: float(np.interp(y, (.040, .075, .100, .118, .150), (.024, .016, .009, .006, .005))) * max(.1, 1 - .9 * (abs(x) / .075) ** 2.4) + .003
    P = []
    for a in np.radians(np.linspace(-80, 80, 13)):
        x, y = .044 * np.sin(a), .118 - .048 * (np.cos(a) - .17) / .83
        P.append((x, y, zf(x, y)))
    for i, q in enumerate(P):
        r = .0042 + .0024 * (1 - abs(i - 6) / 6)
        m.torno("pintura", [(0, -r), (.85 * r, -.5 * r), (.85 * r, .5 * r), (0, r)], q, lados=6, lim=60)
    m.tubo("pintura", [P[0], (-.030, .124, .000), (-.024, .132, -.008), (.024, .132, -.008), (.030, .124, .000), P[-1]], .0018, 3)
    x, y, z = P[6]
    m.torno("detalhe", [(0, -.020), (.008, -.012), (.0095, -.004), (.005, .008), (0, .014)], (0, y - .022, z + .006), lados=7, lim=25)


@produto(500)
def anel(m):
    """Caixinha aberta com o anel na almofada."""
    w, d = .072, .064
    m.prisma("atlas", contorno(w, d, .008, 2), .030, (0, 0, 0), ch=.003, seg=1, cor="#7C2F45")
    m.prisma("atlas", contorno(w - .010, d - .010, .006, 2), .003, (0, .029, 0), ch=0, cor="#F2E4DC")
    ini = len(m.pecas)
    m.prisma("atlas", contorno(w, d, .008, 2), .022, (0, 0, 0), ch=.003, seg=1, cor="#7C2F45")
    m.prisma("atlas", contorno(w - .010, d - .010, .006, 2), .002, (0, -.0015, 0), ch=0, cor="#F2E4DC")
    move(m, ini, (0, .062, -.040), (-105, 0, 0))
    m.tubo("pintura", [(.0165 * np.cos(t), .046 + .0165 * np.sin(t), .002) for t in np.arange(14) * 2 * np.pi / 14], .0030, 5, fechado=True)
    m.torno("detalhe", [(0, .0), (.0095, .010), (.0070, .014), (0, .0150)], (0, .061, .002), lados=8, lim=15)
    for s in (-1, 1):
        m.tubo("pintura", [(s * .004, .060, .002), (s * .0085, .070, .002)], .0014, 3)
    chapa(m, "atlas", ret(.020, .006, .001, 0, .015), d / 2 + .0006, cor=OURO)


@produto(500)
def perfume(m):
    """Vidro facetado com o líquido na cor do produto, gola dourada e tampa redonda."""
    P = [(-.030, -.016), (-.020, -.024), (.020, -.024), (.030, -.016), (.030, .016), (.020, .024), (-.020, .024), (-.030, .016)]
    A = lambda y, k: [(x * k, y, z * k) for x, z in P[::-1]]
    m.loft("pintura", [A(0, .92), A(.005, 1), A(.062, 1), A(.074, .62), A(.078, .34)], lim=25)
    chapa(m, "atlas", ret(.034, .030, .002, 0, .034), .0246, cor=CREME)
    chapa(m, "detalhe", estrela(.0075, .5, 8, 0, .039), .0252)
    chapa(m, "atlas", ret(.022, .003, .0005, 0, .025), .0252, cor=ESCURO)
    m.cilindro("detalhe", .0115, .010, (0, .077, 0), lados=10, ch=.001, seg=1)
    m.torno("detalhe", [(0, .086), (.012, .088), (.018, .100), (.016, .112), (.008, .119), (0, .120)], lados=10, lim=50)
    m.tubo("detalhe", [(.012 * np.cos(t), .079, .012 * np.sin(t)) for t in np.arange(8) * np.pi / 4], .0022, 4, fechado=True)
    for s in (-1, 1):
        chapa(m, "detalhe", [(0, .074), (s * .016, .080), (s * .016, .066)], .0215)


if __name__ == "__main__":
    for i in sys.argv[1:] or PRODUTOS:
        try:
            PRODUTOS[i]()
        except Exception as e:  # segue com os outros e mostra onde parou
            import traceback
            print("!!!", i, traceback.format_exc().splitlines()[-1], "|", traceback.format_exc().splitlines()[-3].strip()[:110])
