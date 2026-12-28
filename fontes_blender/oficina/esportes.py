"""Bancada de serviço (todas as lojas de prateleira) e as peças de montar da loja de esportes: skate, barra com anilhas e chuteira
de travas. As peças ficam deitadas, vistas de cima, com o pivô no centro da base. Onde cada uma encaixa: data/servicos/pecas_esportes.json.
Uso: python fontes_blender/oficina/esportes.py [ids...]"""
import pathlib, sys
import numpy as np
RAIZ = pathlib.Path(__file__).resolve().parents[2]
sys.path[:0] = [str(RAIZ / "fontes_blender" / "esportes"), str(RAIZ / "fontes_blender" / "estudio")]
from base import Modelo, contorno

BRANCO = ("#FFFFFF", 0, .6, None)
MADEIRA, METAL, ACO, BORRACHA, OURO = "#D9AE76", "#50565F", "#BCC3C9", "#2E3036", "#F2B33D"
FEITOS = {}


def peca(f):
    def faz():
        m = Modelo(f.__name__, "assets/modelos/oficina/" + f.__name__ + ".glb", {"pintura": BRANCO, "detalhe": BRANCO}, sombra=.4, alcance=.05)
        f(m)
        P = np.concatenate([p["P"] for p in m.pecas])
        a, b = P.min(0), P.max(0)
        for p in m.pecas:
            p["P"] = p["P"] - np.array([(a[0] + b[0]) / 2, a[1], (a[2] + b[2]) / 2])
        m.exportar()
    FEITOS[f.__name__] = faz
    return faz


# --- a bancada -----------------------------------------------------------------------------------
def bancada_servico():
    m = Modelo("bancada_servico", "assets/modelos/loja/esportes/bancada_servico.glb",
               {"tampo": ("#E3C197", 0, .45, "madeira_larga"), "pintura": ("#2F6FD6", 0, .45, None), "metal": (METAL, .35, .42, None), "detalhe": ("#F6F1E7", 0, .5, None)}, sombra=.5, alcance=.2)
    m.caixa("tampo", (1.8, .055, .74), base=(0, .705, .03), ch=.012)
    for x in (-.82, .82):
        for z in (-.27, .33):
            m.caixa("metal", (.06, .705, .06), base=(x, 0, z), ch=.008)
    m.caixa("metal", (1.62, .03, .56), base=(0, .14, .03), ch=.006)
    # gaveteiro na cor da loja
    m.caixa("pintura", (.46, .50, .56), base=(.52, .19, .03), ch=.012)
    for k in range(3):
        m.caixa("detalhe", (.40, .13, .02), base=(.52, .215 + k * .155, .315), ch=.006)
        m.caixa("metal", (.14, .018, .025), base=(.52, .285 + k * .155, .33), ch=.005)
    # caixotes embaixo
    m.caixa("atlas", (.34, .22, .36), base=(-.50, .17, .03), ch=.01, cor=OURO)
    m.caixa("atlas", (.30, .02, .32), base=(-.50, .385, .03), ch=.004, cor="#8A5A33")
    m.caixa("atlas", (.24, .16, .30), base=(-.12, .17, .03), ch=.01, cor="#4CA3A0")
    # painel de ferramentas no fundo
    m.caixa("pintura", (1.8, .49, .04), base=(0, .76, -.375), ch=.01)
    m.caixa("detalhe", (1.68, .38, .012), base=(0, .815, -.35), ch=.004)
    z = -.335
    m.caixa("atlas", (.018, .16, .012), base=(-.68, .86, z), ch=.003, cor=ACO)          # chave de boca
    m.cilindro("atlas", .026, .012, (-.68, 1.03, z - .006), "z", 10, cor=ACO)
    m.caixa("atlas", (.032, .11, .016), base=(-.52, .85, z), ch=.006, cor="#D9382E")     # chave de fenda
    m.caixa("atlas", (.010, .10, .010), base=(-.52, .96, z), ch=.002, cor=ACO)
    m.caixa("atlas", (.026, .17, .014), base=(-.34, .84, z), ch=.005, cor=MADEIRA)       # martelo
    m.caixa("atlas", (.11, .042, .026), base=(-.34, 1.01, z), ch=.006, cor=METAL)
    for k, c in enumerate(("#D9382E", OURO, "#2F6FD6", "#4CC38A")):                       # carretéis
        m.cilindro("atlas", .034, .03, (-.12 + k * .095, 1.02, z), "z", 12, cor=c)
        m.cilindro("atlas", .012, .034, (-.12 + k * .095, 1.02, z), "z", 8, cor="#F6F1E7")
    m.caixa("atlas", (.36, .10, .035), base=(.02, .85, z + .008), ch=.006, cor="#8A5A33")   # calha de miudezas
    for k in range(4):
        m.caixa("atlas", (.06, .04, .02), base=(-.11 + k * .087, .93, z + .008), ch=.004, cor=(ACO, OURO, "#D9382E", ACO)[k])
    m.caixa("atlas", (.24, .28, .010), base=(.56, .85, z), ch=.003, cor="#FBF6EA")        # quadro de encomendas
    for k, (c, y) in enumerate((("#F2D16B", 1.02), ("#A8D8B9", .98), ("#F4A9A0", .88))):
        m.caixa("atlas", (.07, .06, .006), base=(.50 + (k % 2) * .11, y, z + .008), ch=.001, cor=c)
    # luminária
    m.tubo("metal", [(.80, .76, -.30), (.80, 1.10, -.30), (.70, 1.22, -.22)], .010, 6)
    m.torno("pintura", [(.018, .05), (.030, .045), (.062, 0), (.054, 0), (.02, .035)], (.68, 1.17, -.20), 12)
    m.cilindro("atlas", .040, .006, (.68, 1.172, -.20), "y", 10, cor="#FFF1C2")
    m.exportar()


