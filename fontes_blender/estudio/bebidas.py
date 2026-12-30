"""Bebidas e ovo da lanchonete: a máquina de refrigerante (fonte comercial de 4 bicos), a refresqueira (4 tanques), as caixas de
insumo (copos, xarope, galão, frutas, café, milkshake), a cartela de ovos e a casca.
Nós que o jogo mexe: bicoN, alavancaN (pivô no alto), bandeja, copos (pivô na prateleira), nivelN (pivô no fundo do tanque), ovoN, luz_bicoN.
Uso (Blender como módulo): python fontes_blender/estudio/bebidas.py [ids...]"""
import sys
import numpy as np
from base import Modelo, linear, giro, contorno, INOX, CROMADO
from pratos import Junta, bola, mistura, suave, COMIDA, LOJA, COZ
from cozinha import TOMATE, CREME, BORRACHA

COLA, LARANJA, GUARANA, LIMAO = "#4A2416", "#F29A2E", "#C9852B", "#B9CF4A"
XS = (-.27, -.09, .09, .27)
FOLHA = "#5E9A45"


def disco(m, x, y, z, r, cor, h=.006, comp="atlas", lados=18, **kw):
    """Medalhão em pé, virado pra frente."""
    m.torno(comp, [(r, 0), (r, h * .5), (r * .92, h), (0, h)], (x, y, z), eixo="z", lados=lados, cor=cor, lim=40, **kw)


def fatia(m, x, y, z, r, casca, miolo):
    """Rodela de fruta vista de frente: casca, branco e gomos em relevo."""
    disco(m, x, y, z, r, casca, .006)
    disco(m, x, y, z + .005, r * .86, "#FFF6E0", .003)
    j = Junta()
    for k in range(8):
        a0, a1 = (k + .10) * np.pi / 4, (k + .90) * np.pi / 4
        am = (a0 + a1) / 2
        P = [(r * .10 * np.cos(am), r * .10 * np.sin(am), .0018), (r * .74 * np.cos(a0), r * .74 * np.sin(a0), .001), (r * .78 * np.cos(am), r * .78 * np.sin(am), .0022),
             (r * .74 * np.cos(a1), r * .74 * np.sin(a1), .001)]
        j.poe(P, [(0, 1, 2), (0, 2, 3)], miolo, (x, y, z + .0082))
    j.solta(m)


def simbolo(m, sabor, x, y, z, r=.036):
    if sabor == "cola":
        disco(m, x, y, z, r, "#6B3420"); disco(m, x, y, z + .005, r * .84, COLA, .003)
        for dx, dy, q in ((-.012, -.010, .0075), (.010, .002, .0095), (-.004, .015, .0055), (.014, -.017, .005), (-.018, .008, .004)):
            disco(m, x + dx * r / .036, y + dy * r / .036, z + .008, q * r / .036, "#E9C9A6", .003, lados=10)
    elif sabor == "laranja":
        fatia(m, x, y, z, r, "#E9821B", "#F9AE3C")
    elif sabor == "limao":
        fatia(m, x, y, z, r, "#7FA83A", "#D3E27C")
    elif sabor == "guarana":
        disco(m, x, y, z, r, "#F6E4C4")
        j = Junta()
        for dx, dy in ((-.013, -.006), (.013, -.008), (0, .010)):
            P, F = bola(.012, .012, .007, 8, 2); j.poe(P, F, "#C43A2A", (x + dx, y + dy, z + .008))
            P, F = bola(.0065, .0065, .004, 7, 2); j.poe(P, F, "#FFF8EC", (x + dx, y + dy + .001, z + .0135))
            P, F = bola(.0034, .0034, .002, 6, 1); j.poe(P, F, "#2B1A16", (x + dx, y + dy + .001, z + .017))
        j.solta(m, lim=60)


def pes(m, xs, zs, alto=.06):
    for x in xs:
        for z in zs:
            m.torno("atlas", [(.026, 0), (.025, .012), (.017, .016)], (x, 0, z), lados=10, cor=BORRACHA, lim=50)
            m.cilindro("metal", .017, alto - .01, (x, .014, z), lados=8, ch=0, tampas=(False, False))


def pilha_copos(m, xs, z, y, n=5, r=.040, no="copos"):
    m.pivo(no, (0, y, 0))
    for x in xs:
        for k in range(n):   # copos de boca pra baixo, um dentro do outro
            y0 = y + k * .021
            m.torno("copo", [(r * 1.04, y0), (r * .98, y0 + .008)] + ([(r * .78, y0 + .086), (0, y0 + .088)] if k == n - 1 else [(r * .93, y0 + .024)]),
                    (x, 0, z), lados=10, no=no, lim=50)


