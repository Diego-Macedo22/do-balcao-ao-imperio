"""Peças da bancada de serviço (assets/modelos/oficina/): figura em partes, cartas, mangá, jogo de tabuleiro e o embrulho
de presente da loja premium. Pivô no centro da base. As posições de montagem das figuras saem daqui pra data/servicos/pecas_geek.json.
Uso: python fontes_blender/geek/pecas_oficina.py [ids...]"""
import json
from figuras import *  # noqa: F401,F403
from figuras import RAIZ as FONTES, PERSONAGENS, Pinta, OURO

PASTA = "assets/modelos/oficina/"
BRANCO = ("#FFFFFF", 0, .6, None)
PECAS = {}


def peca(f):
    def faz():
        m = Modelo(f.__name__, PASTA + f.__name__ + ".glb", {"pintura": BRANCO, "detalhe": BRANCO}, sombra=.5, alcance=.06)
        f(m)
        assenta(m)
        m.exportar()
    PECAS[f.__name__] = faz
    return f


def assenta(m):
    """Pivô no centro da base; devolve de onde a peça saiu."""
    T = np.concatenate([p["P"] for p in m.pecas])
    a, b = T.min(0), T.max(0)
    o = np.array([(a[0] + b[0]) / 2, a[1], (a[2] + b[2]) / 2])
    for p in m.pecas:
        p["P"] = p["P"] - o
    return o


def figuras():
    d = {}
    for conj, (partes, cores) in PERSONAGENS.items():
        d[conj] = {"base": conj + "_base", "pecas": []}
        c = Pinta(*cores, n=12)
        for nome in ("base", "pernas", "tronco", "braco_e", "braco_d", "cabeca", "capa", "espada"):
            m = Modelo(f"{conj}_{nome}", f"{PASTA}{conj}_{nome}.glb", sombra=.45, alcance=.03, chao=nome == "base")
            partes[nome](m, c)
            o = assenta(m)
            m.exportar()
            if nome != "base":
                d[conj]["pecas"].append({"id": m.id, "pos": [round(float(v), 4) for v in o], "giro": 0})
    arq = FONTES.parent / "data/servicos/pecas_geek.json"
    arq.parent.mkdir(exist_ok=True)
    arq.write_text("{\n" + ",\n".join('  "%s": {"base": "%s", "pecas": [\n%s\n  ]}' % (k, v["base"], ",\n".join("    " + json.dumps(p) for p in v["pecas"])) for k, v in d.items()) + "\n}\n")


# --- caixa e papelaria ---------------------------------------------------------------------------
def placa(m, comp, pts, z0, z1, ch=.003, **kw):
    return recorte(m, comp, pts, z1 - z0, z0, ch, **kw)


def chapa(m, comp, pts, z, l=1, **kw):
    """Figura chapada virada pra +Z (ou -Z)."""
    if (sum(pts[i - 1][0] * pts[i][1] - pts[i][0] * pts[i - 1][1] for i in range(len(pts))) < 0) == (l > 0):
        pts = pts[::-1]
    return m.malha(comp, [(x, y, z) for x, y in pts], [tuple(range(len(pts)))], faz_sombra=False, **kw)


def deitada(m, comp, pts, y, **kw):
    """Figura chapada virada pra cima: pts em (x, z)."""
    if sum(pts[i - 1][0] * pts[i][1] - pts[i][0] * pts[i - 1][1] for i in range(len(pts))) > 0:
        pts = pts[::-1]
    return m.malha(comp, [(x, y, z) for x, z in pts], [tuple(range(len(pts)))], faz_sombra=False, **kw)


def estrela(r, k=.45, n=5, cx=0.0, cy=0.0):
    return [(cx + (r if i % 2 == 0 else r * k) * np.sin(i * np.pi / n), cy + (r if i % 2 == 0 else r * k) * np.cos(i * np.pi / n)) for i in range(2 * n)]


