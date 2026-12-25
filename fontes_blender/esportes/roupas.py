"""Roupas da loja de esportes: camisas, shorts, calças, banho, kimono, meias, pilha dobrada e cabide.
Pivô no topo do colarinho/cós (y=0), peito em +Z, com volume (vai no cabide e veste o manequim). Ver ESPORTES.md.
Uso: python3 fontes_blender/esportes/roupas.py [ids...]

Todo o tecido de uma peça é uma malha só (Pano), repartida por cor depois das contas da normal: a listra é recorte
da própria malha, sem degrau nem emenda na luz."""
import pathlib, sys
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "estudio"))
from base import Modelo, contorno, curva, giro
from salao import suave
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

PASTA = "assets/modelos/produtos/esportes/"
BRANCO = ("#FFFFFF", 0.0, .6, None)
# etiqueta de cor de cada face: (componente, cor, tom)
PINT, DET = ("pintura", None, 1.0), ("detalhe", None, 1.0)
ESC, DESC = ("pintura", None, .16), ("detalhe", None, .16)  # avesso, visto pela gola e pela barra
MANGA = ("pintura", None, .999)  # igual à pintura, mas os desenhos do tronco (faixa, chevron) não pegam nela
CREME, ACO, ESCURO, CARTAO = "#F6E9D2", "#C3CBD1", "#33343A", "#CDA978"


def atlas(cor, tom=1.0):
    return ("atlas", cor, tom)


class Peca(Modelo):
    """Produto do ramo: pintura/detalhe brancos e normal comum entre os recortes de cor do mesmo pano."""
    def __init__(self, id, chao=False, alcance=.05, sombra=.5):
        super().__init__(id, PASTA + id + ".glb", {"pintura": BRANCO, "detalhe": BRANCO, "madeira": ("#C98E5B", 0.0, .5, "madeira_media")},
                         chao=chao, alcance=alcance, sombra=sombra)
        self.prontas, self.alvo, self.desce = {}, None, 0.0  # desce: gola em pé e capuz empurram o pano pra baixo de y=0

    def _normais(self, P, F, lim):
        return self.prontas[id(F)] if id(F) in self.prontas else Modelo._normais(P, F, lim)

    def _sombra(self, pts, nor):
        return super()._sombra(pts + nor * .004, nor)  # pano curvo: a amostra tem que sair de dentro da malha

    def reparte(self, P, F, T, lim, alvo=True):
        """Registra a malha inteira como uma peça por cor, com a normal já calculada no conjunto."""
        n, N = Modelo._normais(P, F, lim)
        for t in dict.fromkeys(T):
            s = np.array([x == t for x in T])
            f = F[s]
            self.prontas[id(f)] = (n[s], N[s])
            self._sem += 1
            self.pecas.append(dict(comp=t[0], P=P, L=P, F=f, no=None, cor=t[1], tom=t[2], veio=None, uv="caixa", lim=lim, sem=self._sem, faz=True))
        if alvo:
            self.alvo = BVHTree.FromPolygons([tuple(p) for p in P], F.tolist())

    def toca(self, o, d):
        """Onde o raio bate no último pano: (ponto, normal). Serve pra pousar gola, cadarço, bolso, escudo."""
        p, n, _, _ = self.alvo.ray_cast(Vector(o) + Vector((.00013, .00011, .00017)), Vector(d))  # fora do vértice exato, senão o raio escapa pela emenda
        return (np.array(p), np.array(n)) if p else (None, None)

    def exportar(self, ver=True):
        for p in self.pecas:
            p["P"] = p["P"] - [0, self.desce, 0]
        tri = super().exportar(ver)
        if tri > self.teto:
            print(f"   !!! {self.id} passou do teto de {self.teto}")
        return tri
    teto = 700


class Pano:
    """Malha em construção: pontos, faces e a etiqueta de cor de cada face."""
    def __init__(self):
        self.P, self.F, self.T = [], [], []

    def pts(self, ps):
        self.P += [tuple(map(float, p)) for p in ps]
        return list(range(len(self.P) - len(ps), len(self.P)))

    def face(self, idx, tag):
        self.F.append(tuple(idx)); self.T.append(tag)

    def tira(self, A, B, tag, fecha=False, vira=False):
        """Faixa de quads entre duas linhas de pontos (A embaixo, B em cima, andando pra direita de quem olha)."""
        n = len(A)
        for i in range(n if fecha else n - 1):
            j = (i + 1) % n
            q = (A[i], A[j], B[j], B[i])
            self.face(q[::-1] if vira else q, tag[i] if isinstance(tag, list) else tag)

    def aneis(self, secoes, tags, tampas=(None, None)):
        """Casca por contornos fechados; tags: uma por faixa (ou uma lista por coluna). Acerta o lado de fora sozinha."""
        I = [self.pts(s) for s in secoes]
        ini = len(self.F)
        for k, (A, B) in enumerate(zip(I, I[1:])):
            self.tira(A, B, tags[k] if isinstance(tags, list) else tags, fecha=True)
        if tampas[0]:
            self.face(I[0][::-1], tampas[0])
        if tampas[1]:
            self.face(I[-1], tampas[1])
        P = np.array(self.P)
        c = P[I[0]].mean(0)  # volume com sinal, contado do meio do primeiro contorno
        vol = 0
        for f in self.F[ini:]:
            q = P[list(f)] - c
            vol += sum(np.dot(q[0], np.cross(q[i], q[i + 1])) for i in range(1, len(q) - 1))
        if vol < 0:
            self.F[ini:] = [f[::-1] for f in self.F[ini:]]
        return I

    def solta(self, m, lim=58, cortes=(), pinta=None, alvo=True):
        """cortes: (ponto, normal, filtro(centro, normal da face)) marca a divisa de cor; pinta(centro, normal, etiqueta) -> etiqueta."""
        tags = []
        num = lambda t: tags.index(t) if t in tags else (tags.append(t), len(tags) - 1)[1]
        bm = bmesh.new()
        vs = [bm.verts.new(p) for p in self.P]
        bm.verts.index_update()
        for f, t in zip(self.F, self.T):
            f = [v for i, v in enumerate(f) if v not in f[:i]]
            if len(f) > 2 and bm.faces.get([vs[i] for i in f]) is None:
                bm.faces.new([vs[i] for i in f]).material_index = num(t)
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=2e-5)
        bm.normal_update()
        for co, no, filtro in cortes:
            fs = [f for f in bm.faces if tags[f.material_index] in (PINT, DET) and (filtro is None or filtro(f.calc_center_median(), f.normal))]
            g = list({v for f in fs for v in f.verts}) + list({e for f in fs for e in f.edges}) + fs
            bmesh.ops.bisect_plane(bm, geom=g, plane_co=co, plane_no=no, dist=4e-4)
            bm.normal_update()
        if pinta:
            for f in bm.faces[:]:
                f.material_index = num(pinta(np.array(f.calc_center_median()), np.array(f.normal), tags[f.material_index]))
        bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="BEAUTY")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        bm.verts.index_update()
        P = np.array([v.co for v in bm.verts], float)
        ok = [f for f in bm.faces if f.calc_area() > 1e-9]
        F, T = np.array([[v.index for v in f.verts] for f in ok], int), [tags[f.material_index] for f in ok]
        bm.free()
        m.reparte(P, F, T, lim, alvo)


