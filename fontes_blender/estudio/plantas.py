"""Plantas da loja: cada espécie se reconhece pela forma da folha (fichas B1 a B4 do REFERENCIAS_VISUAIS.md).
Uso: /root/ferr/bl/bin/python fontes_blender/estudio/plantas.py [ids...]"""
import sys
import numpy as np
from base import Modelo, linear, INOX
from salao import suave, DECO, MOSTARDA, TOMATE

TERRA = "#4A3226"


def base_local(az, sobe):
    """Eixos de uma folha: comprimento (az em graus a partir do +Z, sobe em graus), largura e normal."""
    a, e = np.radians([az, sobe])
    c = np.array([np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)])
    l = np.array([np.cos(a), 0, -np.sin(a)])
    return c, l, np.cross(c, l)


def folha(m, pe, az, sobe, comp, larg, cai=30, dobra=12, forma=None, n=4, cor="#5F9E4B", ponta=None, colunas=(-1, 0, 1), torce=0, malhado=None):
    """Folha dobrada na nervura e curvada pra baixo, dos dois lados (nunca esfera).
    forma(t): meia largura de 0 a 1 ao longo do comprimento. cai: graus que ela verga até a ponta."""
    forma = forma or (lambda t: np.sin(np.pi * min(t * .92 + .06, 1)) ** .8)
    pe = np.array(pe, float)
    P, k = [], []
    p = pe.copy()
    ts = np.linspace(0, 1, n + 1)
    us = colunas
    for i, t in enumerate(ts):
        c, l, nn = base_local(az, sobe - cai * t)
        if i:
            p = p + c * comp / n
        g = np.radians(torce * t)
        l2, n2 = l * np.cos(g) + nn * np.sin(g), nn * np.cos(g) - l * np.sin(g)
        w = forma(t) * larg / 2
        for u in us:
            P.append(p + l2 * w * u + n2 * w * abs(u) * np.tan(np.radians(dobra)) * (1 if nn[1] > 0 else -1))
            k.append((t, u))
    k = np.array(k)
    a, b = linear(cor), linear(ponta or cor)
    def tinta(L):
        t, u = k[:, :1], np.abs(k[:, 1:])
        C = (a + (b - a) * t) * (.62 + .38 * np.minimum(t * 3, 1)) * (1.06 - .14 * (1 - u))
        return np.tile(malhado(C, k), (2, 1)) if malhado else np.tile(C, (2, 1))
    nu = len(us) - 1
    F = []
    for j in range(n):
        for i in range(nu):
            q = [j * (nu + 1) + i, j * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i]
            F.append(q)
            F.append([x + len(P) for x in q[::-1]])
    m.malha("atlas", P + P, F, cor=tinta, lim=85)


def terra(m, r, y):
    m.torno("atlas", [(r, y - .006), (r * .7, y + .002), (0, y + .006)], lados=14, cor=TERRA)
    g = np.random.default_rng(int(r * 1e4))
    for _ in range(6):
        a, q = g.uniform(0, 6.28), r * g.uniform(.3, .85)
        s = g.uniform(.006, .012) * (1 + r)
        m.caixa("atlas", (s * 1.4, s, s), (np.cos(a) * q, y + .004, np.sin(a) * q), ch=0, cor="#8A7462", rot=(g.uniform(0, 40), g.uniform(0, 180), 20))


def encaixa(m, tam):
    """Puxa a folhagem (e só ela) pra caber certinho na caixa do catálogo."""
    pts = np.concatenate([p["P"] for p in m.pecas if callable(p["cor"])])
    lo, hi = pts.min(0), pts.max(0)
    for p in m.pecas:
        if callable(p["cor"]) or p.get("vai"):
            P = p["P"]
            for e in (0, 2):  # escala em volta do caule pra cada lado
                f = np.where(P[:, e] > 0, tam[e] / 2 / max(hi[e], 1e-6), tam[e] / 2 / max(-lo[e], 1e-6))
                P[:, e] *= 1 + (f - 1) * np.clip((P[:, 1] - .24 * tam[1]) / (.14 * tam[1]), 0, 1)
            P[:, 1] = np.where(P[:, 1] > lo[1], lo[1] + (P[:, 1] - lo[1]) * (tam[1] - lo[1]) / (hi[1] - lo[1]), P[:, 1])


