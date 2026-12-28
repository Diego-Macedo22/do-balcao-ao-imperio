"""Balcão de atendimento e caixa registradora (fechada e aberta). Mesmos ids e medidas de antes.
Uso: /root/ferr/bl/bin/python fontes_blender/estudio/balcao.py [ids...]"""
import sys
import numpy as np
from base import Modelo, contorno, curva, giro, INOX, CROMADO, LATAO, NOGUEIRA
from cozinha import puxador_barra, TOMATE, CREME, CAFE, BORRACHA

LOJA = "assets/modelos/loja/lanchonete/"


def balcao():
    """Módulo de 2,10 m que emenda no vizinho: a frente ripada (+Z) é do cliente, o fundo com gaveta e nicho é nosso."""
    m = Modelo("balcao", LOJA + "balcao.glb", {
        "pintura": ("#DB5432", 0.0, .45, None), "metal": CROMADO, "puxador": LATAO,
        "tampo": ("#C98E5B", 0.0, .38, "madeira_larga"), "madeira": ("#D9A56C", 0.0, .6, "madeira_fina")}, estica_y=1 / .8333)
    W, x0 = 2.1, 1.05
    # tampo grosso de borda boleada, contínuo no comprimento
    borda = [(-.40, .672), (-.386, .655), (.386, .655), (.40, .672), (.40, .686), (.388, .70), (-.388, .70), (-.40, .686)]
    m.perfil("tampo", borda, W, ch=0, malha=.42)
    # frente do cliente: rodapé recuado, ripas com sulco, friso creme e meia-cana
    m.caixa("atlas", (W, .085, .02), base=(0, 0, .295), ch=0, cor="#3B2C24", fora=("z-", "y-", "x+", "x-"), malha=.5)
    n = 21
    for i in range(n):
        x = -x0 + (i + .5) * W / n
        m.caixa("pintura", (W / n - .002, .50, .022), (x, .335, .331), ch=.008, seg=1, fora=("z-", "y+", "y-"), tom=[1, .965, .985][i % 3])
    m.caixa("atlas", (W, .50, .01), (0, .335, .321), ch=0, cor="#5E2415", fora=("z-", "x+", "x-", "y+", "y-"))
    m.perfil("detalhe", [(.32, .578), (.352, .578), (.358, .585), (.358, .645), (.352, .655), (.32, .655)], W, ch=.003, seg=1, malha=.55)
    m.perfil("madeira", [(.35, .567), (.364, .570), (.368, .578), (.364, .586), (.35, .589)], W, ch=0)
    m.perfil("pintura", [(.32, .078), (.352, .078), (.358, .086), (.358, .125), (.346, .135), (.32, .135)], W, ch=0, tom=.95)
    # apoio de pé
    m.cilindro("metal", .013, W, (-x0, .165, .386), eixo="x", lados=10, ch=0, tampas=(False, False))
    for x in (-.70, 0, .70):
        m.caixa("metal", (.022, .018, .05), (x, .165, .362), ch=.004, seg=1, fora=("z-",))
        m.prisma("metal", contorno(.05, .06, .012, 2), .006, (x, .165, .356), eixo="z", ch=0)
    # caixa de madeira por dentro: laterais, fundo do nicho, prateleira
    for s in (-1, 1):
        m.caixa("pintura", (.03, .572, .655), (s * (x0 - .015), .369, -.012), ch=.004, seg=1, malha=.35)
        m.caixa("atlas", (.02, .085, .57), (s * (x0 - .012), .0425, .012), ch=0, cor="#3B2C24", fora=("y-", "y+", "z-", "z+"))
    m.caixa("madeira", (W - .06, .02, .60), (0, .095, -.03), ch=.003, seg=1, malha=.4)
    m.caixa("madeira", (W - .06, .56, .014), (0, .375, .27), ch=0, fora=("z+",), veio="x", malha=.35)
    m.caixa("atlas", (W - .06, .085, .02), base=(0, 0, -.27), ch=0, cor="#3B2C24", fora=("z+", "y-"))
    vaos = [(-1.02, -.36), (-.36, .36), (.36, 1.02)]
    for x in (-.36, .36):
        m.caixa("madeira", (.026, .55, .60), (x, .38, -.03), ch=.004, seg=1, malha=.35)
    # vão da esquerda: três gavetas
    xc, lw = -.70, .62
    for y, h in ((.575, .13), (.425, .15), (.24, .20)):
        m.caixa("detalhe", (lw, h - .012, .022), (xc, y, -.322), ch=.007, seg=1)
        puxador_costas(m, xc, y + h * .12, -.333, .13)
    # vão do meio: nicho aberto com prateleira, bandejas e guardanapos
    m.caixa("madeira", (.69, .022, .52), (0, .36, -.03), ch=.004, seg=1, malha=.3)
    m.caixa("detalhe", (.69, .05, .022), (0, .628, -.322), ch=.005, seg=1)
    for k in range(4):
        m.prisma("atlas", contorno(.36, .26, .03, 2), .010, (-.10, .106 + k * .014, -.10), ch=0, cor="#D9512F", tom=1 - .08 * (k % 2))
    for k, c in enumerate(("#FFF6E8", "#FFF6E8", "#F2B33D")):
        m.caixa("atlas", (.14, .05, .14), (.22 - .005 * k, .398 + k * .052, -.10), ch=.006, seg=1, cor=c, rot=(0, [4, -6, 9][k], 0))
    for k in range(3):  # copos de papel empilhados
        m.cilindro("atlas", .032, .15, (-.22 + k * .085, .371, -.09 - .03 * (k % 2)), r2=.042, lados=10, ch=0, tampas=(False, True),
                   cor=["#F3E2C7", "#E4572E", "#F3E2C7"][k])
    # vão da direita: duas portas com almofada
    for s in (-1, 1):
        x = .70 + s * .158
        m.caixa("detalhe", (.302, .515, .022), (x, .385, -.322), ch=.007, seg=1)
        m.caixa("detalhe", (.215, .425, .008), (x, .385, -.336), ch=.005, seg=1, fora=("z+",), tom=.97)
        m.cilindro("puxador", .009, .020, (x - s * .118, .46, -.333), rot=(-90, 0, 0), lados=8, ch=0, tampas=(False, False))
        m.torno("puxador", [(.010, 0), (.018, .006), (.018, .012), (.010, .018), (0, .019)], (x - s * .118, .46, -.350), rot=(-90, 0, 0), lados=12)
    m.vazio("ponto_pedido", (0, 0, 1.1))
    m.vazio("ponto_cliente", (0, 0, .9))
    m.exportar("pesos")