# --- coisas que pousam no pano -------------------------------------------------------------------
def fita(m, comp, caminho, larg, lado=(0, 0, 1), alt=.003, borda=.0006, gordo=True, **kw):
    """Tira de pano deitada na superfície. caminho: pontos (x, y) vistos de frente/trás (lado = ±Z) ou (x, z) de cima (lado = +Y)."""
    d = np.array(lado, float)
    ex = np.array([1, 0, 0.]) if abs(d[0]) < .5 else np.array([0, 0, 1.])
    ey = np.array([0, 0, 1.]) if abs(d[1]) > .5 else np.array([0, 1, 0.])
    C = np.array(caminho, float)
    cols = (-.5, 0, .5) if gordo else (-.5, .5)
    L = []
    for i, c in enumerate(C):
        t = C[min(i + 1, len(C) - 1)] - C[max(i - 1, 0)]
        t /= np.linalg.norm(t)
        n2 = np.array([-t[1], t[0]])
        larga = larg if np.isscalar(larg) else larg[i]
        linha, ult = [], None
        for k in cols:
            a, b = c + n2 * larga * k
            p, n = m.toca(ex * a + ey * b + d * .6, -d)
            if p is None and ult:
                p, n = ult
            ult = (p, n) if p is not None else ult
            linha.append(None if p is None else p + n * (alt if k == 0 or not gordo else borda))
        L.append([next(q for q in linha if q is not None) if q is None else q for q in linha])
    nl = len(L[0])
    P = [p for l in L for p in l]
    F = [(i * nl + k, i * nl + k + 1, (i + 1) * nl + k + 1, (i + 1) * nl + k) for i in range(len(L) - 1) for k in range(nl - 1)]
    a, b, c = (np.array(P[F[0][k]]) for k in (0, 1, 2))
    if np.dot(np.cross(b - a, c - a), d) < 0:
        F = [f[::-1] for f in F]
    kw.setdefault("faz_sombra", False)  # pousado: não escurece o pano de baixo
    return m.malha(comp, P, F, lim=kw.pop("lim", 70), **kw)


def remendo(m, comp, pts, alt=.006, lado=(0, 0, 1), borda=.0008, **kw):
    """Bolso/etiqueta/escudo: contorno (x, y) que pousa na peça, com topo um pouco levantado."""
    d = np.array(lado, float)
    ex, ey = np.array([1, 0, 0.]), (np.array([0, 0, 1.]) if abs(d[1]) > .5 else np.array([0, 1, 0.]))
    C = np.array(pts, float)
    B, T = [], []
    for q, (a, b) in enumerate(C):
        p, n = m.toca(ex * a + ey * b + d * .6, -d)
        B.append(p + n * borda)
        a, b = C[q] + (C.mean(0) - C[q]) * min(alt * .8 / np.linalg.norm(C.mean(0) - C[q]), .4)
        p, n = m.toca(ex * a + ey * b + d * .6, -d)
        T.append(p + n * alt)
    n = len(C)
    F = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [tuple(range(n, 2 * n))]
    a, b, c = np.array(T[0]), np.array(T[1]), np.array(T[2])
    if np.dot(np.cross(b - a, c - a), d) < 0:
        F = [f[::-1] for f in F]
    kw.setdefault("faz_sombra", False)
    return m.malha(comp, B + T, F, lim=kw.pop("lim", 40), **kw)


def poli(n, r, x=0.0, y=0.0, gira=0.0, ry=None):
    t = np.arange(n) * 2 * np.pi / n + np.radians(gira)
    return [(x + r * np.cos(a), y + (ry or r) * np.sin(a)) for a in t]


# --- tronco: qualquer peça de cima ---------------------------------------------------------------
G = .054  # meia largura da gola: é também divisa de coluna (listras de 3,6 cm caem nela)
XS = (0, .018, .038, G, .09, .126, .17)


class Tronco:
    """Frente e costas em colunas de cima a baixo, com lateral, ombro, gola aberta e barra. larg(y)/fundo(y): meia largura
    e meia profundidade; gola_f/gola_t: altura do decote em função de |x|; barra(x): de onde a peça começa embaixo."""
    def __init__(self, larg, fundo, gola_f, gola_t, ys, xs=XS, incl=.40, p=2.7, lateral=.012, onda=.004, barra=None, pivo=-.18, g=G, ombro=.075, crista=.007, cava=None):
        self.larg, self.fundo, self.gola_f, self.gola_t, self.ys, self.incl, self.p = larg, fundo, gola_f, gola_t, list(ys), incl, p
        self.lateral, self.onda, self.barra, self.pivo, self.g, self.ombro, self.crista = lateral, onda, barra or (lambda x: ys[0]), pivo, g, ombro, crista
        self.xs = [-x for x in xs[:0:-1]] + list(xs)
        self.cava = cava  # altura da axila: acima dela a lateral é o avesso (regata)

    def costura(self, x):
        return -.004 - self.incl * max(abs(x) - self.g, 0)

    def ponto(self, x0, yref, s):
        """x0: coluna; yref: altura na coluna do ombro; s: +1 frente, -1 costas."""
        wm = self.xs[-1]
        # altura desta coluna: acima do pivô estica até o ombro/decote, abaixo estica até a barra
        x = x0
        for _ in range(4):
            topo = (self.gola_f if s > 0 else self.gola_t)(abs(x)) if abs(x0) < self.g - 1e-6 else self.costura(x)
            b = self.barra(x)
            y = self.pivo + (yref - self.pivo) * (topo - self.pivo) / -self.pivo if yref > self.pivo else self.pivo + (yref - self.pivo) * (b - self.pivo) / (self.ys[0] - self.pivo)
            w = self.larg(y)
            x = x0 if abs(x0) <= self.g else np.sign(x0) * (self.g + (abs(x0) - self.g) * (w - self.g) / (wm - self.g))
            if w < self.g:
                x = x0 * w / wm
        d = self.fundo(y, s)
        lat = self.lateral if np.isscalar(self.lateral) else self.lateral(y)
        z = lat + (d - lat) * max(1 - (abs(x) / w) ** self.p, 0) ** (1 / self.p)
        q = min((self.costura(x) - y) / self.ombro, 1)
        f = np.sqrt(max(1 - (1 - q) ** 2, 0)) if q > 0 else 0
        z = max(z * f, self.crista)
        k = np.clip((self.pivo - y) / .28, 0, 1.2) ** 1.6  # a barra ondula um pouco
        z += self.onda * k * np.cos(x * 58 + (.6 if s > 0 else 2.2)) * (1 - (abs(x) / w) ** 4)
        return np.array([x, y, s * z])

    def monta(self, pano, tag=PINT, lado=None, miolo=ESC, fundo_=ESC):
        """tag: etiqueta ou função(coluna i, linha j, frente) -> etiqueta. Devolve os índices do decote (volta completa)."""
        T = tag if callable(tag) else (lambda i, j, s: tag)
        nc, nl = len(self.xs), len(self.ys)
        V = {s: [pano.pts([self.ponto(x, y, s) for x in self.xs]) for y in self.ys] for s in (1, -1)}
        for s in (1, -1):
            for j in range(nl - 1):
                pano.tira(V[s][j], V[s][j + 1], [T(i, j, s) for i in range(nc - 1)], vira=s < 0)
        for i, vira in ((nc - 1, False), (0, True)):  # laterais
            for j in range(nl - 1):
                cava = self.cava is not None and self.ys[j] >= self.cava - 1e-6
                t = miolo if cava else (lado or T(min(i, nc - 2), j, 1))
                pano.tira([V[1][j][i], V[-1][j][i]], [V[1][j + 1][i], V[-1][j + 1][i]], t, vira=vira)
        ig = [i for i, x in enumerate(self.xs) if abs(x) < self.g + 1e-6]
        a, b = ig[0], ig[-1]
        F, B = V[1][-1], V[-1][-1]
        pano.tira(F[:a + 1], B[:a + 1], [T(i, nl - 2, 1) for i in range(a)])  # ombros
        pano.tira(F[b:], B[b:], [T(i, nl - 2, 1) for i in range(b, nc - 1)])
        P = pano.P  # buraco da gola: calha escura entre o decote da frente e o das costas
        meio = pano.pts([(P[F[i]][0] * .97, min(P[F[i]][1], P[B[i]][1]) - .030, (P[F[i]][2] + P[B[i]][2]) / 2) for i in ig])
        pano.tira(F[a:b + 1], meio, miolo); pano.tira(meio, B[a:b + 1], miolo)
        pano.face((F[a], B[a], meio[0]), miolo); pano.face((B[b], F[b], meio[-1]), miolo)
        F, B = V[1][0], V[-1][0]  # barra: fundo escuro recolhido
        meio = pano.pts([(P[F[i]][0] * .96, max(P[F[i]][1], P[B[i]][1]) + .022, (P[F[i]][2] + P[B[i]][2]) / 2) for i in range(nc)])
        pano.tira(F, meio, fundo_, vira=True); pano.tira(meio, B, fundo_, vira=True)
        pano.face((F[0], B[0], meio[0])[::-1], fundo_); pano.face((B[-1], F[-1], meio[-1])[::-1], fundo_)
        self.V, self.ig = V, ig
        volta = [V[1][-1][i] for i in ig] + [V[-1][-1][i] for i in ig[::-1]]
        return np.array([P[i] for i in volta]), len(ig)


