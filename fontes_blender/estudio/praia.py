"""Quiosque da praia: estações de cozinha (A), peças do quiosque (B), comida e bebida (C) e pesca (D).
Pedido do Claude no COMUNICACAO.md de 30/12, modelado pelo Duet com o kit do estúdio.
Madeira clara, bambu, palha, turquesa #2BA6A0, coral #FF7A59 e amarelo sol #FFC24B.
Uso (Blender como módulo): python fontes_blender/estudio/praia.py [ids...]"""
import sys
import numpy as np
from base import Modelo, giro, contorno, elipse, curva, INOX, CROMADO
from pratos import Junta, bola, mistura, suave, torno_em, COZ
from estacoes_mundo import tampo_furado, grade_boca, poco_boca, fim, bolinha, H, BX, PX, ZT, ZF

TURQUESA, CORAL, SOL = "#2BA6A0", "#FF7A59", "#FFC24B"
MADEIRA_PRAIA = ("#DDB383", 0.0, .6, "madeira_media")
BAMBU = ("#D9BC72", 0.0, .5, None)
PALHA = ("#D8B46A", 0.0, .85, None)
FERRO_PRAIA = ("#3B3A3C", .25, .6, None)
W = 1.2
ZM = (ZF + ZT) / 2


def estacao(id, cor, detalhe=SOL, **acab):
    base = {"pintura": (cor, 0.0, .45, None), "detalhe": (detalhe, 0.0, .45, None), "madeira": MADEIRA_PRAIA,
            "bambu": BAMBU, "metal": INOX, "puxador": CROMADO, "ferro": FERRO_PRAIA}
    return Modelo(id, COZ + id + ".glb", {**base, **acab})


def gomo_bambu(m, a, b, r, comp="bambu", nos=3):
    """Vara de bambu de a até b com anéis nos nós."""
    a, b = np.array(a, float), np.array(b, float)
    m.tubo(comp, [a, b], r, lados=8)
    for k in range(1, nos + 1):
        p = a + (b - a) * k / (nos + 1)
        m.tubo(comp, [p - (b - a) / np.linalg.norm(b - a) * .006, p + (b - a) / np.linalg.norm(b - a) * .006], r * 1.12, lados=8, tom=.9)


def corpo(m, prof=ZF - ZT, ripas=11):
    """Gabinete de ripas pintadas sobre pés de madeira, com faixa de cor embaixo do tampo."""
    zt, zf = ZF - prof, ZF
    zm = (zt + zf) / 2
    for x in (-.565, .565):
        for z in (zt + .035, zf - .035):
            m.caixa("madeira", (.055, .11, .055), base=(x, 0, z), ch=.01, seg=1, fora=("y-",))
    m.caixa("madeira", (W - .03, .03, prof - .01), base=(0, .095, zm), ch=.006, seg=1, malha=.4)
    larg = (W - .07) / ripas
    for i in range(ripas):
        x = -W / 2 + .035 + larg * (i + .5)
        m.caixa("pintura", (larg - .009, .555, .022), base=(x, .125, zf - .013), ch=.005, seg=1, tom=1 + .045 * ((i * 7 % 3) - 1), fora=("z-", "y-"))
    for s in (-1, 1):
        m.caixa("pintura", (.026, .555, prof - .03), base=(s * (W / 2 - .02), .125, zm - .01), ch=.006, seg=1, malha=.35, tom=.92)
    m.caixa("pintura", (W - .06, .555, .018), base=(0, .125, zt + .012), ch=0, malha=.4, tom=.75, fora=("z-",))
    m.caixa("detalhe", (W + .004, .052, prof + .02), base=(0, .68, zm), ch=.008, seg=1, malha=.4, fora=("y+",))


def tampo(m, furo=None, prof=.735, z0=None):
    """Tampo de madeira de 5 cm. furo: (x, raio) redondo ou (x, w, d) retangular."""
    z0 = ZF + .06 - prof / 2 if z0 is None else z0
    if furo is None:
        m.caixa("madeira", (W, .05, prof), base=(0, H - .05, z0), ch=.012, seg=2, malha=.4)
    elif len(furo) == 2:
        pts = [(x, z + z0) for x, z in contorno(W, prof, .03, 2)]
        tampo_furado(m, "madeira", pts, H - .05, .05, (furo[0], 0), furo[1], ch=.008)
    else:
        x, w, d = furo
        a, b = -W / 2, W / 2
        m.caixa("madeira", (b - (x + w / 2), .05, prof), base=((b + x + w / 2) / 2, H - .05, z0), ch=.012, seg=2, malha=.4)
        m.caixa("madeira", ((x - w / 2) - a, .05, prof), base=((a + x - w / 2) / 2, H - .05, z0), ch=.01, seg=1)
        zf, zt = z0 + prof / 2, z0 - prof / 2
        m.caixa("madeira", (w, .05, zf - d / 2), base=(x, H - .05, (zf + d / 2) / 2), ch=.01, seg=1)
        m.caixa("madeira", (w, .05, -d / 2 - zt), base=(x, H - .05, (zt - d / 2) / 2), ch=.01, seg=1)


