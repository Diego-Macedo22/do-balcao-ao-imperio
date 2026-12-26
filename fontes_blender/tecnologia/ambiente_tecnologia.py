"""O ambiente da loja de tecnologia: parede, piso, frente de vidro, fachada, luminária, caixa e o prédio na cidade.
As malhas e as ferramentas são as de esportes (ambiente.py e fachada_predio.py), com textura e cor daqui.
Uso: /opt/bpyenv/bin/python fontes_blender/tecnologia/ambiente_tecnologia.py [parede|piso|fachada|vitrine|luminaria_teto|caixa_registradora|predio]..."""
from kit import *  # noqa: F403
import ambiente as amb, fachada_predio as fp
from moveis_tecnologia import ACAB, PASTA
from fachada_predio import Image, RODAPE, linear, rgb, ruido, troca_imagem

INDIGO, NEVE, LILAS = "#2A2546", "#F3F2F7", "#6A4BD8"
amb.ACAB, amb.LOJA, amb.AZUL, amb.AMARELO = ACAB, PASTA, ROXO, AMARELO
fp.PASTA = "assets/modelos/produtos/tecnologia"


class Tinta:
    """Módulo de 1 m x 3 m pintado por altura: x e alt em metros, com emenda perfeita nos lados."""
    def __init__(self, fundo, semente):
        self.r = np.random.default_rng(semente)
        self.w, self.h = 1024, 3072
        y, x = np.mgrid[0:self.h, 0:self.w] + .5
        self.x, self.alt = x / self.w, (self.h - y) / self.w
        self.cor = rgb(fundo) * (1 + .004 * self.ruido(14) + .005 * self.ruido(200))[..., None]

    def ruido(self, t):
        return ruido(self.r, self.h, self.w, t)

    def pinta(self, m, c):
        self.cor = self.cor * (1 - m[..., None]) + (rgb(c) if isinstance(c, str) else c) * m[..., None]

    def faixa(self, a, b):
        return np.clip((self.alt - a) * self.w, 0, 1) * np.clip((b - self.alt) * self.w, 0, 1)

    def led(self, y, l, cor, halo=.05):
        """Filete de luz com o brilho dele na parede."""
        d = np.abs(self.alt - y)
        self.pinta(.45 * np.exp(-(np.maximum(d - l, 0) / halo) ** 1.4), cor)
        self.pinta(self.faixa(y - l, y + l), rgb(cor) * .55 + 255 * .45)

    def risco(self, d, l, cor):
        self.pinta(np.clip((l - d) * self.w + .5, 0, 1), cor)

    def pronta(self):
        self.cor *= ((1 - .18 * np.exp(-self.alt / .10)) * (1 - .12 * np.exp(-(3 - self.alt) / .22)))[..., None]
        return Image.fromarray(np.clip(self.cor, 0, 255).astype("uint8")).resize((512, 1536), Image.LANCZOS)


def tex_parede():
    """Branco levemente lilás, barra índigo com trilhas de circuito e um filete de luz ciano."""
    t = Tinta(NEVE, 51)
    t.pinta(t.faixa(-1, .86), rgb(INDIGO) * (1 + .02 * t.ruido(200))[..., None])
    # trilhas: descem, viram a 45 graus e seguem (repetem a cada metro)
    for x0, y0, dobra in ((.12, .70, .46), (.20, .62, .40), (.62, .74, .50), (.70, .66, .44)):
        x, y = t.x, t.alt
        reto = np.where((y < y0) & (y > dobra), np.abs(x - x0), 9)
        k = (dobra - y)
        incl = np.where((k >= 0) & (k <= .14), np.abs(x - x0 - k) * .7, 9)
        baixo = np.where((k > .14) & (y > .10), np.abs(x - x0 - .14), 9)
        t.risco(np.minimum(np.minimum(reto, incl), baixo), .0035, "#4F4785")
        t.risco(np.abs(np.hypot(x - x0, y - y0) - .013), .004, "#6E62B8")
    t.led(.875, .009, CIANO, .035)
    t.pinta(t.faixa(-1, .10), "#1D1A30")
    return t.pronta()