def bico(m, i, x, y, z, comp="metal"):
    no = f"bico{i}"
    m.pivo(no, (x, y, z))
    m.caixa(comp, (.052, .040, .070), (x, y + .062, z - .030), ch=.008, seg=1, no=no)
    m.torno("atlas", [(.012, -.012), (.016, -.010), (.019, .020), (.021, .045)], (x, y, z), lados=12, no=no, cor="#34363A", lim=50)
    m.torno(comp, [(.0225, .034), (.0235, .038), (.0235, .046), (.020, .049)], (x, y, z), lados=12, no=no, lim=50)


def alavanca(m, i, x, y, z, cor):
    """Pivô no alto: gira pra trás quando o copo empurra."""
    no = f"alavanca{i}"
    m.pivo(no, (x, y, z))
    m.caixa("metal", (.016, .075, .008), base=(x, y - .070, z - .004), ch=.002, seg=1, no=no)
    m.caixa("atlas", (.046, .085, .012), base=(x, y - .150, z), ch=.005, seg=1, no=no, cor=cor, topo=(.8, 1))
    m.caixa("atlas", (.030, .006, .004), (x, y - .110, z + .007), ch=0, no=no, cor="#FFF8EC")


def maquina_refrigerante():
    m = Modelo("maquina_refrigerante", COZ + "maquina_refrigerante.glb",
               {"pintura": (TOMATE, 0.0, .32, None), "metal": INOX, "cromo": CROMADO, "painel": (CREME, 0.0, .4, None), "luminoso": ("#FFF3D2", 0.0, .5, None),
                "copo": ("#FBF7EE", 0.0, .45, None), "escuro": ("#3A3230", 0.0, .7, None)})
    W, ZF, ZT = .80, .20, -.275
    pes(m, (-.34, .34), (-.21, .14))
    # móvel de baixo: vão com copos e as caixas de xarope (bag-in-box) com a mangueira de cada sabor
    m.caixa("pintura", (W, .022, .475), base=(0, .05, -.0375), ch=.005, seg=1)
    for s in (-1, 1):
        m.caixa("pintura", (.024, .245, .475), base=(s * (W / 2 - .012), .070, -.0375), ch=.005, seg=1, malha=.2)
    m.caixa("escuro", (W - .04, .245, .012), base=(0, .070, ZT + .012), ch=0, fora=("y+", "y-", "x+", "x-"))
    m.caixa("pintura", (.020, .245, .44), base=(-.045, .070, -.045), ch=.004, seg=1)
    m.caixa("metal", (W - .05, .006, .46), base=(0, .071, -.04), ch=0, fora=("y-",))
    pilha_copos(m, (-.315, -.215, -.115), .10, .078)
    pilha_copos(m, (-.315, -.215, -.115), .0, .078, n=6)
    for k, cor in enumerate((COLA, LARANJA, GUARANA, LIMAO)):
        x = .018 + k * .092
        m.caixa("atlas", (.082, .150, .20), base=(x + .012, .078, .035), ch=.006, seg=1, cor="#D9B48A")
        m.caixa("atlas", (.082, .055, .004), base=(x + .012, .145, .136), ch=.001, seg=1, cor=cor)
        m.torno("atlas", [(.011, 0), (.011, .010), (.007, .012), (.007, .022)], (x + .012, .105, .136), eixo="z", lados=10, cor="#F4F1EA", lim=50)
        m.tubo("escuro", [(x + .012, .105, .158), (x + .012, .125, .172), (x + .012, .20, .165), (x + .010, .29, .10), (x + .008, .33, .05)], .0045, lados=5)
    # tampo da bandeja, bandeja com grelha
    m.caixa("pintura", (W, .028, .475), base=(0, .312, -.0375), ch=.008, seg=2, malha=.3)
    no = "bandeja"
    m.pivo(no, (0, .335, .245))
    m.moldura("metal", (.74, .235), (.70, .195), .030, base=(0, .326, .165), ch=.006, seg=1, no=no)
    m.caixa("escuro", (.71, .004, .205), base=(0, .3405, .165), ch=0, no=no, fora=("y-",))
    for k in range(17):
        m.caixa("metal", (.006, .006, .196), base=(-.336 + k * .042, .347, .165), ch=0, no=no, fora=("y-", "z+", "z-"))
    for z in (.10, .165, .23):
        m.caixa("metal", (.70, .005, .006), base=(0, .345, z), ch=0, no=no, fora=("y-", "x+", "x-"))
    # costas de inox atrás dos copos e laterais que abraçam
    m.caixa("metal", (W - .06, .40, .02), base=(0, .335, .035), ch=0, malha=.12, fora=("y-", "y+", "x+", "x-", "z-"))
    m.caixa("pintura", (W, .425, .31), base=(0, .330, -.120), ch=.010, seg=1, malha=.3, fora=("y+", "y-"))
    for s in (-1, 1):
        m.perfil("pintura", [(-.12, .335), (.13, .335), (.085, .42), (.085, .70), (.20, .775), (-.12, .775)], .030, x=s * (W / 2 - .015), ch=.006, seg=1)
    # cabeça: caixa arredondada com o painel creme, os quatro sabores e o letreiro aceso em cima
    m.perfil("pintura", [(ZT, .755), (.225, .755), (.262, .79), (.262, 1.03), (.235, 1.07), (ZT, 1.07)], W, ch=.012, seg=2)
    m.caixa("painel", (W - .06, .225, .010), (0, .912, .264), ch=.005, seg=1, fora=("z-",), malha=.2)
    for k, (s, cor) in enumerate(zip(("cola", "laranja", "guarana", "limao"), (COLA, LARANJA, GUARANA, LIMAO))):
        m.caixa("atlas", (.160, .195, .006), (XS[k], .912, .271), ch=.003, seg=1, cor=lambda L, c=cor: mistura(c, "#FFF3DA", suave(-.10, .10, L[:, 1]) * .55), fora=("z-",))
        simbolo(m, s, XS[k], .935, .274, .056)
        m.vazio(f"luz_bico{k}", (XS[k], .845, .282))
        m.torno("cromo", [(.017, 0), (.017, .005), (.0135, .006)], (XS[k], .845, .272), eixo="z", lados=14, lim=50)
        bico(m, k, XS[k], .72, .175)
        alavanca(m, k, XS[k], .745, .125, cor)
    m.caixa("cromo", (W + .006, .014, .012), (0, 1.052, .258), ch=.004, seg=1)
    m.caixa("cromo", (W + .006, .014, .012), (0, .776, .258), ch=.004, seg=1)
    # letreiro: caixa de luz curva com um copo em relevo e gotas
    arco = [(.36 * np.cos(t), .195 * np.sin(t) ** .7) for t in np.linspace(0, np.pi, 19)]
    m.prisma("pintura", [(x, -y) for x, y in arco], .16, base=(0, 1.062, .02), eixo="z", ch=.010, seg=2)
    dentro = [(.325 * np.cos(t), .012 + .160 * np.sin(t) ** .7) for t in np.linspace(0, np.pi, 19)]
    m.prisma("luminoso", [(x, -y) for x, y in dentro], .012, base=(0, 1.062, .172), eixo="z", ch=.004, seg=1)
    copo = [(-.030, .028), (.030, .028), (.042, .125), (-.042, .125)]
    m.prisma("atlas", [(x, -y) for x, y in copo], .010, base=(0, 1.062, .182), eixo="z", ch=.003, seg=1, cor=TOMATE)
    m.caixa("atlas", (.074, .030, .004), (0, 1.062 + .105, .193), ch=.001, seg=1, cor="#FFF8EC")
    m.tubo("atlas", [(.008, 1.062 + .120, .190), (.020, 1.062 + .162, .190), (.040, 1.062 + .168, .190)], .0045, lados=6, cor="#FFF8EC")
    for s in (-1, 1):
        for dx, dy, r in ((.10, .070, .020), (.155, .095, .012), (.165, .045, .015), (.225, .060, .010)):
            disco(m, s * dx, 1.062 + dy, .182, r, [LARANJA, TOMATE, LIMAO, COLA][int(dx * 100) % 4], .006, lados=14)
    # costas e laterais: respiro do compressor
    for s in (-1, 1):
        for k in range(6):
            m.caixa("escuro", (.004, .007, .16), (s * (W / 2 + .0005), .84 + k * .024, -.10), ch=0)
    m.vazio("ponto_uso", (0, 0, .65))
    return m.exportar("pesos")


