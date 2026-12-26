"""Peças da bancada de assistência técnica (minijogos): computador, console, celular, notebook, TV de tubo e ferramentas.
Deitadas, prontas pra ver de cima; pivô no centro da base; escala de brinquedo. Cada conjunto se encaixa pelas posições de
CONJUNTOS, que este arquivo grava em data/servicos/pecas_tecnologia.json.
Uso: /opt/bpyenv/bin/python fontes_blender/tecnologia/oficina.py [ids...]"""
import json
from kit import *  # noqa: F403

PASTA = "assets/modelos/oficina/"
PECAS = {}

# Na ordem de montar. pos = pivô da peça (centro da base dela) com a base do conjunto no zero.
CONJUNTOS = {
    "pc": {"base": "pc_gabinete", "pecas": [
        {"id": "pc_placa_mae", "pos": [-.092, .014, -.040], "giro": 0},
        {"id": "pc_processador", "pos": [-.112, .026, -.092], "giro": 0},
        {"id": "pc_cooler", "pos": [-.112, .034, -.092], "giro": 0},
        {"id": "pc_memoria", "pos": [-.018, .026, -.092], "giro": 0},
        {"id": "pc_placa_video", "pos": [-.088, .034, .048], "giro": 0},
        {"id": "pc_ssd", "pos": [.122, .020, -.024], "giro": 0},
        {"id": "pc_fonte", "pos": [.122, .014, .098], "giro": 0},
        {"id": "pc_tampa", "pos": [0, .112, 0], "giro": 0, "tampa": True, "mede": False}], "parafusos": [[x, .1224, z] for x, z in ((-.211, -.166), (.211, -.166), (.211, .166), (-.211, .166))]},
    "console": {"base": "console_base", "pecas": [
        {"id": "console_placa", "pos": [-.078, .010, 0], "giro": 0},
        {"id": "console_ventoinha", "pos": [-.088, .022, -.050], "giro": 0},
        {"id": "console_fonte", "pos": [.086, .010, -.076], "giro": 0},
        {"id": "console_leitor", "pos": [.086, .010, .042], "giro": 0},
        {"id": "console_tampa", "pos": [0, .056, 0], "giro": 0, "tampa": True, "mede": False}], "parafusos": [[x, .0784, z] for x, z in ((-.155, -.112), (.155, -.112), (.155, .112), (-.155, .112))]},
    "celular": {"base": "celular_base", "pecas": [
        {"id": "celular_placa", "pos": [.024, .008, -.092], "giro": 0},
        {"id": "celular_camera", "pos": [-.044, .008, -.104], "giro": 0},
        {"id": "celular_bateria", "pos": [0, .008, .040], "giro": 0},
        {"id": "celular_tela", "pos": [0, .022, 0], "giro": 0, "tampa": True}]},
    "notebook": {"base": "notebook_base", "pecas": [
        {"id": "notebook_ventoinha", "pos": [-.120, .010, -.052], "giro": 0},
        {"id": "notebook_memoria", "pos": [.092, .012, -.050], "giro": 0},
        {"id": "notebook_bateria", "pos": [0, .010, .070], "giro": 0},
        {"id": "notebook_teclado", "pos": [0, .028, 0], "giro": 0, "tampa": True}]},
    "jogo": {"base": "caixa_jogo_aberta", "pecas": [
        {"id": "manual_jogo", "pos": [-.133, .010, 0], "giro": 0},
        {"id": "disco_jogo", "pos": [.133, .013, 0], "giro": 0}]},
}


def peca(teto=1200, alcance=.05, sombra=.45, centro=True):
    def deco(f):
        def faz():
            m = Tec(f.__name__, PASTA + f.__name__ + ".glb", {"pintura": LISO, "detalhe": LISO, "vidro": ("#BFE6F2", 0, .1, None), "tela": (TELA, 0, .25, None)}, sombra=sombra, alcance=alcance)
            m.alfa["vidro"] = .22
            f(m)
            exporta(m, teto, centro=centro)
        PECAS[f.__name__] = faz
        return f
    return deco


def parafusos(m, xs, zs, y, r=.005):
    for x in xs:
        for z in zs:
            poli_topo(m, "atlas", bola(r, x, z, 8), y, PRATA)
            ch_topo(m, "atlas", (x - r * .7, x + r * .7), (z - r * .16, z + r * .16), y + .0004, GRAFITE)


def bandeja(m, w, h, d, r, esp=.010, fundo=.010, comp="pintura", dentro=GRAFITE):
    """Caixa rasa aberta por cima, de cantos redondos: parede em `comp`, chão escuro."""
    fora, den = contorno(w, d, r, 3), contorno(w - 2 * esp, d - 2 * esp, max(r - esp, .002), 3)
    if len(fora) != len(den):
        raise ValueError("cantos")
    a = lambda pts, y: [(x, y, z) for x, z in pts]
    n = len(fora)
    P = a(fora, 0) + a(fora, h - .002) + a([(x * (1 - .002 / w), z * (1 - .002 / d)) for x, z in fora], h) + a(den, h) + a(den, fundo)
    F = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(4) for i in range(n)]
    ar = np.array(P)
    if np.cross(ar[1] - ar[0], ar[n] - ar[0]) @ (ar[0] * [1, 0, 1]) < 0:
        F = [f[::-1] for f in F]
    m.malha(comp, P, F, lim=40)
    poli_topo(m, "atlas", den, fundo, dentro)


