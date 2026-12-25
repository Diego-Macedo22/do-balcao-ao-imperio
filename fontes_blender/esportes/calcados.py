"""Calçados da loja de esportes: um pé só, bico em +Z, sola no y=0 (0,11 x 0,11 x 0,27). Ver ESPORTES.md.
Uso: python3 fontes_blender/esportes/calcados.py [ids...]

Tudo sai de uma fôrma: contorno da pegada -> sola em anéis -> cabedal que sobe até a boca. O que muda de um pra outro é
a fôrma (largura, bico, altura do cano), a sola e os recortes da segunda cor."""
import sys
import numpy as np
from roupas import Peca, Pano, fita, remendo, poli, atlas, PINT, DET, ESC, CREME, ACO, ESCURO
from base import contorno

GELO, BORRACHA, CARAMELO, GRAFITE = "#EFE7D8", "#2E2C2B", "#B8763A", "#4A4C52"
lisa = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


class Forma:
    """Pegada + boca. larg: [(z, meia largura)] do calcanhar ao bico; bico: expoente (menor = mais afilado);
    boca: (z do centro, meia largura, meio comprimento); alt: altura da boca (frente, lado, costas); peito: altura do bico; cano: quanto a boca sobe reto."""
    def __init__(self, sola, n=18, larg=((-.13, .034), (-.08, .037), (-.02, .038), (.05, .048), (.09, .046), (.13, .036)), bico=2.6, salto=2.8,
                 boca=(-.066, .029, .050), alt=(.098, .080, .094), peito=.060, incha=.004, meio=.040, puxa=.42, comp=.133, cano=0.0):
        self.sola, self.n, self.larg, self.bico, self.salto = sola, n, larg, bico, salto
        self.boca, self.alt, self.peito, self.incha, self.meio, self.puxa, self.comp, self.cano = boca, alt, peito, incha, meio, puxa, comp, cano
        self.t = np.arange(n) * 2 * np.pi / n  # 0 = ponta do bico, andando pro +X

    def pegada(self, fora=0.0, t=None):
        """Contorno da pegada (x, z), com a curvinha de pé direito; fora: quanto sai da linha."""
        zs, ws = zip(*self.larg)
        P = []
        for a in self.t if t is None else t:
            c, s = np.cos(a), np.sin(a)
            p = self.bico if c > 0 else self.salto
            z = np.sign(c) * abs(c) ** (2 / p if c < 0 else .95)
            w = (1 - abs(z) ** p) ** (1 / p) if abs(z) < 1 else 0
            zz = z * (self.comp + fora)
            x = np.sign(s) * w * (np.interp(zz, zs, ws) + fora)
            P.append((x - .006 * lisa(.02, .13, zz) + .003 * np.cos(zz * 18), zz))
        return np.array(P)

    def cabedal(self, k):
        """Anel k (0 = junto da sola, 1 = boca): curva de Bézier que sobe reto da sola e deita até a boca."""
        B = self.pegada(-.003)
        zc, bw, bl = self.boca
        hf, hs, hb = self.alt
        S = []
        for a, (x, z) in zip(self.t, B):
            c, s = np.cos(a), np.sin(a)
            f = lisa(-.05, .10, z)  # 0 no calcanhar, 1 no bico
            fi = a if a <= np.pi else a - 2 * np.pi
            v = np.arctan2(x, z - zc)
            fi = .62 * fi + .38 * (v + 2 * np.pi * np.round((fi - v) / (2 * np.pi)))
            C = np.array([bw * np.sin(fi), (hf - hs) * max(np.cos(fi), 0) ** 1.5 + (hb - hs) * max(-np.cos(fi), 0) ** 2 + hs, zc + bl * np.cos(fi)])
            y0 = self.sola(z) - .004
            P0 = np.array([x, y0, z])
            n = np.array([x, 0, z - np.clip(z, -.08, .06)]); n /= np.linalg.norm(n) + 1e-9
            P1 = P0 + n * self.incha * (1 + f) + [0, (self.meio if f < 1 else 0) * (1 - f) + f * (self.peito - y0) * .95, 0]
            P2 = np.array([C[0] + (x - C[0]) * (.30 + .30 * f), C[1] - .030 * (1 - f) - .022 * f - self.cano, C[2] + (z - C[2]) * (.15 + self.puxa * f)])
            u = 1 - k
            S.append(u ** 3 * P0 + 3 * u * u * k * P1 + 3 * u * k * k * P2 + k ** 3 * C)
        return S


