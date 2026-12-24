"""Jukebox e liquidificador refeitos com a mesma forma, medida e nós, dentro do orçamento (tinham 55.296 e 15.340 triângulos:
cada luzinha era uma esfera de 1.472). O código procura: led* (jukebox); copo, conteudo, tampa, puxador, luz0..2 (liquidificador).
Uso (Blender como módulo): python fontes_blender/estudio/pesados.py [ids...]"""
import sys
import numpy as np
from base import Modelo, CROMADO
from pratos import bola, COZ

VERMELHO, PRETO = "#CB4040", "#2E2F33"


def esfera(m, comp, p, r, nl=10, na=4, **kw):
    P, F = bola(*r, nl, na)
    return m.malha(comp, P, F, p, lim=180, **kw)


def jukebox():
    m = Modelo("jukebox", "assets/modelos/decoracao/jukebox.glb", {
        "pintura": (VERMELHO, 0.0, .40, None), "detalhe": ("#FBF1E0", 0.0, .4, None), "madeira": ("#8A5836", 0.0, .5, "madeira_media"),
        "metal": CROMADO, "led": ("#FFE9AE", 0.0, .45, None), "disco": ("#26282C", .2, .28, None)}, sombra=.40, alcance=.13)
    m.caixa("madeira", (.76, .14, .46), (0, .07, 0), ch=.035, seg=2, veio="x")
    m.caixa("pintura", (.74, 1.02, .44), (0, .62, 0), ch=.075, seg=3, malha=.4)
    esfera(m, "pintura", (0, 1.12, 0), (.37, .26, .22), 36, 12)
    # vitrine com o disco e o braço
    m.moldura("detalhe", (.46, .36), (.40, .30), .035, (0, .93, .2005), eixo="z", ch=.010, seg=1)
    m.caixa("atlas", (.41, .31, .018), (0, .93, .222), ch=.0, cor="#BFE3DA", fora=("z-",))
    m.cilindro("disco", .135, .012, (0, .93, .230), eixo="z", lados=28, ch=.003, seg=1, tampas=(False, True))
    m.torno("atlas", [(.104, 0), (.100, .0010), (.096, 0)], (0, .93, .2422), eixo="z", lados=26, cor="#4A4D54", faz_sombra=False)
    m.cilindro("atlas", .050, .004, (0, .93, .2415), eixo="z", lados=20, ch=0, cor="#E4572E", tampas=(False, True))
    m.cilindro("metal", .007, .008, (0, .93, .244), eixo="z", lados=8, ch=0, tampas=(False, True))
    m.caixa("metal", (.018, .17, .010), (.15, 1.01, .248), ch=.003, seg=1, rot=(0, 0, -35))
    m.cilindro("metal", .018, .020, (.198, 1.079, .236), eixo="z", lados=12, ch=.003, seg=1, tampas=(False, True))
    # botões, moedeiro, grade do alto-falante
    for x, c in zip((-.16, -.08, 0, .08, .16), ("#E4572E", "#F2B33D", "#7FA287", "#7FC3CF", "#E9A6B4")):
        m.torno("metal", [(.034, 0), (.032, .005), (.028, .006)], (x, .705, .2195), eixo="z", lados=14, lim=50)
        P, F = bola(.029, .029, .016, 12, 4)
        F = [f for f in F if np.mean([P[i][2] for i in f]) > -.004]
        m.malha("atlas", P, F, (x, .705, .226), cor=c, lim=80)
    m.caixa("metal", (.07, .09, .020), (.26, .705, .230), ch=.006, seg=1)
    m.caixa("atlas", (.010, .045, .004), (.26, .72, .2412), ch=0, cor=PRETO, fora=("z-",))
    m.caixa("atlas", (.52, .44, .030), (0, .46, .220), ch=.010, seg=1, cor="#7A3322")
    for k in range(7):
        m.caixa("detalhe", (.030, .40, .014), (-.21 + .07 * k, .46, .238), ch=.0035, seg=1, fora=("z-",))
    for k in range(5):
        m.caixa("detalhe", (.48, .026, .014), (0, .30 + .085 * k, .240), ch=.0035, seg=1, fora=("z-",))
    # luzes (o código acende cada nó led*)
    for s in (-1, 1):
        no = "led_lado-1" if s < 0 else "led_lado1"
        m.pivo(no, (s * .345, .64, .215))
        m.caixa("led", (.034, .96, .018), (s * .345, .64, .215), ch=.006, seg=1, no=no)
    for k in range(25):
        a = np.pi * k / 24
        p = (.335 * np.cos(a), 1.12 + .235 * np.sin(a), .215)
        m.pivo(f"led_arco{k}", p)
        esfera(m, "led", p, (.042, .022, .018), 8, 3, no=f"led_arco{k}", faz_sombra=False)
    m.exportar("pesos")