def haste(m, pts, r, cor, lados=5):
    p = m.tubo("atlas", pts, r, lados=lados, cor=cor)
    p["vai"] = True


def planta_mesa():
    """B1: manjericão na lata de tomate."""
    m = Modelo("planta_mesa", DECO + "planta_mesa.glb", {"pintura": ("#C8413B", 0.0, .35, None), "detalhe": ("#FFF1D6", 0.0, .5, None), "metal": INOX}, alcance=.10, sombra=.6)
    r = .064
    m.torno("pintura", [(r, .004), (r, .018), (r - .003, .021), (r, .024), (r, .034), (r - .003, .037), (r, .040), (r, .110), (r - .003, .113), (r, .116), (r, .126),
                        (r - .003, .129), (r, .132), (r, .146)], lados=20, lim=40)
    m.torno("detalhe", [(r + .0008, .044), (r + .0015, .046), (r + .0015, .104), (r + .0008, .106)], lados=20, lim=40)
    for y in (0, .144):
        m.torno("metal", [(r - .006, y + .001), (r + .003, y), (r + .004, y + .003), (r + .003, y + .006), (r - .005, y + .006)], lados=20, lim=50)
    # tomatinho pintado no rótulo
    for s in (1, -1):
        m.torno("atlas", [(.0, 0), (.021, .0005), (.018, .003), (0, .0045)], (0, .072, s * (r + .0005)), eixo="z", rot=None if s > 0 else (180, 0, 0), lados=12, cor=TOMATE)
        m.caixa("atlas", (.020, .007, .003), (0, .092, s * (r + .004)), ch=.002, seg=1, cor="#5E8F4A")
    m.cilindro("atlas", r - .006, .004, (0, .130, 0), lados=16, ch=0, cor=TERRA, tampas=(False, True))
    g = np.random.default_rng(7)
    colher = lambda t: [.10, .85, 1.0, .02][min(int(round(t * 3)), 3)]
    for i in range(7):
        a = i * 51.4 * 1.0 + g.uniform(-12, 12)
        ab = 0 if i == 0 else g.uniform(.3, 1)
        d = np.array([np.sin(np.radians(a)), 0, np.cos(np.radians(a))])
        h = .335 - .085 * ab ** 1.5
        pe, topo = d * .028 * ab + [0, .130, 0], d * .095 * ab + [0, h, 0]
        haste(m, [pe, (pe + topo) / 2 + [0, .012, 0], topo], [.0036, .003, .002], "#6E9A4A")
        for k, t in enumerate((.42, .72, 1.0)):
            p = pe + (topo - pe) * t + [0, .008, 0]
            for s in (0, 180):
                folha(m, p, a + 90 * (k % 2) + s + g.uniform(-15, 15), [22, 32, 48][k] + g.uniform(-8, 8), [.074, .066, .050][k] * g.uniform(.9, 1.12), [.056, .050, .036][k],
                      cai=70, dobra=-22, n=3, forma=colher, cor=["#3F7F3A", "#4F9142", "#79B350"][k], ponta=["#5A9A48", "#6FAE52", "#9CCB66"][k])
    encaixa(m, (.30, .37, .20))
    m.exportar()


