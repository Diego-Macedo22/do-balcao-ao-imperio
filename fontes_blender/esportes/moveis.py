"""Móveis da loja de esportes: madeira clara, metal grafite e a faixa diagonal de velocidade em `pintura` (cor da marca).
As medidas e as vagas (onde o jogo pousa a mercadoria) são de data/varejo/moveis_esportes.json. Ver ESPORTES.md.
Uso: python3 fontes_blender/esportes/moveis.py [ids...]"""
import json, pathlib, sys
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "estudio"))
from base import Modelo, RAIZ, contorno, curva, giro, elipse
from salao import suave

LOJA, PRODUTO = "assets/modelos/loja/esportes/", "assets/modelos/produtos/esportes/"
PECAS = json.load(open(RAIZ / "data/varejo/moveis_esportes.json"))["pecas"]
ACAB = {"madeira": ("#E3C197", 0.0, .55, "madeira_media"), "tampo": ("#E3C197", 0.0, .45, "madeira_larga"),
        "metal": ("#50565F", .35, .42, None), "estrutura": ("#3E434B", .2, .5, None),
        "pintura": ("#2F6FD6", 0.0, .45, None), "detalhe": ("#F6F1E7", 0.0, .5, None),
        "vidro": ("#CFEAF2", 0.0, .1, None), "visor": ("#C9DDE6", .55, .12, None)}
CREME, ESCURO, BORRACHA, OURO, PRATA, MOSTARDA = "#F3E7CF", "#2A2D33", "#33343A", "#E2AC3C", "#C6CCD2", "#F2B33D"
FEITOS = []


def movel(teto, pasta=LOJA, **op):
    """Registra o móvel: monta, confere a medida do catálogo e o teto de triângulos."""
    def marca(f):
        def faz():
            id = f.__name__
            m = Modelo(id, pasta + id + ".glb", ACAB if pasta == LOJA else {**ACAB, "pintura": ("#FFFFFF", 0, .6, None), "detalhe": ("#FFFFFF", 0, .6, None)},
                       sombra=op.get("sombra", .5), alcance=op.get("alcance", .22))
            m.alfa["vidro"] = .3
            f(m)
            tri = m.exportar()
            P = np.concatenate([p["P"] for p in m.pecas])
            a, b = P.min(0), P.max(0)
            t = PECAS[id]["tamanho"] if id in PECAS else op["tam"]
            fora = [round(float(x), 3) for x in (b[0] - t[0] / 2, -t[0] / 2 - a[0], b[1] - t[1], -a[1], b[2] - t[2] / 2, -t[2] / 2 - a[2]) if x > .004]
            if tri > teto or fora:
                print(f"   !!! teto {teto}, sai da medida {t}: {fora}")
        faz.__name__ = f.__name__
        FEITOS.append(faz)
        return faz
    return marca


# --- peças que se repetem --------------------------------------------------------------------------
def cx(m, comp, x, y, z, ch=.007, seg=1, **kw):
    """Caixa pelos limites: x, y e z são (menor, maior)."""
    t = [b - a for a, b in (x, y, z)]
    return m.caixa(comp, t, [(a + b) / 2 for a, b in (x, y, z)], ch=ch, seg=seg, **kw)


def placa(m, comp, pts, z0, z1, ch=.006, seg=1, **kw):
    """Placa em pé de contorno (x, y), entre z0 e z1."""
    return m.prisma(comp, [(x, -y) for x, y in pts], z1 - z0, (0, 0, z0), ch=ch, seg=seg, eixo="z", **kw)


def ret(x, y, r=.03, seg=3):
    return [(a + sum(x) / 2, b + sum(y) / 2) for a, b in contorno(x[1] - x[0], y[1] - y[0], r, seg)]


def chapa(m, comp, pts, z, lado=1, **kw):
    """Adesivo: polígono (x, y) virado pra +Z (lado 1) ou -Z (lado -1)."""
    a = sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(pts, pts[1:] + pts[:1]))
    n = tuple(range(len(pts)))
    kw.setdefault("faz_sombra", False)
    return m.malha(comp, [(x, y, z) for x, y in pts], [n if a * lado > 0 else n[::-1]], **kw)


def disco(m, comp, r, x, y, z, n=12, lado=1, **kw):
    return chapa(m, comp, [(x + r * np.cos(t), y + r * np.sin(t)) for t in np.arange(n) * 2 * np.pi / n], z, lado, **kw)


def velocidade(m, x0, x1, y0, y1, z, lado=1, incl=.55, comp="pintura", risco="detalhe", fino=.028):
    """A marca da loja: faixa que termina na diagonal, com um risco solto na frente."""
    d = (y1 - y0) * incl
    f = lambda a, b: (a * lado, b)
    chapa(m, comp, [f(x0, y0), f(x1, y0), f(x1 + d, y1), f(x0, y1)], z, lado)
    if risco:
        a = x1 + fino * 1.1
        chapa(m, risco, [f(a, y0), f(a + fino, y0), f(a + fino + d, y1), f(a + d, y1)], z, lado)


def raio(m, x, y0, y1, larg, z, comp="pintura", lado=1, incl=.55, risco="detalhe"):
    """Só a barra diagonal (com o risco fino do lado), pra peça estreita."""
    d = (y1 - y0) * incl
    f = lambda a, b: (a * lado, b)
    for c, a, w in ((comp, x, larg), (risco, x + larg * 1.35, larg * .28)):
        if c:
            chapa(m, c, [f(a, y0), f(a + w, y0), f(a + w + d, y1), f(a + d, y1)], z, lado)


def etiqueta(m, x, y, z, lado=1, w=.075, h=.024):
    chapa(m, "atlas", [(x - w / 2, y), (x + w / 2, y), (x + w / 2, y + h), (x - w / 2, y + h)], z, lado, cor=CREME)
    chapa(m, "atlas", [(x - w * .30, y + h * .32), (x + w * .16, y + h * .32), (x + w * .16, y + h * .68), (x - w * .30, y + h * .68)], z + lado * .0008, lado, cor=ESCURO)


def dupla(m, comp, P, **kw):
    """Quadro visto dos dois lados (fio de rede)."""
    return m.malha(comp, list(P) + list(P), [(0, 1, 2, 3), (7, 6, 5, 4)], faz_sombra=False, **kw)


def cano(m, comp, pts, r, lados=6, **kw):
    return m.tubo(comp, pts, r, lados, **kw)


def prateleira(m, x, y, z, etiquetas=(), lado=1, esp=.026, comp="madeira", beira="metal"):
    """Tábua com o topo em y, beirada de metal que segura a peça e as etiquetas de preço."""
    z0, z1 = z
    cx(m, comp, x, (y - esp, y), (min(z0, z1), max(z0, z1)), ch=.004)
    b = sorted((z1, z1 + lado * .012))
    cx(m, beira, x, (y - esp - .008, y + .008), b, ch=.003)
    for e in etiquetas:
        etiqueta(m, e, y - esp - .002, z1 + lado * .0128, lado)


def vagas(id):
    return PECAS[id]["expo"]["vagas"]


def xs_de(id):
    return sorted({v[0] for v in vagas(id)})


# --- expositores ------------------------------------------------------------------------------------
@movel(900)
def parede_calcados(m):
    X = xs_de("parede_calcados")
    cx(m, "madeira", (-.97, .97), (.10, 1.40), (-.168, -.138), ch=0, fora=("y-", "y+"))
    for y in (.60, .98):  # juntas dos painéis
        cx(m, "estrutura", (-.968, .968), (y - .004, y + .004), (-.139, -.1365), ch=0)
    for s in (-1, 1):
        cx(m, "metal", (s * .985 - .015, s * .985 + .015), (0, 1.42), (-.175, -.110), ch=.005)
        for y in (.42, .80, 1.18):  # mão-francesa
            m.perfil("metal", [(-.12, y - .10), (-.12, y - .03), (.08, y - .03)], .016, x=s * .962, ch=0)
    for y in (1.18, .80, .42):
        prateleira(m, (-.965, .965), y, (-.138, .150), X)
    cx(m, "madeira", (-1, 1), (0, .115), (-.175, .160), ch=.010)
    velocidade(m, -.96, .28, .022, .095, .1606)
    placa(m, "pintura", ret((-1, 1), (1.375, 1.5), .035), -.175, -.085, ch=.006)
    raio(m, .52, 1.392, 1.484, .10, -.0844, "detalhe", risco="detalhe")
    raio(m, -.90, 1.392, 1.484, .10, -.0844, "detalhe", risco="detalhe")