# --- computador -------------------------------------------------------------------------------------
@peca(1500, centro=False)
def pc_gabinete(m):
    bandeja(m, .45, .112, .36, .016, .012, .014, "pintura", "#4A505C")
    # bandeja da placa-mãe, com os espaçadores à vista
    ch_topo(m, "atlas", (-.208, .024), (-.164, .084), .0145, "#5B6270", r=.006)
    for x in (-.190, .006):
        for z in (-.150, -.040, .070):
            m.cilindro("atlas", .005, .003, (x, .0145, z), lados=6, ch=0, cor=OURO)
    ch_topo(m, "atlas", (-.200, .024), (.006, .090), .0150, "#6A7280", r=.004)  # onde a placa de vídeo cai
    # baia do SSD: trilhos e etiqueta
    at(m, CINZA, (.076, .086), (.014, .020), (-.054, .006), ch=.001)
    at(m, CINZA, (.158, .168), (.014, .020), (-.054, .006), ch=.001)
    ch_topo(m, "atlas", (.088, .156), (-.048, 0), .0145, "#7D8696", r=.004)
    # lugar da fonte, com a moldura e a grade
    ch_topo(m, "atlas", (.052, .192), (.036, .160), .0145, "#7D8696", r=.006)
    ch_topo(m, "atlas", (.060, .184), (.044, .152), .0150, "#4A505C", r=.006)
    for k in range(5):
        ch_topo(m, "atlas", (.072, .172), (.058 + k * .018, .064 + k * .018), .0154, PRETO)
    # ventoinha da frente, fixa, com luz
    ventoinha(m, .122, .040, -.112, .044, PRETO, "#9FE8F2", CIANO)
    at(m, PRETO, (.074, .170), (.014, .0395), (-.160, -.064), ch=.004)
    # cabos coloridos
    for k, c in enumerate((AMARELO, VERMELHO, PRETO)):
        m.tubo("atlas", curva([(.046 + k * .007, .018, .060), (.040 + k * .007, .020, -.050), (.040 + k * .007, .018, -.150)], .05, 3), .0028, 5, cor=c)
    # frente (x+): filete de luz e botão; traseira (x-): portas
    at(m, CIANO, (.2245, .2270), (.030, .036), (-.150, .150), ch=.001)
    at(m, CIANO, (.2245, .2270), (.074, .080), (-.150, .150), ch=.001)
    m.cilindro("detalhe", .010, .005, (.224, .056, .120), "x", lados=10, ch=.001)
    for k, c in enumerate((CIANO, PRETO, PRETO, ROSA)):
        at(m, c, (-.2275, -.2245), (.040, .056), (-.140 + k * .022, -.124 + k * .022), ch=.001)


@peca(1300, centro=False)
def pc_placa_mae(m):
    redonda(m, "atlas", .224, .006, .236, .006, (0, 0, 0), ch=.0015, cor=PLACA)
    y = .0062
    for pts in ([(-.09, .02), (.03, .02), (.05, .04), (.10, .04)], [(-.09, .03), (.02, .03), (.05, .055), (.10, .055)], [(.03, -.10), (.03, -.02), (.10, .01)]):  # trilhas
        for (a, b), (c, d) in zip(pts, pts[1:]):
            n = np.array([-(d - b), c - a]); n = n / np.linalg.norm(n) * .0012
            poli_topo(m, "atlas", [(a - n[0], b - n[1]), (c - n[0], d - n[1]), (c + n[0], d + n[1]), (a + n[0], b + n[1])], y, "#3FA38D")
    # soquete do processador
    m.moldura("atlas", (.066, .066), (.048, .048), .006, (-.020, .006, -.052), ch=.001, seg=1, cor=BRANCO)
    ch_topo(m, "atlas", (-.044, .004), (-.076, -.028), y, OURO)
    for k in range(5):
        ch_topo(m, "atlas", (-.042, .002), (-.0725 + k * .009, -.0705 + k * .009), y + .0003, "#A87E22")
    # encaixes da memória
    for x in (.062, .086):
        at(m, PRETO, (x - .006, x + .006), (.006, .013), (-.112, .008), ch=.001)
        ch_topo(m, "atlas", (x - .0018, x + .0018), (-.104, 0), .0132, CINZA)
        for z in (-.114, .010):
            at(m, AMARELO, (x - .006, x + .006), (.006, .016), (z - .004, z + .004), ch=.001)
    # encaixe da placa de vídeo e um menor
    at(m, PRETO, (-.080, .040), (.006, .014), (.080, .094), ch=.001)
    ch_topo(m, "atlas", (-.074, .034), (.0855, .0885), .0142, AMARELO)
    at(m, BRANCO, (-.080, -.010), (.006, .013), (.104, .113), ch=.001)
    # dissipadores, portas de trás, pilha e capacitores
    at(m, ROXO, (-.070, -.056), (.006, .024), (-.100, -.010), ch=.002)
    for k in range(6):
        ch_topo(m, "atlas", (-.069, -.057), (-.094 + k * .015, -.090 + k * .015), .0243, "#A892FF")
    at(m, PRATA, (-.110, -.078), (.006, .030), (-.112, -.060), ch=.002)
    at(m, CINZA, (-.110, -.082), (.006, .024), (-.052, -.012), ch=.002)
    at(m, ROXO, (.052, .098), (.006, .015), (.060, .106), ch=.003)
    ch_topo(m, "atlas", (.062, .088), (.070, .096), .0153, "#A892FF", r=.004)
    m.cilindro("atlas", .010, .004, (.022, .006, .055), lados=10, ch=.001, cor=PRATA)
    for x, z in ((.030, -.095), (.030, -.078), (.030, -.061), (-.050, .030), (-.036, .030), (-.022, .030), (0, .030)):
        m.cilindro("atlas", .0045, .010, (x, .006, z), lados=6, ch=.001, seg=1, cor=PRATA if z < 0 else CIANO)
    at(m, BRANCO, (.096, .108), (.006, .016), (-.040, .026), ch=.001)


@peca(500, centro=False)
def pc_processador(m):
    redonda(m, "atlas", .046, .003, .046, .002, ch=.0005, cor="#2F8F5B")
    redonda(m, "atlas", .038, .005, .038, .006, (0, .003, 0), ch=.0015, seg=1, cor=PRATA)
    ch_topo(m, "atlas", (-.012, .012), (-.012, .004), .0083, "#8E96A3", r=.003)
    ch_topo(m, "atlas", (-.010, .010), (.008, .0105), .0083, "#8E96A3")
    poli_topo(m, "atlas", [(-.022, .022), (-.014, .022), (-.022, .014)], .0033, OURO)
    for k in range(4):
        for s in (-1, 1):
            ch_topo(m, "atlas", (s * .021 - .001, s * .021 + .001), (-.014 + k * .008, -.011 + k * .008), .0033, OURO)


