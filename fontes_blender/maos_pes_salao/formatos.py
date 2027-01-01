import numpy as np
from nucleo import Glb, facetas
import unha as un
import mao


def relevo(pts, alto=.10, dentro=.72):
    pts = np.array(pts, float)
    if sum(pts[i - 1][0] * pts[i][1] - pts[i][0] * pts[i - 1][1] for i in range(len(pts))) > 0:
        pts = pts[::-1]
    n, c = len(pts), pts.mean(0)
    an = [np.c_[pts[:, 0], np.full(n, y), pts[:, 1]] for y in (0, alto * .55)]
    q = c + (pts - c) * dentro
    an.append(np.c_[q[:, 0], np.full(n, alto), q[:, 1]])
    P = np.concatenate([*an, [[c[0], alto * 1.06, c[1]]]])
    T = []
    for j in range(2):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n
            T += [(a, b, b + n), (a, b + n, a + n)]
    T += [(2 * n + i, 2 * n + (i + 1) % n, 3 * n) for i in range(n)]
    return facetas(P, T, None, 55)


def junta(ms):
    k, r = 0, dict(P=[], N=[], U=[], T=[])
    for m in ms:
        for c in "PNU":
            r[c].append(m[c])
        r["T"].append(m["T"] + k); k += len(m["P"])
    return {c: np.concatenate(x) for c, x in r.items()}


def move(m, x, z, y=0, e=1.0):
    return dict(P=m["P"] * e + [x, y, z], N=m["N"], U=m["U"], T=m["T"])


def roda(r, n, fase=0):
    t = np.arange(n) * 2 * np.pi / n + fase
    return np.c_[np.cos(t) * r, np.sin(t) * r]


def formatos():
    G = Glb("unhas_formatos")
    G.material("unhas_formatos_detalhe", rug=.32, tex=G.textura(un.textura_natural(), "unhas_natural", 92))
    G.material("unhas_formatos_esmalte", "#C8433B", .12)
    G.material("unhas_formatos_ponta", "#FFF6EE", .14)
    for i, f in enumerate(un.FORMAS):
        for j, (pre, mat, m) in enumerate((
                ("unha", "detalhe", un.lamina(f)),
                ("esmalte", "esmalte", un.lamina(f, sobe=.028, esp=.045, fundo=0, t0=.045, t1=.995, largo=-.02, domo=.022)),
                ("francesinha", "ponta", un.lamina(f, 12, 4, sobe=.046, esp=.045, fundo=0, t0=.80, t1=1, sorriso=.10, largo=.012)))):
            G.malha(f"{pre}_{f}", [(f"unhas_formatos_{mat}", m)])
            G.no(f"{pre}_{f}", f"{pre}_{f}", ((i - 2) * 1.5, 0, j * 2.0))
    G.salvar(mao.SAIDA / "unhas_formatos.glb")


def enfeites():
    G = Glb("unhas_enfeites")
    for n, c, r, m in (("pintura", "#E8806A", .3, 0), ("detalhe", "#F2B33D", .3, 0), ("metal", "#F0D08A", .25, .6), ("brilho", "#BFE6EE", .08, 0)):
        G.material(f"unhas_enfeites_{n}", c, r, m)
    t = np.linspace(0, 2 * np.pi, 20, endpoint=False)
    coracao = np.c_[16 * np.sin(t) ** 3, -(13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t))] / 62
    est = np.concatenate([[roda(.27, 5, -np.pi / 2)[k], roda(.135, 5, -np.pi / 2 + np.pi / 5)[k]] for k in range(5)])
    petala = relevo(roda(.095, 8) * [1, 1], .085)
    flor = junta([move(petala, *roda(.135, 5, -np.pi / 2)[k]) for k in range(5)])
    bola = relevo(roda(.075, 8), .10)
    lado = relevo([(.03, -.02), (.16, -.13), (.25, -.10), (.25, .10), (.16, .13), (.03, .02)], .11)
    laco = junta([lado, dict(P=lado["P"] * [-1, 1, 1], N=lado["N"] * [-1, 1, 1], U=lado["U"], T=lado["T"][:, ::-1])])
    gema = relevo(roda(.16, 8, np.pi / 8), .17, .55)
    P = {"coracao": [("pintura", relevo(coracao, .10))], "estrela": [("detalhe", relevo(est, .10, .62))],
         "florzinha": [("pintura", flor), ("detalhe", move(bola, 0, 0, .02))], "laco": [("pintura", laco), ("detalhe", move(bola, 0, 0, .03, .85))],
         "pedrinha": [("brilho", gema), ("metal", relevo(roda(.20, 12), .05, .9))],
         "bolinhas": [("detalhe", junta([move(bola, x, z, 0, .6) for x, z in ((-.18, -.22), (.12, -.16), (-.05, .02), (.20, .12), (-.20, .22))]))]}
    for i, (n, ps) in enumerate(P.items()):
        G.malha(n, [(f"unhas_enfeites_{a}", m) for a, m in ps])
        G.no(n, n, ((i - 2.5) * .7, 0, 0))
    G.salvar(mao.SAIDA / "unhas_enfeites.glb")


formatos(); enfeites()