@movel(700)
def painel_camisas(m):
    cx(m, "estrutura", (-.975, .975), (.10, 1.67), (-.172, -.150), ch=0)
    for a, b in ((.115, .49), (.505, .88), (.895, 1.27), (1.285, 1.665)):  # réguas do painel canaletado
        cx(m, "madeira", (-.965, .965), (a, b), (-.152, -.128), ch=.006)
    for s in (-1, 1):
        cx(m, "metal", (s * .985 - .015, s * .985 + .015), (0, 1.7), (-.175, -.095), ch=.005)
    cx(m, "metal", (-1, 1), (0, .10), (-.175, .165), ch=.012)
    velocidade(m, -.96, .30, .018, .082, .1656)
    raio(m, -.30, .125, .48, .15, -.1274)
    for x, y, z, _ in vagas("painel_camisas"):
        cano(m, "metal", [(x, y + .022, -.128), (x, y + .022, .150), (x, y + .044, .164)], .010, 5)
        # ganchinho dentro da gola: ombros curtos, que somem na camisa
        cano(m, "detalhe", [(x - .085, y - .045, z), (x, y - .006, z), (x + .085, y - .045, z)], .0085, 4)


@movel(500)
def arara(m):
    y = vagas("arara")[0][1] + .022
    cano(m, "metal", curva([(-.655, .06, 0), (-.655, y, 0), (.655, y, 0), (.655, .06, 0)], .07, 2), .0145, 7)
    for s in (-1, 1):
        cx(m, "metal", (s * .655 - .022, s * .655 + .022), (.055, .090), (-.25, .25), ch=.007)
        for z in (-.215, .215):  # rodízio
            m.cilindro("atlas", .028, .022, (s * .655 - .011, .028, z), "x", lados=8, ch=0, cor=BORRACHA)
        cano(m, "pintura", [(s * .655, .62, 0), (s * .655, .80, 0)], .021, 8)
    cx(m, "madeira", (-.64, .64), (.090, .112), (-.17, .17), ch=.006)
    # plaquinha da faixa em cima do cano
    placa(m, "pintura", [(-.24, y + .012), (.20, y + .012), (.26, 1.25), (-.18, 1.25)], -.012, .012, ch=.004)
    for l in (1, -1):
        raio(m, .02, y + .02, 1.242, .05, l * .0126, "detalhe", l, risco=None)


@movel(900)
def gondola(m):
    cx(m, "madeira", (-.79, .79), (.045, .16), (-.335, .335), ch=.008)
    cx(m, "estrutura", (-.74, .74), (0, .05), (-.30, .30), ch=0, fora=("y-", "y+"))
    cx(m, "madeira", (-.77, .77), (.16, 1.08), (-.014, .014), ch=0, fora=("y-", "y+"))
    for s in (-1, 1):
        cx(m, "metal", (s * .785 - .015, s * .785 + .015), (0, 1.10), (-.055, .055), ch=.006)
    for l in (1, -1):
        cx(m, "metal", (-.795, .795), (.126, .168), sorted((l * .335, l * .347)), ch=.003)
        velocidade(m, -.74, -.05, .058, .120, l * .3356, l)
        for x in xs_de("gondola"):
            etiqueta(m, x, .134, l * .3478, l)
        for y in (.92, .54):
            prateleira(m, (-.770, .770), y, (l * .014, l * .333), xs_de("gondola"), l)
            for s in (-1, 1):
                m.perfil("metal", [(l * .05, y - .11), (l * .05, y - .026), (l * .27, y - .026)][::l], .014, x=s * .778, ch=0)
    placa(m, "pintura", ret((-.80, .80), (1.055, 1.2), .04), -.030, .030, ch=.006)
    for l in (1, -1):
        raio(m, .40, 1.075, 1.18, .10, l * .0306, "detalhe", l)


@movel(800)
def expositor_ganchos(m):
    placa(m, "detalhe", ret((-.68, .68), (.20, 1.45), .035, 2), -.118, -.096, ch=.005)
    for s in (-1, 1):
        cx(m, "metal", (s * .665 - .018, s * .665 + .018), (.03, 1.5), (-.150, -.116), ch=.005)
        cx(m, "metal", (s * .665 - .024, s * .665 + .024), (0, .035), (-.150, .150), ch=.007)
    cx(m, "madeira", (-.70, .70), (.035, .150), (-.150, .020), ch=.010)  # recuado: o cachecol e a nadadeira passam na frente
    velocidade(m, -.66, .10, .055, .130, .0206)
    placa(m, "pintura", ret((-.70, .70), (1.415, 1.5), .03, 2), -.150, -.080, ch=.005)
    raio(m, .36, 1.428, 1.488, .07, -.0794, "detalhe")
    for y in (.34, .76, 1.18):  # furinhos do painel
        for x in np.linspace(-.57, .57, 11):
            chapa(m, "atlas", [(x - .007, y), (x, y - .007), (x + .007, y), (x, y + .007)], -.0954, cor="#8D8578")
    for x, y, z, _ in vagas("expositor_ganchos"):
        cano(m, "metal", [(x, y - .008, -.096), (x, y - .008, .132), (x, y + .012, .146)], .0055, 4)
        etiqueta(m, x, y + .010, .1475, w=.062, h=.026)


@movel(800)
def cesto_bolas(m):
    z0 = .02
    for s in (-1, 1):
        cx(m, "metal", (s * .575 - .018, s * .575 + .018), (.03, 1.12), (-.185, -.145), ch=.006)
        cx(m, "metal", (s * .575 - .022, s * .575 + .022), (0, .040), (-.215, .215), ch=.008)
    for _, y, z, _ in vagas("cesto_bolas"):
        # aro em cada ponta: a traseira mais alta que a frente, a bola rola pra quem compra
        g = np.radians(np.linspace(-195, 10, 6))
        c, r = y + .118, .150
        for s in (-1, 1):
            cano(m, "pintura", [(s * .575, c + r * np.sin(a) - .022 * np.cos(a), z0 + r * np.cos(a)) for a in g], .011, 4)
        for dz, h in ((-.062, .0085), (.062, .0085), (.150, .085), (-.146, .150)):
            cano(m, "metal", [(-.575, y + h, z0 + dz), (.575, y + h, z0 + dz)], .0075, 5)
    placa(m, "pintura", ret((-.60, .60), (1.075, 1.2), .035), -.190, -.140, ch=.006)
    raio(m, .26, 1.092, 1.184, .09, -.1394, "detalhe")


@movel(500)
def mesa_dobrados(m):
    m.prisma("tampo", contorno(1.3, .8, .06, 3), .036, (0, .584, 0), ch=.008, seg=1, veio="x")
    for l in (1, -1):
        cx(m, "madeira", (-.55, .55), (.500, .584), sorted((l * .325, l * .345)), ch=0)
        velocidade(m, -.55, .12, .505, .578, l * .3456, l)
    for sx in (-1, 1):
        cx(m, "madeira", sorted((sx * .545, sx * .565)), (.500, .584), (-.325, .325), ch=0)
        for sz in (-1, 1):  # pé que abre pra baixo
            a, b = np.array([sx * .555, .584, sz * .325]), np.array([sx * .600, 0, sz * .360])
            q = np.array([(-1, 0, -1), (1, 0, -1), (1, 0, 1), (-1, 0, 1)])
            m.loft("metal", [a + q * .024, b + q * .017], lim=30)
            cx(m, "atlas", (b[0] - .021, b[0] + .021), (0, .014), (b[2] - .021, b[2] + .021), ch=0, cor=BORRACHA)
    cx(m, "metal", (-.585, .585), (.150, .172), (-.028, .028), ch=0)
    for z in (-.21, 0, .21):
        cx(m, "madeira", (-.575, .575), (.172, .192), (z - .095, z + .095), ch=.005)


@movel(1100)
def manequim(m):
    def anel(y, a, b, x=0.0, z=0.0, n=12, p=2.4):
        t = np.arange(n) * 2 * np.pi / n
        e = 2 / p
        return [(x + a * np.sign(np.cos(k)) * abs(np.cos(k)) ** e, y, z + b * np.sign(np.sin(k)) * abs(np.sin(k)) ** e) for k in t]
    # base redonda e haste
    m.torno("madeira", [(.235, 0), (.245, .010), (.240, .032), (0, .034)], lados=18, lim=40)
    m.torno("pintura", [(.170, .0344), (.150, .0346)], lados=18)
    # tronco num fuso só: quadril, cintura, peito, ombro caído, pescoço (cabe dentro da camisa e do short)
    corpo = [(.415, .060, .036), (.440, .110, .046), (.490, .134, .050), (.610, .116, .045), (.740, .130, .050), (.820, .136, .050), (.868, .122, .044), (.894, .078, .036), (.912, .042, .034), (.985, .038, .034)]
    m.loft("detalhe", [anel(y, a, b) for y, a, b in corpo], (True, False), lim=70, uv="cilindro")
    # cabeça de ovo, sem rosto
    ovo = [(.975, .046, .046), (1.010, .092, .094), (1.080, .128, .130), (1.165, .136, .138), (1.250, .116, .118), (1.315, .068, .070), (1.345, .018, .018)]
    m.loft("detalhe", [anel(y, a, b, n=12, p=2.05) for y, a, b in ovo], lim=70, uv="cilindro")
    for s in (-1, 1):
        # perna: some no short e reaparece no joelho
        P = [(.520, .058, .044, .070), (.420, .060, .046, .078), (.300, .047, .045, .084), (.220, .045, .044, .084), (.110, .033, .034, .084), (.062, .029, .034, .084)]
        m.loft("detalhe", [anel(y, a, b, s * x, n=8, p=2.1) for y, a, b, x in P], lim=70, uv="cilindro")
        m.loft("detalhe", [anel(y, a, b, s * .086, z, n=8, p=2.3) for y, a, b, z in ((.034, .037, .078, .030), (.054, .037, .078, .030), (.086, .026, .040, .004))], lim=60, uv="cilindro")
        # braço no caminho da manga (curta ou comprida)
        B = [(.105, .855, 0, .030), (.158, .822, 0, .036), (.194, .735, .004, .032), (.207, .600, .013, .027), (.209, .510, .018, .022)]
        S = []
        for x, y, z, r in B:
            S.append([(s * x + r * np.cos(k), y + (r * .35 * np.cos(k) * -s if y > .8 else 0), z + r * np.sin(k)) for k in np.arange(7) * 2 * np.pi / 7])
        m.loft("detalhe", S, lim=70, uv="cilindro")
        m.loft("detalhe", [anel(y, a, b, s * .210, .020, n=7, p=2.2) for y, a, b in ((.516, .021, .022), (.478, .021, .030), (.430, .010, .018))], lim=70, uv="cilindro")
    m.torno("metal", [(.0435, .930), (.0435, .944), (.036, .944)], lados=12)
    cano(m, "metal", [(0, .034, -.110), (0, .43, -.110), (0, .47, -.040)], .010, 6)


