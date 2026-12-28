"""Drive-thru: três carros (frente em +X, rodas soltas pra girar), o totem de pedido e a placa da entrada (frente em +Z).
A cor do carro é o componente `pintura`. O motorista senta no vazio "motorista"; a janela dele (lado -Z, o esquerdo) vem aberta.
Uso: python3 fontes_blender/estudio/drive_thru.py [ids...]"""
import pathlib, sys
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from base import Modelo, contorno, curva

ACAB = {"pintura": ("#FFFFFF", .1, .32, None), "detalhe": ("#F6F1E7", .1, .35, None), "vidro": ("#CFEAF2", 0, .1, None),
        "escuro": ("#3A3D45", .1, .6, None), "cromado": ("#D9DEE2", .6, .25, None),
        "banco": ("#C98E5B", 0, .7, None), "luz": ("#FFF3C4", 0, .3, None), "luz_freio": ("#D8402F", 0, .35, None)}


def cx(m, comp, x, y, z, ch=.012, seg=2, **kw):
    t = [b - a for a, b in (x, y, z)]
    return m.caixa(comp, t, [(a + b) / 2 for a, b in (x, y, z)], ch=ch, seg=seg, **kw)


def perfil_z(m, comp, pts, z0, z1, ch=.05, seg=3, **kw):
    """Silhueta de lado (x, y) esticada na largura."""
    return m.prisma(comp, [(x, -y) for x, y in pts], z1 - z0, (0, 0, z0), ch=ch, seg=seg, eixo="z", **kw)


def arco(cxr, r, y0, n=8):
    """Caixa da roda, da frente pra trás, por baixo da carroceria."""
    a0 = np.arcsin(min((y0 - .3) / r, .99))
    return [(cxr + r * np.cos(t), .3 + r * np.sin(t)) for t in np.linspace(a0, np.pi - a0, n)]


def roda(m, nome, x, z, r=.3, larg=.2):
    m.pivo(nome, (x, r, z))
    fora = 1 if z > 0 else -1
    z0 = z - larg / 2
    m.cilindro("atlas", r, larg, (x, r, z0), "z", 14, ch=.045, seg=2, no=nome, cor="#2B2C31")
    zf = z + fora * larg / 2
    m.cilindro("atlas", r * .6, .024, (x, r, zf - .012), "z", 12, ch=.008, seg=1, no=nome, cor="#D9DEE2")
    m.cilindro("atlas", r * .17, .024, (x, r, zf - .012 + fora * .012), "z", 8, ch=0, no=nome, cor="#3A3D45")
    for k in range(4):
        a = k * np.pi / 2
        m.cilindro("atlas", r * .1, .016, (x + r * .38 * np.cos(a), r + r * .38 * np.sin(a), zf - .008 + fora * .01), "z", 6, ch=0, no=nome, cor="#3A3D45")

def vidro(m, a, b, c, d):
    """Vidro de quatro cantos, visto dos dois lados."""
    m.malha("vidro", [a, b, c, d], [(0, 1, 2, 3)], faz_sombra=False)
    m.malha("vidro", [a, b, c, d], [(3, 2, 1, 0)], faz_sombra=False)


