"""O ambiente da loja de roupas: papel de listra fina com lambri sálvia, tábua clara, fachada de boutique com toldo e o prédio.
Uso: /opt/bpyenv/bin/python fontes_blender/roupas/ambiente_roupas.py [parede|piso|fachada|vitrine|luminaria_teto|caixa_registradora|predio|amostras]..."""
from moveis_roupas import ACAB, OURO, ROSE, SALVIA, VINHO, arco_pts, cabide  # traz geek e estudio pro caminho
from ambiente_base import *  # noqa: F401,F403
import ambiente_base as ab
from pecas_oficina import estrela
from acessorios import oval

CREME, FUNDA, CLARA, ROSA = "#F7EFE6", "#5F8168", "#93B49B", "#EBC7BF"
prepara("roupas", ACAB, SALVIA, OURO)


def lambri(t, y0, y1, cor, claro, escuro, n=4):
    """Almofadas de madeira pintada: n por metro."""
    t.pinta(t.faixa(-1, y1), cor)
    u = (t.x * n) % 1 / n
    m = .035
    d = np.minimum(np.minimum(u - m, 1 / n - m - u), np.minimum(t.alt - y0 - m, y1 - m - t.alt))
    t.pinta(t.corta(d), escuro, .55)
    t.pinta(t.corta(d - .010), claro, .55)
    t.pinta(t.corta(d - .018), cor)


def leques(t, y0, y1, cor, n=8):
    """Fila de arquinhos, n por metro."""
    w = 1 / n
    u = np.abs((t.x * n) % 1 - .5) * w
    r = w * .40
    topo = y1 - r
    d = np.where(t.alt < topo, r - u, r - np.hypot(u, t.alt - topo))
    t.pinta(t.corta(np.minimum(d, t.alt - y0)), cor)


def tex_parede():
    t = Tinta(CREME, 71)
    t.pinta(t.corta(.024 - np.abs((t.x * 8) % 1 - .5) / 8) * (t.alt > .9), "#F1E0D6")
    lambri(t, .12, .86, SALVIA, CLARA, FUNDA)
    t.pinta(t.faixa(.86, .97), "#FBF5EC")
    leques(t, .872, .955, ROSE, 12)
    t.friso(.862, .014, "#F3E9DD")
    t.friso(.975, .012, OURO)
    t.pinta(t.faixa(-1, .10), FUNDA)
    t.friso(.104, .008, CLARA)
    return t.pronta()


def tex_fachada(y0=.42, y1=1.10, rod=.30):
    """Reboco creme com lambri sálvia embaixo e a barra de arcos rosé."""
    t = Tinta("#F3E8DC", 72, 2.2)
    for y in (1.62, 2.06, 2.50):
        t.pinta(t.corta(.0035 - np.abs(t.alt - y)), "#DCCDBE")
    if y0 > 1:  # vitrine: só a tarja do alto
        t.pinta(t.faixa(y0, y1), SALVIA)
        leques(t, y0 + (y1 - y0) * .18, y1 - (y1 - y0) * .16, "#F7EFE6", 5)
        t.friso(y0, .014, OURO), t.friso(y1, .014, OURO)
        t.pinta(t.faixa(-1, rod), FUNDA)
        return t.pronta(.25)
    lambri(t, y0 - .06, y1, SALVIA, CLARA, FUNDA, 2)
    t.pinta(t.faixa(-1, rod), FUNDA)
    t.friso(rod, .012, CLARA)
    t.pinta(t.faixa(y1, y1 + .15), "#FBF5EC")
    leques(t, y1 + .018, y1 + .128, ROSE, 8)
    t.friso(y1, .014, "#F3E9DD"), t.friso(y1 + .155, .014, OURO)
    return t.pronta(.25)


def parede():
    ab.parede("roupas", tex_parede(), "#F3E9DD")