def onda(w, y0, y1, amp, n=8):
    """Faixa com a borda de cima em onda."""
    x = np.linspace(-w / 2, w / 2, n + 1)
    return [(-w / 2, y0), (w / 2, y0)] + [(a, y1 + amp * np.sin(a / w * 4 * np.pi)) for a in x[::-1]]


@peca
def caixa_figura(m):
    """Caixa de colecionável com janela; a figura entra pela frente aberta do plástico."""
    w, h, d, e = .30, .40, .16, .006
    m.caixa("pintura", (w, h, e), (0, h / 2, -d / 2 + e / 2), ch=.002, seg=1)
    for s in (-1, 1):
        m.caixa("pintura", (e, h, d), (s * (w / 2 - e / 2), h / 2, 0), ch=.002, seg=1)
        for y in (.13, .27):  # faixa na lateral
            m.malha("detalhe", [(s * (w / 2 + .0006), y - .012, .07 * s), (s * (w / 2 + .0006), y - .012, -.07 * s), (s * (w / 2 + .0006), y + .012, -.07 * s), (s * (w / 2 + .0006), y + .012, .07 * s)], [(0, 1, 2, 3)], faz_sombra=False)
    m.caixa("pintura", (w, e, d), (0, e / 2, 0), ch=.002, seg=1)
    m.caixa("pintura", (w, e, d), (0, h - e / 2, 0), ch=.002, seg=1)
    # frente: moldura com a testeira do nome
    m.moldura("pintura", (w, h), (.244, .270), e, (0, h / 2, d / 2 - e), ch=.0015, seg=1, eixo="z", desloca=(0, .012))
    z = d / 2 + .0006
    chapa(m, "detalhe", ret(.244, .044, .006, 0, .364), z)
    for x, t in ((-.080, .030), (-.040, .022), (0, .030), (.040, .022), (.080, .030)):
        chapa(m, "atlas", ret(.026, t * .8, .004, x, .364), z + .0005, cor="#FFFFFF")
    chapa(m, "atlas", ret(.244, .026, .005, 0, .022), z, cor="#26252E")
    chapa(m, "atlas", estrela(.030, .55, 8, .104, .070), z + .0005, cor="#FFD23F")
    # fundo com o cenário
    zf = -d / 2 + e + .0006
    chapa(m, "atlas", ret(.285, .385, .004, 0, .2), zf, cor="#F4EBDD")
    chapa(m, "detalhe", oval(.20, .20, 16, 0, .235), zf + .0005)
    chapa(m, "pintura", [(x, y + .010) for x, y in onda(.285, 0, .085, .016, 12)], zf + .001)


@peca
def carta_frente(m):
    """Em pé, arte pra +Z: `pintura` é a moldura e `detalhe` o fundo do desenho."""
    w, h = .09, .125
    placa(m, "pintura", ret(w, h, .007, 0, h / 2, 3), 0, .0022, ch=.0006)
    z = .0024
    chapa(m, "atlas", ret(.078, .113, .004, 0, h / 2, 2), z, cor="#FFF8E7")
    chapa(m, "detalhe", ret(.070, .056, .003, 0, .079), z + .0002)
    chapa(m, "atlas", oval(.040, .040, 14, 0, .080), z + .0004, cor="#FFFFFF")
    chapa(m, "pintura", estrela(.018, .5, 5, 0, .080), z + .0006)
    chapa(m, "pintura", ret(.054, .008, .002, -.008, .1125), z + .0002)
    chapa(m, "atlas", oval(.011, .011, 10, .030, .1125), z + .0002, cor="#EDB73A")
    for y, t in ((.040, .066), (.031, .066), (.022, .044)):
        chapa(m, "atlas", ret(t, .0042, .001, (t - .066) / 2, y), z + .0002, cor="#B9AE9C")
    for k in range(3):
        chapa(m, "atlas", estrela(.0055, .5, 5, .016 + k * .0085, .0125), z + .0002, cor="#EDB73A")
    chapa(m, "atlas", ret(w - .002, h - .002, .006, 0, h / 2, 3), -.0002, -1, cor="#26252E")
    chapa(m, "pintura", oval(.05, .07, 14, 0, h / 2), -.0004, -1)


