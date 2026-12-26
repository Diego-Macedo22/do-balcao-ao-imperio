"""Ambiente de loja de prateleira, com textura e cor de cada ramo: pintura de parede, fachada, vitrine, luminária, caixa e o
prédio da cidade. As malhas são as de esportes/ambiente.py e fachada_predio.py. Usado por geek e roupas."""
import moveis_base  # noqa: F401  (põe estudio e esportes no caminho)
import sys
import numpy as np
sys.modules.setdefault("moveis", moveis_base._e)  # ambiente.py de esportes pede "moveis"
import ambiente as amb, fachada_predio as fp
from base import Modelo, linear
from fachada_predio import Image, rgb, ruido, troca_imagem, move
from moveis_base import chapa, disco


class Tinta:
    """Módulo de 1 m x 3 m pintado por altura: x e alt em metros, com emenda perfeita nos lados."""
    def __init__(self, fundo, semente, grao=1.0):
        self.r = np.random.default_rng(semente)
        self.w, self.h = 1024, 3072
        y, x = np.mgrid[0:self.h, 0:self.w] + .5
        self.x, self.alt = x / self.w, (self.h - y) / self.w
        self.cor = rgb(fundo) * (1 + grao * (.004 * self.ruido(14) + .005 * self.ruido(200)))[..., None]

    def ruido(self, t):
        return ruido(self.r, self.h, self.w, t)

    def pinta(self, m, c, forca=1.0):
        m = m * forca
        self.cor = self.cor * (1 - m[..., None]) + (rgb(c) if isinstance(c, str) else c) * m[..., None]

    def corta(self, d):
        """Distância assinada (metros, positiva dentro) vira máscara de borda lisa."""
        return np.clip(d * self.w + .5, 0, 1)

    def faixa(self, a, b):
        return self.corta(np.minimum(self.alt - a, b - self.alt))

    def barra(self, a, b):
        return self.corta(np.minimum(self.x - a, b - self.x))

    def friso(self, y, l, cor, sombra=.22):
        """Moldura redonda deitada, com luz em cima e sombra na parede embaixo."""
        d = self.alt - y
        self.cor *= (1 - sombra * np.exp(-(np.minimum(d + l, 0) / .02) ** 2) * (d < -l))[..., None]
        t = np.clip(d / l, -1, 1)
        self.pinta(self.faixa(y - l, y + l), rgb(cor) * (1 + .14 * np.sin(t * 2.2))[..., None])

    def reticula(self, a, b, cor, passo=.0625, cheio=.030, sobe=False):
        """Pontos de quadrinho entre duas alturas, sumindo pra um dos lados."""
        lin = np.floor((self.alt - a) / (passo * .866))
        u = (self.x / passo + .5 * (lin % 2)) % 1 - .5
        v = ((self.alt - a) / (passo * .866)) % 1 - .5
        k = np.clip((lin + .5) * passo * .866 / (b - a), 0, 1)
        r = cheio * (k if sobe else 1 - k)
        self.pinta(self.corta(r - np.hypot(u * passo, v * passo * .866)) * (self.alt > a) * (self.alt < b) * (r > .003), cor)

    def pronta(self, chao=.18, teto=.12):
        self.cor *= ((1 - chao * np.exp(-self.alt / .10)) * (1 - teto * np.exp(-(3 - self.alt) / .22)))[..., None]
        return Image.fromarray(np.clip(self.cor, 0, 255).astype("uint8")).resize((512, 1536), Image.LANCZOS)


def prepara(ramo, acab, principal, segunda):
    amb.ACAB, amb.LOJA, amb.AZUL, amb.AMARELO = acab, f"assets/modelos/loja/{ramo}/", principal, segunda
    fp.PASTA = f"assets/modelos/produtos/{ramo}"


def parede(ramo, im, batente):
    troca_imagem("parede_ceu", f"parede_{ramo}", im)
    troca_imagem("parede_porta_ceu", f"parede_porta_{ramo}", im, cores=batente)


def piso(ramo, cor, bruto=.4):
    n = cor.shape[0] // 2
    troca_imagem("piso_madeira_clara", f"piso_{ramo}", Image.fromarray(np.clip(cor, 0, 255).astype("uint8")).resize((n, n), Image.LANCZOS), bruto=bruto)


def amostras(ramo, im):
    """Quadradinhos da tela de reforma: a parede vista na altura da barra e um pedaço do piso."""
    im.crop((0, 512, 512, 1536)).resize((256, 512)).crop((0, 128, 256, 384)).save(fp.RAIZ / f"assets/ui/reforma/amostra_parede_{ramo}.png")
    import io
    g, d = fp.le_glb(fp.OBRA / f"piso_{ramo}.glb")
    v = g["bufferViews"][g["images"][0]["bufferView"]]
    Image.open(io.BytesIO(d[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]])).convert("RGB").resize((256, 256), Image.LANCZOS).save(fp.RAIZ / f"assets/ui/reforma/amostra_piso_{ramo}.png")