def puxador_costas(m, x, y, z, larg):
    """Puxador concha virado pro -Z (lado de quem atende)."""
    P = [(-.5, .5), (.5, .5), (.42, -.45), (-.42, -.45)]
    m.perfil("puxador", [(z, y + .014), (z - .010, y + .014), (z - .024, y + .002), (z - .024, y - .010), (z - .019, y - .010), (z - .018, y - .001), (z, y + .006)],
             larg, x=x, ch=0, lim=50)


SEG = {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "5": "afgcd", "7": "abc", "8": "abcdefg", "9": "abcdfg", ",": "p"}


def _digitos(m, texto, centro, h, lado, cor="#FFC65A"):
    """Mostrador de barrinhas. lado: 1 olha pro +Z, -1 pro -Z."""
    w, e, passo = h * .5, h * .13, h * .78
    tot = sum(passo if c != "," else passo * .4 for c in texto)
    x = -tot / 2
    for c in texto:
        larg = passo if c != "," else passo * .4
        cx = x + larg / 2
        pos = dict(a=(0, h / 2, 1), d=(0, -h / 2, 1), g=(0, 0, 1), f=(-w / 2, h / 4, 0), b=(w / 2, h / 4, 0), e=(-w / 2, -h / 4, 0), c=(w / 2, -h / 4, 0), p=(0, -h / 2, 2))
        for s in SEG[c]:
            dx, dy, d = pos[s]
            t = [(e, h / 2 - e * .6, .002), (w - e * .6, e, .002), (e, e, .002)][d]
            m.caixa("atlas", t, (centro[0] + lado * (cx + dx), centro[1] + dy, centro[2]), ch=0, cor=cor,
                    fora=("z-" if lado > 0 else "z+", "x+", "x-", "y+", "y-"))
        x += larg