def liquidificador():
    m = Modelo("liquidificador", COZ + "liquidificador.glb", {
        "pintura": (VERMELHO, 0.0, .40, None), "detalhe": ("#FBF1E0", 0.0, .4, None), "metal": CROMADO, "borracha": (PRETO, 0.0, .5, None),
        "conteudo": ("#F0B8C0", 0.0, .4, None), "vidro": ("#D3ECE8", 0.0, .06, None), "botao": ("#E4572E", 0.0, .4, None)}, alcance=.16)
    m.alfa["vidro"] = .34
    # base com pezinhos, colar cromado, botão com marcador e luzes
    m.caixa("pintura", (.36, .32, .32), (0, .16, 0), ch=.058, seg=3, topo=(.94, .94))
    for x in (-.12, .12):
        for z in (-.10, .10):
            m.cilindro("borracha", .024, .012, (x, 0, z), lados=10, ch=0, tampas=(False, False))
    m.torno("metal", [(.138, .312), (.136, .326), (.126, .336), (.112, .338)], lados=28, lim=50)
    m.cilindro("metal", .062, .012, (0, .17, .144), eixo="z", lados=22, ch=.003, seg=1, tampas=(False, True))
    m.cilindro("detalhe", .055, .028, (0, .17, .154), eixo="z", lados=20, ch=.005, seg=1, tampas=(False, True))
    m.caixa("botao", (.012, .034, .006), (0, .192, .183), ch=.002, seg=1, fora=("z-",))
    for i, (x, c) in enumerate(((-.09, "#7FA287"), (0, "#F2B33D"), (.09, "#E4572E"))):
        m.pivo(f"luz{i}", (x, .275, .154))
        esfera(m, "atlas", (x, .275, .1535), (.018, .018, .010), 10, 4, no=f"luz{i}", cor=c)
    # copo de vidro com a alça: tremem juntos
    m.pivo("copo", (0, .56, 0))
    n = 26
    m.torno("vidro", [(.105, .332), (.116, .336), (.155, .788), (.151, .790), (.112, .345)], lados=n, lim=60, no="copo", faz_sombra=False)
    al = [(.142, .725, 0), (.178, .722, 0), (.206, .695, 0), (.224, .640, 0), (.231, .560, 0), (.224, .485, 0), (.206, .430, 0), (.176, .402, 0), (.118, .400, 0)]
    m.tubo("detalhe", al, [.015, .0165, .0165, .017, .0175, .017, .0165, .0165, .015], lados=8, no="copo")
    for k in range(4):
        y = .44 + .08 * k
        r = .116 + (y - .336) / .452 * .039
        m.caixa("detalhe", (.050, .010, .004), (0, y, r + .001), ch=0, no="copo", rot=(-5, 0, 0), fora=("z-",))
    m.pivo("conteudo", (0, .51, 0))
    m.torno("conteudo", [(.0, .343), (.106, .344), (.134, .670), (.131, .680), (.06, .684), (0, .682)], lados=n, lim=50, no="conteudo")
    m.torno("metal", [(.030, .344), (.012, .352), (.010, .362), (0, .364)], lados=10, lim=50, no="conteudo")
    m.pivo("tampa", (0, .805, 0))
    m.torno("borracha", [(.146, .776), (.158, .782), (.160, .790), (.160, .820), (.154, .828), (.06, .831), (0, .831)], lados=n, lim=40, no="tampa")
    m.pivo("puxador", (0, .845, 0))
    m.torno("botao", [(.045, .826), (.045, .846), (.040, .862), (.024, .873), (0, .875)], lados=18, lim=60, no="puxador")
    m.exportar("pesos")


if __name__ == "__main__":
    for f in (jukebox, liquidificador):
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
