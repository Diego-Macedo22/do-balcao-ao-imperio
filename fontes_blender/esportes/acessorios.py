"""Acessórios da loja de artigos esportivos (caneleira, luvas, garrafa, bolsas...) e as ferramentas de modelagem
que bolas.py e equipamentos.py também usam. Contrato em ESPORTES.md: `pintura` e `detalhe` brancos, resto em `atlas`.
Uso: python fontes_blender/esportes/acessorios.py [ids...]"""
import pathlib, sys
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "estudio"))
from base import Modelo, linear, giro, contorno, elipse, curva  # noqa: E402
import bmesh  # noqa: E402
from mathutils import Vector  # noqa: E402

PASTA = "assets/modelos/produtos/esportes/"
BRANCO = ("#FFFFFF", 0, .6, None)
ESCURO, BORRACHA, GRAFITE, ACO, CLARO = "#3A3D45", "#2E3036", "#6B7078", "#BCC3C9", "#EFE9DD"
PRODUTOS = {}


# --- registro ----------------------------------------------------------------------------------
def produto(caixa, limite=450, gancho=False, alcance=.05, sombra=.5):
    """Decora a função que monta a peça: cria o Modelo, acerta a medida e o pivô, exporta e confere o limite."""
    def deco(f):
        def faz():
            m = Modelo(f.__name__, PASTA + f.__name__ + ".glb", {"pintura": BRANCO, "detalhe": BRANCO},
                       sombra=sombra, alcance=alcance, chao=not gancho)
            f(m)
            acerta(m, caixa, gancho)
            n = m.exportar()
            fundo = np.ptp(np.concatenate([p["P"][:, 2] for p in m.pecas]))
            if gancho and fundo > .0601 and f.__name__ != "luva_boxe":
                print(f"   AVISO {m.id}: fundo {fundo:.3f}")
            if n > limite:
                print(f"   AVISO {m.id}: {n} triângulos, limite {limite}")
        if f.__module__ == "__main__":
            PRODUTOS[f.__name__] = faz
        return f
    return deco


def rodar():
    for id in sys.argv[1:] or PRODUTOS:
        PRODUTOS[id]()


def acerta(m, caixa, gancho=False):
    """Bate a medida pedida; base (ou topo, no gancho) em y=0, centrado em x e z."""
    T = np.concatenate([p["P"] for p in m.pecas])
    a, b = T.min(0), T.max(0)
    e = np.array([c / t if c else 1.0 for c, t in zip(caixa, b - a)])
    if max(e.max(), 1 / e.min()) > 1.18:
        print(f"   {m.id}: esticado {e.round(2).tolist()}")
    c = np.array([(a[0] + b[0]) / 2, b[1] if gancho else a[1], (a[2] + b[2]) / 2])
    for p in m.pecas:
        p["P"] = (p["P"] - c) * e


# --- mexer em peças prontas --------------------------------------------------------------------
def move(m, ini, pos=(0, 0, 0), rot=(0, 0, 0), esc=1.0):
    """Escala, gira e leva as peças feitas a partir do índice `ini`."""
    for p in m.pecas[ini:]:
        p["P"] = (p["P"] * esc) @ giro(*rot).T + np.array(pos, float)


def copia(m, ini, pos=(0, 0, 0), rot=(0, 0, 0), espelho=False):
    """Repete as peças a partir de `ini`; espelho troca x por -x (par direito/esquerdo)."""
    for p in m.pecas[ini:]:
        q = dict(p)
        q["P"] = p["P"] * ([-1, 1, 1] if espelho else 1) @ giro(*rot).T + np.array(pos, float)
        q["F"] = p["F"][:, ::-1] if espelho else p["F"]
        m.pecas.append(q)


# --- formas ------------------------------------------------------------------------------------
def encolhe(pts, d):
    """Contorno anti-horário encolhido em d (canto agudo limitado)."""
    P = np.array(pts, float)
    e = np.roll(P, -1, 0) - P
    n = np.stack([-e[:, 1], e[:, 0]], 1) / (np.linalg.norm(e, axis=1, keepdims=True) + 1e-12)
    m = n + np.roll(n, 1, 0)
    m /= np.linalg.norm(m, axis=1, keepdims=True) + 1e-9
    return P + m * d / np.maximum((m * n).sum(1, keepdims=True), .6)


def recorte(m, comp, pts, esp, z=0.0, ch=.004, seg=1, fundo=True, **kw):
    """Silhueta (x, y) com espessura pra +Z e quina arredondada na frente. fundo=False: aplique, sem a face escondida."""
    if sum(pts[i - 1][0] * pts[i][1] - pts[i][0] * pts[i - 1][1] for i in range(len(pts))) < 0:
        pts = pts[::-1]
    aneis = [(z, 0.0)] + [(z + esp - ch + ch * np.sin(t), ch * (1 - np.cos(t))) for t in np.linspace(0, np.pi / 2, seg + 1)][:None if ch else 1]
    n = len(pts)
    P = [(x, y, w) for w, d in aneis for x, y in encolhe(pts, d)]
    F = [(k * n + i - 1 if i else k * n + n - 1, k * n + i, k * n + n + i, k * n + n + i - 1 if i else k * n + 2 * n - 1) for k in range(len(aneis) - 1) for i in range(n)]
    F += [tuple(range(len(P) - n, len(P)))] + ([tuple(range(n))[::-1]] if fundo else [])
    kw.setdefault("lim", 50)
    return m.malha(comp, P, F, faz_sombra=fundo, **kw)


