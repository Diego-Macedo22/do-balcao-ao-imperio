"""Cozinhas do Mundo, lote A (GASTRONOMIA.md, seção 4): sushi, massas e wok.
Comida: um material só (`_atlas`) com cor por vértice. Pivô no centro da base, frente em +Z no Godot.
Uso (Blender como módulo, 4.2 ou 5.x): python fontes_blender/estudio/pratos_mundo_a.py [sushi|massas|wok|ids...]
Os ícones destes modelos saem de icones_mundo_a.py."""
import sys
import numpy as np
from base import linear, giro, contorno
from pratos import (comida, Junta, Domo, PorFace, bola, alinha, ajusta, mistura, suave, LOUCA, LOUCA_DENTRO, LOUCA_FUNDA)
from cozinha import TOMATE

PI2 = 2 * np.pi
ALGA, ALGA2 = "#0C2015", "#1C3A25"
ARROZ, ARROZ_BASE = ("#F6EFE2", "#ECE2D0", "#E2D6BF"), "#CDBFA8"
SALMAO, SALMAO2, VEIO = "#D94E30", "#C43A1E", "#F4B79C"
MAD, MAD2, MAD3 = "#B8783F", "#9C6032", "#7C4A26"
MANJ, MANJ2, MANJ3 = "#2F7A2A", "#1F5C20", "#3C8A33"


# --- ferramentas ---------------------------------------------------------------------------------
def fresco(id, rug=.42, **kw):
    """comida() com brilho de coisa úmida (peixe, molho, legume salteado)."""
    kw.setdefault("alcance", .02)
    return comida(id, acab={"atlas": ("#FFFFFF", 0.0, rug, None)}, **kw)


def casca(secoes, pontas=(0, 0)):
    """Casca fechada por anéis de mesmo tamanho, com um bico em cada ponta. Volume sempre pra fora."""
    n, S = len(secoes[0]), [np.array(s, float) for s in secoes]
    a, b = S[0].mean(0), S[-1].mean(0)
    v = b - a
    v = v / max(np.linalg.norm(v), 1e-9)
    P = np.concatenate(S + [[a - v * pontas[0]], [b + v * pontas[1]]])
    F = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(len(S) - 1) for i in range(n)]
    u = (len(S) - 1) * n
    F += [(len(P) - 2, (i + 1) % n, i) for i in range(n)] + [(len(P) - 1, u + i, u + (i + 1) % n) for i in range(n)]
    vol = sum(np.dot(P[f[0]], np.cross(P[f[q]], P[f[q + 1]])) for f in F for q in range(1, len(f) - 1))
    return P, [f[::-1] for f in F] if vol < 0 else F


def caminho(pts, la, al, nl=6, up=(0, 1, 0), expo=2.0):
    """Anéis ovais por um caminho: la = meia largura (de lado), al = meia altura (no rumo do up)."""
    P = np.array(pts, float)
    n = len(P)
    la, al = np.broadcast_to(la, n), np.broadcast_to(al, n)
    t = np.arange(nl) * PI2 / nl + np.pi / nl
    c, s = np.cos(t), np.sin(t)
    c, s = np.sign(c) * abs(c) ** (2 / expo), np.sign(s) * abs(s) ** (2 / expo)
    sai = []
    for i in range(n):
        T = P[min(i + 1, n - 1)] - P[max(i - 1, 0)]; T /= np.linalg.norm(T)
        B = np.cross(T, up); B /= np.linalg.norm(B)
        N = np.cross(B, T)
        sai.append(P[i] + (la[i] * c)[:, None] * B + (al[i] * s)[:, None] * N)
    return sai


def tira(j, pts, la, al, cor, nl=6, pontas=0.0, **kw):
    """Tira roliça (carne, legume, talo) na Junta. cor: uma só, ou uma por anel."""
    P, F = casca(caminho(pts, la, al, nl, **kw), (pontas, pontas))
    if isinstance(cor, (list, tuple)):
        c = [linear(x) if isinstance(x, str) else x for x in cor]
        cor = np.concatenate([np.repeat(c, nl, 0), [c[0]], [c[-1]]])
    return j.poe(P, F, cor)


def aneis_cor(cores, n):
    """Cor de uma casca(): um tom por anel de n pontos, e os dois bicos."""
    c = [linear(x) for x in cores]
    return np.concatenate([np.repeat(c, n, 0), [c[0]], [c[-1]]])


def pinta(p, fn):
    """Cor por face: fn(índices dos vértices) -> cor em hex ou linear."""
    C = np.array([np.tile(linear(c) if isinstance(c, str) else c, (3, 1)) for c in (fn(f) for f in p["F"])])
    p["cor"] = lambda L: PorFace(C)
    return p


def cordao(j, pts, nor, r, cor, fundo=.55):
    """Fio de macarrão deitado numa superfície: só o lado de cima, com o pé mais escuro."""
    P, N = np.array(pts, float), np.array(nor, float)
    n = len(P)
    T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True)
    B = np.cross(T, N); B /= np.linalg.norm(B, axis=1, keepdims=True)
    N = np.cross(B, T)
    rr = np.full(n, r); rr[[0, -1]] *= .6
    cor = linear(cor)
    Q, C = [], []
    for i in range(n):
        for a, k in ((205, fundo), (122, 1.06), (58, 1.06), (-25, fundo)):
            a = np.radians(a)
            Q.append(P[i] + rr[i] * (np.cos(a) * B[i] + np.sin(a) * N[i])); C.append(cor * k)
    F = [(4 * i + k, 4 * i + k + 1, 4 * i + 5 + k, 4 * i + 4 + k) for i in range(n - 1) for k in range(3)]
    q = [Q[i] for i in F[1]]
    if np.dot(np.cross(q[1] - q[0], q[2] - q[0]), N[0]) < 0:
        F = [f[::-1] for f in F]
    j.poe(Q, F, np.array(C))


def no_domo(j, d, x, z, r, cor, sobe=0.0):
    """Cordão pelo domo, dado no plano (x, z de -1 a 1)."""
    rho, t = np.clip(np.hypot(x, z), .02, .985), np.arctan2(z, x)
    N = np.array([d.normal(a, b) for a, b in zip(rho, t)])
    P = np.array([d.ponto(a, b) for a, b in zip(rho, t)]) + N * (np.broadcast_to(sobe, len(rho))[:, None] + r * .15)
    cordao(j, P, N, r, cor)


def saia(j, d, cores, r):
    """Dois fios em volta do pé do monte, que escondem o fundo."""
    for k, (rho, a0) in enumerate(((.965, .4), (.955, 3.4))):
        t = np.linspace(a0, a0 + 3.5, 13)
        rr = rho - .035 * np.sin(np.linspace(0, 9, 13) + k)
        no_domo(j, d, rr * np.cos(t), rr * np.sin(t), r, cores[k], sobe=r * .3)


def giro_ninho(j, d, cores, n=10, r=.0034, voltas=.8, seg=17, seed=1):
    """Espaguete enrolado na concha: fios em espiral subindo pro meio, uns por cima dos outros."""
    q = np.random.default_rng(seed)
    s = np.linspace(0, 1, seg)
    saia(j, d, cores, r)
    for k in range(n):
        t = PI2 * k / n + q.uniform(-.12, .12) + s * PI2 * voltas * q.uniform(.85, 1.2)
        rho = .97 - (.97 - q.uniform(.06, .30)) * s ** q.uniform(1.0, 1.5) + .035 * np.sin(s * 9 + k * 2)
        no_domo(j, d, rho * np.cos(t), rho * np.sin(t), r, cores[k % len(cores)], sobe=r * (.25 + .6 * np.sin(s * 7 + k * 1.7)))


def emaranhado(j, d, cores, n=10, r=.0034, seg=16, seed=1, onda=0.0):
    """Macarrão solto: arcos largos cruzados."""
    q = np.random.default_rng(seed)
    s = np.linspace(0, 1, seg)
    saia(j, d, cores, r)
    for k in range(n):
        a = k * PI2 / n * 2 + (PI2 / n if k >= n / 2 and n % 2 == 0 else 0) + q.uniform(-.2, .2)      # dá duas voltas no monte
        c = .46 * np.array([np.cos(a), np.sin(a)]) * q.uniform(.6, 1.1)
        R = q.uniform(.42, .60) + onda * np.sin(s * 30 + k)
        t = a + q.uniform(-.5, .5) + (s - .5) * q.uniform(4.4, 5.4)
        no_domo(j, d, c[0] + R * np.cos(t), c[1] + R * np.sin(t), r, cores[k % len(cores)], sobe=r * (.3 + .7 * np.sin(s * 8 + k * 2.1)))
    s = np.linspace(-1, 1, 11)                         # um fio em S fecha o alto
    no_domo(j, d, .52 * s, .30 * np.sin(s * 3.3), r, cores[0], sobe=r * .9)


def graos(j, d, n, cores, tam=(.0062, .0036), seed=5, pot=.42, ate=1.0):
    q = np.random.default_rng(seed)
    for rho, t in d.espalha(n, ate, seed, pot):
        P, F = bola(tam[1], tam[0], tam[1], 3, 2)
        j.poe(np.array(P)[:, [1, 2, 0]], F, cores[q.integers(len(cores))], d.ponto(rho, t) + d.normal(rho, t) * tam[1] * .25,
              alinha(d.normal(rho, t) + q.normal(0, .16, 3), q.uniform(0, 6.28)))


def folhinha(j, pos, R, comp, larg, cor=MANJ, cor2=MANJ2, arco=.25, n=5):
    """Folha de manjericão: pontuda, com vinco no meio, arqueada."""
    P, C = [], []
    for k in range(n + 1):
        s = k / n
        w = larg / 2 * np.sin(np.pi * s ** .75) ** .8 if 0 < k < n else 0.0004
        y = comp * arco * 4 * s * (1 - s)
        for q, dy, c in ((-1, w * .35, cor), (0, 0, cor2), (1, w * .35, cor)):
            P.append((comp * (s - .5), y + dy, w * q)); C.append(linear(c) * (1.0 if q else 1.25))
    F = [(3 * k + i, 3 * k + i + 1, 3 * k + 4 + i, 3 * k + 3 + i) for k in range(n) for i in range(2)]
    j.poe(P, F, np.array(C), pos, R, dois_lados=True)


def risco(j, pts, larg, cor, ponta=.35):
    """Risco pintado: fita rente à superfície (pontos 3D já no lugar, vistos de cima)."""
    P = np.array(pts, float); n = len(P)
    T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True)
    B = np.cross(T, [0, 1, 0]); B /= np.linalg.norm(B, axis=1, keepdims=True)
    w = np.full(n, larg / 2); w[[0, -1]] *= ponta
    Q = np.stack([P - B * w[:, None], P + B * w[:, None]], 1).reshape(-1, 3)
    F = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(n - 1)]
    j.poe(Q, F if np.cross(Q[1] - Q[0], Q[3] - Q[0])[1] > 0 else [f[::-1] for f in F], cor)


def alga(L):
    """Cor da folha de nori: verde quase preto, fibra irregular e macia, com as linhas da prensa."""
    q = np.random.default_rng(3).uniform(0, 1, len(L))
    return mistura(ALGA, ALGA2, .25 + .55 * q ** 1.5 + .2 * np.sin(L[:, 0] * 420))


def lamina(m, w, h, d, nu, nv, seed=1):
    """Folha de alga: plano com espessura, borda meio torta e pintas claras e escuras."""
    q = np.random.default_rng(seed)
    b = q.normal(0, .0011 * w / .2, (nv + 1, nu + 1, 2))
    b[1:-1, 1:-1] = 0
    fn = lambda u, v: ((u - .5) * w + b[round(v * nv), round(u * nu), 0], h, (.5 - v) * d + b[round(v * nv), round(u * nu), 1])
    p = m.grade("atlas", fn, nu, nv, esp=h, lim=40)
    p["cor"] = alga
    return p


# === SUSHI =======================================================================================
def arroz_sushi_monte():
    m = comida("arroz_sushi_monte", alcance=.02, sombra=.5)
    d = Domo(.104, .046, .094, p=2.3, q=.62, seed=2)
    j = Junta()
    j.poe(*d.malha(16, (1, .9, .68, .36)), ARROZ_BASE)
    graos(j, d, 84, ARROZ, (.0068, .0045))
    j.solta(m)
    ajusta(m, .11, .05, .10).exportar()