def gola(m, volta, nf, larg=.016, comp="detalhe", alt=.006, sobe=0.0, **kw):
    """Ribana em volta do decote: aba pousada no pano, crista e viradinha pra dentro. sobe: gola em pé."""
    n = len(volta)
    ex = volta - volta.mean(0)
    L = [[], [], []] + ([[]] if sobe else [])
    for i in range(n):
        t = volta[(i + 1) % n] - volta[i - 1]
        t /= np.linalg.norm(t)
        canto = i in (0, nf - 1, nf, n - 1)
        nr = np.array([0, 1, 0.]) if canto else np.array([0, .35, 1. if i < nf else -1.])
        nr /= np.linalg.norm(nr)
        o = np.cross(t, nr) if not canto else np.array([np.sign(ex[i][0]), -.3, 0])
        o /= np.linalg.norm(o)
        if o @ ex[i] < 0 and not canto:
            o = -o
        p = volta[i]
        if sobe:
            dentro = np.array([-np.sign(ex[i][0]) * .3 if canto else 0, 0, 0 if canto else -np.sign(nr[2]) * .5])
            pts = [p + o * larg * .5 + nr * .002, p + nr * alt + [0, sobe * .25, 0], p + dentro * sobe * .35 + nr * alt * .8 + [0, sobe, 0], p + dentro * sobe * .55 - nr * .002 + [0, sobe * .5, 0]]
        else:
            olha = np.array([0, 1, 0.]) if canto else np.array([0, 0, np.sign(nr[2])])
            q, _ = m.toca(p + o * larg + olha * .2, -olha)  # a aba assenta no pano
            q = p + o * larg if q is None or np.linalg.norm(q - p) > larg * 2 else q
            pts = [q + nr * .0012, p + nr * alt - o * .001, p - o * .005 - nr * .010 - [0, .004, 0]]
        for l, q in zip(L, pts):
            l.append(q)
    P = [p for l in L for p in l]
    F = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(len(L) - 1) for i in range(n)]
    kw.setdefault("faz_sombra", False)
    return m.malha(comp, P, F, lim=kw.pop("lim", 75), **kw)


def mangas(pano, eixo, punho=PINT, tag=PINT, n=8, miolo=ESC, np_=1):
    """Duas mangas espelhadas. eixo: [(ponto, meia altura, meia profundidade)]; as np_ últimas faixas são o punho."""
    for s in (1, -1):
        C = [np.array(e[0], float) * [s, 1, 1] for e in eixo]
        S = []
        for i, (c, (_, a, b)) in enumerate(zip(C, eixo)):
            t = C[min(i + 1, len(C) - 1)] - C[max(i - 1, 0)]
            t[2] = 0
            t /= np.linalg.norm(t)
            nr = np.array([-t[1], t[0], 0]) * s
            S.append([c + nr * a * np.cos(k) + np.array([0, 0, 1]) * b * np.sin(k) for k in np.arange(n) * 2 * np.pi / n])
        fim = np.array(S[-1])
        c = fim.mean(0)
        S.append(c + (fim - c) * .80 - t * .012)
        nf = len(eixo) - 1
        pano.aneis(S, [tag if k < nf - np_ else punho for k in range(nf)] + [miolo], (None, miolo))


CURTA = [((.108, -.080, 0), .054, .054), ((.156, -.106, 0), .061, .058), ((.198, -.146, 0), .057, .054), ((.211, -.159, 0), .058, .055)]
LONGA = [((.108, -.080, 0), .054, .054), ((.158, -.112, 0), .059, .057), ((.195, -.205, .004), .050, .051), ((.208, -.355, .014), .042, .044), ((.209, -.395, .016), .034, .036)]


def reta(*v):
    """Interpola (y, valor), de baixo pra cima."""
    ys, vs = zip(*v)
    return lambda y, s=1: float(np.interp(y, ys, vs))


def v_gola(fundo, larg=G, pot=1.0, topo=-.004):
    return lambda x: topo - (fundo + topo) * (1 - (min(x / larg, 1)) ** pot)


LARG = reta((-.46, .183), (-.30, .169), (-.17, .170), (-.10, .163), (-.045, .140), (0, .138))
FUNDO = lambda y, s: float(np.interp(y, (-.46, -.36, -.30, -.14, 0), (.086, .078, .069, .069, .062) if s > 0 else (.084, .075, .063, .066, .060)))
YS = (-.46, -.32, -.18, -.105, -.045, 0)


def escudo(m, forma, x=.074, y=-.118):
    """Escudinho genérico em relevo: não é de nenhum clube."""
    c = {"hexagono": poli(6, .019, x, y, 30), "losango": poli(4, .021, x, y, 0, .025), "circulo": poli(9, .018, x, y)}[forma]
    remendo(m, "atlas", c, alt=.006, cor=CREME)


def camisa_time(id, forma, tag=PINT, xs=XS, ys=YS, cortes=(), pinta=None, decote=None, punho=DET, manga=MANGA, fecho=.016, pivo=-.18, yesc=-.118):
    m = Peca(id)
    p = Pano()
    t = Tronco(LARG, FUNDO, decote or v_gola(.052, pot=1.4), v_gola(.014, pot=2), ys, xs, pivo=pivo)
    volta, nf = t.monta(p, tag)
    mangas(p, CURTA, punho, manga)
    p.solta(m, cortes=cortes, pinta=pinta)
    gola(m, volta, nf, fecho)
    escudo(m, forma, y=yesc)
    m.exportar()