def ret(w, h, r=.01, cx=0.0, cy=0.0, seg=1):
    """Retângulo de cantos redondos em (x, y)."""
    return [(cx + x, cy + y) for x, y in contorno(w, h, r, seg)]


def oval(w, h, n=10, cx=0.0, cy=0.0, expo=2.0):
    return [(cx + x, cy + y) for x, y in elipse(w, h, n, expo)]


def bolha(m, comp, raios, pos=(0, 0, 0), lados=10, aneis=5, rot=(0, 0, 0), de=-90, ate=90, **kw):
    """Elipsoide (ou só a fatia de/ate em graus de latitude)."""
    a = np.radians(np.linspace(de, ate, aneis + 1))
    perfil = [(0 if abs(abs(t) - np.pi / 2) < 1e-6 else np.cos(t), np.sin(t)) for t in a]
    kw.setdefault("lim", 60)
    p = m.torno(comp, perfil, lados=lados, **kw)
    p["P"] = (p["L"] * raios) @ giro(*rot).T + np.array(pos, float)
    return p


def casca(m, comp, S, tampas=(True, True), **kw):
    """Loft que também aceita só duas seções."""
    bm = bmesh.new()
    A = [[bm.verts.new(p) for p in s] for s in S]
    n = len(A[0])
    for a, b in zip(A, A[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if tampas[0]:
        bm.faces.new(A[0][::-1])
    if tampas[1]:
        bm.faces.new(A[-1])
    k = max(0, len(S) // 2 - 1)
    c = (np.mean(S[k], 0) + np.mean(S[k + 1], 0)) / 2
    bm.normal_update()
    if sum(f.normal.dot(f.calc_center_median() - Vector(c)) * f.calc_area() for f in bm.faces[:][k * n:(k + 1) * n]) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
    return m._bm(comp, bm, **kw)


def saco(m, comp, secoes, n=10, tampas=(True, True), **kw):
    """Casca por seções deitadas (y, largura, fundo[, expoente, cx, cz]): bolsa, luva, manga, garrafa."""
    S = []
    for s in secoes:
        y, w, d, ex, cx, cz = (tuple(s) + (2.0, 0.0, 0.0)[len(s) - 3:])
        S.append([(cx + x, y, cz + z) for x, z in elipse(w, d, n, ex)])
    kw.setdefault("lim", 60)
    return casca(m, comp, S, tampas, **kw)


def fita(m, comp, pts, larg, esp, lado=(1, 0, 0), fechado=False, **kw):
    """Tira chata por um caminho; `lado` é a direção da largura (uma, ou uma por ponto)."""
    P = [np.array(p, float) for p in pts]
    n = len(P)
    S = []
    for i in range(n):
        a = P[i - 1] if i or fechado else P[0]
        b = P[(i + 1) % n] if i < n - 1 or fechado else P[-1]
        T = b - a
        L = np.array(lado if np.ndim(lado) == 1 else lado[i], float)
        N = np.cross(T, L); N /= np.linalg.norm(N)
        l = (larg if np.isscalar(larg) else larg[i]) / 2
        S.append([P[i] + L * l + N * esp / 2, P[i] - L * l + N * esp / 2, P[i] - L * l - N * esp / 2, P[i] + L * l - N * esp / 2])
    if fechado:
        S.append(S[0])
    kw.setdefault("lim", 48)
    return casca(m, comp, S, (not fechado, not fechado), **kw)


def arco(cx, cy, rx, ry, a0, a1, n):
    """Pontos (x, y) num arco de elipse, em graus."""
    return [(cx + rx * np.cos(t), cy + ry * np.sin(t)) for t in np.radians(np.linspace(a0, a1, n))]


def cartela(m, w, h, y=0.0, z=0.0, comp="detalhe", esp=.002, r=.008, furo=.007):
    """Cartela com furo de gancho de verdade no alto (topo em y)."""
    cy = -.016
    fora = [(x, yy + h / 2 - h - cy) for x, yy in contorno(w, h, r, 1)]
    fora.sort(key=lambda p: np.arctan2(p[1], p[0]))
    dentro = [(furo * np.cos(t), furo * .8 * np.sin(t)) for t in (np.arange(8) + .5) * np.pi / 4 - np.pi]
    n = len(fora)
    P = [(px, py + cy + y, z + k * esp) for k in (0, 1) for c in (fora, dentro) for px, py in c]
    F = []
    for i in range(n):
        j = (i + 1) % n
        F += [(2 * n + i, 2 * n + j, 3 * n + j, 3 * n + i), (j, i, n + i, n + j), (i, j, 2 * n + j, 2 * n + i),
              (n + j, n + i, 3 * n + i, 3 * n + j)]
    return m.malha(comp, P, F, lim=30)


def disco(m, comp, r, pos, n=8, eixo="z", ry=None, tras=False, **kw):
    """Rodelinha chapada (furo escuro, visor). eixo z: olha pra frente; y: pra cima."""
    ry = ry or r
    t = np.arange(n) * 2 * np.pi / n + np.pi / n
    s = -1 if tras else 1
    P = [(s * r * np.cos(a), ry * np.sin(a), 0) if eixo == "z" else (r * np.cos(a), 0, -s * ry * np.sin(a)) if eixo == "y"
         else (0, ry * np.sin(a), -s * r * np.cos(a)) for a in t]
    return m.malha(comp, P, [tuple(range(n))], pos=pos, faz_sombra=False, **kw)


def mao(w, h, pontas=(.86, 1.0, .97, .85), vale=.56, polegar=True, punho=.76, chata=False):
    """Contorno de luva aberta (x, y), dedos pra cima, polegar pra +x, punho em y=0."""
    P = [(-w * punho / 2, 0)]
    for i, y in enumerate(pontas):
        a, b = w * (i * .25 - .5), w * (i * .25 - .25)
        P += [(a + w * .012, h * y - w * .07), ((a + b) / 2 - w * .02, h * y), (b - w * .022, h * y - w * .07)] if not chata else \
             [(a + w * .015, h * y), (b - w * .025, h * y)]
        if i < 3:
            P.append((b, h * vale))
    if polegar:
        t = .74 if not chata else .62
        P += [(w * .5, h * .46), (w * (.66 if not chata else .62), h * t), (w * (.80 if not chata else .78), h * (t - .07)), (w * .56, h * .13)]
    P.append((w * punho / 2, 0))
    return P


# --- pendurados --------------------------------------------------------------------------------
@produto((.18, .22, None), gancho=True)
def caneleira(m):
    cartela(m, .13, .06, z=-.004)
    ini = len(m.pecas)

    def concha(folga=0.0, u0=0.0, u1=1.0, v0=0.0, v1=1.0):
        def f(u, v):
            u, v = u0 + (u1 - u0) * u, v0 + (v1 - v0) * v
            L = .036 + .007 * v
            L *= (1 - max(0, (v - .72) / .28) ** 2.4 * .42) * (1 - max(0, (.18 - v) / .18) ** 2 * .3)
            a = (u - .5) * 2.1
            return (.045 + L * np.sin(a) / .87, -.215 + .175 * v - .045 * (u - .5) ** 2 * (3 * v - 1.2), (.03 + .004 * np.sin(v * 3)) * (np.cos(a) - .5) + folga)
        return f
    m.grade("pintura", concha(), 5, 5, esp=.004, lim=60)
    m.grade("detalhe", concha(.0025, .3, .7, .3, .86), 2, 3, lim=60)
    m.grade("detalhe", concha(.0025, .12, .88, .1, .2), 4, 1, lim=60)
    copia(m, ini, espelho=True)


def par_luvas(m, w, h, dx, y, esp=.022, ch=.007, punho_h=.05, giro_z=-5, **kw):
    """Luva direita com punho de velcro; quem chama completa os detalhes e espelha."""
    ini = len(m.pecas)
    c = mao(w, h, **kw)
    recorte(m, "pintura", c, esp, -.002, ch)
    lp = w * kw.get("punho", .76) / 2 + .004
    recorte(m, "detalhe", [(-lp, -punho_h), (lp, -punho_h), (lp - .003, .008), (-lp + .003, .008)], esp + .005, -.004, .004)
    return ini, lambda: (move(m, ini, (dx, y, 0), (0, 0, giro_z)), copia(m, ini, espelho=True))


@produto((.24, .24, None), gancho=True)
def luva_goleiro(m):
    cartela(m, .09, .235, z=-.005)
    w, h = .098, .165
    ini, fim = par_luvas(m, w, h, .054, -.183, esp=.026, ch=.008, giro_z=-4, pontas=(.88, 1.0, .98, .87), vale=.6)
    for i, y in enumerate((.88, 1.0, .98, .87)):  # reforço de cada dedo
        x = w * (i * .25 - .375) - .001
        recorte(m, "detalhe", [(x - .007, h * .6), (x + .007, h * .6), (x + .006, h * y - .012), (x - .006, h * y - .012)], .003, .0235, 0, fundo=False)
    recorte(m, "detalhe", [(-.028, .032), (.028, .032), (.036, h * .5), (-.036, h * .5)], .003, .0235, 0, fundo=False)
    fim()


def luva_curta(m, w, h, dx, y, painel, **kw):
    """Luva de meio dedo: pontas chatas com a boca escura."""
    pontas = kw.pop("pontas")
    ini, fim = par_luvas(m, w, h, dx, y, pontas=pontas, chata=True, **kw)
    esp = kw.get("esp", .022)
    for i, q in enumerate(pontas):  # boca dos dedos
        x = w * (i * .25 - .38)
        m.malha("atlas", [(x - w * .075, h * q + .0006, .003), (x + w * .075, h * q + .0006, .003), (x + w * .075, h * q + .0006, esp - .010), (x - w * .075, h * q + .0006, esp - .010)],
                [(3, 2, 1, 0)], cor=BORRACHA)
    for p in painel:
        recorte(m, *p[:2], .003, esp - .0025, .0012 if len(p) > 3 else 0, fundo=False, cor=p[2])
    fim()


@produto((.20, .18, None), gancho=True)
def luva_treino(m):
    cartela(m, .08, .175, z=-.005)
    w = .082
    luva_curta(m, w, .098, .046, -.125, [
        ("detalhe", [(-.034, .046), (-.034, .062), (.034, .062), (.034, .046)], None),
        ("atlas", [(-.026, .012), (.026, .012), (.03, .036), (-.03, .036)], GRAFITE)],
        pontas=(.88, 1.0, .98, .88), vale=.74, punho_h=.044, esp=.026)


@produto((.18, .20, None), gancho=True)
def luva_ciclismo(m):
    cartela(m, .075, .195, z=-.005)
    w = .072
    luva_curta(m, w, .128, .042, -.165, [
        ("detalhe", [(-.03, .024), (.004, .024), (.032, .07), (-.004, .07)], None),
        ("atlas", [(-.03, .008), (.03, .008), (.03, .016), (-.03, .016)], GRAFITE)],
        pontas=(.86, 1.0, .97, .85), vale=.68, punho_h=.02, esp=.02, punho=.8)


@produto((.09, .28, None), gancho=True)
def manguito(m):
    cartela(m, .055, .05, z=-.001)
    S = [(-.03, .088, .05), (-.05, .087, .05), (-.115, .078, .046), (-.15, .072, .043, 2, .001), (-.19, .068, .04, 2, .001), (-.25, .054, .034), (-.268, .052, .033), (-.28, .051, .032)]
    saco(m, "detalhe", S[:2], 12, (False, False))
    saco(m, "pintura", S[1:6], 12, (False, False))
    saco(m, "detalhe", S[5:7], 12, (False, False))
    saco(m, "pintura", S[6:], 12, (False, True))
    m.prisma("atlas", elipse(.084, .046, 12), .001, (0, -.032, 0), ch=0, cor=ESCURO)
    fita(m, "detalhe", [(.002, -.075, .0242), (.0, -.115, .0232), (0, -.15, .0228), (0, -.19, .0215), (0, -.232, .0186)], [.02, .022, .02, .018, .012], .003)  # listra


@produto((.16, .16, None), gancho=True)
def munhequeira(m):
    cartela(m, .15, .155, z=-.026)
    ini = len(m.pecas)
    R, r = .037, .029
    for comp, pf in (("pintura", [(r, .002), (R - .003, .0), (R, .008), (R, .030)]), ("detalhe", [(R + .0012, .030), (R + .0012, .046)]),
                     ("pintura", [(R, .046), (R, .068), (R - .003, .076), (r, .070)])):
        m.torno(comp, pf, (.0395, -.142, 0), 10, lim=60)
    m.torno("atlas", [(r + .001, .064), (0, .064)], (.0395, -.142, 0), 10, cor=ESCURO)
    copia(m, ini, espelho=True)
    for p in m.pecas[1:]:
        p["P"] = p["P"] * [1, 1, .7]


@produto((.18, .10, None), gancho=True)
def testeira(m):
    cartela(m, .06, .05, z=-.001)
    n = 18
    for comp, y0, y1, e in (("pintura", -.10, -.078, 0), ("detalhe", -.078, -.057, .0015), ("pintura", -.057, -.035, 0)):
        S = [(y0, .176 + e, .052 + e, 2.5), (y1, .176 + e, .052 + e, 2.5)]
        saco(m, comp, S, n, (False, False))
    for y, s in ((-.036, 1), (-.099, -1)):  # beirada fofa
        a, b, c = elipse(.176, .052, n, 2.5), elipse(.170, .046, n, 2.5), elipse(.160, .036, n, 2.5)
        P = [(x, y + s * k, z) for q, k in ((a, 0), (b, .003), (c, .001)) for x, z in q]
        F = [(k * n + i, (k + 1) * n + i, (k + 1) * n + (i + 1) % n, k * n + (i + 1) % n) for k in (0, 1) for i in range(n)]
        m.malha("pintura", P, F if s > 0 else [f[::-1] for f in F], lim=70)
    m.prisma("atlas", elipse(.164, .040, n, 2.5), .001, (0, -.040, 0), ch=0, cor=ESCURO)


@produto((.26, .12, None), gancho=True)
def cinto_corrida(m):
    cartela(m, .06, .05, z=-.022)
    t = np.linspace(0, 2 * np.pi, 20, endpoint=False)
    cam = [(.13 * np.sign(np.cos(a)) * abs(np.cos(a)) ** .75, -.052 - .018 * np.sin(a), .021 * np.sin(a) - .005) for a in t]
    fita(m, "detalhe", cam, .024, .004, (0, 1, 0), True)
    recorte(m, "pintura", ret(.15, .068, .022, 0, -.084, 3), .027, .0, .010, 1)
    recorte(m, "atlas", ret(.116, .005, .002, 0, -.068), .002, .0265, 0, fundo=False, cor=ESCURO)  # zíper
    recorte(m, "atlas", ret(.006, .016, .002, .052, -.076), .004, .0265, 0, fundo=False, cor=ACO)
    recorte(m, "detalhe", [(-.058, -.108), (-.02, -.108), (.02, -.084), (-.018, -.084)], .002, .0265, 0, fundo=False)
    recorte(m, "atlas", ret(.018, .032, .004, .098, -.064), .01, .008, .002, cor=BORRACHA)  # fivela


@produto((.16, .14, None), gancho=True)
def oculos_natacao(m):
    cartela(m, .10, .06, z=-.022)
    fita(m, "detalhe", [(x, y, -.018 + .004 * np.sin(np.radians(a))) for a, (x, y) in zip(np.linspace(-158, 158, 15) + 90, arco(0, -.074, .077, .048, -68, 248, 15))], .011, .003, (0, .3, .95))
    ini = len(m.pecas)
    c = [(.010, -.098), (.016, -.082), (.036, -.077), (.060, -.083), (.074, -.100), (.070, -.120), (.052, -.134), (.028, -.131), (.014, -.118)]
    recorte(m, "pintura", c, .022, -.014, .005)  # copo de silicone
    mx, my = np.mean(c, 0)
    lente = [(mx + (x - mx) * .74, my + (y - my) * .72) for x, y in c]
    recorte(m, "atlas", lente, .005, .0075, .003, fundo=False, cor="#39566B")
    m.malha("atlas", [(mx - .016, my + .008, .0128), (mx - .006, my + .013, .0128), (mx - .012, my - .003, .0128), (mx - .017, my + .001, .0128)], [(3, 2, 1, 0)], cor="#BFD8E2")
    copia(m, ini, espelho=True)
    fita(m, "atlas", [(-.017, -.102, .001), (-.007, -.096, .005), (.007, -.096, .005), (.017, -.102, .001)], .009, .005, (0, 1, 0), cor=BORRACHA)


@produto((.17, .16, None), gancho=True)
def touca(m):
    cartela(m, .06, .05, z=-.001)
    pf = [(-.160, 1.0), (-.152, 1.02), (-.120, 1.0), (-.090, .94), (-.065, .83), (-.046, .66), (-.035, .46), (-.030, .24)]

    def faixa(comp, S, n=13, **kw):
        saco(m, comp, [(y, .166 * k, .055 * k, 2.3) for y, k in S], n, **kw)
    faixa("detalhe", pf[:2], tampas=(False, False))
    faixa("pintura", pf[1:], tampas=(False, True))
    for s in (-1, 1):  # duas listras que acompanham a curva da cabeça
        P, F = [], []
        for y, k in pf[1:]:
            for x in (.012, .030):
                xx = s * x * (.35 + .65 * k)
                P.append((xx, y, .029 * k * max(.3, 1 - (abs(xx) / (.083 * k)) ** 2.3) ** (1 / 2.3) + .0025))
        F = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2)[::s] for i in range(len(pf) - 2)]
        m.malha("detalhe", P, F, lim=60)


@produto((.17, .14, None), gancho=True)
def bandagem(m):
    cartela(m, .165, .135, z=-.022)
    ini = len(m.pecas)
    R = .038
    m.torno("pintura", [(R, 0), (R, .034), (R - .003, .037), (0, .037)], (.041, -.080, -.019), 14, rot=(90, 0, 0), lim=50)
    for r in (.027, .016):  # voltas do tecido
        m.torno("atlas", [(r + .0016, .0373), (r - .0016, .0373)], (.041, -.080, -.019), 14, rot=(90, 0, 0), cor=GRAFITE)
    fita(m, "pintura", [(.041 + .037, -.084, 0), (.041 + .036, -.108, .002), (.041 + .032, -.122, .003)], .032, .004, (0, 0, 1))
    fita(m, "detalhe", [(.041 + .0325, -.120, .003), (.041 + .027, -.136, .005)], .030, .005, (0, 0, 1))
    copia(m, ini, espelho=True)


@produto((.12, .16, None), gancho=True)
def protetor_bucal(m):
    cartela(m, .115, .155, z=-.004)
    c = ret(.10, .092, .026, 0, -.098, 3)
    recorte(m, "pintura", c, .026, 0, .006)
    recorte(m, "atlas", ret(.084, .076, .020, 0, -.098, 3), .002, .025, 0, fundo=False, cor=ESCURO)
    U = [(x, y, .029) for x, y in [(-.027, -.124)] + arco(0, -.094, .027, .027, 180, 0, 8) + [(.027, -.124)]]
    fita(m, "detalhe", U, .015, .016, (0, 0, 1), lim=60)
    fita(m, "atlas", [(x * .97, y - (0 if abs(x) > .02 else .0006), .0368) for x, y, _ in U], .0012, .005, (0, 0, 1), cor="#B8B2A6", lim=60)
    recorte(m, "atlas", ret(.030, .010, .003, 0, -.150), .012, .014, .003, cor=GRAFITE)  # trava


@produto((.17, .37, None), 520, gancho=True)
def cachecol_torcida(m):
    m.tubo("atlas", [(-.03, -.016, 0), (-.012, -.008, 0), (0, -.006, 0), (.012, -.008, 0), (.03, -.016, 0)], .006, 5, cor=GRAFITE)
    onda = lambda x, y, s: .004 * np.sin(x * 70 + s) + .003 * np.sin(y * 30 + s)
    for s, x0, x1, fim, z in ((0, -.077, .006, -.385, -.004), (1.5, -.004, .078, -.33, .012)):
        ys = np.linspace(-.022, fim, 8)
        for i, (a, b) in enumerate(zip(ys, ys[1:])):
            def f(u, v, a=a, b=b):
                y = b + (a - b) * v
                k = .72 + .28 * min(1, (-.022 - y) / .06)
                x = (x0 + x1) / 2 * k + (x1 - x0) * (u - .5) * k
                return (x, y, z + onda(x, y, s))
            m.grade("detalhe" if i % 2 else "pintura", f, 2, 1, esp=.010, lim=60)
        for k in range(5):  # franja
            x = x0 + (x1 - x0) * (k + .5) / 5
            zz = z - .005 + onda(x, fim, s)
            q = [(x - .005, fim, zz), (x + .005, fim, zz), (x + .0035, fim - .032, zz), (x - .0035, fim - .032, zz)]
            m.malha("detalhe", q + [(a, b, c + .001) for a, b, c in q], [(0, 1, 2, 3), (7, 6, 5, 4)], lim=20)
    S = [(-.03, .118, .020, 3), (-.022, .112, .034, 3), (-.012, .104, .034, 3), (-.004, .09, .02, 3)]
    saco(m, "pintura", S, 10)  # a dobra por cima do gancho


# --- em cima da mesa ---------------------------------------------------------------------------
@produto((.20, .24, .20))
def cones(m):
    for k in range(4):
        m.torno("pintura", [(.10, 0), (.10, .008), (.066, .013), (.058, .034)], (0, k * .026, 0), 12, lim=40)
    y = 4 * .026
    m.torno("pintura", [(.10, 0), (.10, .008), (.066, .013), (.048, .060)], (0, y, 0), 12, lim=40)
    m.torno("detalhe", [(.048, .060), (.036, .092)], (0, y, 0), 12)
    m.torno("pintura", [(.036, .092), (.018, .135), (.013, .132)], (0, y, 0), 12, lim=60)
    m.torno("atlas", [(.0135, .131), (0, .131)], (0, y, 0), 12, cor=BORRACHA)


@produto((.30, .16, .18))
def rede_gol(m):
    R = .076
    m.torno("atlas", [(R - .014, 0), (R, .012), (R, .278), (R - .014, .29)], (-.145, 0, 0), 12, "x", cor="#8F9AA3", lim=50)
    for s in (-1, 1):  # malha: tiras em hélice nos dois sentidos, de quina em quina do rolo
        for k in range(6):
            P = [(x + d, 1.02 * R * np.cos(a), 1.02 * R * np.sin(a)) for x, a in zip(np.linspace(-.134, .134, 6), np.arange(6) * s * np.pi / 6 + k * np.pi / 3) for d in (-.0045, .0045)]
            m.malha("pintura", P, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2)[::-s] for i in range(5)], lim=70)
        m.torno("atlas", [(.064, .0), (0, .0)], (s * .145, 0, 0), 8, rot=(0, 0, -90 * s), cor="#8F9AA3")
        for r in (.050, .026):  # voltas da rede na ponta
            m.torno("pintura", [(r + .007, .001), (r - .006, .001)], (s * .145, 0, 0), 8, rot=(0, 0, -90 * s), lim=40)
        m.torno("detalhe", [(R, 0), (R + .006, .002), (R + .006, .020), (R, .022)], (s * .075 - .011, 0, 0), 12, "x")
    recorte(m, "detalhe", ret(.095, .052, 0, 0, .004), .004, .077, 0, fundo=False, rot=(-14, 0, 0))
    recorte(m, "atlas", ret(.07, .009, 0, 0, .017), .001, .0808, 0, fundo=False, cor=GRAFITE, rot=(-14, 0, 0))
    recorte(m, "pintura", ret(.045, .018, 0, -.012, -.003), .001, .0808, 0, fundo=False, rot=(-14, 0, 0))