def predio(ramo, acab, c, mostra, enfeita):
    """Prédio da filial na cidade. c: cores corpo, base, teto, pilar, vitrine, fundo, praticavel, porta, marquise, testeira, luz, metal.
    mostra(m, lado, x, z) monta a vitrine do lado -1/1; enfeita(m, face) decora testeira, laterais e telhado."""
    m = Modelo(f"predio_{ramo}", f"assets/modelos/loja/{ramo}/predio_{ramo}.glb", acab, sombra=.45, alcance=.7)
    A = lambda t, base, cor, ch=.03, **kw: m.caixa("atlas", t, base=base, ch=ch, seg=1, cor=cor, **kw)
    zf = 7.0
    m.malha("atlas", [(x, y, z) for x in (-5.5, 5.5) for y in (.45, 3.3) for z in (-5, zf)], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 2, 6, 4)], cor=c["corpo"])
    A((11.04, .45, 11.7), (0, 0, .83), c["base"], 0, fora=("y-",))
    for s in (-1, 1):
        A((4.22, .45, .7), (s * 3.41, 0, zf - .33), c["base"], .03, fora=("y-", "z-"))
    A((11.16, .30, 12.16), (0, 3.30, 1.0), c["teto"], .05, fora=())
    A((10.5, .02, 11.5), (0, 3.595, 1.0), "#9A959C", 0, fora=("y-", "x-", "x+", "z-", "z+"))
    for x, w in ((-5.2, .6), (-1.52, .44), (1.52, .44), (5.2, .6)):
        A((w, 1.95, .5), (x, .45, zf - .25), c["pilar"], 0, fora=("y-", "y+", "z-"))
    for s in (-1, 1):  # vitrines acesas
        x0 = s * 3.32
        m.malha("atlas", [(x0 + a * 1.6, y, z) for a in (-1, 1) for y in (.45, 2.42) for z in (5.9, zf)], [(0, 4, 6, 2), (0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3)],
                cor=lambda L: np.where(L[:, 2:3] < 6, linear(c["vitrine"]), linear(c["fundo"])), lim=20)
        for a in (-1.6, 0, 1.6):
            m.caixa("atlas", (.09, 1.95, .09), (x0 + a, 1.43, zf - .06), ch=0, cor=c["metal"])
        m.caixa("atlas", (3.2, .10, .12), (x0, .50, zf - .05), ch=0, cor=c["metal"], fora=("y-", "z-", "x-", "x+"))
        A((3.0, .34, .6), (x0, .45, 6.4), c["praticavel"], 0, fora=("y-", "z-"))
        mostra(m, s, x0, 6.4)
    m.caixa("atlas", (2.6, 2.4, .06), (0, 1.22, zf - .22), ch=0, fora=("x-", "x+", "y-", "y+", "z-"), cor="#3A5566")  # porta dupla
    for x in (-.62, .62):
        m.moldura("atlas", (1.24, 2.34), (1.04, 2.10), .08, (x, 1.20, zf - .20), ch=0, eixo="z", cor=c["porta"])
        m.caixa("atlas", (.05, .70, .06), (x * .22, 1.15, zf - .09), ch=0, cor=c["luz"])
        m.malha("atlas", [(x - .38, .55, zf - .185), (x - .16, .55, zf - .185), (x + .34, 1.95, zf - .185), (x + .12, 1.95, zf - .185)], [(0, 1, 2, 3)], cor="#7FA3B4")
    A((2.7, .10, .9), (0, 0, zf + .2), "#ABA8A6", 0, fora=("y-",))
    A((10.9, .10, .95), (0, 2.38, zf + .30), c["marquise"], .02)
    m.caixa("atlas", (10.92, .045, .03), (0, 2.43, zf + .78), ch=0, cor=c["luz"])
    A((11.1, .82, .36), (0, 2.46, zf + .12), c["testeira"], .04)
    A((1.1, 2.0, .06), (-3.6, 0, -5.02), "#7F7C84", 0)
    for x, z in ((2.6, -2.6), (-2.2, -1.8)):
        A((1.3, .62, 1.0), (x, 3.6, z), "#CFCCCB", 0, fora=("y-",))
    enfeita(m, A, zf + .3012)
    return m.exportar()


def enfeite(m, id, cores, esc, pos, gira=(0, 0, 0)):
    """fp.enfeite, sem as faces repetidas dos modelos que têm frente e verso na mesma malha."""
    malha = m.malha

    def unica(comp, P, F, **kw):
        return malha(comp, P, list({frozenset(f): f for f in reversed(F)}.values()), **kw)
    m.malha = unica
    fp.enfeite(m, id, cores, esc, pos, gira)
    m.malha = malha


def lateral(m, desenha):
    """Pinta nas duas paredes de lado: desenha(m) em (x, y) com x de -5 a 5, olhando a parede de frente."""
    for s in (-1, 1):
        ini = len(m.pecas)
        desenha(m)
        move(m, ini, (s * 5.512, 0, 1.0), (0, 90 * s, 0))