@movel(700)
def vitrine_vidro(m):
    cx(m, "estrutura", (-.55, .55), (0, .05), (-.20, .20), ch=0, fora=("y-", "y+"))
    cx(m, "madeira", (-.60, .60), (.045, .365), (-.25, .25), ch=.012, seg=2)
    velocidade(m, -.56, .16, .10, .31, .2506, fino=.045)
    cx(m, "detalhe", (-.590, .590), (.365, .400), (-.240, .240), ch=.004)
    for sx in (-1, 1):
        for sz in (-1, 1):
            cx(m, "metal", (sx * .588 - .010, sx * .588 + .010), (.365, .94), (sz * .238 - .010, sz * .238 + .010), ch=0, fora=("y-", "y+"))
    m.moldura("metal", (1.2, .50), (1.156, .456), .020, (0, .930, 0), ch=.004, seg=1)
    # vidros: frente, lados, tampo (o fundo é de correr, em metal)
    a, b, y0, y1 = .588, .240, .400, .938
    V = [(-a, y0, b), (a, y0, b), (a, y1, b), (-a, y1, b), (-a, y0, -b), (a, y0, -b), (a, y1, -b), (-a, y1, -b)]
    m.malha("vidro", V, [(0, 1, 2, 3), (1, 5, 6, 2), (4, 0, 3, 7), (3, 2, 6, 7)], lim=20, faz_sombra=False)
    cx(m, "vidro", (-.575, .575), (.690, .700), (-.225, .215), ch=0, faz_sombra=False)
    for z in (.215, -.225):
        cx(m, "metal", (-.578, .578), (.688, .701), (z - .004, z + .004), ch=0)
    for s in (0, 1):
        cx(m, "detalhe", ((-.58, .01) if s else (-.01, .58)), (.402, .930), (-.246 + s * .006, -.240 + s * .006), ch=0)


@movel(600)
def rack_halteres(m):
    for s in (-1, 1):  # lateral inclinada
        m.perfil("metal", [(-.245, .0), (.245, .0), (.245, .060), (.205, .30), (-.02, .42), (.010, .66), (-.150, .85), (-.215, .85)][::-1], .045, x=s * .625, ch=.008, seg=1)
    for y, z in ((.62, -.08), (.24, .06)):
        cx(m, "madeira", (-.605, .605), (y - .030, y), (z - .125, z + .125), ch=.005)
        cx(m, "metal", (-.605, .605), (y - .038, y + .014), (z + .125, z + .143), ch=.004)
        cx(m, "metal", (-.605, .605), (y - .038, y + .030), (z - .140, z - .125), ch=0)
        cx(m, "atlas", (-.590, .590), (y - .001, y + .003), (z - .105, z + .112), ch=0, cor=BORRACHA, fora=("y-",))
        for x in xs_de("rack_halteres"):
            etiqueta(m, x, y - .026, z + .1436)
    placa(m, "pintura", ret((-.605, .605), (.705, .835), .02, 2), -.215, -.190, ch=.005)
    raio(m, .24, .722, .818, .09, -.1894, "detalhe")
    cx(m, "metal", (-.605, .605), (.050, .085), (-.20, -.165), ch=.005)


@movel(500)
def suporte_raquetes(m):
    cx(m, "estrutura", (-.45, .45), (0, .05), (-.16, .16), ch=0, fora=("y-", "y+"))
    cx(m, "madeira", (-.50, .50), (.045, .490), (-.195, .185), ch=.012)
    velocidade(m, -.46, .02, .12, .42, .1856, fino=.045)
    prateleira(m, (-.50, .50), .52, (-.195, .175), xs_de("suporte_raquetes"), esp=.030)
    cx(m, "madeira", (-.475, .475), (.52, 1.34), (-.190, -.165), ch=.006)
    for s in (-1, 1):
        cx(m, "metal", (s * .485 - .014, s * .485 + .014), (.52, 1.38), (-.198, -.150), ch=0)
    placa(m, "pintura", ret((-.50, .50), (1.295, 1.4), .03, 2), -.2, -.130, ch=.005)
    raio(m, .20, 1.31, 1.385, .07, -.1294, "detalhe")
    # berço: trave com pinos entre uma raquete e outra
    cx(m, "metal", (-.475, .475), (.800, .830), (-.165, -.135), ch=0)
    for x in (-.4745, -.2375, 0, .2375, .4745):
        cano(m, "metal", [(x, .815, -.14), (x, .815, .130), (x, .832, .142)], .009, 4)


@movel(400)
def suporte_bike(m):
    m.prisma("madeira", contorno(1.5, .5, .10, 2), .045, (0, 0, 0), ch=.010, seg=1, veio="x")
    cx(m, "metal", (-.70, .70), (.045, .060), (-.034, .034), ch=0, fora=("y-",))
    for s in (-1, 1):
        cx(m, "metal", (-.70, .70), (.045, .078), sorted((s * .034, s * .046)), ch=0, fora=("y-",))
        # berço da roda: dois arcos, um de cada lado do pneu
        for z in (-.052, .052):
            cano(m, "pintura", curva([(s * .565, .05, z * 1.5), (s * .50, .40 - .012, z), (s * .28, .40 - .012, z), (s * .215, .05, z * 1.5)], .06, 2), .0115, 4)
        for zs in ((-.23, -.05), (.05, .23)):  # faixa pintada no tablado
            q = [(s * (.10 + (zs[0] + .24) * .5), zs[0]), (s * (.22 + (zs[0] + .24) * .5), zs[0]), (s * (.22 + (zs[1] + .24) * .5), zs[1]), (s * (.10 + (zs[1] + .24) * .5), zs[1])]
            m.malha("pintura", [(x, .0456, z) for x, z in q], [(3, 2, 1, 0) if s > 0 else (0, 1, 2, 3)], faz_sombra=False)


@movel(300)
def ilha_exposicao(m):
    m.prisma("estrutura", contorno(1.86, 1.26, .16, 4), .05, (0, 0, 0), ch=0)
    m.prisma("pintura", contorno(1.97, 1.37, .20, 4), .070, (0, .045, 0), ch=0, fora=("y+",))
    m.prisma("tampo", contorno(2.0, 1.4, .21, 4), .045, (0, .115, 0), ch=.010, seg=1, veio="x")
    for x, w, c in ((-.12, .16, "pintura"), (.09, .035, "detalhe")):  # a diagonal atravessa o tablado
        m.malha(c, [(x - .30, .1606, .68), (x - .30 + w, .1606, .68), (x + .30 + w, .1606, -.68), (x + .30, .1606, -.68)], [(0, 1, 2, 3)], faz_sombra=False)


@movel(500)
def caixote_ofertas(m):
    for sx in (-1, 1):
        for sz in (-1, 1):
            cx(m, "metal", (sx * .475 - .025, sx * .475 + .025), (0, .60), (sz * .375 - .025, sz * .375 + .025), ch=.006)
    for l in (1, -1):  # ripas: em volta, com fresta
        cx(m, "madeira", (-.455, .455), (.10, .30), sorted((l * .362, l * .386)), ch=.005 if l > 0 else 0)
        cx(m, "pintura", (-.455, .455), (.325, .575), sorted((l * .362, l * .388)), ch=.006 if l > 0 else 0)
        raio(m, .02, .345, .555, .12, l * .3886, "detalhe", l)
        for y0, y1 in ((.10, .30), (.325, .575)):
            cx(m, "madeira", sorted((l * .462, l * .486)), (y0, y1), (-.355, .355), ch=0)
    cx(m, "madeira", (-.46, .46), (.440, .465), (-.36, .36), ch=0)
    # cartaz de desconto em cima da borda de trás
    placa(m, "pintura", ret((-.17, .17), (.56, .70), .03, 2), -.398, -.380, ch=.004)
    disco(m, "detalhe", .020, -.062, .650, -.3794, 8); disco(m, "detalhe", .020, .062, .610, -.3794, 8)
    chapa(m, "detalhe", [(-.052, .590), (-.032, .590), (.052, .672), (.032, .672)], -.3794)