def refresqueira():
    m = Modelo("refresqueira", COZ + "refresqueira.glb",
               {"pintura": ("#6FA8A0", 0.0, .34, None), "metal": INOX, "cromo": CROMADO, "tampa": ("#FBF3E2", 0.0, .4, None), "madeira": ("#D6A26C", 0.0, .55, "madeira_media"),
                "copo": ("#FBF7EE", 0.0, .45, None), "escuro": ("#3A3230", 0.0, .7, None), "vidro": ("#E8F4F4", 0.0, .08, None),
                "liquido0": ("#BFE3F0", 0.0, .15, None), "liquido1": ("#F7A823", 0.0, .25, None), "liquido2": ("#5B2A6E", 0.0, .25, None), "liquido3": ("#F2C230", 0.0, .25, None)}, sombra=.42)
    m.alfa["vidro"] = .26
    W, ZT = .80, -.255
    pes(m, (-.34, .34), (-.20, .14))
    m.caixa("pintura", (W, .022, .455), base=(0, .05, -.0275), ch=.005, seg=1)
    for s in (-1, 1):
        m.caixa("pintura", (.024, .245, .455), base=(s * (W / 2 - .012), .070, -.0275), ch=.005, seg=1, malha=.2)
    m.caixa("escuro", (W - .04, .245, .012), base=(0, .070, ZT + .012), ch=0, fora=("y+", "y-", "x+", "x-"))
    m.caixa("madeira", (W - .05, .012, .44), base=(0, .071, -.03), ch=.002, seg=1)
    pilha_copos(m, (-.30, -.20, -.10, 0.0), .09, .084)
    # caixote de laranjas de enfeite
    for z in (-.045, .145):
        for k in range(3):
            m.caixa("madeira", (.26, .034, .008), base=(.215, .086 + k * .044, z), ch=.002, seg=1)
    for s in (-1, 1):
        m.caixa("madeira", (.012, .130, .19), base=(.215 + s * .125, .084, .05), ch=.002, seg=1)
    j = Junta(); rng = np.random.default_rng(4)
    for a in range(4):
        for b in range(3):
            P, F = bola(.031, .029, .031, 8, 3)
            j.poe(P, F, ["#F08A1D", "#F49A2B", "#EB7E16"][(a + b) % 3], (.125 + a * .060, .205 + rng.uniform(-.006, .008), -.008 + b * .058))
    j.solta(m, lim=60)
    m.caixa("pintura", (W, .028, .455), base=(0, .312, -.0275), ch=.008, seg=2, malha=.3)
    no = "bandeja"
    m.pivo(no, (0, .335, .245))
    m.moldura("metal", (.74, .215), (.70, .175), .030, base=(0, .326, .165), ch=.006, seg=1, no=no)
    m.caixa("escuro", (.71, .004, .185), base=(0, .3405, .165), ch=0, no=no, fora=("y-",))
    for k in range(17):
        m.caixa("metal", (.006, .006, .176), base=(-.336 + k * .042, .347, .165), ch=0, no=no, fora=("y-", "z+", "z-"))
    # corpo refrigerado com régua de medalhões
    m.caixa("pintura", (W, .34, .27), base=(0, .330, -.115), ch=.010, seg=1, malha=.25)
    m.perfil("pintura", [(-.25, .655), (.075, .655), (.115, .69), (.115, .775), (.095, .795), (-.25, .795)], W, ch=.010, seg=2)
    m.caixa("cromo", (W + .006, .012, .010), (0, .668, .100), ch=.003, seg=1)
    # tanques: vidro de canto redondo, líquido com pivô no fundo, tampa e o batedor no meio
    for k, x in enumerate(XS):
        c = contorno(.158, .28, .035, 4)
        ci = contorno(.146, .268, .030, 3)
        base = [(px + x, pz - .085) for px, pz in c]
        m.prisma("vidro", base, .315, base=(0, .800, 0), ch=0, lim=60, faz_sombra=False, fora=("y-", "y+"))
        m.prisma("metal", base, .012, base=(0, .792, 0), ch=.003, seg=1)
        nv = f"nivel{k}"
        m.pivo(nv, (x, .806, -.085))
        m.prisma(f"liquido{k}", [(px + x, pz - .085) for px, pz in ci], .285, base=(0, .806, 0), ch=0, no=nv, lim=60, faz_sombra=False, fora=("y-",))
        m.prisma("tampa", [(px * 1.05 + x, pz * 1.04 - .085) for px, pz in c], .028, base=(0, 1.112, 0), ch=.009, seg=2)
        m.torno("cromo", [(.016, 0), (.010, .006), (.010, .014), (.018, .020), (.016, .030), (0, .033)], (x, 1.139, -.085), lados=12, lim=50)
        bico(m, k, x, .665, .160)
        alavanca(m, k, x, .690, .118, ("#8CC6DC", "#F29A2E", "#6B3A80", "#E9B726")[k])
        m.vazio(f"luz_bico{k}", (x + .052, .738, .122))
        m.torno("cromo", [(.017, 0), (.017, .005), (.0135, .006)], (x + .052, .738, .113), eixo="z", lados=12, lim=50)
        # medalhão da fruta
        if k == 0:
            disco(m, x - .012, .735, .113, .036, "#DFF1F7")
            gota = [(.0, .026), (.010, .008), (.0155, -.006), (.011, -.018), (0, -.022), (-.011, -.018), (-.0155, -.006), (-.010, .008)]
            m.prisma("atlas", [(px, -py) for px, py in gota], .006, base=(x - .012, .735, .117), eixo="z", ch=.0015, seg=1, cor="#5FB2D6")
        elif k == 1:
            fatia(m, x - .012, .735, .113, .036, "#E9821B", "#F9AE3C")
        elif k == 2:
            disco(m, x - .012, .735, .113, .036, "#F1E4F2")
            j = Junta()
            for dx, dy in ((-.014, .008), (0, .009), (.014, .008), (-.007, -.004), (.007, -.004), (0, -.016)):
                P, F = bola(.0085, .0085, .006, 8, 3); j.poe(P, F, "#6B3A80", (x - .012 + dx, .735 + dy, .121))
            j.solta(m, lim=60)
            m.caixa("atlas", (.016, .008, .004), (x - .006, .758, .121), ch=.001, rot=(0, 0, 24), cor=FOLHA)
        else:
            disco(m, x - .012, .735, .113, .036, "#B0702E"); disco(m, x - .012, .735, .118, .030, "#FBE7B0", .003); disco(m, x - .012, .735, .120, .024, "#F2B51D", .003)
            for a in range(7):
                t = a * 2 * np.pi / 7
                m.caixa("atlas", (.005, .008, .003), (x - .012 + .013 * np.cos(t), .735 + .013 * np.sin(t), .1235), ch=0, rot=(0, 0, np.degrees(t) - 90), cor="#3A2A1C", fora=("z-",))
    m.vazio("ponto_uso", (0, 0, .65))
    return m.exportar("pesos")