def pacote(m, w=.088, h=.135, f=.020, y=0.0):
    """Pacotinho estufado com solda em cima e embaixo (também é o produto da loja)."""
    ini = len(m.pecas)
    S = [(0.0, w, .0016, 6), (.010, w, .0022, 6), (.024, w * .97, f * .72, 3.2), (h * .5, w * .955, f, 3.0), (h - .024, w * .97, f * .72, 3.2), (h - .010, w, .0022, 6), (h, w, .0016, 6)]
    saco(m, "pintura", S, 10, lim=45)
    for yy in (.0055, h - .0055):
        for k in (-1, 1):
            chapa(m, "detalhe", ret(w * .97, .0055, .0005, 0, yy), k * .0016, k)
    # brasão: raio dentro da estrela
    zf = f / 2 + .0006
    chapa(m, "detalhe", estrela(.031, .62, 8, 0, h * .55), zf)
    chapa(m, "pintura", [(.006, h * .55 + .020), (-.013, h * .55 - .003), (-.002, h * .55 - .003), (-.007, h * .55 - .021), (.013, h * .55 + .003), (.002, h * .55 + .003)], zf + .0008)
    chapa(m, "atlas", ret(.056, .012, .003, 0, h * .24), zf - .0005, cor="#FFFFFF")
    move(m, ini, (0, y, 0))


@peca
def pacote_cartas(m):
    pacote(m)


@peca
def manga_volume(m):
    volume(m)


def volume(m, w=.046, h=.18, d=.13, seg=1):
    """Um volume de mangá em pé, lombada pra +Z: capa em `pintura`, faixa em `detalhe`, miolo de papel."""
    m.caixa("atlas", (w - .006, h - .006, d - .006), (0, h / 2, -.002), ch=0, cor="#F3EBDA", fora=("z+",))
    for s in (-1, 1):
        m.caixa("pintura", (.0024, h, d), (s * (w / 2 - .0012), h / 2, 0), ch=0)
        X = s * (w / 2 + .0003)
        P = [(X, .020, .050), (X, .020, -.050), (X, h - .034, -.050), (X, h - .034, .050)]
        m.malha("detalhe", P if s > 0 else P[::-1], [(0, 1, 2, 3)], faz_sombra=False)
        g = np.arange(10) * 2 * np.pi / 10
        P = [(X + s * .0003, h * .5 + .030 * np.sin(t), -s * .030 * np.cos(t)) for t in g]
        m.malha("pintura", P, [tuple(range(10))], faz_sombra=False)
    p = saco(m, "pintura", [(0, w, .012, 3), (h, w, .012, 3)], 10)
    p["P"][:, 2] += d / 2 - .004
    z = d / 2 + .0023
    chapa(m, "detalhe", ret(w * .74, h * .20, .002, 0, h * .84), z)
    chapa(m, "atlas", oval(w * .42, w * .42, 10, 0, h * .84), z + .0004, cor="#26252E")
    for k, y in enumerate(np.linspace(h * .66, h * .34, 4)):  # o título, na vertical
        chapa(m, "atlas", ret(w * (.44 if k % 2 else .54), h * .055, .001, 0, y), z, cor="#FFFFFF")
    chapa(m, "detalhe", ret(w * .74, h * .10, .002, 0, h * .12), z)


# --- jogo de tabuleiro ---------------------------------------------------------------------------
def aberta(m, comp, w, h, d, e=.005, dentro="atlas", **kw):
    """Caixa sem tampa."""
    m.caixa(comp, (w, e, d), (0, e / 2, 0), ch=0)
    for s in (-1, 1):
        m.caixa(comp, (e, h, d), (s * (w - e) / 2, h / 2, 0), ch=.0015, seg=1)
        m.caixa(comp, (w - 2 * e, h, e), (0, h / 2, s * (d - e) / 2), ch=0)
    deitada(m, dentro, ret(w - 2 * e, d - 2 * e, .001), e + .0006, **kw)