@movel(700)
def estante_estoque(m):
    for sx in (-1, 1):
        for sz in (-1, 1):
            cx(m, "estrutura", (sx * .780 - .020, sx * .780 + .020), (0, 1.8), (sz * .230 - .020, sz * .230 + .020), ch=.005)
            cx(m, "atlas", (sx * .772 - .028, sx * .772 + .028), (0, .012), (sz * .222 - .028, sz * .222 + .028), ch=0, cor=BORRACHA, fora=("y-",))
        for y in (.40, .98, 1.54):
            cx(m, "estrutura", (sx * .780 - .009, sx * .780 + .009), (y - .014, y + .014), (-.212, .212), ch=0, fora=("z-", "z+"))
    for y in (.12, .70, 1.26):
        cx(m, "madeira", (-.758, .758), (y - .022, y), (-.232, .232), ch=.004)
        for l in (1, -1):
            cx(m, "pintura" if l > 0 else "estrutura", (-.762, .762), (y - .060, y - .008), sorted((l * .232, l * .246)), ch=.004 if l > 0 else 0)
        for x in (-.55, -.18, .18, .55):
            etiqueta(m, x, y - .046, .2466)
    for a, b in ((-1, 1), (1, -1)):  # contraventamento em X
        cano(m, "metal", [(a * .765, .16, -.236), (b * .765, 1.70, -.236)], .007, 4)
    cx(m, "estrutura", (-.765, .765), (1.735, 1.775), (-.240, -.220), ch=.004)


@movel(900)
def balcao_esportes(m):
    m.prisma("tampo", contorno(2.1, .8, .07, 4), .040, (0, .660, 0), ch=.010, seg=2, veio="x")
    cx(m, "estrutura", (-.98, .98), (0, .075), (-.30, .310), ch=0, fora=("y-", "y+"))
    # frente curva nas pontas, com a faixa da marca; por trás é oco de verdade
    m.prisma("madeira", [(x, z + .285) for x, z in contorno(2.02, .13, (.06, .01, .01, .06), 3)], .585, (0, .075, 0), ch=0, veio="x", fora=("y+",))
    for a, b in ((-1.01, -.98), (.98, 1.01), (.31, .335)):
        cx(m, "madeira", (a, b), (.075, .660), (-.350, .225), ch=.005 if abs(a) > .5 else 0)
    cx(m, "madeira", (-.98, .98), (.075, .105), (-.345, .225), ch=0)
    for y in (.22, .505):
        cx(m, "metal", (-.905, .905), (y - .005, y + .005), (.345, .3535), ch=0)
    velocidade(m, -.88, .22, .235, .490, .3508, fino=.06)
    # lado de quem atende: vão com prateleira e duas gavetas
    cx(m, "madeira", (-.98, .31), (.36, .382), (-.335, .220), ch=.004)
    for y in ((.11, .355), (.375, .625)):
        cx(m, "madeira", (.34, .975), y, (-.362, -.335), ch=.006)
        cx(m, "metal", (.55, .76), (y[1] - .060, y[1] - .042), (-.380, -.362), ch=.004)
    # bola em relevo na ponta da faixa
    m.torno("detalhe", [(.088, 0), (.080, .012), (.050, .020), (0, .023)], (-.72, .3625, .350), lados=16, eixo="z", lim=60)
    for k in range(5):
        t = np.radians(90 + 72 * k)
        c = np.array([-.72 + .060 * np.cos(t), .3625 + .060 * np.sin(t)])
        chapa(m, "pintura", [tuple(c + .017 * np.array([np.cos(t + a), np.sin(t + a)])) for a in np.radians([180, 252, 324, 36, 108])], .3712)
    chapa(m, "pintura", [(-.72 + .024 * np.cos(np.radians(90 + 72 * k)), .3625 + .024 * np.sin(np.radians(90 + 72 * k))) for k in range(5)], .3735)


@movel(900)
def caixa_expresso(m):
    cx(m, "estrutura", (-.50, .50), (0, .06), (-.27, .27), ch=0, fora=("y-", "y+"))
    cx(m, "madeira", (-.55, .13), (.055, .590), (-.33, .33), ch=.012, seg=2)
    velocidade(m, -.51, -.18, .12, .52, .3306, incl=.45, fino=.04)
    m.prisma("tampo", [(x - .205, z) for x, z in contorno(.69, .70, .04, 3)], .035, (0, .590, 0), ch=.008, seg=1, veio="x")
    # leitor no tampo: vidro com a mira
    cx(m, "metal", (-.33, .01), (.622, .634), (-.02, .27), ch=.005)
    m.malha("visor", [(-.30, .6346, .24), (-.02, .6346, .24), (-.02, .6346, .01), (-.30, .6346, .01)], [(0, 1, 2, 3)], faz_sombra=False)
    m.malha("atlas", [(-.28, .6352, .130), (-.04, .6352, .130), (-.04, .6352, .120), (-.28, .6352, .120)], [(0, 1, 2, 3)], cor="#E4572E", faz_sombra=False)
    # tela inclinada no pescoço
    cano(m, "metal", [(-.16, .62, -.18), (-.16, .74, -.18), (-.16, .80, -.13)], .024, 8)
    R = (-14, 0, 0)
    G = giro(*R)
    c = np.array([-.16, .800, -.085])
    m.caixa("metal", (.46, .27, .034), c, ch=.012, seg=2, rot=R)
    def tela(comp, x, y, e=.0175, **kw):
        P = [c + G @ np.array([a, b, e]) for a, b in ((x[0], y[0]), (x[1], y[0]), (x[1], y[1]), (x[0], y[1]))]
        m.malha(comp, P, [(0, 1, 2, 3)], faz_sombra=False, **kw)
    tela("atlas", (-.212, .212), (-.118, .118), cor="#1F2A38")
    tela("pintura", (-.212, .212), (.066, .118), .0181)
    tela("atlas", (-.19, .04), (-.020, .044), .0181, cor=CREME)
    tela("atlas", (-.19, .04), (-.096, -.040), .0181, cor="#93A5B8")
    tela("atlas", (.06, .19), (-.096, .044), .0181, cor="#5FB878")
    # maquininha de cartão
    cano(m, "metal", [(.075, .62, .02), (.075, .70, .02)], .012, 6)
    m.caixa("estrutura", (.085, .150, .030), (.075, .735, .030), ch=.008, rot=(-28, 0, 0))
    g = giro(-28, 0, 0)
    for y0, y1, cor in ((.012, .055, "#BFE3D0"), (-.055, -.006, "#8B929C")):
        P = [np.array([.075, .735, .030]) + g @ np.array([a, b, .0156]) for a, b in ((-.030, y0), (.030, y0), (.030, y1), (-.030, y1))]
        m.malha("atlas", P, [(0, 1, 2, 3)], cor=cor, faz_sombra=False)
    # bandeja das compras, mais baixa, com arco pra pendurar a sacola
    cx(m, "madeira", (.13, .55), (.055, .440), (-.27, .27), ch=.010)
    cx(m, "metal", (.135, .55), (.440, .456), (-.30, .30), ch=.005)
    for z in (-.295, .295):
        cx(m, "metal", (.14, .55), (.456, .490), (z - .006, z + .006), ch=0)
    cx(m, "metal", (.538, .55), (.456, .490), (-.29, .29), ch=0)
    cano(m, "pintura", curva([(.34, .45, -.24), (.34, .86, -.24), (.34, .86, .02)], .05, 2), .011, 6)
    # luz de chamada
    m.torno("pintura", [(.020, .925), (.020, .940), (.012, .950), (0, .950)], (-.16, 0, -.115), lados=8)


@movel(500)
def banco_prova(m):
    for s in (-1, 1):  # dois assentos estofados
        cx(m, "pintura", (min(s * .004, s * .60), max(s * .004, s * .60)), (.350, .42), (-.225, .225), ch=.022, seg=2)
        cx(m, "madeira", (s * .52 - .03, s * .52 + .03), (0, .322), (-.195, .195), ch=.008)
    cx(m, "metal", (-.585, .585), (.320, .352), (-.205, .205), ch=.005)
    cx(m, "madeira", (-.49, .49), (.090, .112), (-.180, .180), ch=.005)  # prateleira pro sapato
    cx(m, "madeira", (-.012, .012), (.112, .320), (-.17, .17), ch=0, fora=("y-", "y+"))


