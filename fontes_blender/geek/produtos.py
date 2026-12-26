"""Os produtos da loja geek (assets/modelos/produtos/geek/). `pintura` e `detalhe` brancos, o resto em `atlas`; pivôs de
ESPORTES.md (mesa/estante: centro da base, frente +Z; gancho: y=0 no alto; cabide: y=0 na gola).
Uso: python fontes_blender/geek/produtos.py [ids...]"""
import sys
from figuras import *  # noqa: F401,F403
from figuras import MAROLA, LUMA, Pinta, OURO, ACO, LAMINA, OLHO
from pecas_oficina import chapa, deitada, estrela, onda, pacote, placa, volume
import acessorios
import roupas
from roupas import ESC, PINT, DET, G, FUNDO, LARG, LONGA, CURTA, Pano, Peca, Tronco, mangas, monta, v_gola, reta, gola, remendo, ziper, poli

PASTA = roupas.PASTA = "assets/modelos/produtos/geek/"
BRANCO = ("#FFFFFF", 0, .6, None)
CREME, ESCURO, PAPEL, CARTAO = "#F4EBDD", "#26252E", "#F3EBDA", "#CDA978"
PRODUTOS = {}


def produto(limite=450, gancho=False, alcance=.05, sombra=.5):
    def deco(f):
        def faz():
            m = Modelo(f.__name__, PASTA + f.__name__ + ".glb", {"pintura": BRANCO, "detalhe": BRANCO}, sombra=sombra, alcance=alcance, chao=not gancho)
            f(m)
            acessorios.acerta(m, (None, None, None), gancho)
            n = m.exportar()
            if n > limite:
                print(f"   AVISO {m.id}: {n} triângulos, limite {limite}")
        PRODUTOS[f.__name__] = faz
        return f
    return deco


def vestido(f):  # roupa: o próprio Peca exporta
    PRODUTOS[f.__name__] = f
    return f


# --- bonecos -------------------------------------------------------------------------------------
def pe_de_figura(m, r=.062, cor="#2B3350"):
    m.torno("atlas", [(r, 0), (r * 1.03, .004), (r * .94, .014), (0, .014)], lados=12, cor=cor, lim=40)


def espada_de_pe(m, ini, mao, pose):
    """A figura da loja segura a espada em pé, pra caber duas lado a lado. pose: o giro que figuras.py deu."""
    for p in m.pecas[ini:]:
        p["P"] = (p["P"] - mao) @ giro(*pose) @ giro(4, 50, 4).T + mao + [.004, -.012, .004]


@produto(1550, alcance=.04)
def fig_marola(m):
    c = Pinta(None, None, 7, fixa=False)
    pe_de_figura(m)
    for nome, f in MAROLA.items():
        ini = len(m.pecas)
        if nome != "base":
            f(m, c)
        if nome == "espada":
            espada_de_pe(m, ini, np.array([-.083, .203, .029]), (14, 0, 38))
    move(m, 0, esc=.86)


@produto(1550, alcance=.04)
def fig_raposa(m):
    c = Pinta(None, None, 7, fixa=False)
    pe_de_figura(m, cor="#37265C")
    for nome, f in LUMA.items():
        ini = len(m.pecas)
        if nome != "base":
            f(m, c)
        if nome == "espada":
            espada_de_pe(m, ini, np.array([-.074, .188, .031]), (12, 0, 30))
    move(m, 0, esc=.86)


def quindim(m, d=1, base=True):
    """Robô Quindim: corpo de forma de pudim, chapéu de confeiteiro e luvas de forno. d: capricho (lados). Altura ~0,30."""
    n = (6, 8)[d - 1] if d < 3 else 14
    if base:
        pe_de_figura(m, .066, ESCURO)
    y0 = .014 if base else 0
    for s in (-1, 1):
        m.caixa("detalhe", (.040, .024, .056), (s * .032, y0 + .012, .006), ch=.006, seg=d)
        m.cilindro("atlas", .010, .030, (s * .030, y0 + .022, 0), lados=6, ch=0, cor=ACO)
        m.cilindro("pintura", .016, .014, (s * .030, y0 + .030, 0), lados=n, ch=.003, seg=1)
        # braço: ombro redondo, cano e luva de forno
        bolha(m, "pintura", (.018, .018, .018), (s * .066, y0 + .118, 0), n, 4)
        m.tubo("atlas", [(s * .068, y0 + .112, 0), (s * .080, y0 + .088, .004), (s * .080, y0 + .070, .014)], .008, 6, cor=ACO)
        saco(m, "detalhe", [(y0 + .030, .018, .014, 2.4, s * .081, .020), (y0 + .040, .030, .022, 2.6, s * .081, .020), (y0 + .064, .026, .022, 2.6, s * .080, .018), (y0 + .074, .032, .027, 2.6, s * .080, .016)], n)
    # corpo: pudim de ponta-cabeça, com a calda escorrendo
    m.torno("pintura", [(0, y0 + .040), (.050, y0 + .042), (.060, y0 + .056), (.054, y0 + .120), (.046, y0 + .132), (0, y0 + .134)], lados=n + 4, lim=48)
    t = np.arange(12) * 2 * np.pi / 12
    desce = [.104 if i % 2 else (.086 if i % 4 == 0 else .094) for i in range(12)]
    r = lambda y: np.interp(y, (.056, .120, .132), (.0605, .0545, .0465)) + .002
    P = [(r(.128) * np.cos(a), y0 + .128, r(.128) * np.sin(a)) for a in t] + [(r(q) * np.cos(a), y0 + q, r(q) * np.sin(a)) for a, q in zip(t, desce)]
    m.malha("atlas", P, [(i, (i + 1) % 12, 12 + (i + 1) % 12, 12 + i) for i in range(12)], cor="#8A4B22", lim=70)
    # painel do peito
    m.caixa("detalhe", (.044, .030, .010), (0, y0 + .070, .055), ch=.004, seg=1)
    chapa(m, "atlas", ret(.014, .014, .007, -.010, y0 + .070, 2), .0604, cor="#E8443A")
    chapa(m, "atlas", ret(.012, .005, .001, .010, y0 + .074), .0604, cor="#4BE0C4")
    chapa(m, "atlas", ret(.012, .005, .001, .010, y0 + .066), .0604, cor=OURO)
    # cabeça: caixa de cantos moles com visor e olhos de lâmpada
    m.caixa("pintura", (.106, .066, .078), (0, y0 + .172, 0), ch=.016, seg=2)
    m.caixa("atlas", (.084, .038, .008), (0, y0 + .172, .037), ch=.0035, seg=1, cor=ESCURO)
    for s in (-1, 1):
        chapa(m, "atlas", oval(.018, .022, 10, s * .020, y0 + .173), .0415, cor="#FFE98A")
        m.cilindro("detalhe", .015, .012, (s * .052 - (.012 if s < 0 else 0), y0 + .172, 0), "x", lados=n, ch=.002, seg=1)
    chapa(m, "atlas", [(-.008, y0 + .161), (0, y0 + .158), (.008, y0 + .161), (0, y0 + .1555)], .0415, cor="#FFE98A")
    # chapéu de confeiteiro
    m.cilindro("atlas", .034, .020, (0, y0 + .202, 0), lados=n + 2, ch=0, cor="#FFFFFF")
    m.torno("atlas", [(.034, y0 + .220), (.049, y0 + .232), (.046, y0 + .250), (.026, y0 + .262), (0, y0 + .264)], lados=n + 2, cor="#FFFFFF", lim=60)
    m.tubo("detalhe", [(.0352 * np.cos(a), y0 + .208, .0352 * np.sin(a)) for a in np.arange(n + 2) * 2 * np.pi / (n + 2)], .003, 3, fechado=True)


@produto(1100, alcance=.04)
def fig_quindim(m):
    quindim(m)


