"""Porta de aço da frente da loja (`porta`). Sai em três nós, que `src/loja/porta.gd` põe no lugar e anima:
  trilhos  parado: guias, soleira, suportes e o eixo do rolo
  lamina   uma lâmina, com o encaixe de baixo na origem e o de cima em y = PASSO (o código repete e enrola)
  barra    a barra de baixo com as alças, com o pé na origem
O pano corre em z = PANO, rente ao lado de dentro da parede da frente (z = 0). As medidas daqui e as de porta.gd são as
mesmas: mudou uma, muda a outra. Uso: python3 fontes_blender/portas/porta_enrolar.py"""
import pathlib, sys
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "estudio"))
from base import Modelo, linear  # noqa: E402

PASSO = .08  # de uma lâmina à outra
PANO = -.045
LARG = 1.94  # do pano; o vão tem 2,0
GUIA = 2.56  # altura do trilho
EIXO = (2.80, -.23)  # y, z do meio do rolo
BARRA = .10

ACAB = {
    "metal": ("#CDD4D8", .35, .38, "metal_escovado"),
    "estrutura": ("#566069", .35, .45, None),
    "borracha": ("#33353A", 0.0, .8, None),
    "pintura": ("#E4572E", 0.0, .45, None),
    "puxador": ("#D9A845", .5, .3, None),
}


def cx(m, comp, x, y, z, ch=.004, seg=1, **kw):
    return m.caixa(comp, (x[1] - x[0], y[1] - y[0], z[1] - z[0]), pos=((x[0] + x[1]) / 2, (y[0] + y[1]) / 2, (z[0] + z[1]) / 2), ch=ch, seg=seg, **kw)


def lamina(m):
    """Corte em meia-cana, barriga pra rua; o encaixe fica mais escuro, e é ele que desenha as listras de longe."""
    sobra = .0025  # uma entra um tico na outra: sem isso vaza luz pela emenda
    barriga = [(.0145 * np.sin(np.pi * t) ** .8, -sobra + (PASSO + 2 * sobra) * t) for t in np.linspace(0, 1, 7)]
    costas = [(-.0075, PASSO + sobra), (-.0035, PASSO * .80), (-.0035, PASSO * .20), (-.0075, -sobra)]

    def tom(p):
        t = np.clip(-p[:, 0] / PASSO, 0, 1)
        k = .50 + .50 * np.clip(np.minimum(t, 1 - t) / .20, 0, 1) ** .7
        return np.outer(k, np.ones(3))
    m.perfil("metal", barriga + costas, LARG, ch=0, no="lamina", cor=tom, lim=50)


def barra(m):
    no = dict(no="barra")
    z0 = -.024
    cx(m, "estrutura", (-LARG / 2, LARG / 2), (.012, BARRA), (z0, -z0), .007, 2, **no)
    cx(m, "borracha", (-LARG / 2, LARG / 2), (0, .016), (-.015, .015), .003, **no)
    cx(m, "metal", (-LARG / 2 + .05, LARG / 2 - .05), (.072, .084), (z0 - .004, -z0 + .004), .002, **no)  # friso
    for s in (-1, 1):  # dos dois lados: a de dentro e a da rua
        z = s * -z0
        for x in (-.42, .42):
            for d in (-.085, .085):
                m.cilindro("estrutura", .017, .006, base=(x + d, .044, z if s > 0 else z - .006), eixo="z", lados=10, ch=.002, seg=1, **no)
            m.tubo("pintura", [(x - .085, .044, z), (x - .082, .044, z + s * .030), (x - .062, .044, z + s * .042),
                               (x + .062, .044, z + s * .042), (x + .082, .044, z + s * .030), (x + .085, .044, z)], .0115, lados=8, **no)
        m.cilindro("puxador", .025, .010, base=(0, .044, z if s > 0 else z - .010), eixo="z", lados=16, ch=.003, seg=1, **no)
        cx(m, "borracha", (-.003, .003), (.034, .054), sorted((z + s * .008, z + s * .0112)), 0, **no)  # a fenda da chave


def trilhos(m):
    no = dict(no="trilhos")
    for s in (-1, 1):
        lado = lambda a, b: sorted((s * a, s * b))
        cx(m, "estrutura", lado(1.005, 1.045), (0, GUIA + .07), (-.092, -.001), .004, **no)  # fundo do U
        for z, alto in (((-.092, -.076), GUIA), ((-.017, -.001), GUIA + .07)):  # as duas abas; a da rua passa da viga
            cx(m, "estrutura", lado(.925, 1.010), (0, alto), z, .004, **no)
        for y in (.25, 1.28, GUIA - .22):  # orelha com parafuso
            cx(m, "estrutura", lado(1.04, 1.085), (y - .035, y + .035), (-.014, -.001), .004, **no)
            m.cilindro("metal", .011, .008, base=(s * 1.064, y, -.022), eixo="z", lados=6, ch=.002, seg=1, **no)
        # boca do trilho aberta, por onde o pano entra
        m.caixa("estrutura", (.085, .07, .012), pos=(s * .9675, GUIA + .022, -.103), rot=(-32, 0, 0), ch=.003, seg=1, **no)
        # suporte do rolo: chapa com a ponta redonda
        y, z = EIXO
        t = np.linspace(np.pi / 2, 3 * np.pi / 2, 9)  # a volta de trás
        chapa = [(-.001, y - .19), (-.001, y + .165)] + [(z + .172 * np.cos(a), y + .165 * np.sin(a)) for a in t]
        m.perfil("estrutura", chapa, .022, x=s * 1.030, ch=.003, seg=1, **no)
        m.cilindro("metal", .045, .016, base=(s * 1.041 if s > 0 else -1.057, y, z), eixo="x", lados=16, ch=.004, seg=1, **no)
        m.cilindro("puxador", .018, .010, base=(s * 1.057 if s > 0 else -1.067, y, z), eixo="x", lados=6, ch=.002, seg=1, **no)
    m.cilindro("metal", .036, 2.04, base=(-1.02, *EIXO), eixo="x", lados=12, ch=0, tampas=(False, False), **no)
    cx(m, "estrutura", (-1.0, 1.0), (0, .008), (-.092, -.002), .003, **no)  # soleira


if __name__ == "__main__":
    m = Modelo("porta", "assets/modelos/loja/lanchonete/porta.glb", ACAB, sombra=0.0, chao=False)
    trilhos(m)
    lamina(m)
    barra(m)
    m.exportar("pesos")