def arroz_sushi_bolinho():
    m = comida("arroz_sushi_bolinho", alcance=.015, sombra=.5)
    e = np.array([.0285, .0115, .0130])
    P, F = bola(1, 1, 1, 12, 5)
    P = np.array(P)
    P = P / ((abs(P) ** 3.0).sum(1) ** (1 / 3.0))[:, None]          # quase cápsula
    j = Junta(); j.poe(P * e, F, "#CBBDA5")
    q = np.random.default_rng(3)
    for i in range(42):          # grãos colados em toda a volta, menos no chão
        y = 1 - 1.55 * (i + .5) / 42
        a = i * 2.39996
        v = np.array([np.sqrt(1 - y * y) * np.cos(a), y, np.sqrt(1 - y * y) * np.sin(a)])
        v = v / (abs(v) ** 3.0).sum() ** (1 / 3.0)
        g, G = bola(.0021, .0043, .0021, 3, 2)
        j.poe(np.array(g)[:, [1, 2, 0]], G, ARROZ[q.integers(3)], v * e * .97, alinha(np.sign(v) * v * v / e + q.normal(0, 6, 3), q.uniform(-1, 1)))
    j.solta(m)
    ajusta(m, .06, .024, .028).exportar()


def nori_folha():
    m = comida("nori_folha", alcance=.02, sombra=.35)
    lamina(m, .21, .002, .19, 12, 9)
    ajusta(m, .21, .002, .19).exportar()


def nori_quadrado():
    m = comida("nori_quadrado", alcance=.02, sombra=.35)
    lamina(m, .06, .002, .07, 6, 7, seed=4)
    ajusta(m, .06, .002, .07).exportar()