@peca(900, centro=False)
def pc_cooler(m):
    redonda(m, "atlas", .040, .006, .040, .004, ch=.001, cor=COBRE)
    for k in range(6):  # aletas
        redonda(m, "atlas", .084, .0045, .084, .008, (0, .009 + k * .0068, 0), ch=0, cor=PRATA if k % 2 else "#AEB6C0")
    for s in (-1, 1):
        m.cilindro("atlas", .005, .048, (s * .030, .004, -.030), lados=6, ch=.001, cor=COBRE)
    redonda(m, "atlas", .088, .020, .088, .012, (0, .050, 0), ch=.003, cor=PRETO)
    ventoinha(m, 0, .0704, 0, .039, PRETO, "#B9F4FB", CIANO, moldura=False)
    parafusos(m, (-.036, .036), (-.036, .036), .0706, .004)


@peca(500, centro=False)
def pc_memoria(m):
    for s, x in ((-1, -.012), (1, .012)):
        at(m, PLACA, (x - .0022, x + .0022), (0, .012), (-.054, .054), ch=0)
        at(m, OURO, (x - .0028, x + .0028), (0, .004), (-.050, .050), ch=0)
        cx(m, "atlas", (x - .0055, x + .0055), (.009, .034), (-.056, .056), ch=.002, cor=ROXO)
        at(m, CIANO, (x - .0050, x + .0050), (.033, .042), (-.054, .054), ch=.002)
        for k in range(3):
            ch_topo(m, "atlas", (x - .0035, x + .0035), (-.040 + k * .032, -.022 + k * .032), .0423, "#D8FBFF")


@peca(1200, centro=False)
def pc_placa_video(m):
    at(m, PLACA, (-.108, .108), (.004, .010), (-.040, .046), ch=.001)
    at(m, OURO, (-.072, .030), (0, .006), (.034, .040), ch=0)
    at(m, PRATA, (-.114, -.108), (0, .042), (-.044, .046), ch=.001)
    redonda(m, "atlas", .212, .032, .084, .010, (.002, .010, 0), ch=.005, cor=PRETO)
    m.prisma("atlas", [(-.012, -.042), (.012, -.042), (.018, .042), (-.018, .042)], .0335, (0, .010, 0), ch=.002, seg=1, cor=ROXO)
    for x in (-.054, .058):
        ventoinha(m, x, .0424, 0, .034, GRAFITE, "#C9CED8", ROXO, moldura=False)
    at(m, CIANO, (-.090, .096), (.026, .031), (.0405, .0432), ch=0)
    at(m, AMARELO, (.070, .092), (.026, .036), (-.045, -.040), ch=.001)


@peca(400, centro=False)
def pc_ssd(m):
    redonda(m, "atlas", .074, .012, .050, .005, ch=.002, cor=PRETO)
    ch_topo(m, "atlas", (-.030, .014), (-.018, .018), .0123, LARANJA, r=.003)
    poli_topo(m, "atlas", [(-.004, -.013), (-.016, .002), (-.009, .002), (-.012, .014), (.002, -.002), (-.005, -.002)], .0126, BRANCO)
    for k in range(3):
        ch_topo(m, "atlas", (.019, .031), (-.014 + k * .011, -.009 + k * .011), .0123, "#8C93A0")
    at(m, OURO, (.034, .040), (.003, .007), (-.016, .016), ch=0)


@peca(800, centro=False)
def pc_fonte(m):
    redonda(m, "atlas", .128, .074, .112, .008, ch=.004, cor=GRAFITE)
    ventoinha(m, -.004, .0744, 0, .046, PRETO, CINZA, None, moldura=False)
    for r in (.040, .026, .012):  # grade
        t = bola(r, -.004, 0, 14)
        m.tubo("atlas", [(a, .080, b) for a, b in t], .0012, 3, fechado=True, cor=PRATA)
    for a in (0, 90):
        x, z = .047 * np.cos(np.radians(a + 45)), .047 * np.sin(np.radians(a + 45))
        m.tubo("atlas", [(-.004 - x, .0795, -z), (-.004 + x, .0795, z)], .0014, 3, cor=PRATA)
    ch_topo(m, "atlas", (.049, .060), (-.040, .040), .0745, AMARELO, r=.002)
    for k, c in enumerate((AMARELO, VERMELHO, PRETO, LARANJA)):
        m.tubo("atlas", curva([(-.062, .040, -.024 + k * .016), (-.074, .040, -.024 + k * .016), (-.076, .010, -.028 + k * .016)], .010, 2), .0040, 5, cor=c)
    ch_frente(m, "atlas", (-.040, .040), (.020, .054), .0563, BRANCO, r=.004)
    poli(m, "atlas", [(.006, .051), (-.012, .036), (-.002, .036), (-.006, .023), (.012, .039), (.002, .039)], .0566, LARANJA)


@peca(700, centro=False)
def pc_tampa(m):
    m.moldura("pintura", (.45, .36), (.396, .306), .010, (0, 0, 0), ch=.003, seg=1)
    redonda(m, "vidro", .400, .004, .310, .004, (0, .003, 0), ch=0, faz_sombra=False)
    for x in (-.211, .211):  # furos: o parafuso é do minijogo
        for z in (-.166, .166):
            poli_topo(m, "atlas", bola(.007, x, z, 8), .0104, PRETO)
    ch_topo(m, "detalhe", (-.030, .030), (.158, .172), .0104, r=.006)


