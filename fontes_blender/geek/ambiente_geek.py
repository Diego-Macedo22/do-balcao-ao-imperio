"""O ambiente da loja geek: parede creme com barra turquesa em retícula, granilite de confete, fachada pitaya de quadrinho e o prédio.
Uso: /opt/bpyenv/bin/python fontes_blender/geek/ambiente_geek.py [parede|piso|fachada|vitrine|luminaria_teto|caixa_registradora|predio|amostras]..."""
from ambiente_base import *  # noqa: F401,F403
import ambiente_base as ab
from moveis_geek import ACAB, AMARELO, LUZ, NOITE, OURO, raio
from produtos import onda, estrela, oval

PITAYA, CREME, TURQUESA, AMEIXA = "#B8328C", "#F8F1EA", "#58BDB6", "#4A2A55"
prepara("geek", ACAB, PITAYA, AMARELO)


def zigue(t, y0, y1, cor, n=8):
    """Borda dentada, n dentes por metro, de y0 (vale) a y1 (ponta)."""
    t.pinta(t.corta(y0 + (y1 - y0) * (1 - np.abs((t.x * n) % 1 - .5) * 2) - t.alt) * (t.alt > y0 - .002), cor)


def tex_parede():
    t = Tinta(CREME, 61)
    t.reticula(1.00, 1.42, "#F1DDE6", .05, .021)
    t.pinta(t.faixa(-1, .86), TURQUESA)
    t.reticula(.12, .80, "#469F9B", .0625, .029)
    t.pinta(t.faixa(.86, .905), PITAYA)
    zigue(t, .905, .955, PITAYA)
    t.friso(.862, .010, AMARELO)
    t.pinta(t.faixa(-1, .10), AMEIXA)
    return t.pronta()


def tex_fachada(y0=.98, y1=1.86, rod=.40):
    """Parede clara com a faixa pitaya de quadrinho: retícula, dente em cima e fio amarelo."""
    t = Tinta("#EFE6DE", 62, 2.5)
    for y in (2.30,):
        t.pinta(t.corta(.003 - np.abs(t.alt - y)), "#CDBFBA")
    t.pinta(t.corta(.003 - np.minimum(t.x, 1 - t.x)), "#CDBFBA")
    h = y1 - y0
    t.pinta(t.faixa(y0, y1 - h * .14), PITAYA)
    zigue(t, y1 - h * .14, y1 + h * .04, PITAYA, 4 if h > .5 else 6)
    t.reticula(y0, y0 + h * .62, "#D85BAE", .0833 if h > .5 else .05, .038 if h > .5 else .022)
    t.friso(y0 - .020, .020, AMARELO)
    t.pinta(t.faixa(-1, rod), AMEIXA)
    t.friso(rod, .012, "#8E7C96")
    return t.pronta(.25)


def parede():
    ab.parede("geek", tex_parede(), AMEIXA)


def piso():
    """Granilite claro com confete nas cores da loja, em placas de 1 m com junta fina."""
    N = 2048
    r = np.random.default_rng(63)
    y, x = (np.mgrid[0:N, 0:N] + .5) / N
    cor = rgb("#E6DCD6") * (1 + .008 * ruido(r, N, N, 600) + .006 * ruido(r, N, N, 5))[..., None]
    for k in range(210):
        cx_, cy = r.uniform(0, 1, 2)
        a, b, g = r.uniform(.006, .017), r.uniform(.45, .9), r.uniform(0, np.pi)
        X, Y = (x - cx_ + .5) % 1 - .5, (y - cy + .5) % 1 - .5
        i0 = (np.abs(X) < .03) & (np.abs(Y) < .03)
        u, v = X[i0] * np.cos(g) + Y[i0] * np.sin(g), -X[i0] * np.sin(g) + Y[i0] * np.cos(g)
        d = np.maximum(np.maximum(np.abs(u) / a, np.abs(v) / (a * b)), (np.abs(u) / a + np.abs(v) / (a * b)) * .68)
        m = np.clip((1 - d) * a * N * .7, 0, 1)[..., None]
        cor[i0] = cor[i0] * (1 - m) + rgb(("#D07AB2", "#79C4BE", "#F0CC74", "#B8A6B8", "#CBBDB6", "#A98BB0")[k % 6]) * m
    d = np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y))
    ab.piso("geek", cor * (1 - .16 * np.exp(-(d * N / 4) ** 2))[..., None], .34)


def fachada():
    troca_imagem("parede_fachada", "parede_fachada_geek", tex_fachada())


def vitrine():
    amb.vitrine("geek", tex_fachada(2.47, 2.88, .35), tex_parede())


luminaria_teto = amb.luminaria_teto
caixa_registradora = amb.caixa_registradora