def monta_cabedal(m, f, niveis=(0, .17, .42, .72, 1), pinta=None, cortes=(), forro=ESC, gola=DET, fofo=.003, miolo=None):
    """Cabedal, debrum da boca e o buraco escuro por dentro, numa malha só."""
    p = Pano()
    S = [f.cabedal(k) for k in niveis]
    A = np.array(S[-1])
    c = A.mean(0)
    dentro = c + (A - c) * [.78, 1, .84] + [0, fofo, 0]
    fundo = c + (A - c) * [.72, .3, .80] - [0, .034, 0]
    nf = len(S) - 1
    p.aneis(S + [dentro, fundo], [PINT] * nf + [gola, miolo or forro], (None, miolo or forro))
    p.solta(m, lim=66, cortes=cortes, pinta=pinta)


def monta_sola(m, f, base, topo, camadas, lim=44):
    """Sola em anéis. camadas: [(quanto sai da pegada, mistura entre base(z) e topo(z), cor da faixa que começa aqui)]."""
    p = Pano()
    S, tags = [], []
    for fora, k, cor in camadas:
        S.append([(x, base(z) + (topo(z) - base(z)) * k, z) for x, z in f.pegada(fora)])
        tags.append(atlas(cor) if isinstance(cor, str) else cor)
    p.aneis(S, tags[:-1], (tags[0], None))
    p.solta(m, lim=lim, alvo=False)


def lingua(m, f, alt=.018, larg=.030, tag=("detalhe", None, 1.0), deita=.006, grossa=.007):
    """Ponta da língua saindo da boca, na frente do tornozelo."""
    zc, bw, bl = f.boca
    y, z = f.alt[0], zc + bl * .86
    m.grade(tag[0], lambda u, v: ((u - .5) * larg * (1 + .12 * v - .5 * max(v - .8, 0)), y - .012 + (alt + .012) * v - .004 * abs(u * 2 - 1) ** 2, z + .002 - deita * v - .006 * abs(u * 2 - 1) ** 2),
            2, 2, esp=grossa, lim=60, cor=tag[1], tom=tag[2])


def cadarco(m, zs, larg=.034, cor=GELO, esp=.0075, x0=0.0, alt=.0045):
    """Passadas de cadarço, uma por ilhó, um tiquinho cruzadas."""
    for i, z in enumerate(zs):
        d = .0022 * (1 if i % 2 else -1)
        w = larg * (1 + .10 * i) / 2
        fita(m, "atlas", [(x0 - w, z - d), (x0, z), (x0 + w, z + d)], esp, (0, 1, 0), alt=alt, borda=.0005, cor=cor)


def cinta(m, comp, z, larg, y0=.036, a0=24, a1=156, n=8, torce=.010, **kw):
    """Tira que abraça o peito do pé de um lado ao outro da sola."""
    def p(u, v):
        a = np.radians(a0 + (a1 - a0) * u)
        o = np.array([np.cos(a), np.sin(a), 0])
        q, _ = m.toca(np.array([0, y0, z + (v - .5) * larg + torce * np.cos(a)]) + o * .2, -o)
        return q + o * (.004 if 0 < u < 1 else -.004)
    m.grade(comp, lambda u, v: p(u, 1 - v), n, 1, esp=.005, lim=60, **kw)