# --- console -----------------------------------------------------------------------------------------
@peca(1000, centro=False)
def console_base(m):
    bandeja(m, .37, .056, .29, .040, .010, .010, "pintura", GRAFITE)
    ch_topo(m, "atlas", (-.166, .010), (-.116, .116), .0105, "#565D6A", r=.006)
    ch_topo(m, "atlas", (.016, .156), (-.030, .114), .0105, "#7D8696", r=.006)
    ch_topo(m, "atlas", (.016, .156), (-.116, -.036), .0105, "#69717F", r=.006)
    for x in (-.150, -.006):
        for z in (-.102, .102):
            m.cilindro("atlas", .005, .003, (x, .0105, z), lados=6, ch=0, cor=OURO)
    # frente: boca do disco, luz e entradas dos controles
    at(m, PRETO, (.030, .142), (.034, .040), (.1445, .1462), ch=0)
    at(m, CIANO, (-.150, -.020), (.044, .048), (.1445, .1465), ch=0)
    for x in (-.110, -.066):
        at(m, PRETO, (x - .014, x + .014), (.016, .032), (.1445, .1465), ch=.0005)
        at(m, CIANO, (x - .008, x + .008), (.021, .025), (.146, .1472), ch=0)


@peca(900, centro=False)
def console_placa(m):
    redonda(m, "atlas", .164, .005, .216, .006, ch=.001, cor="#2B4E9B")
    y = .0053
    for z in (.040, .052, .064, .076):
        ch_topo(m, "atlas", (-.070, .010), (z, z + .003), y, "#5E86DD")
    for x in (.020, .032):
        ch_topo(m, "atlas", (x, x + .003), (-.010, .080), y, "#5E86DD")
    ch_topo(m, "atlas", (-.052, .032), (-.092, -.008), y, "#24407E", r=.004)
    at(m, PRATA, (-.028, .008), (.005, .011), (-.068, -.032), ch=.002)  # o processador, embaixo da ventoinha
    for x, z, w, d in ((.040, -.080, .024, .020), (.040, -.050, .024, .020), (-.050, .020, .030, .024), (.044, .092, .026, .016), (-.004, .020, .020, .020)):
        at(m, PRETO, (x - w / 2, x + w / 2), (.005, .010), (z - d / 2, z + d / 2), ch=.001)
        ch_topo(m, "atlas", (x - w * .3, x + w * .3), (z - .0015, z + .0015), .0102, CINZA)
    for k in range(5):
        m.cilindro("atlas", .005, .012, (.066, .005, -.020 + k * .015), lados=6, ch=.001, seg=1, cor=VERDE if k % 2 else LARANJA)
    at(m, BRANCO, (-.074, -.060), (.005, .013), (-.030, .010), ch=.001)
    at(m, OURO, (-.060, .0), (.005, .008), (.098, .106), ch=0)
    parafusos(m, (-.074, .074), (-.100, .100), .0056, .005)


@peca(700, centro=False)
def console_leitor(m):
    redonda(m, "atlas", .136, .030, .140, .008, ch=.003, cor=PRATA)
    ch_topo(m, "atlas", (-.060, .060), (-.062, .062), .0303, "#A9B1BC", r=.006)
    poli_topo(m, "atlas", bola(.052, 0, -.004, 18), .0306, "#DDE3EA")
    poli_topo(m, "atlas", bola(.034, 0, -.004, 14), .0309, "#B8F0F7")
    poli_topo(m, "atlas", bola(.014, 0, -.004, 10), .0312, GRAFITE)
    poli_topo(m, "atlas", bola(.006, 0, -.004, 8), .0315, PRATA)
    at(m, PRETO, (-.056, .056), (.012, .020), (.0695, .0712), ch=0)
    at(m, "#8C93A0", (.030, .062), (.030, .034), (-.066, -.040), ch=.001)
    parafusos(m, (-.060, .060), (.058,), .0308, .005)


@peca(500, centro=False)
def console_ventoinha(m):
    redonda(m, "atlas", .092, .026, .092, .020, ch=.004, cor=PRETO)
    ventoinha(m, 0, .0263, 0, .038, PRETO, "#D7DCE4", ROXO, n=9, moldura=False)
    at(m, GRAFITE, (.036, .056), (.004, .018), (-.030, .006), ch=.002)
    parafusos(m, (-.036, .036), (-.036, .036), .0264, .004)


@peca(500, centro=False)
def console_fonte(m):
    redonda(m, "atlas", .136, .032, .076, .006, ch=.003, cor=GRAFITE)
    ch_topo(m, "atlas", (-.056, .014), (-.026, .026), .0323, AMARELO, r=.004)
    poli_topo(m, "atlas", [(-.014, -.022), (-.034, .003), (-.023, .003), (-.028, .022), (-.006, -.004), (-.017, -.004)], .0326, PRETO)
    for k in range(4):
        ch_topo(m, "atlas", (.028, .058), (-.022 + k * .012, -.016 + k * .012), .0323, PRETO)
    for k, c in enumerate((VERMELHO, PRETO, BRANCO)):
        m.tubo("atlas", curva([(-.066, .016, -.010 + k * .010), (-.076, .016, -.010 + k * .010), (-.078, .004, -.010 + k * .010)], .008, 2), .0032, 5, cor=c)


@peca(800, centro=False)
def console_tampa(m):
    redonda(m, "pintura", .370, .022, .290, .040, ch=.010, seg=3, cs=4)
    # a órbita: anel torto com o planeta
    e = [(np.cos(t), np.sin(t)) for t in np.arange(22) * 2 * np.pi / 22]
    R = lambda a, b: [(x * a * .94 - z * b * .34, x * a * .34 + z * b * .94) for x, z in e]
    fora, den = R(.092, .048), R(.080, .037)
    m.malha("detalhe", [(x, .0225, z) for x, z in fora + den], [(i, 22 + i, 22 + (i + 1) % 22, (i + 1) % 22) for i in range(22)], faz_sombra=False)
    m.torno("detalhe", [(.028, 0), (.024, .006), (.012, .010), (0, .0112)], (0, .0215, 0), 14)
    for x in (-.155, .155):
        for z in (-.112, .112):
            poli_topo(m, "atlas", bola(.007, x, z, 8), .0224, PRETO)
    ch_topo(m, "atlas", (.084, .122), (.112, .118), .0224, CIANO, r=.002)
    for k in range(5):
        ch_topo(m, "atlas", (-.126, -.088), (-.118 + k * .009, -.114 + k * .009), .0224, GRAFITE)


