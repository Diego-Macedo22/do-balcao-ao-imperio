"""As coisas da praia e do cantinho pet, bem leves (poucas dezenas de triângulos) -> assets/modelos/vida/praia.glb e
assets/modelos/decoracao/{bebedouro,casinha}_pet.glb.   python3 fontes_blender/vida/praia.py
Mesmo formato da gente: cor no vértice em sRGB, UV.y = 1 onde a cor da peça vem da instância (toalha, pano do guarda-sol)."""
import math
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import numpy as np
from comum import RAIZ, SAIDA, gravar

BRANCO = (1, 1, 1)
DECO = RAIZ / "assets/modelos/decoracao"


def cor(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))


class Peca:
    def __init__(self):
        self.t = []  # (3 pontos, cor, tinge)

    def tri(self, a, b, c, co, tinge=0):
        self.t.append((np.array([a, b, c], float), co, tinge))

    def quad(self, a, b, c, d, co, tinge=0):
        self.tri(a, b, c, co, tinge); self.tri(a, c, d, co, tinge)

    def caixa(self, tam, centro, co, tinge=0, rx=0.0, rz=0.0, topo=1.0):
        x, y, z = np.array(tam) / 2
        v = np.array([[-x, -y, -z], [x, -y, -z], [x, -y, z], [-x, -y, z], [-x * topo, y, -z * topo], [x * topo, y, -z * topo], [x * topo, y, z * topo], [-x * topo, y, z * topo]])
        c, s = math.cos(rx), math.sin(rx)
        v = np.c_[v[:, 0], v[:, 1] * c - v[:, 2] * s, v[:, 1] * s + v[:, 2] * c]
        c, s = math.cos(rz), math.sin(rz)
        v = np.c_[v[:, 0] * c - v[:, 1] * s, v[:, 0] * s + v[:, 1] * c, v[:, 2]] + np.array(centro)
        for f in ((4, 7, 6, 5), (0, 1, 2, 3), (0, 4, 5, 1), (2, 6, 7, 3), (3, 7, 4, 0), (1, 5, 6, 2)):
            self.quad(*(v[k] for k in f), co, tinge)

    def cone(self, r0, r1, y0, y1, centro, co, n=8, tinge=0, alterna=None, tampa=True, fundo=False):
        cx, cz = centro
        p = lambda r, y, k: (cx + math.cos(k / n * math.tau) * r, y, cz + math.sin(k / n * math.tau) * r)
        for k in range(n):
            c2, t2 = (co, tinge) if alterna is None or k % 2 == 0 else alterna
            if r1 > 0:
                self.quad(p(r0, y0, k), p(r1, y1, k), p(r1, y1, k + 1), p(r0, y0, k + 1), c2, t2)
                if tampa:
                    self.tri((cx, y1, cz), p(r1, y1, k + 1), p(r1, y1, k), c2, t2)
            else:
                self.tri(p(r0, y0, k), (cx, y1, cz), p(r0, y0, k + 1), c2, t2)
            if fundo:
                self.tri((cx, y0, cz), p(r0, y0, k), p(r0, y0, k + 1), c2, t2)

    def bola(self, r, centro, co, n=8, m=5, faixa=None):
        cx, cy, cz = centro
        p = lambda i, k: (cx + r * math.sin(i / m * math.pi) * math.cos(k / n * math.tau), cy - r * math.cos(i / m * math.pi), cz + r * math.sin(i / m * math.pi) * math.sin(k / n * math.tau))
        for i in range(m):
            for k in range(n):
                c = co if faixa is None or k % 2 == 0 else faixa
                self.quad(p(i, k), p(i + 1, k), p(i + 1, k + 1), p(i, k + 1), c)

    def malha(self, sombra=.18):
        P = np.concatenate([t[0] for t in self.t])
        N = []
        for t, _, _ in self.t:
            n = np.cross(t[1] - t[0], t[2] - t[0]); l = np.linalg.norm(n)
            N += [n / max(l, 1e-9)] * 3
        C = np.repeat(np.array([t[1] for t in self.t], float), 3, 0)
        h = P[:, 1] / max(P[:, 1].max(), 1e-6)
        C = C * (1 - sombra * (1 - np.clip(h * 2.5, 0, 1)))[:, None]
        T = np.repeat(np.array([t[2] for t in self.t], float), 3)
        ok = np.linalg.norm(np.array(N), axis=1) > .5  # os polos da bola têm triângulo de área zero
        ok = np.repeat(ok.reshape(-1, 3).all(1), 3)
        n = int(ok.sum())
        return dict(P=P[ok], N=np.array(N)[ok], C=C[ok], UV=np.c_[np.zeros(n), T[ok]], UV2=np.zeros((n, 2)))