def camisa_time_lisa():
    camisa_time("camisa_time_lisa", "hexagono", decote=v_gola(.062, pot=1.0), fecho=.019)


def camisa_time_listras():
    xs = [-x for x in XS[:0:-1]] + list(XS)
    def cor(i, j, s):
        x = abs((xs[i] + xs[i + 1]) / 2)
        return DET if x < .018 or .054 < x < .09 or x > .126 else PINT
    camisa_time("camisa_time_listras", "circulo", cor)


def camisa_time_faixa():
    d = np.array([.62, .78, 0]) / np.hypot(.62, .78)  # normal da faixa: desce do ombro ao quadril
    c = np.array([0, -.235, 0])
    dentro = lambda q: abs((q - c) @ d) < .043
    camisa_time("camisa_time_faixa", "losango", cortes=[(c + d * k, d, None) for k in (-.043, .043)],
                pinta=lambda q, n, t: DET if t == PINT and dentro(q) else t)


def camisa_time_chevron():
    cort = []
    for s in (1, -1):
        d = np.array([-.62 * s, .78, 0])
        for y in (-.262, -.196):
            cort.append(((0, y, 0), d, lambda c, n, s=s: c[0] * s > 0 and c[2] > -.012 and -.33 < c[1]))
    def cor(q, n, t):
        k = q[1] - abs(q[0]) * .62 / .78
        return DET if t == PINT and q[2] > -.012 and -.262 < k < -.196 else t
    camisa_time("camisa_time_chevron", "hexagono", cortes=cort, pinta=cor)


def camisa_time_metades():
    def cor(q, n, t):
        troca = {PINT: DET, MANGA: DET, DET: PINT, ESC: DESC}
        return troca.get(t, t) if q[0] < 0 else t
    camisa_time("camisa_time_metades", "losango", pinta=cor)


def camisa_time_aros():
    ys = (-.46, -.42, -.362, -.304, -.246, -.188, -.13, -.055, 0)
    camisa_time("camisa_time_aros", "circulo", lambda i, j, s: DET if j in (1, 3, 5) else PINT, (0, .026, G, .110, .148, .17), ys, pivo=-.13, yesc=-.096)


# --- outras de cima -------------------------------------------------------------------------------
def vies(m, t, larg=.014, comp="detalhe", alt=.005):
    """Debrum da cava (regata, maiô): acompanha a borda da frente, passa no ombro e desce atrás."""
    j0 = next(j for j, y in enumerate(t.ys) if y >= t.cava - 1e-6)
    for k, sx in ((-1, 1), (0, -1)):
        pts = [(t.pontos[t.V[1][j][k]], 1) for j in range(j0, len(t.ys))] + [(t.pontos[t.V[-1][j][k]], -1) for j in range(len(t.ys) - 1, j0 - 1, -1)]
        L = [[], [], []]
        for i, (p, s) in enumerate(pts):
            p = np.array(p)
            topo = len(t.ys) - 1 - j0 in (i, len(pts) - 1 - i)
            nr = np.array([.25 * sx, 1, .3 * s]) if topo else np.array([.35 * sx, 0, s])
            nr = nr / np.linalg.norm(nr)
            o = np.array([-sx, 0, 0])
            q, n = m.toca(p + o * larg + [0, 0, s * .3], (0, 0, -s)) if not topo else (p + o * larg, nr)
            L[0].append((p + o * larg if q is None else q) + nr * .0012); L[1].append(p + nr * alt); L[2].append(p + [sx * .002, 0, -s * .010 if not topo else 0] - np.array([0, .006 if topo else 0, 0]))
        n = len(pts)
        F = [(a * n + i, a * n + i + 1, (a + 1) * n + i + 1, (a + 1) * n + i) for a in range(2) for i in range(n - 1)]
        m.malha(comp, [q for l in L for q in l], [f[::-1] for f in F] if sx < 0 else F, lim=75, faz_sombra=False)


def monta(t, m, tag=PINT, extra=None, **kw):
    """Atalho: tronco (e mangas, em extra) numa malha só. Devolve o decote pra gola."""
    p = Pano()
    volta, nf = t.monta(p, tag, miolo=kw.pop("miolo", ESC))
    t.pontos = p.P
    if extra:
        extra(p)
    p.solta(m, **kw)
    return volta, nf


def camiseta_treino():
    """Manga raglã na segunda cor: a divisa corre da gola à axila."""
    m = Peca("camiseta_treino")
    def cor(q, n, t):
        return DET if t == PINT and (raglan(q) > 0) else t
    raglan = lambda q: abs(q[0]) - (.060 + (-q[1]) * .62) if q[1] > -.19 else -1
    cort = [((s * .060, 0, 0), (s, .62, 0), lambda c, n, s=s: c[0] * s > .03 and c[1] > -.2 and abs(c[0]) < .171) for s in (1, -1)]
    t = Tronco(LARG, FUNDO, v_gola(.046, pot=2.4), v_gola(.014, pot=2), YS)
    volta, nf = monta(t, m, extra=lambda p: mangas(p, CURTA, DET, DET), cortes=cort, pinta=cor)
    gola(m, volta, nf, .014, "pintura")
    m.exportar()


REGATA_YS = (-.46, -.33, -.205, -.165, -.115, -.05, 0)


def regata_basquete():
    m = Peca("regata_basquete")
    g = .062
    larg = reta((-.46, .186), (-.30, .175), (-.205, .172), (-.165, .143), (-.115, .122), (-.05, .116), (0, .112))
    xs = (0, .022, .042, .055, g, .100, .146, .18)
    t = Tronco(larg, FUNDO, v_gola(.112, g, 2.6), v_gola(.062, g, 2.6), REGATA_YS, xs, p=3.6, lateral=.030, pivo=-.205, g=g, cava=-.205, onda=.005)
    nc = 2 * (len(xs) - 1)
    volta, nf = monta(t, m, lambda i, j, s: DET if i in (0, nc - 1) and j < 2 else PINT)
    gola(m, volta, nf, .015)
    vies(m, t)
    # faixa do peito, dos dois lados do pano
    for s in (1, -1):
        fita(m, "detalhe", [(x, -.262) for x in (-.13, -.075, 0, .075, .13)], .030, (0, 0, s), gordo=False, alt=.0025, borda=.0025)
    m.exportar()


def regata_corrida():
    """Mais justa e cavada que a de basquete; barra em diagonal na segunda cor."""
    m = Peca("regata_corrida")
    g = .056
    larg = reta((-.44, .182), (-.30, .164), (-.215, .160), (-.165, .118), (-.115, .096), (-.05, .092), (0, .090))
    xs = (0, .022, .042, g, .088, .128, .182)
    t = Tronco(larg, FUNDO, v_gola(.092, g, 2.2), v_gola(.040, g, 2.2), (-.44, -.215, -.165, -.115, -.05, 0), xs, p=3.4, lateral=.028, pivo=-.215, g=g, cava=-.215)
    d = np.array([-.42, .91, 0])
    c = [np.array([0, y, 0]) for y in (-.340, -.300, -.276)]
    def cor(q, n, tag):
        k = [(q - a) @ d > 0 for a in c]
        return DET if tag == PINT and (not k[0] or (k[1] and not k[2])) else tag
    volta, nf = monta(t, m, cortes=[(a, d, lambda f, n: f[1] < -.2) for a in c], pinta=cor)
    gola(m, volta, nf, .010)
    vies(m, t, .010)
    m.exportar()