@produto((.10, .24, None), gancho=True)
def bomba_bola(m):
    cartela(m, .095, .235, z=-.024)
    x = -.012
    m.torno("pintura", [(0, 0), (.017, 0), (.019, .003), (.019, .105)], (x, -.215, 0), 12, lim=50)
    m.torno("detalhe", [(.0205, .070), (.0205, .088)], (x, -.215, 0), 12)
    m.torno("atlas", [(.021, .103), (.021, .118), (.012, .124), (.006, .124), (.006, .146)], (x, -.215, 0), 12, cor=ESCURO, lim=50)
    m.tubo("pintura", [(x - .034, -.066, 0), (x - .028, -.064, 0), (x + .028, -.064, 0), (x + .034, -.066, 0)], [.007, .0105, .0105, .007], 8)
    m.tubo("atlas", curva([(x + .008, -.212, .004), (x + .046, -.208, .006), (x + .048, -.13, .006), (x + .046, -.10, .006)], .03, 4), .0042, 5, cor=ESCURO)
    m.tubo("atlas", [(x + .046, -.102, .006), (x + .0455, -.09, .006), (x + .045, -.066, .006)], [.006, .003, .0015], 5, cor=ACO)


@produto((.18, .11, .25))
def bone(m):
    n, ny = 18, 5
    rx, rz, h = .088, .098, .096

    def copa(a, e):
        k = np.cos(e) ** .82
        g = 1 - .012 * abs(np.cos(3 * a)) ** 8  # costura entre os gomos
        return (rx * k * g * np.cos(a), .004 + h * np.sin(e) ** .95 * g, rz * k * g * np.sin(a) - .02)
    for s in range(6):  # seis gomos
        a0 = s * np.pi / 3 + np.pi / 6
        m.grade("pintura", lambda u, v: copa(a0 + (1 - u) * np.pi / 3, np.radians(4 + 80 * v)), 3, 4, lim=60)
    bolha(m, "detalhe", (.010, .006, .010), (0, .098, -.02), 8, 2, de=0)

    def aba(u, v, d=0):
        a = np.radians(12 + 156 * (1 - u))
        k = v ** .8
        r = 1 + k * .80 * np.sin(a) ** .8
        x = rx * np.cos(a) * (1 + .10 * np.sin(v * 2.2)) * 1.01
        return (x, .012 - .010 * (x / rx) ** 2 * (.4 + v) - .003 * v, rz * np.sin(a) * r - .02)
    m.grade("detalhe", lambda u, v: aba(u, 1 - v), 10, 3, esp=.005, lim=60)
    # vão de trás com a tira de regular
    m.grade("atlas", lambda u, v: copa(np.radians(-64 - 52 * u), np.radians(4 + 32 * v * (1.001 - (2 * u - 1) ** 2) ** .5)) * np.array([1.035, 1.02, 1.035]), 6, 2, cor=ESCURO)
    m.grade("detalhe", lambda u, v: np.array(copa(np.radians(-58 - 64 * u), np.radians(5 + 9 * v))) * [1.07, 1, 1.07] + [0, 0, .001], 5, 1)