MAD, FERRO, AREIA = cor("#C99A6A"), cor("#8E959C"), cor("#E9C98B")


def toalha():
    p = Peca()
    p.caixa((.86, .03, 1.75), (0, .02, 0), BRANCO, 1)
    for z in (-.66, .66):
        p.caixa((.862, .032, .12), (0, .021, z), cor("#FFFDF7"))
    return p


def cadeira():
    p = Peca()
    p.caixa((.56, .05, .62), (0, .26, .06), BRANCO, 1)
    p.caixa((.56, .05, .78), (0, .56, .52), BRANCO, 1, rx=-1.05)
    for x in (-.3, .3):
        p.caixa((.04, .04, .95), (x, .13, .12), FERRO, rx=.26)
        p.caixa((.04, .04, .95), (x, .13, .12), FERRO, rx=-.26)
        p.caixa((.05, .03, .5), (x, .45, .14), MAD)
    return p


def guarda_sol():
    p = Peca()
    p.cone(.035, .035, 0, 2.1, (0, 0), MAD, 5)
    p.cone(1.35, .0, 1.85, 2.35, (0, 0), BRANCO, 10, 1, alterna=(cor("#FFFDF7"), 0))
    p.cone(1.35, 1.33, 1.85, 1.86, (0, 0), cor("#D9D2C6"), 10, 0, tampa=True)
    p.bola(.05, (0, 2.38, 0), MAD, 5, 4)
    return p


def coco():
    p = Peca()
    p.bola(.11, (0, .11, 0), cor("#6E9B45"), 7, 5)
    p.cone(.06, .055, .19, .215, (0, 0), cor("#F4EBD8"), 6)
    p.caixa((.014, .2, .014), (.03, .29, 0), cor("#E8483F"), rz=-.25)
    return p


def bola():
    p = Peca()
    p.bola(.125, (0, 0, 0), cor("#FFFDF7"), 10, 6, faixa=cor("#E8B53A"))
    return p


def castelo():
    p = Peca()
    p.cone(.42, .36, 0, .16, (0, 0), AREIA, 10)
    for x, z, h in ((-.17, -.12, .24), (.18, -.1, .2), (0, .16, .3)):
        p.cone(.11, .09, .16, .16 + h, (x, z), AREIA, 7)
        p.cone(.12, 0, .16 + h, .28 + h, (x, z), cor("#DDB878"), 7)
    p.caixa((.01, .16, .01), (0, .62, .16), MAD)
    p.caixa((.1, .06, .008), (.05, .67, .16), cor("#E8483F"))
    p.cone(.07, .1, 0, .16, (.55, .2), cor("#3F8FD0"), 7, fundo=True)
    return p


def caixa_termica():
    p = Peca()
    p.caixa((.56, .3, .34), (0, .15, 0), cor("#3F8FD0"))
    p.caixa((.6, .07, .38), (0, .335, 0), cor("#F7F5EF"))
    p.caixa((.3, .03, .04), (0, .4, 0), cor("#3F8FD0"))
    return p


def fogueira():
    p = Peca()
    for k in range(5):
        a = k / 5 * math.pi
        d = np.array([math.cos(a), math.sin(a)]) * .34
        for s in (-1, 1):
            b = d * s
            n = np.array([-d[1], d[0]]) / .34 * .05
            topo = (0, .3, 0)
            p.tri((b[0] - n[0], .02, b[1] - n[1]), topo, (b[0] + n[0], .02, b[1] + n[1]), cor("#6A4630"))
            p.tri((b[0] + n[0], .02, b[1] + n[1]), topo, (b[0] - n[0], .02, b[1] - n[1]), cor("#6A4630"))
    for k in range(8):
        a = k / 8 * math.tau
        p.bola(.09, (math.cos(a) * .5, .04, math.sin(a) * .5), cor("#9A958C"), 5, 3)
    return p


def fogo():
    p = Peca()
    p.cone(.2, 0, .08, .62, (0, 0), cor("#FF8A2A"), 6)
    p.cone(.12, 0, .1, .44, (.04, .02), cor("#FFD75A"), 5)
    p.cone(.1, 0, .08, .4, (-.1, .08), cor("#FFB03A"), 5)
    return p


def violao():
    p = Peca()
    p.cone(.17, .17, 0, .08, (0, .12), cor("#C67B3A"), 8, fundo=True)
    p.cone(.13, .13, 0, .08, (0, -.12), cor("#C67B3A"), 8, fundo=True)
    p.cone(.05, .05, .08, .083, (0, 0), cor("#3A2418"), 6)
    p.caixa((.045, .03, .5), (0, .075, -.46), cor("#5A3A26"))
    p.caixa((.08, .03, .12), (0, .075, -.76), cor("#3A2418"))
    return p