def planta_flor():
    """B2: gerânio no vaso de barro, com as bolas de flor acima das folhas."""
    m = Modelo("planta_flor", DECO + "planta_flor.glb", {"pintura": ("#B9653F", 0.0, .75, None), "detalhe": ("#A5573A", 0.0, .75, None)}, alcance=.16, sombra=.58)
    m.torno("detalhe", [(0, .004), (.092, .002), (.112, .004), (.124, .024), (.119, .026), (.106, .012), (.08, .012)], lados=20, lim=45)
    m.torno("pintura", [(.076, .010), (.082, .012), (.106, .160), (.109, .163), (.122, .165), (.125, .170), (.127, .203), (.123, .210), (.114, .210), (.110, .204), (.106, .17)], lados=20, lim=45)
    terra(m, .108, .186)
    g = np.random.default_rng(3)
    def redonda(p, az, sobe, r, cor):
        """Folha de gerânio: disco ondulado em guarda-chuva, com o anel mais escuro."""
        c, l, nn = base_local(az, sobe)
        n = 10
        P, K = [p + nn * -.004], [0]
        for q, h in ((.55, .012), (1.0, 0)):
            for i in range(n):
                t = i * 2 * np.pi / n
                w = r * q * (1 + (.09 if i % 2 else -.04) * q)
                corte = .45 if i == n // 2 and q == 1 else 1  # entrada do cabinho
                P.append(p + c * np.cos(t) * w * corte + l * np.sin(t) * w * corte + nn * (h - .012 * (i % 2) * q - .010 * q))
                K.append(q)
        K = np.array(K)
        F = [[0, 1 + (i + 1) % n, 1 + i] for i in range(n)] + [[1 + i, 1 + (i + 1) % n, 1 + n + (i + 1) % n, 1 + n + i] for i in range(n)]
        nor = np.cross(P[F[0][1]] - P[0], P[F[0][2]] - P[0])
        if nor @ nn < 0:
            F = [f[::-1] for f in F]
        a, b = linear(cor), linear("#A9C97A")
        C = np.where(K[:, None] == .55, a * .62, np.where(K[:, None] == 0, a * 1.05, a * .75 + b * .25))
        m.malha("atlas", P + P, F + [[x + len(P) for x in f[::-1]] for f in F[:n]] + [[x + len(P) for x in f[::-1]] for f in F[n:]], cor=lambda L: np.tile(C, (2, 1)), lim=85)
    for i in range(13):
        az = i * 137.5
        q = .05 + .125 * np.sqrt((i + .5) / 13)
        d = np.array([np.sin(np.radians(az)), 0, np.cos(np.radians(az))])
        p = d * q * g.uniform(.92, 1.08) + [0, .385 - .62 * q + g.uniform(-.015, .015), 0]
        haste(m, [d * .03 + [0, .185, 0], d * q * .55 + [0, p[1] * .82, 0], p + [0, -.003, 0]], [.004, .003, .002], "#7FA85A", 4)
        redonda(p, az, 32 - 170 * q + 10 * g.uniform(-1, 1), g.uniform(.046, .058), ["#4C8A45", "#5B9A4C", "#417A40"][i % 3])
    vivas = [("#D9402F", "#F2705A"), ("#E4572E", "#F58B66"), ("#D9402F", "#F2705A"), ("#E88FA0", "#F8C4CC"), ("#D9402F", "#F2705A")]
    for i, (x, z, h) in enumerate([(0, .01, .475), (.105, .055, .430), (-.095, .075, .440), (.045, -.10, .445), (-.085, -.075, .415)]):
        haste(m, [(x * .3, .19, z * .3), (x * .7, .34, z * .7), (x, h - .01, z)], [.0042, .0036, .003], "#8AB062")
        c0 = np.array([x, h, z])
        for k in range(13):  # florzinhas viradas pra fora em volta da bola
            y = 1 - 1.55 * (k + .5) / 13
            t = k * 2.39996
            o = np.array([np.sqrt(max(1 - y * y, 0)) * np.cos(t), y, np.sqrt(max(1 - y * y, 0)) * np.sin(t)])
            u = np.cross(o, [0, 1, .01]); u /= np.linalg.norm(u)
            v = np.cross(o, u)
            q = c0 + o * .034
            P = [q + o * .001]
            for s in range(5):
                b = s * 2 * np.pi / 5 + k
                e = lambda an, rr, al: q + (u * np.cos(an) + v * np.sin(an)) * rr * 1.14 + o * al
                P += [e(b - .50, .016, .006), e(b, .021, .003), e(b + .50, .016, .006)]
            F = [[0, 1 + 3 * s, 2 + 3 * s, 3 + 3 * s] for s in range(5)]
            nor = np.cross(P[2] - P[1], P[3] - P[2])
            if nor @ o < 0:
                F = [f[::-1] for f in F]
            a, b = linear(vivas[i][0]), linear(vivas[i][1])
            C = np.array([a * .45] + [b if j % 3 == 1 else a for j in range(15)])
            m.malha("atlas", P, F, cor=lambda L, C=C: C, lim=30)
        m.torno("atlas", [(0, -.026), (.028, -.008), (.026, .018), (0, .030)], c0, lados=7, cor=vivas[i][0], tom=.55)["vai"] = True
    encaixa(m, (.42, .51, .40))
    m.exportar()