def garra(m, comp, angs, y, larg, f, alt=.005, afina=1.0, zc=None, **kw):
    """Placa que abraça o cabedal na horizontal (tira do tornozelo, copo do calcanhar, reforço lateral).
    angs: graus em volta da boca (0 = frente, + = direita); y(ang): altura; afina: largura em cima / embaixo do ângulo."""
    zc = f.boca[0] if zc is None else zc
    g = np.radians(angs)
    P = []
    for h, e in ((-.5, 0), (-.42, 1), (.42, 1), (.5, 0)):
        for i, a in enumerate(g):
            a = g.mean() + (a - g.mean()) * (1 + (afina - 1) * (h + .5))
            o = np.array([np.sin(a), 0, np.cos(a)])
            q, _ = m.toca(np.array([0, y(np.degrees(a)) + h * larg, zc]) + o * .3, -o)
            P.append(q + o * (alt if e else .0006))
    n = len(g)
    m.malha(comp, P, [(k * n + i, k * n + i + 1, (k + 1) * n + i + 1, (k + 1) * n + i) for k in range(3) for i in range(n - 1)], lim=60, faz_sombra=False, **kw)


def laco(m, z, cor=GELO, r=.016):
    """Lacinho: duas alças achatadas e o nó."""
    q, n = m.toca((0, .3, z), (0, -1, 0))
    for s in (-1, 1):
        m.tubo("atlas", [q + [0, .005, 0], q + [s * r * .8, .010, .010], q + [s * r * 1.35, .004, .004], q + [s * r * .7, .004, -.004]], .0032, lados=4, cor=cor, faz_sombra=False)


def trava(m, x, z, y, r, r2, cor, lados=6):
    m.torno("atlas", [(0, 0), (r2, 0), (r, y)], (x, 0, z), lados=lados, cor=cor, lim=30)


# --- os calçados ----------------------------------------------------------------------------------
def corte_peito(z0, z1, w):
    """Cortes da faixa da língua no peito do pé entre z0 e z1; e o teste de quem está dentro."""
    cs = [((0, 0, z1), (0, 0, 1), lambda c, n: n[1] > .2 and abs(c[0]) < w + .008 and c[2] > z0)]
    cs += [((s * w - .002, 0, 0), (1, 0, 0), lambda c, n: n[1] > .2 and z0 - .02 < c[2] < z1 and abs(c[0]) < w + .03) for s in (1, -1)]
    return cs, lambda q, n: n[1] > .2 and z0 < q[2] < z1 and abs(q[0] + .002) < w


def faixa_lado(a, b, larg, lado=0):
    """Banda inclinada na lateral: vai do ponto a ao b (z, y). lado: 0 os dois, +1 ou -1 um só."""
    a, b = np.array(a, float), np.array(b, float)
    d = (b - a) / np.linalg.norm(b - a)
    nr = np.array([0, d[0], -d[1]])
    o = np.array([0, a[1], a[0]])
    f = lambda c, n: abs(n[0]) > .35 and (not lado or n[0] * lado > 0)
    return [(o + nr * k, nr, f) for k in (-larg / 2, larg / 2)], lambda q, n: f(q, n) and abs((q - o) @ nr) < larg / 2


def chuteira_campo():
    m = Peca("chuteira_campo", chao=True)
    y = lambda z: .024 + .010 * lisa(.05, .14, z)
    f = Forma(y, larg=((-.13, .029), (-.08, .031), (-.02, .032), (.05, .042), (.09, .038), (.13, .026)), bico=2.05, alt=(.082, .062, .080), peito=.052, meio=.026,
              boca=(-.070, .026, .046))
    cs, dentro = corte_peito(-.03, .055, .015)
    cf, faixa = faixa_lado((.020, .030), (-.022, .075), .026)
    salto = ((0, 0, -.092), (0, -.45, .89), None)
    monta_cabedal(m, f, cortes=cs + cf + [salto], pinta=lambda q, n, t: DET if t == PINT and (dentro(q, n) or faixa(q, n) or (q[2] + .092) * .89 - q[1] * .45 < 0) else t)
    monta_sola(m, f, lambda z: y(z) - .010, y, [(-.006, 0, ESCURO), (.0005, .35, ESCURO), (.001, .8, ESCURO), (-.003, 1.1, ESCURO)])
    for x, z in ((-.024, .098), (.012, .104), (-.034, .058), (.032, .062), (0, .030), (-.020, -.070), (.020, -.070), (-.017, -.108), (.017, -.108)):
        trava(m, x, z, y(z) - .006, .0095, .0045, "#E9A23B")
    lingua(m, f, .012, .026)
    cadarco(m, (.044, .028, .012, -.004), .032, cor=ESCURO)
    m.exportar()