def tex_fachada(y0=.98, y1=1.86, rod=.40):
    """Chapa índigo em placas, com a faixa roxa entre duas luzes e pixels ciano. Mesmas alturas da frente envidraçada."""
    t = Tinta("#3A3560", 52)
    m = (y0 + y1) / 2
    for y in (2.30, rod + (y0 - rod) / 2):
        t.risco(np.where(abs(t.alt - y) < .02, np.abs(t.alt - y), 9), .004, "#28243F")
    t.risco(np.minimum(t.x, 1 - t.x), .004, "#28243F")
    t.pinta(t.faixa(y0, y1), LILAS)
    q = .11 if y1 - y0 > .5 else .08
    for i, j, c in ((0, 0, CIANO), (1, 1, CIANO), (0, 1, "#8A6EEA"), (2, 0, "#8A6EEA"), (3, -1, CIANO), (4, 1, "#8A6EEA"), (5, 0, CIANO), (6, -1, "#8A6EEA"), (7, 0, "#8A6EEA"), (7, 1, CIANO), (1, -1, "#8A6EEA")):
        x, y = .06 + i * .125, m + j * .125 * q / .11
        t.pinta(t.faixa(y - q / 2, y + q / 2) * np.clip((t.x - x + .0) * t.w, 0, 1) * np.clip((x + q - t.x) * t.w, 0, 1), c)
    t.led(y0 - .03, .010, CIANO)
    t.led(y1 + .03, .010, CIANO)
    t.pinta(t.faixa(-1, rod), "#1D1A30")
    t.pinta(t.faixa(rod - .012, rod + .012), "#8F93A3")
    return t.pronta()


def parede():
    im = tex_parede()
    troca_imagem("parede_ceu", "parede_tecnologia", im)
    troca_imagem("parede_porta_ceu", "parede_porta_tecnologia", im, cores=INDIGO)
    im.resize((256, 768)).crop((0, 384, 256, 640)).save(RAIZ / "assets/ui/reforma/amostra_parede_tecnologia.png")


def piso():
    """Porcelanato claro polido, quatro placas por meio metro quadrado, com uma pastilha roxa no encontro."""
    N = 2048
    r = np.random.default_rng(53)
    y, x = (np.mgrid[0:N, 0:N] + .5) / N
    cor = rgb("#D9D8E2") * (1 + .010 * ruido(r, N, N, 700) + .006 * ruido(r, N, N, 60))[..., None]
    cor *= (1 + .014 * np.where((x < .5) ^ (y < .5), 1, -1))[..., None]
    d = np.minimum(np.minimum(np.minimum(x, 1 - x), np.abs(x - .5)), np.minimum(np.minimum(y, 1 - y), np.abs(y - .5)))
    cor *= (1 - .22 * np.exp(-(d * N / 5) ** 2))[..., None]
    p = np.clip((.045 - np.abs(x - .5) - np.abs(y - .5)) * N * .7, 0, 1)[..., None]
    cor = cor * (1 - p) + rgb("#8E78DC") * p
    im = Image.fromarray(np.clip(cor, 0, 255).astype("uint8")).resize((1024, 1024), Image.LANCZOS)
    troca_imagem("piso_madeira_clara", "piso_tecnologia", im, bruto=.30)
    im.resize((256, 256), Image.LANCZOS).save(RAIZ / "assets/ui/reforma/amostra_piso_tecnologia.png")


def fachada():
    troca_imagem("parede_fachada", "parede_fachada_tecnologia", tex_fachada())


def vitrine():
    amb.vitrine("tecnologia", tex_fachada(2.47, 2.88, .35), tex_parede())


luminaria_teto = amb.luminaria_teto
caixa_registradora = amb.caixa_registradora


