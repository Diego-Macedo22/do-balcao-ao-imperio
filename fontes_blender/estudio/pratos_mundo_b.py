"""Cozinhas do Mundo, lote B (GASTRONOMIA.md, seção 4): chef, frituras, discos e doces.
Mesmas regras de pratos.py: um material só (`_atlas`), cor por vértice, pivô no centro da base, frente em +Z.
Uso (Blender como módulo): python fontes_blender/estudio/pratos_mundo_b.py [i/n | ids...]
Os ícones destes modelos saem de icones_mundo_b.py."""
import sys
import numpy as np
import pratos
from base import linear, giro, BVHTree
from pratos import suave, mistura, Junta, bola, alinha, Domo, ajusta, LOUCA, LOUCA_DENTRO, LOUCA_FUNDA, TOMATE

PETROLEO, MOSTARDA, SALVIA = "#2F6F7E", "#E0A02C", "#7FA287"
LUZ = "#FFF3DC"            # brilho pintado das coisas molhadas
LUZ_DO_JOGO, PASTA = True, None     # icones_mundo_b.py desliga a compensação e grava em pasta temporária
ESTADOS = ("cru", "pronto", "queimado")
CARVAO = ("#2C211D", "#46362D", "#1A1412")
pi2 = 2 * np.pi


def doma(c):
    """A luz do jogo clareia muito: cor clara desce um pouco pra não virar branco (nem o dourado virar limão)."""
    c = np.asarray(c, float)
    k = c.max(-1, keepdims=True)
    return c * (1 - .44 * suave(.10, .75, k))


def comida(id, **kw):
    """pratos.comida com a cor domada na hora de exportar. A louça fica igual à dos outros pratos (m.louca)."""
    m = pratos.comida(id, **kw)
    if PASTA:
        m.caminho = type(m.caminho)(PASTA + id + ".glb")
    m.louca, grava = {LOUCA, LOUCA_DENTRO, LOUCA_FUNDA}, m.exportar

    def exportar(ver=True):
        for p in m.pecas:
            c = p["cor"]
            if not LUZ_DO_JOGO or m.louca is None or p.get("fixa") or (isinstance(c, str) and c in m.louca):
                continue
            p["cor"] = (lambda L, c=c: doma(c(L))) if callable(c) else (lambda L, c=linear(c): np.tile(doma(c), (len(L), 1)))
        return grava(ver)
    m.exportar = exportar
    return m


# --- formas soltas (pontos, faces) -------------------------------------------------------------
def convexo(P, F):
    """Vira cada face pra fora (peça convexa)."""
    P = np.array(P, float)
    c = P.mean(0)
    sai = []
    for f in F:
        n = np.cross(P[f[1]] - P[f[0]], P[f[2]] - P[f[0]])
        sai.append(tuple(f) if n @ (P[list(f)].mean(0) - c) > 0 else tuple(f)[::-1])
    return P, sai


def por_fora(P, F):
    """Peça fechada qualquer: confere o sentido pelo volume."""
    P = np.array(P, float)
    c, v = P.mean(0), 0.0
    for f in F:
        for k in range(1, len(f) - 1):
            v += (P[f[0]] - c) @ np.cross(P[f[k]] - c, P[f[k + 1]] - c)
    return P, [tuple(f) for f in F] if v > 0 else [tuple(f)[::-1] for f in F]