@produto(1100, alcance=.04)
def fig_cavaleiro(m):
    """Dom Bolota: baixinho, elmo de bolota, escudo redondo e lança de galho."""
    pe_de_figura(m, .060, "#4A3428")
    n = 8
    for s in (-1, 1):
        saco(m, "atlas", [(.014, .032, .048, 2.6, s * .024, .006), (.026, .032, .044, 2.6, s * .024, .004), (.036, .024, .026, 2, s * .024, -.002), (.060, .026, .026, 2, s * .022, -.002)], n, cor="#6B4A33")
    saco(m, "pintura", [(.052, .076, .056, 2.4), (.072, .084, .064, 2.4), (.110, .074, .056, 2.3), (.126, .044, .036, 2)], 10)
    saco(m, "atlas", [(.066, .088, .068, 2.4), (.078, .088, .068, 2.4)], 10, cor="#6B4A33")
    m.caixa("atlas", (.018, .016, .006), (0, .072, .036), ch=.002, seg=1, cor=OURO)
    chapa(m, "detalhe", [(-.020, .118), (.020, .118), (.017, .088), (0, .080), (-.017, .088)], .0325)
    # cabeça com barbona e elmo de bolota
    C, Rr = (0, .165, 0), (.046, .042, .042)
    bolha(m, "atlas", Rr, C, 10, 6, cor="#F0BE95")
    c = Pinta(None, None, 8, fixa=False)
    for s in (-1, 1):
        adesivo(m, c(OLHO), C, Rr, s * 24, 2, oval(.012, .017, 8))
        mecha(m, c("#E9E2D2"), [(s * .002, .158, .044), (s * .022, .154, .046), (s * .036, .162, .036)], [.0075, .007, .001], 5)
    saco(m, "atlas", [(.108, .012, .010, 2, 0, .046), (.128, .044, .030, 2, 0, .036), (.150, .070, .046, 2, 0, .022), (.160, .076, .040, 2, 0, .012)], 8, cor="#E9E2D2")
    bolha(m, "atlas", (.008, .007, .008), (0, .165, .043), 6, 4, cor="#E39A78")
    m.torno("pintura", [(.050, .176), (.056, .180), (.054, .196), (.040, .216), (.018, .228), (0, .231)], lados=12, lim=60)
    m.torno("detalhe", [(.055, .174), (.060, .178), (.060, .186), (.055, .190)], lados=12)
    m.cilindro("atlas", .006, .022, (0, .228, 0), lados=6, ch=0, cor="#6B4A33")
    for s in (-1, 1):
        membro(m, c("traje"), [(s * .038, .112, 0), (s * .056, .098, .010), (s * .058, .088, .028)], [.013, .012, .011], 7)
        bolha(m, "atlas", (.012, .012, .012), (s * .058, .086, .034), 7, 4, cor="#6B4A33")
    # escudo e lança
    m.torno("detalhe", [(.036, 0), (.034, .006), (0, .011)], (.060, .088, .044), lados=12, eixo="z", lim=50)
    m.torno("atlas", [(.011, .006), (.010, .013), (0, .017)], (.060, .088, .044), lados=8, eixo="z", cor=OURO)
    m.tubo("atlas", [(-.058, .012, .036), (-.058, .232, .036)], .0045, 6, cor="#8A5836")
    recorte(m, "atlas", [(-.058, .266), (-.071, .240), (-.058, .226), (-.045, .240)], .006, .033, .0015, 1, cor=LAMINA)


def abelha(m, d=1):
    """Sargento Zum: capacete de vidro, listras e jato nas costas. Altura ~0,25."""
    n = 8 * d
    for s in (-1, 1):
        saco(m, "detalhe", [(.012, .030, .046, 2.6, s * .024, .008), (.024, .030, .042, 2.6, s * .024, .006), (.036, .022, .024, 2, s * .023, 0), (.056, .022, .022, 2, s * .021, 0)], n)
    # corpo listrado
    L = [(.046, .050, .046), (.058, .080, .070), (.072, .090, .078), (.086, .092, .080), (.100, .086, .074), (.114, .070, .062), (.124, .044, .040)]
    for k in range(6):
        saco(m, "pintura" if k % 2 else "detalhe", [L[k], L[k + 1]], n + 4, (k == 0, k == 5), lim=80)
    C, Rr = (0, .164, 0), (.050, .044, .044)
    bolha(m, "pintura", Rr, C, n + 4, 6)
    c = Pinta(None, None, 8, fixa=False)
    for s in (-1, 1):
        adesivo(m, c(OLHO), C, Rr, s * 26, 0, oval(.021, .028, 9))
        adesivo(m, c("#FFFFFF"), C, Rr, s * 26 - 4, 8, oval(.008, .011, 6), 1.024)
        m.tubo("detalhe", [(s * .016, .204, .010), (s * .024, .226, .016), (s * .036, .234, .022)], .0032, 5)
        bolha(m, "detalhe", (.0075, .0075, .0075), (s * .038, .235, .023), 6, 4)
        membro(m, c("capa"), [(s * .038, .108, .004), (s * .056, .096, .014), (s * .062, .108, .030)], [.010, .010, .009], 7)
        bolha(m, "atlas", (.012, .012, .012), (s * .063, .114, .034), 7, 4, cor="#FFFFFF")
        # asas abertas
        P = [(s * x, y) for x, y in oval(.058, .040, 9, .050, .138, 2.2)]
        ini = len(m.pecas)
        recorte(m, "atlas", P, .003, -.0015, 0, cor="#DDF1F7")
        move(m, ini, (0, 0, -.044), (0, s * 22, s * 14))
        m.cilindro("atlas", .012, .044, (s * .016, .072, -.048), lados=7, ch=.004, seg=1, cor=ACO)
    adesivo(m, c("#8E3A3A"), C, Rr, 0, -26, [(-.012, .003), (0, -.003), (.012, .003), (0, .0005)])
    # capacete: aro e viseira erguida
    m.tubo("atlas", [(.046 * np.cos(a), .128, .042 * np.sin(a)) for a in np.arange(12) * np.pi / 6], .006, 5, fechado=True, cor="#FFFFFF")
    chapa(m, "atlas", estrela(.013, .5, 5, .020, .098), .0405, cor=OURO)


@produto(1100, alcance=.04)
def fig_abelha(m):
    pe_de_figura(m, .060, "#2F3D66")
    abelha(m)


@produto(500)
def boneco_caixa(m):
    """Cabeçudo dentro da caixa com janela."""
    w, h, d, e = .125, .175, .095, .003
    m.caixa("atlas", (w, h, e), (0, h / 2, -d / 2 + e / 2), ch=0, cor=CREME)
    for s in (-1, 1):
        m.caixa("pintura", (e, h, d), (s * (w - e) / 2, h / 2, 0), ch=0)
    for y in (e / 2, h - e / 2):
        m.caixa("pintura", (w, e, d), (0, y, 0), ch=0)
    m.moldura("pintura", (w, h), (.100, .112), e, (0, h / 2, d / 2 - e), ch=0, eixo="z", desloca=(0, .010))
    chapa(m, "detalhe", ret(.100, .026, .004, 0, .020), d / 2 + .0006)
    chapa(m, "atlas", ret(.060, .008, .002, -.008, .020), d / 2 + .001, cor="#FFFFFF")
    chapa(m, "atlas", estrela(.011, .55, 6, .040, .020), d / 2 + .001, cor="#FFD23F")
    C, R_ = (0, .108, .006), (.040, .036, .034)
    bolha(m, "atlas", R_, C, 10, 6, cor="#E8B48C")
    c = Pinta(None, None, 8, fixa=False)
    for s in (-1, 1):
        adesivo(m, c(OLHO), C, R_, s * 26, -4, oval(.014, .018, 8))
    calota(m, c("traje"), C, R_, 1.13, 18, 10, (-8, 0, 0))
    saco(m, "detalhe", [(.030, .034, .026), (.052, .042, .030), (.076, .022, .020)], 8)
    for s in (-1, 1):
        saco(m, "pintura", [(.003, .020, .026, 2.4, s * .011, .004), (.034, .016, .018, 2, s * .010, 0)], 6)


# --- miniaturas ----------------------------------------------------------------------------------
def dragao(m, n=8, d=1.0, corpo="pintura", barriga="detalhe", **k):
    """Fumacinha: sentado, asas abertas, rabo em volta. Altura ~0,20."""
    kw = dict(lim=75)
    m.tubo(corpo, [(0, .040, -.030), (0, .062, -.012), (0, .092, .002), (0, .120, .010), (0, .140, .022)], [.026, .040, .034, .024, .021], n + 1, **kw)
    m.tubo(barriga, [(0, .036, -.002), (0, .066, .016), (0, .098, .022), (0, .122, .024)], [.010, .024, .018, .009], n, **kw)
    # rabo
    m.tubo(corpo, [(0, .034, -.040), (.034, .020, -.060), (.074, .012, -.034), (.078, .010, .014), (.050, .010, .044)], [.024, .018, .013, .009, .003], n - 1, **kw)
    recorte(m, barriga, [(-.012, 0), (0, .020), (.012, 0), (0, -.008)], .006, 0, 0)
    move(m, len(m.pecas) - 1, (.040, .012, .050), (90, 0, 70))
    for s in (-1, 1):
        bolha(m, corpo, (.016, .024, .030), (s * .034, .026, .004), n - 1, 4)
        bolha(m, corpo, (.013, .008, .020), (s * .036, .008, .028), n - 2, 3)
        m.tubo(corpo, [(s * .026, .092, .016), (s * .038, .072, .034), (s * .030, .060, .046)], [.011, .009, .007], 6, **kw)
        # asa: três dedos com membrana
        P = [(.018, .104, -.020), (.060, .172, -.050), (.108, .176, -.066), (.114, .128, -.060), (.086, .112, -.050), (.074, .086, -.044), (.046, .086, -.034)]
        F = [(0, 5, 6), (0, 4, 5), (0, 3, 4), (0, 2, 3), (0, 1, 2)]
        P = [(s * x, y, z) for x, y, z in P]
        F = F if s > 0 else [f[::-1] for f in F]
        m.malha(barriga, P, F, lim=20)
        m.malha(barriga, P, [f[::-1] for f in F], lim=20, faz_sombra=False)
        m.tubo(corpo, [P[0], P[1], P[2]], [.008, .006, .002], 5, **kw)
        m.tubo(barriga, [(s * .013, .182, .014), (s * .024, .200, .002), (s * .024, .212, -.012)], [.006, .0045, .001], 5, **kw)
    # cabeça
    bolha(m, corpo, (.030, .026, .028), (0, .162, .026), n + 1, 5)
    bolha(m, corpo, (.021, .015, .022), (0, .152, .052), n, 4)
    c = Pinta(None, None, 8, fixa=False)
    for s in (-1, 1):
        adesivo(m, c("#FFFFFF"), (0, .162, .026), (.030, .026, .028), s * 34, 20, oval(.015, .018, 8), 1.01)
        adesivo(m, c(OLHO), (0, .162, .026), (.030, .026, .028), s * 32, 18, oval(.008, .012, 7), 1.03)
        chapa(m, "atlas", oval(.005, .004, 5, s * .008, .158), .0738, cor=OLHO)
    for y, z in ((.186, .010), (.150, -.006), (.112, -.028), (.074, -.050)):  # crista
        m.malha(barriga, [(0, y + .014, z - .010), (.004, y - .006, z - .002), (-.004, y - .006, z - .002), (0, y - .004, z + .010)], [(0, 1, 2), (0, 3, 1), (0, 2, 3)], lim=10)