def salmao_bloco():
    m = fresco("salmao_bloco", .36, alcance=.03, sombra=.45)
    # lombo deitado em X: corte de filé (costas altas, barriga fina), veios em V atravessando
    corte = np.array([(.0335, .002), (.0350, .010), (.0320, .0180), (.0220, .0290), (.0070, .0390), (-.0100, .0445), (-.0240, .0430), (-.0325, .0330), (-.0350, .0180), (-.0335, .0030), (-.0280, 0), (.0280, 0)])
    N = len(corte)
    veio = np.interp(corte[:, 0], [-.035, -.010, .035], [.012, -.004, .016])
    xs, tipo = [-.095, -.0925], [0]
    for x in np.linspace(-.080, .074, 8):
        xs += [x - .0014, x + .0014]; tipo += [0, 1]
    xs += [.0925, .095]; tipo += [0, 0]
    sec = []
    for k, x in enumerate(xs):
        pe = suave(0, .022, .095 - abs(x))
        f = 1 if 0 < k < len(xs) - 1 else .93
        afina = 1 - .16 * suave(.02, .095, x)
        sec.append([(x + veio[i] * pe, .021 + (y - .021) * f * afina, z * f * (1 - .10 * suave(.02, .095, x))) for i, (z, y) in enumerate(corte)])
    P, F = casca(sec)
    P[:, 1] -= P[:, 1].min()
    p = m.malha("atlas", P, F, lim=50)
    def cor(f):
        if max(f) >= len(xs) * N:
            return SALMAO2
        a = min(i // N for i in f)
        return VEIO if tipo[a] else mistura(SALMAO2, SALMAO, suave(.004, .040, np.mean([P[i][1] for i in f])))
    pinta(p, cor)
    for s in (-1, 1):       # arcos de gordura nos dois cortes
        for r in (.012, .021, .030):
            a = np.linspace(.35, 2.5, 7)
            Q = [(s * .0953, .006 + r * 1.05 * np.sin(t), -.004 + r * np.cos(t)) for t in a]
            Q = [q for q in Q if q[1] < .037 * (1 if s < 0 else .84) and abs(q[2]) < .031]
            V = []
            for q in Q:
                rr = np.array([0, q[1] - .006, q[2] + .004]); rr /= np.linalg.norm(rr)
                V += [np.array(q) - rr * .0009, np.array(q) + rr * .0009]
            G = [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(len(Q) - 1)]
            if np.cross(V[1] - V[0], V[3] - V[0])[0] * s < 0:
                G = [f[::-1] for f in G]
            m.malha("atlas", V, G, cor=VEIO, faz_sombra=False)
    ajusta(m, .19, .045, .07).exportar()


def salmao_fatia():
    m = fresco("salmao_fatia", .34, alcance=.012, sombra=.4)
    us, tipo = [0], []
    for x in np.linspace(.15, .87, 5):
        us += [x - .021, x + .021]; tipo += [0, 1]
    us += [1]; tipo += [0]
    nu, nv = len(us) - 1, 5
    def fn(u, v):
        u, w = us[round(u * nu)], 1 - 2 * v
        pe = suave(0, .16, min(u, 1 - u))
        x = (u - .5) + (.075 * (1 - abs(w)) - .05 * w) * pe
        larg = 1 - .14 * abs(2 * u - 1) ** 6 - .10 * u
        return (x * .075, .0070 - .0026 * abs(2 * u - 1) ** 2.4 - .0014 * abs(w) ** 4, w * .015 * larg)
    p = m.grade("atlas", fn, nu, nv, tras=lambda u, v: np.array(fn(u, v)) * [.985, 1, .95] - [0, .0044 - .0014 * abs(1 - 2 * v) ** 4, 0], lim=65)
    nb = nu + 1
    pinta(p, lambda f: VEIO if len({i % nb for i in f}) > 1 and tipo[min(i % nb for i in f)] else SALMAO)
    ajusta(m, .075, .007, .03).exportar()


def pepino_tira():
    m = fresco("pepino_tira", .4, alcance=.015, sombra=.4)
    # quarto de pepino: casca verde atrás e em cima, polpa clara com sementinhas na frente
    corte = [(.0055, .0004), (.0060, .0014), (.0055, .0045), (.0030, .0085), (-.0010, .0112), (-.0046, .0120), (-.0058, .0112), (-.0060, .0014), (-.0052, 0)]
    N = len(corte)
    xs = (-.095, -.0935, -.05, 0, .05, .0935, .095)
    sec = [[(x, .006 + (y - .006) * (.88 if abs(x) > .094 else 1), z * (.88 if abs(x) > .094 else 1)) for z, y in corte] for x in xs]
    P, F = casca(sec)
    p = m.malha("atlas", P, F, lim=40)
    def cor(f):
        if max(f) >= len(xs) * N:
            return "#BFD98A"
        g = {i % N for i in f}
        return "#2A6422" if g <= {4, 5, 6, 7} else "#1F551C" if g <= {7, 8} else "#7FB046" if g <= {3, 4} or g <= {0, 8} else "#B4D27C"
    pinta(p, cor)
    nn = np.array([0, .62, .78])
    j = Junta()
    for k in range(17):
        z, y = (.0036, .0082) if k % 2 else (.0050, .0056)
        j.poe(*bola(.0021, .0005, .0010, 6, 1), "#F3EDC4", (-.086 + k * .01075, y, z), alinha(nn))
    j.solta(m, faz_sombra=False)
    ajusta(m, .19, .012, .012).exportar()


def kani_bastao():
    m = fresco("kani_bastao", .45, alcance=.015, sombra=.45)
    n = 14
    xs = (-.095, -.0935, -.064, -.032, 0, .032, .064, .0935, .095)
    t = np.arange(n) * PI2 / n + np.pi / n
    r = .008 * (1 + .045 * np.cos(7 * t))
    sec = []
    for x in xs:
        f = .84 if abs(x) > .094 else 1
        sec.append([(x, .008 + b * f * np.sin(a), b * f * np.cos(a)) for a, b in zip(t, r)])
    P, F = casca(sec)
    p = m.malha("atlas", P, F, lim=50)
    def cor(f):
        k = min(i // n for i in f)
        if max(f) >= len(xs) * n or k in (0, len(xs) - 2):
            return "#F2E2CF"
        g = sorted({i % n for i in f})
        a = g[0] if g[-1] - g[0] <= 2 else g[-1]
        return ("#D2331F" if a % 2 else "#E04C32") if a <= 6 else ("#F6ECDD" if a % 2 else "#E6D2BC")
    pinta(p, cor)
    ajusta(m, .19, .016, .016).exportar()


def abacate_tira():
    m = fresco("abacate_tira", .45, alcance=.015, sombra=.4)
    s = np.linspace(-1, 1, 13)
    esp = np.sqrt(np.clip(1 - (abs(s) * .985) ** 3.5, 0, 1))
    pts = [(x * .095, .007, .0030 * (1 - x * x) - .0015) for x in s]
    P, F = casca(caminho(pts, .0072 * esp + .0004, .0070 * esp + .0003, 10, expo=2.8))
    m.malha("atlas", P, F, lim=60, cor=lambda L: mistura("#DCD468", "#5F9A2C", suave(-.0015, .0068, L[:, 2] - np.interp(L[:, 0], [p[0] for p in pts], [p[2] for p in pts]))))
    ajusta(m, .19, .014, .016).exportar()


def cream_cheese_tira():
    m = fresco("cream_cheese_tira", .5, alcance=.015, sombra=.42)
    q = np.random.default_rng(2)
    xs = np.array([-.050, -.0480, -.030, -.010, .010, .030, .0480, .050])
    base = contorno(.014, .014, .0032, 2)
    sec = []
    for k, x in enumerate(xs):
        f = (.80 if k in (0, len(xs) - 1) else 1) * (1 + q.uniform(-.05, .05))
        sec.append([(x + q.uniform(-.0005, .0005), .007 + a * f, b * f) for a, b in base])
    P, F = casca(sec)
    m.malha("atlas", P, F, lim=60, cor=lambda L: mistura("#C9B48E", "#EFE3CB", suave(.0, .011, L[:, 1])))
    j = Junta()
    for z in (-.0025, .0022):    # sulcos da faca
        risco(j, [(x, .01440, z + .0006 * np.sin(x * 160)) for x in np.linspace(-.043, .043, 6)], .0014, "#C4B08C")
    j.solta(m, faz_sombra=False)
    ajusta(m, .10, .014, .014).exportar()


def _petalas(j, k0=1.0):
    """Pétalas finas de gengibre enroladas, como uma rosa."""
    q = np.random.default_rng(7)
    nu, nv = 6, 2
    for k in range(9):
        a = k * 2.39996
        r = [0, .0035, .0055, .0075, .0085, .0095, .0100, .0105, .0105][k]
        h = [.0095, .0095, .0085, .0080, .0070, .0065, .0060, .0055, .0050][k]
        P, C = [], []
        for v in range(nv + 1):
            for u in range(nu + 1):
                b, s = a + (u / nu - .5) * 2.3, v / nv
                rr = r * (.70 + .50 * s ** 1.5) + .0012
                P.append((rr * np.cos(b) * 1.25 * k0, h * 2 * s * (.70 + .30 * np.sin(np.pi * u / nu)) * k0, rr * np.sin(b) * k0))
                C.append(mistura("#D2605A", "#F6B2A4", s) * q.uniform(.95, 1.05))
        F = [(v * (nu + 1) + u, (v + 1) * (nu + 1) + u, (v + 1) * (nu + 1) + u + 1, v * (nu + 1) + u + 1) for v in range(nv) for u in range(nu)]
        j.poe(P, F, np.array(C), dois_lados=True)


def gengibre_monte():
    m = fresco("gengibre_monte", .4, alcance=.012, sombra=.5)
    j = Junta()
    _petalas(j)
    j.solta(m, lim=80)
    ajusta(m, .04, .02, .035).exportar()


def wasabi_bolinha():
    m = fresco("wasabi_bolinha", .55, alcance=.012, sombra=.5)
    n = 18
    t = np.arange(n) * PI2 / n
    sec = []
    for k, (r, y) in enumerate([(.0070, 0), (.0100, .0020), (.0110, .0060), (.0100, .0100), (.0072, .0132), (.0034, .0150)]):
        f = r * (1 + .07 * np.cos(6 * t + k * .75))
        sec.append(np.stack([f * np.cos(t), np.full(n, y), f * np.sin(t)], 1))
    P, F = casca(sec, (0, .0010))
    m.malha("atlas", P, F, lim=60, cor=lambda L: mistura("#456F1E", "#86AE40", suave(.0, .013, L[:, 1])) * (1 + .16 * np.cos(6 * np.arctan2(L[:, 2], L[:, 0]) + L[:, 1] / .0033 * .75))[:, None])
    ajusta(m, .022, .016, .022).exportar()


def _triangulo(n=30):
    """Contorno (x, y) do onigiri: triângulo de quina bem redonda, base no chão."""
    t = np.arange(n) * PI2 / n + np.pi / 2
    r = 1 / np.max([np.cos(t - np.pi * k) for k in (1.5, 1 / 6, 5 / 6)], 0)
    r = np.minimum(r, 1.42)
    for _ in range(3):
        r = (np.roll(r, 1) + 2 * r + np.roll(r, -1)) / 4
    x, y = r * np.cos(t), r * np.sin(t)
    return x / (x.max() - x.min()) * .083, (y - y.min()) / (y.max() - y.min()) * .073


def onigiri_arroz():
    m = comida("onigiri_arroz", alcance=.02, sombra=.5)
    x, y = _triangulo()
    c = .030
    lados = ((-.0165, .55), (-.0160, .80), (-.0130, .945), (-.0065, 1), (.0065, 1), (.0130, .945), (.0160, .80), (.0165, .55))
    P, F = casca([[(a * k, c + (b - c) * k, z) for a, b in zip(x, y)] for z, k in lados])
    j = Junta(); j.poe(P, F, "#DDD1BB")
    q = np.random.default_rng(6)
    def grao(p, n):
        g, G = bola(.0023, .0048, .0023, 3, 2)
        j.poe(np.array(g)[:, [1, 2, 0]], G, ARROZ[q.integers(3)], p + np.array(n) * .0002, alinha(np.array(n) + q.normal(0, .08, 3), q.uniform(0, 6.28)))
    raio = np.append(np.hypot(x, y - c), np.hypot(x[0], y[0] - c))
    for s in (-1, 1):
        for i in range(33):
            r, a = np.sqrt((i + .5) / 33) * .90, (i * 2.39996) % PI2
            f, b = r * np.interp(a, np.arange(31) * PI2 / 30, raio), a + np.pi / 2
            grao(np.array([f * np.cos(b), c + f * np.sin(b), s * np.interp(r, [0, .55, .80, .945], [.0165, .0165, .0160, .0130])]), (0, 0, s))
    for i in range(0, 30, 2):
        if y[i] > .004:
            v = np.array([x[i], y[i] - c, 0])
            grao(np.array([x[i], y[i], q.uniform(-.006, .006)]), v / np.linalg.norm(v))
    j.solta(m, lim=60)
    ajusta(m, .085, .075, .035).exportar()


def onigiri_alga():
    """Faixa só, em U por baixo do onigiri, um tiquinho mais grossa que o arroz. Mesma origem do onigiri_arroz."""
    m = comida("onigiri_alga", alcance=.02, sombra=.4)
    perfil = [(.034, .0186), (.024, .0189), (.012, .0186), (.0050, .0176), (.0008, .0145), (0, .0090)]
    perfil = perfil + [(y, -z) for y, z in perfil[::-1]]
    nu, nv, w = 6, len(perfil) - 1, .046
    jag = np.random.default_rng(8).uniform(-.0006, .0006, nu + 1)
    def fn(u, v):
        y, z = perfil[round(v * nv)]
        return ((u - .5) * w * (1 + .10 * (1 - y / .034)), y + (jag[round(u * nu)] if round(v * nv) in (0, nv) else 0), z)
    p = m.grade("atlas", lambda u, v: fn(1 - u, v), nu, nv, esp=.0010, lim=50)
    T = p["P"][p["F"]]
    if (T[:, 0] * np.cross(T[:, 1], T[:, 2])).sum() < 0:      # volume: frente pra fora
        p["F"] = p["F"][:, ::-1]
    p["P"][:, 1] = np.maximum(p["P"][:, 1], 0)
    p["cor"] = alga
    m.exportar()


def temaki_pronto():
    m = fresco("temaki_pronto", .5, alcance=.03, sombra=.45)
    n = 22
    t = np.linspace(0, PI2, n) + 2.1                       # a emenda da alga fica na frente, de lado
    volta = np.linspace(1.0, 1.10, n)
    boca = .108 - .016 * np.sin(t) + np.linspace(0, .010, n)     # atrás mais alto
    def anel(s, k=1.0):
        f = k * volta * s ** .92
        return np.stack([.0385 * f * np.cos(t), .002 + (boca - .002) * s, .0275 * f * np.sin(t)], 1)
    bico = np.stack([.0022 * np.cos(t), 0 * t, .0022 * np.sin(t)], 1)
    P, F = casca([bico, anel(.06), anel(.28), anel(.55), anel(.80), anel(1.0), anel(1.0, .955), anel(.80, .93)])
    p = m.malha("atlas", P, F, lim=45)
    p["cor"] = alga
    # arroz aparecendo na boca
    j = Junta()
    d = Domo(.070, .022, .050, p=2.2, q=.6, seed=4, y0=.098)
    j.poe(*d.malha(14, (1, .8, .45)), ARROZ_BASE)
    graos(j, d, 34, ARROZ, (.0062, .0040), seed=3)
    j.solta(m)
    # salmão e cebolinha saindo do cone
    j = Junta()
    for x, z, dx, dz, y1, c in ((-.013, .006, -.10, .10, .142, SALMAO), (.004, .010, .05, .14, .136, SALMAO2), (.017, .001, .26, .02, .139, SALMAO)):
        a, b = np.array([x, .100, z]), np.array([x + dx * .04, y1, z + dz * .04])
        tira(j, [a, a * .4 + b * .6, a * .05 + b * .95, b], [.0085, .0085, .0082, .0060], [.0060, .0060, .0058, .0042], [c, c, c, VEIO], 8, up=(0, 0, 1), expo=3.2)
        for h in (.45, .75):       # veio
            q = a * (1 - h) + b * h
            tira(j, [q + [-.0074, -.0008, .0062], q + [0, .0016, .0066], q + [.0074, -.0008, .0062]], .0011, .0008, VEIO, 4, up=(0, 0, 1))
    for x, z, dx, dz, y1, c in ((-.016, -.008, -.34, -.10, .148, "#3E8A2C"), (-.006, -.010, -.06, -.16, .150, "#5BA437"), (.008, -.009, .26, -.12, .1475, "#3E8A2C")):
        a, b = np.array([x, .100, z]), np.array([x + dx * .045, y1, z + dz * .045])
        tira(j, [a, a * .5 + b * .5, b], .0026, .0026, [c, c, "#A9CF72"], 6, up=(0, 0, 1))
    j.solta(m, lim=60)
    ajusta(m, .085, .15, .06).exportar()


def temaki_suporte():
    """Suporte torneado: o bico do temaki entra 0,052 no furo (pousar o temaki em y = 0,008)."""
    m = comida("temaki_suporte", alcance=.05, sombra=.5)
    n = 28
    m.torno("atlas", [(0, 0), (.046, 0), (.0495, .0025), (.050, .0060), (.0485, .0105), (.043, .0135), (.033, .0180), (.0265, .0270), (.0250, .0360)], lados=n, lim=50,
            cor=lambda L: mistura(MAD2, MAD, suave(0, .014, L[:, 1])) * (1 + .09 * np.sin(np.arctan2(L[:, 2], L[:, 0]) * 7 + L[:, 1] * 90))[:, None])
    m.torno("atlas", [(.0250, .0360), (.0262, .0372), (.0268, .0400), (.0262, .0428), (.0256, .0440)], lados=n, lim=60, cor=TOMATE)
    m.torno("atlas", [(.0256, .0440), (.0275, .0520), (.0292, .0565), (.0285, .0592), (.0262, .0600), (.0232, .0588)], lados=n, lim=60, cor=MAD)
    m.torno("atlas", [(.0232, .0588), (.0165, .0380), (.0060, .0100), (0, .0080)], lados=n, lim=60, cor=lambda L: mistura("#5A3418", MAD2, suave(.01, .058, L[:, 1])))
    ajusta(m, .10, .06, .10).exportar()


def tabua_sushi():
    m = comida("tabua_sushi", alcance=.05, sombra=.5)
    for x in (-.085, .085):
        m.caixa("atlas", (.020, .017, .118), base=(x, 0, 0), ch=.003, cor=MAD3, fora=("y+",), topo=(1.25, 1))
    m.prisma("atlas", contorno(.27, .13, .012, 4), .0155, (0, .0145, 0), ch=.0035, cor=lambda L: mistura(MAD2, MAD, suave(.0, .012, L[:, 1])))
    j = Junta()
    # veio da madeira: riscos compridos, e um olho
    for z, x0, x1, a, c in ((-.050, -.12, .06, .0022, MAD2), (-.036, -.06, .122, .0026, MAD3), (-.020, -.124, .03, .0030, MAD2), (.021, -.03, .124, .0030, MAD2), (.037, -.123, .05, .0024, MAD3), (.052, -.02, .118, .0020, MAD2)):
        risco(j, [(x, .03012, z + a * np.sin(x * 26 + z * 60)) for x in np.linspace(x0, x1, 9)], .0021, c, .2)
    for r, c in ((.0140, MAD2), (.0075, MAD3)):
        risco(j, [(.058 + r * 1.9 * np.cos(t), .03012, .002 + r * .62 * np.sin(t)) for t in np.linspace(0, PI2, 15)], .0020, c, 1)
    j.solta(m, faz_sombra=False)
    ajusta(m, .27, .03, .13).exportar()


def prato_ardosia():
    m = comida("prato_ardosia", alcance=.04, sombra=.45)
    q = np.random.default_rng(12)
    base = np.array(contorno(.262, .142, .010, 2))
    pts = []                          # mais pontos nos lados retos, pra borda lascada
    for a, b in zip(base, np.roll(base, -1, 0)):
        k = max(1, int(np.linalg.norm(b - a) / .017))
        pts += [a + (b - a) * i / k for i in range(k)]
    pts = np.array(pts)
    n = len(pts)
    u = pts / np.linalg.norm(pts, axis=1, keepdims=True)
    lasca = lambda e: pts + u * q.uniform(-e, e, (n, 1))
    A = [np.c_[p[:, 0], np.full(n, y), p[:, 1]] for p, y in ((lasca(.0008) * .985, 0), (lasca(.0022), .0035), (lasca(.0020) * .995, .0075), (lasca(.0022) * .982, .0105), (pts * .955, .012), (pts * .5, .012))]
    P, F = casca(A)
    p = m.malha("atlas", P, F, lim=30)
    def cor(f):
        a = min(min(i // n, 5) for i in f)
        if a >= 4:
            return linear("#2E363D")
        return linear("#6B7780") if a == 3 else linear(("#3B444C", "#56626B", "#46515A")[(min(i % n for i in f) + a) % 3])
    pinta(p, cor)
    j = Junta()
    for x0, z0, x1, z1 in ((-.10, -.045, -.03, -.052), (.02, .050, .10, .042), (-.11, .030, -.07, .044), (.07, -.040, .112, -.030)):
        risco(j, [(x0 + (x1 - x0) * s, .01212, z0 + (z1 - z0) * s + .003 * np.sin(s * 6)) for s in np.linspace(0, 1, 6)], .0014, "#55616A", .1)
    j.solta(m, faz_sombra=False)
    ajusta(m, .27, .012, .15).exportar()


# === MASSAS ======================================================================================
CRU = ("#E0B24C", "#D2A03A", "#E9C265")
COZIDO = ("#EBCB7C", "#DDB861", "#F2D893")


def espaguete_cru():
    m = comida("espaguete_cru", alcance=.03, sombra=.5)
    q = np.random.default_rng(3)
    j = Junta()
    lug = [(0, 0)] + [(1, k * PI2 / 6) for k in range(6)] + [(2, k * PI2 / 12 + .2) for k in range(12)]
    for i, (a, t) in enumerate(lug):         # o feixe torce um pouco e abre em cima
        r0, r1, r2, g = a * .0093 + q.uniform(-.0008, .0008), a * .0066, a * .0105 + q.uniform(-.0010, .0010), .55
        h = .232 + q.uniform(-.006, .008) - a * .001
        p = [(r0 * np.cos(t), 0, r0 * np.sin(t)), (r1 * np.cos(t + g), .105, r1 * np.sin(t + g)), (r2 * np.cos(t + 2 * g), h, r2 * np.sin(t + 2 * g))]
        c = linear(CRU[i % 3])
        tira(j, p, .0035, .0035, [c * .88, c, c * 1.10], 6, up=(0, 0, 1))
    j.solta(m, lim=60)
    r = .0172
    m.torno("atlas", [(r * .8, .092), (r, .0925), (r + .0014, .097), (r + .0014, .113), (r, .1175), (r * .8, .118)], lados=18, cor=TOMATE, lim=50)
    for s in (-1, 1):         # laço
        P, F = bola(.0100, .0058, .0034, 8, 3)
        m.malha("atlas", P, F, (s * .0098, .1055, r + .0030), rot=(0, 0, -24 * s), cor="#C9421F", lim=180)
    P, F = bola(.0040, .0044, .0034, 8, 3)
    m.malha("atlas", P, F, (0, .1055, r + .0040), cor="#A93A20", lim=180)
    ajusta(m, .05, .24, .05).exportar()


def espaguete_solto():
    m = fresco("espaguete_solto", .4, alcance=.018, sombra=.55)
    d = Domo(.120, .028, .120, p=2.4, q=.62, seed=5, irreg=.09)
    j = Junta()
    j.poe(*d.malha(18, (1, .88, .6, .3)), "#CC9C48")
    emaranhado(j, d, COZIDO, 11, .0034, 16, 4)
    j.solta(m, lim=75)
    ajusta(m, .13, .035, .13).exportar()


def _ninho(id, cores, fundo, seed=1, n=11):
    m = fresco(id, .36, alcance=.018, sombra=.55)
    d = Domo(.120, .038, .120, p=2.0, q=.66, seed=seed, irreg=.05)
    j = Junta()
    j.poe(*d.malha(16, (1, .88, .6, .3)), fundo)
    giro_ninho(j, d, cores, n, .0036, .80, 15, seed)
    j.solta(m, lim=75)
    return m, d


def ninho_pomodoro():
    m, d = _ninho("ninho_pomodoro", ("#D4641E", "#C85218", "#DE7A2A"), "#A83C16", 2, 10)
    # colherada de molho com pedaços de tomate e manjericão no alto
    j = Junta()
    P, F = Domo(.066, .015, .060, p=2.6, q=.6, seed=8, irreg=.16, y0=.0315).malha(16, (1, .9, .6))
    j.poe(P, F, [linear("#A81F0E") if i < 16 else linear("#CC3016") for i in range(len(P))])
    for x, y, z, g, s in ((-.017, .0445, .010, 20, 1), (.017, .0440, .012, 70, 1.05), (.010, .0455, -.015, 130, .95), (-.013, .0455, -.012, 200, .9)):
        j.poe(*bola(.0072 * s, .0042 * s, .0056 * s, 7, 2), "#DE4526", (x, y, z), giro(8, g, 0))
    folhinha(j, (-.006, .0490, .002), giro(0, 30, 8), .026, .017)
    folhinha(j, (.010, .0490, .000), giro(0, 200, 8), .022, .015, MANJ3)
    j.solta(m, lim=80)
    ajusta(m, .13, .05, .13).exportar()


def ninho_pesto():
    m, d = _ninho("ninho_pesto", ("#8CA53A", "#74922C", "#A3B650"), "#58801F", 3, 10)
    j = Junta()
    P, F = Domo(.050, .011, .046, p=2.6, q=.6, seed=9, irreg=.18, y0=.0335).malha(14, (1, .85, .5))
    j.poe(P, F, [linear("#2F6016") if i < 14 else linear("#44801F") for i in range(len(P))])
    for x, y, z, g in ((-.015, .0435, .008, 20), (.013, .0430, .013, 80), (.016, .0415, -.010, 150), (-.030, .0370, -.010, 40), (.004, .0410, -.026, 10), (.034, .0330, .012, 60), (-.012, .0360, .034, 100)):
        j.poe(*bola(.0052, .0027, .0029, 6, 2), "#EBD29A", (x, y, z), giro(0, g, 12))            # pinoli
    folhinha(j, (-.004, .0465, .000), giro(0, -20, 6), .026, .018)
    folhinha(j, (.008, .0465, -.004), giro(0, 110, 10), .022, .015, MANJ3)
    j.solta(m, lim=80)
    ajusta(m, .13, .05, .13).exportar()


def _cubinho(j, pos, R, s, carne, gordo):
    """Cubo de guanciale pequeno: carne embaixo, gordura em cima."""
    sec = [[(x, y - s / 2, z) for x, z in contorno(s * k, s * .9 * k, s * .2, 1)] for y, k in ((0, .84), (s * .12, 1), (s * .40, 1), (s * .62, 1), (s * .88, .98), (s, .82))]
    j.poe(*casca(sec), aneis_cor([carne] * 3 + [gordo] * 3, len(sec[0])), pos, R)


def ninho_carbonara():
    m, d = _ninho("ninho_carbonara", ("#E7B941", "#DBA62F", "#EFCB62"), "#C08A24", 4, 8)
    j = Junta()
    q = np.random.default_rng(5)
    for x, y, z, g in ((-.012, .0430, .010, 20), (.014, .0425, .008, 60), (.002, .0440, -.012, 10), (-.034, .0330, -.008, 40), (.030, .0350, -.014, 75), (.004, .0345, .034, 35)):
        _cubinho(j, (x, y, z), giro(q.uniform(-18, 18), g, q.uniform(-18, 18)), .0125, "#A83E22", "#E9B27A")
    j.solta(m, lim=45)
    j = Junta()
    for i, (rho, t) in enumerate(d.espalha(20, .85, 6)):       # pimenta-do-reino e lascas de pecorino
        p = d.ponto(rho, t) + d.normal(rho, t) * .0040
        if i % 3:
            j.poe(*bola(.0015, .0010, .0013, 4, 1), "#33231A", p, giro(0, i * 40, 0))
        else:
            tira(j, [p + [-.0065, 0, 0], p + [0, .0016, .0012], p + [.0065, 0, 0]], .0026, .0007, "#FBEFCB", 4)
    j.solta(m, lim=60, faz_sombra=False)
    ajusta(m, .13, .05, .13).exportar()


def _nhoque(j, pos, R, s=1.0, nl=10, seg=9, cor=("#C98F3E", "#F0CD84")):
    """Nhoque deitado em X, com os riscos do garfo atravessando por cima."""
    sec, C = [], []
    for k, x in enumerate(np.linspace(-1, 1, seg)):
        e = max(1 - (abs(x) * .97) ** 2.6, 0) ** .5
        vao, anel = k % 2 == 0, []
        for t in np.arange(nl) * PI2 / nl:
            cima = max(np.sin(t), 0)
            r = 1 - (.15 * cima if vao else 0)
            anel.append((x * .013, .009 * e * r * np.sin(t), .010 * e * r * np.cos(t)))
            C.append(mistura(cor[0], cor[1], (.25 if vao and cima else .95) * (.55 + .45 * np.sin(t))))
        sec.append(anel)
    P, F = casca(sec)
    j.poe(P * s, F, np.concatenate([C, [C[0]], [C[-1]]]), pos, R)


def nhoque_unidade():
    m = fresco("nhoque_unidade", .5, alcance=.012, sombra=.45)
    j = Junta()
    _nhoque(j, (0, .009, 0), None, 1, 14, 11)
    j.solta(m, lim=80)
    ajusta(m, .026, .018, .020).exportar()


def nhoque_monte():
    m = fresco("nhoque_monte", .36, alcance=.02, sombra=.5)
    j = Junta()
    P, F = Domo(.124, .012, .114, p=4, q=.5, seed=6, irreg=.12).malha(22, (1, .93, .6))
    j.poe(P, F, [linear("#8E1C0C") if i < 22 else linear("#B92B12") for i in range(len(P))])
    q = np.random.default_rng(2)
    lug = [(.041, k * PI2 / 9 + .2, .0140) for k in range(9)] + [(.020, k * PI2 / 5 + .6, .0265) for k in range(5)] + [(.002, 0, .0385)]
    for r, t, y in lug:
        _nhoque(j, (r * np.cos(t), y, r * .92 * np.sin(t)), giro(q.uniform(-10, 10), q.uniform(0, 180), q.uniform(-10, 10)), 1.28, 6, 7)
    # sugo escorrendo por cima e um manjericão
    P, F = Domo(.040, .010, .036, p=2.4, q=.6, seed=3, irreg=.30, y0=.0425).malha(14, (1, .75))
    j.poe(P, F, [linear("#B02410") if i < 14 else linear("#D43A1C") for i in range(len(P))])
    folhinha(j, (-.002, .0555, .002), giro(0, 25, 4), .028, .019)
    j.solta(m, lim=75)
    ajusta(m, .13, .04, .12).exportar()


def _potinho(id, claro, escuro, rug=.32, rastro=.0009, filete=TOMATE):
    """Tigelinha de cerâmica com filete, cheia quase até a borda (conteúdo em y = 0,039)."""
    m = fresco(id, rug, alcance=.035, sombra=.45)
    n = 26
    m.torno("atlas", [(0, .002), (.022, .002), (.024, 0), (.028, 0), (.030, .003), (.0385, .018), (.0415, .034)], lados=n, cor=LOUCA, lim=60)
    m.torno("atlas", [(.0415, .034), (.0424, .040)], lados=n, cor=filete)
    m.torno("atlas", [(.0424, .040), (.0425, .0435), (.0412, .045), (.0392, .0435), (.0380, .037), (.0370, .033)], lados=n, cor=LOUCA_DENTRO, lim=60)
    esp = lambda x, z: np.sin(4 * np.hypot(x, z) / .0095 + np.arctan2(z, x))          # rastro da colher em caracol
    P, F = Domo(.0766, .0045, .0766, p=3.0, q=.8, fases=[(2, 0, 0)], y0=.0345).malha(n, (1, .86, .6, .3))
    P = [p + [0, rastro * esp(p[0], p[2]) * (i >= n), 0] for i, p in enumerate(P)]
    m.malha("atlas", P, F, cor=lambda L: mistura(claro, escuro, .5 - .5 * esp(L[:, 0], L[:, 2])), lim=180)
    return m


def molho_pomodoro_potinho():
    m = _potinho("molho_pomodoro_potinho", "#D63A1C", "#B4240F")
    j = Junta()
    for x, z, g, s in ((-.018, .012, 20, 1), (.020, .006, 80, 1.1), (.004, -.021, 140, 1), (-.016, -.014, 60, .85), (.012, .022, 10, .8)):
        j.poe(*bola(.0072 * s, .0034 * s, .0056 * s, 7, 2), "#E65A36", (x, .0400, z), giro(0, g, 0))
    folhinha(j, (-.003, .0425, .001), giro(0, 30, 0), .027, .018)
    folhinha(j, (.012, .0418, -.004), giro(0, 150, 0), .021, .014, MANJ3)
    j.solta(m, lim=80)
    ajusta(m, .085, .045, .085).exportar()


def pesto_potinho():
    m = _potinho("pesto_potinho", "#5E962A", "#3B7219")
    j = Junta()
    q = np.random.default_rng(4)
    for i, (rho, t) in enumerate(Domo(1, 1, 1).espalha(22, .88, 3)):
        p = np.array([rho * .036 * np.cos(t), .0392, rho * .036 * np.sin(t)])
        if i % 3 == 0:
            j.poe(*bola(.0050, .0026, .0029, 6, 2), "#EFD9A2", p, giro(0, q.uniform(0, 180), 6))
        else:
            j.poe(*bola(.0034, .0012, .0022, 5, 1), ("#2F6A16", "#86B048")[i % 2], p, giro(0, q.uniform(0, 180), 0))
    folhinha(j, (.002, .0425, -.002), giro(0, -25, 0), .026, .018, MANJ3)
    j.solta(m, lim=70)
    ajusta(m, .085, .045, .085).exportar()


def gema_pecorino_potinho():
    m = _potinho("gema_pecorino_potinho", "#F0BE3C", "#E0A223")
    m.torno("atlas", [(.0155, .0375), (.0150, .0410), (.0115, .0440), (.0060, .0452), (0, .0455)], (-.008, 0, .004), lados=16, lim=180, cor=lambda L: mistura("#C85A08", "#EE8E12", suave(.037, .045, L[:, 1])))
    j = Junta()
    j.poe(*bola(.0034, .0008, .0020, 7, 1), "#FFE9AE", (-.0125, .0446, -.0008), giro(-8, 30, 14))
    q = np.random.default_rng(3)
    for i, (rho, t) in enumerate(Domo(1, 1, 1).espalha(34, .90, 3)):
        p = np.array([rho * .035 * np.cos(t), .0388, rho * .035 * np.sin(t)])
        if np.hypot(p[0] + .008, p[2] - .004) < .0165:
            continue
        if i % 4 == 0:
            j.poe(*bola(.0013, .0010, .0013, 4, 1), "#33231A", p + [0, .0006, 0])
        else:
            a = giro(0, q.uniform(0, 180), 0)
            tira(j, [p + a @ [-.0055, 0, 0], p + a @ [0, .0018, .0010], p + a @ [.0055, 0, 0]], .0019, .0011, "#FCF1D2", 4)
    j.solta(m, lim=70)
    ajusta(m, .085, .045, .085).exportar()


def gergelim_potinho():
    """Gergelim claro com uns pretos, amontoado na tigelinha."""
    m = _potinho("gergelim_potinho", "#C79A58", "#B98A48", .5, 0, "#2F6F7E")
    d = Domo(.070, .0100, .070, p=2.2, q=.8, fases=[(2, 0, 0)], y0=.0355)
    j = Junta()
    j.poe(*d.malha(16, (1, .7, .35)), "#C79A58")
    q = np.random.default_rng(3)
    for i, (rho, t) in enumerate(d.espalha(50, .97, 3)):
        P, F = bola(.0042, .0016, .0026, 5, 1)
        P = np.array(P); P[:, 2] *= 1 - .35 * P[:, 0] / .0042                       # gota
        j.poe(P, F, "#33271F" if i % 6 == 2 else ("#F3DFB0", "#E8CB8E", "#FAEBC8")[q.integers(3)], d.ponto(rho, t) + d.normal(rho, t) * .0006, alinha(d.normal(rho, t) + q.normal(0, .2, 3), q.uniform(0, 6.28)))
    j.solta(m, lim=60)
    ajusta(m, .07, .035, .07).exportar()


def gochujang_potinho():
    """Pasta de pimenta coreana, vermelha e brilhante, com o caracol da colher bem marcado."""
    m = _potinho("gochujang_potinho", "#C4220E", "#8E1206", .22, .0004, "#3A3634")
    a = np.linspace(9.6, 1.0, 34)
    pts = np.stack([.0030 * a * np.cos(a), .0375 + .0062 * (1 - a / 9.6), .0030 * a * np.sin(a)], 1)
    e = np.interp(np.linspace(0, 1, 34), [0, .12, .85, 1], [.0014, .0062, .0056, .0018])
    j = Junta()
    P, F = casca(caminho(pts, e, e * .8, 6), (.001, .004))
    j.poe(P, F, mistura("#A01408", "#DB3418", suave(.036, .046, P[:, 1])))
    for i in range(9):          # sementinhas de gergelim
        t, r = i * 2.39996 + .5, .030 * np.sqrt((i + .5) / 9)
        j.poe(*bola(.0021, .0009, .0013, 5, 1), "#F6E3B4", (r * np.cos(t), .0452 - .10 * r, r * np.sin(t)), giro(0, i * 50, 0))
    j.solta(m, lim=80)
    ajusta(m, .07, .035, .07).exportar()


def guanciale(ponto):
    m = fresco("guanciale_cubo_" + ponto, .4, alcance=.012, sombra=.45)
    pele, carne, carne2, gordo = {"cru": ("#7A3A22", "#BE3B36", "#A52E2C", "#F0CDB6"), "pronto": ("#5E2410", "#9A3518", "#7E2710", "#E3A25A"),
                                  "queimado": ("#17110F", "#2A1B17", "#1C1311", "#5A4433")}[ponto]
    s = .022
    q = np.random.default_rng({"cru": 1, "pronto": 2, "queimado": 3}[ponto])
    e = {"cru": .0, "pronto": .0004, "queimado": .0008}[ponto]
    # camadas de baixo pra cima: pele, gordura, carne, gordura, carne
    ys = [0, .0014, .0040, .0088, .0128, .0165, .0202, .0220]
    ks = [.86, .985, 1, 1, 1, 1, .985, .87]
    cam = [pele, pele, gordo, carne, gordo, carne2, carne2]
    enc = [1, 1, 1.0, .955, 1.0, .95, .97, 1] if ponto != "cru" else [1] * 8     # a carne encolhe mais que a gordura
    sec = [[(x + q.normal(0, e), y + (.0006 * np.sin(x * 300 + z * 200) if 1 < i < 6 else 0), z + q.normal(0, e)) for x, z in contorno(s * k * f, s * k * f, .0036, 2)] for i, (y, k, f) in enumerate(zip(ys, ks, enc))]
    P, F = casca(sec)
    n = len(sec[0])
    p = m.malha("atlas", P, F, lim=48)
    pinta(p, lambda f: cam[min(min(i // n for i in f), 6)] if max(f) < 8 * n else pele if max(f) == 8 * n else carne)
    j = Junta()
    if ponto == "cru":
        risco(j, [(-.0075, .02206, -.003), (-.002, .02206, .001), (.003, .02206, -.0015), (.0078, .02206, .002)], .0026, gordo, .5)
    else:
        for x, z, g in ((-.004, -.003, 20), (.004, .003, -30)):
            c, k = .0045 * np.cos(np.radians(g)), .0045 * np.sin(np.radians(g))
            risco(j, [(x - c, .02206, z - k), (x, .02206, z), (x + c, .02206, z + k)], .0024, "#D88A44" if ponto == "pronto" else "#6B5140", .4)
    j.solta(m, faz_sombra=False)
    ajusta(m, .022, .022, .022).exportar()


def guanciale_cubo_cru(): guanciale("cru")
def guanciale_cubo_pronto(): guanciale("pronto")
def guanciale_cubo_queimado(): guanciale("queimado")


def pecorino_pedaco():
    m = comida("pecorino_pedaco", alcance=.03, sombra=.45)
    # cunha: ponta pra esquerda, casca preta no arco da direita
    a = np.radians(np.linspace(-19, 19, 9))
    arco = [(.108 * np.cos(t) - .055, .108 * np.sin(t) * .985) for t in a]
    pts = [(-.050, -.0025), (-.028, -.0110), (.004, -.0215)] + arco + [(.004, .0215), (-.028, .0110), (-.050, .0025)]
    n = len(pts)
    q = np.random.default_rng(4)
    sec = []
    for y, k in ((0, .965), (.0025, 1), (.012, 1), (.026, 1), (.038, 1), (.0475, 1), (.050, .965)):
        lasca = [0 if 3 <= i <= 11 or k < 1 else q.uniform(-.0016, .0008) for i in range(n)]
        sec.append([(.012 + (x - .012) * k, y, z * k + np.sign(z) * l) for (x, z), l in zip(pts, lasca)])
    P, F = casca(sec)
    p = m.malha("atlas", P, F, lim=32)
    def cor(f):
        g, k = [i % n for i in f if i < 7 * n], [i // n for i in f if i < 7 * n]
        if len(g) == 2:
            return "#EAD39C"
        if all(3 <= i <= 11 for i in g):
            return "#2A2320" if min(k) not in (0, 5) else "#3D332D"
        return "#E2C68A" if min(k) else "#CDAE70"
    pinta(p, cor)
    j = Junta()
    # borda da casca por cima e furinhos da massa
    R = lambda r: [(r * np.cos(t) - .055, .05012, r * np.sin(t) * .985) for t in a]
    j.poe(R(.1035) + R(.0985), [(i, i + 1, 10 + i, 9 + i)[::-1] for i in range(8)], "#C49A5A")
    for x, z, r in ((-.020, .002, .0022), (.004, -.008, .0028), (.014, .010, .0020), (.028, -.012, .0024), (-.002, .009, .0016)):
        j.poe([(x + r * 1.3 * np.cos(t), .05010, z + r * .8 * np.sin(t)) for t in np.arange(7) * PI2 / 7], [tuple(range(7))[::-1]], "#C9A566")
    for x, y, r in ((-.024, .030, .0026), (.000, .018, .0032), (.016, .034, .0026), (.026, .014, .0022), (-.010, .010, .0018)):
        z = np.interp(x, [-.050, -.028, .004, .047], [.0025, .0110, .0215, .035])
        j.poe(*bola(r * 1.2, .0006, r * .8, 7, 1), "#B98E4C", (x, y, z), alinha([-.33, 0, .94]))
    j.solta(m, faz_sombra=False)
    ajusta(m, .11, .05, .07).exportar()


def lamen_ninho():
    m = fresco("lamen_ninho", .4, alcance=.016, sombra=.55)
    # fios penteados em onda, dobrados num rolo baixo
    d = Domo(.122, .024, .122, p=2.6, q=.6, seed=7, irreg=.05)
    j = Junta()
    j.poe(*d.malha(18, (1, .88, .6, .3)), "#B07E24")
    n = 12
    for k in range(n):
        c = -.88 + 1.76 * k / (n - 1)
        meia = np.sqrt(max(1 - c * c, .05)) * .97
        z = np.linspace(-meia, meia, 9 + int(8 * meia))
        x = c + .055 * np.sin(z * 9.5 + .5) + .02 * np.sin(z * 3 + k)
        no_domo(j, d, x, z, .0041, ("#E9BE52", "#DDAC3C", "#F1CE70")[k % 3], sobe=.0010 * np.sin(z * 5 + k * 2))
    s = np.linspace(0, 1, 13)            # um fio atravessado, que amarra o rolo
    no_domo(j, d, -.72 + 1.44 * s, .18 + .26 * np.sin(s * 6), .0041, "#F1CE70", sobe=.0050)
    j.solta(m, lim=75)
    ajusta(m, .13, .03, .13).exportar()


def chashu_fatia():
    m = fresco("chashu_fatia", .36, alcance=.012, sombra=.4)
    d = Domo(.058, 1, .053, seed=3, fases=[(2, .03, .4), (3, .035, 1.5), (5, .02, 2.0)])
    n = 26
    b = np.array([(d.w * d.borda(t) * np.cos(t), d.d * d.borda(t) * np.sin(t)) for t in np.arange(n) * PI2 / n])
    A = [np.c_[b[:, 0] * k, np.full(n, y), b[:, 1] * k] for y, k in ((0, .95), (.0018, 1), (.0056, 1), (.0076, .945), (.0078, .87), (.0078, .4))]
    p = m.malha("atlas", *casca(A), lim=50)
    pinta(p, lambda f: ("#5E2410", "#5E2410", "#5E2410", "#8A3E1C", "#B9694A", "#B9694A")[min(min(i // n, 5) for i in f)])
    j = Junta()
    a = np.linspace(.9, 11.6, 34)      # caracol de gordura
    risco(j, [(.00205 * t * np.cos(t) * 1.05, .00795, .00205 * t * np.sin(t) * .95) for t in a], .0034, "#F0CDA4", .3)
    a = np.linspace(3.2, 9.4, 20)      # veio de carne mais escuro
    risco(j, [(.00205 * (t + 3.3) * np.cos(t) * 1.02, .00792, .00205 * (t + 3.3) * np.sin(t) * .92) for t in a], .0014, "#8E4526", .2)
    j.solta(m, faz_sombra=False)
    ajusta(m, .06, .008, .055).exportar()


def ovo_ajitama():
    m = fresco("ovo_ajitama", .32, alcance=.014, sombra=.42)
    n = 22
    t = np.arange(n) * PI2 / n
    ovo = np.stack([np.cos(t) * (1 - .07 * np.cos(t)), np.sin(t) * (1 - .10 * np.cos(t))], 1)     # um lado mais pontudo
    A = [np.c_[ovo[:, 0] * .0225 * k, np.full(n, y), ovo[:, 1] * .0175 * k] for y, k in ((0, .30), (.0022, .58), (.0070, .83), (.0135, .97), (.0195, 1), (.0225, .985), (.0236, .935))]
    P, F = casca(A)
    p = m.malha("atlas", P[:-1], [f for f in F if len(P) - 1 not in f], lim=60)
    pinta(p, lambda f: ("#A8703A", "#A8703A", "#B57D44", "#C08A52", "#CD9A62", "#E6C79A")[min(min(i // n for i in f), 5)])
    anel = lambda a, b: [((i + 1) % n + a, i + a, i + b, (i + 1) % n + b) for i in range(n)]
    g = A[-1] * [.60, 0, .62] + [-.0010, 0, 0]
    m.malha("atlas", np.concatenate([A[-1], g + [0, .0238, 0]]), anel(0, n), lim=60, cor=lambda L: mistura("#F7EBD6", "#F0DDBA", suave(.013, .021, np.hypot(L[:, 0], L[:, 2]))))
    Y = np.concatenate([g + [0, .0238, 0], g * .84 + [0, .0247, 0], g * .45 + [0, .0246, 0], [[-.0010, .0245, 0]]])
    m.malha("atlas", Y, anel(0, n) + anel(n, 2 * n) + [(2 * n + (i + 1) % n, 2 * n + i, 3 * n) for i in range(n)], lim=180,
            cor=lambda L: mistura("#E8780C", "#C24E04", suave(.004, .012, np.hypot(L[:, 0], L[:, 2]))))
    P, F = bola(.0030, .0004, .0015, 7, 1)
    m.malha("atlas", P, F, (-.0050, .0250, -.0030), rot=(0, 30, 0), cor="#FFD890", lim=180, faz_sombra=False)
    ajusta(m, .045, .024, .035).exportar()


def _argola(j, pos, R, r, h, cor, dentro="#CBE39A", nl=8):
    """Rodelinha de cebolinha: canudo oco."""
    t = np.arange(nl) * PI2 / nl
    an = lambda k, y: np.stack([r * k * np.cos(t), np.full(nl, y), r * k * np.sin(t)], 1)
    P = np.concatenate([an(1, 0), an(1, h), an(.66, h), an(.60, h * .35), an(.66, 0)])
    F = [(a * nl + (i + 1) % nl, a * nl + i, (a + 1) * nl + i, (a + 1) * nl + (i + 1) % nl) for a in range(4) for i in range(nl)]
    j.poe(P, F, np.repeat([linear(cor), linear(cor) * 1.15, linear(dentro), linear(cor) * .7, linear(dentro)], nl, 0), pos, R)


def cebolinha_monte():
    m = fresco("cebolinha_monte", .45, alcance=.010, sombra=.5)
    q = np.random.default_rng(4)
    j = Junta()
    lug = [(.0115, k * PI2 / 5, .0010) for k in range(5)] + [(.0040, k * PI2 / 2 + .5, .0045) for k in range(2)] + [(.0015, 1.2, .0100)]
    for i, (r, t, y) in enumerate(lug):
        incl = 14 if i < 5 else 26
        _argola(j, (r * np.cos(t), y, r * np.sin(t)), giro(q.uniform(-incl, incl), 0, q.uniform(-incl, incl)), .0062 * q.uniform(.88, 1.06), .0048, ("#3E8A2C", "#5BA437", "#2F7424")[i % 3], nl=10)
    j.solta(m, lim=50)
    ajusta(m, .035, .015, .035).exportar()


def prato_fundo():
    m = comida("prato_fundo", alcance=.07, sombra=.44)
    n = 36
    m.torno("atlas", [(0, .004), (.056, .004), (.060, 0), (.068, 0), (.072, .005), (.080, .018), (.091, .0315), (.118, .0425), (.1235, .0462), (.125, .0482), (.1232, .0498), (.1200, .0494)], lados=n, cor=LOUCA, lim=60)
    m.torno("atlas", [(.1200, .0494), (.1130, .0466)], lados=n, cor=TOMATE)
    m.torno("atlas", [(.1130, .0466), (.0920, .0385), (.0860, .0345), (.0790, .0230), (.0700, .0140), (.0580, .0105), (0, .0100)], lados=n, lim=60,
            cor=lambda L: mistura(LOUCA_FUNDA, LOUCA_DENTRO, np.abs(np.hypot(L[:, 0], L[:, 2]) - .080) / .014))
    ajusta(m, .25, .05, .25).exportar()


# === WOK =========================================================================================
def yakisoba_ninho():
    m = fresco("yakisoba_ninho", .45, alcance=.018, sombra=.55)
    d = Domo(.120, .032, .120, p=2.2, q=.62, seed=9, irreg=.09)
    j = Junta()
    j.poe(*d.malha(18, (1, .88, .6, .3)), "#C99B50")
    emaranhado(j, d, ("#E8C684", "#DAB267", "#F0D59C"), 9, .0042, 18, 9, onda=.035)
    j.solta(m, lim=75)
    ajusta(m, .13, .04, .13).exportar()


def _brocolo(j, pos, R, s=1.0, bolas=11, nl=6, pintas=16):
    """Buquê: talo claro que abre e copa de bolinhas."""
    q = np.random.default_rng(int(s * 1000) + bolas)
    R, pos = np.asarray(R), np.array(pos, float)
    pe = lambda v: pos + R @ (np.array(v, float) * s)
    t = np.arange(7) * PI2 / 7
    P, F = casca([np.stack([r * np.cos(t), 0 * t + y, r * np.sin(t)], 1) for r, y in ((.0060, 0), (.0066, .0015), (.0058, .012), (.0100, .024))])
    j.poe(P * s, F, aneis_cor(("#D3E3A0", "#9CC25A", "#8DB84C", "#6E9E36"), 7), pos, R)
    lug = [(0, .0350, 0, .0125)] + [(.0125 * np.cos(a), .0290, .0125 * np.sin(a), .0098) for a in np.arange(5) * PI2 / 5] + [(.0165 * np.cos(a + .94), .0225, .0165 * np.sin(a + .94), .0072) for a in np.arange(5) * PI2 / 5]
    for x, y, z, r in lug[:bolas]:
        P, F = bola(r, r * .85, r, nl, 2)
        P = np.array(P) * q.uniform(.92, 1.10, (len(P), 1))
        j.poe(P * s, F, mistura("#22541C", "#5C9C34", suave(-.8, .9, P[:, 1] / r)), pe((x, y, z)), R)
    for i in range(pintas):          # florzinhas claras por cima
        a, u = i * 2.39996, np.sqrt((i + .5) / pintas) * .86
        v = np.array([u * np.cos(a), np.sqrt(1 - u * u), u * np.sin(a)])
        P, F = bola(.0024 * s, .0016 * s, .0024 * s, 4, 1)
        o = np.array([0, .026, 0])
        dist = 0
        for x, y, z, r in lug[:bolas]:
            c = np.array([x, y, z]) - o
            k = r * r - c @ c + (c @ v) ** 2
            dist = max(dist, c @ v + np.sqrt(k) if k > 0 else 0)
        j.poe(P, F, ("#79B844", "#66A63A")[i % 2], pe(o + v * dist * .97), R @ alinha(v, a))


def brocolis():
    m = comida("brocolis", alcance=.016, sombra=.5)
    j = Junta()
    _brocolo(j, (0, 0, 0), np.eye(3), 1.0, 11, 8, 18)
    j.solta(m, lim=100)
    ajusta(m, .045, .045, .045).exportar()


def _rodela_cenoura(j, pos, R, r=.0125, h=.0040, n=14):
    """Rodela de cenoura com miolo claro."""
    t = np.arange(n) * PI2 / n
    an = lambda k, y: np.stack([r * k * np.cos(t), np.full(n, y), r * k * np.sin(t)], 1)
    j.poe(*casca([an(.95, 0), an(1, h * .5), an(.90, h), an(.52, h), an(.42, h * 1.03)]), aneis_cor(("#BC420A", "#C44A0C", "#D45C10", "#D9641A", "#F09438"), n), pos, R)


def cenoura_rodelas():
    m = fresco("cenoura_rodelas", .45, alcance=.012, sombra=.5)
    j = Junta()
    for x, y, z, rx, rz, r in ((-.0165, .0004, .009, 0, 0, .0130), (.0145, .0004, .0115, 0, 0, .0125), (.0035, .0010, -.012, 0, 4, .0122), (-.0060, .0062, .000, 10, -14, .0125), (.0160, .0062, -.001, -8, 14, .0118)):
        _rodela_cenoura(j, (x, y, z), giro(rx, x * 3000, rz), r)
    j.solta(m, lim=55)
    ajusta(m, .06, .015, .05).exportar()


def _tira_carne(j, pos, g, comp, la, al, cores, q, onda=.003, nl=6, seg=5):
    """Tira de carne curvada; o último tom é o fio de gordura ou o brilho."""
    a = giro(0, g, 0)
    s = np.linspace(-1, 1, seg)
    f1, f2 = q.uniform(0, 6.28, 2)
    pts = [np.array(pos) + a @ [comp / 2 * x, onda * np.sin(x * 2.2 + f1), onda * 1.3 * np.sin(x * 2.5 + f2)] for x in s]
    k = np.clip(1.08 - .45 * abs(s) ** 3, .5, 1)
    P, F = casca(caminho(pts, la * k, al * k, nl, expo=2.6))
    b, e, g_ = (linear(c) for c in cores)
    C = [g_ if i == 1 else e if (r + i) % 3 == 0 else b * (1.12 if np.sin((i + .5) * PI2 / nl) > .1 else .80) for r in range(seg) for i in range(nl)]
    j.poe(P, F, np.array(C + [e, e]))


def _carne(ponto):
    m = fresco("carne_tirinhas_" + ponto, .36, alcance=.014, sombra=.5)
    cores = {"cru": ("#B02A28", "#9A2020", "#C9594C"), "pronto": ("#7A3A1C", "#5E2812", "#B0693A")}[ponto]
    q = np.random.default_rng(3)
    j = Junta()
    for x, y, z, g, c in ((-.022, .0055, .017, 15, .046), (.018, .0055, .019, -20, .044), (-.024, .0055, -.010, -35, .042), (.022, .0055, -.012, 30, .046), (.000, .0055, -.022, 0, .042),
                          (-.008, .0130, .008, -8, .050), (.010, .0130, -.006, 40, .046), (-.010, .0145, -.010, 70, .036), (.004, .0195, .002, 12, .046)):
        _tira_carne(j, (x, y, z), g, c, .0082, .0042, cores, q, .0022, 7, 5)
    if ponto == "pronto":
        for x, y, z in ((-.012, .0190, .010), (.012, .0235, .003), (-.004, .0238, .000), (.020, .0165, -.006), (.002, .0180, .013), (-.018, .0120, -.004)):
            j.poe(*bola(.0021, .0009, .0013, 5, 1), "#F2DDB0", (x, y, z), giro(0, x * 9000, 0))
    j.solta(m, lim=70)
    ajusta(m, .08, .025, .07).exportar()


def carne_tirinhas_cru(): _carne("cru")
def carne_tirinhas_pronto(): _carne("pronto")


def repolho_monte():
    m = fresco("repolho_monte", .5, alcance=.014, sombra=.5)
    j = Junta()
    P, F = Domo(.066, .017, .056, seed=2, irreg=.12).malha(12, (1, .7))
    j.poe(P, F, "#7BA03A")
    q = np.random.default_rng(2)
    dm = Domo(.080, .020, .070, p=2.0, q=.7, fases=[(2, 0, 0)])
    cores = (("#D3E09A", "#84B040"), ("#BCD474", "#6E9E32"), ("#E6EBB8", "#A3C65A"))
    a = np.linspace(-1, 1, 7)
    for i, (rho, t) in enumerate(dm.espalha(14, .80, 3)):       # tiras largas, curvas, do branco pro verde
        p, c, g = dm.ponto(rho, t), q.uniform(.75, 1.05) * .035, t + np.pi / 2 + q.uniform(-.7, .7)
        b = .75 * c * (1 - a * a) * q.choice([-1, 1])
        y = np.maximum(p[1] + .10 * c * np.cos(a * 2.6) - .002, .0014)
        pts = np.stack([p[0] * .8 + np.cos(g) * a * c - np.sin(g) * b, y, p[2] * .8 + np.sin(g) * a * c + np.cos(g) * b], 1)
        c0, c1 = (linear(x) for x in cores[i % 3])
        tira(j, pts, .0058 * (1 - .45 * abs(a) ** 3), .0014, [c0 + (c1 - c0) * k / 6 for k in range(7)], 4)
    j.solta(m, lim=60)
    ajusta(m, .08, .03, .07).exportar()


CAMARAO = {"cru": ("#74878E", "#B9B5A6", "#4F6070"), "pronto": ("#D34E1E", "#F0A47C", "#BE2F12")}


def _camarao(j, pos, R, s=1.0, cores=CAMARAO["pronto"], nl=8, seg=12, nr=6):
    """Camarão limpo enrolado em C, deitado, com anéis e rabo em leque."""
    a = np.radians(np.linspace(200, -62, seg))
    u = np.linspace(0, 1, seg)
    raio = .0158 + .0022 * u
    pts = np.stack([raio * np.cos(a), .0095 + 0 * a, -raio * np.sin(a)], 1)
    e = np.interp(u, [0, .06, .25, .6, .9, 1], [.0050, .0082, .0094, .0082, .0056, .0046]) * np.where(np.arange(seg) % 2 == 0, 1.03, .93)
    sec = caminho(pts, e, e * .98, nl)
    c0, c1, c2 = (linear(c) for c in cores)
    C = []
    for k in range(seg):
        for i in range(nl):
            fora = np.dot(sec[k][i] - pts[k], [np.cos(a[k]), 0, -np.sin(a[k])]) / e[k]
            b = c0 if k % 2 else c1
            b = b + (c1 - b) * .55 * suave(.2, -1, fora) if fora < .2 else b
            C.append(b * (.80 + .20 * suave(-1, .3, fora)))
    P, F = casca(sec, (.002, 0))
    j.poe(P * s, F, np.array(C + [c1, c2]), pos, R)
    T = pts[-1] - pts[-2]; T /= np.linalg.norm(T)
    B = np.cross([0, 1, 0], T)
    for g in (-.62, 0, .62):
        v, L, p0 = T * np.cos(g) + B * np.sin(g), .0145 if g else .0125, pts[-1] - T * .002
        P, F = casca(caminho([p0, p0 + v * L * .45, p0 + v * L * .85, p0 + v * L], [.0022, .0042, .0040, .0012], [.0022, .0016, .0011, .0006], nr))
        j.poe(P * s, F, np.concatenate([np.repeat([c2, c2, c2 * 1.25, c2 * 1.25], nr, 0), [c2, c2]]), pos, R)


def camarao(ponto):
    m = fresco("camarao_" + ponto, .34, alcance=.012, sombra=.45)
    j = Junta()
    _camarao(j, (0, 0, 0), None, 1, CAMARAO[ponto], 10, 14)
    j.solta(m, lim=70)
    ajusta(m, .055, .02, .05).exportar()


def camarao_cru(): camarao("cru")
def camarao_pronto(): camarao("pronto")


def ervilha_monte():
    m = fresco("ervilha_monte", .42, alcance=.010, sombra=.55)
    j = Junta()
    q = np.random.default_rng(3)
    lug = [(.0185, k * PI2 / 9, .0052) for k in range(9)] + [(.0085, k * PI2 / 4 + .4, .0056) for k in range(4)] + [(.0100, k * PI2 / 4 + 1.0, .0125) for k in range(4)] + [(.001, 0, .0160)]
    for i, (r, t, y) in enumerate(lug):
        s = .0053 * q.uniform(.93, 1.08)
        P, F = bola(s, s * .97, s, 7, 3)
        c = linear(("#5C9E22", "#4C8C1C", "#6CAE30")[i % 3])
        j.poe(P, F, np.array([c * (.78 + .38 * suave(-1, 1, p[1] / s)) for p in P]), (r * np.cos(t), y, r * .92 * np.sin(t)), giro(q.uniform(-30, 30), i * 50, 0))
    j.solta(m)
    ajusta(m, .05, .02, .045).exportar()


def _coalho(j, pos, r, q, nl=8, na=3):
    """Pedaço fofo de ovo mexido."""
    P, F = bola(r, r * .62, r * .82, nl, na)
    P = np.array(P); u = P / r
    P = P * (1 + .16 * np.sin(u[:, 0] * 4 + q.uniform(0, 6)) + .13 * np.cos(u[:, 2] * 5 + q.uniform(0, 6)))[:, None]
    j.poe(P, F, mistura("#D98E14", "#F7CE4A", suave(-.6, .55, P[:, 1] / r)), pos, giro(q.uniform(-15, 15), q.uniform(0, 360), q.uniform(-15, 15)))


def ovo_mexido_monte():
    m = fresco("ovo_mexido_monte", .5, alcance=.014, sombra=.5)
    q = np.random.default_rng(5)
    j = Junta()
    for r, t, y, s in [(.024, k * PI2 / 7, .0065, .0135) for k in range(7)] + [(.010, k * PI2 / 3 + .5, .0125, .0135) for k in range(3)] + [(.002, 0, .0185, .0110)]:
        _coalho(j, (r * np.cos(t), y, r * .92 * np.sin(t)), s * q.uniform(.9, 1.12), q)
    for x, y, z in ((-.010, .0205, .008), (.014, .0175, .006), (.002, .0232, -.004), (-.020, .0135, -.004), (.006, .0145, .020)):
        _argola(j, (x, y, z), giro(12, x * 3000, 10), .0024, .0022, "#4C9A30", nl=6)
    j.solta(m, lim=75)
    ajusta(m, .075, .025, .07).exportar()


def espinafre_monte():
    m = fresco("espinafre_monte", .4, alcance=.012, sombra=.55)
    j = Junta()
    P, F = Domo(.050, .014, .046, seed=2, irreg=.15).malha(12, (1, .7))
    j.poe(P, F, "#1C4A1A")
    q = np.random.default_rng(8)
    for i, (r, t, y, c) in enumerate([(.017, k * PI2 / 6, .0065, .027) for k in range(6)] + [(.007, k * PI2 / 4 + .5, .0130, .025) for k in range(4)] + [(0, .4, .0175, .022)]):
        folhinha(j, (r * np.cos(t), y, r * .92 * np.sin(t)), giro(q.uniform(-22, 22), -np.degrees(t) + q.uniform(-50, 50), q.uniform(-14, 4)), c, .0175, ("#235A1A", "#306E24", "#1C4C16")[i % 3], ("#5E9A44", "#4F8E3A")[i % 2], .22, 5)
    for x, z, g, y in ((-.012, .012, 30, .0140), (.013, .006, -40, .0150), (.002, -.013, 80, .0145)):
        a = giro(0, g, 0)
        tira(j, [np.array([x, y, z]) + a @ [s * .011, .0016 * (1 - s * s), .0025 * s * s] for s in (-1, 0, 1)], .0014, .0014, "#A5C872", 5)
    j.solta(m, lim=60)
    ajusta(m, .06, .025, .055).exportar()


def broto_monte():
    m = fresco("broto_monte", .42, alcance=.012, sombra=.5)
    j = Junta()
    P, F = Domo(.046, .012, .042, seed=2, irreg=.15).malha(12, (1, .7))
    j.poe(P, F, "#D6CBA2")
    q = np.random.default_rng(6)
    for i in range(14):
        t, r = i * 2.39996, .021 * np.sqrt((i + .5) / 14)
        g = t + 1.57 + q.uniform(-.8, .8)
        c = np.array([r * np.cos(t), .0165 - .011 * (r / .021) ** 1.5, r * .9 * np.sin(t)])
        dx = np.array([np.cos(g), 0, np.sin(g)]); dz = np.array([-dx[2], 0, dx[0]])
        b = q.choice([-1, 1]) * .0045
        pts = [np.maximum(c + dx * .0135 * s + dz * b * (1 - s * s) + [0, .0018 * (1 - s * s) + (.0022 if s > .9 else 0), 0], [-9, .0016, -9]) for s in (-1, -.4, .3, 1)]
        tira(j, pts, [.0008, .0019, .0020, .0017], [.0008, .0019, .0020, .0017], ["#D9C69A", "#F3EAD2", "#F7F0DC", "#F0E6B8"], 5)
        j.poe(*bola(.0036, .0027, .0026, 6, 1), ("#DDB23A", "#CFA02C")[i % 2], pts[-1] + dx * .0016 + [0, .0006, 0], giro(0, -np.degrees(g), 20))
    j.solta(m, lim=80)
    ajusta(m, .06, .025, .055).exportar()


def cenoura_tirinhas_monte():
    m = fresco("cenoura_tirinhas_monte", .45, alcance=.012, sombra=.5)
    q = np.random.default_rng(3)
    for i in range(15):
        t, r = i * 2.39996, .0165 * np.sqrt((i + .5) / 15)
        y = .0195 - .0165 * (r / .0165) ** 1.6
        m.caixa("atlas", (q.uniform(.026, .036), .0042, .0042), (r * np.cos(t), max(y, .0024), r * np.sin(t)), ch=.0009, seg=1, rot=(q.uniform(0, 40), q.uniform(0, 180), q.uniform(-9, 9)),
                cor=("#D4580E", "#C2480A", "#E06C1C")[i % 3], lim=50)
    ajusta(m, .06, .025, .055).exportar()


def bulgogi_monte():
    m = fresco("bulgogi_monte", .3, alcance=.012, sombra=.5)
    q = np.random.default_rng(9)
    j = Junta()
    for x, y, z, g, c in ((-.014, .0045, .013, 10, .034), (.014, .0045, .012, -25, .034), (-.015, .0045, -.010, 35, .034), (.015, .0045, -.011, -10, .034), (-.004, .0115, .005, 60, .034), (.006, .0115, -.005, -40, .032), (.000, .0170, .002, 15, .030)):
        _tira_carne(j, (x, y, z), g, c, .0088, .0026, ("#6E2C14", "#4A1A0A", "#A5562A"), q, .0030, 6, 7)
    for i, (x, y, z) in enumerate(((-.008, .0205, .005), (.006, .0215, .004), (.001, .0200, -.004), (.014, .0120, .008), (-.015, .0110, .010), (.012, .0145, -.006), (-.008, .0155, -.006), (.002, .0150, .012))):
        j.poe(*bola(.0022, .0010, .0013, 5, 1), "#F4E2BA", (x, y, z), giro(0, i * 50, 0))
    for x, y, z in ((-.002, .0187, .009), (.011, .0162, -.001), (-.013, .0137, .002)):
        _argola(j, (x, y, z), giro(14, x * 3000, -10), .0032, .0026, "#4C9A30", nl=7)
    j.solta(m, lim=70)
    ajusta(m, .06, .025, .055).exportar()


def yakisoba_monte():
    m = fresco("yakisoba_monte", .32, alcance=.02, sombra=.55)
    d = Domo(.150, .040, .140, p=2.2, q=.62, seed=9, irreg=.08)
    j = Junta()
    j.poe(*d.malha(18, (1, .85, .45)), "#8A4E1A")
    emaranhado(j, d, ("#B4702A", "#9C5A1E", "#C78438"), 7, .0052, 12, 9)
    j.solta(m, lim=75)
    q = np.random.default_rng(4)
    j = Junta()
    _brocolo(j, (-.038, .017, .026), giro(16, 0, 20), .84, 6, 5, 6)
    _brocolo(j, (.036, .017, -.030), giro(-14, 40, -22), .84, 6, 5, 6)
    for x, y, z, rx, rz in ((.030, .0365, .028, 24, -14), (-.012, .0435, -.026, -18, 8), (-.052, .0245, -.022, -22, 34)):
        _rodela_cenoura(j, (x, y, z), giro(rx, x * 2000, rz), .0140, .0040, 10)
    for x, y, z, g, c in ((-.006, .0475, .012, 25, .046), (.012, .0480, -.006, -50, .042), (.056, .0255, .008, 80, .040), (-.012, .0290, .052, 5, .042)):
        _tira_carne(j, (x, y, z), g, c, .0085, .0042, ("#6E3418", "#52220E", "#A05C30"), q, .0026, 6, 5)
    for x, y, z, g in ((-.030, .0440, .000, 60), (.024, .0450, .012, -10), (.004, .0360, .040, 40)):       # repolho
        a = giro(0, g, 0)
        tira(j, [np.array([x, y, z]) + a @ [s * .017, .0035 * np.cos(s * 3), .004 * s * s] for s in np.linspace(-1, 1, 5)], .0060, .0014, ["#EDF0C2", "#DCE8A0", "#CFE08E", "#B4D070", "#98C054"], 4)
    j.solta(m, lim=65)
    ajusta(m, .16, .06, .15).exportar()


def arroz_frito_monte():
    m = fresco("arroz_frito_monte", .42, alcance=.02, sombra=.5)
    d = Domo(.142, .046, .132, p=2.2, q=.62, seed=2)
    j = Junta()
    q = np.random.default_rng(7)
    P, F = d.malha(18, (1, .93, .78, .6, .4, .2))           # miolo já granulado: altura e tom sorteados
    P = np.array(P) + q.normal(0, .0015, (len(P), 3))
    j.poe(P, F, mistura("#B47C2A", "#E8BC62", q.uniform(0, 1, len(P))))
    j.solta(m, lim=8)
    j = Junta()
    graos(j, d, 54, ("#EBC36C", "#DDAE50", "#F3D489"), (.0092, .0050), 5)
    for i, (rho, t) in enumerate(d.espalha(17, .93, 11)):
        p, n = d.ponto(rho, t), d.normal(rho, t)
        if i % 2 == 0:             # ervilha
            j.poe(*bola(.0052, .0052, .0052, 6, 2), ("#5C9E22", "#6CAE30")[i % 4 // 2], p + n * .002, giro(0, i * 40, 20))
        elif i % 4 == 1:
            _coalho(j, p + n * .002, .0100, q, 6, 2)
        else:                      # cenoura em cubo
            j.poe(*casca([[(x, y, z) for x, z in contorno(.0085 * f, .0085 * f, 0)] for y, f in ((-.004, 1), (.003, 1), (.0042, .8))]), "#E06E18", p + n * .001, alinha(n, i))
    for x, y, z, g in ((-.028, .0370, .024, 20), (.030, .0370, .018, -100), (.000, .0405, -.030, 170)):
        _camarao(j, (x, y, z), alinha([x * 9, 1, z * 9], np.radians(g)), .86, CAMARAO["pronto"], 6, 8, 4)
    j.solta(m, lim=70)
    ajusta(m, .15, .055, .14).exportar()


def tigela_pedra():
    """Dolsot de pedra preta no pires de madeira. Fundo de dentro em y = 0,028; boca livre de 0,17."""
    m = comida("tigela_pedra", alcance=.09, sombra=.42)
    n = 28
    m.torno("atlas", [(0, 0), (.094, 0), (.101, .002), (.105, .007), (.105, .014), (.1025, .0185), (.098, .0195), (.093, .0170), (.086, .0140), (0, .0140)], lados=n, lim=50,
            cor=lambda L: mistura(MAD2, MAD, suave(0, .018, L[:, 1])) * (1 + .11 * np.sin(L[:, 0] * 260 + 2 * np.sin(L[:, 2] * 40)))[:, None])
    r = np.random.default_rng(5).uniform(0, 1, 999)
    def pedra(perfil, a, b):
        m.torno("atlas", perfil, lados=n, lim=55, cor=lambda L: mistura(a, b, r[:len(L)]))
    pedra([(.060, .0145), (.074, .0150), (.086, .0240), (.0945, .0400), (.0980, .0600), (.0985, .0720)], "#2B2B2F", "#46464B")
    pedra([(.0985, .0720), (.1020, .0755), (.1028, .0815), (.1010, .0875), (.0965, .0900), (.0915, .0890), (.0880, .0850)], "#4A4A50", "#66666C")
    pedra([(.0880, .0850), (.0870, .0700), (.0825, .0500), (.0720, .0360), (.0560, .0290), (.030, .0280), (0, .0280)], "#242428", "#38383D")
    ajusta(m, .21, .09, .21).exportar()


def caixinha_yakisoba():
    """Caixa de papel aberta, vazia (fundo de dentro em y = 0,004; boca de 0,078 x 0,066 em y = 0,083)."""
    m = comida("caixinha_yakisoba", alcance=.07, sombra=.42)
    B, T, h = (.062, .052), (.080, .068), .083
    ret = lambda t, y, k=0.0: [(x, y, z) for x, z in contorno(t[0] - k, t[1] - k, .0040, 2)]
    sec = [ret(B, 0, .003), ret(B, .0015), ret(T, h), ret(T, h, .0032), ret(B, .004, .0032)]
    n = len(sec[0])
    p = m.malha("atlas", *casca(sec), lim=40)
    pinta(p, lambda f: "#D8C6A6" if min(min(i // n, 4) for i in f) >= 3 else "#F3E7D2")
    def aba(meia, dist, eixo, alt, pend, fecha, cor):          # abas abertas pra fora
        base = [(-meia, 0), (meia, 0), (meia * .97, alt * .45), (meia * fecha, alt * .92), (meia * (fecha - .12), alt), (-meia * (fecha - .12), alt), (-meia * fecha, alt * .92), (-meia * .97, alt * .45)]
        A = np.array([(x, h - .001 + y * np.cos(pend), dist + y * np.sin(pend)) for x, y in base])
        v = np.array([0, -np.sin(pend), np.cos(pend)]) * .0014
        k = len(base)
        G = [tuple(range(k)), tuple(range(k, 2 * k))[::-1]] + [(i, i + k, (i + 1) % k + k, (i + 1) % k) for i in range(k)]
        q = m.malha("atlas", np.concatenate([A + v, A - v]) @ giro(0, eixo, 0).T, G, lim=30)
        pinta(q, lambda f: cor if all(i < k for i in f) else "#DCCBAC")
    for g in (0, 180):
        aba(.037, .0325, g, .0300, np.radians(24), .62, "#F3E7D2")
        aba(.031, .0385, g + 90, .0255, np.radians(26), .80, "#EADBC0")
    # selo tomate com tigelinha e hashi, na frente e atrás; faixas embaixo
    inc = np.arctan2((T[1] - B[1]) / 2, h)
    j = Junta()
    for g in (0, 180):
        def chapa(pts, cor, o):
            Q = [(x, y * np.cos(inc) - o * np.sin(inc), B[1] / 2 + y * np.sin(inc) + o * np.cos(inc)) for x, y in pts]
            s = sum(pts[i - 1][0] * pts[i][1] - pts[i][0] * pts[i - 1][1] for i in range(len(pts)))
            j.poe(Q, [tuple(range(len(Q)))[::1 if s > 0 else -1]], cor, R=giro(0, g, 0))
        cy = .042
        chapa([(.0215 * np.cos(t), cy + .0215 * np.sin(t)) for t in np.arange(22) * PI2 / 22], TOMATE, .0004)
        chapa([(.0130 * np.cos(t), cy - .001 + .0125 * np.sin(t)) for t in np.linspace(np.pi, PI2, 11)], "#FFF3DC", .0008)
        for x0, x1 in ((-.002, .008), (.004, .014)):
            chapa([(x0 - .0011, cy + .0015), (x0 + .0011, cy + .0015), (x1 + .0009, cy + .0150), (x1 - .0009, cy + .0150)], "#FFF3DC", .0008)
        for y0, w in ((.0040, .0285), (.0095, .0292)):
            chapa([(-w, y0), (w, y0), (w + .0003, y0 + .0028), (-w - .0003, y0 + .0028)], TOMATE, .0004)
    j.solta(m, faz_sombra=False)
    ajusta(m, .10, .11, .09).exportar()


def shoyu_garrafinha():
    m = fresco("shoyu_garrafinha", .2, alcance=.05, sombra=.42)
    n = 22
    for perfil, cor in (([(0, .001), (.017, .001), (.0195, 0), (.0225, .0015), (.0245, .0060), (.0250, .0160), (.0240, .0260)], "#3A170B"),
                        ([(.0240, .0260), (.0243, .0265), (.0215, .0480), (.0212, .0485)], "#F6E8CC"),          # rótulo
                        ([(.0212, .0485), (.0180, .0625), (.0135, .0760)], "#3A170B"), ([(.0135, .0760), (.0112, .0860), (.0112, .0930)], "#A8764E"),   # vidro sem molho
                        ([(.0112, .0925), (.0150, .0930), (.0162, .0950), (.0162, .1080), (.0140, .1150), (.0100, .1220), (.0092, .1275), (.0070, .1300), (0, .1302)], "#CC2F18"),
                        ([(.0165, .0985), (.0165, .1015)], "#F6E8CC")):
        m.torno("atlas", perfil, lados=n, cor=cor, lim=55)
    for s in (-1, 1):                      # bicos
        m.tubo("atlas", [(s * .009, .1120, 0), (s * .0155, .1185, 0), (s * .0190, .1215, 0)], [.0052, .0040, .0030], lados=8, cor="#CC2F18")
    j = Junta()                            # selo redondo no rótulo e brilho do vidro
    def curvo(x, y, o):
        r = np.interp(y, [.0265, .0480], [.0243, .0215]) + o
        return (r * np.sin(x / .023), y, r * np.cos(x / .023))
    for g in (0, 180):
        for r, c, o in ((.0085, TOMATE, .0004), (.0040, "#F6E8CC", .0008)):
            Q = [curvo(0, .0372, o)] + [curvo(r * np.cos(t), .0372 + r * np.sin(t), o) for t in np.arange(14) * PI2 / 14]
            j.poe(Q, [(0, 1 + i, 1 + (i + 1) % 14) for i in range(14)], c, R=giro(0, g, 0))
    pr = lambda y: np.interp(y, [.006, .016, .0255, .0485, .0625, .076, .086], [.0245, .0250, .0241, .0212, .0180, .0135, .0112]) + .0004
    for y0, y1 in ((.006, .0240), (.052, .084)):
        Q = [(pr(y) * np.sin(a), y, pr(y) * np.cos(a)) for y, w in zip(np.linspace(y0, y1, 5), (.02, .09, .10, .09, .02)) for a in (-.75 - w, -.75 + w)]
        j.poe(Q, [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(4)], "#C98E66")
    j.solta(m, faz_sombra=False)
    ajusta(m, .05, .13, .05).exportar()


SUSHI = [arroz_sushi_monte, arroz_sushi_bolinho, nori_folha, salmao_bloco, salmao_fatia, pepino_tira, kani_bastao, abacate_tira, cream_cheese_tira, gengibre_monte, wasabi_bolinha,
         onigiri_arroz, onigiri_alga, temaki_pronto, temaki_suporte, tabua_sushi, prato_ardosia, gergelim_potinho]
MASSAS = [espaguete_cru, espaguete_solto, ninho_pomodoro, ninho_pesto, ninho_carbonara, nhoque_unidade, nhoque_monte, molho_pomodoro_potinho, pesto_potinho, gema_pecorino_potinho,
          guanciale_cubo_cru, guanciale_cubo_pronto, guanciale_cubo_queimado, pecorino_pedaco, lamen_ninho, chashu_fatia, ovo_ajitama, nori_quadrado, cebolinha_monte, prato_fundo]
WOK = [yakisoba_ninho, yakisoba_monte, arroz_frito_monte, carne_tirinhas_cru, carne_tirinhas_pronto, brocolis, repolho_monte, cenoura_rodelas, camarao_cru, camarao_pronto, ervilha_monte,
       ovo_mexido_monte, espinafre_monte, broto_monte, cenoura_tirinhas_monte, bulgogi_monte, tigela_pedra, caixinha_yakisoba, shoyu_garrafinha, gochujang_potinho]
BLOCOS = {"sushi": SUSHI, "massas": MASSAS, "wok": WOK}
if __name__ == "__main__":
    pedidos = sys.argv[1:] or list(BLOCOS)
    for nome, bloco in BLOCOS.items():
        for f in bloco:
            if nome in pedidos or f.__name__ in pedidos:
                f()