def bloco(w, h, d, ch=.0, r=None, torto=.0):
    """Cubo chanfrado (44 triângulos) ou seco (12, ch=0), com os cantos meio tortos."""
    S = [(a, b, c) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
    q = np.ones((8, 3)) if r is None else 1 + r.uniform(-torto, torto, (8, 3))
    M = np.array([w, h, d]) / 2
    quad = lambda e: [i for i in sorted(range(8), key=lambda i: np.arctan2(S[i][(e[0] + 2) % 3], S[i][(e[0] + 1) % 3])) if S[i][e[0]] == e[1]]
    lados = [(a, s) for a in range(3) for s in (-1, 1)]
    if ch <= 0:
        return convexo(np.array(S) * M * q, [quad(e) for e in lados])
    P = [np.array(S[i]) * (M * q[i] - ch * (np.arange(3) != a)) for i in range(8) for a in range(3)]
    F = [[i * 3 + e[0] for i in quad(e)] for e in lados] + [[i * 3, i * 3 + 1, i * 3 + 2] for i in range(8)]
    for i in range(8):
        for e in range(3):
            if S[i][e] < 0:
                j, (a, b) = i + (4, 2, 1)[e], [k for k in range(3) if k != e]
                F.append([i * 3 + a, j * 3 + a, j * 3 + b, i * 3 + b])
    return convexo(P, F)


def gira(perfil, nl=16, raio=None):
    """Torno solto: perfil (raio, altura) de baixo pra cima. raio(t): recorte da volta (gomos)."""
    P, an = [], []
    for r, y in perfil:
        if r <= 1e-6:
            an.append([len(P)]); P.append((0, y, 0))
        else:
            an.append(list(range(len(P), len(P) + nl)))
            for t in np.arange(nl) * pi2 / nl:
                k = r * (raio(t) if raio else 1)
                P.append((k * np.cos(t), y, k * np.sin(t)))
    F = []
    for A, B in zip(an, an[1:]):
        for i in range(nl):
            j = (i + 1) % nl
            q = [A[i % len(A)], B[i % len(B)], B[j % len(B)], A[j % len(A)]]
            q = [v for k, v in enumerate(q) if v not in q[:k]]
            if len(q) > 2:
                F.append(tuple(q))
    return np.array(P), F


def fio(pts, r, lados=3, achata=1.0, afina=.6, vira=0.0):
    """Canudinho fechado por um caminho: lasca, tira, talo."""
    p = [np.array(q, float) for q in pts]
    n = len(p)
    r = list(np.full(n, r) if np.isscalar(r) else r)
    if afina is not None:
        r[0] *= afina; r[-1] *= afina
    P = []
    for i in range(n):
        T = p[min(i + 1, n - 1)] - p[max(i - 1, 0)]
        T /= np.linalg.norm(T)
        B = np.cross(T, [0, 1.0, 0] if abs(T[1]) < .9 else [1.0, 0, 0]); B /= np.linalg.norm(B)
        N = np.cross(B, T)
        P += [p[i] + r[i] * (np.cos(a) * N * achata + np.sin(a) * B) for a in np.arange(lados) * pi2 / lados + vira]
    F = [(k * lados + i, k * lados + (i + 1) % lados, (k + 1) * lados + (i + 1) % lados, (k + 1) * lados + i) for k in range(n - 1) for i in range(lados)]
    F += [tuple(range(lados))[::-1], tuple(range((n - 1) * lados, n * lados))]
    return por_fora(P, F)


def disco(forma, alt, cor, lado, nl=30, aneis=(.96, .84, .62, .34), pe=.96):
    """Pão chato, panqueca, camada: contorno forma(t) e altura alt(x, z, rho). Cor em cima e nas laterais."""
    ts = np.arange(nl) * pi2 / nl
    B = np.array([forma(t) for t in ts], float)
    P, C = [], []
    for x, z in B * pe:
        P.append((x, 0, z)); C.append(linear(lado) * .85)
    for x, z in B:
        P.append((x, alt(x, z, 1) * .5, z)); C.append(linear(lado))
    for q in aneis:
        for x, z in B * q:
            y = alt(x, z, q); P.append((x, y, z)); C.append(cor(x, z, q, y))
    y = alt(0, 0, 0); P.append((0, y, 0)); C.append(cor(0, 0, 0, y))
    k = len(aneis) + 2
    F = [(a * nl + (i + 1) % nl, a * nl + i, (a + 1) * nl + i, (a + 1) * nl + (i + 1) % nl) for a in range(k - 1) for i in range(nl)]
    F += [((k - 1) * nl + (i + 1) % nl, (k - 1) * nl + i, len(P) - 1) for i in range(nl)] + [tuple(range(nl))]
    P, F = por_fora(P, F)
    return P, F, np.array(C)


def redemoinho(w, h, d, c1, c2, nl=24, aneis=(1, .95, .84, .68, .5, .3, .14), amp=.12, bracos=2, torce=5.0, seed=1, y0=0.0, irreg=.05, q=.6):
    """Colherada cremosa: montinho com sulcos em espiral; claro na crista, escuro no fundo."""
    dm = Domo(w, h, d, p=2.0, q=q, seed=seed, y0=y0, irreg=irreg)
    P, F = dm.malha(nl, aneis)
    P = np.array(P); C = []
    for i in range(len(P)):
        rho = aneis[i // nl] if i < len(aneis) * nl else 0
        t = (i % nl) * pi2 / nl
        s = np.cos(bracos * t + torce * rho * 2) * (1 if rho else 1)
        k = 0 if rho >= 1 else suave(1.0, .8, rho)
        P[i, 1] += amp * h * s * k * (1 if rho else .5)
        C.append(mistura(c2, c1, .5 + .5 * s * k - (.35 if rho > .97 else 0)))
    return P, F, np.clip(np.array(C), 0, 1), dm


# --- onde pousar as coisas -----------------------------------------------------------------------
def pele(m):
    """Árvore de colisão do que já foi modelado."""
    V, F, n = [], [], 0
    for p in m.pecas:
        V += [tuple(v) for v in p["P"]]; F += (p["F"] + n).tolist(); n += len(p["P"])
    return BVHTree.FromPolygons(V, F)


def pousa(arv, a, b, eixo="y", s=1):
    """Ponto da pele visto de cima (y), de frente (z) ou de lado (x)."""
    o = {"y": (a, 5 * s, b), "z": (a, b, 5 * s), "x": (5 * s, b, a)}[eixo]
    d = {"y": (0, -s, 0), "z": (0, 0, -s), "x": (-s, 0, 0)}[eixo]
    q, n, *_ = arv.ray_cast(o, d)
    return (None, None) if q is None else (np.array(q), np.array(n))


def mancha(j, arv, a, b, r, dentro, fora=None, seed=0, eixo="y", s=1, n=9, sobe=.0005, estica=1.0, gira_=0.0):
    """Mancha de tostado colada na pele: borda irregular, miolo mais escuro."""
    g = np.random.default_rng(seed)
    q, nn = pousa(arv, a, b, eixo, s)
    if q is None:
        return
    P, C = [q + nn * sobe], [linear(dentro)]
    for i in range(n):
        t, k = i * pi2 / n, r * g.uniform(.78, 1.15)
        u, v = k * np.cos(t) * estica, k * np.sin(t)
        u, v = u * np.cos(gira_) - v * np.sin(gira_), u * np.sin(gira_) + v * np.cos(gira_)
        for f in (1, .75, .5, .25):
            q2, n2 = pousa(arv, a + u * f, b + v * f, eixo, s)
            if q2 is not None and np.linalg.norm(q2 - q) < r * 3 * max(estica, 1):
                break
        else:
            q2, n2 = q, nn
        P.append(q2 + n2 * sobe); C.append(linear(fora or dentro))
    P = np.array(P)
    F = [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)]
    f = sum(np.cross(P[b_] - P[a_], P[c] - P[a_]) for a_, b_, c in F)
    j.poe(P, F if f @ nn > 0 else [x[::-1] for x in F], np.array(C))


def brilho(m, arv, a, b, r, estica=2.4, gira_=.6, eixo="y", s=1, cor=LUZ):
    j = Junta()
    mancha(j, arv, a, b, r, cor, seed=3, eixo=eixo, s=s, n=8, sobe=.0006, estica=estica, gira_=gira_)
    if j.P:
        j.solta(m, faz_sombra=False)


def na_malha(P, F, n, r, filtro=None):
    """n lugares espalhados por igual na superfície: (ponto, normal)."""
    P = np.array(P, float)
    T = np.array([(f[0], f[k], f[k + 1]) for f in F for k in range(1, len(f) - 1)])
    N = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    A = np.linalg.norm(N, axis=1); N /= A[:, None] + 1e-15
    c = r.choice(len(T), n * 14, p=A / A.sum())
    u = r.random((len(c), 2)); u = np.where(u.sum(1, keepdims=True) > 1, 1 - u, u)
    Q = P[T[c, 0]] + u[:, :1] * (P[T[c, 1]] - P[T[c, 0]]) + u[:, 1:] * (P[T[c, 2]] - P[T[c, 0]])
    ok = np.ones(len(Q), bool) if filtro is None else np.array([filtro(q, k) for q, k in zip(Q, N[c])])
    Q, M = Q[ok], N[c][ok]
    if not len(Q):
        return []
    dist, sai, i = np.full(len(Q), 9.0), [], 0
    for _ in range(min(n, len(Q))):
        sai.append((Q[i], M[i])); dist = np.minimum(dist, np.linalg.norm(Q - Q[i], axis=1)); i = int(dist.argmax())
    return sai


def salpica(j, P, F, n, tam, cores, r, forma=(1.15, .5, .95), nl=4, na=1, filtro=None, afunda=.05):
    """Farelo, açúcar, tempero grudado na superfície."""
    for q, nn in na_malha(P, F, n, r, filtro):
        s = tam * r.uniform(.75, 1.25)
        A, B = bola(s * forma[0], s * forma[1], s * forma[2], nl, na)
        j.poe(A, B, cores[r.integers(len(cores))], q - nn * s * afunda, alinha(nn + r.normal(0, .12, 3), r.uniform(0, 6.28)))


def confeito(j, P, F, n, L, q, cores, r, filtro=None):
    """Granulado: bastõezinhos deitados na superfície."""
    for p, nn in na_malha(P, F, n, r, filtro):
        l, a = L * r.uniform(.8, 1.15) / 2, r.uniform(0, 6.28)
        A, B = fio([(-l, 0, 0), (l, 0, 0)], q, 4, 1, None, np.pi / 4)
        j.poe(A @ giro(0, 0, r.uniform(-8, 8)).T, B, cores[r.integers(len(cores))], p + nn * q * .55, alinha(nn + r.normal(0, .05, 3), a))


def altura(d, x, z):
    t = np.arctan2(z / d.d, x / d.w)
    rho = np.hypot(x / d.w, z / d.d) / d.borda(t)
    return d.y0 + d.h * max(1 - min(rho, 1) ** d.p, 0) ** d.q


def fios(j, d, n, comp, r_, cores, r, lados=3, achata=1.0, curvo=.25, ate=.95, segs=4, solta_=.0, pot=.5, vira=0.0, alto=.7, afina=.55):
    """Lascas deitadas por cima do montinho, acompanhando a curva."""
    for k, (rho, t) in enumerate(d.espalha(n, ate, int(r.integers(99)), pot)):
        c, g = d.ponto(rho, t), r.uniform(0, pi2)
        L, cv = comp * r.uniform(.75, 1.2), curvo * r.uniform(-1, 1)
        u, v = np.array([np.cos(g), np.sin(g)]), np.array([-np.sin(g), np.cos(g)])
        pts = []
        lev = r.uniform(0, solta_)
        for s in np.linspace(-1, 1, segs):
            x, z = np.array([c[0], c[2]]) + u * s * L / 2 + v * cv * (s * s - .5) * L
            pts.append((x, altura(d, x, z) + r_ * alto + lev * abs(s) + .15 * r_ * (k % 3), z))
        P, F = fio(pts, r_, lados, achata, afina, vira)
        P[:, 1] = np.maximum(P[:, 1], 0)
        j.poe(P, F, linear(cores[r.integers(len(cores))]) * r.uniform(.94, 1.06))


def cubos(j, d, n, tam, cores, r, ch=0, ate=.95, pot=.5, torto=.12, sobe=.25, tomba=.35):
    for rho, t in d.espalha(n, ate, int(r.integers(99)), pot):
        s = np.array(tam) * r.uniform(.85, 1.15, 3)
        P, F = bloco(*s, ch=ch, r=r, torto=torto)
        R = alinha(d.normal(rho, t) + r.normal(0, tomba, 3), r.uniform(0, 6.28))
        P = P @ R.T + d.ponto(rho, t) + [0, s[1] * sobe, 0]
        P[:, 1] = np.maximum(P[:, 1], 0)
        j.poe(P, F, cores[r.integers(len(cores))])


def folhinha(j, pos, R, s, cor, pontas=3):
    """Folha de coentro/salsa: três lóbulos numa plaquinha."""
    nn = 12
    P, C = [(0, s * .10, 0)], [linear(cor) * 1.3]
    for i in range(nn):
        t = pi2 * i / nn
        k = .66 + .34 * np.cos(pontas * t)
        P.append((s * k * np.sin(t), 0, s * k * np.cos(t))); C.append(linear(cor) * (1.1 if i % 2 else .9))
    j.poe(P, [(0, 1 + i, 1 + (i + 1) % nn) for i in range(nn)], np.array(C), pos, R, dois_lados=True)


def fatia(j, pts, esp, camadas, cor_lado, pos=(0, 0, 0), R=None, cor_baixo=None, quina=.92):
    """Rodela/fatia: contorno (x, z), lateral com quina macia e camadas de cor em cima [(escala, cor, dz)]."""
    q = np.array(pts, float)
    n = len(q)
    P = np.concatenate([np.c_[q[:, 0] * k, np.full(n, y), q[:, 1] * k] for k, y in ((quina, 0), (1, esp * .3), (1, esp * .72), (quina, esp))])
    F = [(a * n + (i + 1) % n, a * n + i, (a + 1) * n + i, (a + 1) * n + (i + 1) % n) for a in range(3) for i in range(n)]
    F += [tuple(range(n)), tuple(range(3 * n, 4 * n))[::-1]]
    P, F = por_fora(P, F)
    j.poe(P, F[:-2], cor_lado, pos, R)
    j.poe(P[:n], [f for f in [F[-2]]], cor_baixo or cor_lado, pos, R)
    j.poe(P[3 * n:], [tuple(i - 3 * n for i in F[-1])], camadas[0][1], pos, R)
    for k, (e, cor, dz) in enumerate(camadas[1:], 1):
        T = np.c_[q[:, 0] * e, np.full(n, esp + .0004 * k), q[:, 1] * e + dz]
        j.poe(T, [tuple(i - 3 * n for i in F[-1])], cor, pos, R)


def roda(rx, rz, n, irreg=0.0, seed=0):
    r = np.random.default_rng(seed)
    f = r.uniform(0, 6.28, 2)
    return [((1 + irreg * np.sin(2 * t + f[0]) + irreg * .7 * np.sin(3 * t + f[1])) * rx * np.cos(t), (1 + irreg * np.sin(2 * t + f[0]) + irreg * .7 * np.sin(3 * t + f[1])) * rz * np.sin(t)) for t in np.arange(n) * pi2 / n]


def ruido(x, z, k=1.0, f=(0, 1.3, 2.1)):
    return (np.sin(x * 61 * k + f[0] + z * 23 * k) + np.sin(z * 71 * k + f[1] - x * 31 * k) + np.sin((x + z) * 97 * k + f[2])) / 3


# ===== CHEF =====================================================================================
def couve_monte():
    m = comida("couve_monte", alcance=.012, sombra=.5)
    r = np.random.default_rng(2)
    d = Domo(.062, .0135, .052, p=2, q=.7, seed=4)
    j = Junta(); j.poe(*d.malha(16, (1, .85, .5)), "#1E5A22"); j.solta(m)
    j = Junta()
    fios(j, d, 26, .030, .0026, ["#2F7D2E", "#3F9638", "#256B28", "#63AE48"], r, 3, .45, .5, .98, 5, .004)
    j.solta(m, lim=50)
    ajusta(m, .07, .02, .06).exportar()


def paio_disco(j, pos=(0, 0, 0), R=None, r_=.018, e=.008, seed=0):
    fatia(j, roda(r_, r_ * .96, 14, .02, seed), e, [(1, "#B23A26", 0), (.86, "#C9503A", 0)], "#7A2417", pos, R)
    g = np.random.default_rng(seed + 5)
    RR = np.eye(3) if R is None else np.asarray(R)
    for k in range(7):
        a, q = k * 2.4 + g.uniform(-.3, .3), r_ * .70 * np.sqrt((k + .4) / 7)
        T = np.array([(q * np.cos(a) + x, 0, q * np.sin(a) + z) for x, z in roda(r_ * g.uniform(.10, .16), r_ * g.uniform(.09, .13), 5)])
        j.poe(T, [(4, 3, 2, 1, 0)], "#F0C4A4", np.array(pos) + RR @ [0, e + .0009, 0], R)


def paio_rodela():
    m = comida("paio_rodela", alcance=.015, sombra=.35)
    j = Junta(); paio_disco(j); j.solta(m, lim=45)
    ajusta(m, .036, .008, .036).exportar()


def carne_seca(j, pos=(0, 0, 0), R=None, t=(.030, .025, .028), seed=1):
    """Cubo desfiando: fibras na horizontal e um filete de gordura."""
    r = np.random.default_rng(seed)
    nx, ny = 5, 5
    P, F = bloco(*t, ch=.0035, r=r, torto=.06)
    C = [linear("#8E2F20") * (1.15 if p[1] > 0 else .85) for p in P]
    j.poe(P, F, np.array(C), pos, R)
    RR = np.eye(3) if R is None else np.asarray(R)
    M = np.array(t) / 2
    for k in range(7):        # fibras claras nas faces
        y = -M[1] * .72 + t[1] * .72 * k / 6
        for s, eixo in ((1, 0), (1, 2), (-1, 0), (-1, 2)):
            a = M[2 if eixo == 0 else 0] * r.uniform(.45, .78)
            c = r.uniform(-.12, .12) * M[0]
            f = lambda u, v: (np.array([s * (M[0] + .0002), v, u]) if eixo == 0 else np.array([u, v, s * (M[2] + .0002)]))
            e = .0008
            Q = np.array([f(c - a, y), f(c, y - e), f(c + a, y), f(c, y + e)])
            n = np.cross(Q[1] - Q[0], Q[2] - Q[0])
            j.poe(Q, [(0, 1, 2, 3) if n[eixo] * s > 0 else (3, 2, 1, 0)], "#C4664A" if k % 3 else "#E2B08C", pos, R)
    for x, z, g, l in ((-.2, .2, .4, .7), (.3, -.3, .2, .6), (-.1, -.45, .5, .5)):
        c, s_ = np.cos(g), np.sin(g)
        Q = [(x * M[0] + a * c * M[0] * l - b * s_ * .0012, M[1] + .0003, z * M[2] + a * s_ * M[0] * l + b * c * .0012) for a, b in ((-1, 0), (0, 1), (1, 0), (0, -1))]
        j.poe(Q, [(0, 1, 2, 3)], "#E2B08C", pos, R)


def carne_seca_cubo():
    m = comida("carne_seca_cubo", alcance=.015, sombra=.4)
    j = Junta(); carne_seca(j); j.solta(m, lim=50)
    ajusta(m, .03, .025, .028).exportar()


def feijao_preto_monte():
    m = comida("feijao_preto_monte", alcance=.02, sombra=.45)
    j = Junta()
    P, F = Domo(.114, .013, .099, p=5, q=.5, seed=3, irreg=.10).malha(22, (1, .93, .6))
    j.poe(P, F, [linear("#4A2A22") if k < 22 else linear("#2E1716") for k in range(len(P))])
    d = Domo(.094, .024, .080, p=2, q=.7, seed=3, y0=.004)
    r = np.random.default_rng(8)
    for rho, t in d.espalha(27, 1.0, 4):
        P, F = bola(.0098, .0060, .0066, 6, 2)
        P = np.array(P); P[:, 2] += .0022 * (P[:, 0] / .0100) ** 2 - .001
        c = linear(["#33201F", "#28181A", "#3F2826"][r.integers(3)])
        C = np.array([c * (1.9 if y > .004 else 1.15 if y > 0 else .8) for y in P[:, 1]])
        j.poe(P, F, C, d.ponto(rho, t), alinha(d.normal(rho, t) + r.normal(0, .15, 3), r.uniform(0, 6.28)))
    j.solta(m)
    j = Junta()
    for k, (x, z, rx, rz) in enumerate(((-.026, .014, 26, 20), (.028, .018, 24, -22), (.004, -.026, -26, 0))):
        paio_disco(j, (x, altura(d, x, z) + .0015, z), giro(rx, 0, rz), .0145, .0065, k)
    for k, (x, z, g) in enumerate(((.002, .012, 25), (-.026, -.018, 60), (.032, -.012, 10))):
        carne_seca(j, (x, altura(d, x, z) + .0055, z), giro(8, g, 6), (.020, .015, .017), k)
    j.solta(m, lim=45)
    ajusta(m, .116, .04, .10).exportar()


def laranja_meia_lua():
    m = comida("laranja_meia_lua", alcance=.015, sombra=.35)
    n, R, e = 16, .035, .008
    ts = np.linspace(0, np.pi, n)
    arco = lambda r, y, dz=0: [(r * np.cos(t), y, r * np.sin(t) + dz) for t in ts]
    j = Junta()
    # casca, bagaço claro e gomos
    P = arco(R * .965, 0) + arco(R, e * .25) + arco(R, e * .75) + arco(R * .965, e)
    F = [(a * n + i, (a + 1) * n + i, (a + 1) * n + i + 1, a * n + i + 1) for a in range(3) for i in range(n - 1)]
    F += [tuple(range(n)), tuple(range(3 * n, 4 * n))[::-1], (0, n, 2 * n, 3 * n, 4 * n - 1, 3 * n - 1, 2 * n - 1, n - 1)]
    P, F = por_fora(P, F)
    C = np.array([linear("#E8730E")] * n * 4)
    j.poe(P, F[:-3], C); j.poe(P, F[-3:], "#F2D29A")
    for s, y in ((1, e + .0005), (-1, None)):
        for k in range(5):
            a0, a1 = np.pi * (k + .10) / 5, np.pi * (k + .90) / 5
            am = (a0 + a1) / 2
            f = [(.0045 * np.cos(am), .0045 * np.sin(am))] + [(R * .84 * np.cos(a), R * .84 * np.sin(a)) for a in np.linspace(a0, a1, 4)]
            if s > 0:
                T = [(x, y, z + .0008) for x, z in f]
                c = [linear("#F6A83A")] + [linear("#EE8516")] * 4
                j.poe(T, [(4, 3, 2, 1, 0)], np.array(c))
    # corte reto de frente: gomos como dois riscos laranja
    for x0, x1 in ((-.029, -.0025), (.0025, .029)):
        j.poe([(x0, .0018, -.0003), (x0, e - .0018, -.0003), (x1, e - .0018, -.0003), (x1, .0018, -.0003)], [(0, 1, 2, 3)], "#EE8516")
    j.solta(m, lim=45)
    ajusta(m, .07, .008, .035).exportar()


def peixe_posta():
    m = comida("peixe_posta", alcance=.02, sombra=.4)
    # posta: gota com a fenda da barriga embaixo
    def forma(t):
        x, z = np.cos(t), np.sin(t)
        k = 1 - .42 * np.exp(-((t - np.pi) / .30) ** 2)        # fenda
        return (.035 * x * k * (1 if x > 0 else 1.0), .025 * z * (1 - .16 * suave(.1, 1, x)) * (1 - .05 * suave(.3, 1, -x)))
    n = 26
    pts = [forma(t) for t in np.arange(n) * pi2 / n]
    j = Junta()
    an = [(.84, 0), (.955, .0030), (1, .0100), (1, .0190), (.965, .0258), (.90, .0285)]
    B = np.array(pts)
    P = np.concatenate([np.c_[B[:, 0] * k, np.full(n, y), B[:, 1] * k] for k, y in an])
    F = [(a * n + i, a * n + (i + 1) % n, (a + 1) * n + (i + 1) % n, (a + 1) * n + i) for a in range(5) for i in range(n)] + [tuple(range(n))[::-1], tuple(range(5 * n, 6 * n))]
    P, F = por_fora(P, F)
    j.poe(P, F[:-1], np.array([mistura("#A9AEA8", "#334650", suave(-.024, .016, q[0])) for q in P]))      # pele: barriga prateada, dorso escuro
    j.poe(P[5 * n:], [tuple(i - 5 * n for i in F[-1])], "#B96A50")
    j.poe(P[5 * n:] * [.93, 1, .93] + [0, .0005, 0], [tuple(i - 5 * n for i in F[-1])], "#EDBE9E")
    # lascas da carne: riscos em arco dos dois lados da espinha
    y = .0302
    for s in (-1, 1):
        for q, c in ((.74, "#C67A5C"), (.50, "#C67A5C"), (.27, "#C67A5C")):
            a = [(.004 + .027 * q * np.cos(t) * 1.02, s * (.0030 + .0185 * q * np.sin(t))) for t in np.linspace(.35, 2.6, 7)]
            T = []
            for i, (x, z) in enumerate(a):
                l = .0011 * (0 if i in (0, 6) else 1)
                T += [(x, y, z - l), (x, y, z + l)]
            F = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(6)]
            nrm = np.cross(np.array(T[3]) - T[2], np.array(T[4]) - T[2])
            j.poe(T, F if nrm[1] > 0 else [f[::-1] for f in F], c)
    j.solta(m, lim=45)
    m.torno("atlas", [(.0046, .0288), (.0042, .0312), (.0022, .0318), (0, .0312)], (.004, 0, 0), lados=9, cor="#F3E4C6", lim=60)
    m.torno("atlas", [(.0020, .0319), (0, .0319)], (.004, 0, 0), lados=6, cor="#A8453A", faz_sombra=False)
    ajusta(m, .07, .03, .05).exportar()


def garrafinha(id, perfil, nl=18, rotulo=None):
    """perfil: [(raio, altura, cor)], de baixo pra cima; cada faixa pega a cor do ponto de cima."""
    m = comida(id, alcance=.04, sombra=.38)
    ini = 0
    for i in range(1, len(perfil)):
        if i == len(perfil) - 1 or perfil[i + 1][2] != perfil[i][2]:
            m.torno("atlas", [p[:2] for p in perfil[ini:i + 1]], lados=nl, cor=perfil[i][2], lim=50)
            ini = i
    return m


def no_cilindro(j, pts, r, y0, cor, ang=90.0, sobe=.0004):
    """Desenho chapado (x, y) enrolado na garrafa ou lata, de frente pra +Z."""
    a0 = np.radians(ang)
    cen = np.mean(pts, 0)
    P = [(q[0], q[1]) for q in pts] + [tuple(cen)]
    P = [((r + sobe) * np.cos(a0 - x / r), y0 + y, (r + sobe) * np.sin(a0 - x / r)) for x, y in P]
    n = len(pts)
    F = [(n, i, (i + 1) % n) for i in range(n)]
    q = np.array(P)
    v = sum(np.cross(q[b] - q[a], q[c] - q[a]) for a, b, c in F) @ [np.cos(a0), 0, np.sin(a0)]
    j.poe(P, F if v > 0 else [f[::-1] for f in F], cor)


def dende_garrafinha():
    ol, vi = "#D2470C", "#E8A070"
    m = garrafinha("dende_garrafinha", [(0, 0, ol), (.0195, 0, ol), (.0225, .003, ol), (.0225, .022, ol), (.0229, .0225, "#F0DDB6"), (.0229, .058, "#F0DDB6"), (.0225, .0585, ol),
                                        (.0222, .072, ol), (.0170, .085, ol), (.0098, .095, ol), (.0090, .100, vi), (.0090, .110, vi), (.0112, .111, "#E3B27A"), (.0112, .114, "#E3B27A"),
                                        (.0088, .115, "#A9713F"), (.0092, .128, "#A9713F"), (.0076, .130, "#A9713F"), (0, .130, "#A9713F")])
    j = Junta()
    for a in (90, 270):        # cacho de dendê no rótulo
        for x, y, c in ((-.0050, .033, "#C23A12"), (.0050, .033, "#C23A12"), (0, .0375, "#E4572E"), (0, .0290, "#A82E10")):
            no_cilindro(j, roda(.0046, .0050, 9), .0229, y, c, a + np.degrees(x / .0229), .0005 + .0002 * (y > .035))
        no_cilindro(j, [(0, 0), (-.006, .006), (-.010, .0035), (-.006, .0005)], .0229, .0440, "#3F7A2C", a)
        no_cilindro(j, [(0, 0), (.006, .0005), (.010, .0035), (.006, .006)], .0229, .0440, "#3F7A2C", a)
    no_cilindro(j, [(-.0016, .0), (.0016, .0), (.0016, .013), (-.0016, .013)], .0220, .060, "#F6B078", 125)
    j.solta(m, faz_sombra=False)
    ajusta(m, .045, .13, .045).exportar()