def encosto_bambu(m, x0=-W / 2 + .02, x1=W / 2 - .02):
    """Três varas de bambu deitadas atrás do tampo."""
    for k, y in enumerate((H + .022, H + .060, H + .098)):
        gomo_bambu(m, (x0, y, ZT - .02), (x1, y, ZT - .02), .019, nos=4)
    for x in (x0 + .01, x1 - .01):
        m.cilindro("bambu", .022, .13, (x, H - .01, ZT - .02), lados=8, ch=.004, seg=1, tom=.85)


def botoes(m, xs, cor="#3B3A3C"):
    for x in xs:
        m.torno("atlas", [(.026, 0), (.026, .012), (.020, .022), (0, .024)], (x, .706, ZF + .022), eixo="z", lados=12, cor=cor, lim=60)
        m.caixa("atlas", (.006, .016, .004), (x, .713, ZF + .046), ch=0, cor="#FFF6E8", fora=("z-",))


def placa_peixe(m, cor="#FFF6E8"):
    """Peixinho recortado no meio da faixa da frente (marca da praia)."""
    pts = [(.05 * np.cos(t), .022 * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 14, endpoint=False)]
    m.prisma("atlas", [(x + .02, y) for x, y in pts], .006, (0, .706, ZF + .021), eixo="z", ch=.002, seg=1, cor=cor)
    m.prisma("atlas", [(-.03, 0), (-.06, .022), (-.06, -.022)], .006, (0, .706, ZF + .021), eixo="z", ch=.002, seg=1, cor=cor)


# --- A. Estações ---------------------------------------------------------------------------------
def fogareiro_praia():
    m = estacao("fogareiro_praia", CORAL, TURQUESA)
    corpo(m)
    tampo(m)
    m.caixa("metal", (.44, .012, .44), base=(BX, H, 0), ch=.004, seg=1)
    grade_boca(m, BX, .14, prato=False)
    m.vazio("boca", (BX, .80, 0))
    botoes(m, (-.46, -.20))
    placa_peixe(m)
    encosto_bambu(m)
    fim(m)


def brasa_praia():
    m = estacao("brasa_praia", TURQUESA, CORAL, brasa=("#FFFFFF", 0.0, .7, None))
    corpo(m)
    bw, bd = .46, .40
    tampo(m, furo=(BX, bw, bd))
    y0 = H - .11
    m.cuba("ferro", (bw - .01, .11, bd - .01), (BX, y0, 0), ch=.01, seg=1)
    m.moldura("ferro", (bw + .05, bd + .05), (bw - .01, bd - .01), .025, (BX, H - .005, 0), ch=.005, seg=1)
    for s in (-1, 1):
        m.cilindro("ferro", .014, .03, (BX + s * (bw / 2 + .035), H + .0, 0), eixo="x", lados=8, ch=.003, seg=1)
    m.pivo("brasa", (BX, y0, 0))
    j = Junta()
    r = np.random.default_rng(3)
    for i in range(46):
        P, F = bola(r.uniform(.022, .036), r.uniform(.016, .024), r.uniform(.02, .032), nl=6, na=2)
        t = r.uniform(0, 1)
        j.poe(P, F, mistura("#3A2E2A", "#FF5A1F", t ** .7) * 1.0, (BX + r.uniform(-.19, .19), y0 + .025 + r.uniform(0, .03), r.uniform(-.16, .16)), giro(0, r.uniform(0, 360), r.uniform(-20, 20)))
    j.solta(m, "brasa", no="brasa", lim=60)
    for k in range(9):
        x = BX - bw / 2 + .03 + (bw - .06) * k / 8
        m.cilindro("metal", .0045, bd - .02, (x, .80 - .0045, -(bd - .02) / 2), eixo="z", lados=6, ch=0)
    for z in (-.15, 0, .15):
        m.cilindro("metal", .005, bw - .02, (BX - (bw - .02) / 2, .80 - .013, z), eixo="x", lados=6, ch=0)
    m.vazio("boca", (BX, .80, 0))
    placa_peixe(m)
    encosto_bambu(m)
    fim(m)