FEITOS["bancada_servico"] = bancada_servico


def banqueta_servico():
    m = Modelo("banqueta_servico", "assets/modelos/loja/esportes/banqueta_servico.glb",
               {"madeira": ("#E3C197", 0, .55, "madeira_media"), "pintura": ("#2F6FD6", 0, .45, None), "metal": (METAL, .35, .42, None)}, sombra=.5, alcance=.12)
    m.cilindro("madeira", .19, .035, (0, .36, 0), lados=16, ch=.008)
    m.torno("pintura", [(0, .395), (.150, .395), (.176, .405), (.186, .425), (.178, .448), (.140, .462), (.0, .466)], (0, 0, 0), 16)
    for k in range(4):
        a = np.pi / 4 + k * np.pi / 2
        c, s = np.cos(a), np.sin(a)
        m.tubo("metal", [(c * .175, 0, s * .175), (c * .125, .36, s * .125)], .016, 6)
    m.tubo("metal", [(np.cos(t) * .158, .15, np.sin(t) * .158) for t in np.arange(12) * 2 * np.pi / 12], .010, 5, fechado=True)
    m.vazio("assento", (0, .466, 0))
    m.exportar()


FEITOS["banqueta_servico"] = banqueta_servico


# --- skate (de rodas pra cima) ---------------------------------------------------------------------
def _shape(k=1.0, n=10):
    r, L = .085 * k, .26 * k
    q = [(L - r + r * np.cos(t), r * np.sin(t)) for t in np.linspace(-np.pi / 2, np.pi / 2, n)]
    return q + [(-x, -z) for x, z in q]


@peca
def skate_prancha(m):
    m.prisma("pintura", _shape(), .014, (0, 0, 0), ch=.004)
    m.prisma("detalhe", [(-.10, -.055), (.02, -.055), (.07, .055), (-.05, .055)], .0012, (0, .014, 0), ch=0)
    m.prisma("detalhe", [(.05, -.055), (.07, -.055), (.12, .055), (.10, .055)], .0012, (0, .014, 0), ch=0)
    for s in (-1, 1):
        for a in (-1, 1):
            for b in (-1, 1):
                m.cilindro("atlas", .005, .003, (s * .165 + a * .02, .014, b * .02), lados=6, cor=ACO)


