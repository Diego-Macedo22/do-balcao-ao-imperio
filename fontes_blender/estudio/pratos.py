"""Pratos novos: sopa, tilápia, bacon, prato feito e asinhas ao molho (comida, louça, utensílios) e o Fogão do chef.
Comida: um material só (`_atlas`) com cor por vértice. Pivô no centro da base, frente em +Z no Godot.
Uso (Blender como módulo, 4.2 ou 5.x): python fontes_blender/estudio/pratos.py [ids...]
Os ícones destes modelos saem de icones_pratos.py."""
import sys
import numpy as np
from base import Modelo, linear, giro, contorno, elipse, curva, INOX, CROMADO
from cozinha import puxador_barra, TOMATE, CREME

COMIDA = "assets/modelos/produtos/lanchonete/"
LOJA = "assets/modelos/loja/lanchonete/"
COZ = "assets/modelos/cozinha/"
LOUCA, LOUCA_DENTRO, LOUCA_FUNDA = "#E6D3B3", "#EDDFC6", "#CDB993"
MADEIRA_CLARA = "#D6A26C"


# --- ferramentas de comida ---------------------------------------------------------------------
def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mistura(a, b, t):
    t = np.asarray(t, float)[..., None]
    return linear(a) * (1 - t) + linear(b) * t


def comida(id, pasta=COMIDA, **kw):
    kw.setdefault("sombra", .55)
    kw.setdefault("alcance", .035)
    return Modelo(id, pasta + id + ".glb", kw.pop("acab", None), **kw)


class Junta:
    """Muitas pecinhas (grãos, folhas) numa malha só, com cor por vértice."""
    def __init__(self):
        self.P, self.F, self.C, self.n = [], [], [], 0

    def poe(self, P, F, cor, pos=(0, 0, 0), R=None, dois_lados=False):
        P = np.array(P, float)
        C = np.array(cor if not isinstance(cor, str) else linear(cor), float)
        C = np.tile(C, (len(P), 1)) if C.ndim == 1 else C
        if R is not None:
            P = P @ np.asarray(R).T
        P = P + np.array(pos, float)
        for k in range(2 if dois_lados else 1):
            self.P.append(P - ([0, .0004, 0] if k else 0)); self.C.append(C)
            self.F += [tuple(i + self.n for i in (f[::-1] if k else f)) for f in F]
            self.n += len(P)
        return P

    def solta(self, m, comp="atlas", lim=180, **kw):
        C = np.concatenate(self.C)
        return m.malha(comp, np.concatenate(self.P), self.F, cor=lambda L: C, lim=lim, uv="caixa", **kw)


def bola(rx, ry, rz, nl=6, na=2):
    """Elipsoide de poucos triângulos (grão, feijão, gema). Eixo dos polos em Y."""
    P = [(0, ry, 0)]
    for k in range(1, na + 1):
        a = np.pi * k / (na + 1)
        P += [(rx * np.sin(a) * np.cos(t), ry * np.cos(a), rz * np.sin(a) * np.sin(t)) for t in np.arange(nl) * 2 * np.pi / nl]
    P.append((0, -ry, 0))
    F = [(0, 1 + (i + 1) % nl, 1 + i) for i in range(nl)]
    for k in range(na - 1):
        a, b = 1 + k * nl, 1 + (k + 1) * nl
        F += [(a + i, a + (i + 1) % nl, b + (i + 1) % nl, b + i) for i in range(nl)]
    u, f = 1 + (na - 1) * nl, len(P) - 1
    F += [(f, u + i, u + (i + 1) % nl) for i in range(nl)]
    return P, F


def alinha(n, gira=0.0):
    """Matriz que leva o Y para a normal n, girada em torno dela."""
    n = np.array(n, float); n /= np.linalg.norm(n)
    x = np.cross(n, [0, 0, 1.0] if abs(n[2]) < .9 else [1.0, 0, 0])
    x /= np.linalg.norm(x)
    z = np.cross(x, n)
    c, s = np.cos(gira), np.sin(gira)
    return np.stack([c * x + s * z, n, -s * x + c * z], 1)


class Domo:
    """Montinho: contorno elíptico meio irregular, com altura por raio. Serve de base e diz onde pousar os grãos."""
    def __init__(self, w, h, d, p=2.0, q=.6, irreg=.05, seed=1, y0=0.0, fases=None):
        r = np.random.default_rng(seed)
        self.w, self.h, self.d, self.p, self.q, self.y0 = w / 2, h, d / 2, p, q, y0
        self.on = fases or [(k, irreg * r.uniform(.4, 1) / (k - 1), r.uniform(0, 6.28)) for k in (2, 3, 5)]

    def borda(self, t):
        return 1 + sum(a * np.cos(k * t + f) for k, a, f in self.on) - sum(abs(a) for _, a, _ in self.on) * .55

    def ponto(self, rho, t):
        b = self.borda(t)
        return np.array([self.w * b * rho * np.cos(t), self.y0 + self.h * (1 - rho ** self.p) ** self.q, self.d * b * rho * np.sin(t)])

    def normal(self, rho, t):
        a, b = self.ponto(min(rho + .02, .999), t) - self.ponto(max(rho - .02, 0.001), t), self.ponto(rho, t + .03) - self.ponto(rho, t - .03)
        n = np.cross(b, a)
        return n / np.linalg.norm(n) * (1 if n[1] > 0 else -1)

    def malha(self, nl=20, aneis=(1, .92, .75, .5, .25)):
        P = [self.ponto(r, t) for r in aneis for t in np.arange(nl) * 2 * np.pi / nl] + [self.ponto(0, 0)]
        F = []
        for k in range(len(aneis) - 1):
            a, b = k * nl, (k + 1) * nl
            F += [(a + (i + 1) % nl, a + i, b + i, b + (i + 1) % nl) for i in range(nl)]
        u = (len(aneis) - 1) * nl
        F += [(u + (i + 1) % nl, u + i, len(P) - 1) for i in range(nl)]
        return P, F

    def espalha(self, n, ate=.95, seed=0, pot=.5):
        """n lugares bem distribuídos (espiral do girassol): (rho, ângulo)."""
        r = np.random.default_rng(seed)
        return [(ate * ((i + .5) / n) ** pot, i * 2.39996 + r.uniform(-.2, .2)) for i in range(n)]


def torno_em(m, comp, perfil, pos, R, **kw):
    """Torno com o giro dado por matriz."""
    p = m.torno(comp, perfil, **kw)
    p["P"] = p["L"] @ np.asarray(R).T + np.array(pos)
    return p


def ajusta(m, x=None, y=None, z=None):
    """Escala final pra bater a medida pedida (centrada em X e Z, encostada no chão)."""
    T = np.concatenate([p["P"] for p in m.pecas])
    a, b = T.min(0), T.max(0)
    e = np.array([(alvo / (b[i] - a[i])) if alvo else 1.0 for i, alvo in enumerate((x, y, z))])
    c = np.array([(a[0] + b[0]) / 2 if x else 0, a[1], (a[2] + b[2]) / 2 if z else 0])
    for p in m.pecas:
        p["P"] = (p["P"] - c) * e
    return m


# --- louça -------------------------------------------------------------------------------------
def prato_raso():
    m = comida("prato_raso", alcance=.05, sombra=.45)
    n = 40
    m.torno("atlas", [(.0, .003), (.082, .003), (.086, .0), (.094, .0), (.099, .005), (.138, .0165), (.1492, .0215), (.150, .0238), (.1478, .025), (.1445, .0246)],
            lados=n, cor=LOUCA, lim=60)
    m.torno("atlas", [(.1445, .0246), (.1365, .0222)], lados=n, cor=TOMATE)      # filete
    m.torno("atlas", [(.1365, .0222), (.108, .0125), (.100, .0085), (.092, .0072), (.05, .007), (0, .007)], lados=n, lim=60,
            cor=lambda L: mistura(LOUCA_FUNDA, LOUCA_DENTRO, np.abs(np.hypot(L[:, 0], L[:, 2]) - .100) / .012))
    m.exportar()


def tigela_sopa():
    m = comida("tigela_sopa", alcance=.10, sombra=.42)
    n = 34
    m.torno("atlas", [(0, .004), (.040, .004), (.043, 0), (.050, 0), (.053, .006), (.074, .022), (.088, .042), (.0935, .055)], lados=n, cor=LOUCA, lim=60)
    m.torno("atlas", [(.0935, .055), (.0962, .064)], lados=n, cor=TOMATE)
    m.torno("atlas", [(.0962, .064), (.0988, .0715), (.100, .0735), (.0988, .075), (.0955, .0742), (.0925, .070), (.0865, .055), (.0765, .035), (.062, .019), (.040, .0115), (0, .010)],
            lados=n, cor=lambda L: mistura(LOUCA_FUNDA, LOUCA_DENTRO, suave(.005, .070, L[:, 1])), lim=60)
    m.exportar()