@produto(900, alcance=.04)
def mini_dragao(m):
    dragao(m, 7)
    move(m, 0, esc=.78)
    m.torno("atlas", [(.074, -.012), (.078, -.008), (.072, 0), (0, .002)], lados=12, cor="#6E6A66", lim=30)


def nave(m, n=8, corpo="pintura", faixa="detalhe"):
    """Zumbinave: abdome listrado, cabine de vidro, asas e ferrão a laser na frente (+Z)."""
    A = [(-.085, .012, .012), (-.070, .030, .028), (-.045, .040, .036), (-.020, .044, .040), (.005, .042, .038), (.030, .034, .031), (.050, .022, .020)]
    def anel(z, a, b):
        return [(a * np.cos(t), b * np.sin(t), z) for t in np.arange(n + 2) * 2 * np.pi / (n + 2)]
    for k in range(6):
        casca(m, faixa if k in (1, 3) else corpo, [anel(*A[k]), anel(*A[k + 1])], (k == 0, k == 5), lim=80)
    m.torno("atlas", [(.012, 0), (.008, .018), (0, .046)], (0, -.002, .048), lados=8, eixo="z", cor=ACO, lim=60)
    bolha(m, "atlas", (.026, .024, .034), (0, .030, .012), n, 5, cor="#9ADCEB")
    m.tubo(faixa, [(.027 * np.cos(t), .030, .012 + .035 * np.sin(t)) for t in np.arange(10) * 2 * np.pi / 10], .0035, 4, fechado=True)
    for s in (-1, 1):
        for z, w, g in ((-.012, .078, 12), (-.048, .052, 28)):
            ini = len(m.pecas)
            recorte(m, "atlas", oval(w, .034, 9, s * w * .52, 0, 2.4), .004, -.002, 0, cor="#E6F4F8")
            move(m, ini, (s * .034, .010, z), (90, s * -g, s * 12))
        m.cilindro("atlas", .011, .034, (s * .024, -.022, -.092), "z", lados=8, ch=.002, seg=1, cor=ACO)
        m.torno("atlas", [(.008, 0), (.006, -.010), (0, -.020)], (s * .024, -.022, -.092), lados=7, eixo="z", cor="#FFB02E", vira=True)
        m.tubo(faixa, [(s * .012, .010, .054), (s * .022, .030, .070), (s * .030, .032, .082)], .0025, 4)


@produto(750, alcance=.04)
def mini_nave(m):
    nave(m)
    move(m, 0, (0, .085, 0), (0, 24, 10), .92)
    m.cilindro("atlas", .004, .055, (0, 0, 0), lados=6, ch=0, cor=ACO)
    m.torno("atlas", [(.050, 0), (.052, .004), (.046, .010), (0, .011)], lados=12, cor=ESCURO, lim=40)


@produto(950, alcance=.03)
def mini_herois(m):
    """Guerreiro, maga e ladino na mesma cartela de base."""
    m.prisma("detalhe", contorno(.220, .080, .030, 3), .010, (0, 0, 0), ch=.003, seg=1)
    kw = dict(lim=70)
    for k, x in enumerate((-.070, 0, .070)):
        m.cilindro("atlas", .028, .006, (x, .010, 0), lados=10, ch=.002, seg=1, cor="#6E6A66")
        y = .016
        saco(m, "pintura", [(y, .036 if k == 1 else .030, .032, 2, x), (y + .030, .026, .022, 2.2, x), (y + .054, .032, .022, 2.2, x), (y + .064, .014, .014, 2, x)], 7)
        bolha(m, "pintura", (.013, .014, .013), (x, y + .076, 0), 7, 4)
        if k == 0:
            m.torno("pintura", [(.015, 0), (.014, .010), (0, .018)], (x, y + .078, 0), lados=7, **kw)
            recorte(m, "atlas", [(x - .026, y + .010), (x - .020, y + .010), (x - .020, y + .070), (x - .023, y + .080), (x - .026, y + .070)], .004, .012, 0, cor=ACO)
            m.cilindro("detalhe", .015, .005, (x + .018, y + .036, .012), "z", lados=8, ch=0)
        elif k == 1:
            m.torno("pintura", [(.026, 0), (.024, .003), (.013, .005), (.008, .024), (0, .040)], (x, y + .084, 0), lados=8, lim=40)
            m.tubo("atlas", [(x + .024, y, .010), (x + .024, y + .082, .010)], .0025, 5, cor="#8A5836")
            bolha(m, "atlas", (.007, .007, .007), (x + .024, y + .088, .010), 6, 4, cor="#4BE0C4")
        else:
            m.torno("pintura", [(.018, 0), (.017, .012), (.008, .024), (0, .026)], (x, y + .068, -.003), lados=7, **kw)
            for s in (-1, 1):
                recorte(m, "atlas", [(x + s * .020, y + .048), (x + s * .023, y + .040), (x + s * .023, y + .022), (x + s * .017, y + .022), (x + s * .017, y + .040)], .003, .014, 0, cor=ACO)


# --- caixas de papelão -----------------------------------------------------------------------------
def caixa_em_pe(m, w, h, d, arte, tampa=.55):
    """Caixa de jogo de pé: arte na frente, título e tarja na lateral."""
    m.caixa("pintura", (w, h, d), (0, h / 2, 0), ch=.003, seg=1)
    for s in (-1, 1):
        X = s * (w / 2 + .0006)
        P = [(X, h * .08, d * .34), (X, h * .08, -d * .34), (X, h * .92, -d * .34), (X, h * .92, d * .34)]
        m.malha("detalhe", P if s > 0 else P[::-1], [(0, 1, 2, 3)], faz_sombra=False)
    m.malha("atlas", [(-w / 2 + .012, h + .0006, d * .3), (w / 2 - .012, h + .0006, d * .3), (w / 2 - .012, h + .0006, -d * .3), (-w / 2 + .012, h + .0006, -d * .3)], [(0, 1, 2, 3)], cor="#FFFFFF", tom=.9, faz_sombra=False)
    arte(d / 2 + .0006)


@produto(450)
def jogo_grande(m):
    w, h = .28, .28
    def arte(z):
        chapa(m, "atlas", ret(w - .020, h - .020, .006, 0, h / 2), z, cor=CREME)
        chapa(m, "detalhe", oval(.13, .13, 16, .040, .170), z + .0005)
        for x, a, cor in ((-.070, .120, "#7FB59A"), (.050, .095, "#4E8B6B"), (-.010, .070, "#35614C")):  # serra em camadas
            chapa(m, "atlas", [(max(x - .110, -w / 2 + .012), .034), (min(x + .110, w / 2 - .012), .034), (x + .030, a), (x, a + .022), (x - .034, a - .010)], z + .001 + .0004 * (.12 - a) * 10, cor=cor)
        chapa(m, "pintura", ret(.22, .050, .012, 0, .222, 2), z + .002)
        for i, (x, t) in enumerate(((-.072, .034), (-.026, .046), (.028, .046), (.074, .032))):
            chapa(m, "atlas", ret(t, .020, .004, x, .222), z + .0026, cor="#FFFFFF")
        chapa(m, "atlas", ret(w - .020, .022, .004, 0, .022), z + .002, cor=ESCURO)
        for k in range(3):
            chapa(m, "atlas", oval(.013, .013, 8, -.100 + k * .022, .022), z + .0026, cor=("#F2C04A", "#FFFFFF", "#4BE0C4")[k])
        chapa(m, "atlas", [(-.092, .052), (-.074, .052), (-.077, .066), (-.074, .080), (-.083, .090), (-.092, .080), (-.089, .066)], z + .0026, cor="#E8443A")  # peão
    caixa_em_pe(m, w, h, .075, arte)