@peca
def tab_caixa(m):
    w, h, d = .34, .075, .34
    aberta(m, "pintura", w, h, d, cor="#F4EBDD")
    # berço com os encaixes: tabuleiro no fundo, vãos pras peças
    for x, z, a, b in ((0, -.058, .318, .004), (.052, .053, .004, .218)):
        m.caixa("atlas", (a, .040, b), (x, .026, z), ch=0, cor="#E3D5BE")
    for s in (-1, 1):
        P = [(-.15 * s, .018, s * (d / 2 + .0006)), (.15 * s, .018, s * (d / 2 + .0006)), (.15 * s, .054, s * (d / 2 + .0006)), (-.15 * s, .054, s * (d / 2 + .0006))]
        m.malha("detalhe", P, [(0, 1, 2, 3)], faz_sombra=False)


@peca
def tab_tabuleiro(m):
    w = .30
    m.caixa("atlas", (w, .008, w), (0, .004, 0), ch=.002, seg=1, cor="#26252E")
    y = .0084
    deitada(m, "atlas", ret(w - .010, w - .010, .004), y, cor="#CFE3B4")
    deitada(m, "atlas", [(a, b) for a, b in arco(.02, -.01, .105, .080, 0, 336, 15)], y + .0003, cor="#8CC27A")
    deitada(m, "atlas", oval(.075, .050, 12, .035, -.015), y + .0006, cor="#6CC3DE")
    cores = ("#E8443A", "#FFFFFF", "#F2C04A", "#FFFFFF", "#2F7FD6", "#FFFFFF")
    casas = [(x, -.125) for x in np.linspace(-.125, .125, 7)] + [(.125, z) for z in np.linspace(-.0833, .125, 6)] + [(x, .125) for x in np.linspace(.0833, -.125, 6)] + [(-.125, z) for z in np.linspace(.0833, -.0833, 5)]
    for i, (x, z) in enumerate(casas):
        deitada(m, "atlas", ret(.036, .036, .006, x, z), y + .0006, cor=cores[i % 6])
    for x, z in ((-.045, .020), (-.028, .034), (-.055, .044)):  # morrinhos
        m.torno("atlas", [(.014, 0), (0, .016)], (x, y, z), lados=5, cor="#4E8B4B", lim=30)
    deitada(m, "atlas", ret(.0024, w - .012, .0002), y + .0009, cor="#8FB37A")


@peca
def tab_peao(m):
    m.torno("pintura", [(0, 0), (.020, 0), (.021, .006), (.014, .012), (.0085, .030), (.011, .034), (.0085, .037), (.012, .044), (.013, .052), (.009, .060), (0, .063)], lados=14, lim=48)
    m.torno("detalhe", [(.0214, .0035), (.0214, .0065)], lados=14)


@peca
def tab_dado(m):
    a = .034
    m.caixa("pintura", (a, a, a), (0, a / 2, 0), ch=.005, seg=2)
    h, q = a / 2 + .0004, .0082
    faces = {1: [(0, 0)], 2: [(-1, -1), (1, 1)], 3: [(-1, -1), (0, 0), (1, 1)], 4: [(-1, -1), (1, 1), (-1, 1), (1, -1)], 5: [(-1, -1), (1, 1), (-1, 1), (1, -1), (0, 0)],
             6: [(-1, -1), (-1, 0), (-1, 1), (1, -1), (1, 0), (1, 1)]}
    for n, R in ((5, giro(-90, 0, 0)), (1, giro(0, 0, 0)), (6, giro(0, 180, 0)), (3, giro(0, 90, 0)), (4, giro(0, -90, 0))):
        for x, y in faces[n]:
            r = .0052 if n == 1 else .0036
            P = [R @ np.array([x * q + r * np.cos(t), y * q + r * np.sin(t), h]) + [0, a / 2, 0] for t in np.arange(8) * np.pi / 4]
            m.malha("detalhe", P, [tuple(range(8))], faz_sombra=False)


