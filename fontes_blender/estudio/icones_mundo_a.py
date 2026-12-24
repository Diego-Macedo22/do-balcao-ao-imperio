"""Ícones dos ingredientes do lote A (sushi, massas, wok): os modelos de pratos_mundo_a.py na câmera, luz e
adesivo de icones.py. O nome do arquivo é o nome do INGREDIENTE no jogo, não o do modelo.
Uso (Blender como módulo): python fontes_blender/estudio/icones_mundo_a.py [ids...]"""
import os, pathlib, sys, tempfile
import numpy as np
import icones
import pratos_mundo_a as mundo
from base import Modelo, giro
from icones import u, INCL, DE_PE
from icones_pratos import cor_do_estudio
from pratos import Junta, bola, mistura, suave

P = "produtos/lanchonete/"
A = os.path.join(tempfile.mkdtemp(), "")
PI2 = 2 * np.pi


# --- apoios que só existem no ícone ----------------------------------------------------------------
def curto(fn, k, grosso=1.0):
    """O mesmo modelo mais curto no comprimento: tira de 19 cm some em 40 px."""
    def exportar(m, ver=True):
        for p in m.pecas:
            p["P"] = p["P"] * [k, grosso, grosso]
        m.caminho = pathlib.Path(A + fn.__name__ + ".glb")
        return original(m)
    original, Modelo.exportar = Modelo.exportar, exportar
    try:
        fn()
    finally:
        Modelo.exportar = original


def apoio(id, rug=.42, **kw):
    return Modelo(id, A + id + ".glb", {"atlas": ("#FFFFFF", 0.0, rug, None)}, sombra=.5, alcance=.02, **kw)


def pepino():
    """Pepino cortado com duas rodelas na frente."""
    m = apoio("pepino")
    n = 24
    def corte(x, r, rot, y, z):
        for r0, r1, h, c in ((1, .90, 0, "#4C8A2C"), (.90, .55, .0002, "#CFE3A0"), (.55, 0, .0003, "#B4D27C")):
            m.torno("atlas", [(r * r0, h), (r * r1, h)] if r1 else [(r * r0, h), (0, h)], (x, y, z), lados=n, rot=rot, cor=c)
        R = giro(*rot)
        for k in range(8):
            a = k * PI2 / 8
            Q, F = bola(r * .15, .0004, r * .055, 7, 1)
            m.malha("atlas", Q, F, np.array([x, y, z]) + R @ [r * .42 * np.cos(a), .0006, r * .42 * np.sin(a)], rot=R @ giro(0, -np.degrees(a), 0), cor="#F3EDC4", faz_sombra=False)
    r = .016
    casca_ = lambda L: mistura("#1F5A1C", "#3C8030", .5 + .5 * np.sign(np.cos(8 * np.arctan2(L[:, 2], L[:, 0])))) * np.ones((len(L), 1))
    m.torno("atlas", [(0, -.066), (.007, -.065), (.0125, -.060), (.0155, -.050), (r, -.036), (r, 0)], (.016, r, -.008), lados=n, rot=(0, 25, -90), cor=casca_, lim=60)
    corte(.016, r, (0, 25, -90), r, -.008)
    for x, z, y, rot in ((.026, .016, .0095, (62, 20, 0)), (.004, .024, .0060, (28, 0, 0))):
        m.torno("atlas", [(r, -.005), (r, 0)], (x, y, z), lados=n, rot=rot, cor="#2A6422")
        corte(x, r, rot, y, z)
    m.exportar()


def abacate():
    """Metade de abacate com caroço, de frente pra câmera."""
    m = apoio("abacate", .4)
    n = 34
    t = np.arange(n) * PI2 / n
    r = 1 + .30 * np.maximum(np.sin(t), 0) ** 3 - .06 * np.cos(2 * t)
    c = np.stack([.030 * r * np.cos(t) * (1 - .16 * np.maximum(np.sin(t), 0)), np.zeros(n), -.034 * r * np.sin(t)], 1)
    aneis = [(.35, -.024), (.72, -.019), (.93, -.009), (1.0, -.002), (.985, 0), (.93, .0004), (.85, .0002), (.40, 0)]
    Q, F = mundo.casca([c * k + [0, y, 0] for k, y in aneis])
    R = giro(38, 0, 0) @ giro(0, -14, 0)
    m.malha("atlas", Q, F, (0, .03, 0), rot=R, lim=50, cor=lambda L, C=mundo.aneis_cor(("#24401A", "#24401A", "#2C4C1E", "#2C4C1E", "#3A5F24", "#86AE3E", "#CBD268", "#E3D878"), n): C)
    Q, F = bola(.0150, .0120, .0150, 16, 6)
    m.malha("atlas", Q, F, np.array([0, .03, 0]) + R @ [0, .002, .010], rot=R, lim=180, cor=lambda L: mistura("#5A2E14", "#9C5C2C", suave(-.002, .012, L[:, 1])))
    m.exportar()