@produto(450)
def jogo_rapido(m):
    w, h = .150, .200
    def arte(z):
        for k in range(8):  # raios de festa
            P = [(0, .104)]
            for a in np.radians([45 * k + 4, 45 * k + 24]):
                r = min((w / 2 - .006) / max(abs(np.cos(a)), 1e-6), (.098 if np.sin(a) < 0 else h - .110) / max(abs(np.sin(a)), 1e-6))
                P.append((r * np.cos(a), .104 + r * np.sin(a)))
            chapa(m, "detalhe", P, z)
        chapa(m, "atlas", oval(.086, .086, 14, 0, .104), z + .0006, cor="#FFFFFF")
        for s in (-1, 1):
            chapa(m, "atlas", oval(.012, .018, 7, s * .017, .114), z + .0012, cor=ESCURO)
        chapa(m, "atlas", [(-.026, .098), (.026, .098), (.018, .082), (0, .076), (-.018, .082)], z + .0012, cor="#E8443A")
        chapa(m, "atlas", ret(.118, .028, .010, 0, .174, 2), z + .0012, cor=ESCURO)
        for x, k in ((-.036, .024), (-.006, .024), (.030, .036)):
            chapa(m, "detalhe", ret(k, .011, .002, x, .174), z + .0018)
    caixa_em_pe(m, w, h, .055, arte)


@produto(450)
def quebra_cabeca(m):
    w, h = .25, .18
    def arte(z):
        chapa(m, "atlas", ret(w - .012, h - .012, .004, 0, h / 2), z, cor="#BFE3EE")
        chapa(m, "atlas", oval(.040, .040, 12, .070, .132), z + .0005, cor="#FFD23F")
        chapa(m, "detalhe", [(x, y + .006) for x, y in onda(w - .012, 0, .070, .012, 12)], z + .001)
        chapa(m, "pintura", [(x, y + .006) for x, y in onda(w - .012, 0, .040, -.010, 12)], z + .0015)
        # peça solta em destaque
        p = [(-.022, -.022), (-.006, -.022), (-.008, -.032), (.008, -.032), (.006, -.022), (.022, -.022), (.022, .022), (-.022, .022)]
        chapa(m, "atlas", [(x - .070, y + .120) for x, y in p], z + .002, cor="#FFFFFF")
        chapa(m, "atlas", ret(.070, .020, .004, .070, .026), z + .002, cor=ESCURO)
        chapa(m, "atlas", ret(.050, .008, .002, .070, .026), z + .0025, cor="#FFFFFF")
    caixa_em_pe(m, w, h, .05, arte)


@produto(500)
def kit_montar(m):
    """Caixa do kit com a moldura de peças encostada na frente."""
    w, h = .24, .17
    def arte(z):
        chapa(m, "atlas", ret(w - .012, h - .012, .004, 0, h / 2), z, cor="#2F3D66")
        chapa(m, "detalhe", [(-w / 2 + .006, .100), (w / 2 - .006, .140), (w / 2 - .006, .160), (-w / 2 + .006, .124)], z + .0005)
        chapa(m, "atlas", ret(.090, .018, .003, -.050, .146), z + .001, cor="#FFFFFF")
    caixa_em_pe(m, w, h, .06, arte)
    z = .036
    for a, b in (((-.098, .014), (.098, .014)), ((-.098, .108), (.098, .108)), ((-.098, .014), (-.098, .108)), ((.098, .014), (.098, .108)), ((0, .014), (0, .108))):
        m.tubo("detalhe", [(*a, z), (*b, z)], .0028, 4)
    recorte(m, "pintura", ret(.044, .036, .008, -.050, .076), .007, z - .003, .002)      # cabeça
    recorte(m, "pintura", ret(.034, .040, .006, .048, .072), .007, z - .003, .002)       # tronco
    for x in (-.074, -.050, -.026, .024, .074):
        recorte(m, "pintura", ret(.014, .026, .004, x, .034), .006, z - .003, .0015)