def piso():
    """Espinha de peixe clara: tábuas de 1/8 x 3/8 m em zigue-zague, com emenda perfeita no metro."""
    N, W = 2048, 8
    r = np.random.default_rng(73)
    y, x = (np.mgrid[0:N, 0:N] + .5) / N
    cor = np.zeros((N, N, 3))
    base = rgb("#D9B88F")
    tom = r.uniform(-.075, .075, 64)
    # em células de 1/8: cada linha j desloca; bloco horizontal de 4 seguido de vertical de 4
    i, j = np.floor(x * W).astype(int), np.floor(y * W).astype(int)
    k = (i - j) % 8
    deitada = k < 4
    ini_i, ini_j = i - k, j - (7 - k)  # começo de cada tábua
    ident = np.where(deitada, (ini_i % 8) + 8 * j, 32 + 100 * (ini_j % 8) + i) % 64
    u = np.where(deitada, x * W - i + k, y * W - j + 7 - k)  # ao longo (0..4)
    v = np.where(deitada, y * W - j, x * W - i)               # atravessado (0..1)
    veio = .022 * np.sin(v * 21 + ident * 1.7 + .9 * np.sin(u * 1.6 + ident)) + .014 * np.sin(v * 47 + ident * .7 + .5 * np.sin(u * 3.1))
    b = np.minimum(np.minimum(v, 1 - v), np.minimum(u, 4 - u))
    luz = 1 + tom[ident] + veio - .34 * np.exp(-(b / .022) ** 2) + .05 * np.exp(-((b - .06) / .03) ** 2)
    ab.piso("roupas", base * luz[..., None], .42)


def fachada():
    troca_imagem("parede_fachada", "parede_fachada_roupas", tex_fachada())


def vitrine():
    amb.vitrine("roupas", tex_fachada(2.47, 2.88, .35), tex_parede())


luminaria_teto = amb.luminaria_teto
caixa_registradora = amb.caixa_registradora


def toldo(m, x0, x1, y, z, n):
    """Toldo listrado com a barra em meia-lua."""
    w = (x1 - x0) / n
    for k in range(n):
        a, b = x0 + w * k, x0 + w * (k + 1)
        cor = "#F7EFE6" if k % 2 else SALVIA
        P = [(a, y, z), (b, y, z), (b, y - .42, z + .85), (a, y - .42, z + .85)]
        m.malha("atlas", P + P, [(0, 3, 2, 1), (4, 5, 6, 7)], cor=cor)
        t = np.linspace(0, np.pi, 5)
        S = [(b, y - .42, z + .85), (a, y - .42, z + .85)] + [((a + b) / 2 - w / 2 * np.cos(q), y - .50 - .10 * np.sin(q), z + .85) for q in t]
        q = tuple(range(len(S)))
        m.malha("atlas", S + S, [q, tuple(len(S) + i for i in q[::-1])], cor=cor, tom=.94)