def tigela_asinhas():
    m = comida("tigela_asinhas", alcance=.13, sombra=.5, acab={"metal": ("#D3DADE", .5, .28, None)})
    n = 36
    m.torno("metal", [(0, .003), (.056, .003), (.060, 0), (.066, 0), (.070, .005), (.094, .030), (.112, .060), (.1215, .090), (.1275, .0915), (.130, .0955), (.1275, .0995),
                      (.1235, .100), (.1195, .0965), (.1095, .060), (.091, .031), (.066, .0095), (.055, .006), (0, .006)], lados=n, lim=60)
    m.exportar()


def cesta_papel():
    m = comida("cesta_papel", alcance=.06, sombra=.5)
    # cestinha plástica tomate com aro e frestas
    ret = lambda w, d, r, y: [(x, y, z) for x, z in contorno(w, d, r, 4)]
    m.loft("atlas", [ret(.142, .096, .03, 0), ret(.150, .104, .034, .003), ret(.174, .126, .042, .034), ret(.184, .136, .045, .034), ret(.186, .138, .046, .039), ret(.182, .134, .044, .042)],
           cor=TOMATE, tampas=(True, False), lim=45)
    for s in (-1, 1):
        for k in range(5):
            m.caixa("atlas", (.013, .017, .003), ((k - 2) * .024, .0185, s * .0592), ch=0, rot=(s * 19, 0, 0), cor="#A93A20", fora=("z-" if s > 0 else "z+", "y+", "y-"))
    # papel xadrez: quadradinhos de verdade (cor por face), borda solta e pontas pra cima
    nu, nv = 14, 10
    def papel(u, v):
        a, b = 2 * u - 1, 2 * v - 1
        e = (abs(a) ** 5 + abs(b) ** 5) ** .2          # superelipse: 0 no centro, 1 na borda
        s = max(abs(a), abs(b)) or 1
        k = s / max(e, 1e-6)
        s = max(abs(a), abs(b))
        y = .0075 + .0385 * suave(.52, .88, s) + .0022 * np.sin(9 * a + 4 * b) * suave(.80, 1, s) + .004 * suave(.55, 1, abs(a * b))
        return (a * k * .0985, y, b * k * .0735)
    for lado in (1, -1):
        g = (lambda u, v: papel(u, 1 - v)) if lado > 0 else papel
        p = m.grade("atlas", g, nu, nv, lim=70)
        L, F = p["L"], p["F"]
        gx, gz = np.meshgrid(np.arange(nu), np.arange(nv))
        cel = {}
        for j in range(nv + 1):
            for i in range(nu + 1):
                cel[len(cel)] = (i, j)
        p["P"] = p["P"] - [0, .0007 if lado < 0 else 0, 0]
        cores = []
        for f in F:
            i, j = min(cel[k][0] for k in f), min(cel[k][1] for k in f)
            q = (i % 2) + (j % 2)
            cores.append(linear(["#F1E4CC", "#E58A70", "#D2452A"][q]) * (1 if lado > 0 else .9))
        C = np.repeat(np.array(cores)[:, None], 3, 1)
        p["cor"] = lambda L, C=C: PorFace(C)
    ajusta(m, .20, .05, .15).exportar()


class PorFace:
    """Cor por canto de face, pro base.exportar (que indexa a cor pelas faces)."""
    def __init__(self, C):
        self.C = C

    def __getitem__(self, _):
        return self.C


# --- tilápia -----------------------------------------------------------------------------------
def _peixe_perfil(t):
    """t de 0 (boca) a 1 (pé do rabo): meia largura pra cima (dorso) e pra baixo (barriga), meia espessura."""
    xs = [0, .03, .10, .22, .38, .55, .75, .90, 1]
    d = np.interp(t, np.linspace(0, 1, 41), _lisa(xs, [.006, .013, .023, .035, .0415, .037, .024, .0145, .0135]))
    b = np.interp(t, np.linspace(0, 1, 41), _lisa(xs, [.006, .012, .020, .030, .0365, .033, .020, .0130, .0125]))
    e = np.interp(t, np.linspace(0, 1, 41), _lisa(xs, [.005, .009, .0135, .0180, .0200, .0185, .0125, .0075, .0055]))
    return d, b, e


def _lisa(xs, ys):
    t = np.linspace(0, 1, 41)
    y = np.interp(t, xs, ys)
    for _ in range(3):
        y[1:-1] = (y[:-2] + 2 * y[1:-1] + y[2:]) / 4
    return y


PX0, PX1, PY = -.12, .074, .02


def _na_pele(x, z, lado, folga=.0):
    """Ponto na pele do peixe (lado +1: de cima)."""
    t = (x - PX0) / (PX1 - PX0)
    d, b, e = _peixe_perfil(np.clip(t, 0, 1))
    r = d if z < 0 else b
    return np.array([x, PY + lado * (e * max(1 - min(abs(z) / r, 1) ** 2.4, 0) ** (1 / 2.4) + folga), z])