@produto(650)
def tintas_mini(m):
    m.caixa("pintura", (.15, .030, .075), (0, .015, 0), ch=.004, seg=1)
    chapa(m, "detalhe", ret(.13, .014, .004, 0, .015), .0382)
    for k, cor in enumerate(("#E8443A", "#F2C04A", "#3F7D4E", "#2F7FD6", "#FFFFFF", "#26252E")):
        x, z = -.050 + .050 * (k % 3), .016 - .034 * (k // 3)
        m.cilindro("atlas", .0135, .034, (x, .028, z), lados=9, ch=0, cor=cor, tampas=(False, True))
        m.cilindro("atlas", .0115, .014, (x, .060, z), lados=8, ch=.002, seg=1, cor="#F7F5F0")
    m.tubo("atlas", [(-.066, .078, .016), (.050, .080, .010)], .0032, 5, cor="#8A5836")
    m.torno("atlas", [(.0032, 0), (.0045, .008), (0, .020)], (.050, .080, .010), lados=6, rot=(0, 5, 0), eixo="x", cor=ESCURO)


# --- cartas --------------------------------------------------------------------------------------
@produto(300)
def pacote_cartas(m):
    pacote(m)


@produto(350)
def baralho_pronto(m):
    """Caixinha com a carta principal aparecendo na janela."""
    w, h, d = .100, .145, .034
    m.caixa("pintura", (w, h, d), (0, h / 2, 0), ch=.003, seg=1)
    z = d / 2 + .0006
    chapa(m, "atlas", ret(.074, .096, .006, 0, .076), z, cor=ESCURO)
    chapa(m, "atlas", ret(.062, .086, .004, 0, .076), z + .0005, cor="#FFF8E7")
    chapa(m, "detalhe", ret(.054, .044, .003, 0, .092), z + .001)
    chapa(m, "pintura", estrela(.018, .5, 5, 0, .092), z + .0015)
    for y, t in ((.060, .048), (.050, .034)):
        chapa(m, "atlas", ret(t, .004, .001, 0, y), z + .001, cor="#B9AE9C")
    chapa(m, "detalhe", ret(.086, .014, .003, 0, .135), z)
    chapa(m, "atlas", estrela(.014, .6, 8, .036, .018), z + .0015, cor="#FFD23F")
    for s in (-1, 1):
        X = s * (w / 2 + .0006)
        P = [(X, .030, .010), (X, .030, -.010), (X, .115, -.010), (X, .115, .010)]
        m.malha("detalhe", P if s > 0 else P[::-1], [(0, 1, 2, 3)], faz_sombra=False)


@produto(700)
def caixa_cartas(m):
    """Caixa de balcão com a tampa em pé e os pacotinhos em fila."""
    w, d = .150, .105
    m.caixa("pintura", (w, .066, .004), (0, .033, d / 2 - .002), ch=0)
    for s in (-1, 1):
        m.perfil("pintura", [(d / 2, 0), (d / 2, .066), (-d / 2, .100), (-d / 2, 0)], .004, x=s * (w / 2 - .002), ch=0)
    m.caixa("pintura", (w, .170, .004), (0, .085, -d / 2 + .002), ch=0)
    m.caixa("pintura", (w, .004, d), (0, .002, 0), ch=0)
    chapa(m, "detalhe", oval(.120, .052, 14, 0, .140, 3), -d / 2 + .0046)
    chapa(m, "atlas", ret(.080, .016, .004, 0, .140), -d / 2 + .0052, cor=ESCURO)
    chapa(m, "detalhe", ret(.130, .040, .006, 0, .034), d / 2 + .0006)
    chapa(m, "pintura", estrela(.016, .6, 8, 0, .034), d / 2 + .0012)
    for k in range(5):  # pacotes
        z = .030 - .017 * k
        y = .098 + .006 * (k % 2)
        for s in (-1, 1):
            m.caixa("pintura" if (k + s) % 4 else "detalhe", (.066, y, .010), (s * .035, y / 2 + .004, z), ch=.003, seg=1, fora=("y-",))
            chapa(m, "atlas", ret(.066, .006, .0005, s * .035, y), z + .0055, cor="#F7F5F0")


@produto(450)
def carta_rara(m):
    """Carta brilhante em estojo de acrílico com pezinho."""
    m.prisma("atlas", contorno(.100, .050, .010, 2), .012, (0, 0, 0), ch=.003, seg=1, cor=ESCURO)
    chapa(m, "atlas", ret(.050, .005, .001, 0, .006), .0256, cor=OURO)
    ini = len(m.pecas)
    m.moldura("atlas", (.096, .150), (.078, .112), .012, (0, .075, -.006), ch=.0025, seg=1, eixo="z", desloca=(0, -.012), cor="#DDEBF0")
    m.caixa("atlas", (.082, .116, .004), (0, .063, -.001), ch=0, cor=OURO)
    z = .0014
    chapa(m, "pintura", ret(.074, .108, .004, 0, .063), z)
    chapa(m, "atlas", ret(.064, .098, .003, 0, .063), z + .0003, cor="#FFF8E7")
    chapa(m, "detalhe", ret(.058, .052, .002, 0, .080), z + .0006)
    chapa(m, "pintura", estrela(.024, .72, 12, 0, .080), z + .0009)
    chapa(m, "atlas", estrela(.014, .45, 5, 0, .080), z + .0012, cor="#FFFFFF")
    for y, t in ((.044, .050), (.035, .050), (.026, .030)):
        chapa(m, "atlas", ret(t, .004, .001, 0, y), z + .0006, cor="#B9AE9C")
    chapa(m, "atlas", ret(.070, .016, .003, 0, .134), .0068, cor="#FFFFFF")
    chapa(m, "atlas", ret(.034, .006, .001, -.012, .134), .0072, cor=ESCURO)
    chapa(m, "atlas", oval(.010, .010, 8, .024, .134), .0072, cor="#E8443A")
    move(m, ini, (0, .008, 0), (-8, 0, 0))


@produto(350)
def porta_baralho(m):
    w, h, d = .082, .108, .056
    m.caixa("pintura", (w, h * .70, d), (0, h * .35, 0), ch=.005, seg=1)
    m.caixa("detalhe", (w + .003, h * .28, d + .003), (0, h * .86, 0), ch=.005, seg=1)
    m.caixa("pintura", (.030, .036, .005), (0, h * .70, d / 2 + .003), ch=.002, seg=1)
    m.cilindro("atlas", .006, .003, (0, h * .64, d / 2 + .0054), "z", lados=8, ch=0, cor=ACO, tampas=(False, True))
    chapa(m, "detalhe", estrela(.015, .5, 5, 0, h * .30), d / 2 + .0006)


@produto(300, gancho=True)
def protetores(m):
    """Saquinho de protetores com aba de papelão."""
    m.caixa("atlas", (.092, .034, .010), (0, -.017, 0), ch=.002, seg=1, cor=CREME)
    chapa(m, "atlas", oval(.012, .010, 8, 0, -.010), .0056, cor=ESCURO)
    chapa(m, "detalhe", ret(.080, .012, .003, 0, -.025), .0056)
    m.caixa("pintura", (.080, .108, .022), (0, -.088, 0), ch=.003, seg=1)
    chapa(m, "atlas", ret(.066, .092, .004, 0, -.088), .0116, cor="#F7F5F0")
    chapa(m, "pintura", ret(.054, .080, .003, 0, -.088), .012)
    chapa(m, "detalhe", estrela(.018, .5, 6, 0, -.080), .0124)
    chapa(m, "atlas", ret(.034, .012, .003, 0, -.118), .0124, cor="#FFFFFF")


# --- livros --------------------------------------------------------------------------------------
@produto(250)
def manga(m):
    volume(m)


@produto(450)
def manga_colecao(m):
    """Luva de papelão com seis volumes: a lombada forma o desenho."""
    w, h, d = .190, .200, .135
    for s in (-1, 1):
        m.caixa("pintura", (.004, h, d), (s * (w / 2 - .002), h / 2, 0), ch=0)
        X = s * (w / 2 + .0006)
        g = np.arange(14) * 2 * np.pi / 14
        m.malha("detalhe", [(X, h * .52 + .048 * np.sin(t), -s * .048 * np.cos(t)) for t in g], [tuple(range(14))], faz_sombra=False)
    for y in (.002, h - .002):
        m.caixa("pintura", (w, .004, d), (0, y, 0), ch=0)
    m.caixa("pintura", (w, h, .004), (0, h / 2, -d / 2 + .002), ch=0, fora=("z+",))
    v = (w - .010) / 6
    for k in range(6):
        x = -w / 2 + .005 + v * (k + .5)
        p = saco(m, "detalhe" if k % 2 else "pintura", [(.005, v * .95, .012, 3), (h - .010, v * .95, .012, 3)], 8, (False, True))
        p["P"] += [x, 0, d / 2 - .008]
        z = d / 2 - .0014
        chapa(m, "atlas", ret(v * .62, .030, .002, x, h - .034), z, cor="#FFFFFF")
        for y in (h * .55, h * .44, h * .33):
            chapa(m, "atlas", ret(v * .42, .012, .001, x, y), z, cor="#FFFFFF" if not k % 2 else ESCURO)
        chapa(m, "atlas", oval(v * .5, v * .5, 7, x, .024), z, cor=OURO)


def revista(m, w, h, d, arte):
    """Deitada na cesta, de frente: capa, miolo e lombada na esquerda."""
    m.caixa("pintura", (w, h, .0014), (0, h / 2, d / 2 - .0007), ch=0)
    m.caixa("atlas", (w - .004, h - .004, d - .0028), (.001, h / 2, 0), ch=0, cor=PAPEL)
    m.caixa("pintura", (w, h, .0014), (0, h / 2, -d / 2 + .0007), ch=0)
    m.caixa("pintura", (.0016, h, d), (-w / 2 + .0008, h / 2, 0), ch=0)
    arte(d / 2 + .0006)


@produto(300)
def gibi(m):
    """Capa com a heroína voando sobre a cidade."""
    w, h = .165, .250
    def arte(z):
        chapa(m, "detalhe", oval(.110, .110, 16, .010, .125), z)
        for x, a, t in ((-.060, .060, .034), (-.026, .042, .030), (.010, .070, .036), (.050, .050, .040)):  # prédios
            chapa(m, "atlas", ret(t, a, .001, x, a / 2 + .006), z + .0005, cor=ESCURO)
        chapa(m, "atlas", ret(w - .016, .040, .004, 0, .220), z + .001, cor="#FFFFFF")
        for x, t in ((-.052, .026), (-.022, .022), (.010, .030), (.048, .032)):
            chapa(m, "pintura", ret(t, .022, .003, x, .220), z + .0015)
        # figura em voo: capa, corpo, braço e cabeça
        chapa(m, "atlas", [(-.050, .096), (-.058, .140), (-.012, .158), (.012, .140)], z + .001, cor="#E8443A")
        chapa(m, "atlas", [(-.040, .098), (-.030, .092), (.018, .130), (.006, .146)], z + .0015, cor="#F7F5F0")
        chapa(m, "atlas", [(.008, .134), (.016, .128), (.054, .160), (.048, .168)], z + .002, cor="#F7F5F0")
        chapa(m, "atlas", oval(.024, .024, 9, .020, .156), z + .0025, cor="#A9683F")
        chapa(m, "atlas", estrela(.017, .6, 8, .060, .030), z + .002, cor="#FFD23F")
    revista(m, w, h, .008, arte)


@produto(300)
def almanaque(m):
    w, h = .170, .235
    def arte(z):
        chapa(m, "detalhe", ret(w - .012, .046, .004, .001, .204), z)
        for x, t in ((-.050, .034), (-.008, .034), (.040, .044)):
            chapa(m, "atlas", ret(t, .026, .004, x, .204), z + .0005, cor=ESCURO)
        # rosto grande de mangá
        chapa(m, "atlas", oval(.086, .096, 14, .010, .104), z + .0005, cor="#F7E6D6")
        chapa(m, "atlas", [(-.040, .110), (-.030, .160), (.010, .172), (.050, .160), (.062, .108), (.046, .128), (.030, .112), (.016, .134), (-.002, .114), (-.018, .134)], z + .001, cor=ESCURO)
        for s in (-1, 1):
            chapa(m, "detalhe", oval(.016, .022, 8, .010 + s * .021, .096), z + .001)
            chapa(m, "atlas", oval(.006, .009, 6, .008 + s * .021, .101), z + .0015, cor="#FFFFFF")
        chapa(m, "atlas", [(.002, .074), (.018, .074), (.010, .068)], z + .001, cor="#8E3A3A")
        for y, t in ((.040, .060), (.028, .044)):
            chapa(m, "atlas", ret(t, .008, .002, -.046 + (t - .06) / 2, y), z + .0015, cor="#FFFFFF")
        chapa(m, "atlas", oval(.036, .036, 12, .058, .032), z + .0015, cor="#FFD23F")
    revista(m, w, h, .026, arte)


def livro(m, w, h, d, faixas, simbolo=True, comp="pintura", outro="detalhe"):
    """Livro de capa dura em pé, lombada arredondada pra +Z."""
    m.caixa("atlas", (w - .010, h - .010, d - .008), (0, h / 2, -.002), ch=0, cor=PAPEL, fora=("z+",))
    for s in (-1, 1):
        m.caixa(comp, (.004, h, d), (s * (w / 2 - .002), h / 2, 0), ch=.001, seg=1)
        X = s * (w / 2 + .0005)
        P = [(X, h * .10, d * .36), (X, h * .10, -d * .36), (X, h * .90, -d * .36), (X, h * .90, d * .36)]
        m.malha(outro, P if s > 0 else P[::-1], [(0, 1, 2, 3)], faz_sombra=False)
        X += s * .0004
        P = [(X, h * .13, d * .32), (X, h * .13, -d * .32), (X, h * .87, -d * .32), (X, h * .87, d * .32)]
        m.malha(comp, P if s > 0 else P[::-1], [(0, 1, 2, 3)], faz_sombra=False)
    p = saco(m, comp, [(0, w, .016, 2.6), (h, w, .016, 2.6)], 10)
    p["P"][:, 2] += d / 2 - .004
    z = d / 2 + .0042
    for y, a in faixas:
        chapa(m, outro, ret(w * .80, a, .001, 0, y * h), z)
    if simbolo:
        chapa(m, outro, estrela(w * .30, .45, 6, 0, h * .62), z)
    for y in (.44, .38, .32):
        chapa(m, "atlas", ret(w * .50, h * .032, .001, 0, h * y), z, cor="#FFFFFF")


@produto(300)
def encadernado(m):
    livro(m, .042, .255, .170, ((.93, .010), (.89, .004), (.10, .020)))


@produto(300)
def romance(m):
    livro(m, .050, .205, .135, ((.90, .006), (.78, .004), (.22, .004), (.10, .006)))


@produto(350)
def livro_regras(m):
    """Capa de grimório: cantoneiras e fecho dourados."""
    livro(m, .048, .275, .200, ((.86, .004), (.20, .004)))
    for s in (-1, 1):
        for y in (.012, .263):
            m.caixa("atlas", (.006, .026, .034), (s * .0235, y, -.084), ch=0, cor=OURO)
    for y in (.93, .08):
        chapa(m, "atlas", ret(.040, .012, .001, 0, .275 * y), .1048, cor=OURO)
    m.caixa("atlas", (.054, .024, .006), (0, .14, -.101), ch=.001, seg=1, cor=OURO)


@produto(300)
def fichario(m):
    livro(m, .062, .270, .215, ((.94, .006), (.06, .006)), False)
    z = .1122
    m.moldura("atlas", (.030, .062), (.022, .054), .002, (0, .190, z - .001), ch=0, eixo="z", cor=ACO)
    chapa(m, "atlas", ret(.024, .056, .001, 0, .190), z, cor="#FFFFFF")
    m.cilindro("atlas", .011, .003, (0, .045, z - .002), "z", lados=10, ch=0, cor=ESCURO, tampas=(False, True))
    m.caixa("detalhe", (.066, .040, .004), (0, .135, -.108), ch=.001, seg=1)


# --- vitrine e mesa ------------------------------------------------------------------------------
@produto(650, alcance=.03)
def dados_rpg(m):
    """Bandejinha com os dados."""
    m.prisma("atlas", contorno(.150, .095, .018, 2), .010, (0, 0, 0), ch=.003, seg=1, cor=ESCURO)
    deitada(m, "atlas", ret(.136, .081, .012, seg=2), .0104, cor="#4A4460")
    def solido(x, z, r, n, y0=.0106, gira=0.0, alto=1.0, comp="pintura"):
        """Dado facetado: dois anéis e as pontas."""
        a = np.arange(n) * 2 * np.pi / n + gira
        P = [(0, 0, 0)] + [(r * np.cos(t), r * .62 * alto, r * np.sin(t)) for t in a] + [(r * np.cos(t + np.pi / n), r * 1.18 * alto, r * np.sin(t + np.pi / n)) for t in a] + [(0, r * 1.8 * alto, 0)]
        F = [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)] + [(1 + i, 1 + n + i, 1 + (i + 1) % n) for i in range(n)] + [(1 + (i + 1) % n, 1 + n + i, 1 + n + (i + 1) % n) for i in range(n)] + [(1 + n + i, 2 * n + 1, 1 + n + (i + 1) % n) for i in range(n)]
        m.malha(comp, [(p[0] + x, p[1] + y0, p[2] + z) for p in P], F, lim=5)
    solido(0, .004, .024, 5)
    y = .0106 + .024 * 1.45
    m.malha("detalhe", [(x, y, z) for x, z in ((-.006, .026), (.006, .026), (.006, .018), (-.006, .018))], [(0, 1, 2, 3)], faz_sombra=False)
    solido(-.046, .016, .014, 4, gira=.4)
    solido(.046, .018, .014, 5, gira=.2)
    solido(-.040, -.020, .013, 3, gira=.9)
    solido(.040, -.020, .015, 6, gira=.1)
    m.caixa("pintura", (.018, .018, .018), (.006, .0196, -.028), ch=.002, seg=1, rot=(0, 20, 0))
    m.malha("pintura", [(-.020, .0106, .038), (.002, .0106, .036), (-.010, .0106, .020), (-.009, .026, .031)], [(0, 1, 3), (1, 2, 3), (2, 0, 3)], lim=5)
    deitada(m, "detalhe", ret(.006, .006, .001, .006, -.028), .0290)