def predio():
    def mostra(m, s, x0, z):
        for k in range(4):  # capas de gibi no fundo
            x = x0 + (-1.14, -.40, .40, 1.14)[k]
            chapa(m, "atlas", [(x - .28, 1.40), (x + .28, 1.40), (x + .28, 2.16), (x - .28, 2.16)], 5.95, cor=("#1FA9A6", AMARELO, "#7A55D8", "#FF7F5F")[(k + (s > 0)) % 4])
            chapa(m, "atlas", [(x - .23, 2.00), (x + .23, 2.00), (x + .23, 2.11), (x - .23, 2.11)], 5.96, cor="#FFFFFF")
            chapa(m, "atlas", estrela(.20, .55, 8, x, 1.70), 5.96, cor="#FFFFFF")
            chapa(m, "atlas", estrela(.11, .5, 5, x, 1.70), 5.97, cor="#E8443A" if k % 2 else PITAYA)
        for k, (dx, id, c1, c2) in enumerate(((-.78, "fig_abelha", "#FF9A2E", "#2A2733"), (.78, "fig_cavaleiro", "#3F7D4E", "#C9CED6")) if s < 0 else ((-.78, "mini_dragao", "#4FA650", "#FFE58F"), (.78, "boneco_caixa", PITAYA, "#4BE0C4"))):
            m.caixa("atlas", (.62, .16, .46), (x0 + dx, .87, z), ch=0, cor=PITAYA if k else TURQUESA, fora=("y-", "z-"))
            enfeite(m, id, dict(pintura=c1, detalhe=c2), 3.4, (x0 + dx, .95, z), (0, 0, 0))

    def enfeita(m, A, face):
        for s in (-1, 1):
            for k, (r, q) in enumerate(((.30, 5.05), (.17, 4.50), (.10, 4.16))):
                chapa(m, "atlas", estrela(r, .5, 5, s * q, 2.87), face, cor=(AMARELO, LUZ, "#FFFFFF")[k])

        def lado(m):
            for x, w, cor in ((-4.4, 2.7, TURQUESA), (-1.4, 2.7, AMARELO), (1.6, 2.7, PITAYA)):
                chapa(m, "atlas", [(x, .75), (x + w, .75), (x + w, 2.95), (x, 2.95)], 0, cor="#FFFFFF")
                chapa(m, "atlas", [(x + .1, .85), (x + w - .1, .85), (x + w - .1, 2.85), (x + .1, 2.85)], .004, cor=cor)
            chapa(m, "atlas", [(x - 3.05, y + .85) for x, y in onda(2.5, 0, .75, .12, 10)], .008, cor="#1E8C8A")
            disco(m, "atlas", .30, -2.5, 2.35, .008, 12, cor="#FFFFFF")
            chapa(m, "atlas", estrela(.85, .6, 11, -.05, 1.85), .008, cor="#FFFFFF")
            raio(m, -.14, 1.32, 1.05, .012, "atlas", cor="#E8443A")
            chapa(m, "atlas", oval(1.9, 1.0, 16, 2.95, 2.05, 2.8), .008, cor="#FFFFFF")
            chapa(m, "atlas", [(2.6, 1.66), (3.0, 1.62), (2.4, 1.15)], .008, cor="#FFFFFF")
            for d in (-.45, 0, .45):
                disco(m, "atlas", .12, 2.95 + d, 2.05, .012, 9, cor=AMEIXA)
        lateral(m, lado)
        # telhado: o Robô Quindim acenando e um dado gigante
        A((2.2, .16, 1.0), (-3.3, 3.58, 6.2), AMEIXA, 0, fora=("y-",))
        enfeite(m, "fig_quindim", dict(pintura="#F4B62A", detalhe="#263B73"), 7.2, (-3.3, 3.62, 6.2), (0, 0, 0))
        A((2.2, .16, 1.0), (3.3, 3.58, 6.2), AMEIXA, 0, fora=("y-",))
        for x, g, t, cor in ((2.85, 24, 1.0, PITAYA), (3.95, -18, .72, "#1FA9A6")):
            ini = len(m.pecas)
            m.caixa("atlas", (t, t, t), base=(0, 0, 0), ch=t * .09, seg=1, cor=cor, fora=("y-",))
            for a, b in ((0, 0), (.26, .26), (-.26, -.26)):
                disco(m, "atlas", t * .10, a * t, t * .5 + b * t, t / 2 + .004, 8, cor="#FFFFFF")
            move(m, ini, (x, 3.74, 6.2), (0, g, 0))
    ab.predio("geek", ACAB, dict(corpo="#EFE6DE", base=AMEIXA, teto=AMEIXA, pilar=PITAYA, vitrine="#FFE9F4", fundo="#F2CFE2", praticavel="#F8F1EA", porta="#F8F1EA",
                                 marquise=AMEIXA, testeira="#8E2069", luz=AMARELO, metal=AMEIXA), mostra, enfeita)


def amostras():
    ab.amostras("geek", tex_parede())


if __name__ == "__main__":
    for q in sys.argv[1:] or ("parede", "piso", "fachada", "vitrine", "luminaria_teto", "caixa_registradora", "predio", "amostras"):
        globals()[q]()
