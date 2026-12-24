"""Biblioteca de modelagem do estúdio: peças com chanfro e normal suave, UV em metros, sombra de contato
em cor de vértice e um material por componente (`<id>_<componente>`), direto pro .glb.

Eixos do Godot: Y pra cima, frente em +Z, origem no centro da base, tudo em metros. Ver DIRECAO_ARTE.md.
Roda com o Blender como módulo: /root/ferr/bl/bin/python fontes_blender/estudio/<arquivo>.py

    m = Modelo("mesa_oval", "assets/modelos/loja/lanchonete/mesa_oval.glb")
    m.caixa("tampo", (1.2, .04, .7), base=(0, .7, 0), ch=.008)
    m.exportar()
"""
import json, os, pathlib, struct
import numpy as np
import bpy  # noqa: F401  (tem que vir antes do bmesh)
import bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

RAIZ = pathlib.Path(__file__).resolve().parents[2]
TEXTURAS = RAIZ / "assets/texturas/materiais"

# acabamento de fábrica de cada componente: (cor, metálico, rugosidade, textura)
MADEIRA_MEL = ("#C98E5B", 0.0, .55, "madeira_media")
NOGUEIRA = ("#8A5836", 0.0, .5, "madeira_larga")
INOX = ("#C3CBD1", .5, .33, "metal_escovado")
CROMADO = ("#D6DCE0", .65, .16, None)
LATAO = ("#D9A845", .5, .3, None)
FERRO = ("#3A3D42", .3, .5, None)
PRETO_FOSCO = ("#2E2F33", .1, .7, None)
PADRAO = {
    "tampo": MADEIRA_MEL, "madeira": MADEIRA_MEL, "assento": MADEIRA_MEL, "encosto": MADEIRA_MEL,
    "estrutura": PRETO_FOSCO, "pes": PRETO_FOSCO, "metal": INOX, "puxador": LATAO,
    "pintura": ("#7FA287", 0.0, .5, None), "detalhe": ("#F3E2C7", 0.0, .5, None),
    "atlas": ("#FFFFFF", 0.0, .6, None),
}


def linear(cor):
    if isinstance(cor, str):
        cor = [int(cor[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    c = np.array(cor[:3], float)
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


def srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055)


def giro(rx=0, ry=0, rz=0):
    """Matriz de giro em graus (aplica X, depois Y, depois Z)."""
    a, b, c = np.radians([rx, ry, rz])
    X = np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    Y = np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]])
    Z = np.array([[np.cos(c), -np.sin(c), 0], [np.sin(c), np.cos(c), 0], [0, 0, 1]])
    return Z @ Y @ X


EIXO = {"y": np.eye(3), "x": giro(0, 0, -90), "z": giro(90, 0, 0)}


def contorno(w, d, r, seg=6):
    """Retângulo de cantos redondos no plano XZ. r: um raio ou quatro (frente-dir, trás-dir, trás-esq, frente-esq)."""
    r = [r] * 4 if np.isscalar(r) else r
    pts = []
    for k, (sx, sz, a0) in enumerate([(1, 1, 90), (1, -1, 0), (-1, -1, -90), (-1, 1, -180)]):
        rk = max(r[k], 1e-4)
        cx, cz = sx * (w / 2 - rk), sz * (d / 2 - rk)
        for a in ([a0 - 45] if r[k] <= 1e-4 else np.linspace(a0, a0 - 90, seg + 1)):
            t = np.radians(a)
            e = 1 if r[k] > 1e-4 else np.sqrt(2)
            pts.append((cx + rk * e * np.cos(t), cz + rk * e * np.sin(t)))
    return pts


def elipse(w, d, n=32, expo=2.0):
    """Elipse (expo 2) ou superelipse (expo > 2: oval mais quadradinha)."""
    t = np.linspace(0, 2 * np.pi, n, endpoint=False)
    c, s = np.cos(t), np.sin(t)
    return list(zip(w / 2 * np.sign(c) * np.abs(c) ** (2 / expo), d / 2 * np.sign(s) * np.abs(s) ** (2 / expo)))