@produto(450)
def caneca(m):
    r, h = .042, .096
    m.torno("pintura", [(0, 0), (r * .92, 0), (r, .005), (r, h - .003), (r - .002, h), (r - .005, h - .002), (r - .006, .034)], lados=16, lim=45)
    m.torno("atlas", [(r - .0058, h - .018), (0, h - .018)], lados=16, cor="#6B4430", vira=False)
    m.torno("detalhe", [(r + .0006, h - .017), (r + .0006, h - .009)], lados=16)
    m.torno("detalhe", [(r + .0006, .008), (r + .0006, .014)], lados=16)
    # desenho no bojo: estrela no círculo
    for comp, pts, e in (("detalhe", oval(.046, .046, 12), .0008), ("pintura", estrela(.017, .5, 5), .0014)):
        P = [((r + e) * np.sin(x / r), .050 + y, (r + e) * np.cos(x / r)) for x, y in pts]
        n = len(P)
        P.append((0, .050, r + e))
        F = [(n, i, (i + 1) % n) for i in range(n)]
        if comp == "pintura":
            F = [f[::-1] for f in F]
        m.malha(comp, P, F, lim=80, faz_sombra=False)
    m.tubo("pintura", curva([(r - .002, .076, 0), (r + .030, .076, 0), (r + .030, .026, 0), (r - .002, .022, 0)], .020, 3), .0062, 7)


@produto(1050)
def pelucia(m):
    """Fumacinha de pano: tudo redondo, costura e barrigão."""
    bolha(m, "pintura", (.060, .058, .052), (0, .062, 0), 12, 6)
    bolha(m, "detalhe", (.040, .042, .020), (0, .060, .038), 10, 5)
    C, R_ = (0, .154, .004), (.056, .050, .050)
    bolha(m, "pintura", R_, C, 12, 6)
    bolha(m, "detalhe", (.030, .020, .022), (0, .140, .044), 10, 4)
    c = Pinta(None, None, 8, fixa=False)
    for s in (-1, 1):
        adesivo(m, c(OLHO), C, R_, s * 32, 12, oval(.013, .017, 8))
        adesivo(m, c("#FFFFFF"), C, R_, s * 32 - 3, 16, oval(.005, .006, 6), 1.03)
        adesivo(m, c("#E88B77"), C, R_, s * 54, -4, oval(.014, .010, 7))
        chapa(m, "atlas", oval(.005, .004, 5, s * .009, .144), .0664, cor=OLHO)
        bolha(m, "detalhe", (.011, .018, .010), (s * .026, .206, -.002), 7, 4, (0, 0, -s * 18))
        bolha(m, "pintura", (.018, .032, .018), (s * .062, .086, .014), 8, 4, (0, 0, s * 38))
        bolha(m, "pintura", (.024, .020, .034), (s * .036, .020, .036), 8, 4)
        bolha(m, "detalhe", (.014, .013, .004), (s * .037, .021, .069), 7, 3)
        bolha(m, "detalhe", (.034, .024, .007), (s * .070, .112, -.042), 8, 4, (0, s * 20, s * 30))
    m.tubo("pintura", [(0, .040, -.040), (.030, .022, -.070), (.066, .020, -.062), (.082, .034, -.040)], [.026, .020, .014, .004], 8, lim=80)
    for y, z in ((.200, -.020), (.172, -.044), (.100, -.052)):
        bolha(m, "detalhe", (.006, .013, .011), (0, y, z), 6, 4)