def leite_coco_garrafinha():
    b, t, v = "#EDE3D2", PETROLEO, "#3F8A4A"
    m = garrafinha("leite_coco_garrafinha", [(0, 0, b), (.0190, 0, b), (.0225, .004, b), (.0225, .018, b), (.0229, .0185, t), (.0229, .062, t), (.0225, .0625, b), (.0222, .074, b),
                                             (.0185, .088, b), (.0118, .099, b), (.0112, .104, b), (.0130, .105, v), (.0135, .107, v), (.0135, .126, v), (.0120, .130, v), (0, .130, v)])
    j = Junta()
    for a in (90, 270):       # coco partido no rótulo
        no_cilindro(j, roda(.0125, .0125, 14), .0229, .040, "#6B4022", a, .0005)
        no_cilindro(j, roda(.0100, .0100, 14), .0229, .0405, "#FFF6E8", a, .0009)
        no_cilindro(j, roda(.0062, .0058, 12), .0229, .0405, "#C9D8D2", a, .0013)
    for k in range(12):
        no_cilindro(j, [(-.0010, 0), (.0010, 0), (.0010, .016), (-.0010, .016)], .0135, .109, "#2E6E38", k * 30)
    j.solta(m, faz_sombra=False)
    ajusta(m, .045, .13, .045).exportar()


def torrada_baguete():
    m = comida("torrada_baguete", alcance=.015, sombra=.4)
    forma = lambda t: (.035 * np.sign(np.cos(t)) * abs(np.cos(t)) ** .88, .025 * np.sign(np.sin(t)) * abs(np.sin(t)) ** .88 * (1 + .05 * np.cos(t)))
    j = Junta()
    n = 26
    pts = [forma(t) for t in np.arange(n) * pi2 / n]
    fatia(j, pts, .0145, [(1, "#B9661F", 0), (.90, "#DE9E48", 0), (.74, "#EFC27A", 0)], "#9A4E18", cor_baixo="#DE9E48", quina=.95)
    j.solta(m, lim=45)
    j, arv = Junta(), pele(m)
    r = np.random.default_rng(3)
    for k, (rho, t) in enumerate(Domo(1, 1, 1).espalha(15, .86, 2)):
        x, z = .031 * rho * np.cos(t), .021 * rho * np.sin(t)
        mancha(j, arv, x, z, r.uniform(.0014, .0030), "#A9672A", "#C98338", k, n=6, estica=r.uniform(1, 1.7), gira_=r.uniform(0, 3))
    j.solta(m, faz_sombra=False)
    ajusta(m, .07, .016, .05).exportar()


def gruyere_monte():
    m = comida("gruyere_monte", alcance=.012, sombra=.5)
    r = np.random.default_rng(5)
    d = Domo(.064, .013, .055, p=2, q=.7, seed=7)
    j = Junta(); j.poe(*d.malha(16, (1, .85, .5)), "#C98A2C"); j.solta(m)
    j = Junta(); fios(j, d, 34, .021, .0023, ["#F0C766", "#E8B850", "#F6D88C", "#DDA53E"], r, 3, .7, .35, 1.0, 4, .004)
    j.solta(m, lim=50)
    ajusta(m, .075, .02, .065).exportar()


def frango_cubo():
    m = comida("frango_cubo", alcance=.015, sombra=.4)
    P, F = bola(1, 1, 1, 12, 7)
    P = np.array(P)
    k = (np.abs(P) ** 4.2).sum(1) ** (1 / 4.2)
    r = np.random.default_rng(6)
    P = P / k[:, None] * [.015, .0125, .014] * (1 + r.uniform(-.035, .035, (len(P), 1)))
    j = Junta()
    j.poe(P, F, np.array([mistura("#D89070", "#EDC0A0", suave(-.012, .012, p[1])) for p in P]))
    j.solta(m)
    j, arv = Junta(), pele(m)
    for eixo, s in (("y", 1), ("z", 1), ("x", 1), ("z", -1), ("x", -1)):       # fibras claras da carne
        for k in range(3):
            mancha(j, arv, (k - 1) * .0015, (k - 1) * .0058, .0013, "#F8DCC4", seed=k, eixo=eixo, s=s, n=6, estica=5.0 - k, gira_=.12 * (k - 1), sobe=.0004)
    j.solta(m, faz_sombra=False)
    ajusta(m, .03, .025, .028).exportar()


def potinho(m, filete=TOMATE, R=.0425, h=.045, n=28, cor=LOUCA):
    """Potinho de louça do restaurante. Devolve (raio, altura) da borda do conteúdo."""
    k, a = R / .0415, h / .0355
    p = lambda *q: [(x * k, y * a) for x, y in q]
    m.torno("atlas", p((0, .0010), (.024, .0010), (.026, 0), (.029, .003), (.0372, .0190)), lados=n, cor=cor, lim=60)
    m.torno("atlas", p((.0372, .0190), (.0400, .0265)), lados=n, cor=filete)
    m.torno("atlas", p((.0400, .0265), (.0415, .0335), (.0402, .0355), (.0378, .0340), (.0350, .0240)), lados=n, cor=cor, lim=60)
    return .0368 * k, .0290 * a


def especiarias_potinho():
    m = comida("especiarias_potinho", alcance=.03, sombra=.42)
    R, y = potinho(m, PETROLEO)
    m.torno("atlas", [(R * .98, y - .004), (0, y - .004)], lados=20, cor="#8A4A1C")
    r = np.random.default_rng(1)
    for k, (c, e, cl) in enumerate((("#D9820E", "#B8620A", "#F2A838"), ("#EDB40C", "#CF900A", "#FBD84C"), ("#C22A14", "#9C1C0E", "#E4523A"))):
        a = np.radians(90 + 120 * k)
        d = Domo(R * 1.12, .0205, R * 1.12, p=1.4, q=.9, seed=k + 1, y0=y - .0042)
        P, F = d.malha(14, (1, .8, .5, .22))
        j = Junta(); pos = (R * .47 * np.cos(a), 0, R * .47 * np.sin(a))
        j.poe(P, F, np.array([mistura(e, c, suave(y - .004, y + .010, p[1])) for p in P]), pos)
        salpica(j, P + np.array(pos), F, 14, .0011, [cl, c, e], r)
        j.solta(m, lim=70)
    ajusta(m, .085, .045, .085).exportar()


def curry_monte():
    m = comida("curry_monte", alcance=.02, sombra=.42)
    r = np.random.default_rng(4)
    d = Domo(.118, .020, .108, p=3.4, q=.5, seed=8, irreg=.09)
    j = Junta()
    P, F = d.malha(26, (1, .94, .8, .5))
    j.poe(P, F, [linear("#C24E0A") if k < 26 else mistura("#D2660E", "#E68420", suave(.012, .022, P[k][1])) for k in range(len(P))])
    for k, (rho, t) in enumerate(d.espalha(11, .80, 5)):      # pedaços de frango cobertos de molho
        P, F = bola(1, 1, 1, 9, 4); P = np.array(P)
        P = P / ((np.abs(P) ** 3).sum(1) ** (1 / 3))[:, None] * [.0135, .0105, .0120] * (1 + r.uniform(-.06, .06, (len(P), 1)))
        q = d.ponto(rho, t) + [0, .0035 + .009 * (1 - rho), 0]
        C = np.array([mistura("#C4560C", "#F2A440", suave(-.004, .010, p[1])) for p in P])
        j.poe(P, F, C, q, giro(r.uniform(-20, 20), r.uniform(0, 90), r.uniform(-20, 20)))
    j.solta(m)
    arv = pele(m)
    j = Junta()
    pts = [(.030 * np.cos(a) * (1 - a / 9), .028 * np.sin(a) * (1 - a / 9)) for a in np.linspace(.3, 6.6, 22)]       # fio de creme
    Q = [pousa(arv, x, z)[0] + [0, .0004, 0] for x, z in pts]
    j.poe(*fio(Q, .0017, 4, .7, .3), "#FBE6BE")
    for x, z, g, s in ((.006, .004, 20, .0125), (-.006, .000, 140, .0110), (.036, -.020, 250, .0100), (-.036, .024, 80, .0100)):
        q, _ = pousa(arv, x, z); folhinha(j, q + [0, .0028, 0], giro(12, g, 8), s, "#3F8A34")
    j.solta(m, lim=60, faz_sombra=False)
    for x, z in ((-.022, -.018), (.020, .030)):
        brilho(m, arv, x, z, .0022)
    ajusta(m, .12, .045, .11).exportar()


def pao(m, forma, alt, cor, lado, manchas, tom=("#8E4A18", "#C98338"), nl=30, aneis=(.96, .84, .62, .34)):
    """Disco de pão com manchas de tostado."""
    j = Junta(); P, F, C = disco(forma, alt, cor, lado, nl, aneis); j.poe(P, F, C); j.solta(m, lim=70)
    arv = pele(m); j = Junta()
    for k, (x, z, r) in enumerate(manchas):
        mancha(j, arv, x, z, r, tom[0], tom[1], k, estica=1.25, gira_=k * 1.7)
    if manchas:
        j.solta(m, faz_sombra=False)
    return arv


def naan():
    m = comida("naan", alcance=.015, sombra=.38)
    forma = lambda t: (.060 * np.cos(t) * (1 + .02 * np.sin(3 * t)), .045 * np.sin(t) * (1 - .34 * suave(-.2, 1, np.cos(t))) * (1 + .03 * np.sin(4 * t)))
    bolhas = [(-.030, .010, .014), (-.022, -.020, .013), (.004, -.004, .015), (.026, .008, .011), (-.004, .026, .011), (.034, -.010, .009), (-.046, -.008, .010)]
    alt = lambda x, z, q: .0062 + .0018 * suave(.8, .96, q) * (q < .99) + sum(.0072 * max(1 - ((x - a) ** 2 + (z - b) ** 2) / (1.3 * c) ** 2, 0) ** 1.0 for a, b, c in bolhas)
    cor = lambda x, z, q, y: mistura("#D9A052", "#F0CE94", suave(.0100, .0062, y) * .9) * (1 - .10 * (q > .9))
    pao(m, forma, alt, cor, "#CF9244", [(a, b, c * .58) for a, b, c in bolhas], ("#7A3C14", "#C07A32"), 32, (.95, .82, .66, .5, .32, .16))
    arv = pele(m); j = Junta()
    for k, (x, z) in enumerate(((-.036, -.006), (-.014, .012), (.014, .012), (.014, -.018), (.040, .002), (-.012, -.032), (-.030, .026))):
        folhinha(j, pousa(arv, x, z)[0] + [0, .0008, 0], giro(0, k * 77, 0), .0036, "#4B8C38")
    brilho(m, arv, .000, -.002, .0016)
    j.solta(m, lim=60, faz_sombra=False)
    ajusta(m, .12, .015, .09).exportar()


BARRO = [(0, .004), (.070, .004), (.076, 0), (.086, .003), (.104, .024), (.1135, .050), (.1140, .074), (.1115, .088)]


def panela_barro():
    m = comida("panela_barro", alcance=.12, sombra=.42)
    n = 34
    cor = lambda L: mistura("#5A2E1C", "#8E4A2A", suave(.0, .085, L[:, 1])) * (1 + .05 * np.sin(L[:, 1:2] * 520))
    m.torno("atlas", BARRO, lados=n, cor=cor, lim=60)
    m.torno("atlas", [(.1115, .088), (.1165, .092), (.1172, .0965), (.1140, .100), (.1080, .0985), (.1050, .092)], lados=n, cor="#A85A32", lim=60)
    m.torno("atlas", [(.1050, .092), (.1062, .070), (.1040, .046), (.094, .022), (.078, .012), (0, .012)], lados=n, lim=60, cor=lambda L: mistura("#4A2416", "#7A3E24", suave(.01, .09, L[:, 1])))
    for s in (-1, 1):        # duas alcinhas gordas
        pts = [(s * .1100, .066, -.030), (s * .1195, .070, -.020), (s * .1235, .071, 0), (s * .1195, .070, .020), (s * .1100, .066, .030)]
        P, F = fio(pts, .0085, 7, .8, .9); j = Junta(); j.poe(P, F, "#8E4A2A"); j.solta(m)
    ajusta(m, .24, .10, .24).exportar()


def moqueca_caldo():
    """O conteúdo da panela_barro, na mesma origem: caldo de dendê com postas, pimentão, tomate e coentro."""
    m = comida("moqueca_caldo", alcance=.03, sombra=.38, chao=False)
    r = np.random.default_rng(2)
    y0 = .078
    ts = np.arange(28) * pi2 / 28
    m.torno("atlas", [(.1030, y0 - .010), (.1030, y0)], lados=28, cor="#B8480A")
    m.torno("atlas", [(.1030, y0), (.085, y0 + .0012), (0, y0 + .0012)], lados=28, lim=80, cor=lambda L: mistura("#E88420", "#C8560C", suave(.05, .10, np.hypot(L[:, 0], L[:, 2]))))
    j = Junta()
    n = 16
    for x, z, g, rx in ((-.040, -.030, 20, 8), (.044, -.022, -40, -6), (.000, .044, 90, 8)):
        pts = [(.033 * np.cos(t) * (1 - .3 * np.exp(-((t - np.pi) / .4) ** 2)), .024 * np.sin(t)) for t in np.arange(n) * pi2 / n]
        R = giro(rx, g, 6)
        fatia(j, pts, .020, [(1, "#D88A5A", 0), (.88, "#F4DCC0", 0)], "#8A8078", (x, y0 - .008, z), R)
        fatia(j, roda(.0045, .0045, 7), .0015, [(1, "#F6E8CC", 0), (.5, "#A8453A", 0)], "#E8D0A8", np.array([x, y0 - .008, z]) + R @ [.004, .0204, 0], R)
    for x, z, g, c in ((.048, .034, 30, "#C22A18"), (-.052, .028, -20, "#E0A818"), (-.004, -.062, 10, "#3F8A34"), (.012, -.010, 70, "#C22A18"), (.076, .002, 80, "#3F8A34"), (-.078, -.002, 95, "#C22A18")):
        P, F = fio([(.0155 * np.cos(a), 0, .0155 * np.sin(a)) for a in np.linspace(.4, 5.0, 11)], .0042, 4, .75, .8, np.pi / 4)      # aro de pimentão
        j.poe(P, F, c, (x, y0 + .0030 + (.004 if x == .012 else 0), z), giro(8, g, 6))
    j.solta(m, lim=50)
    j = Junta()
    for x, z, g, s, y in ((-.012, -.034, 20, .014, .006), (.024, .010, 140, .013, .012), (-.018, .020, 250, .0135, .008), (.050, -.050, 80, .011, .004), (-.066, .046, 10, .011, .004)):
        folhinha(j, (x, y0 + y, z), giro(10, g, 8), s, "#3F8A34")
    for x, z, s in ((.030, .070, .005), (-.030, .072, .004), (-.076, -.036, .005), (.070, -.042, .004), (.020, -.080, .005), (-.040, .002, .004)):       # olhinhos de dendê
        T = [(x + a, y0 + .0018, z + b) for a, b in roda(s, s, 9)]
        j.poe(T, [tuple(range(9))[::-1]], "#F2A234")
    j.solta(m, lim=60, faz_sombra=False)
    m.exportar()


# ===== FRITURAS =================================================================================
CROSTA = {"cru": ("#DDB27C", "#F0D2A0", "#C08C50"), "pronto": ("#C8741E", "#EBA846", "#9A4E14"), "queimado": CARVAO}


def crosta(id, P, F, cores, n, tam, seed=1, rug=.02, extra=None, medida=None, lim=180, pintura=None, sombra=.42, forma=(1.2, .5, .95)):
    """Fritura: corpo irregular + casquinha de farelo. Mesma malha em todos os estados."""
    m = comida(id, alcance=.02, sombra=sombra)
    r = np.random.default_rng(seed)
    P = np.array(P, float); c = P.mean(0)
    P = c + (P - c) * (1 + r.uniform(-rug, rug, (len(P), 1)))
    base = linear(cores[0])
    y0, y1 = P[:, 1].min(), P[:, 1].max()
    C = np.array([base * (.82 + .30 * suave(y0, y1, p[1])) for p in P]) if pintura is None else pintura(P)
    q = r.uniform(0, 1, len(P))[:, None]       # manchinhas de fritura
    C = np.where(q > .62, C * .5 + linear(cores[1]) * .5, np.where(q < .26, C * .55 + linear(cores[2]) * .45, C))
    j = Junta(); j.poe(P, F, C); j.solta(m, lim=lim)
    j = Junta()
    if n:
        salpica(j, P, F, n, tam, cores, r, forma)
    if extra:
        extra(j, P, F, r)
    if j.P:
        j.solta(m, lim=60)
    return ajusta(m, *medida)