@movel(1300)
def provador(m):
    h = 1.98
    cx(m, "madeira", (-.516, .516), (0, h), (-.535, -.50), ch=.006)
    for s in (-1, 1):
        cx(m, "madeira", sorted((s * .515, s * .55)), (0, h), (-.55, .50), ch=.008)
        cx(m, "metal", (s * .530 - .020, s * .530 + .020), (0, 1.99), (.495, .545), ch=.006)
        x = s * .5505
        P = [(x, .30, .20), (x, .30, .02), (x, 1.70, -.42), (x, 1.70, -.24)]  # a faixa nas laterais de fora
        m.malha("pintura", P if s > 0 else P[::-1], [(0, 1, 2, 3)], faz_sombra=False)
        Q = [(x, .30, -.03), (x, .30, -.07), (x, 1.70, -.51), (x, 1.70, -.47)]
        m.malha("detalhe", Q if s > 0 else Q[::-1], [(0, 1, 2, 3)], faz_sombra=False)
    placa(m, "pintura", ret((-.55, .55), (1.83, 2.0), .035), .485, .55, ch=.006)
    raio(m, .16, 1.85, 1.98, .10, .5506, "detalhe")
    cano(m, "metal", [(-.515, 1.775, .490), (.515, 1.775, .490)], .013, 6)
    # cortina recolhida num lado, cobrindo pouco mais da metade
    def pano(u, v):
        k = v ** .7
        x = -.500 + u * (.60 + .035 * (1 - k))
        return x, .075 + 1.690 * v, .487 + (.030 - .012 * k) * np.sin(u * 4.5 * 2 * np.pi)
    m.grade("detalhe", lambda u, v: pano(u, .12 + .88 * v), 18, 1, esp=.006, lim=80)
    m.grade("pintura", lambda u, v: pano(u, .12 * v), 18, 1, esp=.006, lim=80)  # barra
    # dentro: espelho, banquinho, gancho e tapete
    chapa(m, "visor", ret((-.24, .24), (.55, 1.62), .03, 2), -.4930)
    cx(m, "madeira", (.20, .515), (.300, .335), (-.50, -.20), ch=.008)
    fundo_provador(m)
    cano(m, "metal", [(.515, 1.50, 0), (.460, 1.495, 0), (.450, 1.53, 0)], .009, 5)
    m.prisma("atlas", contorno(.80, .80, .05, 1), .008, (0, 0, -.02), ch=0, cor="#8C95A3", fora=("y-",))


def fundo_provador(m):
    z0, z1 = -.55, -.535
    cx(m, "estrutura", (-.515, .515), (0, .13), (z0, z1), ch=.006)
    cx(m, "pintura", (-.515, .515), (1.80, 1.98), (z0, z1), ch=.006)
    cx(m, "detalhe", (-.515, .515), (1.765, 1.80), (z0 + .003, z1), ch=.004)
    cx(m, "detalhe", (-.515, .515), (.13, .165), (z0 + .003, z1), ch=.004)
    x0, x1, y0, y1, b = -.43, .43, .26, 1.68, .034
    cx(m, "pintura", (x0, x1), (y0, y1), (-.542, z1), ch=.004)
    for xa, xb, ya, yb in ((x0 - b, x1 + b, y1, y1 + b), (x0 - b, x1 + b, y0 - b, y0), (x0 - b, x0, y0, y1), (x1, x1 + b, y0, y1)):
        cx(m, "detalhe", (xa, xb), (ya, yb), (z0, z1), ch=.005)
    z = -.5425
    for xa, w in ((-.30, .13), (-.30 + .13 * 1.35, .036)):
        d = (y1 - .12 - (y0 + .12)) * .32
        chapa(m, "detalhe", [(xa, y0 + .12), (xa + w, y0 + .12), (xa + w + d, y1 - .55), (xa + d, y1 - .55)], z, -1)
    cy = 1.36
    disco(m, "detalhe", .16, 0, cy, z, n=20, lado=-1)
    disco(m, "estrutura", .135, 0, cy, z - .0008, n=20, lado=-1)
    zc = z - .0016
    for (ax, ay), (bx, by) in (((-.105, cy - .045), (.105, cy - .045)), ((-.105, cy - .045), (0, cy + .035)), ((.105, cy - .045), (0, cy + .035))):
        dx, dy = bx - ax, by - ay
        n = (dx * dx + dy * dy) ** .5
        px, py = -dy / n * .007, dx / n * .007
        chapa(m, "detalhe", [(ax - px, ay - py), (bx - px, by - py), (bx + px, by + py), (ax + px, ay + py)], zc, -1)
    cano(m, "detalhe", [(0, cy + .035, zc - .004), (0, cy + .06, zc - .004), (.018, cy + .078, zc - .004), (.036, cy + .066, zc - .004)], .0065, 5)


@movel(350)
def medidor_pe(m):
    m.prisma("metal", contorno(.42, .50, .045, 2), .018, (0, 0, 0), ch=.005, seg=1)
    chapa_y = lambda comp, P, y=.0186, **kw: m.malha(comp, [(x, y, z) for x, z in P], [tuple(range(len(P)))], faz_sombra=False, **kw)
    # os dois pés desenhados (um pro medir, outro pra apoiar)
    for s in (-1, 1):
        pe = [(.035, .150), (.048, .060), (.056, -.050), (.050, -.110), (.020, -.150), (-.020, -.145), (-.044, -.110), (-.046, -.050), (-.036, .060), (-.034, .150), (-.018, .178), (.018, .178)]
        P = [(s * (.095 - x * 1.12), z * 1.02) for x, z in pe]
        chapa_y("pintura" if s < 0 else "detalhe", P if s < 0 else P[::-1])
        a = np.radians(np.linspace(-15, 195, 5))  # calcanheira
        S = []
        for t in a:
            c, q = np.cos(t), np.sin(t)
            S.append([(s * .095 + r * c, y, .150 + r * q * .85) for r, y in ((.066, .016), (.066, .105), (.060, .118), (.052, .105), (.054, .016))])
        m.loft("estrutura", S, lim=50)
        for k in range(3):  # régua
            z = .05 - k * .070
            w = .030 if k % 2 == 0 else .018
            x = s * .203
            P = [(x, z + .004), (x - s * w, z + .004), (x - s * w, z - .004), (x, z - .004)]
            chapa_y("atlas", P if s < 0 else P[::-1], cor=CREME)
    # cursor que encosta no dedão
    cx(m, "pintura", (-.185, -.005), (.018, .046), (-.205, -.175), ch=.006)
    cx(m, "metal", (-.010, .010), (.018, .034), (-.215, .120), ch=.004)


@movel(250)
def espelho_loja(m):
    m.moldura("madeira", (.60, 1.40), (.500, 1.300), .045, (0, .80, -.020), ch=.010, seg=1, eixo="z")
    chapa(m, "visor", [(-.252, .148), (.252, .148), (.252, 1.452), (-.252, 1.452)], .006)
    cx(m, "estrutura", (-.255, .255), (.145, 1.455), (-.014, -.004), ch=0)
    raio(m, .05, .152, .330, .065, .0066)  # adesivo no canto
    for s in (-1, 1):
        cx(m, "metal", (s * .235 - .022, s * .235 + .022), (0, .040), (-.10, .10), ch=.007)
        cx(m, "metal", (s * .235 - .012, s * .235 + .012), (.03, .12), (-.012, .018), ch=0, fora=("y-", "y+"))


@movel(700)
def mini_gol(m):
    z0, z1, zt, H, W = .355, -.365, .02, .965, .865
    r = .033
    cano(m, "detalhe", curva([(-W, 0, z0), (-W, H, z0), (W, H, z0), (W, 0, z0)], .05, 2), r, 7)
    for s in (-1, 1):  # atrás: braço de cima, descida e base
        cano(m, "detalhe", curva([(s * W, H, z0), (s * W, H, zt), (s * W, .024, z1), (s * W, .024, z0)], .05, 2), .019, 6)
    cano(m, "pintura", [(-W, .024, z1), (W, .024, z1)], .022, 6)
    cano(m, "detalhe", [(-W, H - .004, zt), (W, H - .004, zt)], .014, 5)
    def fio(a, b, nr):
        a, b, nr = (np.array(v, float) for v in (a, b, nr))
        d = np.cross(b - a, nr); d = d / np.linalg.norm(d) * .0038
        dupla(m, "atlas", [a - d, b - d, b + d, a + d], cor="#EDF1F4")
    T = lambda k: (H - (H - .024) * k, zt + (z1 - zt) * k)  # descida do fundo
    for x in np.linspace(-W, W, 12)[1:-1]:
        fio((x, H, z0 - .03), (x, H, zt), (0, 1, 0)); fio((x, H, zt), (x, .024, z1), (0, .4, -1))
    for k in (.14, .30, .46, .62, .78, .92):
        y, z = T(k)
        fio((-W, y, z), (W, y, z), (0, .4, -1))
        for s in (-1, 1):
            fio((s * W, y, z), (s * W, y, z0), (1, 0, 0))
    fio((-W, H, .19), (W, H, .19), (0, 1, 0))
    for s in (-1, 1):
        for z in (.24, .12, 0, -.12, -.24):
            y = H if z >= zt else H - (H - .024) * (z - zt) / (z1 - zt)
            fio((s * W, .024, z), (s * W, y, z), (1, 0, 0))
        # alvos nos cantos: acertou, ganhou brinde
        g = np.arange(12) * 2 * np.pi / 12
        x = s * .60
        for c, r0, r1 in (("pintura", .135, .085), ("detalhe", .085, .040), ("pintura", .040, 0)):
            P = [(x + r0 * np.cos(t), .70 + r0 * np.sin(t), .300) for t in g] + ([(x + r1 * np.cos(t), .70 + r1 * np.sin(t), .300) for t in g] if r1 else [])
            m.malha(c, P, [(i, (i + 1) % 12, 12 + (i + 1) % 12, 12 + i) for i in range(12)] if r1 else [tuple(range(12))], faz_sombra=False)
        disco(m, "estrutura", .135, x, .70, .298, 12, -1)
        for dx in (-.07, .07):
            cano(m, "metal", [(x + dx, .80, .299), (x + dx, H, z0 - .02)], .004, 3)