def carrinho():
    """O carrinho do vendedor de coco e milho."""
    p = Peca()
    p.caixa((1.3, .62, .72), (0, .62, 0), cor("#F7F5EF"))
    p.caixa((1.36, .06, .8), (0, .96, 0), BRANCO, 1)
    p.caixa((1.32, .2, .73), (0, .5, 0), BRANCO, 1)
    for x in (-.4, .4):
        for z in (-.38, .38):
            p.cone(.001, .001, 0, .001, (x, z), FERRO, 3)
            for k in range(10):
                a, b = k / 10 * math.tau, (k + 1) / 10 * math.tau
                q = lambda t: (x + math.cos(t) * .2, .2 + math.sin(t) * .2, z)
                p.tri((x, .2, z), q(a), q(b), cor("#33373D")); p.tri((x, .2, z), q(b), q(a), cor("#33373D"))
    p.caixa((.04, 1.3, .04), (-.6, 1.6, -.3), MAD); p.caixa((.04, 1.3, .04), (.6, 1.6, -.3), MAD)
    p.caixa((.04, 1.3, .04), (-.6, 1.6, .3), MAD); p.caixa((.04, 1.3, .04), (.6, 1.6, .3), MAD)
    p.caixa((1.6, .1, 1.1), (0, 2.28, 0), BRANCO, 1, topo=.72)
    for x in (-.35, -.05, .25):
        p.bola(.11, (x, 1.09, .1), cor("#6E9B45"), 6, 4)
    return p


def bebedouro():
    p = Peca()
    p.caixa((.92, .02, .56), (0, .012, 0), cor("#F2B8C6"))
    p.caixa((.8, .022, .44), (0, .013, 0), cor("#FBE3E9"))
    for x, c, dentro in ((-.2, "#3F8FD0", "#9ADCF5"), (.2, "#E8B53A", "#8A5A38")):
        p.cone(.17, .13, .02, .12, (x, .04), cor(c), 12, tampa=False)
        p.cone(.13, .12, .12, .10, (x, .04), cor(c), 12, tampa=False)
        p.cone(.122, .121, .10, .101, (x, .04), cor(dentro), 12)
    p.caixa((.05, .62, .05), (-.4, .31, -.22), MAD); p.caixa((.05, .62, .05), (.4, .31, -.22), MAD)
    p.caixa((.92, .3, .04), (0, .66, -.22), cor("#FFF6E8"))
    p.caixa((.96, .04, .06), (0, .83, -.22), cor("#C6302C"))
    # a patinha
    p.bola(.062, (0, .625, -.18), cor("#C6302C"), 8, 5)
    for x, y in ((-.08, .69), (-.03, .735), (.03, .735), (.08, .69)):
        p.bola(.03, (x, y, -.18), cor("#C6302C"), 6, 4)
    return p


def casinha():
    p = Peca()
    p.caixa((.8, .06, 1.0), (0, .03, 0), MAD)
    p.caixa((.72, .5, .04), (0, .31, -.44), cor("#7FCFDA"))
    p.caixa((.04, .5, .9), (-.34, .31, 0), cor("#7FCFDA")); p.caixa((.04, .5, .9), (.34, .31, 0), cor("#7FCFDA"))
    p.caixa((.16, .5, .04), (-.28, .31, .44), cor("#FFF6E8")); p.caixa((.16, .5, .04), (.28, .31, .44), cor("#FFF6E8"))
    p.caixa((.72, .1, .04), (0, .51, .44), cor("#FFF6E8"))
    p.caixa((.6, .06, .8), (0, .09, 0), cor("#F2B8C6"))
    for s in (-1, 1):
        p.caixa((.56, .05, 1.12), (s * .22, .70, 0), cor("#C6302C"), rz=-s * .62)
    p.tri((-.36, .56, .45), (.36, .56, .45), (0, .84, .45), cor("#FFF6E8"))
    p.tri((.36, .56, -.45), (-.36, .56, -.45), (0, .84, -.45), cor("#7FCFDA"))
    p.bola(.05, (0, .66, .46), cor("#E8B53A"), 6, 4)
    return p


if __name__ == "__main__":
    gravar(SAIDA / "praia.glb", {f.__name__: f().malha() for f in (toalha, cadeira, guarda_sol, coco, bola, castelo, caixa_termica, fogueira, fogo, violao, carrinho)})
    gravar(DECO / "bebedouro_pet.glb", {"bebedouro_pet": bebedouro().malha(0)}, "paleta_vertex")
    gravar(DECO / "casinha_pet.glb", {"casinha_pet": casinha().malha(.1)}, "paleta_vertex")