GOTA = [(0, .0004), (.0150, 0), (.0215, .0040), (.0248, .0125), (.0246, .0215), (.0212, .0330), (.0155, .0450), (.0100, .0555), (.0060, .0640), (.0034, .0705), (0, .0745)]


def coxinha_casa(ponto):
    crosta("coxinha_casa_" + ponto, *gira(GOTA, 20), CROSTA[ponto], 44, .0024, 3, .022, medida=(.05, .075, .05)).exportar()


def coxinha_casa_massa():
    m = comida("coxinha_casa_massa", alcance=.02, sombra=.4)
    P, F = gira(GOTA, 18)
    P[:, 0] += .0012 * suave(.05, .075, P[:, 1])        # biquinho torto do boleado
    j = Junta(); j.poe(P, F, np.array([mistura("#DDAE66", "#F2D79C", suave(0, .06, p[1])) for p in P])); j.solta(m)
    arv = pele(m)
    brilho(m, arv, -.008, .030, .0024, 1.9, 1.2, "z")
    ajusta(m, .05, .075, .05).exportar()


def falafel(ponto):
    P, F = bola(.0225, .015, .0225, 14, 7)
    P = np.array(P); P[:, 1] = np.where(np.abs(P[:, 1]) > .0110, np.sign(P[:, 1]) * (.0110 + (np.abs(P[:, 1]) - .0110) * .35), P[:, 1])
    cores = {"cru": ("#A9A05A", "#CDBE80", "#7E8A42"), "pronto": ("#8E5220", "#B97A34", "#6E3A14"), "queimado": CARVAO}[ponto]
    ervas = {"cru": ("#4B8C2E", "#E8D9A0"), "pronto": ("#5C7A24", "#DDA95C"), "queimado": ("#3A3A26", "#5A4638")}[ponto]
    def extra(j, P, F, r):
        salpica(j, P, F, 22, .0024, ervas, r)
    crosta("falafel_" + ponto, P, F, cores, 26, .0028, 5, .035, extra, (.045, .03, .045), 60).exportar()


def acaraje(ponto):
    P, F = bola(.0425, .025, .035, 16, 8)
    P = np.array(P); P[:, 1] = np.where(P[:, 1] < -.019, -.019 + (P[:, 1] + .019) * .3, P[:, 1])
    cores = {"cru": ("#DDC596", "#EFE0BC", "#C9A870"), "pronto": ("#A8400E", "#D8701C", "#7E2C0A"), "queimado": CARVAO}[ponto]
    crosta("acaraje_" + ponto, P, F, cores, 54, .0040, 9, .030, None, (.085, .05, .07), 60).exportar()


def rabinho(j, pos, R, s, cor, claro):
    """Rabo de camarão em leque, abrindo em +Z."""
    for g, k in ((-34, 1), (34, 1), (0, .92)):
        c = [(0, 0), (-.18, .35), (-.30, .72), (-.16, 1.0), (.16, 1.0), (.30, .72), (.18, .35)]
        P, F = [], []
        q = giro(0, g, 0)
        for y in (0, .14):
            P += [q @ np.array([x * s * k, y * s * (1 if z > 0 else 1) - (0 if y else 0), z * s * k]) for x, z in c]
        n = len(c)
        F = [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
        P, F = convexo(P, F)
        C = np.array([linear(claro if i % n == 0 else cor) for i in range(2 * n)])
        j.poe(P, F, C, np.array(pos) + [0, .0008 * (g == 0), 0], R)


def tempura(ponto):
    cores = {"cru": ("#DDC9A0", "#EFE2C4", "#D0B07E"), "pronto": ("#D8983A", "#F2C468", "#B87420"), "queimado": CARVAO}[ponto]
    rabo = {"cru": ("#B8826E", "#D8A890"), "pronto": ("#D8431C", "#F08A4C"), "queimado": ("#38211A", "#5A3A2C")}[ponto]
    zs = [-.055, -.052, -.043, -.032, -.020, -.008, .004, .015, .024, .031, .034]
    rs = [.0025, .0075, .0118, .0128, .0122, .0126, .0112, .0100, .0084, .0062, .0032]
    P, na = [], 12
    r0 = np.random.default_rng(2)
    for z, q in zip(zs, rs):
        cx, cy = .0022 * np.sin(z * 60), .0125 + .0010 * np.cos(z * 45)
        for a in np.arange(na) * pi2 / na:
            k = q * (1 + (r0.uniform(-.14, .16) if .003 < q else 0))
            P.append((cx + k * np.cos(a), cy + k * .93 * np.sin(a), z))
    F = [(k * na + i, k * na + (i + 1) % na, (k + 1) * na + (i + 1) % na, (k + 1) * na + i) for k in range(len(zs) - 1) for i in range(na)]
    F += [tuple(range(na))[::-1], tuple(range(len(P) - na, len(P)))]
    P, F = por_fora(P, F)
    def extra(j, P, F, r):
        j.poe(*fio([(.0015, .0120, .028), (.0010, .0118, .036), (.0010, .0116, .042)], [.0062, .0052, .0046], 8, .9, None), rabo[0])
        rabinho(j, (.0010, .0100, .040), giro(-4, 0, 0), .0175, rabo[0], rabo[1])
    crosta("tempura_" + ponto, P, F, cores, 34, .0036, 4, .0, extra, (.03, .028, .11), 75, forma=(1.3, .75, .9)).exportar()


def churro_malha(n=8, L=.13, r=.010):
    """Estrela de n pontas esticada em X, com as pontas arredondadas."""
    xs = [-L / 2, -L / 2 + .0025, -L / 2 + .012, -.028, 0, .028, L / 2 - .012, L / 2 - .0025, L / 2]
    es = [.62, .94, 1.0, .97, 1.0, .97, 1.0, .94, .62]
    P = []
    for i, (x, e) in enumerate(zip(xs, es)):
        for k in range(2 * n):
            a = k * np.pi / n + i * .035
            q = r * e * (1.0 if k % 2 == 0 else .70)
            P.append((x, r + q * np.sin(a), q * np.cos(a)))
    m = 2 * n
    F = [(k * m + i, k * m + (i + 1) % m, (k + 1) * m + (i + 1) % m, (k + 1) * m + i) for k in range(len(xs) - 1) for i in range(m)]
    F += [tuple(range(m))[::-1], tuple(range(len(P) - m, len(P)))]
    return por_fora(P, F)


def churro(ponto):
    c = {"cru": ("#EFD59C", "#C99C54"), "pronto": ("#DE8E30", "#8A4210"), "queimado": ("#463229", "#1A1210"), "acucar": ("#D98630", "#8E4614")}[ponto]
    m = comida("churro_" + ponto, alcance=.012, sombra=.42)
    P, F = churro_malha()
    n = 16
    C = np.array([linear(c[0] if (i % n) % 2 == 0 else c[1]) for i in range(len(P))])
    j = Junta(); j.poe(P, F, C); j.solta(m, lim=55)
    if ponto == "acucar":
        j = Junta(); r = np.random.default_rng(3)
        salpica(j, P, F, 74, .0016, ["#FFF1DA", "#F6E2BE", "#FFF1DA", "#8A4A20"], r, (1, .8, 1), 3, filtro=lambda q, k: k[1] > -.5)
        j.solta(m, lim=40)
    ajusta(m, .13, .02, .02).exportar()


def pita_aberto():
    m = comida("pita_aberto", alcance=.04, sombra=.42)
    R, H, A = .070, .075, .0235
    nu, nv = 14, 8
    vs = np.array([0, .10, .26, .44, .62, .78, .90, .965, .995])
    for s in (1, -1):
        def fn(u, v, dentro=False):
            q = vs[int(round(v * nv))]
            x = np.sin((2 * u - 1) * s * np.pi / 2) * np.sqrt(max(1 - q * q, 0)) ** .9
            f = max(1 - x * x - q * q, 0) ** .62
            boca = (1 - q) ** 3 * (.0022 * np.sin(x * 8 + s) - (.0100 if s > 0 else 0) * (1 - x * x))      # beiço torto, mais baixo na frente
            k, z = (.955, max(A * f - .0052, .0)) if dentro else (1, .0012 + A * f + .0010 * np.sin(x * 9 + q * 5) * f)
            return (R * x * k, H * (1 - q * k) + boca - (0 if dentro else 0), s * z)
        p = m.grade("atlas", lambda u, v: fn(u, 1 - v), nu, nv, tras=lambda u, v: fn(u, 1 - v, True), lim=70)
        nb = (nu + 1) * (nv + 1)
        def cor(L):
            C = mistura("#BC7A34", "#EDC892", suave(.0, .30, 1 - (L[:, 0] / R) ** 2 - ((H - L[:, 1]) / H) ** 2))
            C[nb:] = mistura("#B98848", "#F0D6A4", suave(.010, .062, L[nb:, 1]))
            return C
        p["cor"] = cor
    arv, j = pele(m), Junta()
    for s in (1, -1):
        for k, (x, y, r) in enumerate(((-.034, .050, .0085), (.012, .044, .0100), (.040, .054, .0070), (-.012, .024, .0085), (.026, .024, .0070), (-.010, .062, .0060))):
            mancha(j, arv, x * s, y - (.004 if s > 0 else 0), r, "#8A4614", "#C68640", k, "z", s, estica=1.2, gira_=k)
    j.solta(m, faz_sombra=False)
    ajusta(m, .14, .075, .05).exportar()


def acaraje_aberto():
    m = comida("acaraje_aberto", alcance=.03, sombra=.42)
    r = np.random.default_rng(9)
    P, C, tipo = [], [], []
    xs = np.array([-1, -.965, -.86, -.66, -.38, 0, .38, .66, .86, .965, 1])
    for x in xs:
        k = np.sqrt(max(1 - x * x, .008))
        kf = suave(.0, .75, k)                       # a fenda some nas pontas
        an = np.linspace(np.radians(62), np.radians(-242), 13)
        cy = .0250
        for i, a in enumerate(an):
            q = 1 + r.uniform(-.03, .03)
            P.append((.045 * x, cy + .0245 * (k ** .8) * np.sin(a) * (.94 if np.sin(a) < -.8 else 1) * q, .0375 * k * np.cos(a) * q)); tipo.append(0)
        z1, y1 = .0375 * k * np.cos(an[0]), cy + .0245 * k ** .8 * np.sin(an[0])
        for f, g in ((-.80, .30), (-.42, .78), (0, 1.0), (.42, .78), (.80, .30)):       # paredes da fenda, de um lado ao outro
            P.append((.045 * x, y1 - (.030 * k ** .8) * g * kf - .0005, z1 * f)); tipo.append(1 if g < .9 else 2)
    n = 18
    F = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(len(xs) - 1) for i in range(n)]
    F += [tuple(range(n))[::-1], tuple(range(len(P) - n, len(P)))]
    P, F = por_fora(P, F)
    fc, fm = [], []
    for f in F:
        (fm if len(f) == 4 and any(tipo[i] for i in f) else fc).append(f)
    j = Junta()
    j.poe(P, fc, np.array([linear("#A8400E") * (.82 + .32 * suave(0, .05, p[1])) for p in P]))
    j.poe(P, fm, np.array([linear("#D8701C") if t == 0 else mistura("#D29A54", "#F0D49C", 1 if t == 1 else .0) for t in tipo]))
    j.solta(m, lim=70)
    j = Junta(); salpica(j, P, fc, 46, .0040, ("#A8400E", "#D8701C", "#7E2C0A"), r); j.solta(m, lim=60)
    ajusta(m, .09, .05, .075).exportar()


def camarao(j, pos=(0, 0, 0), R=None, s=1.0, c1="#E8762E", c2="#F6B080", rabo="#D2501C", olho=None, abre=4.3, na=8):
    """Camarão enrolado deitado (diâmetro ~.03 com s=1): anéis de cor, rabo em leque."""
    n = 11
    P, C, Q = [], [], []
    RR = np.eye(3) if R is None else np.asarray(R)
    for k in range(n):
        u = k / (n - 1)
        a = .3 + abre * u
        q = .0052 * np.interp(u, [0, .10, .35, .7, 1], [.45, .92, 1.0, .78, .42])
        rc = .0098 - .0012 * u
        c = np.array([rc * np.cos(a), .0056, rc * np.sin(a)]); Q.append(c)
        for t in np.arange(na) * pi2 / na:
            P.append(c + np.array([np.cos(a), 0, np.sin(a)]) * q * np.cos(t) * (1.08 if k % 2 else .96) + np.array([0, 1, 0]) * q * np.sin(t) * (1.08 if k % 2 else .96))
            C.append(linear(c1 if k % 2 else c2) * (1.0 if np.cos(t) > -.3 else 1.12))
    F = [(k * na + i, k * na + (i + 1) % na, (k + 1) * na + (i + 1) % na, (k + 1) * na + i) for k in range(n - 1) for i in range(na)]
    F += [tuple(range(na))[::-1], tuple(range(len(P) - na, len(P)))]
    P, F = por_fora(P, F)
    for k in range(n - 1):       # um gomo de cada cor, sem borrar
        c = np.array([linear(c2 if k % 3 == 2 else c1) * (1.12 if q % na in (1, 2, 3) else .92) for q in range(2 * na)])
        j.poe(P[k * na:(k + 2) * na] * s, [tuple(i - k * na for i in f) for f in F[k * na:(k + 1) * na]], c, pos, R)
    j.poe(P * s, F[-2:], c1, pos, R)
    v = Q[-1] - Q[-2]
    g = giro(0, np.degrees(np.arctan2(v[0], v[2])), 0)
    rabinho(j, np.array(pos) + RR @ ((Q[-1] - [0, .0010, 0]) * s), RR @ g, .0115 * s, rabo, c2)
    return Q


def camarao_seco():
    m = comida("camarao_seco", alcance=.012, sombra=.4)
    j = Junta()
    Q = camarao(j, c1="#D2581C", c2="#EE9A5C", rabo="#B83E14", abre=3.9)
    for s in (-1, 1):        # olhinho e antenas
        P, F = bola(.0011, .0011, .0011, 5, 2); j.poe(P, F, "#33201A", Q[0] + [.0008, .0018 * s + .0014, .0010])
        j.poe(*fio([Q[0] + [0, .001 * s, -.001], Q[0] + [.004, .002 * s + .001, -.007], Q[0] + [.001, .002 * s, -.012]], .00055, 3, 1, .5), "#B83E14")
    j.solta(m, lim=60)
    ajusta(m, .035, .012, .03).exportar()


def vatapa_colherada():
    m = comida("vatapa_colherada", alcance=.015, sombra=.4)
    P, F, C, d = redemoinho(.058, .015, .044, "#F0A838", "#C8720E", amp=.13, seed=6, irreg=.09)
    j = Junta(); j.poe(P, F, C); j.solta(m)
    arv = pele(m); r = np.random.default_rng(1); j = Junta()
    for k, (rho, t) in enumerate(d.espalha(13, .85, 2)):
        x, z = d.ponto(rho, t)[[0, 2]]; q, nn = pousa(arv, x, z)
        if k % 3 == 0:
            folhinha(j, q + [0, .0008, 0], alinha(nn, k), .0036, "#3F8A34")
        else:
            P, F = bola(.0021, .0011, .0014, 5, 1); j.poe(P, F, "#F6DFAE" if k % 3 == 1 else "#C2380E", q, alinha(nn, k))
    j.solta(m, lim=60)
    brilho(m, arv, -.010, -.006, .0018)
    ajusta(m, .06, .02, .045).exportar()