# --- insumos (como chegam da Feira Express; viram os ícones) --------------------------------------
def produto(id, **kw):
    return Modelo(id, COMIDA + id + ".glb", kw.pop("acab", None), sombra=.5, alcance=.05, **kw)


def copo():
    m = produto("copo", acab={"copo": ("#FBF7EE", 0, .45, None)})
    for x, n in ((-.045, 6), (.045, 4)):
        for k in range(n):
            y = k * .013
            m.torno("copo", [(0, y + .004), (.026, y), (.029, y + .004), (.038, y + .088), (.041, y + .092), (.038, y + .094)] if k == 0 else
                    [(.0372, y + .078), (.038, y + .088), (.041, y + .092), (.038, y + .094)] + ([(.036, y + .088), (.027, y + .010), (0, y + .009)] if k == n - 1 else []), (x, 0, 0), lados=18, lim=50)
        m.torno("atlas", [(.0335, .042), (.0372, .066)], (x, 0, 0), lados=18, cor=TOMATE, lim=50)
    return m.exportar()


def xarope(id, sabor, cor):
    m = produto(id)
    m.caixa("atlas", (.13, .15, .11), base=(0, 0, 0), ch=.006, seg=2, cor="#D9AE80")
    m.caixa("atlas", (.131, .072, .111), base=(0, .058, 0), ch=.006, seg=1, cor=cor)
    m.caixa("atlas", (.026, .002, .112), base=(0, .1495, 0), ch=0, cor="#F0DDBC")
    simbolo(m, sabor, 0, .094, .055, .031)
    m.torno("atlas", [(.013, 0), (.013, .010), (.008, .012), (.008, .026), (.011, .028), (.011, .034), (0, .035)], (0, .028, .054), eixo="z", lados=12, cor="#F4F1EA", lim=50)
    m.caixa("atlas", (.030, .010, .008), (0, .043, .074), ch=.002, seg=1, cor=TOMATE)
    return m.exportar()