def tilapia(ponto):
    m = comida("tilapia_" + ponto, sombra=.5, alcance=.03)
    dorso, meio, barriga, nadadeira, raio, olho, iris = {
        "cru": ("#4C6B79", "#8AA6AD", "#E2C6BA", "#B9786F", "#8F4F49", "#F6EEDF", "#2B2A30"),
        "pronto": ("#8A4318", "#C4752A", "#E0A95A", "#96480F", "#66300E", "#F3E6CC", "#3A241A"),
        "queimado": ("#1E1A19", "#37302C", "#4C423B", "#1B1716", "#0F0D0C", "#8E857B", "#0F0D0C")}[ponto]
    ns, na = 13, 12
    P = []
    ts = np.linspace(0, 1, ns) ** 1.15
    ang = np.arange(na) * 2 * np.pi / na
    for t in ts:
        d, b, e = _peixe_perfil(t)
        for a in ang:
            c, s = np.cos(a), np.sin(a)
            r = d if c < 0 else b
            P.append((PX0 + t * (PX1 - PX0), PY + e * np.sign(s) * abs(s) ** (2 / 2.4), r * np.sign(c) * abs(c) ** (2 / 2.4)))
    F = [(k * na + i, k * na + (i + 1) % na, (k + 1) * na + (i + 1) % na, (k + 1) * na + i) for k in range(ns - 1) for i in range(na)]
    F += [tuple(range(na))[::-1], tuple(range((ns - 1) * na, ns * na))]
    rng = np.random.default_rng(4)
    ruido = rng.uniform(-1, 1, len(P))

    def pele(L):
        z = L[:, 2] / .04
        c = mistura(dorso, meio, suave(-.95, -.25, z))
        k = suave(.05, .75, z)[:, None]
        c = c * (1 - k) + linear(barriga) * k
        # escamas: claro e escuro alternado de leve, só no corpo
        esc = np.where((np.arange(len(L)) // na + np.arange(len(L)) % na) % 2 == 0, 1.0, -1.0) * suave(-.075, -.05, L[:, 0])
        return c * (1 + (.055 * esc + .03 * ruido)[:, None])
    m.malha("atlas", P, F, lim=180, cor=pele)
    # rabo e nadadeiras: placas com raios
    def nada(pts, h, y, ch=.0):
        m.prisma("atlas", pts, h, (0, y - h / 2, 0), ch=ch, seg=1, cor=nadadeira, ang=20)
    rabo = [(.066, -.0125), (.088, -.020), (.108, -.0335), (.119, -.036), (.1185, -.022), (.113, -.010), (.111, 0), (.113, .010), (.1185, .022), (.119, .036), (.108, .0335), (.088, .020), (.066, .0125)]
    nada(rabo, .008, PY)
    for lado in (1, -1):
        for z1, x1 in ((-.029, .112), (-.015, .108), (0, .105), (.015, .108), (.029, .112)):
            a, b = np.array([.077, PY + lado * .0042, z1 * .30]), np.array([x1, PY + lado * .0042, z1])
            v = (b - a) / np.linalg.norm(b - a)
            q = np.array([-v[2], 0, v[0]]) * .0013
            f = [a - q, a + q, b + q * 1.6, b - q * 1.6]
            m.malha("atlas", f, [(0, 1, 2, 3) if lado > 0 else (3, 2, 1, 0)], cor=raio, faz_sombra=False)
    dorsal = [(-.062, -.030)] + [(x, z) for x, z in ((-.050, -.0480), (-.040, -.0465), (-.031, -.0530), (-.021, -.0500), (-.011, -.0530), (-.001, -.0490), (.009, -.0505), (.019, -.0450), (.031, -.0455), (.043, -.0360), (.046, -.022))] + [(-.01, -.020)]
    nada(dorsal, .007, PY)
    nada([(.000, .022), (.004, .0390), (.013, .0440), (.022, .0385), (.031, .0385), (.040, .0290), (.038, .014)], .007, PY)
    nada([(-.056, .024), (-.050, .0430), (-.041, .0470), (-.034, .0400), (-.036, .026)], .007, PY)
    for lado in (1, -1):
        # nadadeira do peito, guelra e olho, dos dois lados
        g = []
        for k in range(7):
            z = -.021 + .042 * k / 6
            x = -.066 + .013 * (1 - ((k - 3) / 3) ** 2)
            g.append((x, z))
        faixa(m, g, .0034, lado, raio, folga=.0008)
        peito = [(-.047, .001), (-.030, -.0085), (-.016, -.0075), (-.0145, .0005), (-.018, .0085), (-.031, .0080)]
        Q = [_na_pele(x, z, lado, .0010 + (.0022 if k in (2, 3, 4) else 0)) for k, (x, z) in enumerate(peito)]
        c = _na_pele(-.030, 0, lado, .0034)
        fs = [(k, (k + 1) % 6, 6) for k in range(6)]
        m.malha("atlas", Q + [c], [f if lado < 0 else f[::-1] for f in fs], cor=nadadeira, lim=80)
        o = _na_pele(-.0905, -.0075, lado, -.0012)
        R = giro(0, 0, 14) if lado > 0 else giro(180, 0, -14)
        m.torno("atlas", [(.0085, 0), (.0082, .0024), (.0062, .0036), (0, .0040)], o, lados=10, rot=(0, 0, 14) if lado > 0 else (180, 0, -14), cor=olho, lim=180)
        m.torno("atlas", [(.0050, .0), (.0044, .0014), (0, .0022)], o + R @ [0, .0033, 0], lados=8, rot=(0, 0, 14) if lado > 0 else (180, 0, -14), cor=iris, lim=180)
        m.torno("atlas", [(.0014, .0), (0, .0008)], o + R @ [-.0015, .0052, -.0015], lados=5, rot=(0, 0, 14) if lado > 0 else (180, 0, -14), cor="#FFFFFF" if ponto != "queimado" else olho, lim=180)
        faixa(m, [(-.1165, .0035), (-.110, .0055), (-.104, .0085)], .0022, lado, raio, folga=.0006)
        if ponto == "pronto":      # grelha
            for x in (-.043, -.018, .007, .032):
                zs = np.linspace(-.029, .029, 6) if x < 0 else np.linspace(-.024, .024, 6) if x < .02 else np.linspace(-.017, .017, 6)
                faixa(m, [(x + .30 * z, z) for z in zs], .0056, lado, "#54290F", folga=.0009, ponta=.55)
        if ponto == "queimado":    # rachadura de brasa e cinza
            for x, c in ((-.036, "#6B5D53"), (-.006, "#9A4A22"), (.024, "#6B5D53")):
                zs = np.linspace(-.020, .020, 5)
                faixa(m, [(x + .006 * (-1) ** k, z) for k, z in enumerate(zs)], .0034, lado, c, folga=.0008, ponta=.3)
    ajusta(m, .24, .04, .10).exportar()


def faixa(m, pts, larg, lado, cor, folga=.001, ponta=.5):
    """Risco colado na pele do peixe, seguindo pontos (x, z)."""
    P = []
    n = len(pts)
    for i, (x, z) in enumerate(pts):
        a, b = np.array(pts[max(i - 1, 0)]), np.array(pts[min(i + 1, n - 1)])
        v = (b - a) / np.linalg.norm(b - a)
        q = np.array([-v[1], v[0]]) * larg / 2 * (ponta if i in (0, n - 1) else 1)
        for s in (-1, 1):
            P.append(_na_pele(x + s * q[0], z + s * q[1], lado, folga))
    F = [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1) for i in range(n - 1)]
    p0 = np.cross(np.array(P[2]) - P[0], np.array(P[1]) - P[0])
    if p0[1] * lado < 0:
        F = [f[::-1] for f in F]
    m.malha("atlas", P, F, cor=cor, lim=180, faz_sombra=False)


def tilapia_cru(): tilapia("cru")
def tilapia_pronto(): tilapia("pronto")
def tilapia_queimado(): tilapia("queimado")


# --- limão e bacon -----------------------------------------------------------------------------
def limao_metade():
    m = comida("limao_metade", alcance=.02)
    n = 22
    m.torno("atlas", [(0, 0), (.009, .0008), (.0185, .006), (.0250, .0150), (.0275, .0245), (.0273, .0275), (.0262, .0285)], lados=n, cor="#3F8024", lim=180)
    m.torno("atlas", [(.0262, .0285), (.0232, .0280), (0, .0275)], lados=n, cor="#DDE3A6", lim=60)
    for k in range(8):   # gomos
        a0 = (k + .5) * np.pi / 4
        g = [(.0042, 0), (.0185, -.0058), (.0212, -.0040), (.0220, 0), (.0212, .0040), (.0185, .0058)]
        c, s = np.cos(a0), np.sin(a0)
        m.prisma("atlas", [(x * c - z * s, x * s + z * c) for x, z in g], .0024, (0, .0272, 0), ch=.0007, seg=1, cor="#A3C545" if k % 2 else "#8FB537", fora=("y-",), ang=50)
    m.cilindro("atlas", .0030, .0022, (0, .0272, 0), lados=8, ch=.0006, seg=1, cor="#DDE3A6", tampas=(False, True))
    ajusta(m, .055, .03, .055).exportar()


def bacon(ponto):
    m = comida("bacon_tira_" + ponto, alcance=.02, sombra=.45)
    carne, carne2, gordo, amp, comp, ond, serp, esp = {
        "cru": ("#C2433D", "#A93430", "#EDC5B0", .0008, .200, 2.0, .0012, .0095),
        "pronto": ("#8E2816", "#6B1B0F", "#CF8558", .0042, .198, 5.0, .0030, .0042),
        "queimado": ("#211614", "#120D0C", "#4A382B", .0046, .186, 6.5, .0052, .0040)}[ponto]
    nu = {"cru": 14, "pronto": 26, "queimado": 27}[ponto]
    faixas = [0, .16, .27, .50, .64, .84, 1.0]       # carne, gordura, carne, gordura, carne, gordura (borda)
    tipo = [0, 1, 0, 1, 0, 1]
    nv = 6
    rng = np.random.default_rng(3)
    jit = np.cumsum(rng.normal(0, .010, (nv + 1, nu + 1)), 1); jit -= jit.mean(1, keepdims=True)

    def fita(u, v):
        i, j = int(round(u * nu)), int(round(v * nv))
        f = faixas[j] + (jit[j, i] + .035 * np.sin(u * 9 + j) if 0 < j < nv else 0)
        meia = .0205 * (1 + .05 * np.sin(u * 17 + v * 5)) * (1 - .16 * (abs(2 * u - 1) ** 8))
        z = (2 * f - 1) * meia + serp * np.sin(u * ond * 2 * np.pi * .5 + .6)
        torce = {"cru": 0, "pronto": .9, "queimado": 2.0}[ponto] * (2 * f - 1)
        y = amp * np.sin(u * ond * 2 * np.pi + torce)
        return ((u - .5) * comp, y, -z)
    p = m.grade("atlas", fita, nu, nv, esp=esp, lim=75)
    F = p["F"]
    nb = (nu + 1) * (nv + 1)
    al = p["L"][:, 1]
    cores = np.zeros((len(F), 3, 3))
    for k, f in enumerate(F):
        js = [(i % nb) // (nu + 1) for i in f]
        j = min(min(js), nv - 1) if max(js) != min(js) else (0 if js[0] == 0 else nv - 1)
        ix = min((i % nb) % (nu + 1) for i in f)
        base = linear(gordo) if tipo[j] else linear(carne) if (ix * 7 + j) % 3 else linear(carne) * .5 + linear(carne2) * .5
        for c in range(3):
            alto = (al[f[c]] + (esp if f[c] >= nb else 0)) / max(amp, 1e-4)
            cores[k, c] = base * (1 + .20 * np.clip(alto, -1, 1) * (0 if ponto == "cru" else 1))
    p["cor"] = lambda L: PorFace(cores)
    ajusta(m, comp, .012 if ponto == "cru" else .0130, .045).exportar()


def bacon_tira_cru(): bacon("cru")
def bacon_tira_pronto(): bacon("pronto")
def bacon_tira_queimado(): bacon("queimado")


# --- prato feito -------------------------------------------------------------------------------
def arroz_monte():
    m = comida("arroz_monte", alcance=.02, sombra=.5)
    d = Domo(.108, .040, .094, p=2.2, q=.62, seed=2)
    j = Junta()
    j.poe(*d.malha(16, (1, .9, .68, .36)), "#D3C5B0")
    r = np.random.default_rng(5)
    for rho, t in d.espalha(57, 1.0, pot=.42):
        P, F = bola(.0041, .0076, .0041, 3, 2)
        P = np.array(P)[:, [1, 2, 0]]          # deitado: comprimento em X
        R = alinha(d.normal(rho, t) + r.normal(0, .22, 3), r.uniform(0, 6.28))
        j.poe(P, F, ["#F4EAD6", "#EADFC6", "#DFD2B4"][r.integers(3)], d.ponto(rho, t) + [0, .0010, 0], R)
    j.solta(m)
    ajusta(m, .115, .045, .10).exportar()


def feijao_monte():
    m = comida("feijao_monte", alcance=.02, sombra=.5)
    caldo = Domo(.114, .013, .099, p=5, q=.5, seed=3, irreg=.10)
    j = Junta()
    P, F = caldo.malha(22, (1, .93, .6))
    j.poe(P, F, [linear("#4E2010") if k < 22 else linear("#381509") for k in range(len(P))])
    d = Domo(.092, .026, .078, p=2, q=.7, seed=3, y0=.004)
    r = np.random.default_rng(8)
    for rho, t in d.espalha(26, 1.0, 4):
        P, F = bola(.0100, .0060, .0068, 6, 2)
        P = np.array(P); P[:, 2] += .0022 * (P[:, 0] / .0100) ** 2 - .001   # curvinha do grão
        c = linear(["#5C2614", "#4C1D0F", "#6B331D"][r.integers(3)])
        C = np.array([c * (1.18 if y > .002 else .92) for y in P[:, 1]])
        j.poe(P, F, C, d.ponto(rho, t), alinha(d.normal(rho, t) + r.normal(0, .15, 3), r.uniform(0, 6.28)))
    j.solta(m)
    ajusta(m, .115, .035, .10).exportar()


def farofa_monte():
    m = comida("farofa_monte", alcance=.015, sombra=.5)
    d = Domo(.077, .027, .067, p=1.8, q=.75, seed=6)
    j = Junta()
    P, F = d.malha(18, (1, .9, .68, .38))
    r = np.random.default_rng(1)
    j.poe(np.array(P) + r.normal(0, .0006, (len(P), 3)) * [1, 0, 1], F, "#A8702A")
    for k, (rho, t) in enumerate(d.espalha(62, .99, 2, .43)):
        esp = k % 10
        if esp == 3:       # bacon
            P, F = bola(.0040, .0024, .0030, 4, 1); c = "#8E2816"
        elif esp == 7:     # cheiro-verde
            P, F = bola(.0034, .0012, .0020, 4, 1); c = "#3F7A2C"
        else:
            s = r.uniform(.0021, .0036)
            P, F = bola(s * 1.15, s, s, 4, 1); c = ["#D29A46", "#C08636", "#E3B566", "#A56E28"][r.integers(4)]
        j.poe(P, F, c, d.ponto(rho, t), alinha(d.normal(rho, t), r.uniform(0, 6.28)))
    j.solta(m, lim=60)
    ajusta(m, .08, .03, .07).exportar()


def folha(j, pos, R, w, d, h, seed, claro="#A6C552", escuro="#569638", nu=15, na=3):
    """Folha de alface: leque polar de borda crespa, clara no miolo."""
    r = np.random.default_rng(seed)
    f1, f2 = r.uniform(0, 6.28, 2)
    P, C = [(0, .002, 0)], [linear(claro) * 1.08]
    for k in range(1, na + 1):
        q = k / na
        for i in range(nu):
            t = 2 * np.pi * i / nu
            b = 1 + .07 * np.sin(3 * t + f1) + .06 * np.sin(5 * t + f2 + 1.5) * q
            y = h * q ** 1.6 * .55 + (h * .30 * np.sin(5 * t + f2) * q ** 3)
            P.append((w / 2 * b * q * np.cos(t), y, d / 2 * b * q * np.sin(t)))
            C.append(mistura(claro, escuro, q ** 1.5) * (1 + .22 * np.sin(5 * t + f2) * q))
    F = [(0, 1 + (i + 1) % nu, 1 + i) for i in range(nu)]
    for k in range(na - 1):
        a, b = 1 + k * nu, 1 + (k + 1) * nu
        F += [(a + i, a + (i + 1) % nu, b + (i + 1) % nu, b + i) for i in range(nu)]
    j.poe(P, F, np.array(C), pos, R, dois_lados=True)


def rodela(m, pos, rot, r=.021):
    R = giro(*rot)
    m.torno("atlas", [(r * .93, 0), (r, .0016), (r, .0044), (r * .95, .0058)], pos, lados=16, rot=rot, cor="#B92A1E", lim=80)
    m.torno("atlas", [(r * .95, .0058), (r * .80, .0060)], pos, lados=16, rot=rot, cor="#CF3E2B", lim=80)
    m.torno("atlas", [(r * .80, .0060), (0, .0060)], pos, lados=16, rot=rot, cor="#D9553E", lim=80)
    for k in range(5):   # sementinhas
        a = k * 2 * np.pi / 5 + .3
        g = [(.20, -.10), (.50, -.21), (.68, -.12), (.68, .12), (.50, .21), (.20, .10)]
        c, s = np.cos(a), np.sin(a)
        P = [np.array(pos) + R @ [r * (x * c - z * s), .0066, r * (x * s + z * c)] for x, z in g]
        m.malha("atlas", P, [tuple(range(6))[::-1]], cor="#EE9A62", faz_sombra=False)


def salada_monte():
    m = comida("salada_monte", alcance=.025, sombra=.5)
    j = Junta()
    folha(j, (-.004, .003, .000), giro(4, 20, -4), .094, .084, .020, 1, escuro="#417F30")
    folha(j, (-.018, .010, -.018), giro(20, 0, 8), .066, .060, .020, 2)
    folha(j, (.020, .009, -.020), giro(24, 0, -10), .060, .054, .020, 3, claro="#BBD46C", escuro="#5F9E3A")
    j.solta(m, lim=70)
    rodela(m, (-.017, .016, .012), (16, 0, 8), .0205)
    rodela(m, (.019, .0175, .008), (12, 0, -14), .0205)
    ajusta(m, .10, .04, .09).exportar()


def bife(ponto):
    m = comida("bife_" + ponto, alcance=.02, sombra=.45)
    topo, lado_, gord, marca = {"cru": ("#B93A38", "#9C2C2E", "#EBCDB8", "#D98078"), "pronto": ("#6B361D", "#522614", "#C4884A", "#28120A"),
                                "queimado": ("#2B2321", "#1C1716", "#4A3B30", "#5E4F45")}[ponto]
    n = 28
    d = Domo(.125, .001, .095, seed=1, fases=[(2, .05, .5), (3, .075, 2.3), (4, .025, 1.0)])
    b = [np.array([.0625 * d.borda(t) * np.cos(t), 0, .0475 * d.borda(t) * np.sin(t)]) for t in np.arange(n) * 2 * np.pi / n]
    b = [p * [1, 1, 1 - .16 * suave(.0, .06, p[0])] for p in b]
    aneis = [(.93, 0), (.99, .004), (1.0, .010), (.985, .0165), (.92, .0205), (.62, .0215)]
    P = [p * [k, 0, k] + [0, y, 0] for k, y in aneis for p in b] + [np.array([0, .0205, 0])]
    P[-1] = np.mean([p for p in b], 0) * .3 + [0, .0210, 0]
    F = [(k * n + (i + 1) % n, k * n + i, (k + 1) * n + i, (k + 1) * n + (i + 1) % n) for k in range(len(aneis) - 1) for i in range(n)]
    F += [(5 * n + (i + 1) % n, 5 * n + i, len(P) - 1) for i in range(n)] + [tuple(range(n))]
    p = m.malha("atlas", P, F, lim=60)
    C = np.zeros((len(p["F"]), 3, 3))
    for k, f in enumerate(p["F"]):
        a = min(f) // n
        ii = [i % n for i in f if i < 6 * n]
        capa = 15 <= min(ii) and max(ii) <= 24 and a <= 3 and len(ii) == 3      # capa de gordura no lado de trás
        C[k] = linear(gord) if capa else linear(lado_) if a <= 2 else linear(topo)
    p["cor"] = lambda L: PorFace(C)

    def risco(pts, larg, cor, y=.0222):
        Q = []
        for i, q in enumerate(pts):
            q = np.array(q, float)
            v = np.array(pts[min(i + 1, len(pts) - 1)], float) - np.array(pts[max(i - 1, 0)], float); v /= np.linalg.norm(v)
            o = np.array([-v[1], v[0]]) * larg / 2 * (.6 if i in (0, len(pts) - 1) else 1)
            for s in (-1, 1):
                x, z = q + s * o
                rr = np.hypot(x / .0625, z / .0475)
                Q.append((x, y - .0016 * suave(.62, .95, rr), z))
        m.malha("atlas", Q, [(2 * i + 1, 2 * i + 3, 2 * i + 2, 2 * i) for i in range(len(pts) - 1)], cor=cor, lim=180, faz_sombra=False)
    if ponto == "pronto":
        pol = np.array([[p[0], p[2]] for p in b]) * .86
        dentro = lambda x, z: all((pol[i][0] - pol[i - 1][0]) * (z - pol[i - 1][1]) - (pol[i][1] - pol[i - 1][1]) * (x - pol[i - 1][0]) > 0 for i in range(n))
        for c in (-.040, -.020, 0, .020, .040):
            zs = [z for z in np.linspace(-.05, .05, 101) if dentro(c + .35 * z, z)]
            if len(zs) > 10:
                risco([(c + .35 * z, z) for z in np.linspace(zs[0], zs[-1], 5)], .0062, marca)
    elif ponto == "cru":     # marmoreio
        lisa = lambda q: [(p[0], p[2]) for p in curva([(x, 0, z) for x, z in q], .012, 3)]
        for pts in ([(-.040, -.008), (-.028, .002), (-.018, -.002), (-.006, .008)], [(-.020, .022), (-.008, .018), (.004, .023)], [(.004, -.010), (.016, -.004), (.026, -.010), (.038, -.004)],
                    [(-.018, -.022), (-.006, -.018), (.006, -.025)], [(.016, .014), (.026, .010), (.034, .013)]):
            risco(lisa(pts), .0036, marca)
    else:
        for pts in ([(-.034, -.012), (-.022, .004), (-.026, .018)], [(-.004, -.020), (.002, -.004), (-.006, .012), (.002, .024)], [(.026, -.012), (.032, .002), (.024, .014)]):
            risco(pts, .0034, marca)
    ajusta(m, .125, .022, .095).exportar()


def bife_cru(): bife("cru")
def bife_pronto(): bife("pronto")
def bife_queimado(): bife("queimado")


def ovo_frito():
    m = comida("ovo_frito", alcance=.02, sombra=.4)
    d = Domo(.09, .0065, .085, p=4, q=.6, seed=9, fases=[(3, .07, .4), (4, .05, 2.0), (6, .03, 1.0)])
    aneis = (1, .95, .84, .55)
    P, F = d.malha(30, aneis)
    P = [p + [0, .0012 * (1 if i < 30 else 0), 0] for i, p in enumerate(P)]
    C = [linear(["#A8662C", "#DDB57A", "#EFE6D6", "#F6F0E6", "#F6F0E6"][min(i // 30, 4)]) for i in range(len(P))]
    m.malha("atlas", P, F, lim=180, cor=lambda L: np.array(C))
    m.malha("atlas", [p * [1, 0, 1] for p in P[:30]], [tuple(range(30))], cor="#C08A4C")
    m.torno("atlas", [(.0215, 0), (.0208, .0055), (.0170, .0108), (.0100, .0138), (0, .0148)], (-.004, .0052, .002), lados=20, lim=180,
            cor=lambda L: mistura("#C85A08", "#F09A14", suave(.001, .011, L[:, 1])))
    P, F = bola(.0042, .0012, .0024, 7, 2)
    m.malha("atlas", P, F, (-.0105, .0181, -.0050), rot=(-18, 30, 18), cor="#FFF3C4", lim=180, faz_sombra=False)
    ajusta(m, .09, .02, .085).exportar()


# --- panela de sopa ----------------------------------------------------------------------------
def cenoura_inteira():
    m = comida("cenoura_inteira", alcance=.02, sombra=.45)
    n = 12
    perfil = [(0, 0), (.0035, .0015), (.0062, .009), (.0100, .030), (.0132, .052), (.0160, .072), (.0172, .084), (.0160, .0915), (.0095, .0950), (0, .0935)]
    m.torno("atlas", perfil, (.0, 0, 0), lados=n, eixo="x", cor=lambda L: mistura("#CF4F0C", "#DE6516", .5 + .5 * np.sin(L[:, 1] * 260)), lim=180)
    for y, r, a in ((.028, .0099, .4), (.047, .0127, 2.4), (.062, .0148, 1.2), (.077, .0168, 2.9), (.039, .0115, 3.9)):   # risquinhos
        pts = [(y, r * np.cos(t) * 1.02, r * np.sin(t) * 1.02) for t in np.linspace(a - .55, a + .55, 5)]
        m.tubo("atlas", pts, [.0003, .0009, .0011, .0009, .0003], lados=4, cor="#93360A", faz_sombra=False)
    for ang, inc, L_, c in ((0, 0, .040, "#3F7A2C"), (100, 20, .035, "#5A9436"), (220, 22, .036, "#2F6826"), (330, 24, .034, "#4C8A30")):   # rama
        dx = np.cos(np.radians(inc)); q = np.sin(np.radians(inc))
        a = np.array([.0915, 0, 0]); v = np.array([dx, q * np.cos(np.radians(ang)), q * np.sin(np.radians(ang))])
        m.tubo("atlas", [a, a + v * L_ * .35, a + v * L_ * .7, a + v * L_], [.0024, .0036, .0044, .0014], lados=6, achata=.8, cor=c)
    ajusta(m, .13, .035, .035).exportar()


def batata_inteira():
    m = comida("batata_inteira", alcance=.03, sombra=.5)
    P, F = bola(.036, .0265, .0285, 16, 7)
    P = np.array(P); u = P / np.linalg.norm(P, axis=1, keepdims=True)
    inch = 1 + .045 * np.sin(3 * u[:, 0] + 2) + .04 * np.sin(4 * u[:, 2] + 1.0 + 2 * u[:, 0]) + .03 * np.cos(5 * u[:, 1])
    P = P * inch[:, None]
    P[:, 1] = np.maximum(P[:, 1], -.0235)
    cor = lambda L: mistura("#96602C", "#BE8646", suave(-.02, .02, L[:, 1])) * (1 + .05 * np.sin(L[:, :1] * 400) * np.cos(L[:, 2:] * 380))
    p = m.malha("atlas", P, F, lim=180, cor=cor)
    from mathutils.bvhtree import BVHTree
    arv = BVHTree.FromPolygons([tuple(v) for v in p["P"]], p["F"].tolist())
    for v in ((.35, .8, .35), (-.6, .7, .1), (.0, .75, -.6), (.8, .45, -.2), (-.35, .5, .8), (.5, .3, .8), (-.9, .2, .5)):   # olhinhos
        v = np.array(v) / np.linalg.norm(v)
        q, nn, *_ = arv.ray_cast(tuple(v * .1), tuple(-v))
        P2, F2 = bola(.0040, .0008, .0021, 7, 1)
        m.malha("atlas", P2, F2, np.array(q), rot=alinha(np.array(nn), v[0] * 5), cor="#6B3F1C", lim=180, faz_sombra=False)
    ajusta(m, .075, .055, .06).exportar()


def abobora_pedaco():
    m = comida("abobora_pedaco", alcance=.03, sombra=.45)
    n = 13
    t = np.linspace(np.radians(196), np.radians(344), n)       # casca pro fundo (−Z), miolo pra frente
    r = .050 + .0022 * np.abs(np.sin((t - t[0]) / (t[-1] - t[0]) * 4 * np.pi))
    fora = np.stack([r * np.cos(t), r * np.sin(t)], 1)
    dent = np.stack([.026 * np.cos(t[::2]), .026 * np.sin(t[::2]) + .012], 1)[::-1]
    h = .046
    # corte em pé com a casca curva: gomo mais alto no fundo do que na ponta do miolo
    sec = []
    for y, k in ((0, .90), (.004, .955), (.016, 1.0), (.030, 1.0), (.042, .955), (h, .90)):
        sec.append(np.concatenate([np.c_[fora[:, 0] * k, np.full(n, y), fora[:, 1] * k], np.c_[dent[:, 0], np.full(len(dent), y), dent[:, 1]]]))
    N = len(sec[0])
    P = np.concatenate(sec)
    F = [(a * N + i, a * N + (i + 1) % N, (a + 1) * N + (i + 1) % N, (a + 1) * N + i) for a in range(5) for i in range(N)]
    # tampas em tiras (contorno côncavo)
    liga = [(i, i + 1) for i in range(n - 1)]
    def tampa(o, inv):
        fs = []
        for i, i2 in liga:
            a, b = n + len(dent) - 1 - i // 2, n + len(dent) - 1 - i2 // 2
            f = (o + i, o + i2, o + b, o + a) if a != b else (o + i, o + i2, o + a)
            fs.append(f if inv else f[::-1])
        return fs
    F += tampa(0, False) + tampa(5 * N, True)
    F = [f[::-1] for f in F]
    p = m.malha("atlas", P, F, lim=50)
    C = np.zeros((len(p["F"]), 3, 3))
    for k, f in enumerate(p["F"]):
        ii = [i % N for i in f]
        casca = all(i < n for i in ii)
        miolo = all(i >= n for i in ii)
        plano = len({i // N for i in f}) == 1
        for c, i in enumerate(ii):
            if casca:
                C[k, c] = linear("#2C5E2E") * (1.35 if i % 3 == 0 else 1)
            elif plano:
                C[k, c] = linear("#E88A1C") if i >= n else linear("#D86A0E")
            else:
                C[k, c] = linear("#B8500A") if miolo else linear("#D86A0E")
    p["cor"] = lambda L: PorFace(C)
    # filete claro entre casca e polpa, e sementes no miolo
    for y, s in ((h, 1),):
        a = [np.array([x * .90, y + .0006, z * .90]) for x, z in fora]
        b = [np.array([x * .82, y + .0006, z * .82]) for x, z in fora]
        m.malha("atlas", a + b, [(i, n + i, n + i + 1, i + 1) for i in range(n - 1)], cor="#A8B04A", faz_sombra=False)
    for x, y, z, g in ((-.008, .030, -.0100, 20), (.007, .020, -.0110, -30), (.000, .040, -.0110, 60), (-.002, .012, -.0110, 100)):
        P2, F2 = bola(.0062, .0040, .0022, 6, 2)
        m.malha("atlas", P2, F2, (x, y, z), rot=(0, 0, g), cor="#EFDDB0", lim=180)
    ajusta(m, .09, .05, .07).exportar()


def frango_cozido():
    m = comida("frango_cozido", alcance=.025, sombra=.45)
    # coxinha da asa cozida: carne clara, osso aparecendo
    perfil = [(0, 0), (.0085, .0010), (.0150, .0060), (.0182, .0160), (.0172, .0270), (.0130, .0390), (.0090, .0500), (.0074, .0560), (.0062, .0580)]
    R = giro(0, 28, 0) @ giro(0, 0, -90) @ giro(0, 40, 0)
    pos = np.array([-.036, .017, .018])
    ond = lambda L: L[:, 1]
    p = m.torno("atlas", perfil, lados=14, lim=180, cor=lambda L: mistura("#CF9250", "#A8632A", suave(.030, .056, L[:, 1])) * (1 + .07 * np.sin(L[:, :1] * 420 + L[:, 1:2] * 300)))
    p["P"] = (p["L"] * [1.0, 1, .98]) @ R.T + pos
    def solta(q):
        q["P"] = q["P"] @ R.T + pos
    solta(m.torno("atlas", [(.0062, .0570), (.0046, .0600), (.0042, .0720)], lados=8, cor="#E8D8B8", lim=180))
    for s in (-1, 1):
        P, F = bola(.0062, .0062, .0056, 7, 3)
        solta(m.malha("atlas", P, F, (s * .0040, .0750, 0), cor="#EFE2C6", lim=180))
    # lasca desfiada do lado
    for (x, z, g, l, c) in ((.014, .022, 20, .020, "#C98C4C"), (.020, .016, 34, .017, "#DEB078"), (.012, .0285, 8, .016, "#B5763A")):
        P, F = bola(l / 2, .0062, .0050, 7, 3)
        P = np.array(P); P[:, 1] = np.maximum(P[:, 1], -.0035)
        m.malha("atlas", P, F, (x, .0045, z), rot=(0, g, 0), cor=c, lim=180)
    ajusta(m, .08, .035, .06).exportar()


def macarrao_punhado():
    m = comida("macarrao_punhado", alcance=.018, sombra=.55)
    # parafusos: estrela de três pás torcida ao longo do comprimento
    ns = 9
    for x, y, z, g, sobe, l, c in ((-.018, .0075, .016, 18, 0, .042, "#D9A23C"), (.017, .0075, .017, -32, 0, .040, "#E3B14E"), (-.020, .0075, -.012, -38, 0, .040, "#E3B14E"),
                                   (.015, .0075, -.014, 28, 0, .042, "#D9A23C"), (.000, .0185, .003, 80, 6, .044, "#EBBF62"), (-.012, .0215, -.002, 12, -8, .040, "#E3B14E"), (.016, .0215, .002, -20, 7, .036, "#EBBF62")):
        sec = []
        for k in range(ns):
            u, a0 = k / (ns - 1), k * 1.05
            f = 1 if 0 < k < ns - 1 else .8
            sec.append([(l * (u - .5), f * q * np.cos(a0 + h * np.pi / 3), f * q * np.sin(a0 + h * np.pi / 3)) for h, q in enumerate((.0088, .0038) * 3)])
        cor = lambda L, c=c: linear(c) * np.interp(np.hypot(L[:, 1], L[:, 2]), [.004, .0085], [.55, 1.12])[:, None]
        m.loft("atlas", sec, pos=(x, y, z), rot=(0, g, sobe), cor=cor, lim=75)
    ajusta(m, .08, .035, .07).exportar()


def cheiro_verde():
    m = comida("cheiro_verde", alcance=.02, sombra=.45)
    r = np.random.default_rng(6)
    # cebolinha picada: canudinhos de miolo claro
    for x, z, g, y, l in ((-.022, .014, 15, .004, .022), (-.012, .021, -25, .004, .018), (.012, .019, 35, .004, .020), (.024, .010, -60, .004, .016), (-.004, .012, 70, .0105, .018), (.010, .008, 10, .0115, .017)):
        R = giro(0, g, 0) @ giro(0, 0, -90)
        p = np.array([x, y, z]) - R @ [0, l / 2, 0]
        torno_em(m, "atlas", [(.0026, .0005), (.0040, 0), (.0040, l), (.0026, l - .0005)], p, R, lados=7, cor=["#3F7A2C", "#5A9436", "#2F6826"][r.integers(3)], lim=60)
        for e in (0, 1):
            c = p + R @ [0, l * e, 0]
            torno_em(m, "atlas", [(.0028, .0002), (0, .0002)] if e else [(0, -.0002), (.0028, -.0002)], c, R, lados=7, cor="#BFD48A", faz_sombra=False)
    # salsinha: folhas de três pontas em raminho
    j = Junta()
    for x, y, z, rx, ry, s, c in ((-.016, .013, -.009, -12, 40, .0195, "#357A2C"), (.006, .017, -.013, -16, -10, .021, "#478C38"), (.022, .012, -.010, -8, -70, .018, "#357A2C"), (-.002, .0215, .000, 14, 160, .0165, "#4F9238")):
        P, C = [(0, .0030, 0)], [linear(c) * 1.35]
        nn = 18
        for i in range(nn):
            t = 2 * np.pi * i / nn
            lobo = .62 + .38 * np.cos(3 * t) ; dente = 1.0 if i % 2 == 0 else .80
            P.append((s * lobo * dente * np.sin(t), .0018 * np.cos(6 * t), s * lobo * dente * np.cos(t)))
            C.append(linear(c) * (1.0 if i % 2 else 1.18))
        j.poe(P, [(0, 1 + i, 1 + (i + 1) % nn) for i in range(nn)], np.array(C), (x, y, z), giro(rx, ry, 0), dois_lados=True)
    j.solta(m, lim=60)
    for a, b in (((-.016, .013, -.009), (-.004, .006, .004)), ((.006, .017, -.013), (.000, .006, .003)), ((.022, .012, -.010), (.004, .005, .004))):
        m.tubo("atlas", [a, b], .0015, lados=5, cor="#2F6826")
    ajusta(m, .07, .03, .06).exportar()


# --- utensílios --------------------------------------------------------------------------------
def colher_pau():
    """Concha no pivô; o cabo sobe a 60° pro lado de quem cozinha (+Z)."""
    _colher(Modelo("colher_pau", LOJA + "colher_pau.glb", {"madeira": ("#D29A5E", 0.0, .55, "madeira_fina")}, alcance=.05, chao=False)).exportar()


def _colher(m):
    L = .30
    inc = np.radians(60)
    v, w = np.array([0, np.sin(inc), np.cos(inc)]), np.array([0, np.cos(inc), -np.sin(inc)])   # ao longo do cabo; normal da concha (pra trás)
    # concha: seção oval ao longo do cabo, funda na face de cima
    sec, C = [], []
    t = np.arange(14) * 2 * np.pi / 14
    for s, a, e in ((.000, .006, .0035), (.004, .0145, .0055), (.013, .0228, .0075), (.028, .0262, .0085), (.044, .0230, .0080), (.057, .0145, .0072), (.068, .0092, .0070), (.080, .0075, .0072)):
        funda = .0 if s in (.000, .068, .080) else 1.0
        h = np.where(np.sin(t) > .01, funda * (.55 - 1.0 * suave(0, .55, 1 - abs(np.cos(t)))) + (1 - funda) * np.sin(t), np.sin(t))
        sec.append([v * s + np.array([1, 0, 0]) * a * np.cos(k) + w * e * f for k, f in zip(t, h)])
        C += [.55 if funda and np.sin(k) > .5 else 1.0 for k in t]      # o cavado, mais escuro
    for s, a in ((.14, .0072), (.21, .0078), (.265, .0090), (.288, .0095), (.297, .0078), (.300, .004)):
        sec.append([v * s + np.array([1, 0, 0]) * a * np.cos(t) + w * a * .9 * np.sin(t) for t in np.arange(14) * 2 * np.pi / 14])
        C += [1.0] * 14
    y0 = min(p[1] for p in sec[0] + sec[1] + sec[2])
    ds = np.array([0, -y0, 0])
    m.loft("madeira", [[p + ds for p in s] for s in sec], lim=60, veio="y", cor=lambda L: np.repeat(np.array(C)[:, None], 3, 1))
    m.tubo("atlas", [v * .268 + ds, v * .284 + ds], .0104, lados=12, cor=TOMATE, lim=40)     # anel pintado
    return m


def concha_sopa():
    """Concha no pivô, boca pra cima; o cabo sobe e cai pra trás (−Z), com gancho na ponta."""
    m = Modelo("concha_sopa", LOJA + "concha_sopa.glb", {"metal": ("#CBD3D8", .5, .28, None)}, alcance=.06, chao=False)
    m.torno("metal", [(0, 0), (.018, .0025), (.033, .012), (.0405, .026), (.0425, .036), (.0415, .0385), (.0392, .0365), (.0370, .026), (.0300, .0145), (.0160, .0060), (0, .0040)], lados=22, lim=60)
    cabo = curva([(0, .030, -.0395), (0, .046, -.047), (0, .235, -.088), (0, .272, -.096), (0, .283, -.118), (0, .262, -.124)], .018, 4)
    m.tubo("metal", cabo, .0062, lados=8, achata=.7)
    t = np.array([(0, .125, -.0641), (0, .215, -.0836)])
    m.tubo("atlas", [t[0], t[0] * .97 + t[1] * .03, t[0] * .5 + t[1] * .5, t[0] * .03 + t[1] * .97, t[1]], [.0060, .0095, .0112, .0100, .0060], lados=10, cor=TOMATE)
    m.exportar()


def saleiro():
    m = Modelo("saleiro", LOJA + "saleiro.glb", {"metal": ("#D3DADE", .5, .25, None)}, alcance=.05)
    n = 10
    m.torno("atlas", [(0, 0), (.0195, 0), (.0225, .003), (.0218, .010)], lados=n, cor="#7FA9B2", lim=30)
    m.torno("atlas", [(.0218, .010), (.0196, .040)], lados=n, cor="#EFE8DC", lim=30)          # sal
    m.torno("atlas", [(.0196, .040), (.0178, .060), (.0165, .063)], lados=n, cor="#8FB9C0", lim=30)     # vidro
    m.torno("metal", [(.0165, .060), (.0190, .0605), (.0196, .063), (.0196, .073), (.0180, .0815), (.0125, .0875), (.0060, .0897), (0, .090)], lados=18, lim=40)
    m.torno("atlas", [(.0199, .0645), (.0199, .0685)], lados=18, cor=TOMATE)
    for r, k in ((0, 1), (.0085, 6)):
        for i in range(k):
            a = i * 2 * np.pi / max(k, 1)
            y = .0901 if r == 0 else .0888
            torno_em(m, "atlas", [(.0017, 0), (0, .0002)], (r * np.cos(a), y, r * np.sin(a)), alinha([np.cos(a) * r * 28, 1, np.sin(a) * r * 28]), lados=6, cor="#3A3634", faz_sombra=False)
    m.exportar()


def frigideira_grande():
    m = Modelo("frigideira_grande", LOJA + "frigideira_grande.glb",
               {"placa": ("#4A4C52", .4, .36, None), "metal": ("#CBD3D8", .55, .3, None)}, alcance=.10, sombra=.42)
    n = 40
    m.torno("placa", [(0, .0), (.128, .0), (.134, .002), (.158, .034), (.1665, .0455), (.170, .0478), (.1695, .050), (.1665, .0500), (.1625, .0465), (.1535, .034), (.1375, .0155), (.1300, .0122), (.10, .012), (0, .012)], lados=n, lim=50)
    # suporte de inox com rebites e cabo gordinho tomate com furo de pendurar
    m.loft("metal", [[(x * w, y + a * .5 * h, z) for x, a in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for z, y, w, h in ((.150, .0330, .030, .012), (.172, .0400, .024, .012), (.205, .0480, .0145, .012), (.232, .0535, .0125, .012))], lim=30)
    for s in (-1, 1):
        m.torno("metal", [(.0062, 0), (.0050, .0024), (0, .0034)], (s * .016, .0330, .1500), rot=(-62, 0, 0), lados=8, lim=180)
    sec = []
    for z, y, w, h in ((.214, .0500, .0120, .0110), (.2165, .0506, .0160, .0145), (.232, .0540, .0178, .0160), (.275, .0625, .0168, .0150), (.320, .0700, .0182, .0155), (.350, .0735, .0190, .0150), (.366, .0748, .0150, .0120), (.3705, .0750, .0085, .0075)):
        sec.append([(w * np.cos(t), y + h * .78 * np.sin(t), z) for t in np.arange(12) * 2 * np.pi / 12])
    m.loft("atlas", sec, cor=TOMATE, lim=60)
    m.torno("atlas", [(.0062, 0), (.0, .0003)], (0, .0862, .346), lados=10, rot=(6, 0, 0), cor="#4A2418", faz_sombra=False)
    m.torno("metal", [(.0085, -.0008), (.0078, .0010), (.0062, .0010)], (0, .0862, .346), lados=12, rot=(6, 0, 0), faz_sombra=False)
    m.exportar()


def panela_funda():
    m = Modelo("panela_funda", LOJA + "panela_funda.glb",
               {"esmalte": (TOMATE, 0.0, .28, None), "puxador": CROMADO}, alcance=.16, sombra=.46)
    n = 30
    m.torno("esmalte", [(0, .003), (.152, .003), (.157, 0), (.1665, .003), (.1725, .016), (.1755, .060), (.1765, .182)], lados=n, lim=50)
    m.torno("puxador", [(.1755, .182), (.1798, .185), (.1790, .1975), (.1745, .200), (.1695, .192)], lados=n, lim=60)     # aro
    m.torno("atlas", [(.1695, .193), (.1688, .16), (.1685, .11), (.1680, .060), (.1640, .032), (.152, .0205), (.142, .020), (0, .020)], lados=n, lim=60, cor=lambda L: mistura("#A8936C", "#DCCAA6", suave(.02, .19, L[:, 1])))   # esmalte claro por dentro
    m.torno("atlas", [(.1772, .066), (.1782, .068), (.1786, .078), (.1776, .080)], lados=n, cor=CREME, lim=60)         # friso
    for s in (-1, 1):
        m.tubo("puxador", curva([(s * .172, .150, -.044), (s * .208, .156, -.044), (s * .213, .157, .0), (s * .208, .156, .044), (s * .172, .150, .044)], .022, 2), .0085, lados=7)
        for z in (-.044, .044):
            m.torno("puxador", [(.017, 0), (.012, .007)], (s * .1755, .150, z), lados=10, rot=(0, 0, -90 * s), lim=60)
        m.tubo("atlas", [(s * .2125, .1568, -.026), (s * .2125, .1568, -.022), (s * .2125, .1568, .022), (s * .2125, .1568, .026)], [.0095, .0125, .0125, .0095], lados=8, cor="#4A3428")
    m.exportar()


# --- o Fogão do chef ---------------------------------------------------------------------------
def botao_leve(m, x, y, z, r, rot, incl):
    """O botão de gás da cozinha.py com menos faces."""
    R = giro(90 - incl, 0, 0)
    G = R @ giro(0, rot, 0)
    p = np.array([x, y, z])
    torno_em(m, "puxador", [(r * 1.34, 0), (r * 1.28, .008), (r * .9, .009)], p, R, lados=14, lim=50)
    torno_em(m, "botao", [(r, .007), (r * .92, .027), (r * .80, .031), (0, .031)], p, R, lados=12, lim=50)
    m.caixa("botao", (r * .52, .016, r * 1.7), p + R @ [0, .036, 0], ch=.004, seg=1, rot=G, fora=("y-",))
    m.caixa("atlas", (r * .14, .003, r * .7), p + G @ np.array([0, .0445, -r * .42]), ch=0, rot=G, cor="#FFF6E8", fora=("y-",))


def estacao_chef():
    m = Modelo("estacao_chef", COZ + "estacao_chef.glb", {
        "pintura": ("#7FA287", 0.0, .36, None), "detalhe": (CREME, 0.0, .45, None), "puxador": CROMADO, "metal": INOX, "botao": (TOMATE, 0.0, .4, None),
        "ferro": ("#3B3A3C", .25, .6, None), "visor": ("#3A2C24", .1, .12, None), "madeira": (MADEIRA_CLARA, 0.0, .55, "madeira_media")})
    W, H = 1.20, .78
    zt, zf = -.35, .305              # fundo e frente do corpo
    for x in (-.52, .52):
        for z in (-.27, .24):
            m.torno("atlas", [(.031, 0), (.030, .015), (.021, .019)], (x, 0, z), lados=10, cor="#34302E", lim=50)
            m.cilindro("metal", .021, .070, (x, .017, z), lados=8, ch=0, tampas=(False, False))
    m.caixa("atlas", (W - .10, .05, .56), base=(0, .055, -.03), ch=.004, seg=1, cor="#4A4644", fora=("y+",))       # rodapé recuado
    m.caixa("pintura", (W - .02, .56, zf - zt), base=(0, .085, (zf + zt) / 2), ch=.016, malha=.45, fora=("y+",))
    # friso tomate, painel de inox inclinado e tampo com beiço
    m.caixa("atlas", (W - .004, .014, .012), (0, .632, zf + .008), ch=.003, seg=1, cor=TOMATE, fora=("z-",))
    m.perfil("metal", [(zt, .640), (zf + .012, .640), (zf + .024, .652), (zf + .006, .742), (zt, .742)], W - .008, ch=.005, seg=1, malha=.34)
    m.prisma("metal", contorno(W, .70, .026, 3), .042, (0, H - .042, 0), ch=.008, malha=.55)
    # --- boca grande: prato de esmalte escuro com aro, queimador de duas coroas e grade de ferro
    bx, bz = -.33, 0.0
    m.torno("puxador", [(.246, H - .001), (.243, H + .0045), (.236, H + .0055), (.231, H + .0015)], (bx, 0, bz), lados=26, lim=60)
    m.torno("atlas", [(.233, H + .0035), (.200, H + .0008), (.10, H + .0008), (0, H + .0008)], (bx, 0, bz), lados=26, cor="#565355", lim=60)
    m.torno("metal", [(.112, H + .0005), (.110, H + .006), (.092, H + .007), (.088, H + .0008)], (bx, 0, bz), lados=22, lim=50)
    m.torno("ferro", [(.106, H + .006), (.105, H + .0115), (.099, H + .0125), (.096, H + .006)], (bx, 0, bz), lados=22, lim=50)
    m.torno("metal", [(.052, H + .0005), (.050, H + .007), (.0, H + .007)], (bx, 0, bz), lados=16, lim=40)
    m.torno("ferro", [(.043, H + .006), (.042, H + .012), (.037, H + .0135), (0, H + .014)], (bx, 0, bz), lados=16, lim=50)
    m.torno("puxador", [(.012, H + .0138), (.010, H + .0155), (0, H + .016)], (bx, 0, bz), lados=10, lim=60)
    for k in range(14):          # furinhos de chama
        a = (k + .5) * np.pi / 7
        m.caixa("atlas", (.003, .0035, .007), (bx + .1062 * np.cos(a), H + .0085, bz + .1062 * np.sin(a)), ch=0, rot=(0, -np.degrees(a), 0), cor="#F2B33D" if k % 5 == 0 else "#8A8580", fora=("x-", "y-", "z+", "z-"))
    m.tubo("ferro", [(bx + .170 * np.cos(a), H + .0105, bz + .170 * np.sin(a)) for a in np.arange(26) * np.pi / 13], .0085, lados=5, fechado=True)
    for k in range(6):
        a = k * np.pi / 3 + np.pi / 6
        c, s = np.cos(a), np.sin(a)
        m.caixa("ferro", (.150, .0125, .0125), (bx + .135 * c, H + .01375, bz + .135 * s), ch=.003, seg=1, rot=(0, -np.degrees(a), 0), topo=(.97, .72), fora=("y-",))
        m.caixa("ferro", (.020, .012, .020), (bx + .206 * c, H + .0065, bz + .206 * s), ch=0, rot=(0, -np.degrees(a), 0), fora=("y-",))
    m.vazio("boca", (bx, H + .020, bz))
    # --- tábua embutida: rebaixo escuro em volta e madeira clara rente ao tampo
    tx = .27
    m.moldura("puxador", (.608, .628), (.574, .594), .004, (tx, H - .001, 0), ch=0)
    m.caixa("atlas", (.576, .001, .596), (tx, H + .0004, 0), ch=0, cor="#3A2A20", fora=("y-", "x+", "x-", "z+", "z-"))
    n = 4
    lz = .58 / n
    for k in range(n):           # quatro réguas coladas, tons vizinhos
        z = -.29 + lz * (k + .5)
        m.caixa("madeira", (.56, .020, lz - .0010), (tx, H + .005 - .010, z), ch=.0022, seg=1, tom=[1, .84, .95, .78][k], fora=("y-",))
    m.vazio("area_prato", (tx, H + .005, 0))
    # --- encosto baixo com friso e medalhão do chef
    m.perfil("pintura", [(zt, H - .02), (zt + .034, H - .02), (zt + .034, H + .092), (zt + .028, H + .100), (zt, H + .100)], W, ch=.006, seg=1, malha=.34)
    m.perfil("metal", [(zt, H + .098), (zt + .042, H + .098), (zt + .048, H + .104), (zt + .048, H + .114), (zt + .042, H + .120), (zt, H + .120)], W, ch=.003, seg=1)
    m.caixa("atlas", (W - .05, .010, .004), (0, H + .016, zt + .0345), ch=0, cor=TOMATE, fora=("z-",))
    zc = zt + .034
    m.prisma("detalhe", elipse(.17, .070, 18), .007, (0, H + .058, zc), eixo="z", ch=.002, seg=1)
    # chapéu de chef em relevo
    for x, y, r in ((-.017, .066, .0125), (.017, .066, .0125), (0, .072, .0155)):
        m.cilindro("atlas", r, .004, (x, H + y, zc + .005), eixo="z", lados=12, ch=0, cor=TOMATE, tampas=(False, True))
    m.caixa("atlas", (.036, .022, .005), (0, H + .050, zc + .0080), ch=.002, seg=1, cor=TOMATE, fora=("z-",))
    m.caixa("atlas", (.036, .0030, .002), (0, H + .0455, zc + .0110), ch=0, cor="#FFF6E8", fora=("z-",))
    # --- frente: forno à esquerda, armário à direita
    fx, fw = -.235, .66
    m.moldura("detalhe", (fw, .46), (.46, .235), .026, (fx, .360, zf), eixo="z", ch=.008, seg=1, malha=.3, desloca=(0, .018))
    m.caixa("visor", (.48, .255, .006), (fx, .342, zf + .009), ch=0, fora=("z-",))
    m.moldura("metal", (.484, .259), (.448, .223), .006, (fx, .342, zf + .023), eixo="z", ch=0)
    for y in (.300, .385):
        m.caixa("atlas", (.45, .006, .002), (fx, y, zf + .0130), ch=0, cor="#8A7462", fora=("z-",))
    puxador_barra(m, (fx - .27, .545, zf + .026), (fx + .27, .545, zf + .026), sai=.040, r=.0125)
    ax, aw = .345, .43
    m.caixa("pintura", (aw, .46, .020), (ax, .360, zf + .010), ch=.007, malha=.3, fora=("z-",))
    m.moldura("pintura", (aw - .05, .41), (aw - .11, .35), .006, (ax, .360, zf + .019), eixo="z", ch=.0, tom=1.06)
    puxador_barra(m, (ax - .13, .545, zf + .020), (ax + .13, .545, zf + .020), sai=.040, r=.0125)
    # pano de prato xadrez pendurado no puxador do armário
    pano(m, ax - .02, .545, zf + .060, .15, .21)
    # --- cinco botões
    inc = np.degrees(np.arctan2(.018, .090))
    for i, x in enumerate((-.46, -.33, -.20, .16, .30)):
        botao_leve(m, x, .697, zf + .0155, .027, [0, 40, -30, 0, 60][i], -inc)
    for i, x in enumerate((-.395, -.265)):
        m.cilindro("atlas", .005, .003, (x, .697, zf + .0150), lados=8, ch=0, eixo="z", cor="#F2B33D", tampas=(False, True))
    # visor do termômetro do lado dos botões
    m.cilindro("puxador", .030, .010, (.46, .697, zf + .0125), lados=16, ch=.003, seg=1, rot=(90 + inc, 0, 0), tampas=(False, True))
    m.cilindro("atlas", .024, .0015, (.46, .697, zf + .0225), lados=16, ch=0, rot=(90 + inc, 0, 0), cor="#FFF6E8", tampas=(False, True))
    m.caixa("atlas", (.003, .018, .002), (.4635, .7005, zf + .0245), ch=0, rot=(inc, 0, -35), cor=TOMATE, fora=("z-",))
    m.vazio("ponto_uso", (0, 0, .75))
    m.exportar("pesos")


def pano(m, x, y, z, w, h):
    """Pano dobrado por cima da barra, com listras tomate e barra ondulada."""
    r = .0165
    nu, nv = 5, 9
    vs = [0, .10, .16, .26, .50, .62, .68, .80, .86, 1.0]
    def fn(u, v):
        i = int(round(v * nv)); s = vs[i]
        dob = .0035 * np.sin(u * 3 * np.pi) * suave(0, .5, s)
        if i == 0:
            return (x + (u - .5) * w * .94, y + .004, z - r)
        if i == 1:
            return (x + (u - .5) * w * .94, y + r, z)
        return (x + (u - .5) * w * (.94 + .06 * s), y + .006 - h * (s - .16) / .84 * (1 + .015 * np.sin(u * 5)), z + r + dob)
    p = m.grade("atlas", lambda u, v: fn(u, 1 - v), nu, nv, lim=70)
    C = []
    for f in p["F"]:
        j = nv - 1 - min(i // (nu + 1) for i in f)
        C.append(np.tile(linear(TOMATE if j in (5, 7) else "#FFF6E8"), (3, 1)))
    C = np.array(C)
    p["cor"] = lambda L: PorFace(C)
    p = m.grade("atlas", lambda u, v: np.array(fn(u, v)) - [0, 0, .001], nu, nv, lim=70, cor="#E8D9C2")


TODOS = [estacao_chef, panela_funda, frigideira_grande, prato_raso, tigela_sopa, tilapia_cru, tilapia_pronto, tilapia_queimado,
         bacon_tira_cru, bacon_tira_pronto, bacon_tira_queimado, arroz_monte, feijao_monte, bife_cru, bife_pronto, bife_queimado, salada_monte,
         farofa_monte, ovo_frito, limao_metade, cesta_papel, cenoura_inteira, batata_inteira, abobora_pedaco, frango_cozido, macarrao_punhado,
         cheiro_verde, tigela_asinhas, colher_pau, concha_sopa, saleiro]
if __name__ == "__main__":
    for f in TODOS:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