def top_fitness():
    """Top de treino: decote redondo, alça fina que abre pras costas, recortes na segunda cor e elástico largo."""
    m = Peca("top_fitness")
    g = .050
    larg = reta((-.262, .146), (-.232, .143), (-.200, .150), (-.168, .152), (-.145, .128), (-.118, .100), (-.088, .083), (-.050, .076), (0, .074))
    fundo = lambda y, s: float(np.interp(y, (-.262, -.232, -.200, -.165, -.130, -.090, 0), (.060, .060, .073, .084, .078, .060, .050) if s > 0 else (.058, .057, .060, .062, .060, .056, .050)))
    t = Tronco(larg, fundo, v_gola(.128, g, 2.0), v_gola(.088, g, 2.2), (-.262, -.232, -.200, -.168, -.138, -.095, 0),
               (0, .018, .036, g, .088, .124, .152), p=2.6, lateral=.028, pivo=-.168, g=g, cava=-.168, onda=0, ombro=.045)
    d = [np.array([s * .82, -.57, 0]) for s in (1, -1)]  # recorte lateral, do elástico até a cava
    a0 = [np.array([s * .096, -.205, 0]) for s in (1, -1)]
    cort = [(a0[k], d[k], lambda c, n, s=s: c[0] * s > .02 and -.231 < c[1] < -.138) for k, s in enumerate((1, -1))]
    def cor(q, n, tag):
        fora = any((q - a0[k]) @ d[k] > 0 and q[0] * s > .02 for k, s in enumerate((1, -1)))
        return DET if tag == PINT and fora and -.232 < q[1] < -.138 else tag
    volta, nf = monta(t, m, lambda i, j, s: DET if j == 0 else PINT, cortes=cort, pinta=cor)
    gola(m, volta, nf, .009, alt=.004)
    vies(m, t, .009, alt=.004)
    fita(m, "atlas", [(x, -.247) for x in (-.034, -.012, .012, .034)], .010, cor=CREME, gordo=False, alt=.002, borda=.001)  # etiqueta do elástico
    m.exportar()


def ziper(m, y0, y1, puxador=True, larg=.010):
    fita(m, "atlas", [(0, y) for y in np.linspace(y0, y1, 5)], larg, cor=ACO, alt=.004)
    if puxador:
        p, n = m.toca((0, y0 - .012, .5), (0, 0, -1))
        m.caixa("atlas", (.010, .020, .005), p + n * .005, ch=0, cor=ESCURO, faz_sombra=False)


def camisa_ciclismo():
    m = Peca("camisa_ciclismo")
    larg = reta((-.44, .180), (-.32, .162), (-.17, .162), (-.10, .156), (-.045, .138), (0, .136))
    t = Tronco(larg, FUNDO, v_gola(.030, pot=2), v_gola(.012, pot=2), (-.44, -.415, -.31, -.18, -.105, -.045, 0), (0, .038, G, .105, .16), onda=.002)
    justa = [(p, a * .90, b * .90) for p, a, b in CURTA[:-1]] + [((.219, -.172, 0), .046, .044)]
    d = [np.array([s * .45, .89, 0]) for s in (1, -1)]
    cort = [((0, -.150, 0), d[k], lambda c, n, s=s: c[0] * s > 0 and abs(c[0]) < .161 and -.32 < c[1]) for k, s in enumerate((1, -1))]
    cor = lambda q, n, tag: DET if tag == PINT and abs(q[0]) < .161 and q[1] + .150 + abs(q[0]) * .45 / .89 > 0 else tag
    volta, nf = monta(t, m, lambda i, j, s: DET if j == 0 else PINT, extra=lambda p: mangas(p, justa, DET), cortes=cort, pinta=cor)
    gola(m, volta, nf, .014, "pintura", sobe=.024)
    ziper(m, -.034, -.43)
    # três bolsos nas costas, com a boca elástica
    for x in (-.072, 0, .072):
        remendo(m, "pintura", [(x - .034, -.405), (x + .034, -.405), (x + .034, -.300), (x - .034, -.300)], alt=.010, lado=(0, 0, -1))
        remendo(m, "detalhe", [(x - .035, -.309), (x + .035, -.309), (x + .035, -.295), (x - .035, -.295)], alt=.013, lado=(0, 0, -1))
    m.desce = .022
    m.exportar()


def capuz(m, r=1.0, comp="pintura", tom=.94):
    """Capuz caído: rolo gordo atrás do pescoço que afina até a frente, com a boca escura."""
    meia = [(.030, -.052, .066, .011), (.062, -.030, .050, .016), (.082, -.014, .008, .022), (.066, -.016, -.046, .030), (.034, -.026, -.070, .037)]
    pts = meia + [(0, -.032, -.078, .040)] + [(-x, y, z, a) for x, y, z, a in meia[::-1]]
    m.tubo(comp, [p[:3] for p in pts], [p[3] * r for p in pts], lados=6, tom=tom, lim=80)


def jaqueta_corta_vento():
    m = Peca("jaqueta_corta_vento")
    larg = reta((-.46, .181), (-.43, .184), (-.30, .178), (-.17, .176), (-.10, .166), (-.045, .142), (0, .140))
    fundo = lambda y, s: FUNDO(y, s) + .006
    t = Tronco(larg, fundo, v_gola(.030, pot=2), v_gola(.012, pot=2), (-.46, -.43, -.18, -.105, -.045, 0), (0, .038, G, .115, .176), onda=.002)
    corte = [((0, y, 0), (0, 1, 0), lambda c, n: c[1] > -.32) for y in (-.215, -.232)]
    def cor(q, n, tag):  # pala de cima na segunda cor, cruzando também as mangas
        return DET if tag == PINT and q[1] > -.215 else tag
    volta, nf = monta(t, m, extra=lambda p: mangas(p, LONGA, PINT, n=7), cortes=corte[:1], pinta=cor)
    capuz(m, .92, "detalhe")
    gola(m, volta, nf, .012, "pintura", sobe=.030, alt=.008)
    ziper(m, -.036, -.452)
    for s in (-1, 1):
        fita(m, "atlas", [(s * .090, -.285), (s * .116, -.360)], .009, cor=ESCURO, gordo=False, alt=.002, borda=.002)
    m.desce = .032
    m.exportar()


def agasalho():
    m = Peca("agasalho")
    larg = reta((-.46, .180), (-.425, .182), (-.40, .189), (-.30, .184), (-.17, .180), (-.10, .168), (-.045, .142), (0, .140))
    fundo = lambda y, s: FUNDO(y, s) + (.008 if y > -.42 else 0)
    t = Tronco(larg, fundo, v_gola(.040, pot=1.6), v_gola(.012, pot=2), (-.46, -.422, -.395, -.18, -.105, -.045, 0), (0, .038, G, .115, .182), onda=0)
    gorda = [(p, a * 1.06, b * 1.06) for p, a, b in LONGA[:3]] + [((.208, -.352, .014), .047, .049), ((.210, -.398, .016), .035, .037)]
    volta, nf = monta(t, m, lambda i, j, s: DET if j == 0 else PINT, extra=lambda p: mangas(p, gorda, DET, n=7))
    capuz(m, 1.12)
    gola(m, volta, nf, .012, "detalhe", alt=.007)
    remendo(m, "pintura", [(-.112, -.402), (.112, -.402), (.112, -.360), (.072, -.275), (-.072, -.275), (-.112, -.360)], alt=.013, tom=.95)
    for s in (-1, 1):  # boca do bolso e cordão
        fita(m, "detalhe", [(s * .118, -.352), (s * .078, -.268)], .011, alt=.015, borda=.008)
        p, n = m.toca((s * .026, -.10, .5), (0, 0, -1))
        m.tubo("atlas", [(s * .032, -.058, p[2] + .008), (s * .030, -.10, p[2] + .007), (s * .027, -.165, p[2] + .006)], .0042, lados=5, cor=CREME, faz_sombra=False)
    m.desce = .016
    m.exportar()