def vinagrete_monte():
    m = comida("vinagrete_monte", alcance=.012, sombra=.45)
    r = np.random.default_rng(3)
    d = Domo(.046, .011, .036, p=2, q=.7, seed=2)
    j = Junta(); j.poe(*d.malha(14, (1, .85, .5)), "#B03A1E"); j.solta(m)
    j = Junta()
    cubos(j, d, 46, (.0062, .0050, .0058), ["#D2301C", "#E04A2E", "#F0E4D4", "#D2301C", "#4B9A3A", "#F0E4D4"], r, 0, 1.0)
    for rho, t in d.espalha(5, .8, 9):
        folhinha(j, d.ponto(rho, t) + [0, .0050, 0], giro(10, r.uniform(0, 360), 10), .0044, "#357A2C")
    j.solta(m, lim=40)
    ajusta(m, .05, .018, .04).exportar()


def pote_molho(id, c1, c2, filete, medida, seed=1, amp=.16, enfeite=None, liso=False, q=.6):
    m = comida(id, alcance=.025, sombra=.4)
    R, y = potinho(m, filete, medida[0] / 2, medida[1], 26)
    if liso:
        m.torno("atlas", [(R, y - .0006), (R * .9, y), (0, y)], lados=26, lim=80, cor=lambda L: mistura(c1, c2, suave(.2, 1, np.hypot(L[:, 0], L[:, 2]) / R)))
    else:
        P, F, C, _ = redemoinho(R * 2.02, medida[1] * .19, R * 2.02, c1, c2, 22, (1, .88, .72, .54, .36, .18), amp * 2, seed=seed, y0=y - .0015, irreg=0, q=q)
        j = Junta(); j.poe(P, F, C); j.solta(m)
    arv = pele(m)
    if enfeite:
        enfeite(m, arv, R, y)
    brilho(m, arv, -R * .45, -R * .42, R * .055, 2.6, -.7)
    return ajusta(m, *medida)


def tahine_potinho():
    def e(m, arv, R, y):       # azeite, gergelim e páprica
        j = Junta(); r = np.random.default_rng(1)
        for k in range(16):
            a, q = k * 2.4, R * .85 * np.sqrt((k + .5) / 16)
            p, nn = pousa(arv, q * np.cos(a), q * np.sin(a))
            P, F = bola(.0017, .0008, .0010, 5, 1); j.poe(P, F, ["#FFF1D2", "#B5763A", "#FFF1D2"][k % 3], p, alinha(nn, k))
        folhinha(j, pousa(arv, R * .1, R * .1)[0] + [0, .001, 0], giro(5, 20, 0), .0070, "#3F8A34")
        j.solta(m, lim=60, faz_sombra=False)
    pote_molho("tahine_potinho", "#EFD2A0", "#C39A5C", PETROLEO, (.07, .035, .07), 1, .16, e).exportar()


def doce_leite_potinho():
    pote_molho("doce_leite_potinho", "#C9702A", "#8A3C10", MOSTARDA, (.07, .035, .07), 2, .20).exportar()


def toum_potinho():
    """Molho branco de alho do shawarma, com um dente de alho e salsinha em cima."""
    def e(m, arv, R, y):
        dente = [(0, 0), (.0050, .001), (.0072, .005), (.0062, .0105), (.0030, .0155), (0, .0180)]
        P, F = gira(dente, 9); j = Junta()
        j.poe(P * [1, 1, .8], F, np.array([mistura("#CF9C90", "#FBF3E2", suave(.0, .006, p[1])) for p in P]), (R * .52, y + .0020, R * .10), giro(0, 25, 0) @ giro(0, 0, 68)); j.solta(m)
        j = Junta()
        for x, z, g in ((-.10, .34, 20), (-.22, .20, 150)):
            folhinha(j, pousa(arv, x * R, z * R)[0] + [0, .0012, 0], giro(6, g, 0), .0070, "#3F8A34")
        j.solta(m, lim=60, faz_sombra=False)
    pote_molho("toum_potinho", "#F6EEDC", "#CFBF9C", SALVIA, (.07, .035, .07), 3, .20, e).exportar()


def tentsuyu_potinho():
    def e(m, arv, R, y):       # nabo ralado e cebolinha
        r = np.random.default_rng(2); j = Junta()
        d = Domo(R * .95, .009, R * .85, seed=2, y0=y - .001)
        P, F = d.malha(12, (1, .7, .35)); j.poe(np.array(P) + [R * .25, 0, R * .2], F, np.array([mistura("#CDBB98", "#F4ECDA", suave(y, y + .006, p[1])) for p in P])); j.solta(m, lim=70)
        j = Junta()
        for x, z in ((-.42, .25), (-.1, -.55), (-.55, -.12), (.30, .22), (.12, .30), (.55, -.35)):
            P, F = gira([(.0009, 0), (.0024, 0), (.0024, .0016), (.0009, .0016), (.0009, 0)], 7)
            j.poe(P, F, "#4B9A3A" if x < 0 else "#6CB04A", pousa(arv, x * R, z * R)[0] + ([0, .006, 0] if x > 0 and z > 0 else [0, 0, 0]), giro(10, 0, 12))
        j.solta(m, lim=50)
    pote_molho("tentsuyu_potinho", "#8A4A1C", "#5A2A10", TOMATE, (.07, .035, .07), 1, 0, e, True).exportar()


def tigela_rasa(m, n=30):
    m.torno("atlas", [(0, .0025), (.036, .0025), (.039, 0), (.044, .001), (.060, .015), (.0705, .032)], lados=n, cor=LOUCA, lim=60)
    m.torno("atlas", [(.0705, .032), (.0728, .038)], lados=n, cor=TOMATE)
    m.torno("atlas", [(.0728, .038), (.0750, .0435), (.0735, .045), (.0710, .0432), (.0650, .029)], lados=n, cor=LOUCA_DENTRO, lim=60)
    return .0665


def tigela(id, conteudo):
    m = comida(id, alcance=.05, sombra=.40)
    conteudo(m, tigela_rasa(m), np.random.default_rng(4))
    ajusta(m, .15, .045, .15).exportar()


def monte_po(m, R, c1, c2, h=.012, y=.030, seed=3, nl=24):
    """Pó fofo dentro da tigela, com a marca de um sulco."""
    d = Domo(R * 2, h, R * 2, p=2.2, q=.8, seed=seed, y0=y, irreg=0)
    P, F = d.malha(nl, (1, .86, .66, .42, .2)); P = np.array(P)
    P[:, 1] += .0016 * ruido(P[:, 0], P[:, 2], 1.4) * (np.hypot(P[:, 0], P[:, 2]) < R * .95)
    j = Junta(); j.poe(P, F, np.array([mistura(c2, c1, .5 + .5 * ruido(p[0], p[2], 1.4)) for p in P])); j.solta(m)
    return P, F


MIOLO = lambda q, k: k[1] > .6 and np.hypot(q[0], q[2]) < .060


def tigela_farinha():
    def f(m, R, r):
        P, F = monte_po(m, R, "#F2E8D2", "#C9B48A", .0125)
        j = Junta(); salpica(j, P, F, 26, .0040, ["#F8F1E2", "#DCC8A0"], r, filtro=MIOLO); j.solta(m, lim=70)
    tigela("tigela_farinha", f)


def tigela_ovo():
    def f(m, R, r):
        P, F, C, _ = redemoinho(R * 2, .0035, R * 2, "#F4B828", "#E09410", 26, (1, .9, .74, .56, .38, .2), .35, 2, 4.0, 2, .0335, 0)
        j = Junta(); j.poe(P, F, C); j.solta(m)
        arv = pele(m); j = Junta()
        for k, (x, z, s) in enumerate(((.030, .024, .0045), (.038, .012, .0030), (.020, .036, .0030), (-.034, .030, .0035), (.010, -.040, .0035))):       # bolhinhas do ovo batido
            P, F = bola(s, s * .5, s, 8, 2); j.poe(P, F, "#FBDC78", pousa(arv, x, z)[0])
        j.solta(m)
        brilho(m, arv, -.028, -.024, .0034, 2.8, -.7); brilho(m, arv, -.012, -.040, .0020, 1.6, -.3)
    tigela("tigela_ovo", f)


def tigela_rosca():
    def f(m, R, r):
        P, F = monte_po(m, R, "#D6954A", "#A8662A")
        j = Junta(); salpica(j, P, F, 74, .0038, ["#E8B468", "#C27C34", "#F4CE90", "#8E4E1C"], r, filtro=MIOLO); j.solta(m, lim=50)
    tigela("tigela_rosca", f)


def tigela_tempura():
    def f(m, R, r):
        P, F, C, _ = redemoinho(R * 2, .0045, R * 2, "#F2DDB0", "#C9A668", 26, (1, .9, .74, .56, .38, .2), .35, 2, 5.0, 3, .0330, 0)
        j = Junta(); j.poe(P, F, C); j.solta(m)
        arv = pele(m); j = Junta()
        for x, z, s in ((.030, .020, .0050), (.018, -.034, .0042), (-.034, .022, .0045), (.044, -.008, .0032), (-.010, .042, .0036), (-.044, -.014, .0030)):       # gruminhos de farinha
            P, F = bola(s, s * .55, s * .85, 7, 2); j.poe(P, F, "#FCF4DE", pousa(arv, x, z)[0])
        for x, z, g in ((.004, .012, 20), (-.024, -.022, 60)):       # gelo
            P, F = bloco(.015, .012, .015, .0025); j.poe(P, F, "#A9D3DA", pousa(arv, x, z)[0] + [0, .0015, 0], giro(12, g, 10))
        j.solta(m, lim=50)
        brilho(m, arv, -.030, .002, .0026, 2.8, -.9)
    tigela("tigela_tempura", f)


def tigela_canela():
    def f(m, R, r):
        P, F = monte_po(m, R, "#E8C698", "#BE8248")
        j = Junta(); salpica(j, P, F, 60, .0028, ["#FFF4E0", "#FBE6C4", "#9A5220", "#FFF4E0"], r, filtro=MIOLO); j.solta(m, lim=50)
        for k, (x, g) in enumerate(((-.004, 32), (.010, 38))):       # paus de canela
            y = .0445 + .001 * k
            a = np.array([np.cos(np.radians(g)), 0, -np.sin(np.radians(g))]) * .026
            c = np.array([x, y, x * .9 - .002])
            j = Junta(); j.poe(*fio([c - a, c + a], .0048, 8, 1, None), "#8E4418")
            for s in (-1, 1):
                j.poe(*fio([c + a * s * 1.004, c + a * s * 1.012], .0024, 6, 1, None), "#4E220C")
            j.solta(m, lim=50)
    tigela("tigela_canela", f)


CONFEITO = ["#5A2A14", "#7E4426", "#3A1A0C", "#96582F"]


def tigela_granulado():
    def f(m, R, r):
        P, F = monte_po(m, R, "#4E2412", "#38180B", nl=20)
        j = Junta(); confeito(j, P, F, 60, .0120, .0017, CONFEITO, r, MIOLO); j.solta(m, lim=60)
    tigela("tigela_granulado", f)


# ===== DISCOS ===================================================================================
def tostado(n, R, r1, r2, seed, d=1.0):
    r = np.random.default_rng(seed)
    return [(R * q * np.cos(t), R * d * q * np.sin(t), r.uniform(r1, r2)) for q, t in Domo(1, 1, 1).espalha(n, .90, seed)]


def tortilha():
    m = comida("tortilha", alcance=.012, sombra=.35)
    forma = lambda t: tuple(.065 * (1 + .010 * np.sin(5 * t) + .008 * np.sin(8 * t + 1)) * np.array([np.cos(t), np.sin(t)]))
    alt = lambda x, z, q: .0042 + .0011 * ruido(x, z, .8) + .0004 * (q > .9)
    cor = lambda x, z, q, y: mistura("#E2A440", "#EFC070", .5 + .5 * ruido(x, z, .8)) * (1 - .12 * (q > .9))
    pao(m, forma, alt, cor, "#D49A30", tostado(17, .065, .0032, .0070, 3), ("#A0601A", "#D89A38"), 34)
    ajusta(m, .13, .006, .13).exportar()


def taco_pastor():
    m = comida("taco_pastor", alcance=.03, sombra=.42)
    R, rb, a0 = .065, .013, np.radians(74)
    vs = np.array([-.985, -.90, -.72, -.50, -.30, -.17, -.08, 0, .08, .17, .30, .50, .72, .90, .985])
    def fn(u, v):
        w = vs[int(round(v * 14))]
        x = R * np.sin((2 * u - 1) * np.pi / 2) * np.sqrt(1 - w * w)
        s, l = np.sign(w), abs(w) * R
        a = min(l / rb, a0)
        z, y = rb * np.sin(a), rb * (1 - np.cos(a))
        resto = max(l - rb * a0, 0)
        z += resto * np.cos(a0) + .0012 * np.sin(x * 95 + s) * suave(.5, 1, abs(w)); y += resto * np.sin(a0)
        return (x, y, s * z)
    p = m.grade("atlas", fn, 10, 14, esp=.0032, lim=70)
    p["P"][:, 1] -= p["P"][:, 1].min()
    fora = p["F"]
    nn = np.cross(p["P"][fora[:, 1]] - p["P"][fora[:, 0]], p["P"][fora[:, 2]] - p["P"][fora[:, 0]])
    p["cor"] = lambda L: mistura("#DC9C38", "#EFC070", .5 + .5 * ruido(L[:, 0], L[:, 1], .8))
    arv, j = pele(m), Junta()
    for s in (1, -1):
        for k, (x, y, q) in enumerate(((-.040, .034, .0060), (-.018, .020, .0070), (.010, .036, .0065), (.030, .020, .0060), (.044, .040, .0050), (-.010, .046, .0045), (.024, .048, .0045))):
            mancha(j, arv, x * s, y, q, "#9A5A18", "#D89A38", k, "z", s, estica=1.2, gira_=k)
    j.solta(m, faz_sombra=False)
    j = Junta(); r = np.random.default_rng(5)       # recheio
    P, F = bola(.046, .034, .0095, 12, 5); P = np.array(P); P[:, 1] = np.maximum(P[:, 1], 0)
    j.poe(P, F, "#8E2E10", (0, .012, 0)); j.solta(m)
    j = Junta()
    for k in range(17):
        u = -1 + 2 * (k + .5) / 17
        x = .049 * u; y = .013 + .036 * np.sqrt(max(1 - u * u * .92, 0)); z = [-.0085, .0085, 0][k % 3]
        P, F = bola(.0085, .0046, .0060, 6, 2)
        j.poe(P * (1 + r.uniform(-.12, .12, (len(P), 1))), F, np.array([linear(["#C8481A", "#A8340F", "#DE6A2A"][k % 3]) * (1.1 if p[1] > 0 else .8) for p in P]), (x, y, z), giro(r.uniform(-25, 25), r.uniform(0, 180), r.uniform(-25, 25)))
    for k, (u, z) in enumerate(((-.62, .006), (-.18, -.006), (.22, .008), (.60, -.004), (.0, .004))):
        P, F = bloco(.0105, .0080, .0085, 0, r, .15)
        j.poe(P, F, "#F4C030", (.049 * u, .0195 + .036 * np.sqrt(1 - u * u * .92), z), giro(15, k * 40, 12))
    for k, (u, z) in enumerate(((-.78, -.002), (-.42, -.007), (-.32, .009), (.08, -.009), (.40, .002), (.78, .005), (.44, .010))):
        P, F = bloco(.0062, .0050, .0060, 0, r, .15)
        j.poe(P, F, "#F6EEDF", (.049 * u, .0190 + .036 * np.sqrt(1 - u * u * .92), z), giro(20, k * 50, 14))
    for k, (u, z) in enumerate(((-.50, .001), (-.05, .010), (.32, -.006), (.68, .004), (-.26, -.002))):
        folhinha(j, (.049 * u, .0240 + .036 * np.sqrt(1 - u * u * .92), z), giro(14, k * 70, 12), .0072, "#3F9A34")
    j.solta(m, lim=50)
    ajusta(m, .13, .06, .05).exportar()