@peca
def skate_eixo(m):
    m.caixa("atlas", (.062, .010, .062), base=(0, 0, 0), ch=.003, cor=ACO)
    m.caixa("atlas", (.036, .024, .044), base=(0, .010, 0), ch=.006, cor=ACO)
    m.caixa("atlas", (.026, .020, .150), base=(0, .026, 0), ch=.006, cor="#8F979E")
    m.cilindro("atlas", .012, .014, (0, .034, 0), lados=10, cor="#D9382E")
    m.cilindro("atlas", .0045, .20, (0, .036, -.10), "z", 6, cor=ACO)


@peca
def skate_roda(m):
    m.torno("detalhe", [(.009, 0), (.026, 0), (.032, .006), (.032, .026), (.026, .032), (.009, .032)], (0, .032, -.016), 16, rot=(90, 0, 0))
    m.torno("atlas", [(.0, .002), (.013, .002), (.013, .030), (.0, .030)], (0, .032, -.016), 10, rot=(90, 0, 0), cor=BORRACHA)


# --- barra e anilhas ---------------------------------------------------------------------------------
@peca
def barra_base(m):
    m.cilindro("atlas", .010, .56, (-.28, .085, 0), "x", 10, cor=ACO)
    m.cilindro("atlas", .012, .16, (-.08, .085, 0), "x", 10, cor=METAL)
    for s in (-1, 1):
        m.cilindro("atlas", .020, .012, (s * .115 - .006, .085, 0), "x", 12, cor=ACO)
        m.caixa("atlas", (.05, .012, .15), base=(s * .05, 0, 0), ch=.004, cor=BORRACHA)
        m.caixa("atlas", (.02, .066, .04), base=(s * .05, .010, 0), ch=.004, cor=BORRACHA)


def _anilha(m, r, e, comp):
    m.torno(comp, [(.013, .003), (r * .45, .003), (r * .5, 0), (r - .006, 0), (r, .005), (r, e - .005), (r - .006, e), (r * .5, e), (r * .45, e - .003), (.013, e - .003)], (-e / 2, r, 0), 20, rot=(0, 0, -90))


@peca
def barra_anilha_g(m):
    _anilha(m, .085, .034, "pintura")


@peca
def barra_anilha_p(m):
    _anilha(m, .060, .026, "detalhe")


@peca
def barra_presilha(m):
    m.torno("atlas", [(.012, 0), (.026, 0), (.026, .020), (.012, .020)], (-.01, .026, 0), 12, rot=(0, 0, -90), cor=OURO)
    m.caixa("atlas", (.012, .030, .012), base=(0, .046, 0), ch=.003, cor=BORRACHA)


# --- chuteira de travas (sola pra cima) --------------------------------------------------------------
def _sola(k=1.0):
    c = [(-.21, 0), (-.205, -.035), (-.18, -.052), (-.12, -.055), (-.04, -.043), (.05, -.052), (.13, -.066), (.19, -.052), (.215, -.015),
         (.212, .02), (.185, .05), (.12, .062), (.04, .055), (-.04, .046), (-.12, .055), (-.18, .052), (-.205, .035)]
    return [(x * k, z * k) for x, z in c]


@peca
def chuteira_base(m):
    m.prisma("pintura", _sola(1.05), .050, (0, 0, 0), ch=.018, seg=3)
    m.prisma("detalhe", _sola(), .014, (0, .048, 0), ch=.004)
    m.prisma("atlas", [(x * .55 + .10, z * .72) for x, z in _sola(.75)], .003, (0, .061, 0), ch=.001, cor=BORRACHA)
    for x, z in TRAVAS:
        m.cilindro("atlas", .015, .003, (x, .062, z), lados=10, cor=ACO)


TRAVAS = [(.15, -.032), (.15, .030), (.06, -.030), (.06, .032), (-.14, -.030), (-.14, .030)]


@peca
def chuteira_trava(m):
    m.cilindro("atlas", .017, .008, (0, 0, 0), lados=6, cor=ACO)
    m.cilindro("atlas", .013, .024, (0, .008, 0), lados=12, r2=.009, cor="#F6F1E7")


if __name__ == "__main__":
    for id in sys.argv[1:] or FEITOS:
        FEITOS[id]()