def kimono():
    m = Peca("kimono")
    larg = reta((-.60, .196), (-.42, .180), (-.325, .166), (-.17, .176), (-.10, .166), (-.045, .142), (0, .140))
    fundo = lambda y, s: float(np.interp(y, (-.60, -.42, -.325, -.15, 0), (.074, .068, .056, .068, .060) if s > 0 else (.070, .064, .054, .064, .058)))
    t = Tronco(larg, fundo, v_gola(.125, pot=1), v_gola(.010, pot=2), (-.60, -.44, -.325, -.20, -.11, -.045, 0), (0, .024, G, .115, .196), onda=.006, pivo=-.20)
    larga = [((.105, -.092, 0), .066, .056), ((.160, -.120, 0), .076, .064), ((.212, -.178, 0), .080, .066), ((.226, -.196, 0), .081, .067)]
    volta, nf = monta(t, m, extra=lambda p: mangas(p, larga, ("pintura", None, .93)))
    # gola cruzada: a de baixo primeiro, a de cima passa por cima e vai até a faixa
    kw = dict(alt=.010, borda=.0015, tom=.78)
    fita(m, "pintura", [(-.064, -.014), (-.041, -.060), (-.004, -.138)], .028, **kw)
    kw = dict(alt=.014, borda=.0045, tom=.78)
    fita(m, "pintura", [(.064, -.014), (.041, -.060), (.003, -.138), (-.036, -.215), (-.080, -.305)], .028, **kw)
    tr = [(-.064, -.014), (-.036, -.018), (0, -.022), (.036, -.018), (.064, -.014)]
    fita(m, "pintura", tr, .024, (0, 0, -1), alt=.008, tom=.78)
    fita(m, "pintura", [(-.040, -.350), (-.046, -.46), (-.050, -.592)], .020, alt=.006, tom=.78)
    # faixa: volta inteira, nó e duas pontas
    vz = lambda a, e: (( .168 + e) * np.sign(np.sin(a)) * abs(np.sin(a)) ** .74, (.060 + e) * np.sign(np.cos(a)) * abs(np.cos(a)) ** .74)
    an = np.arange(16) * 2 * np.pi / 16
    m.loft("detalhe", [[(vz(a, e)[0], y, vz(a, e)[1]) for a in an] for y, e in ((-.350, .001), (-.345, .009), (-.306, .009), (-.301, .001))], tampas=(False, False), lim=60)
    z = .068
    for s, x, y in ((1, .062, -.475), (-1, -.050, -.455)):
        m.grade("detalhe", lambda u, v, s=s, x=x, y=y: (s * .004 + (x - s * .004) * v + (u - .5) * .030, -.325 + (y + .325) * v, z + .012 + .010 * np.sin(v * 3)), 1, 3, esp=.008, lim=60)
    m.caixa("detalhe", (.044, .040, .026), (0, -.325, z + .012), ch=.010, seg=1, rot=(0, 0, 12))
    m.desce = -.004
    m.exportar()


# --- peças de baixo -------------------------------------------------------------------------------
ANG = (0, 22, 44, 64, 80, 100, 116, 136, 158, 180)  # colunas de fora, do meio da frente ao meio das costas


def pernas(m, quadril, coxas, tag=PINT, sobe=None, forro=None, p=2.5, pinta=None, cortes=(), ondas=.0):
    """Peça com duas pernas, uma malha só. quadril: [(y, meia largura, frente, costas)] do cós ao gancho;
    coxas: [(y, centro x, meia largura, meia profundidade)] até a barra. tag: função(faixa, coluna, lado); sobe(coluna 0 a 1) encolhe a altura (fenda, cava)."""
    pano = Pano()
    T = tag if callable(tag) else (lambda k, i, s: tag)
    e = 2 / p
    pw = lambda v: np.sign(v) * abs(v) ** e
    no, ni = len(ANG), 3
    for s in (1, -1):
        linhas = []
        for y, W, F, B in quadril:
            if y > -.118:  # aqui ainda pega a barra da camisa: não pode ser mais largo que ela
                W, F, B = min(W, .168), min(F, .073), min(B, .072)
            l = [(W * pw(np.sin(a)), y, (F if a <= np.pi / 2 else B) * pw(np.cos(a))) for a in np.radians(ANG)]
            linhas.append(l + [(0, y, -B + (F + B) * k / (ni + 1)) for k in range(1, ni + 1)])
        for y, cx, a_, b_ in coxas:
            g = [-48 + (228 + 48) * a / 180 for a in ANG] + [228 + 84 * k / (ni + 1) for k in range(1, ni + 1)]
            o = ondas if y == coxas[-1][0] else 0
            linhas.append([(cx + (a_ + o * np.cos(4 * a)) * np.sin(a), y, (b_ + o * np.cos(4 * a + 1)) * np.cos(a)) for a in np.radians(g)])
        if sobe:
            for l in linhas:
                for i in range(no):
                    l[i] = (l[i][0], l[i][1] * sobe(ANG[i] / 180), l[i][2])
        I = [pano.pts([(x * s, y, z) for x, y, z in l]) for l in linhas]
        for k, (A, B) in enumerate(zip(I[1:], I)):
            n = no + ni
            for i in range(n):
                if k < len(quadril) - 1 and i >= no - 1:
                    continue  # meio do quadril: as duas metades se encontram
                j = (i + 1) % n
                f = (A[i], A[j], B[j], B[i])
                pano.face(f[::-1] if s < 0 else f, T(k, i, s))
        cos = I[0][:no]  # cós: beirada e fundo escuro
        W = quadril[0][1]
        d = pano.pts([(pano.P[i][0] * .93, pano.P[i][1] - .022, pano.P[i][2] * .88) for i in cos])
        pano.tira(cos, d, ESC, vira=s < 0)
        pano.face(d if s > 0 else d[::-1], ESC)
        bar, cx = I[-1], coxas[-1][1] * s
        fd = forro or ESC
        d = pano.pts([(cx + (pano.P[i][0] - cx) * .88, pano.P[i][1] + .014, pano.P[i][2] * .88) for i in bar])
        pano.tira(bar, d, fd, fecha=True, vira=s > 0)
        pano.face(d[::-1] if s > 0 else d, fd)
    pano.solta(m, pinta=pinta, cortes=cortes)


def cordao(m, y, cor=CREME, comp="atlas", comp_=.060):
    p, _ = m.toca((.004, y, .5), (0, 0, -1))
    for s in (-1, 1):
        q, _ = m.toca((s * .02, y - comp_, .5), (0, 0, -1))
        m.tubo(comp, [p + [s * .003, 0, .002], p + [s * .014, -.010, .008], [s * .020, y - comp_, q[2] + .006]], .0036, lados=4, cor=cor, faz_sombra=False)