def tiras(id, medida, n, tam, cores, base, seed=1, tostado_=None, extra=None):
    """Carne fatiada: lascas gordinhas em cima do montinho."""
    m = comida(id, alcance=.015, sombra=.45)
    r = np.random.default_rng(seed)
    w, h, d_ = medida
    d = Domo(w * .86, h * .66, d_ * .82, p=2.4, q=.6, seed=seed)
    j = Junta(); j.poe(*d.malha(16, (1, .85, .5)), base); j.solta(m)
    j = Junta()
    for k, (rho, t) in enumerate(d.espalha(n, .97, seed)):
        P, F = bola(tam[0] / 2, tam[1] / 2, tam[2] / 2, 7, 2); P = np.array(P)
        P[:, 1] += tam[1] * .5 * np.cos(P[:, 0] / tam[0] * 3.0) - tam[1] * .4                                    # lasca arqueada
        P *= 1 + r.uniform(-.12, .12, (len(P), 1))
        c = linear(cores[r.integers(len(cores))])
        C = np.array([linear(tostado_) if tostado_ and abs(p[0]) > tam[0] * .36 else c * (1.12 if p[1] > 0 else .8) for p in P])
        q = P @ alinha(d.normal(rho, t) + r.normal(0, .25, 3), r.uniform(0, 6.28)).T + d.ponto(rho, t) + [0, tam[1] * .3, 0]
        q[:, 1] = np.maximum(q[:, 1], 0)
        j.poe(q, F, C)
    if extra:
        extra(j, d, r)
    j.solta(m, lim=65)
    ajusta(m, *medida).exportar()


def carne_pastor_monte():
    def e(j, d, r):
        cubos(j, d, 4, (.0070, .0055, .0060), ["#F4C030"], r, 0, .7, sobe=1.0)
    tiras("carne_pastor_monte", (.075, .025, .05), 20, (.020, .0062, .0115), ["#CE4C1A", "#B83A10", "#E0702C"], "#8A2A0E", 3, "#6E1E0C", e)


def frango_shawarma_monte():
    def e(j, d, r):
        for rho, t in d.espalha(5, .8, 3):
            folhinha(j, d.ponto(rho, t) + [0, .0075, 0], giro(10, r.uniform(0, 360), 10), .0055, "#3F8A34")
    tiras("frango_shawarma_monte", (.12, .025, .05), 24, (.027, .0062, .0125), ["#D8923C", "#C07626", "#EBB060"], "#8E4A14", 5, "#8A3E10", e)


def abacaxi_monte():
    m = comida("abacaxi_monte", alcance=.012, sombra=.4)
    r = np.random.default_rng(2)
    d = Domo(.040, .0085, .031, p=2.2, q=.6, seed=5)
    j = Junta(); j.poe(*d.malha(12, (1, .8, .4)), "#D89410"); j.solta(m)
    j = Junta()
    for k, (rho, t) in enumerate(d.espalha(13, .92, 3)):       # triangulinhos de abacaxi com a borda mais escura
        a, h = .0072, .0052
        c = [(-a * .35, -h / 2, 0), (a * .75, -h / 2, a * .72), (a * .95, -h / 2, 0), (a * .75, -h / 2, -a * .72)]
        P, F = convexo(np.array(c + [(x, -y, z) for x, y, z in c]), [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)])
        C = np.array([linear("#FADE70" if i % 4 == 0 else "#EFB01E") * (1 if y > 0 else .9) for i, (x, y, z) in enumerate(P)])
        q = P * r.uniform(.9, 1.15) @ alinha(d.normal(rho, t) + r.normal(0, .3, 3), r.uniform(0, 6.28)).T + d.ponto(rho, t) + [0, .0022, 0]
        q[:, 1] = np.maximum(q[:, 1], 0); j.poe(q, F, C)
    j.solta(m, lim=40)
    ajusta(m, .05, .018, .04).exportar()


def cebola_coentro_monte():
    m = comida("cebola_coentro_monte", alcance=.012, sombra=.4)
    r = np.random.default_rng(7)
    d = Domo(.044, .0080, .035, p=2.2, q=.6, seed=4)
    j = Junta(); j.poe(*d.malha(14, (1, .8, .4)), "#B8B884"); j.solta(m)
    j = Junta(); cubos(j, d, 30, (.0058, .0046, .0054), ["#F4ECDC", "#EADDCA", "#E2CCD0", "#F4ECDC"], r, 0, 1.0); j.solta(m, lim=40)
    j = Junta()
    for k, (rho, t) in enumerate(d.espalha(13, .95, 1)):
        folhinha(j, d.ponto(rho, t) + [0, .0048, 0], alinha(d.normal(rho, t) + r.normal(0, .25, 3), k * 1.3), .0062, ["#3F9A34", "#2F7D2A", "#5AAE44"][k % 3])
    j.solta(m, lim=60)
    ajusta(m, .05, .015, .04).exportar()


def queijo_coalho_monte():
    m = comida("queijo_coalho_monte", alcance=.012, sombra=.5)
    r = np.random.default_rng(5)
    d = Domo(.070, .0110, .051, p=2, q=.65, seed=8)
    j = Junta(); j.poe(*d.malha(16, (1, .85, .5)), "#CDA35A"); j.solta(m)
    j = Junta(); fios(j, d, 30, .019, .0031, ["#F2DDA6", "#EACE8C", "#F8E8BE"], r, 4, .8, .12, .92, 3, .002, vira=np.pi / 4, afina=.9)
    j.solta(m, lim=50)
    ajusta(m, .08, .018, .06).exportar()


def coco_ralado_monte():
    m = comida("coco_ralado_monte", alcance=.012, sombra=.5)
    r = np.random.default_rng(6)
    d = Domo(.070, .0110, .052, p=2, q=.65, seed=5)
    j = Junta(); j.poe(*d.malha(16, (1, .85, .5)), "#E6DAC2"); j.solta(m)
    j = Junta(); fios(j, d, 38, .024, .0017, ["#F6EEDF", "#EBDFCB", "#FBF5E9"], r, 3, .8, .9, 1.0, 4, .006)
    for rho, t in d.espalha(7, .9, 4):       # casquinha marrom na borda da lasca
        q = d.ponto(rho, t) + [0, .0022, 0]; g = r.uniform(0, 6.28); u = np.array([np.cos(g), .1, np.sin(g)]) * .008
        j.poe(*fio([q - u, q + [0, .0010, 0], q + u], .0016, 3, .8, .5), "#8A5630")
    j.solta(m, lim=50)
    ajusta(m, .08, .018, .06).exportar()


def tapioca_dobrada():
    m = comida("tapioca_dobrada", alcance=.02, sombra=.42)
    R, rb = .095, .0085
    vs = np.array([-.985, -.86, -.62, -.38, -.21, -.13, -.06, 0, .06, .13, .21, .34, .50, .68, .86, .985])
    r = np.random.default_rng(3)
    jit = r.normal(0, .0006, (16, 19))
    def fn(u, v):
        k, i = int(round(v * 15)), int(round(u * 14))
        w = vs[k]
        x = R * np.sin((2 * u - 1) * np.pi / 2) * np.sqrt(1 - w * w)
        l = w * R; a = np.clip(l / rb, -np.pi / 2, np.pi / 2)
        z, y = -rb * np.cos(a), rb + rb * np.sin(a)
        resto = max(abs(l) - rb * np.pi / 2, 0)
        z += resto
        if w > 0:
            q = resto / (R - rb * np.pi / 2)
            y += .0050 * np.sin(np.pi * min(q * 1.15, 1)) * (1 - (x / R) ** 2) + .0012 * np.sin(x * 70) * q
        return (x * (1 + .012 * np.sin(z * 90 + (1 if w > 0 else 3))), y + jit[k, i] * (w > .1), z)
    p = m.grade("atlas", lambda u, v: fn(1 - u, v), 14, 15, esp=.0042, lim=70)
    r2 = np.random.default_rng(1); gr = r2.uniform(-1, 1, len(p["P"]))
    p["cor"] = lambda L: mistura("#DCCBAA", "#F6EEDF", .62 + .38 * gr)
    a, b = p["P"].min(0), p["P"].max(0); p["P"] = p["P"] - [0, a[1], (a[2] + b[2]) / 2]
    arv, j = pele(m), Junta()
    for k, (x, z, q) in enumerate(((-.052, -.018, .0085), (-.022, .006, .0100), (.012, -.022, .0090), (.036, .002, .0090), (.066, -.022, .0070), (.004, .026, .0070), (-.050, .014, .0060), (-.018, -.030, .0060))):
        mancha(j, arv, x, z, q, "#D09A50", "#EACFA0", k, estica=1.4, gira_=k)
    j.solta(m, faz_sombra=False)
    j = Junta()       # recheio aparecendo na abertura: queijo derretido e coco
    zf = m.pecas[0]["P"][:, 2].max()
    for k in range(21):
        t = np.radians(18 + 144 * (k + .5) / 21)
        q = np.array([.0905 * np.cos(t), .0110 + r.uniform(-.0015, .0015), zf - .0915 + .0895 * np.sin(t)])
        n = np.array([np.cos(t), 0, np.sin(t)])
        if k % 3 != 1:
            P, F = bola(.0085, .0058, .0062, 6, 2); P = P * (1 + r.uniform(-.12, .12, (len(P), 1)))
            j.poe(P, F, np.array([linear("#F2BE4C") * (1.08 if p[1] > 0 else .84) for p in P]), q, giro(0, 90 - np.degrees(t), 0))
        else:
            for s in (-1, 1):
                u = np.array([n[2], .25 * s, -n[0]]) * .008
                j.poe(*fio([q - u + n * .003, q + n * .006 + [0, .001, 0], q + u + n * .003], .0018, 3, .8, .5), "#FBF5E9")
    j.solta(m, lim=60)
    ajusta(m, .19, .03, .10).exportar()


MOR = [(0, 1.0), (.42, .68), (.84, .05), (.80, -.52), (.36, -.74), (-.36, -.74), (-.80, -.52), (-.84, .05), (-.42, .68)]


def morango(j, pos, R, s=.013, e=.0052):
    """Fatia de morango no comprido: ponta em +Z, miolo claro."""
    fatia(j, [(x * s * .82, z * s) for x, z in MOR], e, [(1, "#C81E1A", 0), (.78, "#E8503E", .0), (.40, "#F8C8B0", -s * .06)], "#C01A18", pos, R)
    RR = np.asarray(R)
    for x, z in ((-.62, .06), (.62, .06), (-.55, -.36), (.55, -.36), (0, .82), (.36, .48), (-.36, .48)):       # sementinhas
        j.poe([(0, 0, .10 * s), (.055 * s, 0, 0), (0, 0, -.10 * s), (-.055 * s, 0, 0)], [(0, 1, 2, 3)], "#F4C860", np.array(pos) + RR @ [x * s * .82, e + .0010, z * s], R)


def morango_monte():
    m = comida("morango_monte", alcance=.015, sombra=.4)
    j = Junta()
    for x, y, z, rx, g, rz in ((-.026, .0005, .014, -8, 25, 4), (.004, .0005, .020, -8, -10, -4), (.028, .0005, .010, -8, -50, -5), (-.022, .0010, -.018, 10, 140, 4), (.012, .0005, -.020, 10, 200, -6)):
        morango(j, (x, y + .002, z), giro(0, g, 0) @ giro(rx, 0, rz), .0145)
    for x, y, z, rx, g, rz in ((-.010, .0085, .003, -10, 60, 10), (.014, .0090, .000, -12, -30, -8)):
        morango(j, (x, y, z), giro(0, g, 0) @ giro(rx, 0, rz), .0145)
    j.solta(m, lim=45)
    ajusta(m, .08, .025, .07).exportar()


def creme_avela_colherada():
    m = comida("creme_avela_colherada", alcance=.012, sombra=.38)
    P, F, C, d = redemoinho(.068, .0125, .058, "#6A3418", "#38180A", amp=.17, seed=4, irreg=.11, torce=4.2)
    j = Junta(); j.poe(P, F, C); j.solta(m)
    arv = pele(m)
    brilho(m, arv, -.012, -.010, .0021, 3.2, -.7, cor="#D8A078"); brilho(m, arv, .013, .008, .0014, 2.6, -.9, cor="#D8A078")
    ajusta(m, .07, .015, .06).exportar()


def crepe_dobrado():
    m = comida("crepe_dobrado", alcance=.02, sombra=.42)
    A, R = np.radians(37), .130
    e, dy = .0022, .0048
    cam = []                  # caminho em zigue-zague: (ângulo -1..1, altura)
    for k in range(3):
        us = np.linspace(-1, 1, 7) * (1 if k % 2 == 0 else -1)
        cam += [(u, k * dy) for u in us]
        if k < 2:
            s = us[-1]; cam += [(s * (1 + .045), k * dy + dy / 2)]
    nu = len(cam) - 1
    rs = [.012, .040, .075, .105, .124, .130]
    def fn(u, v):
        a, y = cam[int(round(u * nu))]; q = rs[int(round(v * 5))]
        camada = round(y / dy)
        ang = a * A * (1 - .03 * camada)
        q2 = q * (1 - .022 * camada) if q > .1 else q
        y += .0016 * (.5 + .5 * np.sin(a * 6 + camada * 2)) * suave(.05, .13, q) + .0014 * suave(.05, 0, q)
        return (q2 * np.sin(ang), y + e, q2 * np.cos(ang) - R / 2)
    p = m.grade("atlas", fn, nu, 5, esp=e, lim=60)
    p["cor"] = lambda L: mistura("#E0A248", "#F4D08A", .5 + .5 * ruido(L[:, 0], L[:, 2], .9)) * (1 - .16 * suave(.050, .064, L[:, 2] + 0 * L[:, 0]))[:, None]
    p["P"][:, 1] -= p["P"][:, 1].min()
    arv, j = pele(m), Junta()
    r = np.random.default_rng(2)
    for k in range(20):       # rendado do crepe
        q, a = R * np.sqrt(r.uniform(.05, .85)), r.uniform(-.86, .86) * A
        mancha(j, arv, q * np.sin(a), q * np.cos(a) - R / 2, r.uniform(.0028, .0060), "#B4681E", "#DDA04A", k, n=8, estica=1.2, gira_=k)
    j.solta(m, faz_sombra=False)
    j = Junta()
    for k, a in enumerate((-.74, -.40, -.05, .30, .66)):       # morangos saindo pela borda
        g = a * A
        q = .1235 * (1 + .012 * (k % 2))
        morango(j, (q * np.sin(g), .0082 - .002 * (k % 2), q * np.cos(g) - R / 2 - .002), giro(0, np.degrees(g) + (8 if k % 2 else -8), 0) @ giro(-5, 0, 0), .0145, .0045)
    morango(j, (-.012, .0152, .012), giro(0, 200, 0) @ giro(0, 0, 3), .0135, .0042)
    morango(j, (.013, .0152, .018), giro(0, 150, 0) @ giro(0, 0, -3), .0135, .0042)
    j.solta(m, lim=45)
    arv = pele(m); j = Junta()       # fio de chocolate
    zz = [((-1) ** k * (.010 + .0062 * k), -.038 + .0105 * k) for k in range(8)]
    pts = []
    for (x0, z0), (x1, z1) in zip(zz, zz[1:]):
        for t in np.linspace(0, 1, 5)[:-1]:
            h = pousa(arv, x0 + (x1 - x0) * t, z0 + (z1 - z0) * t)[0]
            pts.append(h + [0, .0005, 0])
    j.poe(*fio(pts, .0016, 4, .7, .4), "#5A2A14"); j.solta(m, faz_sombra=False)
    ajusta(m, .16, .02, .13).exportar()


def pao_sirio():
    m = comida("pao_sirio", alcance=.012, sombra=.35)
    forma = lambda t: tuple(.10 * (1 + .010 * np.sin(4 * t) + .007 * np.sin(7 * t + 1)) * np.array([np.cos(t), np.sin(t)]))
    alt = lambda x, z, q: .0040 + .0012 * ruido(x, z, .6) + .0006 * (q > .9)
    cor = lambda x, z, q, y: mistura("#E2B878", "#F4DCB0", .5 + .5 * ruido(x, z, .6)) * (1 - .10 * (q > .9))
    pao(m, forma, alt, cor, "#CE9C58", tostado(21, .10, .0040, .0100, 5), ("#A8642A", "#DCA662"), 38, (.96, .84, .66, .46, .24))
    ajusta(m, .20, .006, .20).exportar()