@movel(900)
def esteira_teste(m):
    # corre olhando pro painel, que fica no fundo; sobe pela frente (+Z)
    cx(m, "estrutura", (-.33, .33), (.050, .150), (-.66, .72), ch=.012, seg=2)
    cx(m, "atlas", (-.235, .235), (.150, .156), (-.46, .715), ch=0, cor="#24262B", fora=("y-",))
    for s in (-1, 1):
        cx(m, "madeira", sorted((s * .240, s * .345)), (.140, .170), (-.50, .745), ch=.008)
        P = [(s * .275, .1706, .50), (s * .310, .1706, .50), (s * .310, .1706, -.10), (s * .275, .1706, -.16)]
        m.malha("pintura", P if s > 0 else P[::-1], [(0, 1, 2, 3)], faz_sombra=False)
        cano(m, "metal", [(s * .349, .10, -.46), (s * .335, .98, -.62)], .026, 8, achata=.7)
        cano(m, "metal", curva([(s * .335, .92, -.60), (s * .335, .90, -.22), (s * .335, .80, -.17)], .04, 2), .017, 6)
        cano(m, "pintura", [(s * .335, .911, -.42), (s * .335, .901, -.25)], .022, 8)
        for z in (-.60, .66):
            m.cilindro("atlas", .040, .040, (s * .30 - .020, .040, z), "x", lados=8, ch=0, cor=BORRACHA)
    for z in (.42, .10, -.22):  # marcas da lona: setas de velocidade
        m.malha("atlas", [(-.10, .1566, z + .05), (0, .1566, z - .01), (.10, .1566, z + .05), (.10, .1566, z + .02), (0, .1566, z - .04), (-.10, .1566, z + .02)],
                [(0, 1, 4, 5), (1, 2, 3, 4)], cor="#565B66", faz_sombra=False)
    # capô do motor
    m.perfil("pintura", [(-.745, .060), (-.42, .060), (-.42, .175), (-.50, .225), (-.70, .215), (-.745, .16)][::-1], .64, ch=.012, seg=1)
    velo = [(-.10, 0), (0, 0), (.09, 1), (-.01, 1)]
    m.malha("detalhe", [(x, .1755 + .0505 * k, -.4195 - .0815 * k) for x, k in velo], [(0, 1, 2, 3)], faz_sombra=False)
    # painel
    R = (-24, 0, 0)
    G, c = giro(*R), np.array([0, 1.030, -.610])
    m.caixa("estrutura", (.72, .235, .050), c, ch=.018, seg=2, rot=R)
    def tela(comp, x, y, e, **kw):
        m.malha(comp, [c + G @ np.array([a, b, e]) for a, b in ((x[0], y[0]), (x[1], y[0]), (x[1], y[1]), (x[0], y[1]))], [(0, 1, 2, 3)], faz_sombra=False, **kw)
    tela("atlas", (-.19, .19), (-.070, .088), .0256, cor="#152233")
    for k, h in enumerate((.030, .055, .080, .060, .100, .075, .045)):
        tela("atlas", (-.165 + k * .034, -.143 + k * .034), (-.055, -.055 + h), .0262, cor="#4BE0C4")
    tela("atlas", (.095, .170), (.030, .070), .0262, cor=MOSTARDA)
    tela("atlas", (.095, .170), (-.050, .005), .0262, cor="#DDE6EE")
    for s in (-1, 1):
        for y, cor in ((.045, "#5FB878"), (-.030, "#E4572E")):
            P = [c + G @ np.array([s * .265 + .026 * np.cos(t), y + .026 * np.sin(t), .0258]) for t in np.arange(8) * np.pi / 4]
            m.malha("atlas", P, [tuple(range(8))], cor=cor, faz_sombra=False)
    cano(m, "metal", [(-.335, .84, -.594), (.335, .84, -.594)], .018, 6)


@movel(900)
def tabela_basquete(m):
    cx(m, "estrutura", (-.36, .36), (.03, .20), (-.35, .16), ch=.030, seg=2)
    cx(m, "pintura", (-.30, .30), (.19, .225), (-.31, .12), ch=.012)
    raio(m, -.06, .06, .17, .09, .1606)
    for s in (-1, 1):
        m.cilindro("atlas", .045, .04, (s * .31 - .02, .045, .13), "x", lados=8, ch=0, cor=BORRACHA)
    cano(m, "metal", curva([(0, .21, -.22), (0, 1.45, -.22), (0, 1.80, -.02)], .15, 3), .040, 10)
    cano(m, "metal", [(0, 1.10, -.225), (0, 1.62, -.01)], .018, 6)
    # tabela, com a borda e o quadrado da mira na cor da marca
    y0, y1, z = 1.42, 2.2, .030
    placa(m, "detalhe", ret((-.60, .60), (y0, y1), .05), z - .032, z, ch=.007)
    def quadro(x0, x1, a, b, w, comp):
        e, i = [(x0, a), (x1, a), (x1, b), (x0, b)], [(x0 + w, a + w), (x1 - w, a + w), (x1 - w, b - w), (x0 + w, b - w)]
        m.malha(comp, [(x, y, z + .0007) for x, y in e + i], [(k, (k + 1) % 4, 4 + (k + 1) % 4, 4 + k) for k in range(4)], faz_sombra=False)
    quadro(-.565, .565, y0 + .035, y1 - .035, .035, "pintura")
    quadro(-.17, .17, 1.60, 1.86, .026, "pintura")
    # aro e rede
    R, c, h = .130, np.array([0, 0, .213]), 1.575
    n = 14
    g = np.arange(n) * 2 * np.pi / n
    cano(m, "atlas", [(R * np.cos(t), h, c[2] + R * np.sin(t)) for t in g], .0105, 5, fechado=True, cor="#E4572E")
    cx(m, "atlas", (-.055, .055), (h - .060, h + .018), (z, z + .016), ch=.004, cor="#E4572E")
    cx(m, "atlas", (-.030, .030), (h - .010, h + .006), (z + .01, z + .062), ch=0, cor="#E4572E")
    niv = [(.127, 0), (.104, -.075), (.082, -.150), (.078, -.205)]
    for q in range(3):
        (r0, a), (r1, b) = niv[q], niv[q + 1]
        for k in range(8):
            for d in (-.5, .5):
                t0, t1 = 2 * np.pi * (k + q * .5) / 8, 2 * np.pi * (k + q * .5 + d) / 8
                A, B = np.array([r0 * np.cos(t0), h + a, c[2] + r0 * np.sin(t0)]), np.array([r1 * np.cos(t1), h + b, c[2] + r1 * np.sin(t1)])
                w = np.array([0, .0045, 0])
                dupla(m, "atlas", [A - w, B - w, B + w, A + w], cor="#F4F6F8")


@movel(300)
def placa_setor(m):
    # caixa de luz com o painel liso dos dois lados (o jogo escreve a 1,5 cm da medida)
    placa(m, "estrutura", ret((-.40, .40), (.955, 1.545), .045, 1), -.142, .142, ch=.010)
    for l in (1, -1):
        chapa(m, "pintura", ret((-.35, .35), (1.0, 1.5), .03, 2), l * .1426, l)
        raio(m, -.10, .16, .84, .030, l * .0306, "pintura", l, incl=.08)
    cx(m, "madeira", (-.12, .12), (.05, .96), (-.030, .030), ch=.010)
    m.prisma("metal", contorno(.52, .30, .05, 1), .055, (0, 0, 0), ch=.010, seg=1)
    placa(m, "pintura", [(-.20, 1.545), (.16, 1.545), (.245, 1.70), (-.115, 1.70)], -.018, .018, ch=.005)