COS = [(0, .150, .064, .062), (-.034, .152, .066, .064)]  # cós de elástico
LADO = 4  # coluna da lateral (entre 80 e 100 graus)


def calcao():
    m = Peca("calcao")
    pernas(m, COS + [(-.046, .163, .073, .072), (-.10, .171, .078, .080), (-.150, .175, .080, .083)],
           [(-.185, .092, .087, .079), (-.268, .094, .087, .081), (-.30, .095, .087, .082)],
           lambda k, i, s: DET if k == 0 or i == LADO or k == 6 else PINT, ondas=.003, sobe=lambda u: 1)
    cordao(m, -.018)
    m.exportar()


def short_corrida():
    m = Peca("short_corrida")
    pernas(m, COS + [(-.046, .162, .074, .073), (-.095, .168, .078, .080), (-.140, .173, .080, .082)],
           [(-.182, .091, .087, .078), (-.236, .095, .089, .081)],
           lambda k, i, s: DET if i in (LADO - 1, LADO, LADO + 1) and k > 1 else PINT, ondas=.004,
           sobe=lambda u: 1 - .24 * np.exp(-((u - .5) / .16) ** 2), forro=DESC)
    cordao(m, -.018, comp_=.05)
    m.exportar()


def bermuda_basquete():
    m = Peca("bermuda_basquete")
    pernas(m, COS + [(-.048, .168, .078, .078), (-.12, .180, .084, .087), (-.185, .186, .086, .090)],
           [(-.23, .098, .093, .086), (-.36, .102, .095, .090), (-.385, .103, .095, .090), (-.42, .104, .095, .091)],
           lambda k, i, s: DET if k == 6 or (i in (LADO - 1, LADO, LADO + 1) and k > 1) else PINT, ondas=.004)
    cordao(m, -.018, comp_=.075)
    m.exportar()


def calca_treino():
    m = Peca("calca_treino")
    pernas(m, COS + [(-.046, .160, .072, .072), (-.11, .168, .077, .080), (-.175, .170, .078, .082)],
           [(-.215, .087, .080, .075), (-.36, .086, .068, .067), (-.50, .084, .055, .057), (-.585, .083, .051, .053), (-.62, .083, .040, .042)],
           lambda k, i, s: DET if k == 8 or (i in (LADO - 1, LADO, LADO + 1) and k in (5, 6)) else PINT, ondas=.0)
    for s in (-1, 1):  # bolso
        fita(m, "atlas", [(s * .118, -.075), (s * .143, -.150)], .008, cor=ESCURO, gordo=False, alt=.002, borda=.002)
    cordao(m, -.018, comp_=.065)
    m.exportar()


def legging():
    m = Peca("legging")
    alto = [(0, .148, .060, .059), (-.062, .150, .062, .062), (-.115, .158, .067, .077), (-.175, .160, .068, .080)]
    c = [((s * .080, -.335 + k, 0), (s * .55, .84, 0), lambda q, n, s=s: q[0] * s > 0 and q[1] < -.22) for s in (1, -1) for k in (0, -.13)]
    def cor(q, n, t):
        k = (abs(q[0]) - .080) * .55 + (q[1] + .335) * .84
        return DET if t == PINT and q[1] < -.22 and -.13 * .84 < k < 0 else t
    pernas(m, alto, [(-.205, .080, .073, .069), (-.33, .080, .057, .058), (-.40, .078, .046, .050), (-.49, .078, .046, .050), (-.60, .076, .031, .033)],
           lambda k, i, s: DET if k == 0 else PINT, cortes=c, pinta=cor)
    m.exportar()


def bermuda_ciclismo():
    m = Peca("bermuda_ciclismo")
    pernas(m, [(0, .148, .060, .059), (-.040, .150, .062, .062), (-.095, .158, .067, .078), (-.160, .160, .068, .083)],
           [(-.195, .081, .074, .071), (-.29, .082, .064, .063), (-.345, .082, .058, .058), (-.385, .082, .059, .059)],
           lambda k, i, s: DET if k == 6 or (i in (LADO - 1, LADO, LADO + 1) and k > 0) else PINT, forro=atlas(ESCURO, .5))
    # forro: almofada do assento, e o avesso escuro aparece na barra e no cós
    remendo(m, "pintura", [(-.054, -.066), (.054, -.066), (.062, -.095), (.046, -.130), (.020, -.156), (-.020, -.156), (-.046, -.130), (-.062, -.095)], alt=.008, lado=(0, 0, -1), tom=.72)
    m.exportar()


def sunga():
    m = Peca("sunga")
    pernas(m, [(0, .146, .060, .058), (-.030, .150, .063, .062), (-.080, .154, .066, .072), (-.125, .154, .060, .068), (-.155, .153, .048, .054)],
           [(-.180, .085, .068, .045)],
           lambda k, i, s: DET if k == 0 or i == LADO else PINT, sobe=lambda u: 1 - .42 * np.sin(np.pi * u) ** 1.6)
    cordao(m, -.016, comp_=.045)
    m.exportar()


def maio():
    m = Peca("maio")
    g = .056
    larg = reta((-.52, .160), (-.38, .160), (-.27, .143), (-.17, .157), (-.125, .110), (-.08, .092), (-.04, .086), (0, .084))
    fundo = lambda y, s: float(np.interp(y, (-.52, -.46, -.36, -.27, -.16, -.08, 0), (.020, .046, .062, .054, .072, .062, .050) if s > 0 else (.020, .054, .072, .054, .056, .054, .048)))
    barra = lambda x: -.52 + .150 * np.clip((abs(x) - .034) / .116, 0, 1) ** .62
    t = Tronco(larg, fundo, v_gola(.112, g, 2.2), v_gola(.165, g, 2.4), (-.52, -.44, -.36, -.27, -.17, -.125, -.08, -.04, 0), (0, .022, .042, g, .088, .160),
               p=2.8, lateral=.020, pivo=-.17, g=g, cava=-.17, onda=0, barra=barra, ombro=.05)
    d = np.array([.50, .866, 0])
    c = [(np.array([0, y, 0]), d, lambda q, n: q[1] < -.15) for y in (-.325, -.250)]
    cor = lambda q, n, tag: DET if tag == PINT and 0 < (q - c[0][0]) @ d < .065 else tag
    volta, nf = monta(t, m, cortes=c, pinta=cor)
    gola(m, volta, nf, .011)
    vies(m, t, .010)
    m.exportar()