@peca
def tab_carta(m):
    """Montinho de cartas deitado."""
    w, d = .062, .088
    for k in range(3):
        m.prisma("atlas", contorno(w, d, .005, 1), .006, (0, .006 * k, 0), ch=0, rot=(0, (0, 4, -3)[k], 0), cor=("#F7F5F0", "#E9E2D2", "#F7F5F0")[k])
    y = .0184
    deitada(m, "pintura", ret(w - .006, d - .006, .004), y)
    deitada(m, "detalhe", estrela(.020, .5, 6), y + .0004)
    deitada(m, "pintura", oval(.014, .014, 8), y + .0008)


@peca
def tab_ficha(m):
    """Três fichas empilhadas."""
    for k, (x, z) in enumerate(((0, 0), (.002, -.001), (-.001, .002))):
        m.cilindro("pintura" if k != 1 else "detalhe", .021, .0075, (x, k * .0078, z), lados=16, ch=.0014, seg=1)
    y = .0156 + .0079
    deitada(m, "detalhe", oval(.030, .030, 14, -.001, .002), y)
    deitada(m, "pintura", estrela(.011, .5, 5, -.001, .002), y + .0004)


@peca
def tab_ampulheta(m):
    for y in (0, .062):
        m.cilindro("pintura", .019, .007, (0, y, 0), lados=14, ch=.0015, seg=1)
    for k in range(3):
        t = np.radians(90 + 120 * k)
        m.tubo("detalhe", [(.0155 * np.cos(t), .006, .0155 * np.sin(t)), (.0155 * np.cos(t), .063, .0155 * np.sin(t))], .0018, 5)
    m.torno("atlas", [(.011, .007), (.012, .018), (.0025, .0345), (.012, .051), (.011, .062)], lados=12, cor="#DCEFF3", lim=60)
    m.torno("atlas", [(.0124, .008), (.0128, .017), (.006, .024), (0, .026)], lados=12, cor="#F2C04A", lim=60)


# --- embrulho da loja premium --------------------------------------------------------------------
CAIXA, FORRO, FITA = "#2F6F66", "#F6EDE4", "#E3A79B"


@peca
def caixa_presente(m):
    aberta(m, "pintura", .34, .12, .26, .006, cor=FORRO)
    for s in (-1, 1):  # filete
        P = [(-.17 * s, .014, s * .1306), (.17 * s, .014, s * .1306), (.17 * s, .019, s * .1306), (-.17 * s, .019, s * .1306)]
        m.malha("detalhe", P, [(0, 1, 2, 3)], faz_sombra=False)


@peca
def caixa_presente_tampa(m):
    m.caixa("pintura", (.35, .036, .27), (0, .018, 0), ch=.005, seg=2, fora=("y-",))
    m.moldura("detalhe", (.300, .220), (.290, .210), .0012, (0, .0358, 0), ch=0)


@peca
def laco_fita(m):
    """Fita em cruz com o laço em cima (pousa na tampa)."""
    kw = dict(lim=60)
    fita(m, "detalhe", [(-.176, .0008, 0), (.176, .0008, 0)], .026, .0016, (0, 0, 1), **kw)
    fita(m, "detalhe", [(0, .0012, -.136), (0, .0012, .136)], .026, .0016, (1, 0, 0), **kw)
    for s in (-1, 1):
        t = np.linspace(0, 1, 9)
        alca = [(s * (.006 + .070 * np.sin(np.pi * k) ** .8), .010 + .040 * np.sin(np.pi * 2 * k) * .55 + .016 * np.sin(np.pi * k), .004 * s + .012 * (k - .5)) for k in t]
        fita(m, "detalhe", alca, [.020 + .016 * np.sin(np.pi * k) for k in t], .0024, (0, 0, 1), **kw)
        ponta = [(s * .006, .012, .004), (s * .028, .014, .026), (s * .046, .006, .050), (s * .058, .0035, .074)]
        fita(m, "detalhe", ponta, [.014, .022, .026, .028], .0022, (.75, 0, -s * .66), **kw)
    bolha(m, "detalhe", (.012, .010, .012), (0, .013, .004), 8, 5)