# --- decoração ---------------------------------------------------------------------------------------
def taca(m, x, y, z, h, cor=OURO, alca=True, lados=8):
    f = h / .20
    m.torno("atlas", [(.034 * f, 0), (.030 * f, .022 * f), (.010 * f, .050 * f), (.040 * f, .110 * f), (.046 * f, .20 * f), (0, .15 * f)],
            (x, y, z), lados=lados, cor=cor, lim=50)
    if alca:
        for s in (-1, 1):
            cano(m, "atlas", [(x + s * .044 * f, y + .180 * f, z), (x + s * .070 * f, y + .165 * f, z), (x + s * .036 * f, y + .105 * f, z)], .0055 * f, 3, cor=cor)


@movel(900)
def vitrine_trofeus(m):
    cx(m, "estrutura", (-.46, .46), (0, .05), (-.17, .17), ch=0, fora=("y-", "y+"))
    cx(m, "madeira", (-.50, .50), (.045, .40), (-.20, .20), ch=.012, fora=("y-",))
    velocidade(m, -.46, .08, .10, .345, .2006, fino=.04)
    cx(m, "madeira", (-.485, .485), (.40, 1.21), (-.196, -.178), ch=0, fora=("y-", "y+"))
    for s in (-1, 1):
        cx(m, "madeira", sorted((s * .465, s * .497)), (.39, 1.21), (-.196, .185), ch=.006)
    placa(m, "pintura", ret((-.50, .50), (1.20, 1.30), .025, 1), -.20, .20, ch=.006)
    raio(m, .18, 1.215, 1.285, .06, .2006, "detalhe")
    cx(m, "vidro", (-.462, .462), (.808, .818), (-.176, .165), ch=0, faz_sombra=False)
    cx(m, "metal", (-.464, .464), (.806, .819), (.162, .170), ch=0)
    chapa(m, "vidro", [(-.463, .402), (.463, .402), (.463, 1.20), (-.463, 1.20)], .186)
    cx(m, "metal", (-.006, .006), (.40, 1.20), (.182, .190), ch=0, fora=("y-", "y+"))
    for s in (-1, 1):
        cx(m, "metal", sorted((s * .020, s * .030)), (.74, .88), (.186, .200), ch=0, fora=("z-",))
    # prêmios: taça grande, taças menores, bola de prata e medalhas
    cx(m, "estrutura", (-.115, .115), (.40, .450), (-.10, .10), ch=0)
    taca(m, 0, .450, 0, .290, lados=9)
    taca(m, -.300, .400, .0, .200, PRATA)
    taca(m, -.310, .818, 0, .210)
    m.torno("atlas", [(.040, 0), (.034, .030), (.016, .085)], (0, .818, 0), lados=7, cor=ESCURO, lim=40)
    m.torno("atlas", [(0, .080), (.055, .105), (.062, .160), (0, .200)], (0, .818, 0), lados=9, cor=PRATA, lim=60)
    for x, y, cor in ((.300, .60, OURO), (.250, 1.02, PRATA), (.360, 1.02, "#C47F45")):
        chapa(m, "pintura", [(x - .012, y), (x + .012, y), (x + .034, y + .13), (x - .034, y + .13)], -.172)
        m.cilindro("atlas", .034, .010, (x, y - .02, -.174), "z", lados=8, ch=0, cor=cor, tampas=(False, True))
    taca(m, .300, .400, .05, .13, "#C47F45", False, 8)


@movel(250)
def poster_atleta(m):
    m.moldura("estrutura", (.90, 1.20), (.820, 1.120), .050, (0, .60, -.025), ch=.008, seg=1, eixo="z")
    chapa(m, "pintura", [(-.412, .038), (.412, .038), (.412, 1.162), (-.412, 1.162)], .004)
    cx(m, "estrutura", (-.41, .41), (.04, 1.16), (-.025, -.018), ch=0)
    # faixas da pista passando atrás
    for x, w, cor in ((-.30, .20, "madeira"), (-.05, .035, "detalhe")):
        chapa(m, cor, [(x - .11, .04), (x - .11 + w, .04), (x + .36 + w, 1.16), (x + .36, 1.16)], .0052)
    # corredor em pedaços: cápsulas chapadas
    def osso(a, b, ra, rb, comp="atlas", z=.0068, **kw):
        a, b = np.array(a, float), np.array(b, float)
        g = np.arctan2(*(b - a)[::-1])
        P = [a + ra * np.array([np.cos(g + t), np.sin(g + t)]) for t in np.radians([90, 135, 180, 225, 270])] + [b + rb * np.array([np.cos(g + t), np.sin(g + t)]) for t in np.radians([-90, -45, 0, 45, 90])]
        chapa(m, comp, [tuple(p) for p in P], z, **kw)
    E = dict(cor=ESCURO)
    disco(m, "atlas", .068, .115, .935, .0068, 12, **E)
    osso((.065, .800), (-.030, .545), .078, .060, "detalhe", .0076)
    osso((.075, .855), (.105, .905), .028, .026, **E)
    osso((.085, .800), (.215, .690), .034, .026, "atlas", .0084, **E); osso((.215, .690), (.300, .790), .026, .022, "atlas", .0084, **E)  # braço da frente
    osso((.030, .805), (-.110, .730), .034, .026, **E); osso((-.110, .730), (-.190, .610), .026, .022, **E)
    osso((-.010, .530), (.165, .440), .056, .042, "atlas", .0084, **E); osso((.165, .440), (.120, .240), .038, .026, "atlas", .0084, **E); osso((.115, .225), (.185, .205), .026, .020, "detalhe", .009)
    osso((-.040, .530), (-.165, .370), .054, .040, **E); osso((-.165, .370), (-.330, .400), .036, .024, **E); osso((-.335, .410), (-.355, .335), .026, .018, "detalhe", .009)


@movel(300)
def flamulas(m):
    y = lambda x: .485 - .085 * (1 - (x / .78) ** 2)
    cano(m, "atlas", [(x, y(x), 0) for x in np.linspace(-.785, .785, 9)], .006, 4, cor=CREME)
    for i, x in enumerate(np.linspace(-.66, .66, 7)):
        c = ("pintura", "detalhe", "atlas")[i % 3]
        kw = dict(cor=MOSTARDA) if c == "atlas" else {}
        a, b = y(x - .085) - .002, y(x + .085) - .002
        placa(m, c, [(x - .085, a), (x + .085, b), (x, (a + b) / 2 - .388)], -.006, .006, ch=0, **kw)
        outra = "detalhe" if c != "detalhe" else "pintura"
        for l in (1, -1):  # tarja no alto da flâmula
            chapa(m, outra, [(x - .078, a - .025), (x + .078, b - .025), (x + .067, b - .065), (x - .067, a - .065)], l * .0066, l)
    for s in (-1, 1):
        m.cilindro("metal", .014, .022, (s * .785, .482, -.014), "z", lados=8, ch=0)


@movel(200)
def tapete_quadra(m):
    m.prisma("pintura", contorno(2.4, 1.6, .10, 3), .016, (0, 0, 0), ch=.004, seg=1, fora=("y-",))
    def linha(P, comp="detalhe", y=.0166):
        a = sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(P, P[1:] + P[:1]))
        n = tuple(range(len(P)))
        m.malha(comp, [(x, y, z) for x, z in P], [n[::-1] if a > 0 else n], faz_sombra=False)
    def rq(x0, x1, z0, z1, comp="detalhe", y=.0166):
        linha([(x0, z0), (x1, z0), (x1, z1), (x0, z1)], comp, y)
    w, X, Z = .024, 1.10, .70
    for s in (-1, 1):
        rq(-X, X, s * Z - w / 2, s * Z + w / 2)
        rq(s * X - w / 2, s * X + w / 2, -Z, Z)
        a, b = sorted((s * .66, s * (X - w / 2)))  # garrafão
        rq(a, b, -.24, .24, "madeira", .0163)
        rq(a, b, .24, .24 + w); rq(a, b, -.24 - w, -.24)
        rq(*sorted((s * .66, s * (.66 - w))), -.24 - w, .24 + w)
    rq(-w / 2, w / 2, -Z, -.232); rq(-w / 2, w / 2, .232, Z)
    n = 20
    g = np.arange(n) * 2 * np.pi / n
    P = [(r * np.cos(t), .0168, r * np.sin(t)) for r in (.245, .220) for t in g]
    m.malha("detalhe", P, [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)], faz_sombra=False)


@movel(400)
def placar_eletronico(m):
    placa(m, "estrutura", ret((-.70, .70), (0, .70), .05, 3), -.060, .030, ch=.010)
    m.moldura("metal", (1.33, .63), (1.22, .52), .030, (0, .35, .028), ch=.007, seg=1, eixo="z")
    chapa(m, "atlas", [(-.612, .088), (.612, .088), (.612, .612), (-.612, .612)], .034, cor="#12161D")
    for s in (-1, 1):  # réguas de luz dos lados
        chapa(m, "pintura", [(s * .638 - .012, .12), (s * .638 + .012, .12), (s * .638 + .012, .58), (s * .638 - .012, .58)], .0586)
        for y in (.057, .643):
            m.cilindro("atlas", .009, .004, (s * .638, y, .057), "z", lados=6, ch=0, cor=PRATA, tampas=(False, True))
    raio(m, -.05, .044, .080, .06, .0586)


