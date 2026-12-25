"""Bolas da loja de artigos esportivos. Cada gomo é uma peça: a normal quebra na divisa e a costura aparece sem textura.
Uso: python fontes_blender/esportes/bolas.py [ids...]"""
from acessorios import produto, rodar, np, giro, fita, bolha, CLARO, ESCURO
OURO = (1 + 5 ** .5) / 2
FUNDO = .982  # a divisa dos gomos fica um pouco mais funda que o meio


def uni(p):
    p = np.array(p, float)
    return p / np.linalg.norm(p, axis=-1, keepdims=True)


def icosaedro():
    V = uni([(s, t * OURO, 0) for s in (-1, 1) for t in (-1, 1)] + [(0, s, t * OURO) for s in (-1, 1) for t in (-1, 1)] + [(t * OURO, 0, s) for s in (-1, 1) for t in (-1, 1)])
    d = 2 / np.sqrt(1 + OURO ** 2) * 1.01
    viz = lambda a, b: a != b and np.linalg.norm(V[a] - V[b]) < d
    F = []
    for a in range(12):
        for b in range(a + 1, 12):
            for c in range(b + 1, 12):
                if viz(a, b) and viz(b, c) and viz(a, c):
                    F.append((a, b, c) if np.cross(V[b] - V[a], V[c] - V[a]) @ V[a] > 0 else (a, c, b))
    return V, F


def gomo(m, comp, borda, r, meio=None, cheio=1.0, **kw):
    """Gomo em leque: borda na esfera (anti-horária vista de fora), meio estufado."""
    borda = uni(borda)
    c = uni(borda.sum(0)) if meio is None else uni(meio)
    n = len(borda)
    if np.cross(borda[0] - c, borda[1] - c) @ c < 0:
        borda = borda[::-1]
    m.malha(comp, np.r_[borda * r * FUNDO, [c * r * cheio]], [(i, (i + 1) % n, n) for i in range(n)], pos=(0, r, 0), lim=60,
            cor=lambda L: np.where(np.arange(len(L))[:, None] == n, 1.0, .80) * np.ones(3), **kw)


def costura(m, pts, r, larg=.0016):
    """Linha fina na divisa de dois gomos da mesma cor."""
    p = uni(pts)
    P = [q * r * FUNDO + lado * larg / 2 * s + q * .0009 for i, q in enumerate(p) for lado in [uni(np.cross(q, p[min(i + 1, len(p) - 1)] - p[max(i - 1, 0)]))] for s in (1, -1)]
    m.malha("atlas", P, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(len(p) - 1)], pos=(0, r, 0), cor="#9A9DA3", faz_sombra=False)


def redondo(m, raios=(1, 1, 1), forca=.6):
    """Puxa as normais pra bola perfeita, deixando só um restinho da quebra dos gomos."""
    T = np.concatenate([p["P"] for p in m.pecas])
    c = (T.max(0) + T.min(0)) / 2
    velha = m._normais

    def nova(P, F, lim):
        n, N = velha(P, F, lim)
        return n, uni(uni((P[F] - c) / np.square(raios)) * forca + N * (1 - forca))
    m._normais = nova


def leque(v, pts):
    """Ordena direções em volta de v."""
    x = uni(np.cross(v, [.3, .8, .5])); y = np.cross(v, x)
    return sorted(pts, key=lambda p: np.arctan2(p @ y, p @ x))


@produto((.21, .21, .21), 500, alcance=.12)
def bola_campo(m):
    """Doze cata-ventos de cinco pás: desenho próprio."""
    V, F = icosaedro()
    G = uni([V[list(f)].sum(0) for f in F])

    def roda(p, v, graus):  # gira p em volta de v
        a = np.radians(graus)
        return p * np.cos(a) + np.cross(v, p) * np.sin(a) + v * (v @ p) * (1 - np.cos(a))
    ponta = lambda a, b: roda(uni(V[a] * .60 + V[b] * .40), V[a], 14)
    vale = lambda a, f: uni(V[a] * .74 + G[f] * .26)
    meia = lambda a, b: roda(uni(V[a] * .80 + V[b] * .20), V[a], 1)
    r = .105
    for a in range(12):
        viz = [b for b in range(12) if b != a and np.linalg.norm(V[a] - V[b]) < 1.1]
        fs = [f for f in range(20) if a in F[f]]
        gomo(m, "detalhe", leque(V[a], [ponta(a, b) for b in viz] + [vale(a, f) for f in fs]), r, V[a])
    for f, (a, b, c) in enumerate(F):
        borda = []
        for p, q in ((a, b), (b, c), (c, a)):
            borda += [vale(p, f), ponta(p, q), uni(V[p] + V[q]), ponta(q, p)]
        gomo(m, "pintura", borda, r, G[f])
        for p, q in ((a, b), (b, c), (c, a)):
            if p < q:
                costura(m, [ponta(p, q), V[p] + V[q], ponta(q, p)], r)
    redondo(m)