@peca
def papel_seda(m):
    """Papel amassado que forra a caixa: ondas e pontas saindo."""
    rng = np.random.default_rng(4)
    n = 9
    H = rng.uniform(.004, .030, (n + 1, n + 1))
    def f(u, v):
        i, j = round(u * n), round(v * n)
        b = max(abs(u - .5), abs(v - .5)) * 2
        x, z = (u - .5) * .30, (v - .5) * .22
        if b > .99:
            y = .050 + .024 * ((i + j) % 2)
            x, z = x * 1.04, z * 1.05
        else:
            y = H[j, i] * (1.2 - .5 * b)
        return x, y, z
    m.grade("pintura", lambda u, v: f(u, 1 - v), n, n, esp=.0025, lim=12)


@peca
def sapato_fino(m):
    """O par de scarpins que vai no embrulho, lado a lado."""
    for s in (-1, 1):
        ini = len(m.pecas)
        scarpin(m, "pintura", "detalhe")
        if s < 0:
            for p in m.pecas[ini:]:
                p["P"] = p["P"] * [-1, 1, 1]
                p["F"] = p["F"][:, ::-1]
        move(m, ini, (s * .046, 0, 0), (0, s * 4, 0))


def scarpin(m, comp, sola, salto=.078):
    """Scarpin de salto fino: bico pra +Z, 0,24 m de comprido."""
    # seções do pé: z, y da sola, largura, altura do cabedal
    S = [(-.108, .078, .040, .054), (-.085, .076, .052, .050), (-.050, .062, .050, .040), (-.010, .034, .052, .034), (.030, .012, .066, .034), (.070, .005, .064, .032), (.102, .005, .038, .024), (.124, .006, .010, .012)]
    k = salto / .078
    casco = []
    for (z, y, w, h) in S[:5]:
        y *= k
        casco.append([(-w / 2, y + h, z), (-w / 2 * 1.02, y + h * .45, z), (-w / 2 * .8, y, z), (w / 2 * .8, y, z), (w / 2 * 1.02, y + h * .45, z), (w / 2, y + h, z)])
    P = np.array(casco).reshape(-1, 3)
    F = []
    for i in range(4):
        for j in range(5):
            a, b = i * 6 + j, i * 6 + j + 1
            F.append((a, a + 6, b + 6, b))
    nz = len(P)
    I = P * [.90, 1, 1] + [0, .0035, 0]
    P2 = np.concatenate([P, I])
    F = [f[::-1] for f in F]
    F += [tuple(q + nz for q in f[::-1]) for f in F]
    for i in range(4):  # borda
        F += [(i * 6, (i + 1) * 6, (i + 1) * 6 + nz, i * 6 + nz), (i * 6 + 5 + nz, (i + 1) * 6 + 5 + nz, (i + 1) * 6 + 5, i * 6 + 5)]
    # traseira fechada
    F += [(0, 1, 4, 5), (1, 2, 3, 4), (5 + nz, 4 + nz, 1 + nz, nz), (4 + nz, 3 + nz, 2 + nz, 1 + nz), (0, 5, 5 + nz, nz)]
    m.malha(comp, P2, F, lim=60)
    # bico fechado
    B = []
    for z, y, w, h in S[4:]:
        y *= k
        B.append([(-w / 2, y + h * (1 if z < .04 else .9), z), (-w / 2 * 1.02, y + h * .45, z), (-w / 2 * .8, y, z), (w / 2 * .8, y, z), (w / 2 * 1.02, y + h * .45, z), (w / 2, y + h * (1 if z < .04 else .9), z), (w * .2, y + h * 1.12, z), (-w * .2, y + h * 1.12, z)])
    casca(m, comp, B, lim=60)
    # palmilha, sola e salto
    m.loft(sola, [[(-w / 2 * .82, y * k - .004, z), (w / 2 * .82, y * k - .004, z), (w / 2 * .82, y * k + .0015, z), (-w / 2 * .82, y * k + .0015, z)] for z, y, w, h in S], lim=40)
    m.loft(sola, [elipse3(.030, .034, .074 * k, -.092), elipse3(.016, .018, .045 * k, -.099), elipse3(.010, .011, 0, -.101)], lim=60)