def chuteira_society():
    m = Peca("chuteira_society", chao=True)
    y = lambda z: .024 + .008 * lisa(.06, .14, z)
    f = Forma(y, larg=((-.13, .032), (-.08, .034), (-.02, .036), (.05, .046), (.09, .043), (.13, .032)), bico=2.3, alt=(.086, .066, .084), peito=.056, meio=.028)
    cs, dentro = corte_peito(-.03, .05, .016)
    o, d = np.array([0, .036, .066]), np.array([0, -.45, .89])  # biqueira inteira na segunda cor
    monta_cabedal(m, f, cortes=cs + [(o, d, None)], pinta=lambda q, n, t: DET if t == PINT and (dentro(q, n) or (q - o) @ d > 0) else t)
    monta_sola(m, f, lambda z: y(z) - .015, y, [(-.004, 0, BORRACHA), (.001, .30, BORRACHA), (.002, .8, GELO), (-.003, 1.1, GELO)])
    P = f.pegada(-.008, np.arange(14) * 2 * np.pi / 14 + .2)
    for x, z in list(P) + [(0, .07), (.002, .02), (0, -.03), (0, -.085)]:
        h = y(z) - .014
        m.torno("atlas", [(.0042, 0), (.0072, h)], (x, 0, z), lados=4, cor=BORRACHA, lim=30)
    lingua(m, f, .014, .028)
    cadarco(m, (.040, .024, .008, -.008), .034)
    m.exportar()


def tenis_futsal():
    m = Peca("tenis_futsal", chao=True)
    y = lambda z: .022 + .012 * lisa(.085, .135, z)  # a borracha sobe no bico
    f = Forma(y, bico=2.5, alt=(.088, .068, .086), peito=.054, meio=.028)
    cs, dentro = corte_peito(-.03, .045, .016)
    c = np.array([0, 0, .066])
    cb = [((0, 0, .066), (0, 0, 1), None), ((0, 0, -.098), (0, 0, 1), None)]
    cf, faixa = faixa_lado((.000, .026), (-.040, .064), .018)
    monta_cabedal(m, f, cortes=cs + cb + cf, pinta=lambda q, n, t: DET if t == PINT and (dentro(q, n) or q[2] > .066 or q[2] < -.098 or faixa(q, n)) else t)
    monta_sola(m, f, lambda z: 0, y, [(-.003, 0, CARAMELO), (.002, .12, CARAMELO), (.003, .55, CARAMELO), (.0015, .97, CARAMELO), (-.004, 1.08, CARAMELO)])
    lingua(m, f, .014, .028)
    cadarco(m, (.036, .021, .006, -.009), .034)
    m.exportar()


def tenis_corrida():
    m = Peca("tenis_corrida", chao=True)
    base = lambda z: .022 * lisa(.045, .14, z) ** 1.3 + .010 * lisa(-.085, -.14, z)  # rocker
    topo = lambda z: .040 + .010 * lisa(-.02, -.13, z) + .004 * lisa(.07, .13, z)
    f = Forma(topo, larg=((-.13, .034), (-.08, .035), (-.02, .036), (.05, .045), (.09, .043), (.13, .032)), bico=2.35, alt=(.106, .086, .112), peito=.072, meio=.026,
              boca=(-.068, .028, .050), comp=.128)
    cs, dentro = corte_peito(-.03, .05, .016)
    cf, faixa = faixa_lado((.030, .045), (-.050, .085), .022)
    monta_cabedal(m, f, cortes=cs + cf, pinta=lambda q, n, t: DET if t == PINT and (dentro(q, n) or faixa(q, n)) else t)
    g = Forma(topo, larg=((-.13, .045), (-.08, .043), (-.02, .038), (.05, .050), (.09, .048), (.13, .036)), bico=2.35, salto=3.2, comp=.132)  # entressola abre no calcanhar
    monta_sola(m, g, base, topo, [(-.006, 0, BORRACHA), (.0, .16, GELO), (.003, .48, GELO), (.0, .86, GELO), (-.008, 1.10, GELO)])
    lingua(m, f, .013, .028)
    cadarco(m, (.042, .027, .012, -.003, -.014), .034)
    m.exportar()