@produto((.19, .19, .19), 500, alcance=.12)
def bola_futsal(m):
    V, F = icosaedro()
    c = lambda a, b: uni(V[a] * 2 + V[b])
    r = .095
    for a in range(12):
        viz = leque(V[a], [V[b] for b in range(12) if b != a and np.linalg.norm(V[a] - V[b]) < 1.1])
        q = [uni(V[a] * 2 + v) for v in viz]
        gomo(m, "detalhe", [p for i in range(5) for p in (q[i], uni(q[i] + q[(i + 1) % 5]))], r, V[a])
    for a, b, d in F:
        q = [c(a, b), c(b, a), c(b, d), c(d, b), c(d, a), c(a, d)]
        gomo(m, "pintura", [p for i in range(6) for p in (q[i], uni(q[i] + q[(i + 1) % 6]))], r)
        for i, (p, k) in enumerate(((a, b), (b, d), (d, a))):
            if p < k:
                costura(m, [q[2 * i], V[p] + V[k], q[2 * i + 1]], r)
    redondo(m)


@produto((.23, .23, .23), 500, alcance=.12)
def bola_basquete(m):
    """Esfera com polos nos lados: os sulcos são fileiras finas da própria malha, que ondulam como na bola de verdade."""
    r, f = .115, 2.2
    lon = [k * 90 + d for k in range(4) for d in (-f, f, 24, 45, 66)]
    lat = [-90, -66, -42 - f, -42 + f, -21, 0, 21, 42 - f, 42 + f, 66, 90]
    n = len(lon)

    def p(i, j):
        t, a = np.radians(lon[i % n]), lat[j]
        a = np.radians(a + 13 * np.cos(2 * t) * np.sign(a) * np.interp(abs(a), [0, 42, 90], [0, 1, 0]))
        return np.array([np.sin(a), np.cos(a) * np.cos(t), np.cos(a) * np.sin(t)]) * r
    P = [p(i, j) for j in range(len(lat)) for i in range(n)]
    G = {"pintura": [], "atlas": []}
    for j in range(len(lat) - 1):
        for i in range(n):
            q = [j * n + i, (j + 1) * n + i, (j + 1) * n + (i + 1) % n, j * n + (i + 1) % n]
            q = q[1:] if j == 0 else ([q[0], q[1], q[3]] if j == len(lat) - 2 else q)
            G["atlas" if i % 5 == 0 or j in (2, 7) else "pintura"].append(q[::-1])
    for comp, F in G.items():
        usa = sorted({v for q in F for v in q}); novo = {v: k for k, v in enumerate(usa)}
        m.malha(comp, [P[v] for v in usa], [[novo[v] for v in q] for q in F], pos=(0, r, 0), lim=60, cor=ESCURO if comp == "atlas" else None)
    for q in m.pecas:
        q["P"] = (q["P"] - [0, r, 0]) @ GIRO.T + [0, r, 0]
    redondo(m, forca=.92)


a, b = np.radians([25, 20])
GIRO = np.array([[np.cos(b), -np.sin(b), 0], [np.sin(b), np.cos(b), 0], [0, 0, 1]]) @ np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])


@produto((.20, .20, .20), 500, alcance=.12)
def bola_volei(m):
    """Seis faces de três tiras, cada face cruzada com a vizinha."""
    r = .10
    for e in range(3):
        for s in (-1, 1):
            u, v = np.eye(3)[(e + 1) % 3], np.eye(3)[(e + 2) % 3]
            for k in range(3):
                def f(a, b, k=k):
                    x, y = np.tan((a * 2 - 1) * np.pi / 4), np.tan(((k + b) / 3 * 2 - 1) * np.pi / 4)
                    borda = max(abs(a * 2 - 1), abs(b * 2 - 1)) > .99
                    return uni(np.eye(3)[e] * s + u * x * s + v * y) * r * (FUNDO if borda else 1)
                m.grade("detalhe" if k == 1 else "pintura", f, 6, 2, pos=(0, r, 0), lim=60, tom=(.86, 1, 1)[k])
    for q in m.pecas:
        q["P"] = (q["P"] - [0, r, 0]) @ GIRO.T + [0, r, 0]
    redondo(m)