def predio():
    def mostra(m, s, x0, z):
        chapa(m, "atlas", [(x + x0, y) for x, y in arco_pts(1.5, 1.72, .5)], 5.95, cor=ROSE)
        for k in (-1, 1):
            chapa(m, "atlas", [(x + x0 + k * 1.14, y) for x, y in arco_pts(.62, 1.30, .5, 8)], 5.95, cor="#F7EFE6")
        P = ((-.72, "vestido_gala", "#B0305C", OURO), (.72, "terno", "#33456B", "#B0305C")) if s < 0 else ((-.72, "vestido_florido", "#F0B23C", "#FFFFFF"), (.72, "sobretudo", "#C99A6A", VINHO))
        for dx, id, c1, c2 in P:
            m.torno("atlas", [(.20, .79), (.20, .83), (.03, .85), (.03, 2.18)], (x0 + dx, 0, z), lados=6, cor=OURO)
            m.torno("atlas", [(.055, 2.04), (.05, 2.18), (.07, 2.20), (0, 2.27)], (x0 + dx, 0, z), lados=8, cor="#F3E9DD")
            enfeite(m, id, dict(pintura=c1, detalhe=c2), 1.36, (x0 + dx, 2.12, z), (0, 0, 0))
        for y, t, c in ((.79, .44, VINHO if s < 0 else SALVIA), (1.05, .32, "#F7EFE6")):  # caixas de presente
            m.caixa("atlas", (t, .26, t), base=(x0, y, z + .06), ch=0, cor=c, fora=("y-", "z-"))
            chapa(m, "atlas", [(x0 - .03, y), (x0 + .03, y), (x0 + .03, y + .26), (x0 - .03, y + .26)], z + .064 + t / 2, cor=OURO)

    def enfeita(m, A, face):
        for s in (-1, 1):
            chapa(m, "atlas", oval(.62, .62, 20, s * 4.98, 2.87), face, cor="#F7EFE6")
            cabide(m, "atlas", s * 4.98, 2.73, face + .02, .30, .016, cor=VINHO)
            toldo(m, s * 3.32 - 1.72, s * 3.32 + 1.72, 2.42, 7.42, 8)

        def lado(m):
            for x in (-3.1, 0, 3.1):
                chapa(m, "atlas", [(a + x, b) for a, b in arco_pts(2.5, 2.35, .62, 16)], 0, cor="#F7EFE6")
                chapa(m, "atlas", [(a + x, b) for a, b in arco_pts(2.24, 2.12, .72, 16)], .004, cor={-3.1: ROSE, 0: SALVIA, 3.1: OURO}[x])
            cabide(m, "atlas", 0, 1.25, .03, 1.10, .035, cor="#F7EFE6")
            for d in (-1, 1):  # laço
                chapa(m, "atlas", [(-3.1, 1.95), (-3.1 + d * .62, 2.35), (-3.1 + d * .68, 1.60)], .008, cor="#F7EFE6")
                chapa(m, "atlas", [(-3.1, 1.92), (-3.1 + d * .22, 1.86), (-3.1 + d * .46, .95), (-3.1 + d * .24, .90)], .008, cor="#F7EFE6")
            disco(m, "atlas", .15, -3.1, 1.95, .012, 12, cor=VINHO)
            disco(m, "atlas", .66, 3.1, 1.85, .008, 20, cor="#F7EFE6")
            disco(m, "atlas", .50, 3.1, 1.85, .012, 20, cor="#F1D9A0")
            for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                disco(m, "atlas", .09, 3.1 + a * .17, 1.85 + b * .17, .016, 8, cor=VINHO)
        lateral(m, lado)
        # telhado: carretel com agulha e o chapéu de vitrine
        A((2.2, .16, 1.0), (-3.3, 3.58, 6.2), FUNDA, 0, fora=("y-",))
        m.torno("atlas", [(.62, 3.74), (.62, 3.92), (.42, 3.96)], (-3.5, 0, 6.2), lados=16, cor="#C99A6A", lim=40)
        m.torno("atlas", [(.50, 3.96), (.55, 4.12), (.55, 4.62), (.50, 4.78)], (-3.5, 0, 6.2), lados=16, cor=ROSE, lim=60)
        for y in (4.18, 4.37, 4.56):
            m.tubo("atlas", [(-3.5 + .555 * np.cos(a), y + .02 * np.sin(a), 6.2 + .555 * np.sin(a)) for a in np.arange(12) * np.pi / 6], .030, 3, fechado=True, cor="#C98880")
        m.torno("atlas", [(.42, 4.78), (.62, 4.82), (.62, 5.00), (0, 5.02)], (-3.5, 0, 6.2), lados=16, cor="#C99A6A", lim=40)
        ini = len(m.pecas)
        m.torno("atlas", [(0, 0), (.045, .25), (.05, 1.75), (0, 1.95)], lados=7, cor="#D8DDE2", lim=60)
        move(m, ini, (-2.45, 3.70, 6.25), (0, 0, -14))
        A((2.2, .16, 1.0), (3.3, 3.58, 6.2), FUNDA, 0, fora=("y-",))
        enfeite(m, "chapeu", dict(pintura="#F3DFB6", detalhe=VINHO), 6.6, (3.3, 3.74, 6.2), (14, -20, 0))
    ab.predio("roupas", ACAB, dict(corpo="#F3E8DC", base=FUNDA, teto=FUNDA, pilar=SALVIA, vitrine="#FFF3E2", fundo="#F2DDCF", praticavel="#F8F1EA", porta="#F7EFE6",
                                   marquise=FUNDA, testeira=SALVIA, luz=OURO, metal="#8A6A3C"), mostra, enfeita)


def amostras():
    ab.amostras("roupas", tex_parede())


if __name__ == "__main__":
    for q in sys.argv[1:] or ("parede", "piso", "fachada", "vitrine", "luminaria_teto", "caixa_registradora", "predio", "amostras"):
        globals()[q]()