def tenis_basquete():
    m = Peca("tenis_basquete", chao=True)
    y = lambda z: .028 + .008 * lisa(.09, .135, z)
    f = Forma(y, larg=((-.13, .037), (-.08, .038), (-.02, .040), (.05, .049), (.09, .047), (.13, .037)), bico=2.7, alt=(.138, .126, .140), peito=.066, meio=.050,
              boca=(-.070, .033, .046), puxa=.06, incha=.003, cano=.052)
    cs, dentro = corte_peito(-.04, .045, .017)
    c = [((0, .045, 0), (0, .93, .36), None)]
    def cor(q, n, t):
        if t != PINT:
            return t
        return DET if dentro(q, n) or (q[1] - .045) * .93 + q[2] * .36 < 0 else t
    monta_cabedal(m, f, (0, .20, .48, .76, 1), cortes=cs + c, pinta=cor)
    monta_sola(m, f, lambda z: .004 * lisa(.10, .14, z), y, [(-.003, 0, CARAMELO), (.002, .18, GELO), (.004, .55, GELO), (.002, .95, GELO), (-.004, 1.08, GELO)])
    # tira do tornozelo: abraça o cano e fecha no velcro
    garra(m, "detalhe", np.linspace(-166, 166, 13), lambda a: .101 + .004 * np.cos(np.radians(a)), .026, f, alt=.005)
    garra(m, "atlas", (20, 38, 56), lambda a: .101 + .004 * np.cos(np.radians(a)), .018, f, alt=.007, cor=GELO)
    lingua(m, f, .014, .032)
    cadarco(m, (.040, .024, .009, -.004), .036)
    m.exportar()


def tenis_treino():
    m = Peca("tenis_treino", chao=True)
    y = lambda z: .024
    f = Forma(y, larg=((-.13, .040), (-.08, .041), (-.02, .042), (.05, .052), (.09, .051), (.13, .043)), bico=3.3, salto=3.4, alt=(.090, .070, .088), peito=.060, meio=.030)
    cs, dentro = corte_peito(-.03, .045, .018)
    cf, faixa = faixa_lado((-.012, .024), (-.012, .080), .034)  # painel do meio do pé, com garra de borracha embaixo
    monta_cabedal(m, f, cortes=cs + cf, pinta=lambda q, n, t: DET if t == PINT and (dentro(q, n) or faixa(q, n)) else t)
    monta_sola(m, f, lambda z: 0, y, [(-.001, 0, GRAFITE), (.002, .10, GRAFITE), (.002, .46, GELO), (.002, .92, GELO), (-.004, 1.08, GELO)])
    for a in ((72, 90, 108), (-108, -90, -72)):  # garra lateral e copo do calcanhar
        garra(m, "atlas", a, lambda a: .036, .026, f, alt=.005, afina=.7, zc=-.012, cor=GRAFITE)
    garra(m, "atlas", (130, 147, 164, 180, 196, 213, 230), lambda a: .042, .040, f, alt=.007, afina=.6, zc=-.07, cor=GRAFITE)
    lingua(m, f, .014, .032)
    cadarco(m, (.036, .021, .006, -.009), .038)
    m.exportar()


def tenis_casual():
    m = Peca("tenis_casual", chao=True)
    y = lambda z: .030
    f = Forma(y, larg=((-.13, .036), (-.08, .038), (-.02, .040), (.05, .048), (.09, .047), (.13, .038)), bico=2.8, alt=(.096, .074, .092), peito=.060, meio=.034, puxa=.36)
    cs, dentro = corte_peito(-.03, .048, .017)
    c = [((0, 0, .0616), (0, -.25, .97), None), ((0, 0, -.104), (0, 0, 1), None)]
    cor_ = lambda q, n, t: t if t != PINT else atlas(GELO) if (q[2] - .0616) * .97 - q[1] * .25 > 0 else DET if dentro(q, n) or q[2] < -.104 else t
    monta_cabedal(m, f, cortes=cs + c, pinta=cor_)
    # sola reta com friso da segunda cor
    monta_sola(m, f, lambda z: 0, y, [(.0, 0, CARAMELO), (.003, .08, GELO), (.003, .52, DET), (.003, .70, GELO), (.003, .97, GELO), (-.004, 1.02, GELO)])
    lingua(m, f, .012, .030)
    cadarco(m, (.040, .024, .008, -.008), .036, esp=.009)
    laco(m, -.012)
    m.exportar()