def predio():
    m = Tec("predio_tecnologia", PASTA + "predio_tecnologia.glb", ACAB, sombra=.45, alcance=.7)
    A = lambda t, base, cor, ch=.03, **kw: m.caixa("atlas", t, base=base, ch=ch, seg=1, cor=cor, **kw)
    zf, CORPO, ESCURO = 7.0, "#4A4380", "#1D1A30"
    m.malha("atlas", [(x, y, z) for x in (-5.5, 5.5) for y in (.45, 3.3) for z in (-5, zf)], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 2, 6, 4)], cor=CORPO)
    A((11.04, .45, 11.7), (0, 0, .83), ESCURO, 0, fora=("y-",))
    for s in (-1, 1):
        A((4.22, .45, .7), (s * 3.41, 0, zf - .33), ESCURO, .03, fora=("y-", "z-"))
    A((11.16, .30, 12.16), (0, 3.30, 1.0), ESCURO, .05, fora=())
    A((10.5, .02, 11.5), (0, 3.595, 1.0), "#8B8FA6", 0, fora=("y-", "x-", "x+", "z-", "z+"))
    m.caixa("atlas", (11.18, .07, 12.18), (0, 3.36, 1.0), ch=0, cor=CIANO, fora=("y-", "y+"))
    for x, w in ((-5.2, .6), (-1.52, .44), (1.52, .44), (5.2, .6)):
        A((w, 1.95, .5), (x, .45, zf - .25), LILAS, 0, fora=("y-", "y+", "z-"))
    # vitrines acesas: a parede de telas de um lado, a mesa gamer do outro
    for s in (-1, 1):
        c = s * 3.32
        m.malha("atlas", [(c + a * 1.6, y, z) for a in (-1, 1) for y in (.45, 2.42) for z in (5.9, zf)], [(0, 4, 6, 2), (0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3)],
                cor=lambda L: np.where(L[:, 2:3] < 6, linear("#E6DFFF"), linear("#C9BCF5")), lim=20)
        for a in (-1.6, 0, 1.6):
            m.caixa("atlas", (.09, 1.95, .09), (c + a, 1.43, zf - .06), ch=0, cor=ESCURO)
        m.caixa("atlas", (3.2, .10, .12), (c, .50, zf - .05), ch=0, cor=ESCURO, fora=("y-", "z-", "x-", "x+"))
        A((3.0, .34, .6), (c, .45, 6.4), NEVE, 0, fora=("y-", "z-"))
        for k in range(4):  # telas
            x = c + (-1.14, -.40, .40, 1.14)[k]
            ch_frente(m, "atlas", (x - .33, x + .33), (1.48, 1.94), 5.95, PRETO)
            q = (TELA, ROSA, VERDE, "#262B5C")[(k + (s > 0) * 2) % 4]
            ch_frente(m, "atlas", (x - .29, x + .29), (1.52, 1.90), 5.97, q)
            poli(m, "atlas", bola(.075, x + .12, 1.79, 8), 5.98, AMARELO)
            poli(m, "atlas", [(x - .29, 1.52), (x + .29, 1.52), (x + .05, 1.64), (x - .12, 1.76)], 5.985, (ROXO, CIANO, "#1F7A4D", LARANJA)[k])
        for k, x in enumerate((-1.14, -.40, .40, 1.14)):
            if (k + (s > 0)) % 2:  # computador ou caixa de presente
                A((.30, .50, .40), (c + x, .79, 6.4), PRETO, 0, fora=("y-", "z-"))
                for y in (.92, 1.05, 1.18):
                    poli(m, "atlas", bola(.055, c + x, y, 8), 6.602, (CIANO, ROXO)[k % 2])
            else:
                A((.42, .30, .34), (c + x, .79, 6.4), (LARANJA, ROSA)[k % 2 if s > 0 else 1 - k % 2], 0, fora=("y-", "z-"))
                m.caixa("atlas", (.08, .302, .345), (c + x, .941, 6.4), ch=0, cor=BRANCO, fora=("y-", "z-"))
    # porta dupla
    m.caixa("atlas", (2.6, 2.4, .06), (0, 1.22, zf - .22), ch=0, fora=("x-", "x+", "y-", "y+", "z-"), cor="#33506E")
    for x in (-.62, .62):
        m.moldura("atlas", (1.24, 2.34), (1.04, 2.10), .08, (x, 1.20, zf - .20), ch=0, eixo="z", cor=PRATA)
        m.caixa("atlas", (.05, .70, .06), (x * .22, 1.15, zf - .09), ch=0, cor=CIANO)
        m.malha("atlas", [(x - .38, .55, zf - .185), (x - .16, .55, zf - .185), (x + .34, 1.95, zf - .185), (x + .12, 1.95, zf - .185)], [(0, 1, 2, 3)], cor="#7FA3C4")
    A((2.7, .10, .9), (0, 0, zf + .2), "#A9A9B4", 0, fora=("y-",))
    # marquise com luz e testeira lisa pro nome
    A((10.9, .10, .95), (0, 2.38, zf + .30), ESCURO, .02)
    m.caixa("atlas", (10.92, .045, .03), (0, 2.43, zf + .78), ch=0, cor=CIANO)
    A((11.1, .82, .36), (0, 2.46, zf + .12), "#3A2A86", .04)
    face = zf + .3012
    for s in (-1, 1):  # pixels nas pontas da testeira e em escala maior nas laterais
        for i, j, c in ((0, 0, CIANO), (0, 2, LILAS), (1, 1, CIANO), (2, 0, LILAS), (1, 2, "#8A6EEA"), (3, 1, CIANO), (0, 1, "#8A6EEA")):
            x = s * (5.30 - i * .24)
            ch_frente(m, "atlas", (x - .10, x + .10), (2.54 + j * .24, 2.74 + j * .24), face, c)
        ini = len(m.pecas)
        for i, j, c in ((0, 0, CIANO), (0, 1, LILAS), (1, 1, CIANO), (1, 2, "#8A6EEA"), (2, 0, LILAS), (3, 1, CIANO), (4, 2, LILAS), (5, 0, "#8A6EEA"), (6, 1, LILAS), (7, 2, CIANO), (8, 0, LILAS)):
            ch_frente(m, "atlas", (-4 + i * .7, -3.4 + i * .7), (.80 + j * .7, 1.40 + j * .7), 0, c)
        move(m, ini, (s * 5.512, 0, 1.0), (0, 90 * s, 0))
    A((1.1, 2.0, .06), (-3.6, .0, -5.02), "#7C7F95", 0)
    for x, z in ((2.6, -2.6), (-2.2, -1.8)):
        A((1.3, .62, 1.0), (x, 3.6, z), "#C9CBDB", 0, fora=("y-",))
    # no telhado: controle gigante e o raio num pórtico
    A((2.6, .16, 1.0), (-3.2, 3.58, 6.2), ESCURO, 0, fora=("y-",))
    fp.enfeite(m, "controle", dict(pintura=NEVE, detalhe=CIANO), 11.5, (-3.2, 3.74, 6.2), (0, 0, 0))
    A((1.9, .16, .8), (3.3, 3.58, 6.2), ESCURO, 0, fora=("y-",))
    raio3d = [(.10, 1.0), (-.36, .42), (-.04, .42), (-.16, 0), (.36, .60), (.04, .60)]
    P = [(3.3 + x * 1.5, 3.74 + y * 1.5, z) for z in (6.06, 6.34) for x, y in raio3d]
    m.malha("atlas", P, [(6, 7, 8, 11), (11, 8, 9, 10), (5, 2, 1, 0), (4, 3, 2, 5)] + [(i, (i + 1) % 6, 6 + (i + 1) % 6, 6 + i) for i in range(6)], cor=AMARELO, lim=30)
    return m.exportar()


if __name__ == "__main__":
    for q in sys.argv[1:] or ("parede", "piso", "fachada", "vitrine", "luminaria_teto", "caixa_registradora", "predio"):
        globals()[q]()