def bola_emblema(m, x, y, z, r, fundo, comp="detalhe", gomo="estrutura"):
    """Bola em meia calota, com os gomos escuros acompanhando a curva."""
    h = lambda q: fundo * np.sqrt(max(1 - (q / r) ** 2, 0))
    perf = [(r * np.sin(a), fundo * np.cos(a)) for a in np.radians([90, 70, 46, 22])] + [(0, fundo)]
    m.torno(comp, perf, (x, y, z), lados=20, eixo="z", lim=60)
    def poli(cx_, cy_, q, gira, n=5):
        P = [(cx_ + q * np.cos(gira + t), cy_ + q * np.sin(gira + t)) for t in np.arange(n) * 2 * np.pi / n]
        P = [np.array(p) * min(1, r * .97 / max(np.hypot(*p), 1e-6)) for p in P]
        V = [(x + a, y + b, z + h(np.hypot(a, b)) + .004) for a, b in P]
        c = np.mean(P, 0)
        V.append((x + c[0], y + c[1], z + h(np.hypot(*c)) + .005))
        m.malha(gomo, V, [(i, (i + 1) % n, n) for i in range(n)], lim=60, faz_sombra=False)
    poli(0, 0, r * .30, np.pi / 2)
    for k in range(5):
        t = np.pi / 2 + 2 * np.pi * k / 5
        poli(r * .84 * np.cos(t), r * .84 * np.sin(t), r * .27, t + np.pi)
        a, b = r * .30, r * .57  # costura
        d = np.array([-np.sin(t), np.cos(t)]) * .010 * r / .38
        e = np.array([np.cos(t), np.sin(t)])
        V = []
        for q, s in ((a, -1), (a, 1), (b, 1), (b, -1)):
            p = e * q + d * s
            V.append((x + p[0], y + p[1], z + h(q) + .004))
        m.malha(gomo, V, [(3, 2, 1, 0)], faz_sombra=False)


@movel(700, alcance=.3)
def letreiro_esportes(m):
    # corpo: miolo liso, com a ponta direita cortada na diagonal da faixa
    corpo = [(-1.95, .10), (2.22, .10), (2.22 + .60 * .40, .70), (-1.95, .70)]
    placa(m, "pintura", corpo, -.060, .038, ch=0)
    for y0, y1 in ((.070, .112), (.688, .730)):  # moldura
        k = lambda y: 2.22 + (y - .10) * .40
        placa(m, "detalhe", [(-1.95, y0), (k(y0) + .012, y0), (k(y1) + .012, y1), (-1.95, y1)], -.066, .056, ch=.006)
    k = lambda y: 2.22 + (y - .10) * .40
    placa(m, "detalhe", [(k(.07) - .03, .07), (k(.07) + .012, .07), (k(.73) + .012, .73), (k(.73) - .03, .73)], -.066, .056, ch=.006)
    # raios de velocidade: saem da bola e afinam pra direita, por cima e por baixo
    for y, h, x1 in ((.757, .036, .30), (.043, .036, 1.15), (.795, .010, -.55), (.005, .010, -.10)):
        placa(m, "pintura" if h > .02 else "detalhe", [(-2.10, y - h / 2 if h > .02 else y - .005), (x1, y - .003), (x1 + .04, y + .003), (-2.10, y + h / 2 if h > .02 else y + .005)], -.030, .030, ch=0)
    # a bola
    m.cilindro("estrutura", .400, .060, (-2.10, .40, -.074), "z", lados=20, ch=.006, seg=1)
    bola_emblema(m, -2.10, .40, -.016, .372, .088)
    # parafusos do verso e suportes
    for x in (-1.2, .4, 1.8):
        cx(m, "metal", (x - .04, x + .04), (.20, .60), (-.074, -.058), ch=0)


# --- na mão ------------------------------------------------------------------------------------------
@movel(400, PRODUTO, tam=(.26, .30, .12), alcance=.06)
def sacola(m):
    w, h, d = .26, .215, .12
    # corpo de papel: a boca estreita um pouco e o fole entra dos lados
    def anel(y, a, b, f):
        return [(-a, y, b), (0, y, b + .002), (a, y, b), (a - f, y, 0), (a, y, -b), (0, y, -b - .002), (-a, y, -b), (-a + f, y, 0)]
    m.loft("pintura", [anel(0, w / 2 - .003, d / 2 - .004, 0), anel(.004, w / 2, d / 2 - .002, .001), anel(.11, w / 2, d / 2 - .004, .012), anel(h, w / 2 - .002, d / 2 - .010, .026)], (True, False), lim=30)
    dentro = [anel(h, w / 2 - .005, d / 2 - .013, .026), anel(h - .05, w / 2 - .008, d / 2 - .014, .022)]
    A = [np.array(s) for s in dentro]
    n = 8
    V = np.concatenate(A)
    m.malha("pintura", V, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [tuple(range(n, 2 * n))], tom=.45, lim=30)
    B = np.array(anel(h, w / 2 - .002, d / 2 - .010, .026))
    m.malha("pintura", np.concatenate([B, A[0]]), [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], lim=30)
    # papel de seda saindo
    m.loft("detalhe", [[(x, h - .035, z) for x, z in ((-.09, .03), (.09, .03), (.09, -.03), (-.09, -.03))], [(-.085, h + .018, .022), (.05, h + .004, .026), (.095, h + .022, -.018), (-.05, h + .008, -.024)]], (False, True), lim=20)
    # faixa diagonal nas duas faces
    for l in (1, -1):
        zf = lambda y: l * (float(np.interp(y, (0, .004, .11, h), (d / 2 - .004, d / 2 - .002, d / 2 - .004, d / 2 - .010))) + .0032)
        for x, larg in ((-.075, .070), (.018, .016)):
            for y0, y1 in ((.012, .110), (.110, h - .006)):
                q = lambda a, y: (l * (a + (y - .012) * .40), y, zf(y))
                P = [q(x, y0), q(x + larg, y0), q(x + larg, y1), q(x, y1)]
                m.malha("detalhe", P, [(0, 1, 2, 3)], faz_sombra=False)
        z = l * (d / 2 - .014)
        cano(m, "atlas", curva([(-.055, h - .025, z), (-.050, .2965, z * .75), (.050, .2965, z * .75), (.055, h - .025, z)], .035, 3), .0048, 5, cor="#C9A878")


@movel(700, PRODUTO, tam=(.42, .24, .30), alcance=.07)
def carrinho_reposicao(m):
    w, d, h = .42, .30, .155
    f = lambda y: 1 - .10 * (1 - y / h)
    def anel(y, e=0.0, r=.028):
        return [(x, y, z) for x, z in contorno((w - .02) * f(y) - 2 * e, (d - .02) * f(y) - 2 * e, r, 2)]
    # caixote de plástico: fundo recolhido, aba larga, avesso
    aba = [(x, h - .012, z) for x, z in contorno(w, d, .034, 2)], [(x, h, z) for x, z in contorno(w, d, .034, 2)]
    m.loft("pintura", [anel(0, .006), anel(.008), anel(h - .012), aba[0], aba[1], anel(h, .006), anel(.030, .008)], (True, False), lim=40)
    m.malha("pintura", anel(.031, .008), [tuple(range(12))], tom=.5)
    for l in (1, -1):  # alça vazada e a faixa
        chapa(m, "atlas", ret((-.055, .055), (.100, .128), .012, 2), l * (d / 2 - .0080), l, cor=ESCURO)
        zf = lambda y: l * ((d - .02) * f(y) / 2 + .0008)
        for x, larg in ((-.165, .050), (-.100, .012)):
            m.malha("detalhe", [(l * (x + (y - .02) * .4 + k * larg), y, zf(y)) for y, k in ((.02, 0), (.02, 1), (.125, 1), (.125, 0))], [(0, 1, 2, 3)], faz_sombra=False)
    # carga: caixa de tênis, duas camisetas dobradas e uma caixa em pé
    ini = len(m.pecas)
    m.caixa("detalhe", (.150, .120, .215), (-.090, .110, .0), ch=.005, seg=1, rot=(0, 4, 0))
    m.caixa("atlas", (.162, .034, .226), (-.090, .184, .0), ch=.005, seg=1, rot=(0, 4, 0), cor=MOSTARDA)
    for y, c, cor, g in ((.120, "atlas", "#5FA08A", -5), (.158, "atlas", "#D9614A", 6), (.196, "atlas", CREME, -3)):
        R = giro(0, g, 0)
        S = [[np.array([.092, y, .0]) + R @ np.array([x, k, z]) for x, z in contorno(.165 - 2 * e, .225 - 2 * e, .024, 2)] for e, k in ((.008, -.018), (0, -.008), (0, .010), (.010, .019))]
        m.loft(c, S, cor=cor, lim=60)
    m.torno("detalhe", [(.026, .2152), (.040, .2195), (.048, .2152)], (.092, 0, -.055), lados=10, lim=70)


if __name__ == "__main__":
    for f in FEITOS:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