def tenis_quadra():
    m = Peca("tenis_quadra", chao=True)
    y = lambda z: .028 + .006 * lisa(.08, .135, z)
    f = Forma(y, larg=((-.13, .038), (-.08, .039), (-.02, .041), (.05, .050), (.09, .048), (.13, .038)), bico=2.7, alt=(.100, .076, .100), peito=.062, meio=.032)
    cs, dentro = corte_peito(-.03, .048, .017)
    # reforço lateral: painel baixo que corre do bico ao meio do pé
    d = np.array([0, .90, .44])
    o = np.array([0, .052, .040])
    fil = lambda c, n: c[2] > -.06
    monta_cabedal(m, f, cortes=cs + [(o, d, fil), ((0, 0, -.045), (0, 0, 1), lambda c, n: c[1] < .1 and abs(n[0]) > .4)],
                  pinta=lambda q, n, t: DET if t == PINT and (dentro(q, n) or (q[2] > -.045 and (q - o) @ d < 0)) else t)
    monta_sola(m, f, lambda z: .004 * lisa(.10, .14, z), y, [(-.002, 0, "#C0653A"), (.003, .20, "#C0653A"), (.004, .34, GELO), (.003, .94, GELO), (-.004, 1.08, GELO)])
    for a in ((58, 74, 90, 106), (-106, -90, -74, -58)):  # borracha que sobe da sola pra aguentar a escorregada
        garra(m, "atlas", a, lambda a: .042, .030, f, alt=.004, afina=.6, zc=.030, cor=GELO)
    lingua(m, f, .016, .032)
    cadarco(m, (.040, .024, .008, -.008), .036)
    m.exportar()


def bota_trilha():
    m = Peca("bota_trilha", chao=True)
    y = lambda z: .030 + .008 * lisa(.08, .135, z)
    f = Forma(y, larg=((-.13, .037), (-.08, .038), (-.02, .040), (.05, .049), (.09, .048), (.13, .040)), bico=2.8, alt=(.130, .122, .134), peito=.068, meio=.052,
              boca=(-.068, .035, .048), puxa=.09, incha=.004, cano=.042)
    cs, dentro = corte_peito(-.04, .045, .016)
    c = [((0, .056, 0), (0, 1, 0), lambda c, n: c[2] < -.055), ((0, .052, 0), (0, 1, 0), lambda c, n: c[2] > .05), ((0, 0, -.068), (0, .35, -.94), lambda c, n: c[1] < .07)]
    def cor(q, n, t):
        if t != PINT:
            return t
        if q[2] > .05 and q[1] < .052:
            return atlas(GRAFITE)
        return DET if dentro(q, n) or (q[1] < .056 and q[1] * .35 - (q[2] + .068) * .94 > 0) else t
    monta_cabedal(m, f, (0, .20, .48, .76, 1), cortes=cs + c, pinta=cor, fofo=.006)
    monta_sola(m, f, lambda z: .009, y, [(-.004, 0, BORRACHA), (.003, .25, GRAFITE), (.003, .85, GRAFITE), (-.004, 1.06, GRAFITE)])
    P = f.pegada(-.005, np.arange(12) * 2 * np.pi / 12 + .26)  # tratorado: blocos em volta
    for x, z in P:
        r = np.degrees(np.arctan2(x, z - np.clip(z, -.09, .08)))
        m.malha("atlas", *bloco((x, 0, z), (.026, .015, .015), r), cor=BORRACHA, lim=30)
    lingua(m, f, .010, .032)
    cadarco(m, (.040, .026, .012, -.001), .036, cor="#E9A23B")
    for yy in (.098, .113):  # ganchos do cano, com o cadarço passando na frente
        q, n = m.toca((0, yy, .3), (0, 0, -1))
        L = []
        for x in (-.020, 0, .020):
            q, n = m.toca((x, yy, .3), (0, 0, -1))
            L.append(q + n * .004)
        m.tubo("atlas", L, .0034, lados=4, cor="#E9A23B", faz_sombra=False)
        for q in (L[0], L[2]):
            m.malha("atlas", *bloco(q + [0, -.004, -.002], (.008, .008, .007), 0), cor=ACO, lim=30, faz_sombra=False)
    m.exportar()