@produto((.075, .21, .075))
def garrafa(m):
    n = 14
    m.torno("pintura", [(0, .0), (.031, 0), (.036, .007), (.036, .060), (.031, .078), (.031, .098), (.0365, .116), (.0365, .138), (.031, .152)], lados=n, lim=40)
    m.torno("detalhe", [(.0372, .020), (.0372, .050)], lados=n)
    m.torno("detalhe", [(.0345, .149), (.0345, .168), (.031, .173), (.014, .178), (.013, .186)], lados=n, lim=40)
    m.torno("atlas", [(.0105, .186), (.0115, .190), (.0115, .204), (.009, .210), (0, .210)], lados=10, cor=ESCURO, lim=50)


@produto((.09, .09, .08))
def relogio(m):
    m.caixa("atlas", (.086, .008, .066), base=(0, 0, 0), ch=.003, seg=1, cor=CLARO)
    m.cilindro("atlas", .024, .084, (-.042, .034, 0), "x", 12, .004, 1, cor="#D9CDB8")
    fita(m, "pintura", [(0, .034 + .028 * np.sin(a), .029 * np.cos(a)) for a in np.radians(np.linspace(0, 360, 14, endpoint=False))], .026, .004, fechado=True)
    ini = len(m.pecas)
    recorte(m, "detalhe", oval(.046, .046, 14), .011, 0, .003)
    recorte(m, "atlas", oval(.036, .036, 12), .0012, .0105, 0, fundo=False, cor="#23282E")
    recorte(m, "atlas", ret(.022, .0075, .001, 0, .002), .0004, .0118, 0, fundo=False, cor="#CFE3C4")
    recorte(m, "atlas", ret(.014, .003, .001, 0, -.008), .0004, .0118, 0, fundo=False, cor="#F2B33D")
    m.caixa("atlas", (.004, .007, .005), (.0245, 0, .005), ch=0, cor=ACO)
    move(m, ini, (0, .034 + .028 * np.sin(np.radians(35)), .028 * np.cos(np.radians(35))), (-35, 0, 0))