def xarope_cola(): xarope("xarope_cola", "cola", COLA)
def xarope_laranja(): xarope("xarope_laranja", "laranja", LARANJA)
def xarope_guarana(): xarope("xarope_guarana", "guarana", "#3F8A4A")
def xarope_limao(): xarope("xarope_limao", "limao", "#4E8F3C")


def garrafa_acerola():
    m = produto("garrafa_acerola", acab={"vidro": ("#C62A2E", 0, .12, None)})
    m.torno("vidro", [(0, 0), (.019, 0), (.022, .004), (.022, .078), (.019, .092), (.009, .106), (.008, .124)], lados=20, lim=45, cor="#C62A2E")
    m.torno("atlas", [(.0225, .026), (.0225, .064)], lados=20, cor=CREME, lim=60)
    m.torno("atlas", [(.0095, .120), (.0105, .122), (.0105, .136), (.009, .139), (0, .139)], lados=14, cor="#4C9F70", lim=50)
    for x, y in ((-.006, .042), (.006, .047), (0, .036)):
        disco(m, x, y, .0195, .0052, "#D8322F", .004)
    return m.exportar()


def garrafa_agua_gas():
    m = produto("garrafa_agua_gas", acab={"agua": ("#A9DDEC", 0, .10, None)})
    m.torno("agua", [(0, 0), (.018, 0), (.022, .006), (.0205, .020), (.022, .034), (.022, .080), (.018, .096), (.009, .110), (.008, .122)], lados=20, lim=45, cor="#A9DDEC")
    m.torno("atlas", [(.0225, .044), (.0225, .072)], lados=20, cor="#2BA6A0", lim=60)
    m.torno("atlas", [(.0095, .118), (.0105, .120), (.0105, .133), (.009, .136), (0, .136)], lados=14, cor="#3E7FB0", lim=50)
    for x, y, r in ((-.007, .054, .0032), (.002, .061, .0042), (.008, .052, .0026)):
        disco(m, x, y, .020, r, "#FFF8EC", .003)
    return m.exportar()