def _caixa(id, aberta):
    m = Modelo(id, LOJA + id + ".glb", {
        "pintura": ("#2F6F7E", 0.0, .32, None), "detalhe": (CREME, 0.0, .4, None), "puxador": LATAO, "metal": CROMADO,
        "madeira": ("#A8683C", 0.0, .45, "madeira_media")}, alcance=.16, sombra=.6)
    sai = .235 if aberta else 0
    # base de madeira com a gaveta
    for x in (-.24, .24):
        for z in (-.20, .19):
            m.cilindro("atlas", .02, .014, (x, 0, z), lados=10, ch=0, cor=BORRACHA, tampas=(False, False))
    m.caixa("madeira", (.60, .022, .52), base=(0, .012, 0), ch=.006)
    for s in (-1, 1):
        m.caixa("madeira", (.026, .125, .50), (s * .283, .094, 0), ch=.004, seg=1)
    m.caixa("madeira", (.56, .125, .02), (0, .094, -.24), ch=.004, seg=1)
    m.caixa("madeira", (.60, .022, .52), base=(0, .150, 0), ch=.006)
    # gaveta
    zf = .245 + sai
    m.caixa("madeira", (.535, .108, .024), (0, .093, zf), ch=.007, veio="x")
    m.torno("puxador", [(.021, 0), (.021, .005), (.011, .008), (.011, .02), (.019, .026), (.022, .034), (.015, .044), (0, .045)], (-.12, .093, zf + .012), lados=10, eixo="z")
    m.torno("puxador", [(.021, 0), (.021, .005), (.011, .008), (.011, .02), (.019, .026), (.022, .034), (.015, .044), (0, .045)], (.12, .093, zf + .012), lados=10, eixo="z")
    m.cilindro("metal", .013, .005, (0, .118, zf + .012), eixo="z", lados=12, ch=.002, seg=1, tampas=(False, True))
    m.caixa("atlas", (.003, .012, .002), (0, .118, zf + .0175), ch=0, cor="#2B2624")
    if aberta:
        m.cuba("atlas", (.51, .065, .43), (0, .062, zf - .225), ch=0, cor="#7A5238")
        m.moldura("madeira", (.53, .45), (.505, .425), .072, (0, .060, zf - .225), ch=.002, seg=1)
        for x in (-.125, 0, .125):
            m.caixa("madeira", (.008, .05, .425), (x, .095, zf - .225), ch=0, fora=("y-",))
        m.caixa("madeira", (.505, .05, .008), (0, .095, zf - .12), ch=0, fora=("y-",))
        for k, (x, c) in enumerate(((-.188, "#7FB2A0"), (-.063, "#E6B35A"), (.063, "#D98A7A"), (.188, "#9FB6D6"))):  # notas em pilha
            for q in range(2):
                m.caixa("atlas", (.098, .010, .165), (x, .088 + q * .012, zf - .235 + .003 * q), ch=0, cor=c, tom=1 - .09 * q, rot=(0, (q - 1) * 3, 0), fora=("y-",))
            m.cilindro("atlas", .020, .002, (x, .1055, zf - .235), lados=10, ch=0, cor=CREME, tampas=(False, True))
        r = np.random.default_rng(3)
        for x in (-.188, -.063, .063, .188):  # moedas
            for q in range(4):
                m.cilindro("puxador" if q % 2 else "metal", .017, .005, (x + r.uniform(-.028, .028), .064 + q * .005, zf - .063 + r.uniform(-.026, .026)), lados=8, ch=0,
                           tampas=(False, True))
    # corpo esmaltado: costas retas, ombro redondo, teclado inclinado
    c2 = lambda pts, r: [(a, b) for a, b, _ in curva([(a, b, 0) for a, b in pts], r, 4)]
    miolo = c2([(-.225, .172), (-.235, .36), (-.215, .555), (-.02, .565), (.045, .47), (.215, .262), (.222, .172)], .06)
    m.perfil("pintura", miolo, .43, ch=.012, seg=2)
    lat = c2([(-.238, .172), (-.250, .36), (-.230, .575), (-.012, .585), (.060, .48), (.232, .270), (.238, .172)], .065)
    for s in (-1, 1):  # bochechas creme com friso cromado
        m.perfil("detalhe", lat, .032, x=s * .229, ch=.009, seg=1)
        m.perfil("puxador", [(a * .86, .172 + (b - .172) * .88 + .012) for a, b in lat], .003, x=s * .2465, ch=0)
        m.perfil("detalhe", [(a * .79, .172 + (b - .172) * .81 + .022) for a, b in lat], .004, x=s * .2475, ch=0)
    # teclas redondas em degraus no plano inclinado
    a = np.array([0, .47, .045]); b = np.array([0, .262, .215])
    d = (b - a) / np.linalg.norm(b - a)
    ang = np.degrees(np.arctan2(.208, .17))
    nrm = giro(ang, 0, 0) @ [0, 1, 0]
    m.caixa("metal", (.375, .006, .235), (a + b) / 2 + nrm * .001, ch=.002, seg=1, rot=(ang, 0, 0))
    for j in range(4):
        for i in range(5):
            p = a + d * (.036 + j * .052) + np.array([-.144 + i * .072, 0, 0]) + nrm * .003
            if j == 3 and i in (3, 4):
                continue
            c = TOMATE if i == 4 else ("#F2B33D" if i == 3 else "#FFF6E8")
            m.cilindro("metal", .0075, .010, p, lados=5, ch=0, tampas=(False, False), rot=(ang, 0, 0))
            m.torno("atlas", [(.0215, 0), (.0225, .008), (.0185, .012), (0, .0125)], p + nrm * .010, lados=11, rot=(ang, 0, 0), cor=c, lim=60)
    p = a + d * (.036 + 3 * .052) + np.array([.108, 0, 0]) + nrm * .003
    m.caixa("atlas", (.115, .020, .044), p + nrm * .012, ch=.006, rot=(ang, 0, 0), cor="#7FA287")
    # mostrador que salta em cima: moldura de latão, visor escuro dos dois lados
    m.caixa("puxador", (.20, .014, .10), (0, .578, -.115), ch=.004, seg=1)
    m.caixa("pintura", (.12, .03, .05), (0, .594, -.115), ch=.005, seg=1)
    m.prisma("puxador", contorno(.40, .16, .045, 4), .066, (0, .688, -.148), eixo="z", ch=.010, seg=2)
    for s in (-1, 1):
        z = -.115 + s * .0335
        m.prisma("visor", contorno(.352, .112, .026, 4), .002, (0, .688, z - .001), eixo="z", ch=0)
        # os números são do jogo (src/loja/visor_caixa.gd): mostram o dinheiro de verdade
    m.acab["visor"] = ("#22302F", .1, .12, None)
    # bobina com o cupom saindo e a manivela do lado
    m.caixa("metal", (.105, .010, .014), (.135, .574, -.05), ch=.003, seg=1)
    m.grade("atlas", lambda u, v: (.135 + (u - .5) * .075, .575 + .062 * np.sin(v * 1.9), -.05 + .065 * (1 - np.cos(v * 1.9))), 1, 6, esp=.0015, cor="#FFFDF6")
    for k in range(3):
        v = .30 + k * .16
        t = v * 1.9
        m.caixa("atlas", (.045 - .012 * (k % 2), .004, .0008), (.135, .575 + .062 * np.sin(t), -.05 + .065 * (1 - np.cos(t)) + .0012), ch=0, cor="#A79C8E",
                rot=(np.degrees(np.arctan2(.065 * np.sin(t), .062 * np.cos(t))), 0, 0), fora=("z-",))
    m.cilindro("metal", .024, .012, (.246, .40, -.09), eixo="x", lados=14, ch=.003, seg=1)
    m.cilindro("metal", .009, .022, (.256, .40, -.09), eixo="x", lados=8, ch=0)
    m.tubo("metal", curva([(.272, .40, -.09), (.272, .52, -.03), (.284, .535, -.02)], .03, 3), .0085, lados=8)
    m.torno("atlas", [(.007, 0), (.018, .008), (.023, .024), (.018, .040), (0, .047)], (.279, .520, -.028), lados=12, rot=(20, 0, 0), cor=TOMATE)
    m.exportar("pesos")


def caixa_registradora():
    _caixa("caixa_registradora", False)


def caixa_registradora_aberta():
    _caixa("caixa_registradora_aberta", True)


TODOS = [balcao, caixa_registradora, caixa_registradora_aberta]
if __name__ == "__main__":
    for f in TODOS:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