def tacho_praia():
    m = estacao("tacho_praia", SOL, TURQUESA)
    corpo(m)
    tampo(m, furo=(BX, .205))
    poco_boca(m, .205)
    y = .80
    m.torno("ferro", [(.128, y - .016), (.128, y - .003), (.132, y), (.150, y), (.154, y - .004), (.154, y - .016), (.128, y - .016)], (BX, 0, 0), lados=24, lim=40)
    for k in range(4):
        a = k * np.pi / 2 + np.pi / 4
        m.caixa("ferro", (.072, .014, .022), (BX + .180 * np.cos(a), y - .009, .180 * np.sin(a)), ch=.003, seg=1, rot=(0, -np.degrees(a), 0), fora=("y-",))
    botoes(m, (-.46,))
    placa_peixe(m, CORAL)
    encosto_bambu(m)
    ex, ez = .27, -.30
    m.caixa("metal", (.40, .010, .11), base=(ex, H + .012, ez), ch=.003, seg=1)
    for s in (-1, 1):
        m.caixa("metal", (.008, .012, .10), base=(ex + s * .19, H, ez), ch=0)
    for k in range(9):
        m.tubo("metal", [(ex - .18 + .045 * k, H + .024, ez - .05), (ex - .18 + .045 * k, H + .07, ez - .05)], .0035, lados=5)
    m.tubo("metal", [(ex - .19, H + .07, ez - .05), (ex + .19, H + .07, ez - .05)], .004, lados=6)
    fim(m)


def frutas(m, x, y, z, abacaxi=True):
    m.torno("atlas", [(.0, -.03), (.028, -.024), (.034, 0), (.028, .024), (0, .03)], (x, y + .03, z), lados=10, cor="#F28C28", lim=80)
    m.torno("atlas", [(.0, -.024), (.023, -.019), (.027, 0), (.023, .019), (0, .024)], (x + .075, y + .024, z + .01), lados=10, cor="#8CC63F", lim=80)
    if not abacaxi:
        return
    m.torno("atlas", [(.0, 0), (.040, .012), (.044, .06), (.036, .10), (0, .112)], (x + .17, y, z), lados=10, cor="#E0A23A", lim=70)
    for k in range(5):
        a = k * 2 * np.pi / 5
        m.caixa("atlas", (.012, .07, .004), (x + .17 + .012 * np.cos(a), y + .14, z + .012 * np.sin(a)), ch=0, rot=(np.degrees(.35 * np.sin(a)), -np.degrees(a), np.degrees(.35 * np.cos(a))), cor="#5E9E44")


def copos(m, x, y, z, n=3):
    for k in range(n):
        m.torno("vidro_copo", [(.028, 0), (.03, .004), (.034, .11), (.031, .11), (.026, .006), (0, .006)], (x + .07 * k, y, z), lados=12, lim=70)


def bar_praia():
    m = estacao("bar_praia", TURQUESA, SOL, vidro_copo=("#DDF2F0", 0.0, .1, None))
    corpo(m)
    cw, cd = .40, .34
    tampo(m, furo=(BX, cw, cd))
    m.cuba("metal", (cw, H - .72, cd), (BX, .72, 0), ch=.012, seg=1)
    m.moldura("metal", (cw + .04, cd + .04), (cw, cd), .012, (BX, H, 0), ch=.004, seg=1)
    j = Junta()
    r = np.random.default_rng(5)
    for i in range(34):
        s = r.uniform(.026, .034)
        P = np.array([(x, y, z) for x in (-s / 2, s / 2) for y in (-s / 2, s / 2) for z in (-s / 2, s / 2)])
        F = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        j.poe(P, F, "#E8F6FA", (BX + r.uniform(-.16, .16), .735 + r.uniform(0, .035), r.uniform(-.13, .13)), giro(r.uniform(0, 40), r.uniform(0, 90), r.uniform(0, 40)))
    j.solta(m, "atlas", lim=30)
    m.vazio("boca", (BX, .80, 0))
    for x in (-.56, .56):
        gomo_bambu(m, (x, H, ZT - .01), (x, 1.15, ZT - .01), .02, nos=2)
    for y in (.90, 1.03):
        m.caixa("madeira", (1.16, .022, .13), base=(0, y, ZT + .045), ch=.005, seg=1)
    copos(m, -.46, .922, ZT + .05, 5)
    copos(m, .14, .922, ZT + .05, 5)
    for x in (-.50, -.25, 0.0, .25):
        frutas(m, x, 1.052, ZT + .05, abacaxi=False)
    placa_peixe(m)
    fim(m)