def galao_agua():
    m = produto("galao_agua", acab={"agua": ("#8FCBE6", 0, .15, None)})
    m.torno("agua", [(0, 0), (.055, 0), (.066, .008), (.066, .045), (.062, .050), (.066, .055), (.066, .090), (.062, .095), (.066, .100), (.066, .125), (.055, .148), (.026, .165), (.024, .180)], lados=24, lim=45,
            cor=lambda L: mistura("#7FC0DF", "#DDF2FA", suave(.02, .17, L[:, 1])))
    m.torno("atlas", [(.027, .176), (.028, .180), (.028, .196), (.025, .199), (0, .199)], lados=16, cor="#3E7FB0", lim=50)
    m.torno("atlas", [(.0668, .058), (.0668, .087)], lados=24, cor="#FFF8EC", lim=60)
    return m.exportar()


def caixote(m, w=.17, d=.12, h=.055):
    for s in (-1, 1):
        for k in range(2):
            m.caixa("madeira", (w, .022, .006), base=(0, .004 + k * .027, s * d / 2), ch=.0015, seg=1)
        m.caixa("madeira", (.008, h, d), base=(s * (w / 2 - .004), 0, 0), ch=.0015, seg=1)
    m.caixa("madeira", (w - .01, .005, d - .01), base=(0, .002, 0), ch=0)


def frutas(id, cor, r, seed, extra=None):
    m = produto(id, acab={"madeira": ("#D6A26C", 0, .6, "madeira_media")})
    caixote(m)
    rng = np.random.default_rng(seed); j = Junta()
    for cam, (nx, nz, y) in enumerate(((4, 3, .030), (4, 3, .056), (3, 2, .078))):
        for a in range(nx):
            for b in range(nz):
                P, F = bola(r, r * .96, r, 8, 3)
                j.poe(P, F, cor[(a * 3 + b + cam) % len(cor)], ((a - (nx - 1) / 2) * .037 + rng.uniform(-.003, .003), y + rng.uniform(-.003, .003), (b - (nz - 1) / 2) * .035))
    j.solta(m, lim=60)
    if extra:
        extra(m)
    return m.exportar()


def polpa_laranja():
    frutas("polpa_laranja", ["#F08A1D", "#F49A2B", "#EB7E16"], .021, 2, lambda m: [m.caixa("atlas", (.022, .002, .011), (x, .098, z), ch=.0008, rot=(10, g, 14), cor=FOLHA) for x, z, g in ((-.02, .01, 20), (.028, -.012, 130))])