def caldo():
    """Caldo âmbar com olhinhos de gordura e cebolinha (dentro da tigela_sopa)."""
    m = Modelo("caldo", A + "caldo.glb", {"caldo": ("#B4641A", 0.0, .12, None), "gota": ("#E39A34", 0.0, .1, None)}, sombra=.4, alcance=.03, chao=False)
    m.torno("caldo", [(.0885, .0590), (.080, .0600), (0, .0600)], lados=34, lim=60)
    for i in range(13):
        a, q = i * 2.39996, .066 * np.sqrt((i + .5) / 13)
        e = (.0085, .0055, .0070, .0045)[i % 4]
        m.torno("gota", [(e, .0601), (e * .8, .0606), (0, .0607)], (q * np.cos(a), 0, q * np.sin(a)), lados=14, lim=180, faz_sombra=False)
    j = Junta()
    for i in range(8):
        a, q = i * 2.39996 + 1.1, .058 * np.sqrt((i + .5) / 8)
        mundo._argola(j, (q * np.cos(a), .0595, q * np.sin(a)), giro(8, i * 40, 6), .0070, .0045, ("#3E8A2C", "#5BA437")[i % 2], nl=10)
    j.solta(m, lim=50)
    m.exportar()


APOIOS = [pepino, abacate, caldo, lambda: curto(mundo.kani_bastao, .40), lambda: curto(mundo.cream_cheese_tira, .52)]
K, C = A + "kani_bastao.glb", A + "cream_cheese_tira.glb"
N, G = P + "nhoque_unidade.glb", P + "guanciale_cubo_cru.glb"
# posições na régua do Blender (x, −z, y)
ICONES = {
    "arroz_sushi": u(P + "arroz_sushi_monte.glb"), "nori": u(P + "nori_folha.glb", (30, 0, 24)), "salmao": u(P + "salmao_bloco.glb", (14, 0, 30)), "pepino": u(A + "pepino.glb"),
    "kani": [(K, (0, .010, 0), (0, 0, 28), 1), (K, (.004, -.012, 0), (0, 0, 28), 1), (K, (.002, -.001, .0145), (0, 0, 22), 1)], "abacate": u(A + "abacate.glb"),
    "cream_cheese": [(C, (0, .009, 0), (0, 0, 24), 1), (C, (.003, -.009, 0), (0, 0, 24), 1), (C, (.002, .0, .0138), (0, 0, 40), 1)],
    "gergelim": u(P + "gergelim_potinho.glb"), "espaguete": u(P + "espaguete_cru.glb", (0, 38, 0)), "molho_pomodoro": u(P + "molho_pomodoro_potinho.glb"),
    "pesto": u(P + "pesto_potinho.glb"), "gema_pecorino": u(P + "gema_pecorino_potinho.glb"),
    "guanciale": [(G, (-.013, .004, 0), (0, 0, 20), 1), (G, (.013, .002, 0), (0, 0, -18), 1), (G, (.001, .0, .0225), (0, 0, 38), 1)], "pecorino": u(P + "pecorino_pedaco.glb", (0, 0, -25)),
    "nhoque": [(N, (-.013, .006, 0), (0, 0, 25), 1), (N, (.014, .004, 0), (0, 0, -20), 1), (N, (.001, -.014, 0), (0, 0, 8), 1), (N, (.001, .001, .0135), (8, 0, 40), 1)],
    "macarrao_lamen": u(P + "lamen_ninho.glb", (12, 0, 0)), "chashu": u(P + "chashu_fatia.glb", (28, 0, 15)), "ovo_ajitama": u(P + "ovo_ajitama.glb", (12, 0, 25)),
    "cebolinha": u(P + "cebolinha_monte.glb"), "caldo_lamen": [(P + "tigela_sopa.glb", (0, 0, 0), (0, 0, 0), 1), (A + "caldo.glb", (0, 0, 0), (0, 0, 0), 1)],
    "macarrao_yakisoba": u(P + "yakisoba_ninho.glb", (12, 0, 0)), "carne_tirinhas": u(P + "carne_tirinhas_cru.glb", (16, 0, 0)), "brocolis": u(P + "brocolis.glb"),
    "repolho": u(P + "repolho_monte.glb", (10, 0, 0)), "camarao": u(P + "camarao_pronto.glb", (24, 0, 15)), "ervilha": u(P + "ervilha_monte.glb", (8, 0, 0)),
    "espinafre": u(P + "espinafre_monte.glb", (8, 0, 0)), "broto_feijao": u(P + "broto_monte.glb", (10, 0, 0)), "bulgogi": u(P + "bulgogi_monte.glb", (12, 0, 0)),
    "gochujang": u(P + "gochujang_potinho.glb"), "shoyu": u(P + "shoyu_garrafinha.glb", DE_PE), "cenoura_tirinhas": u(P + "cenoura_tirinhas_monte.glb", (10, 0, 0)),
    "gengibre": [(P + "gengibre_monte.glb", (-.006, .004, 0), (0, 0, 0), 1), (P + "wasabi_bolinha.glb", (.020, -.014, 0), (0, 0, 0), .95)],
    "ovo_mexido": u(P + "ovo_mexido_monte.glb", (10, 0, 0)), "ovo_bibimbap": u(P + "ovo_frito.glb", INCL),
}

if __name__ == "__main__":
    icones.AO_IMPORTAR.append(cor_do_estudio)
    for f in APOIOS:
        f()
    for n, pecas in ICONES.items():
        if len(sys.argv) < 2 or n in sys.argv[1:]:
            icones.render(n, pecas, os.path.join(icones.RAIZ, "assets/ui/icones", n + ".png"))