@produto(500, gancho=True)
def chaveiro(m):
    """Cartela com argola e carinha de mascote."""
    m.caixa("atlas", (.070, .050, .003), (0, -.025, -.010), ch=0, cor=CREME)
    chapa(m, "atlas", oval(.011, .009, 8, 0, -.009), -.008, cor=ESCURO)
    chapa(m, "detalhe", ret(.058, .014, .004, 0, -.036), -.008)
    m.tubo("atlas", [(.013 * np.cos(t), -.060 + .013 * np.sin(t), 0) for t in np.arange(10) * 2 * np.pi / 10], .0022, 5, fechado=True, cor=ACO)
    for y in (-.076, -.084):
        m.caixa("atlas", (.005, .009, .003), (0, y, 0), ch=0, cor=ACO)
    C, R_ = (0, -.116, .002), (.031, .029, .018)
    bolha(m, "pintura", R_, C, 12, 6)
    c = Pinta(None, None, 8, fixa=False)
    for s in (-1, 1):
        m.malha("pintura", [(s * .026, -.108, .002), (s * .010, -.092, .002), (s * .027, -.080, 0), (s * .017, -.098, .009), (s * .017, -.098, -.006)], [(0, 3, 2), (3, 1, 2), (1, 4, 2), (4, 0, 2)] if s < 0 else [(2, 3, 0), (2, 1, 3), (2, 4, 1), (2, 0, 4)], lim=30)
        adesivo(m, c("#FFFFFF"), C, R_, s * 28, 4, oval(.013, .015, 8), 1.02)
        adesivo(m, c(OLHO), C, R_, s * 26, 2, oval(.007, .010, 7), 1.05)
    adesivo(m, c("capa"), C, R_, 0, -30, oval(.018, .010, 8), 1.03)


@produto(500, gancho=True)
def bottons(m):
    m.caixa("atlas", (.115, .160, .003), (0, -.080, -.004), ch=0, cor=CREME)
    chapa(m, "atlas", oval(.012, .010, 8, 0, -.012), -.002, cor=ESCURO)
    chapa(m, "detalhe", ret(.096, .016, .004, 0, -.030), -.002)
    for k, (x, y) in enumerate(((-.028, -.066), (.028, -.066), (-.028, -.122), (.028, -.122))):
        a, b = ("pintura", "detalhe") if k in (0, 3) else ("detalhe", "pintura")
        m.torno(a, [(.024, 0), (.0235, .004), (.016, .008), (0, .0095)], (x, y, -.0025), lados=14, eixo="z", lim=60)
        f = [estrela(.013, .5, 5), oval(.020, .020, 10), [(-.012, -.008), (.012, -.008), (0, .014)], estrela(.013, .7, 8)][k]
        chapa(m, b, [(x + p, y + q) for p, q in f], .0074)


@produto(700, alcance=.03)
def globo_neve(m):
    """A cidadezinha dentro do vidro (o vidro é um aro com brilho: transparência não entra em produto)."""
    m.torno("pintura", [(0, 0), (.050, 0), (.052, .006), (.046, .016), (.048, .030), (.042, .036), (0, .036)], lados=16, lim=40)
    chapa(m, "detalhe", ret(.040, .010, .003, 0, .012), .0525)
    m.torno("atlas", [(.043, .036), (.034, .044), (0, .046)], lados=14, cor="#F4F7FA", lim=60)
    for x, z, h, c in ((-.016, .004, .034, "detalhe"), (.014, -.006, .046, "pintura"), (.006, .018, .022, "atlas")):  # casinhas
        kw = {"cor": "#E8443A"} if c == "atlas" else {}
        m.caixa("atlas", (.016, h, .014), (x, .042 + h / 2, z), ch=0, cor="#F0E2CC", fora=("y-",))
        m.torno(c, [(.014, 0), (0, .016)], (x, .042 + h, z), lados=4, rot=None, lim=10, **kw)
        chapa(m, "atlas", ret(.005, .006, .001, x, .042 + h * .62), z + .0076, cor="#FFD23F")
    # aros do vidro
    for R in (giro(0, 45, 0), giro(0, -45, 0)):
        t = np.radians(np.linspace(-46, 226, 14))
        m.tubo("atlas", [tuple(np.array([.047 * np.cos(a), .072 + .047 * np.sin(a), 0]) @ R.T) for a in t], .0016, 4, cor="#CFE9F2")
    for a, b, r in ((.2, .3, .004), (2.1, .7, .0035), (3.8, .2, .004), (5.1, .8, .003), (1.2, 1.0, .003), (4.4, 1.1, .0035)):
        bolha(m, "atlas", (r, r, r), (.034 * np.cos(a) * np.cos(b), .074 + .034 * np.sin(b), .034 * np.sin(a) * np.cos(b)), 5, 3, cor="#FFFFFF")


@produto(550)
def luminaria_lua(m):
    m.prisma("detalhe", contorno(.110, .070, .030, 3), .014, (0, 0, 0), ch=.004, seg=1)
    t = np.radians(np.linspace(-118, 118, 13))
    fora = [(-.080 * np.cos(a), .104 + .080 * np.sin(a)) for a in t]
    dentro = [(-.062 * np.cos(a) + .034, .104 + .068 * np.sin(a)) for a in t[1:-1]]
    recorte(m, "pintura", fora + dentro[::-1], .036, -.018, .008, 2)
    for x, y, r in ((-.062, .118, .008), (-.052, .080, .006), (-.040, .152, .005)):
        chapa(m, "detalhe", oval(2 * r, 2 * r, 8, x, y), .0186)
    # raposinha dormindo na curva
    bolha(m, "atlas", (.024, .016, .015), (.000, .052, .004), 9, 5, cor="#E8743A")
    bolha(m, "atlas", (.014, .012, .012), (.020, .058, .010), 8, 4, cor="#E8743A")
    for s in (-1, 1):
        m.torno("atlas", [(.005, 0), (0, .012)], (.020 + s * .007, .066, .008), lados=4, cor="#E8743A", lim=10)
    m.tubo("atlas", [(-.020, .048, .004), (-.024, .044, .016), (-.004, .042, .020), (.010, .044, .021)], [.009, .010, .008, .002], 6, cor="#F7F5F0", lim=80)


@produto(3200, alcance=.12)
def estatua(m):
    """Marola em cima da onda, 1:4 (0,62 m)."""
    m.torno("atlas", [(0, 0), (.190, 0), (.195, .012), (.180, .040), (0, .040)], lados=20, cor=ESCURO, lim=35)
    chapa(m, "atlas", ret(.110, .016, .004, 0, .020), .1935, cor=OURO)
    # onda: sobe por trás, enrola a crista e quebra na frente
    corte = [(.135, .038), (.085, .050), (.045, .082), (.034, .122), (.052, .152), (.090, .160), (.112, .146), (.104, .176), (.060, .200), (0, .202), (-.070, .180), (-.125, .115), (-.155, .038)]
    S = []
    for x, k in ((-.150, .50), (-.110, .86), (-.040, 1.0), (.040, .97), (.110, .80), (.150, .42)):
        S.append([(x, .038 + (y - .038) * k, z * (.75 + .25 * k) + .012 * np.sin(x * 18)) for z, y in corte])
    n = len(corte)
    P = [q for s in S for q in s]
    F = [(k * n + i, (k + 1) * n + i, (k + 1) * n + (i + 1) % n, k * n + (i + 1) % n) for k in range(len(S) - 1) for i in range(n - 1)]
    m.malha("pintura", P, [f for f in F if f[0] % n not in (3, 4)], lim=50)
    m.malha("atlas", P, [f for f in F if f[0] % n in (3, 4)], cor="#8FE0DC", lim=50)  # o oco da onda, mais claro
    rng = np.random.default_rng(3)
    for x in np.linspace(-.115, .115, 7):  # espuma na crista e embaixo
        k = np.interp(abs(x), (0, .11, .15), (1, .84, .5))
        g = rng.uniform(.8, 1.35, 2)
        bolha(m, "atlas", np.array((.024, .016, .020)) * g[0], (x, .038 + .118 * k, .104 * (.75 + .25 * k)), 7, 4, cor="#F4FAFB")
        bolha(m, "atlas", np.array((.026, .018, .024)) * g[1], (x * 1.15, .046, .135 - 2.2 * x * x), 7, 4, cor="#F4FAFB")
    ini = len(m.pecas)
    c = Pinta(None, None, 10, fixa=False)
    for nome, parte in MAROLA.items():
        if nome != "base":
            parte(m, c)
    move(m, ini, (0, .176, -.020), (4, 0, 0), 1.35)


# --- pra vestir ----------------------------------------------------------------------------------
@vestido
def camiseta_geek():
    """Camiseta lisa com a estampa grande: balão de fala com raio."""
    m = Peca("camiseta_geek")
    t = Tronco(LARG, FUNDO, v_gola(.046, pot=2.2), v_gola(.014, pot=2), (-.46, -.30, -.18, -.105, -.045, 0))
    volta, nf = monta(t, m, extra=lambda p: mangas(p, CURTA, PINT))
    gola(m, volta, nf, .013, "detalhe")
    c = [(.074 * np.cos(a), -.212 + .058 * np.sin(a)) for a in np.radians(np.linspace(-120, 200, 13))] + [(-.074, -.292)]
    remendo(m, "detalhe", c, alt=.0035, borda=.002)
    remendo(m, "pintura", [(.018, -.166), (-.030, -.214), (-.004, -.214), (-.020, -.258), (.032, -.206), (.004, -.206)], alt=.0065, borda=.005)
    m.exportar()