def picles_monte():
    m = comida("picles_monte", alcance=.012, sombra=.4)
    r = np.random.default_rng(4)
    d = Domo(.066, .0070, .022, p=2.4, q=.6, seed=3)
    j = Junta(); j.poe(*d.malha(14, (1, .8, .4)), "#A82858"); j.solta(m)
    j = Junta()
    for k, (rho, t) in enumerate(d.espalha(16, .95, 3)):       # palitos de nabo rosa e pepino
        P, F = bloco(.019, .0048, .0052, .0009, r, .10)
        verde = k % 4 == 1
        C = np.array([linear("#8FAE3C" if verde else "#E0407C") * (1.15 if p[1] > 0 else .85) if abs(p[0]) < .0088 else linear("#D4E08C" if verde else "#F6A8C4") for p in P])
        q = P @ (giro(r.uniform(-8, 8), r.uniform(-50, 50), 0) if k % 3 else giro(0, r.uniform(50, 80), 0) * [.75, 1, 1]).T + d.ponto(rho, t) + [0, .0022 + .0018 * (k % 3 == 0), 0]
        q[:, 1] = np.maximum(q[:, 1], 0); j.poe(q, F, C)
    j.solta(m, lim=50)
    ajusta(m, .08, .015, .03).exportar()


def shawarma_rolo():
    m = comida("shawarma_rolo", alcance=.03, sombra=.42)
    n = 22
    def anel(q, z, passo=.0024):      # contorno em caracol: a emenda do pão aparece
        return [((q + passo * i / n) * np.cos(i * pi2 / n + .9), (q + passo * i / n) * np.sin(i * pi2 / n + .9), z) for i in range(n)]
    cz = .026
    secs = [anel(.0235, -.030), anel(.0238, .000), anel(.0236, .035), anel(.0240, .070), anel(.0236, .088), anel(.0222, .0915), anel(.0200, .0915), anel(.0195, .083)]
    corp = lambda L: mistura("#CF9748", "#F0CE94", .5 + .5 * ruido(L[:, 0] * .4 + L[:, 1], L[:, 2], .5)) * (1 - .10 * suave(.080, .092, L[:, 2]))[:, None]
    m.loft("atlas", secs, tampas=(False, False), pos=(0, cz, 0), cor=corp, lim=60)
    m.torno("atlas", [(.0200, 0), (0, 0)], (0, cz, .0845), rot=(90, 0, 0), lados=16, cor="#7A3E16")
    arv, j = pele(m), Junta()
    for k, (x, z, q) in enumerate(((-.010, .016, .0070), (.010, .030, .0075), (-.006, .046, .0065), (.012, .060, .0070), (-.012, .070, .0060), (.002, .080, .0050))):
        mancha(j, arv, x, z, q, "#94521C", "#CB8A3E", k, estica=1.5, gira_=k)
    for k, (z, y, q) in enumerate(((.020, .024, .0065), (.046, .032, .0065), (.070, .022, .0060))):
        for s in (1, -1):
            mancha(j, arv, z, y, q, "#94521C", "#CB8A3E", k + 9, "x", s, estica=1.4, gira_=k)
    j.solta(m, faz_sombra=False)
    # recheio na ponta aberta
    j, r = Junta(), np.random.default_rng(3)
    its = [("frango", 0, 0), ("frango", .010, .3), ("picles", .0105, 1.35), ("frango", .0115, 2.4), ("molho", .010, 3.4), ("frango", .0115, 4.3), ("picles", .0110, 5.3), ("verde", .0135, 0.9), ("verde", .0140, 2.9), ("verde", .0135, 4.9)]
    for k, (t, q, a) in enumerate(its):
        c = (q * np.cos(a), cz + q * np.sin(a), .0885)
        if t == "verde":
            folhinha(j, (c[0], c[1], .0945), giro(80, 0, k * 50), .0075, "#4B9A3A"); continue
        cor = {"frango": "#D8923C", "picles": "#E0407C", "molho": "#F8F0DE"}[t]
        P, F = bola(.0078, .0070, .0062, 7, 3) if t != "picles" else bloco(.0060, .0075, .012, .0012)
        P = np.array(P) * (1 + r.uniform(-.10, .10, (len(P), 1)))
        j.poe(P, F, linear(cor) * (1.08 if k % 2 else .95), c, giro(0, 0, k * 35))
    j.solta(m, lim=60)
    # papel: listras tomate, borda em bico e ponta torcida
    N = 24
    ps = [(.0262, .012, 1), (.0268, .004, 1), (.0270, -.008, 0), (.0270, -.0095, 1), (.0270, -.0150, 0), (.0268, -.0165, 1), (.0268, -.045, 1), (.0262, -.070, 1), (.0225, -.082, 1), (.0120, -.0885, 1), (.0090, -.0905, 1), (.0135, -.0985, 1)]
    P, C, ci = [], [], []
    for k, (q, z, _) in enumerate(ps):
        for i in range(N):
            t = i * pi2 / N
            zz = z + (.0065 if i % 2 else -.0045) * (k == 0)
            f = 1 + (.10 * (-1) ** i * suave(-.066, -.090, z)) + .010 * np.sin(3 * t + z * 60)
            P.append((q * f * np.cos(t), cz + .0010 + q * f * np.sin(t) * (1 if z > -.08 else 1), zz))
    F = [(k * N + i, k * N + (i + 1) % N, (k + 1) * N + (i + 1) % N, (k + 1) * N + i) for k in range(len(ps) - 1) for i in range(N)]
    F = [f[::-1] for f in F] if por_fora(P, F + [tuple(range(N))[::-1], tuple(range(len(P) - N, len(P)))])[1][0] != F[0] else F
    P = np.array(P)
    j = Junta()
    for k in range(len(ps) - 1):
        j.poe(P, F[k * N:(k + 1) * N], TOMATE if k in (2, 3, 4, ) else "#F1E4CC")
    j.poe(P - [0, 0, .0004], [tuple(range(len(P) - N, len(P)))], "#D8C6A4")
    j.solta(m, lim=60)
    T = np.concatenate([p["P"] for p in m.pecas]); 
    ajusta(m, .055, .055, .19).exportar()


# ===== DOCES ====================================================================================
def leite_condensado_lata():
    m = comida("leite_condensado_lata", alcance=.03, sombra=.40)
    n, me = 26, "#B9C0C2"
    m.torno("atlas", [(0, .0010), (.0250, .0010), (.0262, 0), (.0275, .0014), (.0268, .0032)], lados=n, cor=me, lim=50)
    m.torno("atlas", [(.0268, .0032), (.0268, .0230)], lados=n, cor=PETROLEO)
    m.torno("atlas", [(.0268, .0230), (.0268, .0265)], lados=n, cor=MOSTARDA)
    m.torno("atlas", [(.0268, .0265), (.0268, .0560)], lados=n, cor="#F2E6CE")
    m.torno("atlas", [(.0268, .0560), (.0275, .0578), (.0270, .0600), (.0256, .0600), (.0250, .0560)], lados=n, cor=me, lim=50)
    m.torno("atlas", [(.0250, .0565), (.018, .0572), (0, .0572)], lados=n, lim=80, cor=lambda L: mistura("#F8E8C0", "#E6CC90", suave(.012, .025, np.hypot(L[:, 0], L[:, 2]))))
    j = Junta()
    for a in (90, 270):       # gota de leite no rótulo
        gota = [(0, .0135), (.0036, .0070), (.0062, .0010), (.0058, -.0040), (.0030, -.0070), (0, -.0078), (-.0030, -.0070), (-.0058, -.0040), (-.0062, .0010), (-.0036, .0070)]
        no_cilindro(j, [(x * 1.45, y * 1.35) for x, y in gota], .0268, .0265, TOMATE, a, .0005)
        no_cilindro(j, [(x * .98, y * .92 - .0004) for x, y in gota], .0268, .0265, "#FFF8EA", a, .0010)
    j.solta(m, faz_sombra=False)
    # o fio que escorreu pela borda
    j = Junta()
    j.poe(*fio([(.0170, .0572, .0130), (.0205, .0600, .0165), (.0218, .0602, .0178), (.0224, .0560, .0184), (.0222, .0480, .0182), (.0222, .0430, .0182)], [.0030, .0032, .0030, .0026, .0028, .0036], 6, .8, .7), "#FAEBC6")
    j.solta(m)
    arv = pele(m); brilho(m, arv, -.009, -.008, .0018, 2.6, -.7, cor="#FFFFFF")
    ajusta(m, .055, .06, .055).exportar()


def cacau_potinho():
    m = comida("cacau_potinho", alcance=.03, sombra=.40)
    n = 24
    m.torno("atlas", [(0, .001), (.026, .001), (.028, 0), (.0325, .004), (.0345, .012), (.0345, .026)], lados=n, cor=LOUCA, lim=60)
    m.torno("atlas", [(.0345, .026), (.0345, .030)], lados=n, cor=TOMATE)
    m.torno("atlas", [(.0345, .030), (.0335, .035), (.0350, .0375), (.0338, .039), (.0318, .0375), (.0315, .032)], lados=n, cor=LOUCA, lim=60)
    j = Junta()
    d = Domo(.0640, .0145, .0640, p=1.7, q=.85, seed=2, y0=.0350, irreg=0); P, F = d.malha(20, (1, .85, .62, .36, .16)); r = np.random.default_rng(1)
    P = np.array(P); P[:, 1] += .0010 * ruido(P[:, 0], P[:, 2], 2)
    j.poe(P, F, np.array([mistura("#46200E", "#6C3A1C", suave(.036, .048, p[1])) for p in P]))
    salpica(j, P, F, 26, .0016, ["#8E5430", "#6A3820", "#4E2410"], r); j.solta(m, lim=70)
    j = Junta()
    for a in (90, 270):       # cacau desenhado no pote
        no_cilindro(j, roda(.0100, .0062, 14), .0345, .0150, "#A8501C", a, .0005)
        no_cilindro(j, roda(.0085, .0014, 10), .0345, .0150, "#E08A3C", a, .0010)
        no_cilindro(j, [(.0085, .0010), (.0135, .0060), (.0070, .0065)], .0345, .0165, "#4B8C38", a, .0012)
    j.solta(m, faz_sombra=False)
    ajusta(m, .07, .05, .07).exportar()


def manteiga_cubo():
    m = comida("manteiga_cubo", alcance=.015, sombra=.32)
    j = Junta()
    for x, w, g in ((-.0045, .0255, 0), (.0135, .0065, -7)):       # cubo com a fatia já cortada
        P, F = bloco(w, .024, .029, .0028)
        j.poe(P, F, np.array([mistura("#E8B030", "#F8D468", suave(-.010, .012, p[1])) for p in P]), (x, .012 + (.0003 if g else 0), 0), giro(0, 0, g))
    j.solta(m, lim=50)
    brilho(m, pele(m), -.006, -.005, .0016, 3.0, -.4, cor="#FFF2BC")
    ajusta(m, .035, .025, .03).exportar()


def brigadeiro(gran):
    m = comida("brigadeiro_" + ("granulado" if gran else "bola"), alcance=.015, sombra=.34)
    P, F = bola(.015, .014, .015, 14, 6); P = np.array(P)
    P[:, 1] = np.maximum(P[:, 1], -.0128)
    j = Junta(); j.poe(P, F, np.array([mistura("#2A1108", "#5C2E18", suave(-.012, .014, p[1])) for p in P])); j.solta(m)
    if gran:
        j, r = Junta(), np.random.default_rng(5)
        confeito(j, P, F, 43, .0052, .00085, CONFEITO, r, lambda q, k: k[1] > -.75); j.solta(m, lim=60)
    else:
        brilho(m, pele(m), -.0045, -.0035, .0017, 2.0, -.7, cor="#E8B890")
    ajusta(m, .03, .028, .03).exportar()


def brigadeiro_bola(): brigadeiro(False)
def brigadeiro_granulado(): brigadeiro(True)


def forminha():
    m = comida("forminha", alcance=.015, sombra=.45)
    n = 40
    P, C = [], []
    perf = [(.0115, .0006, 0), (.0122, .0012, .02), (.0150, .0085, .05), (.0176, .0160, .06)]
    for dentro in (0, 1):
        for q, y, a in perf:
            for i in range(n):
                k = q * (1 + a * (-1) ** i) - .0005 * dentro
                P.append((k * np.cos(i * pi2 / n), y + .0003 * dentro * (y < .01), k * np.sin(i * pi2 / n)))
                C.append(linear("#D2452A" if i % 2 else "#F08468") if not dentro else linear("#F4A48C" if i % 2 else "#DD6A50"))
    F = []
    for k in range(3):
        for i in range(n):
            j_ = (i + 1) % n
            F.append((k * n + j_, k * n + i, (k + 1) * n + i, (k + 1) * n + j_))
            b = 4 * n
            F.append((b + k * n + i, b + k * n + j_, b + (k + 1) * n + j_, b + (k + 1) * n + i))
    F += [tuple(range(n)), tuple(range(4 * n, 5 * n))[::-1]] + [(3 * n + (i + 1) % n, 3 * n + i, 7 * n + i, 7 * n + (i + 1) % n) for i in range(n)]
    P, F = por_fora(P, F)
    v = P[F[0][1]] - P[F[0][0]], P[F[0][2]] - P[F[0][0]]
    if np.cross(*v) @ P[F[0][0]] < 0:
        F = [f[::-1] for f in F]
    j = Junta(); j.poe(P, F, np.array(C)); j.solta(m, lim=30)
    ajusta(m, .036, .016, .036).exportar()


def pratinho(id, R, h, filete, onda=0, n=40, centro=LOUCA_DENTRO):
    m = comida(id, alcance=.04, sombra=.42); m.louca = None
    k, a = R / .150, h / .025
    esc = (lambda t: 1 + onda * (abs(np.cos(t * 6)) - .6)) if onda else None
    def anel(p, cor, corte=.09):
        P, F = [], []
        P, F = gira([(x * k, y * a) for x, y in p], n)
        q = np.hypot(P[:, 0], P[:, 2])
        if esc:
            t = np.arctan2(P[:, 2], P[:, 0]); s = 1 + (np.array([esc(i) for i in t]) - 1) * suave(corte * k, .15 * k, q)
            P = P * np.c_[s, np.ones(len(P)), s]
        j = Junta(); j.poe(P, F, cor if isinstance(cor, str) else cor(q)); j.solta(m, lim=60)
    anel([(0, .003), (.082, .003), (.086, 0), (.094, 0), (.099, .005), (.138, .0165), (.1492, .0215), (.150, .0238), (.1478, .025), (.1440, .0246)], LOUCA)
    anel([(.1440, .0246), (.1330, .0212)], filete)
    anel([(.1330, .0212), (.108, .0125), (.094, .0073), (0, .007)], lambda q: mistura(LOUCA_FUNDA, centro, np.abs(q / k - .100) / .012))
    return m


def prato_doces():
    ajusta(pratinho("prato_doces", .11, .02, "#D9686C", .055, 48), .22, .02, .22).exportar()


def prato_sobremesa():
    m = pratinho("prato_sobremesa", .10, .018, PETROLEO, 0, 38)
    ajusta(m, .20, .018, .20).exportar()


def acai_tigela():
    m = comida("acai_tigela", alcance=.06, sombra=.40)
    n = 28
    fib = lambda L: mistura("#6A3C1E", "#94592E", .5 + .5 * np.sin(np.arctan2(L[:, 2], L[:, 0]) * 7 + L[:, 1] * 160))
    m.torno("atlas", [(0, .003), (.028, .003), (.031, 0), (.037, .002), (.055, .014), (.070, .032), (.0775, .052), (.0800, .064)], lados=n, cor=fib, lim=70)
    m.torno("atlas", [(.0800, .064), (.0792, .0668), (.0765, .0672)], lados=n, cor="#4E2812", lim=60)
    m.torno("atlas", [(.0765, .0672), (.0725, .0665), (.0705, .060)], lados=n, cor="#F2E8D4", lim=60)
    P, F, C, _ = redemoinho(.1440, .0150, .1440, *(("#331239", "#1B0920") if LUZ_DO_JOGO else ("#5A2654", "#2A0E28")), 28, (1, .93, .82, .68, .52, .36, .2), .16, 3, 3.2, 1, .0590, 0, .55)
    j = Junta(); j.poe(P, F, C); j.solta(m)
    arv = pele(m)
    brilho(m, arv, -.028, -.022, .0036, 2.8, -.7, cor="#B98AB0"); brilho(m, arv, -.008, -.040, .0022, 2.2, -.4, cor="#B98AB0")
    ajusta(m, .16, .075, .16).exportar()