def carro(id, comp, eixos, corpo, cab, teto_cor="pintura", larg=1.5, extra=None):
    """corpo: contorno de cima (x, y) da frente pra trás; cab: (x para-brisa embaixo, em cima, x traseira em cima, embaixo, alto)."""
    m = Modelo(id, f"assets/modelos/veiculos/{id}.glb", ACAB, sombra=.45, alcance=.3)
    m.alfa["vidro"] = .32
    W, y0, cinto = larg / 2, .2, .8
    fx, tx = comp / 2, -comp / 2
    e1, e2 = eixos
    baixo = [(tx + .05, y0)] + [(x, y) for x, y in arco(e2, .37, y0)][::-1] + [(x, y) for x, y in arco(e1, .37, y0)][::-1] + [(fx - .05, y0)]
    perfil_z(m, "pintura", baixo + corpo, -W, W, ch=.055, seg=3, ang=24)
    cx(m, "escuro", (tx + .1, fx - .1), (.16, .3), (-W + .12, W - .12), ch=.02)  # assoalho: fecha as caixas de roda
    # para-choques
    for x, s in ((fx, 1), (tx, -1)):
        cx(m, "cromado", (min(x - s * .05, x + s * .05), max(x - s * .05, x + s * .05)), (.27, .4), (-W + .06, W - .06), ch=.04, seg=3)
        cx(m, "detalhe", (min(x + s * .045, x + s * .06), max(x + s * .045, x + s * .06)), (.295, .375), (-.16, .16), ch=.004, seg=1)
    # faróis, grade e lanternas
    for z in (-1, 1):
        m.cilindro("cromado", .125, .05, (fx - .05, .585, z * (W - .24)), "x", 16, ch=.015)
        m.cilindro("luz", .095, .05, (fx - .035, .585, z * (W - .24)), "x", 16, ch=.02)
        cx(m, "luz_freio", (tx - .02, tx + .04), (.5, .66), (min(z * (W - .3), z * (W - .12)), max(z * (W - .3), z * (W - .12))), ch=.015)
    for k in range(3):
        cx(m, "cromado", (fx - .03, fx + .012), (.5 + k * .055, .525 + k * .055), (-W + .44, W - .44), ch=.006, seg=1)
    # cabine: teto, colunas e vidros
    a0, a1, b1, b0, alto = cab
    V = W - .09
    esp = .075
    perfil_z(m, teto_cor, curva([(a1 + .05, alto - esp), (a1 - .02, alto - .01), (a1 - .3, alto + .02), (b1 + .3, alto + .02), (b1 + .02, alto - .01), (b1 - .05, alto - esp)], .02, 3), -V, V, ch=.035, seg=3)
    meio = (a1 + b1) / 2 - .06
    for s in (-1, 1):
        z0, z1 = (V - .055, V) if s > 0 else (-V, -V + .055)
        for p in ([(a0, cinto - .04), (a0 - .1, cinto - .04), (a1 - .06, alto - .04), (a1 + .04, alto - .04)],
                  [(meio + .05, cinto - .04), (meio - .05, cinto - .04), (meio - .05, alto - .04), (meio + .05, alto - .04)],
                  [(b0 + .13, cinto - .04), (b0, cinto - .04), (b1 - .04, alto - .04), (b1 + .09, alto - .04)]):
            perfil_z(m, "pintura", p, z0, z1, ch=.012, seg=2)
        z = s * (V - .027)
        frente = [(a0 - .09, cinto - .02, z), (meio + .04, cinto - .02, z), (meio + .04, alto - .06, z), (a1 - .05, alto - .06, z)]
        if s > 0:
            vidro(m, *frente)
        else:  # o vidro do motorista está arriado: só a beiradinha aparece
            vidro(m, frente[0], frente[1], (frente[1][0], cinto + .05, z), (frente[0][0] - .02, cinto + .05, z))
        vidro(m, (meio - .04, cinto - .02, z), (b0 + .12, cinto - .02, z), (b1 + .08, alto - .06, z), (meio - .04, alto - .06, z))
        # retrovisor, maçaneta e a linha da porta
        cx(m, "pintura", (a0 - .2, a0 - .08), (cinto + .04, cinto + .16), (min(s * W, s * (W + .11)), max(s * W, s * (W + .11))), ch=.03, seg=2)
        cx(m, "cromado", (meio + .1, meio + .27), (cinto - .13, cinto - .095), (min(s * (W - .005), s * (W + .02)), max(s * (W - .005), s * (W + .02))), ch=.008)
        for x in (a0 - .06, meio):
            cx(m, "escuro", (x - .006, x + .006), (.3, cinto - .02), (min(s * (W - .01), s * (W + .002)), max(s * (W - .01), s * (W + .002))), ch=0, faz_sombra=False)
        cx(m, "detalhe", (e2 + .42, e1 - .42), (.3, .345), (min(s * (W - .01), s * (W + .014)), max(s * (W - .01), s * (W + .014))), ch=.005)
    vidro(m, (a0 - .04, cinto - .02, -V + .05), (a0 - .04, cinto - .02, V - .05), (a1 + .0, alto - .06, V - .05), (a1 + .0, alto - .06, -V + .05))
    vidro(m, (b0 + .05, cinto - .02, V - .05), (b0 + .05, cinto - .02, -V + .05), (b1 + .0, alto - .06, -V + .05), (b1 + .0, alto - .06, V - .05))
    # por dentro: bancos, painel e volante
    for z in (-.33, .33):
        cx(m, "banco", (meio - .1, meio + .06), (cinto - .1, alto - .32), (z - .23, z + .23), ch=.05, seg=3)
    cx(m, "escuro", (a0 - .3, a0 - .08), (cinto - .08, cinto + .05), (-V + .07, V - .07), ch=.03)
    t = np.arange(14) * 2 * np.pi / 14
    c, r = np.array([a0 - .36, cinto + .12, -.33]), .14
    m.tubo("escuro", [c + r * (np.cos(k) * np.array([0, 0, 1]) + np.sin(k) * np.array([-.45, .89, 0])) for k in t], .018, 6, fechado=True)
    m.vazio("motorista", (meio + .16, cinto - .28, -.33))
    for nome, x, z in (("roda_fe", e1, -W + .1), ("roda_fd", e1, W - .1), ("roda_te", e2, -W + .1), ("roda_td", e2, W - .1)):
        roda(m, nome, x, z)
    if extra:
        extra(m, W, tx, fx)
    m.exportar()