def mesa_peixe():
    m = estacao("mesa_peixe", TURQUESA, CORAL, tabua=("#F4F1EA", 0.0, .7, None))
    prof = .62
    corpo(m, prof=prof)
    z0 = ZF + .06 - .70 / 2
    cx, cw, cd = BX, .40, .36
    tampo(m, furo=(cx, cw + .02, cd + .02), prof=.70, z0=z0)
    m.cuba("metal", (cw, .16, cd), (cx, H - .16, 0), ch=.015, seg=1)
    m.moldura("metal", (cw + .05, cd + .05), (cw, cd), .012, (cx, H, 0), ch=.004, seg=1)
    m.cilindro("metal", .03, .006, (cx, H - .16, 0), lados=12, ch=0, tom=.6)
    tz = z0 - .70 / 2 + .05
    m.cilindro("puxador", .018, .03, (cx, H, tz), lados=10, ch=.004, seg=1)
    m.tubo("puxador", curva([(cx, H + .02, tz), (cx, H + .18, tz), (cx, H + .20, tz + .11), (cx, H + .13, tz + .16)], .05, 4), .011, lados=8)
    for s in (-1, 1):
        m.tubo("puxador", [(cx + s * .05, H + .03, tz), (cx + s * .05, H + .06, tz + .015)], .007, lados=6)
        m.cilindro("atlas", .012, .012, (cx + s * .05, H + .06, tz + .015), lados=8, cor=CORAL if s < 0 else TURQUESA)
    m.caixa("tabua", (.54, .03, .36), base=(PX - .03, H, 0), ch=.01, seg=2, malha=.3)
    m.caixa("atlas", (.50, .0015, .005), (PX - .03, H + .0305, .15), ch=0, cor="#D9D2C4")
    m.vazio("boca", (BX, .80, 0))
    placa_peixe(m)
    encosto_bambu(m)
    fim(m)


def caixa_gelo_praia():
    m = Modelo("caixa_gelo_praia", COZ + "caixa_gelo_praia.glb",
               {"pintura": ("#2BA6A0", 0.0, .4, None), "detalhe": ("#FFF6E8", 0.0, .45, None), "puxador": ("#FF7A59", 0.0, .45, None)})
    w, h, d, ht = .90, .62, .55, .14
    hc = h - ht
    m.caixa("pintura", (w, hc, d), base=(0, .02, 0), ch=.035, seg=3, malha=.25)
    m.caixa("detalhe", (w - .04, hc - .12, .01), (0, .02 + hc / 2 - .02, d / 2 + .002), ch=.004, seg=1, fora=("z-",))
    for x in (-.36, .36):
        for z in (-.21, .21):
            m.cilindro("atlas", .03, .022, (x, 0, z), lados=10, ch=.006, seg=1, cor="#3B3A3C")
    for s in (-1, 1):
        m.caixa("puxador", (.03, .05, .20), (s * (w / 2 + .012), .02 + hc - .12, 0), ch=.01, seg=2)
    m.pivo("tampa", (0, .02 + hc, -d / 2))
    m.caixa("pintura", (w + .01, ht, d + .01), base=(0, .02 + hc, 0), ch=.035, seg=3, malha=.25, no="tampa", tom=1.06)
    m.caixa("detalhe", (w - .10, .015, d - .10), base=(0, .02 + h, 0), ch=.006, seg=1, no="tampa")
    m.caixa("puxador", (.26, .03, .045), base=(0, .02 + h + .012, 0), ch=.012, seg=2, no="tampa")
    m.caixa("puxador", (.10, .05, .02), (0, .02 + hc + .02, d / 2 + .01), ch=.006, seg=1, no="tampa")
    for x in (-.30, .30):
        m.cilindro("atlas", .012, .08, (x - .04, .02 + hc, -d / 2 - .008), eixo="x", lados=8, ch=0, cor="#9AA3A8")
    m.vazio("ponto_uso", (0, 0, .65))
    return m.exportar("pesos")


ESTACOES = [fogareiro_praia, brasa_praia, tacho_praia, bar_praia, mesa_peixe, caixa_gelo_praia]
TODOS = ESTACOES

if __name__ == "__main__":
    for f in TODOS:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
