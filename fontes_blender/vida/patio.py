"""As peças do pátio (estacionamento e drive-thru), leves e com a cor no vértice -> assets/modelos/patio/*.glb
A frente de cada uma é o +Z: é o lado virado pros carros.   python3 fontes_blender/vida/patio.py"""
import sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from comum import RAIZ, gravar
from praia import Peca, cor

PATIO = RAIZ / "assets/modelos/patio"
MARROM, CREME, VERMELHO, MOSTARDA = cor("#6B3A22"), cor("#FFF6E8"), cor("#C6302C"), cor("#F2B53A")
FERRO, PEDRA, AZUL, FOLHA = cor("#3E4A54"), cor("#CFC6B8"), cor("#2F7FC4"), cor("#5DA848")


def _base(p, r=.2):
    p.cone(r, r * .86, 0, .08, (0, 0), PEDRA, 10)


def placa_patio():
    """O "P" azul em cima, e o quadro onde o jogo escreve quantas vagas tem."""
    p = Peca()
    _base(p)
    p.cone(.045, .045, .06, 2.32, (0, 0), FERRO, 8)
    p.caixa((.66, .66, .07), (0, 2.1, .01), CREME)
    p.caixa((.58, .58, .02), (0, 2.1, .052), AZUL)
    p.caixa((.09, .42, .02), (-.1, 2.1, .068), CREME)  # o P
    for y in (2.27, 2.08):
        p.caixa((.2, .08, .02), (.03, y, .068), CREME)
    p.caixa((.08, .25, .02), (.13, 2.175, .068), CREME)
    p.caixa((1.02, .34, .06), (0, 1.33, .01), CREME)
    p.caixa((.95, .27, .02), (0, 1.33, .045), cor("#23333E"))
    return p


def poste_patio():
    p = Peca()
    _base(p, .19)
    p.cone(.06, .042, .06, 3.2, (0, 0), FERRO, 8)
    p.caixa((.06, .06, .62), (0, 3.2, .28), FERRO)
    p.caixa((.3, .09, .42), (0, 3.2, .62), FERRO, topo=.8)
    p.caixa((.24, .03, .36), (0, 3.145, .62), cor("#FFEFC2"))
    p.caixa((.13, .3, .02), (0, 1.5, .062), MOSTARDA)
    return p


def jardineira_patio():
    p = Peca()
    p.caixa((1.2, .34, .34), (0, .17, 0), cor("#B9774A"), topo=1.06)
    p.caixa((1.3, .05, .42), (0, .345, 0), CREME)
    p.caixa((1.14, .03, .28), (0, .37, 0), cor("#5B3B28"))
    for x, r, c in ((-.42, .17, VERMELHO), (-.14, .2, MOSTARDA), (.15, .18, cor("#F28CA8")), (.42, .19, VERMELHO)):
        p.bola(r, (x, .46, 0), FOLHA, 7, 4)
        for dx, dy, dz in ((-.07, .13, .08), (.08, .1, .1), (0, .17, -.05)):
            p.bola(.05, (x + dx, .46 + dy, dz), c, 5, 3)
    return p


def _lanche(p, x, y, z, e=1.0):
    p.caixa((.2 * e, .045 * e, .02), (x, y - .055 * e, z), cor("#E0973F"))
    p.caixa((.22 * e, .03 * e, .024), (x, y - .018 * e, z), FOLHA)
    p.caixa((.2 * e, .04 * e, .022), (x, y + .015 * e, z), cor("#7A4326"))
    p.caixa((.2 * e, .06 * e, .02), (x, y + .065 * e, z), cor("#E8A54B"), topo=.72)


def painel_menu():
    """O cardápio grande que se lê de dentro do carro: três quadros com lanche, batata e copo."""
    p = Peca()
    for x in (-.62, .62):
        p.caixa((.1, 1.0, .1), (x, .5, 0), FERRO)
    p.caixa((1.6, 1.12, .12), (0, 1.42, 0), MARROM)
    p.caixa((1.7, .14, .2), (0, 2.03, .02), VERMELHO)
    for x in (-.5, 0, .5):
        p.caixa((.44, .94, .02), (x, 1.42, .07), CREME)
        for k, y in enumerate((1.2, 1.12, 1.04)):
            p.caixa((.3 - .05 * k, .028, .012), (x, y, .084), cor("#B9A58C"))
    _lanche(p, -.5, 1.6, .09, 1.35)
    p.caixa((.2, .2, .024), (0, 1.52, .09), VERMELHO, topo=1.25)
    for k in range(5):
        p.caixa((.034, .18, .018), (-.09 + .045 * k, 1.68 + .02 * (k % 2), .086), MOSTARDA)
    p.caixa((.17, .3, .024), (.5, 1.55, .09), AZUL, topo=1.25)
    p.caixa((.24, .035, .03), (.5, 1.715, .09), cor("#FFFFFF"))
    p.caixa((.025, .16, .02), (.54, 1.79, .09), VERMELHO)
    return p


def totem_digital():
    """Tela alta e inclinada pro carro, com o alto-falante embaixo e a cobertura vermelha."""
    p = Peca()
    p.caixa((.78, .1, .5), (0, .05, 0), PEDRA)
    p.caixa((.62, 1.7, .2), (0, .95, -.04), cor("#2C3A45"))
    p.caixa((.54, .92, .02), (0, 1.26, .072), cor("#DDF3FA"))
    p.caixa((.54, .16, .024), (0, 1.64, .074), VERMELHO)
    _lanche(p, -.13, 1.4, .085, .9)
    p.caixa((.1, .15, .02), (.13, 1.41, .085), AZUL, topo=1.2)
    for k, c in enumerate((MOSTARDA, MOSTARDA)):
        p.caixa((.2, .13, .02), (-.13 + .26 * k, 1.17, .085), c)
    p.caixa((.46, .13, .02), (0, .94, .085), FOLHA)
    for y in (.62, .55, .48, .41):  # o alto-falante
        p.caixa((.34, .03, .02), (0, y, .07), cor("#8C99A3"))
    p.caixa((.86, .07, .62), (0, 1.86, .1), VERMELHO)
    p.caixa((.86, .1, .03), (0, 1.83, .4), CREME)
    return p


if __name__ == "__main__":
    PATIO.mkdir(parents=True, exist_ok=True)
    for f in (placa_patio, poste_patio, jardineira_patio, painel_menu, totem_digital):
        m = f().malha(.1)
        gravar(PATIO / (f.__name__ + ".glb"), {f.__name__: m}, "paleta_vertex")
        print(f.__name__, len(m["P"]) // 3, "triângulos")