def carro_compacto():
    """Fusquinha: tudo redondo, teto claro."""
    carro("carro_compacto", 3.0, (.95, -.95),
          curva([(1.5, .42), (1.42, .74), (1.05, .83), (.6, .84), (-.9, .84), (-1.3, .8), (-1.5, .5)], .12, 4), (.62, .3, -.72, -1.05, 1.5), "detalhe")


def carro_sedan():
    carro("carro_sedan", 3.5, (1.1, -1.1),
          curva([(1.75, .44), (1.7, .72), (1.55, .78), (.7, .84), (-1.05, .84), (-1.68, .8), (-1.75, .46)], .07, 3), (.72, .32, -.72, -1.12, 1.46))


def carro_picape():
    def cacamba(m, W, tx, fx):
        x1 = -.46
        cx(m, "escuro", (tx + .14, x1 - .06), (.838, .85), (-W + .14, W - .14), ch=0)
        for s in (-1, 1):
            cx(m, "pintura", (tx + .04, x1), (.8, 1.0), (min(s * (W - .12), s * W), max(s * (W - .12), s * W)), ch=.03)
        cx(m, "pintura", (tx + .02, tx + .12), (.8, 1.0), (-W, W), ch=.03)
        cx(m, "banco", (tx + .3, tx + .72), (.85, 1.12), (-.42, .02), ch=.02)  # caixote de feira na caçamba
        cx(m, "banco", (tx + .5, tx + .86), (.85, 1.06), (.12, .5), ch=.02)
    carro("carro_picape", 3.5, (1.12, -1.12),
          curva([(1.75, .46), (1.72, .8), (1.6, .86), (.95, .88), (.8, .84), (-1.6, .84), (-1.75, .8), (-1.75, .46)], .05, 3), (.86, .56, -.24, -.4, 1.54), extra=cacamba)