def polpa_maracuja():
    def aberto(m):
        for x in (-.028, .030):
            m.torno("atlas", [(0, .0), (.014, .003), (.021, .012), (.022, .018), (.019, .0185)], (x, .078, .030), lados=14, cor="#D79A2B", rot=(38, 0, 0), lim=60)
            m.torno("atlas", [(.019, .0185), (.017, .017), (0, .0165)], (x, .078, .030), lados=14, cor="#F6C02A", rot=(38, 0, 0), lim=60)
            for t in range(6):
                a = t * np.pi / 3
                R = giro(38, 0, 0)
                p = R @ np.array([.009 * np.cos(a), .0185, .009 * np.sin(a)]) + [x, .078, .030]
                m.caixa("atlas", (.003, .002, .005), tuple(p), ch=0, rot=(38, 0, 0), cor="#3A2A1C")
    frutas("polpa_maracuja", ["#E3B23A", "#D9A02C", "#C9923A"], .0205, 5, aberto)


def polpa_uva():
    m = produto("polpa_uva", acab={"madeira": ("#D6A26C", 0, .6, "madeira_media")})
    caixote(m)
    rng = np.random.default_rng(8); j = Junta()
    for cx, cz in ((-.045, 0.0), (.042, .006), (0, -.012)):
        for k in range(26):
            t = k / 26
            a = k * 2.4
            rr = .030 * (1 - t) ** .6
            P, F = bola(.0098, .0098, .0098, 6, 2)
            j.poe(P, F, ["#5B2A6E", "#6B3480", "#4C2260", "#7A4090"][k % 4], (cx + rr * np.cos(a), .038 + .052 * t + rng.uniform(-.003, .003), cz + rr * np.sin(a) * 1.1))
        m.tubo("atlas", [(cx, .085, cz), (cx + .004, .104, cz), (cx + .012, .110, cz)], .0022, lados=5, cor="#7A5A34")
    j.solta(m, lim=60)
    m.caixa("atlas", (.034, .002, .028), (.020, .097, .012), ch=.0008, rot=(14, 30, 10), cor=FOLHA)
    m.caixa("atlas", (.030, .002, .026), (-.030, .096, .004), ch=.0008, rot=(-10, 70, -12), cor="#6BA850")
    return m.exportar()


def cafe_grao():
    m = produto("cafe_grao")
    m.loft("atlas", [[(x * w, y, z * d) for x, z in contorno(1, 1, .28, 3)] for w, d, y in ((.105, .075, 0), (.120, .085, .012), (.118, .080, .085), (.112, .060, .120), (.110, .020, .142), (.110, .012, .150))], cor="#7A4A2C")
    m.caixa("atlas", (.112, .010, .018), base=(0, .146, 0), ch=.003, seg=1, cor="#5A3420")
    disco(m, 0, .060, .0385, .032, "#F6E8CF")
    j = Junta()
    for s in (-1, 1):
        P, F = bola(.0095, .016, .005, 9, 4); j.poe(P, F, "#4A2A1A", (s * .010, .060, .046), giro(0, 0, s * 18))
    for x, z, a in ((.075, .045, 20), (.088, .028, 80), (.066, .060, 140), (.090, .056, 50)):
        P, F = bola(.008, .005, .011, 8, 3); j.poe(P, F, "#4A2A1A", (x, .005, z), giro(0, a, 0))
    j.solta(m, lim=60)
    return m.exportar()


def base_milkshake():
    m = produto("base_milkshake")
    m.caixa("atlas", (.085, .125, .070), base=(0, 0, 0), ch=.004, seg=2, cor="#FBEFEA")
    m.caixa("atlas", (.0855, .048, .0705), base=(0, .020, 0), ch=.004, seg=1, cor="#F08CB0")
    m.perfil("atlas", [(-.035, .124), (.035, .124), (.004, .158), (-.004, .158)], .085, ch=.002, seg=1, cor="#F6B7CD")
    m.caixa("atlas", (.085, .014, .007), base=(0, .154, 0), ch=.002, seg=1, cor="#FBEFEA")
    j = Junta()
    P, F = bola(.016, .018, .009, 10, 5); j.poe(P, F, "#D8353F", (0, .082, .037))
    for k in range(5):
        a = k * 2 * np.pi / 5 + np.pi / 2
        P, F = bola(.004, .008, .002, 5, 2); j.poe(P, F, FOLHA, (.007 * np.cos(a), .099 + .004 * np.sin(a), .042), giro(0, 0, np.degrees(a) - 90))
    j.solta(m, lim=60)
    m.torno("atlas", [(.024, .0), (.022, .010), (.017, .014), (.017, .020), (0, .020)], (.085, 0, .02), lados=12, cor="#F6C6D6", lim=50)
    return m.exportar()


# --- ovo ------------------------------------------------------------------------------------------
def _ovo(n=12, k=8, s=1.0):
    a = np.linspace(0, np.pi, k + 1)
    return [(max(0, .0165 * np.sin(t) * (1 + .10 * np.cos(t)) * s) if 0 < i < k else 0, (.0215 - .0215 * np.cos(t)) * s) for i, t in enumerate(a)]