@produto((.42, .24, .22), 700, alcance=.08)
def bolsa_treino(m):
    corte = [(-.090, .0), (.090, .0), (.106, .016), (.108, .07), (.096, .125), (.065, .158), (.022, .172), (-.022, .172), (-.065, .158), (-.096, .125), (-.108, .07), (-.106, .016)]

    def sec(x, k, dy=0.0):
        return [(x, .086 + (y - .086) * k + dy, z * k) for z, y in corte]
    casca(m, "detalhe", [sec(-.21, .86), sec(-.200, .97), sec(-.15, 1.0)], (True, False))
    casca(m, "pintura", [sec(-.15, 1.015), sec(-.05, 1.03, .001), sec(.05, 1.03, .001), sec(.15, 1.015)], (True, True))
    casca(m, "detalhe", [sec(.15, 1.0), sec(.200, .97), sec(.21, .86)], (False, True))
    m.caixa("atlas", (.38, .004, .012), (0, .1755, 0), ch=.0, cor=ESCURO)
    m.caixa("atlas", (.026, .006, .008), (.12, .179, 0), ch=.002, seg=1, cor=ACO)
    recorte(m, "pintura", ret(.17, .085, .016, 0, .064, 2), .016, .104, .006)  # bolso da frente
    recorte(m, "atlas", ret(.14, .005, .002, 0, .092), .002, .1195, 0, fundo=False, cor=ESCURO)
    for s in (-1, 1):  # alças que descem pela lateral
        p = [(-.098, .012, .1095), (-.098, .075, .1125), (-.096, .125, .1005), (-.082, .165, .080), (-.060, .205, .052), (-.030, .232, .036), (.030, .232, .036), (.060, .205, .052), (.082, .165, .080), (.096, .125, .1005), (.098, .075, .1125), (.098, .012, .1095)]
        fita(m, "detalhe", [(x, y, z * s) for x, y, z in p], .020, .005, [(1, 0, 0)] * 3 + [(.94, -.34, 0), (.72, -.69, 0), (.3, -.95, 0), (-.3, -.95, 0), (-.72, -.69, 0), (-.94, -.34, 0)] + [(-1, 0, 0)] * 3)
    m.caixa("atlas", (.055, .020, .086), (0, .232, 0), ch=.007, seg=1, cor=ESCURO)  # pega que junta as alças