def banana_rodelas_monte():
    m = comida("banana_rodelas_monte", alcance=.012, sombra=.35)
    j = Junta()
    for k, (x, y, z, rx, rz) in enumerate(((-.023, 0, .010, 0, 0), (.000, 0, .015, 0, 0), (.023, 0, .009, 0, 0), (-.014, 0, -.012, 0, 0), (.012, 0, -.013, 0, 0), (-.010, .0068, .002, 10, 8), (.012, .0070, .002, 6, -10))):
        R = giro(rx, k * 50, rz)
        fatia(j, roda(.0118, .0114, 11, .012, k), .0068, [(1, "#F0D07A", 0), (.86, "#F8E6AE", 0), (.42, "#EBCB78", 0)], "#E8C050", (x, y, z), R)
        for a in (0, 2.1, 4.2):
            T = [np.array([.0026 * np.cos(a) + u, .0068 + .0012, .0026 * np.sin(a) + v]) for u, v in roda(.0008, .0008, 5)]
            j.poe(T, [(4, 3, 2, 1, 0)], "#7A4A20", (x, y, z), R)
    j.solta(m, lim=45)
    ajusta(m, .07, .02, .05).exportar()


def granola_monte():
    m = comida("granola_monte", alcance=.012, sombra=.45)
    r = np.random.default_rng(6)
    d = Domo(.062, .012, .043, p=2.1, q=.65, seed=9)
    j = Junta(); j.poe(*d.malha(16, (1, .85, .5)), "#9A5C22"); j.solta(m)
    j = Junta()
    for k, (rho, t) in enumerate(d.espalha(44, 1.0, 5)):
        tipo = k % 11
        if tipo in (3, 9):
            f, c = (.0040, .0030, .0032, 5, 2), "#4A1E22"       # uva-passa
        elif tipo == 6:
            f, c = (.0058, .0020, .0034, 6, 2), "#8E4A1C"       # amêndoa
        elif tipo == 1:
            f, c = (.0034, .0026, .0030, 5, 2), "#C22A28"       # cranberry
        else:
            s = r.uniform(.0034, .0048); f, c = (s * 1.15, s * .38, s * .85, 6, 1), ["#E6B25A", "#D2923A", "#F2CC82", "#C07C2C"][r.integers(4)]
        P, F = bola(*f)
        q = np.array(P) @ alinha(d.normal(rho, t) + r.normal(0, .30, 3), r.uniform(0, 6.28)).T + d.ponto(rho, t) + [0, .0012, 0]
        q[:, 1] = np.maximum(q[:, 1], 0); j.poe(q, F, c)
    j.solta(m, lim=60)
    ajusta(m, .07, .02, .05).exportar()


def mel_pote():
    m = comida("mel_pote", alcance=.035, sombra=.36)
    n = 26
    mel = lambda L: mistura("#C8700A", "#F2A61C", suave(.0, .055, L[:, 1]))
    m.torno("atlas", [(0, .001), (.020, .001), (.0225, 0), (.0275, .005), (.0300, .016), (.0300, .036), (.0275, .047), (.0232, .053), (.0222, .056)], lados=n, cor=mel, lim=70)
    m.torno("atlas", [(.0222, .056), (.0245, .0565), (.0245, .0590), (.0222, .0595)], lados=n, cor="#F6CE78", lim=50)
    m.torno("atlas", [(.0222, .0590), (.0262, .0600), (.0268, .0620), (.0268, .0740), (.0255, .0762), (.0, .0762)], lados=n, cor="#B4743C", lim=50)
    m.torno("atlas", [(.0070, .0760), (.0078, .0785), (.0060, .0800), (0, .0800)], lados=12, cor="#8A5228", lim=60)
    j = Junta()
    for a in (90, 270):       # rótulo com favo
        L = [(.0135 * np.sign(np.cos(t)) * abs(np.cos(t)) ** .5, .0110 * np.sign(np.sin(t)) * abs(np.sin(t)) ** .5) for t in np.arange(20) * pi2 / 20]
        no_cilindro(j, L, .0300, .026, "#FBEFD2", a, .0008)
        hexa = lambda s: [(s * np.cos(t), s * np.sin(t)) for t in np.arange(6) * np.pi / 3 + np.pi / 6]
        for x, y in ((-.0044, .0230), (.0044, .0230), (0, .0306)):
            no_cilindro(j, hexa(.0044), .0300, y, "#E09A18", a - np.degrees(x / .03), .0013)
            no_cilindro(j, hexa(.0027), .0300, y, "#F8C83C", a - np.degrees(x / .03), .0017)
    no_cilindro(j, [(-.0016, 0), (.0016, 0), (.0016, .018), (-.0016, .018)], .0298, .018, "#FBD988", 138, .0006)
    j.solta(m, faz_sombra=False)
    ajusta(m, .06, .08, .06).exportar()


def ramequim_creme():
    m = comida("ramequim_creme", alcance=.03, sombra=.40)
    n = 48
    can = lambda t: 1 - .028 * (int(round(t / pi2 * n)) % 2)       # canelado
    j = Junta(); j.poe(*gira([(0, .001), (.040, .001), (.0425, 0), (.0455, .0030), (.0482, .0340)], n, can), LOUCA); j.solta(m, lim=35)["fixa"] = True
    m.torno("atlas", [(.0474, .0340), (.0496, .0355), (.0500, .0415), (.0490, .0445), (.0476, .0450), (.0462, .0440), (.0455, .0395)], lados=n // 2, cor=LOUCA, lim=60)
    m.torno("atlas", [(.0458, .0400), (.0425, .0400), (0, .0400)], lados=n // 2, lim=80, cor=lambda L: mistura("#F6DC96", "#E2B24E", suave(.036, .046, np.hypot(L[:, 0], L[:, 2]))))
    j, arv = Junta(), pele(m); r = np.random.default_rng(3)
    for k in range(13):       # pontinhos de baunilha
        a, q = k * 2.4, .037 * np.sqrt((k + .5) / 13)
        mancha(j, arv, q * np.cos(a), q * np.sin(a), r.uniform(.0007, .0011), "#8A5A22", None, k, n=5, sobe=.0003)
    j.solta(m, faz_sombra=False)
    ajusta(m, .10, .045, .10).exportar()


def biscoito(j, L, h, w, cor, pos=(0, 0, 0), R=None, na=12):
    """Biscoito champagne deitado em X, com cinturinha e pontas redondas."""
    P = []
    secs = [(-.5, .30), (-.485, .62), (-.44, .90), (-.36, 1.0), (-.18, .955), (0, .93), (.18, .955), (.36, 1.0), (.44, .90), (.485, .62), (.5, .30)]
    for x, e in secs:
        for a in np.arange(na) * pi2 / na:
            c, s = np.cos(a), np.sin(a)
            y = np.sign(s) * abs(s) ** .8 * h / 2 * (e ** .6)
            P.append((x * L, h / 2 + (y if s > 0 else y * 1.0), np.sign(c) * abs(c) ** .8 * w / 2 * e))
    F = [(k * na + i, k * na + (i + 1) % na, (k + 1) * na + (i + 1) % na, (k + 1) * na + i) for k in range(len(secs) - 1) for i in range(na)]
    F += [tuple(range(na))[::-1], tuple(range(len(P) - na, len(P)))]
    P, F = por_fora(P, F)
    Q = j.poe(P, F, cor(P), pos, R)
    return Q, F


def biscoito_champagne():
    m = comida("biscoito_champagne", alcance=.012, sombra=.36)
    j = Junta()
    P, F = biscoito(j, .10, .0195, .030, lambda P: mistura("#C07A2C", "#EDC07A", suave(.002, .013, P[:, 1])))
    j.solta(m)
    j, r = Junta(), np.random.default_rng(2)
    salpica(j, P, F, 60, .0013, ["#FFF6E4", "#FBE9C8"], r, (1, .8, 1), filtro=lambda q, k: k[1] > .25); j.solta(m, lim=40)
    ajusta(m, .10, .02, .03).exportar()


def tiramisu_base():
    m = comida("tiramisu_base", alcance=.015, sombra=.42)
    j, r = Junta(), np.random.default_rng(1)
    PF = []
    for k in range(4):
        PF.append(biscoito(j, .098 + .002 * (k % 2), .020, .0395, lambda P, k=k: mistura("#241108", "#583820", suave(.004, .021, P[:, 1] + .0016 * np.sin(P[:, 0] * 150 + k * 2))), (-.0488 + .0325 * k, 0, 0), giro(0, 90, 0), 12))
    j.solta(m)
    j = Junta()
    for P, F in PF:
        salpica(j, P, F, 6, .0014, ["#8A6038", "#744A2A"], r, (1, .6, 1), filtro=lambda q, k: k[1] > .6)
    j.solta(m, lim=40)
    ajusta(m, .13, .02, .10).exportar()


def mascarpone_camada():
    m = comida("mascarpone_camada", alcance=.02, sombra=.45)
    sup = lambda c: np.sign(c) * abs(c) ** (2 / 5.0)
    forma = lambda t: (.065 * sup(np.cos(t)) * (1 + .010 * np.sin(9 * t)), .050 * sup(np.sin(t)) * (1 + .012 * np.sin(7 * t + 1)))
    onda = lambda x, z: np.sin(x * 190 + 1.6 * np.sin(z * 60))       # ondas da espátula
    alt = lambda x, z, q: (.0135 + .0024 * onda(x, z) * suave(1, .86, q)) * (1 if q < .99 else .9)
    cor = lambda x, z, q, y: mistura("#DCC79C", "#FAF0D8", .55 + .45 * onda(x, z) * suave(1, .86, q))
    j = Junta(); P, F, C = disco(forma, alt, cor, "#EBDAB4", 44, (.965, .90, .78, .64, .48, .30, .14), .985); j.poe(P, F, C); j.solta(m, lim=70)
    ajusta(m, .13, .018, .10).exportar()


# ===== pedidas depois do documento ==============================================================
def cebola_fatiada_monte():
    m = comida("cebola_fatiada_monte", alcance=.012, sombra=.42)
    r = np.random.default_rng(4)
    d = Domo(.074, .0100, .064, p=2.2, q=.6, seed=6)
    j = Junta(); j.poe(*d.malha(16, (1, .85, .5)), "#C9BC8C"); j.solta(m)
    j = Junta()
    for k, (rho, t) in enumerate(d.espalha(17, .92, 3)):       # meias-luas: arco fino, mais claro no meio
        R, g, tb = r.uniform(.0115, .0165), r.uniform(0, 6.28), r.uniform(-.0010, .0022)
        c = d.ponto(rho, t)
        pts = []
        for a in np.linspace(-1.35, 1.35, 7):
            x, z = c[0] + R * (np.cos(a + g) - .6 * np.cos(g)), c[2] + R * (np.sin(a + g) - .6 * np.sin(g))
            pts.append((x, altura(d, x, z) + .0024 + tb * a / 1.35 + .0008 * (k % 3), z))
        P, F = fio(pts, .0024, 4, 1.15, .35, np.pi / 4)
        P[:, 1] = np.maximum(P[:, 1], 0)
        C = np.array([mistura(["#EADFB4", "#E3D3A0", "#E6C8CC"][k % 3], "#FBF6E8", 1 - abs(i // 4 - 3) / 3) for i in range(len(P))])
        j.poe(P, F, C)
    j.solta(m, lim=55)
    ajusta(m, .09, .02, .08).exportar()


def goma_monte():
    m = comida("goma_monte", alcance=.015, sombra=.5)
    d = Domo(.100, .029, .100, p=1.7, q=.85, seed=4, irreg=.05)
    P, F = d.malha(24, (1, .93, .78, .58, .36, .16)); P = np.array(P)
    P[:, 1] += .0014 * ruido(P[:, 0], P[:, 2], 1.3) * (P[:, 1] > .002)
    r = np.random.default_rng(2)
    j = Junta(); j.poe(P, F, np.array([mistura("#C9B892", "#F4ECDA", suave(-.004, .022, p[1]) * (.8 + .2 * ruido(p[0], p[2], 1.3))) for p in P])); j.solta(m)
    j = Junta(); salpica(j, P, F, 44, .0038, ["#FAF5E9", "#E9DDC4", "#DCCDAE"], r, (1.1, .45, 1)); j.solta(m, lim=50)
    ajusta(m, .10, .03, .10).exportar()


def massa_crepe_tigela():
    m = comida("massa_crepe_tigela", alcance=.05, sombra=.40)
    n = 28
    m.torno("atlas", [(0, .0025), (.026, .0025), (.028, 0), (.033, .001), (.046, .013), (.0555, .032)], lados=n, cor=LOUCA, lim=60)
    m.torno("atlas", [(.0555, .032), (.0580, .041)], lados=n, cor=MOSTARDA)
    m.torno("atlas", [(.0580, .041), (.0600, .0480), (.0588, .050), (.0564, .0480), (.0525, .034)], lados=n, cor=LOUCA_DENTRO, lim=60)
    P, F, C, _ = redemoinho(.1085, .0035, .1085, "#F8DC98", "#DFB45C", 26, (1, .9, .74, .56, .38, .2), .35, 2, 4.5, 2, .0385, 0)
    j = Junta(); j.poe(P, F, C); j.solta(m)
    arv = pele(m); j = Junta()
    for x, z, s in ((.024, .018, .0036), (.031, .009, .0025), (.014, -.030, .0030), (-.028, .022, .0028)):       # bolhas da massa
        P, F = bola(s, s * .45, s, 8, 2); j.poe(P, F, "#FCECC0", pousa(arv, x, z)[0])
    j.solta(m)
    brilho(m, arv, -.024, -.018, .0028, 2.8, -.7); brilho(m, arv, -.008, -.032, .0017, 1.8, -.4)
    ajusta(m, .12, .05, .12).exportar()


def _estados(f, nome, extras=()):
    sai = []
    for e in ESTADOS + tuple(extras):
        g = lambda e=e: f(e)
        g.__name__ = nome + "_" + e
        sai.append(g)
    return sai


CHEF = [couve_monte, paio_rodela, feijao_preto_monte, carne_seca_cubo, laranja_meia_lua, peixe_posta, dende_garrafinha, leite_coco_garrafinha,
        torrada_baguete, gruyere_monte, frango_cubo, especiarias_potinho, curry_monte, naan, panela_barro, moqueca_caldo]
FRITURAS = [*_estados(coxinha_casa, "coxinha_casa"), coxinha_casa_massa, *_estados(falafel, "falafel"), *_estados(acaraje, "acaraje"), *_estados(tempura, "tempura"),
            *_estados(churro, "churro", ("acucar",)), pita_aberto, acaraje_aberto, vatapa_colherada, camarao_seco, vinagrete_monte, tahine_potinho, doce_leite_potinho,
            tentsuyu_potinho, tigela_farinha, tigela_ovo, tigela_rosca, tigela_tempura, tigela_canela, tigela_granulado]
DISCOS = [tortilha, taco_pastor, carne_pastor_monte, abacaxi_monte, cebola_coentro_monte, queijo_coalho_monte, coco_ralado_monte, tapioca_dobrada, morango_monte,
          creme_avela_colherada, crepe_dobrado, pao_sirio, frango_shawarma_monte, picles_monte, shawarma_rolo]
DOCES = [leite_condensado_lata, cacau_potinho, manteiga_cubo, brigadeiro_bola, brigadeiro_granulado, forminha, prato_doces, acai_tigela, banana_rodelas_monte,
         granola_monte, mel_pote, ramequim_creme, biscoito_champagne, mascarpone_camada, tiramisu_base, prato_sobremesa]
EXTRAS = [cebola_fatiada_monte, goma_monte, massa_crepe_tigela, toum_potinho]
TODOS = CHEF + FRITURAS + DISCOS + DOCES + EXTRAS
if __name__ == "__main__":
    args = sys.argv[1:]
    fila = TODOS
    if args and "/" in args[0]:
        i, n = map(int, args[0].split("/")); fila = TODOS[i::n]
    elif args:
        fila = [f for f in TODOS if f.__name__ in args]
    for f in fila:
        try:
            f()
        except Exception as e:
            import traceback; traceback.print_exc(); print("FALHOU", f.__name__, repr(e)[:200])