@vestido
def capa_cosplay():
    """Capa comprida com gola em pé, presa por dois broches dourados."""
    m = Peca("capa_cosplay", alcance=.08)
    def f(u, v, r=0.0):
        a = np.radians(-128 + 256 * u) + np.pi  # atrás é o meio
        larg = np.interp(v, (0, .12, .30, 1), (.150, .165, .172, .200)) - r
        fundo = np.interp(v, (0, .12, .30, 1), (.050, .066, .072, .088)) - r
        y = -.030 - .56 * v - .030 * (1 - np.cos(a + np.pi)) * 0
        ombro = np.interp(v, (0, .06, .14), (.42, .84, 1))
        o = .012 * v * np.cos(a * 9)
        return (larg * ombro + o) * np.sin(a), y, (fundo * (.7 + .3 * ombro) + o) * np.cos(a)
    m.grade("pintura", lambda u, v: f(u, 1 - v), 20, 4, esp=.004, lim=75)
    m.grade("detalhe", lambda u, v: f(1 - u, 1 - v, .006), 20, 4, lim=75, faz_sombra=False)
    # gola alta aberta na frente
    def g(u, v):
        a = np.radians(-118 + 236 * u) + np.pi
        r = 1 + .35 * v
        return .066 * r * np.sin(a), -.036 + .085 * v * (.55 + .45 * abs(np.cos(a / 2 + np.pi / 2))), .046 * r * np.cos(a)
    m.grade("pintura", g, 12, 2, esp=.004, lim=70)
    m.grade("detalhe", lambda u, v: np.array(g(1 - u, v)) * [.97, 1, .95], 12, 2, lim=70, faz_sombra=False)
    for s in (-1, 1):
        m.torno("atlas", [(.016, 0), (.014, .006), (0, .009)], (s * .062, -.050, .040), lados=10, eixo="z", cor=OURO)
    m.tubo("atlas", [(-.060, -.052, .046), (-.030, -.070, .054), (0, -.076, .056), (.030, -.070, .054), (.060, -.052, .046)], .003, 5, cor=OURO)
    m.desce = .012
    m.teto = 1000
    m.exportar()


@vestido
def jaqueta_piloto():
    """Jaqueta curta de piloto: gola em pé, zíper, listras de abelha na manga e remendo."""
    m = Peca("jaqueta_piloto")
    larg = reta((-.40, .165), (-.365, .170), (-.34, .184), (-.17, .180), (-.10, .168), (-.045, .142), (0, .140))
    fundo = lambda y, s: FUNDO(y, s) + (.010 if y > -.36 else .002)
    t = Tronco(larg, fundo, v_gola(.030, pot=2), v_gola(.012, pot=2), (-.40, -.362, -.338, -.18, -.105, -.045, 0), (0, .038, G, .115, .182), onda=0)
    gorda = [((.108, -.080, 0), .056, .056), ((.158, -.112, 0), .063, .061), ((.180, -.165, .002), .058, .058), ((.189, -.190, .003), .056, .056), ((.196, -.215, .004), .055, .055), ((.208, -.352, .014), .048, .049), ((.210, -.395, .016), .035, .037)]
    def cor(q, n, tag):  # listra no braço
        return DET if tag == PINT and abs(q[0]) > .135 and -.215 < q[1] + (abs(q[0]) - .19) * .3 < -.172 else tag
    volta, nf = monta(t, m, lambda i, j, s: DET if j == 0 else PINT, extra=lambda p: mangas(p, gorda, DET, n=7), pinta=cor)
    gola(m, volta, nf, .014, "detalhe", sobe=.034, alt=.009)
    ziper(m, -.036, -.392, larg=.013)
    remendo(m, "atlas", poli(8, .026, .080, -.150), alt=.006, cor=CREME)
    remendo(m, "detalhe", poli(6, .017, .080, -.150, 30), alt=.009, borda=.006)
    for s in (-1, 1):
        roupas.fita(m, "atlas", [(s * .070, -.300), (s * .120, -.262)], .010, cor=ESCURO, gordo=False, alt=.002, borda=.002)
    m.desce = .034
    m.teto = 900
    m.exportar()


@produto(600, gancho=True)
def mascara(m):
    """Máscara de raposa do festival, pendurada pela fita."""
    def f(u, v):
        x = (u - .5) * 2
        w = np.interp(v, (0, .25, .55, .85, 1), (.012, .040, .074, .076, .062))
        z = np.sqrt(max(1 - x * x, 0)) * np.interp(v, (0, .25, .55, 1), (.046, .042, .030, .018))
        return x * w, -.200 + .135 * v, z - .012
    m.grade("pintura", f, 8, 6, esp=.004, lim=70)
    for s in (-1, 1):
        e = [(s * .024, -.070, .008), (s * .062, -.072, .002), (s * .058, -.018, .000)]
        m.malha("pintura", e + [(s * .044, -.066, -.014)], [(0, 1, 2), (0, 2, 3), (1, 3, 2)] if s > 0 else [(2, 1, 0), (3, 2, 0), (2, 3, 1)], lim=30)
        m.malha("detalhe", [(s * .032, -.068, .0092), (s * .056, -.069, .0052), (s * .0545, -.036, .0030)], [(0, 1, 2)] if s > 0 else [(2, 1, 0)], faz_sombra=False)
        pele = lambda x, y: (x, y, np.sqrt(max(1 - (x / np.interp((y + .2) / .135, (0, .25, .55, .85, 1), (.012, .040, .074, .076, .062))) ** 2, 0)) * np.interp((y + .2) / .135, (0, .25, .55, 1), (.046, .042, .030, .018)) - .010)
        olho = [(.016, -.116), (.032, -.110), (.052, -.092), (.034, -.098), (.020, -.108)]
        P = [pele(s * x, y) for x, y in olho]
        m.malha("atlas", P, [(0, 1, 2, 3, 4)] if s > 0 else [(4, 3, 2, 1, 0)], cor=ESCURO, faz_sombra=False, lim=80)
        for a, b, c_, d in ((.026, -.140, .058, -.128), (.024, -.150, .050, -.144)):  # riscos da bochecha
            P = [pele(s * a, b), pele(s * c_, d), pele(s * c_, d + .003), pele(s * a, b + .006)]
            m.malha("detalhe", P, [(0, 1, 2, 3)] if s > 0 else [(3, 2, 1, 0)], faz_sombra=False, lim=80)
        m.tubo("atlas", [(s * .066, -.088, -.004), (s * .040, -.040, -.018), (0, -.002, -.014)], .0022, 4, cor="#E8443A")
    P = [pele(x, y) for x, y in ((0, -.074), (.010, -.088), (0, -.106), (-.010, -.088))]
    m.malha("detalhe", P, [(0, 3, 2, 1)], faz_sombra=False, lim=80)
    bolha(m, "atlas", (.008, .006, .006), (0, -.188, .036), 7, 4, cor=ESCURO)


@produto(500, gancho=True)
def espada_espuma(m):
    """A espada da Marola em espuma: gordinha, ponta mole e etiqueta no cabo."""
    m.tubo("atlas", [(.011 * np.cos(t), -.014 + .015 * np.sin(t), 0) for t in np.arange(9) * 2 * np.pi / 9], .0022, 4, fechado=True, cor=ESCURO)
    recorte(m, "pintura", [(-.021, -.120), (.021, -.120), (.019, -.260), (.013, -.350), (0, -.392), (-.013, -.350), (-.019, -.260)], .024, -.012, .008, 2)
    for l in (1, -1):
        chapa(m, "detalhe", [(-.005, -.135), (.005, -.135), (.0025, -.330), (-.0025, -.330)], l * .0124, l)
    recorte(m, "detalhe", [(0, -.126), (-.024, -.112), (-.060, -.138), (-.050, -.100), (-.016, -.082), (.016, -.082), (.050, -.100), (.060, -.138), (.024, -.112)], .030, -.015, .007, 1)
    m.cilindro("atlas", .012, .060, (0, -.088, 0), lados=8, ch=0, cor=ESCURO)
    for y in (-.076, -.060, -.044):
        m.tubo("atlas", [(.0128 * np.cos(t), y, .0128 * np.sin(t)) for t in np.arange(8) * np.pi / 4], .0022, 3, fechado=True, cor="#5A5668")
    bolha(m, "detalhe", (.017, .013, .017), (0, -.028, 0), 8, 4)
    m.caixa("atlas", (.026, .036, .002), (.030, -.060, .012), ch=0, rot=(0, 0, -12), cor=CREME)


if __name__ == "__main__":
    for i in sys.argv[1:] or PRODUTOS:
        PRODUTOS[i]()