def bloco(p, t, gira):
    """Bloquinho de 5 faces (sem a de cima não faz falta: aqui falta a de dentro)."""
    a = np.radians(gira)
    R = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    w, h, d = t[0] / 2, t[1], t[2] / 2
    V = [(-w, 0, d), (w, 0, d), (w, h, d), (-w, h, d), (-w, 0, -d), (w, 0, -d), (w, h, -d), (-w, h, -d)]
    return [R @ np.array(v) + np.array(p) for v in V], [(0, 1, 2, 3), (1, 5, 6, 2), (4, 0, 3, 7), (4, 5, 1, 0), (3, 2, 6, 7)]


def sapatilha_bike():
    m = Peca("sapatilha_bike", chao=True)
    y = lambda z: .022 + .012 * lisa(.03, .14, z) + .010 * lisa(-.04, -.12, z)
    f = Forma(y, larg=((-.13, .029), (-.08, .031), (-.02, .033), (.05, .043), (.09, .040), (.13, .028)), bico=2.2, alt=(.088, .072, .094), peito=.060, meio=.024,
              boca=(-.070, .026, .046))
    c = [((0, 0, .062), (0, .3, .95), None), ((0, 0, -.092), (0, -.35, .94), None)]
    monta_cabedal(m, f, cortes=c, pinta=lambda q, n, t: DET if t == PINT and (q[1] * .3 + (q[2] - .062) * .95 > 0 and q[1] < .056 or (q[2] + .092) * .94 - q[1] * .35 < 0) else t)
    monta_sola(m, f, lambda z: y(z) - .011, y, [(-.007, 0, ESCURO), (.0, .4, ESCURO), (.001, .85, ESCURO), (-.003, 1.1, ESCURO)])
    m.malha("atlas", *bloco((0, .004, -.105), (.036, .024, .026), 0), cor=ESCURO, lim=30)
    # taquinho triangular debaixo da sola
    m.prisma("atlas", [(-.018, .030), (.018, .030), (.010, .082), (-.010, .082)], .016, (-.002, 0, 0), ch=.003, seg=1, cor="#C8413B")
    # tira de velcro na frente e catraca em cima
    cinta(m, "atlas", .042, .018, cor=ESCURO)
    cinta(m, "detalhe", .002, .024)
    q, n = m.toca((.012, .3, .006), (0, -1, 0))
    m.torno("atlas", [(.0125, 0), (.0125, .006), (.0095, .009), (0, .009)], q + n * .002, lados=10, rot=(14, 0, -28), cor=GRAFITE, lim=40)
    m.torno("atlas", [(.006, 0), (.005, .003), (0, .003)], q + n * .011, lados=6, rot=(14, 0, -28), cor=ACO, lim=40)
    lingua(m, f, .012, .026)
    m.exportar()