# --- mesa, gancho e cabide ------------------------------------------------------------------------
def dobrada():
    m = Peca("dobrada", chao=True)
    p = Pano()
    w, d = .26, .22
    def anel(e, y, dz=0):
        return [(x, y + .0025 * np.sin(x * 40 + z * 25) * (y > .01), z + dz) for x, z in contorno(w - 2 * e, d - 2 * e, max(.026 - e, .008), 2)]
    niv = [(.010, 0), (.001, .007), (.0, .019), (.009, .0255), (.0015, .031), (.0, .043), (.007, .051), (.030, .054)]
    p.aneis([anel(*n) for n in niv], [PINT, PINT, ("pintura", None, .75), PINT, PINT, PINT, PINT], (PINT, PINT))
    p.solta(m, lim=62)
    cima = (0, 1, 0)
    # decote perto do fundo: boca escura, etiqueta e ribana em volta
    n = 14
    an = np.arange(n) * 2 * np.pi / n
    boca = lambda a, r, k=1.0: (r * np.cos(a), -.062 + r * (.62 if np.sin(a) < 0 else .80) * np.sin(a))
    remendo(m, "pintura", [boca(a, .046) for a in an], alt=.0018, lado=cima, tom=.30)
    remendo(m, "atlas", [(-.012, -.084), (.012, -.084), (.012, -.066), (-.012, -.066)], alt=.003, lado=cima, cor=CREME)
    C = np.array([boca(a, .050) for a in an])
    L = []
    for r, h in ((.044, .001), (.046, .006), (.055, .006), (.060, .0006)):
        for a in an:
            x, z = boca(a, r)
            q, _ = m.toca((x, .5, z), (0, -1, 0))
            L.append((x, q[1] + h, z))
    m.malha("detalhe", L, [(k * n + i, (k + 1) * n + i, (k + 1) * n + (i + 1) % n, k * n + (i + 1) % n)[::-1] for k in range(3) for i in range(n)], lim=70, faz_sombra=False)
    for s in (-1, 1):  # vinco da manga dobrada pra dentro
        fita(m, "pintura", [(s * .080, -.085), (s * .083, -.070), (s * .091, .070), (s * .092, .085)], (.003, .012, .012, .003), cima, alt=.0035, tom=.96)
    remendo(m, "detalhe", poli(6, .013, .045, .010, 30), alt=.004, lado=cima)
    m.exportar()


def meia(p, eixo, tag, n=8, dz=0.0, dx=0.0, dy=0.0):
    """Meia achatada. eixo: [(x, y, meia largura, meia espessura)] da boca à ponta; tag por faixa."""
    C = np.array([e[:2] for e in eixo], float)
    S = []
    for i, (x, y, a, b) in enumerate(eixo):
        t = C[min(i + 1, len(C) - 1)] - C[max(i - 1, 0)]
        t /= np.linalg.norm(t)
        S.append([(x + dx - t[1] * a * np.cos(k), y + dy + t[0] * a * np.cos(k), dz + b * np.sign(np.sin(k)) * abs(np.sin(k)) ** .7) for k in np.arange(n) * 2 * np.pi / n])
    p.aneis(S, tag, (tag[0], tag[-1]))


def cartela(m, w, y0, y1, e0=.004, e1=.040, faixa="detalhe"):
    """Cartela dobrada que abraça a meia: cunha fina em cima, furo do gancho e uma tarja."""
    m.loft("atlas", [[(x * w / 2, y, z * e / 2) for x, z in ((-1, 1), (1, 1), (1, -1), (-1, -1))] for y, e in ((y1, e1), (y0 - .030, e1 * .94), (y0 - .020, e1 * .55), (y0, e0))], cor=CARTAO, lim=30)
    zf = lambda y: float(np.interp(y, (y1, y0 - .030, y0 - .020, y0), (e1 / 2, e1 * .47, e1 * .275, e0 / 2)))
    m.malha("atlas", [(x, y0 - .012 + y, zf(y0 - .012 + y) + .0010) for x, y in poli(8, .005)], [tuple(range(8))], cor=ESCURO, faz_sombra=False)
    a, b = y1 + (y0 - .030 - y1) * .18, y1 + (y0 - .030 - y1) * .72
    m.malha(faixa, [(-w / 2 * .999, a, zf(a) + .0010), (w / 2 * .999, a, zf(a) + .0010), (w / 2 * .999, b, zf(b) + .0010), (-w / 2 * .999, b, zf(b) + .0010)], [(0, 1, 2, 3)], faz_sombra=False)


def meiao():
    m = Peca("meiao", alcance=.03)
    p = Pano()
    eixo = [(-.022, -.045, .030, .012), (-.022, -.086, .030, .012), (-.022, -.098, .030, .012), (-.022, -.110, .030, .012), (-.022, -.122, .0295, .012),
            (-.022, -.180, .026, .012), (-.018, -.214, .027, .013), (.004, -.236, .025, .012), (.034, -.239, .0205, .010), (.054, -.238, .012, .006)]
    cores = [PINT, DET, PINT, DET, PINT, PINT, PINT, PINT, DET]
    meia(p, eixo, cores, dz=.011)
    meia(p, eixo[:1] + eixo[4:], [PINT] * 5 + [DET], dz=-.0105, dx=.012, dy=.004, n=7)
    p.solta(m, lim=70)
    cartela(m, .082, 0, -.075, e1=.050)
    m.exportar()


def meias_kit():
    m = Peca("meias_kit", alcance=.03)
    # costas da cartela inteira, com cabeçote
    m.prisma("atlas", contorno(.125, .25, .010, 2), .003, (0, -.125, -.018), ch=0, eixo="z", cor=CARTAO)
    m.malha("atlas", [(x, -.012 + y, -.0142) for x, y in poli(8, .006)], [tuple(range(8))], cor=ESCURO, faz_sombra=False)
    m.malha("detalhe", [(-.0625, -.052, -.0145), (.0625, -.052, -.0145), (.0625, -.026, -.0145), (-.0625, -.026, -.0145)], [(0, 1, 2, 3)], faz_sombra=False)
    p = Pano()
    eixo = [(-.030, 0, .022, .013), (-.030, -.014, .022, .014), (-.029, -.030, .021, .015), (-.010, -.046, .020, .015), (.024, -.048, .018, .014), (.046, -.047, .010, .007)]
    creme = atlas(CREME)
    for k, (a, b) in enumerate(((PINT, DET), (DET, PINT), (creme, PINT))):
        meia(p, eixo, [b, a, a, a, b], dz=.0, dy=-.064 - .060 * k, n=8)
    p.solta(m, lim=70)
    m.exportar()


def cabide():
    m = Peca("cabide", alcance=.04)
    S = []
    for x in np.linspace(-.17, .17, 13):
        k = abs(x) / .17
        y = -.038 - .062 * k ** 1.15  # baixo o bastante pra sumir também na jaqueta de gola em pé
        a, b = .0125 - .002 * k, .0085 + .006 * k ** 2
        if k > .999:
            a, b = a * .6, b * .6
        S.append([(x, y + a * np.cos(t), b * np.sin(t)) for t in np.arange(8) * 2 * np.pi / 8])
    m.loft("madeira", S, veio="x", lim=60)
    m.tubo("madeira", [(-.146, -.082, 0), (-.142, -.118, 0), (-.124, -.130, 0), (.124, -.130, 0), (.142, -.118, 0), (.146, -.082, 0)], .0055, lados=6, veio="x")
    t = np.radians(np.linspace(-90, 160, 11))
    r = .027
    m.tubo("atlas", [(0, -.030, 0), (0, .036, 0)] + [(r * np.cos(a), .0905 + r * np.sin(a), 0) for a in t], .0034, lados=6, cor=ACO)
    m.cilindro("atlas", .0065, .008, (0, -.026, 0), lados=8, ch=0, cor=ACO)
    m.exportar()


TODOS = [camisa_time_lisa, camisa_time_listras, camisa_time_faixa, camisa_time_chevron, camisa_time_metades, camisa_time_aros,
         camiseta_treino, regata_basquete, regata_corrida, top_fitness, camisa_ciclismo, jaqueta_corta_vento, agasalho,
         calcao, short_corrida, bermuda_basquete, calca_treino, legging, bermuda_ciclismo, maio, sunga, kimono, dobrada, meiao, meias_kit, cabide]
if __name__ == "__main__":
    for f in TODOS:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