def planta_vaso():
    """B3: espada-de-são-jorge num cachepô com pés de madeira."""
    m = Modelo("planta_vaso", DECO + "planta_vaso.glb", {"pintura": ("#F1E4CE", 0.0, .55, "cimento"), "madeira": ("#A9693F", 0.0, .5, "madeira_media")}, sombra=.58)
    m.torno("pintura", [(0, .120), (.150, .120), (.166, .126), (.172, .140), (.180, .385), (.177, .397), (.170, .400), (.163, .396), (.162, .36)], lados=24, lim=45)
    terra(m, .164, .376)
    for k in range(4):
        a = np.radians(45 + 90 * k)
        c, s = np.sin(a), np.cos(a)
        m.tubo("madeira", [(c * .207, 0, s * .207), (c * .196, .345, s * .196)], [.0125, .0165], lados=8, veio="y")
    for g in (45, -45):
        m.caixa("madeira", (.40, .026, .028), (0, .106 + (.002 if g > 0 else 0), 0), ch=.004, seg=1, rot=(0, g, 0))
    g = np.random.default_rng(11)
    lanca = lambda t: np.interp(t, [0, .25, .6, .85, 1], [.62, .95, 1.0, .62, .02])
    escuro, borda = linear("#2F5B3C"), linear("#D9C46A")
    def faixas(C, k):
        t, u = k[:, 0], np.abs(k[:, 1])
        n = np.round(t * 9)
        C = np.where((n % 2 == 1)[:, None] & (u < .9)[:, None], C * .25 + escuro * .55, C)
        return np.where((u > .9)[:, None], borda * (.75 + .25 * t[:, None]), C)
    for i in range(13):
        az = i * 137.5 + g.uniform(-10, 10)
        q = .012 + .10 * np.sqrt(i / 13)
        d = np.array([np.sin(np.radians(az)), 0, np.cos(np.radians(az))])
        comp = [.675, .60, .64, .55, .50, .60, .46, .53, .42, .50, .40, .47, .42][i]
        folha(m, d * q + [0, .372, 0], az + g.uniform(-25, 25), 88 - 26 * (i / 13) - g.uniform(0, 3), comp, g.uniform(.062, .082), cai=3 + 8 * (i / 13), dobra=26, forma=lanca, n=9, colunas=(-1, -.80, 0, .80, 1),
              cor=["#5C9460", "#6BA368", "#548B5C"][i % 3], ponta="#8DB878", torce=g.uniform(-28, 28), malhado=faixas)
    encaixa(m, (.63, 1.05, .46))
    m.exportar()