@produto((.28, .38, .18), 700, alcance=.07)
def mochila_esportiva(m):
    e = 3.2
    saco(m, "pintura", [(0, .235, .105, e), (.012, .262, .125, e), (.10, .272, .132, e), (.22, .268, .126, e), (.29, .246, .112, e), (.335, .195, .085, 2.8), (.355, .12, .05, 2.5)], 14)
    # bolso grande da frente, em gota
    b = ret(.20, .165, .04, 0, .105, 3)
    recorte(m, "detalhe", b, .042, .052, .014)
    t = [(-.088, .165), (-.05, .186), (0, .192), (.05, .186), (.088, .165)]
    fita(m, "atlas", [(x, y - .018, .0925) for x, y in t], .005, .003, (0, 1, 0), cor=ESCURO)
    fita(m, "atlas", [(x * 1.27, .235 + .10 * (1 - (x / .09) ** 2) ** .5 * 1, .0665 - .016 * (1 - (x / .09) ** 2)) for x in (-.09, -.082, -.055, 0, .055, .082, .09)], .006, .004, (0, .5, .87), cor=ESCURO)
    recorte(m, "pintura", [(-.045, .06), (-.005, .06), (.045, .11), (.005, .11)], .002, .0935, 0, fundo=False)
    for s in (-1, 1):  # bolsinhos de tela
        bolha(m, "atlas", (.018, .062, .048), (s * .132, .072, 0), 8, 4, cor=ESCURO)
        fita(m, "detalhe", [(s * .055, .325, -.045), (s * .066, .30, -.080), (s * .078, .20, -.094), (s * .088, .10, -.084), (s * .10, .03, -.055)], [.030, .038, .036, .026, .018], .010)
    fita(m, "detalhe", curva([(-.032, .345, -.02), (-.028, .382, -.02), (.028, .382, -.02), (.032, .345, -.02)], .02, 2), .018, .006, (0, 0, 1))