def chinelo_slide():
    m = Peca("chinelo_slide", chao=True)
    y = lambda z: .026 + .010 * lisa(-.02, -.12, z)
    f = Forma(y, n=22, larg=((-.13, .038), (-.08, .040), (-.02, .041), (.05, .048), (.09, .048), (.13, .043)), bico=2.9, salto=3.0)
    monta_sola(m, f, lambda z: .006 * lisa(.08, .14, z), y, [(-.004, 0, BORRACHA), (.001, .22, BORRACHA), (.002, .30, GELO), (.002, .90, GELO), (-.003, 1.0, GELO)])
    # palmilha: beirada alta e fundo macio
    p = Pano()
    A = f.pegada(-.003)
    p.aneis([[(x, y(z) - .0002, z) for x, z in A], [(x * .92, y(z) - .004, z * .965) for x, z in A], [(x * .5, y(z) - .005, z * .72) for x, z in A]], [DET, DET], (None, DET))
    if np.mean([np.cross(np.subtract(p.P[b], p.P[a]), np.subtract(p.P[c], p.P[a]))[1] for a, b, c, *_ in p.F]) < 0:
        p.F = [q[::-1] for q in p.F]
    p.solta(m, lim=60)
    # tira larga, um arco grosso; faixa da segunda cor no meio
    def arco(u, v, e=0.0):
        a = np.pi * (1 - u)
        z = -.004 + v * .082 + .006 * np.sin(a)
        w = .0495 - .002 * v
        alt = .058 - .012 * v
        return (w + e) * np.sign(np.cos(a)) * abs(np.cos(a)) ** .62 - .001, .012 + (alt + e) * np.sin(a) ** .72, z
    for v0, v1, c in ((0, .30, "pintura"), (.30, .70, "detalhe"), (.70, 1, "pintura")):
        m.grade(c, lambda u, v: arco(u, v0 + (v1 - v0) * v), 14, 1, esp=.008 if c == "pintura" else .0065, lim=60)
    m.exportar()


def caixa_calcado():
    m = Peca("caixa_calcado", chao=True, alcance=.08)
    w, h, d = .200, .130, .310
    m.caixa("pintura", (w - .008, .100, d - .008), base=(0, 0, 0), ch=.003, seg=1)
    m.caixa("detalhe", (w, .040, d), base=(0, h - .040, 0), ch=.004, seg=2)
    # faixa gráfica própria: uma seta larga que sobe na tampa e desce na frente
    e = .0008
    y = h + e
    m.malha("pintura", [(-.045, y, d / 2 - .006), (.045, y, d / 2 - .006), (.045, y, -.02), (0, y, -.075), (-.045, y, -.02)], [(0, 1, 2, 3, 4)], faz_sombra=False)
    m.malha("detalhe", [(-.020, y + e, d / 2 - .006), (.020, y + e, d / 2 - .006), (.020, y + e, .005), (0, y + e, -.022), (-.020, y + e, .005)], [(0, 1, 2, 3, 4)], faz_sombra=False)
    m.malha("pintura", [(-.045, h - .036, d / 2 + e), (.045, h - .036, d / 2 + e), (.045, h - .005, d / 2 + e), (-.045, h - .005, d / 2 + e)], [(0, 1, 2, 3)], faz_sombra=False)
    # etiqueta de tamanho na testeira
    z = d / 2 - .004
    m.caixa("atlas", (.074, .046, .002), (.044, .046, z + .001), ch=0, cor=CREME, fora=("z-",))
    for x, yy, a, b in ((.030, .052, .030, .020), (.062, .058, .022, .005), (.062, .048, .022, .005), (.044, .032, .056, .006)):
        m.malha("atlas", [(x - a / 2, yy - b / 2, z + .0028), (x + a / 2, yy - b / 2, z + .0028), (x + a / 2, yy + b / 2, z + .0028), (x - a / 2, yy + b / 2, z + .0028)], [(0, 1, 2, 3)], cor=GRAFITE, faz_sombra=False)
    # faixas inclinadas nas laterais e furo de dedo atrás
    for s in (-1, 1):
        x = s * ((w - .008) / 2 + e)
        for z0, l in ((.02, .036), (-.045, .016)):
            q = [(x, .006, z0 + l), (x, .006, z0), (x, .088, z0 - .045), (x, .088, z0 - .045 + l)]
            m.malha("detalhe", q if s > 0 else q[::-1], [(0, 1, 2, 3)], faz_sombra=False)
    m.malha("atlas", [(-a, b, -d / 2 + .004 - e) for a, b in poli(12, .012, 0, .058)], [tuple(range(12))], cor=ESCURO, faz_sombra=False)
    m.exportar()


TODOS = [chuteira_campo, chuteira_society, tenis_futsal, tenis_corrida, tenis_basquete, tenis_treino, tenis_casual, tenis_quadra,
         bota_trilha, sapatilha_bike, chinelo_slide, caixa_calcado]
if __name__ == "__main__":
    for f in TODOS:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