def planta_grande():
    """B4: costela-de-adão. Folhas enormes recortadas de verdade, em talos compridos."""
    m = Modelo("planta_grande", DECO + "planta_grande.glb", {"pintura": ("#E4572E", 0.0, .5, None), "detalhe": ("#FFF1D6", 0.0, .5, None)}, sombra=.58)
    m.torno("pintura", [(0, .004), (.150, .002), (.160, .010), (.200, .335), (.212, .340), (.216, .350), (.216, .374), (.209, .382), (.199, .380), (.194, .35)], lados=24, lim=45)
    m.torno("detalhe", [(.1775, .150), (.1805, .152), (.1885, .216), (.1865, .218)], lados=24, lim=45)
    terra(m, .196, .356)
    m.tubo("atlas", [(0, .34, 0), (.004, .75, 0), (0, 1.08, 0)], [.026, .025, .020], lados=7, cor="#7A5A3E")
    g = np.random.default_rng(5)
    def costela(p, az, sobe, comp, cor):
        larg = comp * 1.02
        meia = lambda t: larg / 2 * np.interp(t, [0, .12, .3, .55, .8, .95, 1], [.62, .92, 1.0, .88, .55, .20, .03])
        def pt(t, w, eixo_t=None):
            """t ao longo da nervura, w de -1 a 1: já curvada (a ponta e as beiradas caem)."""
            c, l, nn = base_local(az, sobe)
            s = t * comp
            x = w * meia(t if eixo_t is None else eixo_t)
            y = -comp * .30 * t ** 2 - abs(w) ** 1.6 * comp * .13 + .02 * comp * abs(w)
            return p + c * s + l * x + nn * y
        P, F, K = [], [], []
        def v(q, k):
            P.append(q); K.append(k); return len(P) - 1
        ns = 5
        for s in (-1, 1):
            tt = np.linspace(0, 1, ns + 1)
            eixo = [v(pt(t, 0), 1.0) for t in tt]
            meio = [v(pt(min(max(t, .0), .97) - .02, s * .42, max(t, .02)), .8) for t in tt]
            # orelha de trás do coração
            o = v(pt(-.10, s * .50, .05), .75)
            fs = [[eixo[0], meio[0], o]]
            for i in range(ns):
                fs.append([eixo[i], eixo[i + 1], meio[i + 1], meio[i]])
                a, b = tt[i], tt[i + 1]
                v0 = .16 if i else -.10  # vão entre os dedos da folha
                m0, m1 = a + (b - a) * v0, b - (b - a) * .10
                im = [v(pt(q - .02, s * .42, max(q, .02)), .8) for q in (m0, m1)]
                fora = [v(pt(q + av, s * w, max(q, .03)), .62) for q, av, w in ((m0 + .01, .015, .86), ((m0 + m1) / 2 + .02, .055, 1.0), (m1, .075, .90))]
                fs.append([im[0], im[1], fora[2], fora[1], fora[0]])
            for f in fs:
                F.append(f if s < 0 else f[::-1])
        c, l, nn = base_local(az, sobe)
        k0 = np.cross(P[F[1][1]] - P[F[1][0]], P[F[1][2]] - P[F[1][0]])
        if k0 @ nn < 0:
            F = [f[::-1] for f in F]
        a, b = linear(cor), linear("#A7CE6E")
        K = np.array(K)[:, None]
        C = np.where(K == 1, a * .55 + b * .45, a * (.55 + .72 * (1 - K) + .25))
        m.malha("atlas", P + P, F + [[x + len(P) for x in f[::-1]] for f in F], cor=lambda L: np.concatenate([C, C * .72]), lim=85)
    # (azimute, raio, altura, tamanho)
    for i, (az, r, h, t) in enumerate([(10, .10, 1.24, .42), (128, .15, 1.16, .38), (250, .14, 1.12, .40), (60, .24, 1.02, .40), (190, .20, .98, .36), (312, .24, .97, .40), (95, .29, .80, .36),
                                       (268, .30, .78, .37), (15, .24, .76, .36), (155, .25, .72, .30), (222, .26, .66, .30)]):
        d = np.array([np.sin(np.radians(az)), 0, np.cos(np.radians(az))])
        p = d * r + [0, h, 0]
        haste(m, suave([d * .05 + [0, .35, 0], d * r * .45 + [0, .35 + (h - .35) * .62, 0], p], 3), .0085, "#6FA052", 5)
        costela(p, az + g.uniform(-8, 8), 14 - 12 * (1.25 - h) + g.uniform(-6, 6) + (18 if i == 0 else 0), t, ["#3D7F46", "#4C9150", "#357040"][i % 3] if i else "#7DB85A")
    encaixa(m, (1.01, 1.45, .74))
    m.exportar()


TODOS = [planta_mesa, planta_flor, planta_vaso, planta_grande]
if __name__ == "__main__":
    for f in TODOS:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