@produto((.15, .06, .13))
def oculos_esportivo(m):
    def lente(u, v, r=1.0):
        a = (u - .5) * 2.5
        alto = .034 * (1 - .55 * abs(2 * u - 1) ** 2.6) * (1 - .30 * np.exp(-((u - .5) / .05) ** 2))
        return (.070 * r * np.sin(a) / .949, .052 - alto * (1 - v) - .004 * abs(2 * u - 1) ** 2, .052 * r * (np.cos(a) - .3) / .7)
    m.grade("detalhe", lente, 14, 2, lim=60)
    m.grade("atlas", lambda u, v: np.array(lente(1 - u, v, .985)), 14, 1, lim=60, cor=ESCURO)
    fita(m, "pintura", [np.array(lente(u, 1)) + [0, .001, 0] for u in np.linspace(0, 1, 13)], .008, .007, (0, 1, 0))
    for s in (-1, 1):
        fita(m, "pintura", [(s * .070, .049, .001), (s * .073, .049, -.02), (s * .072, .047, -.045), (s * .068, .034, -.066), (s * .064, .014, -.078)], [.011, .012, .009, .008, .007], .005, (0, 1, .0))
        fita(m, "atlas", [(s * .0722, .0455, -.044), (s * .0682, .033, -.066), (s * .0642, .004, -.081)], [.0095, .009, .009], .0062, (0, 1, 0), cor=BORRACHA)
    m.tubo("atlas", [(-.012, .020, .050), (-.006, .034, .047), (.006, .034, .047), (.012, .020, .050)], .003, 5, cor=BORRACHA)