def cartela_ovos():
    m = Modelo("cartela_ovos", LOJA + "cartela_ovos.glb", {"papelao": ("#A9A79C", 0, .85, None)}, sombra=.5, alcance=.05)
    def berco(u, v):
        x, z = (u - .5) * .19, (v - .5) * .125
        return (x, .020 - .013 * abs(np.cos(np.pi * (u * 3 - .5))) * abs(np.cos(np.pi * (v * 2 - .5))), z)
    m.grade("papelao", berco, 18, 12, esp=.0025)
    for s in (-1, 1):
        m.caixa("papelao", (.196, .016, .004), base=(0, .006, s * .064), ch=.001, seg=1)
        m.caixa("papelao", (.004, .016, .128), base=(s * .097, .006, 0), ch=.001, seg=1)
    for k in range(6):
        x, z = (k % 3 - 1) * .0633, (k // 3 - .5) * .0625
        no = f"ovo{k}"
        m.pivo(no, (x, .009, z))
        c = ["#E9C9A4", "#EBD0AE", "#DDB78E"][k % 3]
        m.torno("atlas", _ovo(), (x, .009, z), lados=12, no=no, cor=c, lim=80)
    return m.exportar()


def casca_ovo():
    """Metade da casca (+X), oca, com a borda quebrada. Duas viradas fazem o ovo inteiro."""
    m = produto("casca_ovo")
    R, L = .0205, .0265
    rng = np.random.default_rng(3); serr = rng.uniform(0, .0028, 19)
    def fora(u, v):
        a = u * 2 * np.pi; t = v * np.pi / 2
        s = serr[int(round(u * 18)) % 18] * (v > .99)
        y = np.cos(a) * np.sin(t); z = np.sin(a) * np.sin(t)
        return (L * .86 * np.cos(t) - s, .024 + y * L * (1 - .10 * y), z * R)
    m.grade("atlas", fora, 18, 6, esp=.0012, cor=lambda P: np.where((np.linalg.norm(P - [0, .024, 0], axis=1) < .0197)[:, None], linear("#FFF8EE"), linear("#E9C9A4")), lim=60)
    return m.exportar()


def quadro_especial():
    """Cavalete de balcão com quadro-negro dos dois lados: o jogo escreve o nome, o preço e põe a foto."""
    m = Modelo("quadro_especial", LOJA + "quadro_especial.glb", {"madeira": ("#C98E5B", 0, .55, "madeira_media"), "lousa": ("#33473D", 0, .8, None)}, sombra=.5, alcance=.08)
    for s in (0, 180):
        R = giro(0, s, 0) @ giro(-9.8, 0, 0)
        p = lambda x, y, z: tuple(giro(0, s, 0) @ (np.array([0, 0, .070]) + giro(-9.8, 0, 0) @ np.array([x, y, z])))
        m.caixa("lousa", (.262, .290, .006), p(0, .182, -.006), ch=0, rot=R, faz_sombra=False)
        for x in (-.139, .139):
            m.caixa("madeira", (.020, .362, .016), p(x, .183, -.006), ch=.003, seg=1, rot=R)
        for y in (.034, .333):
            m.caixa("madeira", (.262, .020, .015), p(0, y, -.006), ch=.003, seg=1, rot=R)
        m.caixa("madeira", (.180, .006, .018), p(0, .046, .008), ch=.001, seg=1, rot=R)
        m.caixa("atlas", (.034, .007, .007), p(.05, .053, .010), ch=.002, seg=1, rot=R, cor="#FBF7EE")
        m.caixa("atlas", (.028, .007, .007), p(-.03, .053, .010), ch=.002, seg=1, rot=R, cor="#F2C14E")
    for x in (-.10, .10):
        m.cilindro("metal", .004, .030, (x - .015, .358, 0), eixo="x", lados=8, ch=0)
    return m.exportar()


if __name__ == "__main__":
    todos = ["maquina_refrigerante", "refresqueira", "copo", "xarope_cola", "xarope_laranja", "xarope_guarana", "xarope_limao", "galao_agua", "garrafa_acerola", "garrafa_agua_gas", "polpa_laranja",
             "polpa_uva", "polpa_maracuja", "cafe_grao", "base_milkshake", "cartela_ovos", "casca_ovo", "quadro_especial"]
    for id in sys.argv[1:] or todos:
        globals()[id]()
