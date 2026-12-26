"""Pizza reformulada: o que fica em cima da bancada de massa (tábua redonda, caixa de massas, calha dos potes) e o suporte
de mesa em que a pizza é servida. Medidas de verdade (o kit não passa pela escala 0,85 dos móveis); pivô no tampo/na mesa.
Uso: python fontes_blender/pizzaria/kit_bancada.py"""
import pathlib, sys
import numpy as np
RAIZ = pathlib.Path(__file__).resolve().parents[2]
sys.path[:0] = [str(RAIZ / "fontes_blender" / "esportes"), str(RAIZ / "fontes_blender" / "estudio")]
from base import Modelo

MADEIRA = "#D9A668"
ESCURA = "#A8703C"
MASSA = "#F3DFB6"


def kit():
    m = Modelo("kit_bancada_pizza", "assets/modelos/loja/pizzaria/kit_bancada_pizza.glb",
               {"tampo": ("#E2B173", 0, .5, "madeira_larga"), "pedra": ("#E9E6E0", 0, .35, None), "metal": ("#B9BFC4", .3, .4, None)}, sombra=.5, alcance=.08)
    # pedra de abrir massa embaixo da tábua
    m.caixa("pedra", (.60, .006, .40), base=(.0, 0, .065), ch=.003)
    # tábua redonda com filete
    m.torno("tampo", [(0, 0), (.210, 0), (.217, .004), (.217, .010), (.211, .014), (.200, .0135), (.196, .012), (0, .012)], (0, .006, .055), 40)
    # caixa de descanso com quatro bolas de massa
    m.caixa("atlas", (.25, .008, .25), base=(-.43, .002, .06), ch=.003, cor=ESCURA)
    for x, z, a, b in ((-.43, -.061, .25, .012), (-.43, .181, .25, .012), (-.551, .06, .012, .23), (-.309, .06, .012, .23)):
        m.caixa("atlas", (a, .038, b), base=(x, .002, z), ch=.004, cor=MADEIRA)
    for x in (-.485, -.375):
        for z in (.003, .117):
            m.torno("atlas", [(0, 0), (.034, 0), (.044, .010), (.045, .020), (.036, .036), (.018, .044), (0, .046)], (x, .010, z), 18, cor=MASSA)
    # calha dos potes na beirada de trás
    m.caixa("metal", (1.15, .010, .115), base=(0, .001, -.225), ch=.004)
    m.caixa("metal", (1.15, .030, .010), base=(0, .001, -.285), ch=.003)
    # farinheiro
    m.torno("metal", [(0, 0), (.030, 0), (.033, .004), (.033, .070), (.028, .078), (.020, .086), (0, .088)], (.30, .002, .20), 18)
    m.exportar()


def suporte():
    m = Modelo("suporte_pizza", "assets/modelos/loja/pizzaria/suporte_pizza.glb",
               {"tampo": ("#C98F52", 0, .5, "madeira_larga"), "metal": ("#3D3A3A", .35, .45, None)}, sombra=.45, alcance=.08)
    m.torno("tampo", [(0, .078), (.196, .078), (.203, .082), (.203, .088), (.197, .092), (0, .092)], (0, 0, 0), 40)
    m.tubo("metal", [(.115 * np.cos(t), .074, .115 * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 24, endpoint=False)], .005, 6, fechado=True)
    m.tubo("metal", [(.135 * np.cos(t), .005, .135 * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 24, endpoint=False)], .005, 6, fechado=True)
    for k in range(3):
        t = k * 2 * np.pi / 3 + np.pi / 2
        c, s = np.cos(t), np.sin(t)
        m.tubo("metal", [(.115 * c, .074, .115 * s), (.095 * c, .040, .095 * s), (.135 * c, .005, .135 * s)], .0055, 6)
    m.exportar()


kit()
suporte()