@produto((.30, .55, .06))
def bandeira_torcida(m):
    m.torno("atlas", [(0, 0), (.028, 0), (.030, .004), (.026, .012), (.012, .018), (.009, .036)], (-.11, 0, 0), 14, cor=ESCURO, lim=45)
    m.torno("atlas", [(.0058, .02), (.0052, .53), (.0, .535)], (-.11, 0, 0), 8, cor="#D9B583", lim=50)
    bolha(m, "detalhe", (.010, .010, .010), (-.11, .54, 0), 8, 4)

    def pano(u, v):
        return (-.110 + .245 * u + .01 * v, .335 + .185 * v - .020 * u ** 1.4 + .006 * np.sin(u * 7), .019 * np.sin(u * 8.2 + .5 * v) * u ** .6)
    for k in range(5):  # cinco listras deitadas
        m.grade("detalhe" if k % 2 else "pintura", lambda u, v: pano(u, (k + v) / 5), 9, 1, lim=70)
        m.grade("detalhe" if k % 2 else "pintura", lambda u, v: pano(1 - u, (k + v) / 5), 9, 1, lim=70)
    m.torno("detalhe", [(.0085, .33), (.0085, .525)], (-.11, 0, 0), 8, lim=60)


@produto((.20, .12, .10))
def kit_ferramentas(m):
    m.moldura("pintura", (.20, .062), (.180, .044), .036, (0, 0, .018), ch=.004, seg=1)
    m.caixa("atlas", (.186, .016, .05), base=(0, .002, .018), ch=0, cor=ESCURO)
    ini = len(m.pecas)  # tampa aberta pra trás
    recorte(m, "pintura", ret(.20, .078, .010, 0, .039, 2), .012, 0, .004)
    recorte(m, "atlas", ret(.178, .058, .006, 0, .039), .001, .0116, 0, fundo=False, cor=ESCURO)
    for i, (h, r) in enumerate(((.048, .0045), (.042, .0038), (.036, .0032))):  # chaves em L presas na tampa
        x = -.066 + i * .02
        m.tubo("atlas", [(x + .012, .062, .016), (x, .062, .016), (x, .062 - h, .016)], r, 5, cor=ACO)
    chave = [(.022, .0045), (.034, .012), (.036, .004), (.029, 0), (.036, -.004), (.034, -.012), (.022, -.0045), (-.03, -.0045), (-.038, 0), (-.03, .0045)]
    recorte(m, "atlas", [(.035 + x, .042 + y + x * .25) for x, y in chave], .005, .012, 0, fundo=False, cor=ACO)
    recorte(m, "detalhe", ret(.05, .008, .002, .034, .020), .002, .012, 0, fundo=False)
    move(m, ini, (0, .030, -.014), (-14, 0, 0))
    for i, x in enumerate((-.062, .0, .058)):  # cabos deitados na bandeja
        m.tubo("detalhe" if i != 1 else "atlas", [(x - .022, .030, .018), (x + .006, .030, .018)], .0085, 6, cor=None if i != 1 else GRAFITE)
        m.tubo("atlas", [(x + .006, .030, .018), (x + .026, .030, .018)], .0032, 5, cor=ACO)
    m.caixa("detalhe", (.03, .014, .006), (0, .026, .050), ch=0)


if __name__ == "__main__":
    rodar()