@produto((.27, .16, .16), 650, alcance=.06, sombra=.15)
def bola_futebol_americano(m):
    """Deitada de lado, com o cadarço meio virado pra quem olha: quatro gomos, costura entre eles e as duas faixas."""
    R, L, VIRA = .08, .135, 38
    raio = lambda x: R * max(1 - abs(x / L) ** 2.15, 0) ** .72
    marca = [-1, -.94, -.76, -.70, -.50, -.18, .18, .50, .70, .76, .94, 1]
    sulco = 3.0  # graus de cada lado da costura
    voltas = sorted(a % 360 for k in range(4) for a in (k * 90 - sulco, k * 90 + sulco, k * 90 + 26, k * 90 + 45, k * 90 + 64))
    P = lambda x, a, e=0: np.array([x * L, 0, 0]) + np.array([0, np.cos(np.radians(a)), np.sin(np.radians(a))]) * (raio(x * L) + e)
    n = len(voltas)
    F = {"pintura": [], "detalhe": [], "atlas": []}
    for i in range(len(marca) - 1):
        faixa = abs(marca[i] + marca[i + 1]) / 2
        for k in range(n):
            a, b = voltas[k], voltas[(k + 1) % n]
            costura_ = min(a % 90, 90 - a % 90) < 4 and min(b % 90, 90 - b % 90) < 4
            comp = "detalhe" if .70 < faixa < .76 else "atlas" if costura_ else "pintura"
            q = [P(marca[i], a), P(marca[i], b), P(marca[i + 1], b), P(marca[i + 1], a)]
            q = q[1:] if i == 0 else q[:3] if i == len(marca) - 2 else q
            F[comp].append(q)
    for comp, Q in F.items():
        V, T = [], []
        for q in Q:
            T.append(tuple(range(len(V), len(V) + len(q)))); V += q
        V = np.array(V)
        _, uni_, inv = np.unique(V.round(6), axis=0, return_index=True, return_inverse=True)
        m.malha(comp, V[uni_], [tuple(inv.ravel()[list(t)]) for t in T], lim=60, cor="#5E3A26" if comp == "atlas" else None)
    topo = lambda x, e: P(x / L, 45, e)
    lado = np.array([0, -np.sin(np.radians(45)), np.cos(np.radians(45))])
    fora = np.array([0, np.cos(np.radians(45)), np.sin(np.radians(45))])
    fita(m, "atlas", [topo(x, .0015) for x in (-.050, -.025, 0, .025, .050)], .008, .005, lado, cor=CLARO)
    for x in np.linspace(-.042, .042, 6):  # cadarço
        fita(m, "atlas", [topo(x, -.001) + lado * -.019, topo(x, .004) + lado * -.009, topo(x, .004) + lado * .009, topo(x, -.001) + lado * .019], .006, .004, (1, 0, 0), cor=CLARO)
    g = giro(-(45 - VIRA), 0, 0)
    for p in m.pecas:
        p["P"] = p["P"] @ g.T + [0, R, 0]
    redondo(m, (L * 1.25, R, R), .8)


@produto((.075, .24, .075), 500, alcance=.06)
def tubo_bolas_tenis(m):
    R = .036
    m.torno("pintura", [(0, 0), (R, 0), (R + .0015, .002), (R + .0015, .014), (R - .002, .015)], lados=12, lim=40)
    m.torno("pintura", [(R - .002, .222), (R + .0015, .223), (R + .0015, .238), (R, .240), (0, .240)], lados=12, lim=40)
    # o tubo transparente vira uma meia-casca clara atrás e dois brilhos na frente
    t = np.radians(np.linspace(172, 368, 9))
    for s, r in ((1, R), (-1, R - .0015)):
        P = [(r * np.cos(a), y, r * np.sin(a)) for y in (.012, .224) for a in t]
        m.malha("atlas", P, [(i, i + 9, i + 10, i + 1)[::s] for i in range(8)], cor="#DCE8EA", lim=60)
    for k in range(3):
        y = .048 + k * .0685
        bolha(m, "atlas", (.0335, .0335, .0335), (0, y, .001), 10, 5, (20 + 40 * k, 30, 50 * k), cor="#CFE04A")
        c, s = np.cos, np.sin
        p = [(.0340 * np.array([s(a), .55 * c(2 * a) * .8, c(a)]) / np.linalg.norm([s(a), .44 * c(2 * a), c(a)])) + [0, y, .001] for a in np.radians(np.linspace(-80, 80, 6))]
        P = [q + [0, d, 0] for q in p for d in (-.0016, .0016)]
        m.malha("atlas", P, [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) for i in range(5)], cor=CLARO, lim=60)
    t = np.radians(np.linspace(20, 160, 7))
    P = [((R + .001) * np.cos(a), y, (R + .001) * np.sin(a)) for y in (.066, .100) for a in t]
    m.malha("detalhe", P, [(i, i + 7, i + 8, i + 1) for i in range(6)], lim=60)


if __name__ == "__main__":
    rodar()