def elipse3(w, d, y, z, n=8):
    return [(x, y, z + q) for x, q in elipse(w, d, n)]


@peca
def bolsa_premium(m):
    bolsa(m, "pintura", "detalhe")


def bolsa(m, comp, aba, w=.22, h=.15, d=.085):
    """Bolsa estruturada de aba, fecho e alça de mão."""
    saco(m, comp, [(0, w * .96, d * .92, 5), (.006, w, d, 5), (h * .55, w * .97, d * .94, 5), (h * .92, w * .90, d * .62, 5), (h, w * .86, d * .46, 5)], 16, lim=40)
    # aba com ponta arredondada
    def f(u, v):
        x = (u - .5) * 2
        q = 1 - .45 * max(0, v - .45) / .55
        y = h + .003 - v * h * .62 * (1 - .22 * x * x)
        z = d * .22 + d * .30 * min(1, v * 2.2) + .004
        return x * w * .445 * q, y, z
    m.grade(aba, lambda u, v: f(u, 1 - v), 8, 4, esp=.004, lim=50)
    m.grade(aba, lambda u, v: ((u - .5) * w * .87, h + .003, -d * .22 + (d * .48) * (1 - v)), 4, 1, esp=.003)
    m.cilindro("atlas", .012, .006, (0, h * .47, d * .52 + .004), "z", lados=10, ch=.0015, seg=1, cor=OURO)
    m.caixa("atlas", (.030, .006, .005), (0, h * .47, d * .52 + .010), ch=.001, seg=1, cor=OURO)
    m.tubo(comp, curva([(-w * .26, h - .004, 0), (-w * .25, h + .085, 0), (w * .25, h + .085, 0), (w * .26, h - .004, 0)], .055, 4), .0055, 6)
    for s in (-1, 1):
        m.tubo("atlas", [(s * w * .26 + .008 * np.cos(t), h + .002 + .008 * np.sin(t), 0) for t in np.arange(8) * np.pi / 4], .002, 4, fechado=True, cor=OURO)


@peca
def etiqueta(m):
    """Etiqueta de presente com o cordão, deitada."""
    w, d = .085, .045
    P = [(-w / 2 + .012, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2 + .012, d / 2), (-w / 2, d / 2 - .014), (-w / 2, -d / 2 + .014)]
    m.prisma("pintura", P, .003, (0, 0, 0), ch=.0008, seg=1)
    deitada(m, "atlas", oval(.009, .009, 10, -w / 2 + .011, 0), .0033, cor=OURO)
    deitada(m, "atlas", oval(.0045, .0045, 8, -w / 2 + .011, 0), .0036, cor="#5A4632")
    for z, t in ((-.009, .045), (.001, .045), (.011, .028)):
        deitada(m, "detalhe", ret(t, .0036, .001, .008 + (t - .045) / 2, z), .0033)
    m.tubo("atlas", curva([(-w / 2 + .011, .004, 0), (-w / 2 - .012, .012, .010), (-w / 2 - .036, .003, .004), (-w / 2 - .030, .0025, -.014), (-w / 2 + .009, .004, -.003)], .012, 2), .0013, 4, cor="#C99A5B")


if __name__ == "__main__":
    import sys
    pedidos = sys.argv[1:]
    if not pedidos or "figuras" in pedidos:
        figuras()
    for i in pedidos or PECAS:
        if i in PECAS:
            PECAS[i]()