# --- celular ------------------------------------------------------------------------------------------
@peca(700, centro=False)
def celular_base(m):
    bandeja(m, .160, .022, .300, .026, .005, .007, "pintura", GRAFITE)
    ch_topo(m, "atlas", (-.056, .056), (-.036, .118), .0074, "#6A7280", r=.006)
    ch_topo(m, "atlas", (-.070, -.018), (-.134, -.076), .0074, "#7D8696", r=.008)
    ch_topo(m, "atlas", (-.012, .070), (-.134, -.046), .0074, "#565D6A", r=.006)
    ch_topo(m, "atlas", (-.034, .034), (.126, .138), .0074, PRETO, r=.004)
    poli_topo(m, "atlas", bola(.007, -.050, .131, 8), .0076, OURO)
    for z in (-.060, -.030):
        at(m, CINZA, (.0795, .0818), (.007, .015), (z - .012, z + .012), ch=.0005)
    at(m, PRETO, (-.014, .014), (.006, .014), (.1495, .1508), ch=0)


@peca(700, centro=False)
def celular_tela(m):
    redonda(m, "atlas", .158, .006, .298, .025, ch=.002, cs=3, cor=PRETO)
    ch_topo(m, "atlas", (-.072, .072), (-.142, .142), .0062, "#3D6FE0", r=.019)
    poli_topo(m, "atlas", [(-.072, .070), (-.020, .010), (.020, .050), (.072, -.020), (.072, .118), (.050, .1415), (-.050, .1415), (-.072, .118)], .0064, "#6A4BD8")
    poli_topo(m, "atlas", bola(.024, .030, -.070, 14), .0064, AMARELO)
    ch_topo(m, "atlas", (-.018, .018), (-.136, -.128), .0066, PRETO, r=.004)
    cores = (VERDE, LARANJA, ROSA, CIANO, AMARELO, VERMELHO, BRANCO, "#8FD14F")
    for k, c in enumerate(cores):
        x, z = -.048 + (k % 4) * .032, .052 + (k // 4) * .056
        ch_topo(m, "atlas", (x - .011, x + .011), (z - .011, z + .011), .0067, c, r=.005)
    ch_topo(m, "atlas", (-.050, .000), (-.104, -.088), .0066, BRANCO, r=.003)


@peca(400, centro=False)
def celular_bateria(m):
    redonda(m, "atlas", .108, .009, .148, .008, ch=.003, cor=PRETO)
    ch_topo(m, "atlas", (-.044, .044), (-.030, .062), .0092, "#4C525E", r=.006)
    ch_topo(m, "atlas", (-.022, .022), (-.012, .044), .0095, VERDE, r=.005)
    ch_topo(m, "atlas", (-.009, .009), (-.020, -.011), .0095, VERDE)
    poli_topo(m, "atlas", [(.005, -.006), (-.013, .018), (-.003, .018), (-.006, .038), (.013, .012), (.002, .012)], .0098, BRANCO)
    at(m, LARANJA, (-.014, .014), (.002, .006), (-.084, -.072), ch=.001)
    at(m, OURO, (-.009, .009), (.006, .0075), (-.083, -.077), ch=0)


@peca(500, centro=False)
def celular_placa(m):
    m.prisma("atlas", [(-.034, -.040), (.040, -.040), (.040, .044), (.008, .044), (.008, .010), (-.034, .010)], .004, ch=.001, seg=1, cor=PLACA)
    for x, z, w, d, c in ((.022, -.020, .026, .026, PRETO), (-.014, -.018, .024, .022, PRATA), (.024, .012, .018, .016, PRETO), (.024, .033, .018, .010, OURO)):
        at(m, c, (x - w / 2, x + w / 2), (.004, .0085), (z - d / 2, z + d / 2), ch=.001)
    ch_topo(m, "atlas", (.014, .030), (-.024, -.021), .0088, CINZA)
    ch_topo(m, "atlas", (.014, .030), (-.018, -.015), .0088, CINZA)
    for k in range(4):
        ch_topo(m, "atlas", (-.030 + k * .009, -.025 + k * .009), (.0, .005), .0043, "#3FA38D")


@peca(500, centro=False)
def celular_camera(m):
    redonda(m, "atlas", .048, .008, .054, .010, ch=.002, cor=GRAFITE)
    for x, z, r in ((-.010, -.012, .0115), (-.010, .014, .0115), (.013, .001, .008)):
        m.cilindro("atlas", r, .003, (x, .008, z), lados=10, ch=.001, seg=1, cor=PRATA)
        poli_topo(m, "atlas", bola(r * .72, x, z, 10), .0113, "#1B2350")
        poli_topo(m, "atlas", bola(r * .24, x - r * .25, z - r * .25, 6), .0116, "#BFE3FF")
    poli_topo(m, "atlas", bola(.004, .014, -.017, 8), .0084, AMARELO)


# --- notebook -----------------------------------------------------------------------------------------
@peca(1100, centro=False)
def notebook_base(m):
    bandeja(m, .380, .028, .270, .018, .008, .009, "pintura", GRAFITE)
    # placa-mãe embutida, tubo de cobre até a ventoinha e o lugar de cada peça
    ch_topo(m, "atlas", (-.066, .166), (-.112, .020), .0094, PLACA, r=.006)
    ch_topo(m, "atlas", (-.166, -.074), (-.100, -.004), .0094, "#565D6A", r=.010)
    ch_topo(m, "atlas", (-.156, .156), (.030, .110), .0094, "#6A7280", r=.006)
    m.tubo("atlas", curva([(-.080, .014, -.084), (-.020, .014, -.088), (.010, .014, -.060)], .02, 3), .0045, 5, achata=.6, cor=COBRE)
    at(m, PRATA, (-.010, .032), (.0094, .015), (-.078, -.038), ch=.002)
    at(m, PRETO, (.046, .138), (.0094, .0125), (-.080, -.068), ch=.0008)
    ch_topo(m, "atlas", (.048, .136), (-.066, -.022), .0097, "#2F8F7A", r=.003)
    for x, z, w in ((.020, .000, .030), (-.040, -.010, .024), (.110, .004, .040)):
        at(m, PRETO, (x - w / 2, x + w / 2), (.0094, .013), (z - .007, z + .007), ch=.001)
    parafusos(m, (-.172, .172), (-.118, .118), .0098, .005)
    for s in (-1, 1):  # dobradiças
        m.cilindro("detalhe", .009, .070, (s * .110 - .035, .024, -.137), "x", lados=8, ch=.002)
    for z in (-.060, -.030, .0):
        at(m, PRETO, (.1890, .1908), (.010, .018), (z - .009, z + .009), ch=0)


@peca(1300, centro=False)
def notebook_teclado(m):
    redonda(m, "pintura", .380, .008, .270, .018, ch=.002, cs=3)
    ch_topo(m, "atlas", (-.166, .166), (-.112, .022), .0082, PRETO, r=.006)
    for j, (n, d) in enumerate(((12, 0), (12, .004), (12, .008), (11, .012), (0, 0))):
        z = -.098 + j * .0262
        if n:
            w = (.320 - d * 2) / n
            for i in range(n):
                x = -.160 + d + w * (i + .5)
                c = ROXO if (j, i) == (0, 0) else (CIANO if (j, i) in ((2, 1), (2, 2), (2, 3), (1, 2)) else "#E9EBF0")
                p = m.malha("atlas", [(x - w * .42, .0085, z - .010), (x + w * .42, .0085, z - .010), (x + w * .42, .0085, z + .010), (x - w * .42, .0085, z + .010)],
                            [(3, 2, 1, 0)], cor=c, faz_sombra=False)
        else:
            for a, b in ((-.160, -.128), (-.122, -.090), (-.084, .066), (.072, .104), (.110, .160)):
                ch_topo(m, "atlas", (a, b), (z - .010, z + .010), .0085, "#E9EBF0")
    ch_topo(m, "detalhe", (-.052, .052), (.044, .116), .0084, r=.007)
    ch_topo(m, "atlas", (-.046, .046), (.050, .110), .0087, "#C9CED6", r=.005)
    for s in (-1, 1):
        for k in range(3):
            ch_topo(m, "atlas", (s * .178 - .003, s * .178 + .003), (-.090 + k * .034, -.066 + k * .034), .0083, GRAFITE)
    poli_topo(m, "atlas", bola(.006, .160, .118, 8), .0084, VERDE)


@peca(400, centro=False)
def notebook_bateria(m):
    redonda(m, "atlas", .300, .012, .074, .008, ch=.003, cor=PRETO)
    for k in range(3):
        ch_topo(m, "atlas", (-.142 + k * .096, -.054 + k * .096), (-.030, .030), .0123, "#4C525E", r=.005)
    ch_topo(m, "atlas", (-.030, .026), (-.013, .013), .0127, VERDE, r=.004)
    ch_topo(m, "atlas", (.027, .032), (-.006, .006), .0127, VERDE)
    for k in range(3):
        ch_topo(m, "atlas", (-.024 + k * .017, -.012 + k * .017), (-.008, .008), .0130, BRANCO)
    at(m, LARANJA, (-.018, .018), (.002, .008), (-.044, -.034), ch=.001)


@peca(300, centro=False)
def notebook_memoria(m):
    redonda(m, "atlas", .088, .005, .042, .003, ch=.001, cor="#2F8F5B")
    ch_topo(m, "atlas", (-.040, .004), (-.021, -.015), .0053, OURO)
    ch_topo(m, "atlas", (.010, .040), (-.021, -.015), .0053, OURO)
    for k in range(4):
        at(m, PRETO, (-.040 + k * .021, -.024 + k * .021), (.005, .009), (-.009, .015), ch=.001)
    ch_topo(m, "atlas", (-.036, .012), (-.004, .010), .0093, BRANCO, r=.002)
    ch_topo(m, "atlas", (-.032, -.008), (.0, .003), .0096, ROXO)


@peca(500, centro=False)
def notebook_ventoinha(m):
    m.prisma("atlas", [(x, z) for x, z in contorno(.090, .088, [.004, .034, .034, .004], 4)], .014, ch=.002, seg=1, cor=PRETO)
    ventoinha(m, 0, .0143, .002, .032, PRETO, "#D7DCE4", None, n=11, moldura=False, fundo="#4C525E")
    for k in range(7):
        at(m, PRATA, (-.040 + k * .0125, -.036 + k * .0125), (.002, .013), (-.048, -.040), ch=0)
    parafusos(m, (-.036, .036), (.036,), .0146, .004)


# --- jogo, TV e console das antigas --------------------------------------------------------------------
@peca(700, centro=False)
def disco_jogo(m):
    m.torno("atlas", [(.016, 0), (.119, 0), (.120, .0015), (.119, .003), (.112, .003)], lados=36, cor="#C9D6E6")
    m.torno("pintura", [(.112, .003), (.044, .003)], lados=36)
    m.torno("atlas", [(.044, .003), (.030, .003)], lados=24, cor=BRANCO)
    m.torno("atlas", [(.030, .003), (.016, .003), (.016, 0)], lados=24, cor="#DDE8F2")
    e = [(np.cos(t), np.sin(t)) for t in np.radians(np.linspace(200, 340, 12))]  # faixa de baixo e a estrela
    m.malha("detalhe", [(x * .108, .0033, -z * .108) for x, z in e] + [(x * .080, .0033, -z * .080) for x, z in e], [(i, i + 1, 13 + i, 12 + i) for i in range(11)], faz_sombra=False)
    P = [(r * np.sin(a), -.078 - r * np.cos(a)) for k in range(5) for r, a in ((.022, k * 2 * np.pi / 5), (.0095, (k + .5) * 2 * np.pi / 5))]
    m.malha("detalhe", [(x, .0034, z) for x, z in P] + [(0, .0034, -.078)], [(10, (i + 1) % 10, i) for i in range(10)], faz_sombra=False)


@peca(900, centro=False)
def caixa_jogo_aberta(m):
    for s in (-1, 1):
        i = len(m.pecas)
        bandeja(m, .252, .020, .290, .010, .007, .009, "pintura", "#4C525E")
        move(m, i, (s * .133, 0, 0))
    cx(m, "pintura", (-.012, .012), (0, .014), (-.140, .140), ch=.003)
    m.torno("atlas", [(.121, .0093), (.121, .0098), (.034, .0098)], (.133, 0, 0), 28, cor="#5E6572")
    m.cilindro("atlas", .013, .010, (.133, .009, 0), lados=12, ch=.003, cor=PRATA)
    for z in (-.090, .090):
        at(m, CINZA, (-.022, -.010), (.009, .018), (z - .014, z + .014), ch=.002)
        at(m, CINZA, (-.256, -.244), (.009, .018), (z - .014, z + .014), ch=.002)


@peca(500, centro=False)
def manual_jogo(m):
    at(m, BRANCO, (-.092, .092), (0, .0055), (-.126, .126), ch=.001)
    cx(m, "pintura", (-.094, .094), (.0045, .0075), (-.128, .128), ch=.001)
    ch_topo(m, "detalhe", (-.080, .080), (-.112, -.066), .0078, r=.006)
    ch_topo(m, "atlas", (-.064, .064), (-.098, -.090), .0081, BRANCO)
    ch_topo(m, "atlas", (-.064, .030), (-.084, -.077), .0081, BRANCO)
    poli_topo(m, "atlas", bola(.044, 0, .010, 16), .0078, CREME)  # a carinha do herói
    for x in (-.016, .016):
        poli_topo(m, "atlas", bola(.0065, x, .002, 8), .0081, PRETO)
    poli_topo(m, "atlas", [(-.018, .018), (.018, .018), (.010, .030), (-.010, .030)], .0081, VERMELHO)
    for k in range(3):
        ch_topo(m, "atlas", (-.060, .060 - k * .022), (.074 + k * .014, .080 + k * .014), .0078, CREME)
    for z in (-.05, .05):
        at(m, PRATA, (-.0945, -.090), (.003, .0082), (z - .010, z + .010), ch=0)


@peca(1500, alcance=.10, centro=False)
def tv_teste(m):
    MAD = "#8A5230"
    m.pivo("tela", (-.035, .190, .050))
    at(m, MAD, (-.230, .230), (.014, .360), (-.110, .034), ch=.010, seg=2)
    m.caixa("atlas", (.36, .24, .06), (0, .190, -.135), ch=.02, seg=1, topo=(1, 1), cor="#5E3820")
    m.moldura("atlas", (.460, .346), (.326, .246), .016, (0, .187, .030), ch=.004, seg=1, desloca=(-.035, -.003), eixo="z", cor="#3A2A22")
    at(m, MAD, (-.230, .230), (.352, .366), (-.110, .050), ch=.005)
    # tubo: a tela é um nó à parte (`tela`), com UV de 0 a 1, um pouco barriguda
    f = lambda u, v: (-.035 + (u - .5) * .330, .190 + (v - .5) * .250, .036 + .014 * (1 - (2 * u - 1) ** 2) * (1 - (2 * v - 1) ** 2) ** .5 if abs(2 * v - 1) < 1 else .036)
    m.grade("tela", f, 8, 6, no="tela", uv="tela", faz_sombra=False)
    # painel dos botões
    ch_frente(m, "atlas", (.148, .222), (.030, .344), .0465, "#C9A57A", r=.008)
    for y in (.300, .246):
        m.cilindro("atlas", .019, .014, (.185, y, .0465), "z", lados=12, ch=.003, seg=1, cor=PRETO)
        at(m, CREME, (.183, .187), (y, y + .017), (.0600, .0615), ch=0)
    for k in range(6):
        ch_frente(m, "atlas", (.160, .210), (.080 + k * .018, .088 + k * .018), .0468, "#4A2E1C")
    m.cilindro("atlas", .006, .004, (.185, .052, .0465), "z", lados=8, ch=.001, cor=VERMELHO)
    for s in (-1, 1):  # antena e pés
        m.tubo("atlas", [(s * .012, .366, -.050), (s * .105, .470, -.055)], .0028, 5, cor=PRATA)
        m.torno("atlas", [(0, -.006), (.006, 0), (0, .006)], (s * .105, .470, -.055), 6, cor=VERMELHO)
        for z in (-.085, .020):
            m.cilindro("atlas", .012, .016, (s * .180, 0, z), lados=8, ch=.002, seg=1, cor=PRETO)
    m.torno("atlas", [(.034, 0), (.030, .012), (.012, .018), (0, .018)], (0, .364, -.050), 12, cor=PRETO)


@peca(1300, centro=False)
def console_retro(m):
    """Fliper 64K: disco no poço redondo (-0,045; 0,050; 0) e cartucho na fenda de trás (0,090; 0,050; -0,045)."""
    redonda(m, "detalhe", .300, .018, .190, .016, ch=.003)
    m.caixa("pintura", (.296, .032, .186), base=(0, .018, 0), ch=.008, seg=2, topo=(.97, .96))
    m.torno("atlas", [(.082, .0500), (.080, .0535), (.076, .0535), (.074, .0505)], (-.045, 0, 0), 26, cor=PRETO)
    poli_topo(m, "atlas", bola(.075, -.045, 0, 26), .0506, "#3A3550")
    m.torno("atlas", [(.030, .0508), (.028, .0520), (.012, .0520), (.011, .0580), (0, .0590)], (-.045, 0, 0), 14, cor=PRATA)
    # fenda do cartucho, com a tampinha dourada
    m.moldura("atlas", (.104, .036), (.088, .016), .006, (.090, .0495, -.050), ch=.002, seg=1, cor=PRETO)
    ch_topo(m, "atlas", (.046, .134), (-.058, -.042), .0503, "#15161C")
    # botão de ligar, reinício e a faixa de cores
    m.cilindro("atlas", .015, .009, (.112, .0495, .050), lados=14, ch=.003, cor=VERMELHO)
    m.cilindro("atlas", .010, .006, (.074, .0495, .050), lados=12, ch=.002, cor=CREME)
    for k, c in enumerate((VERMELHO, LARANJA, AMARELO, VERDE, CIANO)):
        ch_topo(m, "atlas", (.050 + k * .016, .062 + k * .016), (-.012, .024), .0502, c)
    poli_topo(m, "atlas", bola(.004, .134, .072, 8), .0502, VERDE)
    for x in (-.060, .030):  # entradas dos controles
        at(m, PRETO, (x - .022, x + .022), (.004, .015), (.0945, .0965), ch=.001)
        for k in range(4):
            ch_frente(m, "atlas", (x - .0145 + k * .008, x - .0095 + k * .008), (.0075, .0115), .0968, OURO)


@peca(900, centro=False)
def controle_retro(m):
    redonda(m, "pintura", .190, .024, .086, .026, ch=.006, seg=2, cs=3)
    redonda(m, "detalhe", .166, .002, .064, .016, (0, .0235, 0), ch=.0008)
    for a, b in (((-.074, -.036), (-.007, .007)), ((-.062, -.048), (-.019, .019))):
        at(m, PRETO, a, (.0250, .0310), b, ch=.0015)
    for x, z, c in ((.040, .010, VERMELHO), (.066, -.008, AMARELO)):
        m.cilindro("atlas", .0115, .008, (x, .0250, z), lados=12, ch=.002, seg=1, cor=c)
    for x in (-.018, .004):
        redonda(m, "atlas", .016, .004, .006, .003, (x, .0250, .010), ch=.001, cor=GRAFITE)
    ch_topo(m, "atlas", (-.020, .012), (-.016, -.008), .0258, VERMELHO, r=.002)
    m.tubo("atlas", curva([(0, .012, -.040), (0, .012, -.062), (.030, .004, -.076), (.070, .004, -.068)], .02, 3), .0032, 5, cor=PRETO)


@peca(700, centro=False)
def multimetro(m):
    redonda(m, "atlas", .110, .030, .200, .014, ch=.005, seg=2, cs=3, cor=AMARELO)
    redonda(m, "atlas", .094, .003, .182, .010, (0, .029, 0), ch=.001, cor=GRAFITE)
    ch_topo(m, "atlas", (-.040, .040), (-.082, -.034), .0323, "#CFE8B8", r=.004)
    for k, x in enumerate((-.026, -.008, .010, .028)):  # 8.8.8.8
        for z in (-.072, -.059, -.046):
            ch_topo(m, "atlas", (x - .0055, x + .0055), (z - .0012, z + .0012), .0326, PRETO)
        for s in (-1, 1):
            ch_topo(m, "atlas", (x + s * .0060 - .0012, x + s * .0060 + .0012), (-.071, -.047), .0326, PRETO)
    m.cilindro("atlas", .028, .007, (0, .031, .014), lados=16, ch=.002, cor=PRETO)
    at(m, BRANCO, (-.0025, .0025), (.0375, .0395), (-.012, .014), ch=0)
    for k in range(8):
        a = np.radians(k * 45 + 22)
        poli_topo(m, "atlas", bola(.0028, .037 * np.cos(a), .014 + .037 * np.sin(a), 6), .0325, (CIANO, AMARELO, VERMELHO, BRANCO)[k % 4])
    for x, c in ((-.028, PRETO), (0, AMARELO), (.028, VERMELHO)):
        m.cilindro("atlas", .009, .004, (x, .031, .074), lados=10, ch=.001, seg=1, cor=c)
        poli_topo(m, "atlas", bola(.004, x, .074, 6), .0353, "#101116")


@peca(400, centro=False)
def chave_fenda(m):
    m.torno("atlas", [(0, 0), (.010, .001), (.0135, .008), (.0135, .060), (.0100, .072), (.0115, .082), (.007, .088), (0, .088)], (0, .0135, .106), 8, rot=(-90, 0, 0), cor=LARANJA)
    for k in range(4):
        a = np.radians(90 * k + 45)
        m.caixa("atlas", (.005, .005, .048), (.0118 * np.cos(a), .0135 + .0118 * np.sin(a), .074), ch=.001, seg=1, cor=PRETO)
    m.cilindro("atlas", .0040, .110, (0, .0135, -.086), "z", lados=8, ch=0, cor=PRATA)
    m.caixa("atlas", (.009, .0025, .020), (0, .0135, -.092), ch=.0008, seg=1, topo=None, cor=PRATA)


if __name__ == "__main__":
    for i in sys.argv[1:] or PECAS:
        PECAS[i]()
    arq = RAIZ / "data/servicos/pecas_tecnologia.json"
    arq.parent.mkdir(exist_ok=True)
    linhas = []
    for k, c in CONJUNTOS.items():
        linhas.append('  "%s": {"base": "%s", "pecas": [\n%s]%s}' % (k, c["base"], ",\n".join("    " + json.dumps({**p, "pos": [round(x, 4) for x in p["pos"]]}) for p in c["pecas"]), ', "parafusos": ' + json.dumps(c["parafusos"]) if "parafusos" in c else ""))
    arq.write_text('{\n  "_doc": "Gerado por fontes_blender/tecnologia/oficina.py. Peças de cada conjunto na ordem de montar; pos = centro da base da peça, com a base do conjunto no zero; parafusos = em cima da tampa.",\n' + ",\n".join(linhas) + "\n}\n")