def totem_drive():
    """Cardápio iluminado com interfone. A cor da marca entra em `pintura`."""
    ac = {"pintura": ("#D9512F", 0, .45, None), "detalhe": ("#FFF3DC", 0, .5, None), "estrutura": ("#3E434B", .2, .5, None), "metal": ("#C3CBD1", .5, .35, "metal_escovado")}
    m = Modelo("totem_drive", "assets/modelos/loja/totem_drive.glb", ac, sombra=.5)
    cx(m, "estrutura", (-.42, .42), (0, .09), (-.2, .2), ch=.02)
    for s in (-1, 1):
        cx(m, "metal", (s * .3 - .035, s * .3 + .035), (.09, .62), (-.05, .05), ch=.012)
    cx(m, "pintura", (-.45, .45), (.6, 1.78), (-.11, .11), ch=.05, seg=3)
    cx(m, "detalhe", (-.385, .385), (.98, 1.7), (.1, .125), ch=.012)
    cx(m, "pintura", (-.5, .5), (1.76, 1.83), (-.16, .24), ch=.03, seg=3)
    # cardápio em desenho: três lanches com a linha do preço
    P = lambda x, y, w, h, cor, z=.13: cx(m, "atlas", (x - w / 2, x + w / 2), (y - h / 2, y + h / 2), (z - .012, z), ch=.004, seg=1, cor=cor, faz_sombra=False)
    for k, x in enumerate((-.25, 0, .25)):
        P(x, 1.34, .21, .6, ("#FFE3A8", "#FFD3C2", "#CDE9D6")[k], .128)
        y = 1.5
        if k == 0:
            for dy, h, c in ((-.05, .03, "#D9924A"), (-.022, .022, "#6B3A22"), (0, .018, "#F2B33D"), (.018, .016, "#6DAA4F"), (.05, .046, "#E0A057")):
                P(x, y + dy, .15, h, c, .138)
        elif k == 1:
            P(x, y - .03, .11, .09, "#D8402F", .138)
            for q in range(4):
                P(x - .04 + q * .027, y + .045 + (q % 2) * .012, .018, .08, "#F7C948", .135)
        else:
            P(x, y - .015, .09, .13, "#4C9AD6", .138)
            P(x, y + .06, .11, .02, "#FFFFFF", .14)
            P(x + .02, y + .1, .012, .07, "#D8402F", .138)
        for q in range(3):
            P(x, 1.33 - q * .07, .15 - (q % 2) * .04, .022, "#7A5A44", .138)
    # interfone: grelha, botão e luz
    cx(m, "metal", (-.2, .2), (.68, .92), (.1, .13), ch=.015)
    for i in range(5):
        for j in range(4):
            m.cilindro("estrutura", .012, .006, (-.13 + i * .04, .74 + j * .04, .128), "z", 6, ch=0, faz_sombra=False, tampas=(False, True))
    m.cilindro("atlas", .035, .02, (.13, .82, .125), "z", 14, ch=.006, cor="#3FA35B")
    m.vazio("luz", (.13, .82, .16))
    m.exportar()


def placa_drive():
    """Placa da entrada: poste baixo e quadro com a seta. O nome quem escreve é o jogo."""
    ac = {"pintura": ("#D9512F", 0, .45, None), "detalhe": ("#FFF3DC", 0, .5, None), "metal": ("#C3CBD1", .5, .35, "metal_escovado"), "estrutura": ("#3E434B", .2, .5, None)}
    m = Modelo("placa_drive", "assets/modelos/loja/placa_drive.glb", ac, sombra=.5)
    m.cilindro("estrutura", .2, .07, (0, 0, 0), lados=18, ch=.02)
    m.cilindro("metal", .035, 1.5, (0, .06, 0), lados=12, ch=0)
    cx(m, "pintura", (-.6, .6), (1.45, 2.2), (-.05, .05), ch=.045, seg=3)
    for s in (-1, 1):
        z = (.045, .062) if s > 0 else (-.062, -.045)
        cx(m, "detalhe", (-.53, .53), (1.52, 2.13), z, ch=.012)
        seta = [(-.2, 1.6), (.02, 1.6), (.02, 1.555), (.2, 1.65), (.02, 1.745), (.02, 1.7), (-.2, 1.7)]
        zz = .064 if s > 0 else -.064
        # a seta aponta sempre pro mesmo lado do mundo: nas costas ela é desenhada igual
        m.malha("pintura", [(x, y, zz) for x, y in seta], [tuple(range(7)) if s > 0 else tuple(range(6, -1, -1))], faz_sombra=False)
    m.exportar()


TODOS = [carro_compacto, carro_sedan, carro_picape, totem_drive, placa_drive]
if __name__ == "__main__":
    for f in TODOS:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