def curva(pts, raio, passos=5):
    """Arredonda os cotovelos de um caminho (tubo dobrado)."""
    pts = [np.array(p, float) for p in pts]
    sai = [pts[0]]
    for a, b, c in zip(pts, pts[1:], pts[2:]):
        r = min(raio, np.linalg.norm(a - b) * .49, np.linalg.norm(c - b) * .49)
        p0, p1 = b + (a - b) / np.linalg.norm(a - b) * r, b + (c - b) / np.linalg.norm(c - b) * r
        for t in np.linspace(0, 1, passos + 1):
            sai.append((1 - t) ** 2 * p0 + 2 * t * (1 - t) * b + t * t * p1)
    return sai + [pts[-1]]


class Modelo:
    def __init__(self, id, caminho, acabamentos=None, sombra=.52, alcance=.28, chao=True, estica_y=1.0):
        """acabamentos: {componente: (cor, metálico, rugosidade, textura)} por cima do PADRAO.
        sombra: força da sombra de contato; alcance: até onde ela procura vizinho (m)."""
        self.id, self.caminho = id, RAIZ / caminho
        self.acab = {**PADRAO, **(acabamentos or {})}
        self.sombra, self.alcance, self.chao = sombra, alcance, chao
        self.pecas, self.pivos, self.vazios, self.alfa = [], {}, [], {}
        self.estica_y = estica_y  # o catálogo achata este modelo ("escala"): sai esticado pra voltar na medida certa
        self._sem = 0

    # --- registro ---------------------------------------------------------------------
    def _bm(self, comp, bm, pos=(0, 0, 0), rot=None, no=None, cor=None, tom=1.0, veio=None, uv="caixa", lim=42,
            malha=None, fora=(), vira=False, faz_sombra=True):
        """Fecha a peça: tira faces escondidas (`fora`), corta faces grandes (`malha`, pra sombra de vértice
        ter onde pousar), gira, põe no lugar e guarda. fora/malha valem nos eixos da peça antes de girar."""
        bm.normal_update()
        if fora:
            dirs = {"x+": (1, 0, 0), "x-": (-1, 0, 0), "y+": (0, 1, 0), "y-": (0, -1, 0), "z+": (0, 0, 1), "z-": (0, 0, -1)}
            fs = [f for f in bm.faces if any(f.normal.dot(Vector(dirs[d])) > .985 for d in fora)]
            bmesh.ops.delete(bm, geom=fs, context="FACES")
        if malha:
            co = np.array([v.co for v in bm.verts])
            for e in range(3):
                a, b = co[:, e].min(), co[:, e].max()
                n = int((b - a) / malha)
                for k in range(1, n + 1):
                    pl = [0, 0, 0]; pl[e] = a + (b - a) * k / (n + 1)
                    nr = [0, 0, 0]; nr[e] = 1
                    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=pl, plane_no=nr, dist=1e-6)
        if vira:
            bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
        bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method="BEAUTY", ngon_method="BEAUTY")
        bm.verts.index_update()
        P = np.array([v.co for v in bm.verts], float).reshape(-1, 3)
        F = np.array([[v.index for v in f.verts] for f in bm.faces if f.calc_area() > 1e-10], int)
        bm.free()
        local = P.copy()
        if rot is not None:
            P = P @ (giro(*rot) if not isinstance(rot, np.ndarray) else rot).T
        P = P + np.array(pos)
        self._sem += 1
        self.pecas.append(dict(comp=comp, P=P, L=local, F=F, no=no, cor=cor, tom=tom, veio=veio, uv=uv, lim=lim, sem=self._sem, faz=faz_sombra))
        return self.pecas[-1]

    @staticmethod
    def _chanfra(bm, ch, seg, ang=25, so=None):
        if ch <= 0:
            return
        bm.normal_update()
        es = [e for e in bm.edges if len(e.link_faces) == 2 and np.degrees(e.calc_face_angle(0)) > ang and (so is None or so(e))]
        bmesh.ops.bevel(bm, geom=es, offset=ch, segments=seg, profile=.5, affect="EDGES", clamp_overlap=True)

    # --- formas -----------------------------------------------------------------------
    def caixa(self, comp, t, pos=None, base=None, ch=.006, seg=2, topo=None, **kw):
        """Caixa chanfrada. `pos` é o centro; `base`, o centro da face de baixo. topo=(fx, fz) afina em cima."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            f = topo if topo and v.co.y > 0 else (1, 1)
            v.co = (v.co.x * t[0] * f[0], v.co.y * t[1], v.co.z * t[2] * f[1])
        self._chanfra(bm, min(ch, min(t) * .48), seg)
        p = np.array(pos if pos is not None else (0, 0, 0), float)
        if base is not None:
            p = np.array(base, float) + [0, t[1] / 2, 0]
        kw.setdefault("veio", "xyz"[int(np.argmax(t))])
        return self._bm(comp, bm, p, **kw)

    def prisma(self, comp, pts, h, base=(0, 0, 0), ch=.006, seg=2, eixo="y", ang=30, **kw):
        """Contorno 2D (x, z) com espessura h: tampo redondo, oval, losango, perfil dobrado."""
        bm = bmesh.new()
        lado = sum(pts[i - 1][0] * pts[i][1] - pts[i][0] * pts[i - 1][1] for i in range(len(pts)))
        if lado > 0:
            pts = pts[::-1]
        a = [bm.verts.new((x, 0, z)) for x, z in pts]
        b = [bm.verts.new((x, h, z)) for x, z in pts]
        bm.faces.new(a[::-1]); bm.faces.new(b)
        for i in range(len(pts)):
            bm.faces.new((a[i - 1], a[i], b[i], b[i - 1]))
        self._chanfra(bm, ch, seg, ang)
        rot = kw.pop("rot", None)
        R = EIXO[eixo] if rot is None else giro(*rot) @ EIXO[eixo]
        return self._bm(comp, bm, base, rot=R, **kw)

    def perfil(self, comp, pts, largura, x=0.0, ch=.005, seg=2, **kw):
        """Corte lateral (z, y) esticado na largura, com centro em x: painel inclinado, calha, encosto."""
        return self.prisma(comp, [(-y, z) for z, y in pts], largura, base=(x - largura / 2, 0, 0), ch=ch, seg=seg, eixo="x", veio=kw.pop("veio", "x"), **kw)

    def torno(self, comp, perfil, base=(0, 0, 0), lados=20, eixo="y", **kw):
        """Perfil (raio, altura) girado. Raio 0 na ponta fecha o bico."""
        bm = bmesh.new()
        aneis = []
        for r, y in perfil:
            if r <= 1e-6:
                aneis.append([bm.verts.new((0, y, 0))])
            else:
                aneis.append([bm.verts.new((r * np.cos(t), y, r * np.sin(t))) for t in np.arange(lados) * 2 * np.pi / lados])
        for A, B in zip(aneis, aneis[1:]):
            for i in range(lados):
                j = (i + 1) % lados
                q = [A[i % len(A)], B[i % len(B)], B[j % len(B)], A[j % len(A)]]
                q = [v for k, v in enumerate(q) if v not in q[:k]]
                if len(q) >= 3:
                    bm.faces.new(q)
        rot = kw.pop("rot", None)
        R = EIXO[eixo] if rot is None else giro(*rot) @ EIXO[eixo]
        kw.setdefault("uv", "cilindro")
        return self._bm(comp, bm, base, rot=R, **kw)

    def cilindro(self, comp, r, h, base=(0, 0, 0), eixo="y", lados=18, ch=.004, seg=2, r2=None, tampas=(True, True), **kw):
        r2 = r if r2 is None else r2
        ch = min(ch, r * .5, r2 * .5, h * .45)
        p = [(0, 0)] if tampas[0] else []
        arco = [(ch * (1 - np.sin(t)), ch * (1 - np.cos(t))) for t in np.linspace(0, np.pi / 2, seg + 1)] if ch > 0 else [(0, 0)]
        p += [(r - ch + ch * np.sin(t), ch * (1 - np.cos(t))) for t in np.linspace(0, np.pi / 2, seg + 1)] if ch > 0 else [(r, 0)]
        p += [(r2 - ch + ch * np.cos(t), h - ch + ch * np.sin(t)) for t in np.linspace(0, np.pi / 2, seg + 1)] if ch > 0 else [(r2, h)]
        if tampas[1]:
            p += [(0, h)]
        return self.torno(comp, p, base, lados, eixo, **kw)

    def tubo(self, comp, pts, r, lados=8, fechado=False, achata=1.0, **kw):
        """Tubo (ou arame) por um caminho de pontos. achata < 1: ferro chato."""
        P = [np.array(p, float) for p in pts]
        n = len(P)
        bm = bmesh.new()
        T = []
        for i in range(n):
            a = P[i - 1] if i or fechado else P[0]
            b = P[(i + 1) % n] if i < n - 1 or fechado else P[-1]
            T.append((b - a) / np.linalg.norm(b - a))
        up = np.array([0, 1, 0]) if abs(T[0][1]) < .9 else np.array([0, 0, 1.])
        N = np.cross(np.cross(T[0], up), T[0]); N /= np.linalg.norm(N)
        aneis = []
        rs = r if not np.isscalar(r) else [r] * n
        for i in range(n):
            if i:
                N = N - T[i] * N.dot(T[i]); N /= np.linalg.norm(N)
            B = np.cross(T[i], N)
            aneis.append([bm.verts.new(P[i] + rs[i] * (np.cos(t) * N * achata + np.sin(t) * B)) for t in np.arange(lados) * 2 * np.pi / lados])
        pares = list(zip(aneis, aneis[1:])) + ([(aneis[-1], aneis[0])] if fechado else [])
        for A, B_ in pares:
            for i in range(lados):
                j = (i + 1) % lados
                bm.faces.new((A[i], A[j], B_[j], B_[i]))
        if not fechado:
            bm.faces.new(aneis[0][::-1]); bm.faces.new(aneis[-1])
        kw.setdefault("lim", 62)
        return self._bm(comp, bm, uv=kw.pop("uv", "caixa"), **kw)

    def moldura(self, comp, fora_t, dentro_t, h, base=(0, 0, 0), ch=.005, seg=2, desloca=(0, 0), **kw):
        """Placa retangular com um furo retangular (boca de cuba, quadro de porta com eixo="z")."""
        bm = bmesh.new()
        W, D = fora_t[0] / 2, fora_t[1] / 2
        w, d = dentro_t[0] / 2, dentro_t[1] / 2
        dx, dz = desloca
        cant = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        v = {}
        for y in (0, h):
            for i, (sx, sz) in enumerate(cant):
                v["e", y, i] = bm.verts.new((sx * W, y, sz * D))
                v["i", y, i] = bm.verts.new((dx + sx * w, y, dz + sz * d))
        for i in range(4):
            j = (i + 1) % 4
            bm.faces.new((v["e", h, i], v["i", h, i], v["i", h, j], v["e", h, j]))
            bm.faces.new((v["e", 0, i], v["e", 0, j], v["i", 0, j], v["i", 0, i]))
            bm.faces.new((v["e", 0, i], v["e", h, i], v["e", h, j], v["e", 0, j]))
            bm.faces.new((v["i", 0, i], v["i", 0, j], v["i", h, j], v["i", h, i]))
        self._chanfra(bm, ch, seg)
        eixo = kw.pop("eixo", "y")
        rot = kw.pop("rot", None)
        R = EIXO[eixo] if rot is None else giro(*rot) @ EIXO[eixo]
        return self._bm(comp, bm, base, rot=R, **kw)

    def cuba(self, comp, t, base, ch=.012, seg=2, afina=1.0, **kw):
        """Interior de cuba/vão: caixa sem tampa vista por dentro. `base` é o centro do fundo."""
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            f = 1 if v.co.y > 0 else afina
            v.co = (v.co.x * t[0] * f, (v.co.y + .5) * t[1], v.co.z * t[2] * f)
        bm.normal_update()
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.y > .9], context="FACES")
        self._chanfra(bm, ch, seg)
        return self._bm(comp, bm, base, vira=True, **kw)

    def malha(self, comp, P, F, pos=(0, 0, 0), ch=0, seg=2, **kw):
        """Malha livre: pontos e faces (quads/tris) já no sentido certo (anti-horário visto de fora)."""
        bm = bmesh.new()
        vs = [bm.verts.new(p) for p in P]
        for f in F:
            bm.faces.new([vs[i] for i in f])
        self._chanfra(bm, ch, seg)
        return self._bm(comp, bm, pos, **kw)

    def grade(self, comp, fn, nu, nv, esp=0, tras=None, **kw):
        """Superfície curva: fn(u, v) -> ponto, u e v de 0 a 1. esp: espessura (fecha atrás e nas bordas);
        tras: fn das costas, quando elas não acompanham a frente (almofada de gomos com as costas lisas)."""
        P = np.array([[fn(i / nu, j / nv) for i in range(nu + 1)] for j in range(nv + 1)], float)
        idx = lambda i, j, k=0: k * (nu + 1) * (nv + 1) + j * (nu + 1) + i
        F = [(idx(i, j), idx(i + 1, j), idx(i + 1, j + 1), idx(i, j + 1)) for j in range(nv) for i in range(nu)]
        V = P.reshape(-1, 3)
        if tras:
            V = np.concatenate([V, np.array([tras(i / nu, j / nv) for j in range(nv + 1) for i in range(nu + 1)], float)])
        elif esp:
            gu, gv = np.gradient(P, axis=1), np.gradient(P, axis=0)
            n = np.cross(gu, gv); n /= np.linalg.norm(n, axis=2, keepdims=True) + 1e-12
            V = np.concatenate([V, (P - n * esp).reshape(-1, 3)])
        if esp or tras:
            F += [tuple(q + (nu + 1) * (nv + 1) for q in f[::-1]) for f in F]
            for i in range(nu):
                F += [(idx(i + 1, 0), idx(i, 0), idx(i, 0, 1), idx(i + 1, 0, 1)), (idx(i, nv), idx(i + 1, nv), idx(i + 1, nv, 1), idx(i, nv, 1))]
            for j in range(nv):
                F += [(idx(0, j), idx(0, j + 1), idx(0, j + 1, 1), idx(0, j, 1)), (idx(nu, j + 1), idx(nu, j), idx(nu, j, 1), idx(nu, j + 1, 1))]
        return self.malha(comp, V, F, **kw)

    def loft(self, comp, secoes, tampas=(True, True), **kw):
        """Casca por uma lista de contornos (todos com o mesmo número de pontos): perna torneada, almofada, concha."""
        bm = bmesh.new()
        aneis = [[bm.verts.new(p) for p in s] for s in secoes]
        n = len(aneis[0])
        for A, B in zip(aneis, aneis[1:]):
            for i in range(n):
                j = (i + 1) % n
                bm.faces.new((A[i], A[j], B[j], B[i]))
        if tampas[0]:
            bm.faces.new(aneis[0][::-1])
        if tampas[1]:
            bm.faces.new(aneis[-1])
        c = np.array(secoes[len(secoes) // 2], float).mean(0)
        f = bm.faces[:][(len(aneis) // 2 - (len(aneis) > 2)) * n]
        bm.normal_update()
        if f.normal.dot(f.calc_center_median() - Vector(c)) < 0:  # contorno no sentido contrário
            bmesh.ops.reverse_faces(bm, faces=bm.faces[:])
        kw.setdefault("lim", 50)
        return self._bm(comp, bm, uv=kw.pop("uv", "caixa"), **kw)

    def pivo(self, no, pos):
        """Nó próprio com o pivô no lugar (parte que o código mexe): as peças dele levam no=<nome>."""
        self.pivos[no] = np.array(pos, float)

    def vazio(self, nome, pos):
        self.vazios.append((nome, np.array(pos, float)))

    # --- contas finais ----------------------------------------------------------------
    @staticmethod
    def _normais(P, F, lim):
        """Normal por canto, pesada por área x ângulo e cortada em `lim` graus (face grande fica lisa, chanfro arredonda)."""
        a, b, c = P[F[:, 0]], P[F[:, 1]], P[F[:, 2]]
        n = np.cross(b - a, c - a)
        area = np.linalg.norm(n, axis=1, keepdims=True)
        n = n / np.maximum(area, 1e-15)
        viz = [[] for _ in P]
        ang = np.zeros((len(F), 3))
        for k in range(3):
            u, v = P[F[:, (k + 1) % 3]] - P[F[:, k]], P[F[:, (k + 2) % 3]] - P[F[:, k]]
            u /= np.linalg.norm(u, axis=1, keepdims=True) + 1e-15
            v /= np.linalg.norm(v, axis=1, keepdims=True) + 1e-15
            ang[:, k] = np.arccos(np.clip((u * v).sum(1), -1, 1))
        for f in range(len(F)):
            for k in range(3):
                viz[F[f, k]].append((f, ang[f, k]))
        cl = np.cos(np.radians(lim))
        N = np.zeros((len(F), 3, 3))
        for f in range(len(F)):
            for k in range(3):
                s = np.zeros(3)
                for g, an in viz[F[f, k]]:
                    if n[f] @ n[g] >= cl:
                        s += n[g] * area[g, 0] * an
                N[f, k] = s / max(np.linalg.norm(s), 1e-30)
        return n, N

    def _uv(self, p, n):
        """UV em metros: caixa (projeta no eixo dominante da face) ou cilindro. O veio corre no U."""
        P, L, F = p["P"], p["L"], p["F"]
        rng = np.random.default_rng(p["sem"] * 7 + 3)
        desl = rng.random(2)
        if p["uv"] == "cilindro":
            q = L[F]
            ang = np.arctan2(q[..., 2], q[..., 0])
            ang = np.where(ang - ang[:, :1] > np.pi, ang - 2 * np.pi, np.where(ang - ang[:, :1] < -np.pi, ang + 2 * np.pi, ang))
            r = np.linalg.norm(q[..., [0, 2]], axis=2)
            alto = np.abs(np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])[:, 1:2]) / (np.linalg.norm(np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]), axis=1, keepdims=True) + 1e-15) > .8
            lado = np.stack([q[..., 1], ang * max(r.max(), .01)], 2)
            return np.where(alto[..., None], q[..., [0, 2]], lado) + desl
        q = P[F]
        e = np.abs(n).argmax(1)
        veio = {"x": 0, "y": 1, "z": 2}.get(p["veio"], None)
        uv = np.zeros((len(F), 3, 2))
        for k in range(3):
            o = [i for i in range(3) if i != k]
            g = veio if veio in o else (0 if k != 0 else 2)
            v = [i for i in o if i != g][0]
            s = e == k
            uv[s] = q[s][..., [g, v]]
        return uv + desl

    def _sombra(self, pts, nor):
        """Sombra de contato: raios em volta da normal, mais escuro quanto mais perto o vizinho."""
        V, F = [], []
        for p in self.pecas:
            if not p["faz"] or p["comp"] in ("arame", "ferro"):
                continue  # arame e grade fina: só sujariam a sombra
            F += (p["F"] + sum(len(x) for x in V)).tolist()
            V.append(p["P"])
        if self.chao:
            b = sum(len(x) for x in V)
            V.append(np.array([[-9, 0, -9], [-9, 0, 9], [9, 0, 9], [9, 0, -9.]]))
            F += [[b, b + 1, b + 2], [b, b + 2, b + 3]]
        arv = BVHTree.FromPolygons([tuple(v) for v in np.concatenate(V)], F)
        n = 40
        i = np.arange(n) + .5
        r, t = np.sqrt(i / n), np.pi * (1 + 5 ** .5) * i
        disco = np.stack([r * np.cos(t), r * np.sin(t), np.sqrt(1 - r * r)], 1)
        sai = np.ones(len(pts))
        for k, (p, z) in enumerate(zip(pts, nor)):
            if not np.any(z):
                continue
            x = np.cross(z, [0, 1, 0] if abs(z[1]) < .9 else [1, 0, 0]); x /= np.linalg.norm(x)
            D = disco @ np.stack([x, np.cross(z, x), z])
            o = Vector(p)
            soma = 0.0
            for d in D:
                dist = arv.ray_cast(o, Vector(d), self.alcance)[3]
                if dist is not None:
                    soma += 1 - dist / self.alcance
            sai[k] = 1 - soma / n
        return 1 - (1 - sai) * self.sombra

    def exportar(self, ver=True):
        blocos = {}  # (nó, componente) -> listas
        amostra_p, amostra_n, donos = [], [], []
        for p in self.pecas:
            n, N = self._normais(p["P"], p["F"], p["lim"])
            uv = self._uv(p, n)
            piv = self.pivos.get(p["no"], np.zeros(3))
            C = linear(p["cor"]) if p["cor"] and not callable(p["cor"]) else np.ones(3)
            if callable(p["cor"]):  # degradê: função dos pontos (N x 3) -> cor linear (N x 3)
                C = p["cor"](p["L"])[p["F"]].reshape(-1, 3)
            q = p["P"][p["F"]].reshape(-1, 3)
            chave = np.round(np.concatenate([q, N.reshape(-1, 3), uv.reshape(-1, 2)] + ([C] if C.ndim == 2 else []), 1), 5)
            _, ini, inv = np.unique(chave, axis=0, return_index=True, return_inverse=True)
            inv = inv.reshape(-1)
            meio = np.repeat(p["P"][p["F"]].mean(1), 3, 0)  # amostra puxada pra dentro da face: canto enterrado não escurece
            v = meio - q
            d = np.linalg.norm(v, axis=1, keepdims=True)
            am = q + v / (d + 1e-9) * np.minimum(d * .3, .014) + np.repeat(n, 3, 0) * .0015
            soma = np.zeros((len(ini), 3)); cont = np.zeros(len(ini))
            np.add.at(soma, inv, am); np.add.at(cont, inv, 1)
            b = blocos.setdefault((p["no"], p["comp"]), dict(P=[], N=[], U=[], C=[], I=[], S=[], n=0))
            b["P"].append(q[ini] - piv); b["N"].append(N.reshape(-1, 3)[ini]); b["U"].append(uv.reshape(-1, 2)[ini])
            b["C"].append((C[ini] if C.ndim == 2 else np.tile(C, (len(ini), 1))) * p["tom"]); b["I"].append(inv + b["n"]); b["n"] += len(ini)
            donos.append((b, len(ini)))
            amostra_p.append(soma / cont[:, None]); amostra_n.append(N.reshape(-1, 3)[ini])
        s = self._sombra(np.concatenate(amostra_p), np.concatenate(amostra_n))
        k = 0
        for b, m in donos:
            b["S"].append(s[k:k + m]); k += m
        tri = self._glb(blocos)
        todos = np.concatenate([p["P"] for p in self.pecas])
        cx = todos.max(0) - todos.min(0)
        if ver == "pesos":  # onde estão os triângulos
            c = {}
            for p in self.pecas:
                k = (p["comp"], len(p["F"])); c[k] = c.get(k, 0) + 1
            print(sorted([(q * n, f"{n}x{q}", comp) for (comp, q), n in c.items()], reverse=True)[:14])
        print(f"{self.id}: {tri} triângulos, {len(blocos)} superfícies, caixa {cx.round(3).tolist()}, "
              f"y {todos[:, 1].min():.3f}..{todos[:, 1].max():.3f}, {self.caminho.stat().st_size // 1024} KB")
        return tri

    def _glb(self, blocos):
        dados, vistas, aces, nos, malhas, mats, imgs, texs = bytearray(), [], [], [], [], [], [], []
        nome_mat = {}

        def acessor(a, tipo, ct, alvo, norm=False):
            while len(dados) % 4:
                dados.append(0)
            vistas.append(dict(buffer=0, byteOffset=len(dados), byteLength=a.nbytes, target=alvo))
            dados.extend(a.tobytes())
            d = dict(bufferView=len(vistas) - 1, componentType=ct, count=len(a), type=tipo)
            if norm:
                d["normalized"] = True
            if tipo == "VEC3":
                d["min"], d["max"] = a.min(0).tolist(), a.max(0).tolist()
            if tipo == "SCALAR":
                d["count"] = a.size
            aces.append(d)
            return len(aces) - 1

        def material(comp):
            if comp in nome_mat:
                return nome_mat[comp]
            cor, metal, rug, tex = self.acab[comp]
            pbr = dict(baseColorFactor=[*linear(cor).round(5).tolist(), self.alfa.get(comp, 1.0)], metallicFactor=metal, roughnessFactor=rug)
            if tex:
                uri = os.path.relpath(TEXTURAS / f"{tex}.png", self.caminho.parent).replace(os.sep, "/")
                if uri not in [i["uri"] for i in imgs]:
                    imgs.append(dict(uri=uri, name=tex)); texs.append(dict(sampler=0, source=len(imgs) - 1))
                pbr["baseColorTexture"] = dict(index=[i["uri"] for i in imgs].index(uri))
            m = dict(name=f"{self.id}_{comp}" if not comp.startswith("vidro") else comp, pbrMetallicRoughness=pbr)
            if comp in self.alfa:
                m["alphaMode"] = "BLEND"
            mats.append(m)
            nome_mat[comp] = len(mats) - 1
            return nome_mat[comp]

        por_no, tri = {}, 0
        for (no, comp), b in blocos.items():
            P, N_, U_ = (np.concatenate(b[x]) for x in "PNU")
            if self.estica_y != 1.0:
                P = P * [1, self.estica_y, 1]
                N_ = N_ / [1, self.estica_y, 1]
                N_ /= np.maximum(np.linalg.norm(N_, axis=1, keepdims=True), 1e-30)
            P, N_, U_ = P.astype("<f4"), N_.astype("<f4"), U_.astype("<f4")
            # em sRGB, e não linear como manda o glTF: o renderizador do celular (gl_compatibility) sempre lê
            # cor de vértice como sRGB; no Vulkan, o Visuais liga vertex_color_is_srgb nestes materiais
            C = srgb(np.concatenate(b["C"]) * np.concatenate(b["S"])[:, None])
            C = (np.clip(np.c_[C, np.ones(len(C))], 0, 1) * 65535 + .5).astype("<u2")
            I = np.concatenate(b["I"]).astype("<u4" if b["n"] > 65535 else "<u2")
            tri += len(I) // 3
            prim = dict(attributes=dict(POSITION=acessor(P, "VEC3", 5126, 34962), NORMAL=acessor(N_, "VEC3", 5126, 34962),
                                        TEXCOORD_0=acessor(U_, "VEC2", 5126, 34962), COLOR_0=acessor(C, "VEC4", 5123, 34962, True)),
                        indices=acessor(I, "SCALAR", 5125 if I.dtype == "<u4" else 5123, 34963), material=material(comp))
            por_no.setdefault(no or comp, []).append(prim)
        for no, prims in por_no.items():
            malhas.append(dict(name=f"{self.id}_{no}_malha", primitives=prims))
            d = dict(name=no, mesh=len(malhas) - 1)
            if no in self.pivos:
                d["translation"] = self.pivos[no].tolist()
            nos.append(d)
        for nome, pos in self.vazios:
            nos.append(dict(name=nome, translation=pos.tolist()))
        while len(dados) % 4:
            dados.append(0)
        g = dict(asset=dict(version="2.0", generator="estudio/base.py"), scene=0, scenes=[dict(nodes=list(range(len(nos))))],
                 nodes=nos, meshes=malhas, materials=mats, accessors=aces, bufferViews=vistas, buffers=[dict(byteLength=len(dados))])
        if imgs:
            g.update(images=imgs, textures=texs, samplers=[dict(magFilter=9729, minFilter=9987, wrapS=10497, wrapT=10497)])
        j = json.dumps(g, separators=(",", ":")).encode()
        j += b" " * (-len(j) % 4)
        self.caminho.parent.mkdir(parents=True, exist_ok=True)
        with open(self.caminho, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(j) + 8 + len(dados)))
            f.write(struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(dados), 0x004E4942) + dados)
        return tri
