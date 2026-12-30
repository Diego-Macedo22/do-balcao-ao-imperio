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
    m.alfa["vidro_copo"] = .35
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


# --- B. Quiosque -----------------------------------------------------------------------------------
QUI = "assets/modelos/loja/quiosque/"


def peca(id, **acab):
    base = {"madeira": MADEIRA_PRAIA, "bambu": BAMBU, "palha": PALHA, "pintura": (CORAL, 0.0, .45, None),
            "detalhe": ("#FFF6E8", 0.0, .5, None), "metal": INOX, "lona": ("#FFFFFF", 0.0, .8, None)}
    return Modelo(id, QUI + id + ".glb", {**base, **acab})


def listras(a, b, eixo=0, passo=.08):
    return lambda L: mistura(a, b, (np.floor(L[:, eixo] / passo) % 2))


def tom_palha(L):
    t = .5 + .5 * np.sin(L[:, 0] * 9.1 + L[:, 2] * 6.3) * np.sin(L[:, 0] * 2.3 - L[:, 2] * 3.7 + L[:, 1] * 4)
    return mistura("#B98C45", "#EBCB86", t)


def tronco(m, a, b, r, comp="madeira", r2=None, lados=9, no=None):
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    L = np.linalg.norm(d)
    p = m.cilindro(comp, r, L, (0, 0, 0), lados=lados, ch=r * .25, seg=1, r2=r2 or r * .88, no=no)
    y = d / L
    x = np.cross(y, [0, 0, 1.0] if abs(y[2]) < .9 else [1.0, 0, 0]); x /= np.linalg.norm(x)
    z = np.cross(x, y)
    p["P"] = p["L"] @ np.stack([x, y, z], 1).T + a
    return p


def telhado_quatro_aguas(m, w, d, ye, yr, esp, no, n=26, franja=.06, comp="palha", inchaco=.12):
    """Casca de palha: anel do beiral (com franja ondulada) até o cume; por baixo acompanha a inclinação."""
    rl = max(w / 2 - d / 2, 0)
    per = []
    for lado in range(4):
        for k in range(n):
            u = k / n
            if lado == 0:
                per.append((-w / 2 + w * u, d / 2))
            elif lado == 1:
                per.append((w / 2, d / 2 - d * u))
            elif lado == 2:
                per.append((w / 2 - w * u, -d / 2))
            else:
                per.append((-w / 2, -d / 2 + d * u))
    per = np.array(per)
    cume = np.stack([np.clip(per[:, 0], -rl, rl), np.zeros(len(per))], 1)
    onda = franja * (.5 + .5 * np.cos(np.arange(len(per)) * np.pi))

    def anel(t, dy, larga=0.0):
        xz = cume + (per - cume) * (1 - t) * (1 + larga)
        y = yr + (ye - yr) * (1 - t) + dy + inchaco * np.sin(np.pi * (1 - t)) * (t > 0) * (t < 1)
        y = np.broadcast_to(y, (len(xz),))
        return [(x, yy, z) for (x, z), yy in zip(xz, y)]

    beira_cima = anel(0, 0)
    beira_baixo = [(x, y - esp - o, z) for (x, y, z), o in zip(beira_cima, onda)]
    secoes = [anel(1, -esp * .6), anel(.5, -esp), beira_baixo, beira_cima, anel(.5, 0), anel(1, 0)]
    m.loft(comp, secoes, tampas=(False, False), no=no, cor=tom_palha, lim=55)


def cobertura_sape():
    m = peca("cobertura_sape")
    m.pivo("postes", (0, 0, 0))
    m.pivo("telhado", (0, 0, 0))
    xs, zs = (-4.2, 0.0, 4.2), (-2.5, 2.5)
    for x in xs:
        for z in zs:
            tronco(m, (x, 0, z), (x, 2.52, z), .12, r2=.105, no="postes")
            m.cilindro("madeira", .15, .05, (x, 0, z), lados=9, ch=.02, seg=1, no="postes", tom=.85)
    for z in zs:
        tronco(m, (-4.55, 2.40, z), (4.55, 2.40, z), .09, no="postes", lados=8)
    for x in xs:
        tronco(m, (x, 2.47, -2.75), (x, 2.47, 2.75), .08, no="postes", lados=8)
    rl = 4.8 - 2.9
    tronco(m, (-rl - .2, 3.62, 0), (rl + .2, 3.62, 0), .085, no="postes", lados=8)
    for x, z in ((-4.2, -2.5), (-4.2, 2.5), (4.2, -2.5), (4.2, 2.5), (0, -2.5), (0, 2.5)):
        tronco(m, (x, 2.47, z), (np.clip(x, -rl, rl), 3.60, 0), .065, no="postes", lados=7)
    telhado_quatro_aguas(m, 9.6, 5.8, 2.45, 3.80, .16, "telhado", n=28, franja=.09)
    telhado_quatro_aguas(m, 6.9, 3.2, 3.18, 3.86, .12, "telhado", n=18, franja=.06, inchaco=.05)
    m.cilindro("palha", .16, 2 * rl + .9, (-rl - .45, 3.84, 0), eixo="x", lados=10, ch=.06, seg=2, no="telhado", cor="#C9A05A")
    for x in (-rl - .1, 0, rl + .1):
        m.cilindro("bambu", .17, .08, (x - .04, 3.84, 0), eixo="x", lados=10, ch=.01, seg=1, no="telhado", tom=.8)
    return m.exportar("pesos")


def balcao_bambu():
    m = peca("balcao_bambu", pintura=(TURQUESA, 0.0, .45, None))
    w, d, h = 2.10, .70, .80
    m.caixa("madeira", (w, .05, d), base=(0, h - .05, 0), ch=.012, seg=2, malha=.5)
    m.caixa("pintura", (w - .02, .045, d - .06), base=(0, h - .095, -.01), ch=.006, seg=1, malha=.5)
    n = 30
    for i in range(n):
        x = -w / 2 + .04 + (w - .08) * (i + .5) / n
        gomo_bambu(m, (x, .02, d / 2 - .07), (x, h - .095, d / 2 - .07), .03, nos=2)
    m.caixa("madeira", (w - .03, .04, d - .12), base=(0, 0, -.03), ch=.008, seg=1, malha=.5)
    m.caixa("madeira", (w - .05, .03, d - .16), base=(0, .40, -.06), ch=.006, seg=1, malha=.5, tom=.9)
    for s in (-1, 1):
        m.caixa("madeira", (.05, h - .095, d - .12), base=(s * (w / 2 - .035), 0, -.03), ch=.008, seg=1, malha=.4, tom=.92)
    gomo_bambu(m, (-w / 2, h - .02, d / 2 + .005), (w / 2, h - .02, d / 2 + .005), .026, nos=5)
    m.vazio("ponto_pedido", (0, 0, 1.1))
    return m.exportar("pesos")


def placa_quiosque():
    m = peca("placa_quiosque", pintura=(CORAL, 0.0, .45, None))
    hp = 1.02
    zp = .10
    m.pivo("placa", (0, .08 + hp / 2, zp))
    pts = [(.25 * np.sin(t) * (1 - .25 * max(0, np.cos(t))), hp / 2 * np.cos(t)) for t in np.linspace(0, 2 * np.pi, 30, endpoint=False)]
    pts = [(x, y + .03 * (y > 0) * (y / (hp / 2)) ** 4) for x, y in pts]
    m.prisma("pintura", [(x, -y) for x, y in pts], .035, (0, .08 + hp / 2, zp - .0175), eixo="z", ch=.012, seg=2, no="placa")
    m.prisma("detalhe", [(x * .86, -y * .9) for x, y in pts], .004, (0, .08 + hp / 2, zp + .0175), eixo="z", ch=.0015, seg=1, no="placa")
    m.prisma("detalhe", [(x * .86, -y * .9) for x, y in pts], .004, (0, .08 + hp / 2, zp - .0215), eixo="z", ch=.0015, seg=1, no="placa", rot=(0, 180, 0))
    for s in (-1, 1):
        tronco(m, (s * .24, 0, .03), (s * .09, 1.10, -.06), .022, lados=6)
    tronco(m, (0, 0, -.30), (0, 1.08, -.08), .022, lados=6)
    tronco(m, (-.23, .10, .025), (.23, .10, .025), .016, lados=6)
    m.caixa("madeira", (.46, .025, .07), base=(0, .055, .085), ch=.008, seg=1)
    return m.exportar("pesos")


def mesa_praia():
    m = peca("mesa_praia")
    h = .70
    m.prisma("madeira", elipse(.90, .90, 28), .04, (0, h - .04, 0), ch=.012, seg=2)
    for k in range(5):
        z = -.36 + .18 * k
        m.caixa("atlas", (.86 * np.sqrt(max(0, 1 - (z / .45) ** 2)), .002, .008), base=(0, h, z + .09), ch=0, cor="#B48A5E", fora=("y-",))
    m.cilindro("bambu", .045, h - .04, (0, 0, 0), lados=10, ch=.01, seg=1)
    for k in range(4):
        a = k * np.pi / 2 + np.pi / 4
        tronco(m, (0, .22, 0), (.34 * np.cos(a), .0, .34 * np.sin(a)), .025, comp="bambu", lados=7)
        tronco(m, (0, h - .05, 0), (.25 * np.cos(a), h - .05, .25 * np.sin(a)), .02, comp="bambu", lados=6)
    return m.exportar("pesos")


def cadeira_praia():
    m = peca("cadeira_praia", lona=("#FFFFFF", 0.0, .85, None))
    w, ys = .52, .42
    lona = listras(TURQUESA, "#FFF6E8", 0, .065)
    for s in (-1, 1):
        x = s * (w / 2 - .02)
        tronco(m, (x, 0, .24), (x, .86, -.26), .018, lados=6)
        tronco(m, (x, 0, -.25), (x, ys + .02, .22), .018, lados=6)
        tronco(m, (x, ys + .03, .25), (x, ys + .03, -.13), .016, lados=6)
    for z in (.24, -.25):
        tronco(m, (-w / 2 + .02, .03, z), (w / 2 - .02, .03, z), .014, lados=6)
    m.grade("lona", lambda u, v: (-w / 2 + .035 + (w - .07) * u, ys + .02 - .045 * np.sin(np.pi * v), .21 - .34 * v), 8, 6, esp=.006, cor=lona)
    m.grade("lona", lambda u, v: (-w / 2 + .035 + (w - .07) * u, .52 + .30 * v, -.13 - .10 * v - .03 * np.sin(np.pi * v)), 8, 4, esp=.006, cor=lona)
    return m.exportar("pesos")


def espreguicadeira():
    m = peca("espreguicadeira", lona=("#FFFFFF", 0.0, .85, None))
    w, L = .66, 1.75
    for s in (-1, 1):
        m.caixa("madeira", (.05, .07, L), base=(s * (w / 2 - .025), .22, 0), ch=.012, seg=1)
        for z in (-L / 2 + .1, L / 2 - .1):
            m.caixa("madeira", (.05, .22, .05), base=(s * (w / 2 - .03), 0, z), ch=.01, seg=1, tom=.9)
    for k in range(13):
        z = .05 + (L / 2 - .12) * k / 12
        m.caixa("madeira", (w - .1, .02, .055), base=(0, .29, z), ch=.006, seg=1, tom=1 + .04 * (k % 2))
    lona = listras(CORAL, "#FFF6E8", 0, .08)
    m.grade("lona", lambda u, v: (-w / 2 + .07 + (w - .14) * u, .32 + .01 * np.sin(np.pi * u), .78 - .74 * v), 6, 6, esp=.03, cor=lona)
    ang = np.radians(48)
    lb = .78
    for s in (-1, 1):
        tronco(m, (s * (w / 2 - .06), .30, -.02), (s * (w / 2 - .06), .30 + lb * np.sin(ang), -.02 - lb * np.cos(ang)), .022, lados=6)
    for k in range(9):
        t = .1 + .85 * k / 8
        m.caixa("madeira", (w - .14, .02, .05), (0, .32 + lb * np.sin(ang) * t, -.04 - lb * np.cos(ang) * t), ch=.006, seg=1, rot=(-(90 - 48), 0, 0))
    m.grade("lona", lambda u, v: (-w / 2 + .09 + (w - .18) * u, .35 + (lb - .1) * np.sin(ang) * v + .02 * np.sin(np.pi * u), -.04 + .03 - (lb - .1) * np.cos(ang) * v), 6, 5, esp=.04, cor=lona)
    tronco(m, (-w / 2 + .06, .32, -.40), (w / 2 - .06, .32, -.40), .015, lados=6)
    return m.exportar("pesos")


def guarda_sol_palha():
    m = peca("guarda_sol_palha")
    h, r = 2.3, 1.15
    tronco(m, (0, 0, 0), (0, h - .05, 0), .035, comp="bambu", lados=8)
    m.torno("madeira", [(.10, 0), (.10, .03), (.04, .06), (0, .06)], (0, 0, 0), lados=10)
    n = 24
    al = .75
    yc = lambda rr: h - al * rr / r
    for k in range(8):
        a = k * np.pi / 4
        tronco(m, (0, h - .12, 0), (r * .9 * np.cos(a), yc(r * .9) - .05, r * .9 * np.sin(a)), .012, comp="bambu", lados=5)
    T = np.arange(n) * 2 * np.pi / n
    on = [.05 * np.cos(k * np.pi * 7 / 3) for k in range(n)]
    anel = lambda rr, y, o=None: [((rr + (o[i] if o else 0)) * np.cos(t), y - (abs(o[i]) * .6 if o else 0), (rr + (o[i] if o else 0)) * np.sin(t)) for i, t in enumerate(T)]
    m.loft("palha", [anel(r, yc(r) - .05, on), anel(r, yc(r)), anel(r * .5, yc(r * .5) + .02), anel(.01, h + .03)], tampas=(True, False), cor=tom_palha, lim=60)
    for rr in (.78, .44):
        m.loft("palha", [anel(rr + .12, yc(rr) - .07, on), anel(rr + .12, yc(rr) + .03), anel(rr - .18, yc(rr - .18) + .05)], tampas=(True, False), cor=tom_palha, lim=60)
    m.torno("bambu", [(.05, h - .02), (.04, h + .0), (0, h + .0)], (0, 0, 0), lados=8)
    return m.exportar("pesos")


def prancha_placa():
    m = peca("prancha_placa", pintura=(TURQUESA, 0.0, .35, None))
    hb, wb = 1.80, .48
    pts = []
    for t in np.linspace(0, np.pi, 18):
        y = -np.cos(t)
        x = np.sin(t) * (1 - .35 * max(0, y) ** 2)
        pts.append((x * wb / 2, (y * .5 + .5) * hb))
    pts += [(-x, y) for x, y in pts[-2:0:-1]]
    zc = 0.0
    m.prisma("detalhe", [(x, -y) for x, y in pts], .05, (0, .10, zc - .025), eixo="z", ch=.02, seg=2)
    m.prisma("pintura", [(x * .32 + .0, -y) for x, y in pts], .004, (0, .10, zc + .025), eixo="z", ch=.0015, seg=1)
    m.prisma("pintura", [(x * .32, -y) for x, y in pts], .004, (0, .10, zc - .029), eixo="z", ch=.0015, seg=1)
    for k, c in enumerate((CORAL, SOL)):
        m.caixa("atlas", (wb * .8, .025, .003), (0, .10 + hb * (.62 + .05 * k), zc + .0262), ch=0, cor=c, fora=("z-",))
    j = Junta()
    P, F = bola(.25, .09, .10, nl=10, na=2)
    j.poe(P, F, "#E9D3A5", (0, .02, 0))
    j.solta(m, "atlas", lim=70)
    return m.exportar("pesos")


def varal_praia():
    m = peca("varal_praia", lampadas=("#FFE7A8", 0.0, .3, None))
    L, ya, sag = 4.0, 2.35, .26
    xs = np.linspace(-L / 2, L / 2, 25)
    ys = ya - sag * (1 - (xs / (L / 2)) ** 2)
    m.tubo("atlas", [(x, y, 0) for x, y in zip(xs, ys)], .005, lados=5, cor="#3B3A3C")
    for x in (-L / 2, L / 2):
        m.torno("atlas", [(.012, -.02), (.012, .02)], (x, ya, 0), lados=6, cor="#3B3A3C")
    m.pivo("lampadas", (0, 0, 0))
    cores = ("#FFE7A8", "#FFD0A0", "#FFF3C9")
    for k in range(13):
        x = -L / 2 + .25 + (L - .5) * k / 12
        y = ya - sag * (1 - (x / (L / 2)) ** 2)
        m.cilindro("atlas", .012, .03, (x, y - .035, 0), lados=8, ch=0, cor="#3B3A3C")
        m.torno("lampadas", [(.0, -.07), (.022, -.06), (.03, -.035), (.016, -.008), (.0, -.005)], (x, y - .005, 0), lados=10, cor=cores[k % 3], lim=70, no="lampadas")
    return m.exportar("pesos")


QUIOSQUE = [cobertura_sape, balcao_bambu, placa_quiosque, mesa_praia, cadeira_praia, espreguicadeira, guarda_sol_palha, prancha_placa, varal_praia]


# --- C. Comida e bebida ------------------------------------------------------------------------------
import inspect
import pratos
from pratos import Domo, ajusta, alinha, comida, linear


def _derivar_tilapia(novo, ajuste, cores=None, sem_grelha=False):
    """Gera uma função irmã da tilápia de pratos.py, trocando nome, cores e medida."""
    src = inspect.getsource(pratos.tilapia).replace("def tilapia(", f"def _{novo}(").replace('"tilapia_" + ponto', f'"{novo}" + ("_" + ponto if ponto != "inteiro" else "")')
    src = src.replace("ajusta(m, .24, .04, .10)", f"ajusta(m, {ajuste[0]}, {ajuste[1]}, {ajuste[2]})")
    if cores:
        src = src.replace(')}[ponto]', '), **' + repr(cores) + '}[ponto]', 1)
    if sem_grelha:
        src = src.replace('if ponto == "pronto":      # grelha', 'if False:')
    ns = dict(vars(pratos))
    exec(src, ns)
    return ns["_" + novo]


_frito = _derivar_tilapia("peixe_frito", (.22, .038, .092), {
    "pronto": ("#A8601C", "#D99A3E", "#EDC277", "#B06A22", "#7A4314", "#F3E6CC", "#3A241A")}, sem_grelha=True)
_inteiro = _derivar_tilapia("peixe_inteiro", (.22, .038, .092), {
    "inteiro": ("#5F7C8A", "#B9CCD2", "#EEE6DE", "#9FB3BA", "#6E8790", "#F6EEDF", "#2B2A30")})


def peixe_frito_cru(): _frito("cru")
def peixe_frito_pronto(): _frito("pronto")
def peixe_frito_queimado(): _frito("queimado")
def peixe_inteiro(): _inteiro("inteiro")


PONTOS = {"cru": 0, "pronto": 1, "queimado": 2}


def tubo_arco(j, pts, raios, cores, lados=8, achata=1.0):
    """Tubo por pontos com raio e cor por ponto, fechado nas pontas (camarão, linguiça)."""
    pts = np.array(pts, float)
    P, C, F = [], [], []
    for i, (p, r) in enumerate(zip(pts, raios)):
        t = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        t /= np.linalg.norm(t)
        u = np.cross(t, [0, 1.0, 0]) if abs(t[1]) < .9 else np.cross(t, [1.0, 0, 0])
        u /= np.linalg.norm(u)
        v = np.cross(u, t)
        for a in np.arange(lados) * 2 * np.pi / lados:
            P.append(p + r * (np.cos(a) * u + achata * np.sin(a) * v))
            C.append(linear(cores[i]) if isinstance(cores[i], str) else cores[i])
    n = len(pts)
    F = [(k * lados + i, k * lados + (i + 1) % lados, (k + 1) * lados + (i + 1) % lados, (k + 1) * lados + i) for k in range(n - 1) for i in range(lados)]
    F += [tuple(range(lados))[::-1], tuple(range((n - 1) * lados, n * lados))]
    j.poe(P, [f[::-1] for f in F], np.array(C))  # faces pra fora


def arco_camarao(n=9, comp=.09, curva=1.6):
    t = np.linspace(0, 1, n)
    a = t * curva
    R = comp / curva
    return np.stack([-R * np.cos(a) + R, np.zeros(n) + .0, R * np.sin(a)], 1) - [comp * .35, 0, comp * .25], t


def camarao_limpo(j, pos, Rm, s=1.0, ponto=1):
    cor = [("#E9A99A", "#F3D0C4"), ("#EE6232", "#FFB08A"), ("#3A2722", "#5B3E33")][ponto]
    pts, t = arco_camarao(9, .075 * s, 2.2)
    raios = [(.0035 + .0095 * np.sin(np.pi * min(1, (1 - u) * 1.15)) ** .6) * s for u in t]
    cores = [mistura(cor[1], cor[0], .5 + .5 * np.cos(u * 28)) for u in t]
    jj = Junta()
    tubo_arco(jj, pts, raios, cores, lados=8, achata=.85)
    P = np.concatenate(jj.P) @ np.asarray(Rm).T + pos
    j.poe(P, jj.F, np.concatenate(jj.C))
    rabo = np.array([[.0, 0, 0], [-.012, 0, .010], [-.016, 0, -.004], [-.004, 0, -.012]]) * s
    q = rabo @ giro(0, 40, 0).T + pts[-1] + [0, 0, 0]
    j.poe(q @ np.asarray(Rm).T + pos, [(0, 1, 2), (0, 2, 3)], cor[0] if ponto != 1 else "#E2553A", dois_lados=True)


def camarao_casca():
    m = comida("camarao_casca", alcance=.02, sombra=.5)
    L = .13
    segs = [(-.020, .030, .0150), (.010, .040, .0140), (.040, .062, .0122), (.062, .082, .0102), (.082, .100, .0082)]
    m.pivo("corpo", (0, 0, 0))
    for k, (x0, x1, r) in enumerate(segs):
        xs = np.linspace(x0, x1, 3)
        arco = lambda x: (x, .016 + .010 * np.sin(np.pi * (x + .04) / .17), 0)
        j = Junta()
        tubo_arco(j, [arco(x) for x in xs], [r * .82] * 3, ["#F4D9CC", "#F0CFC0", "#F4D9CC"], lados=8, achata=.85)
        j.solta(m, "atlas", no="corpo", lim=70)
        if k == 0:
            continue
        no = f"casca_{k}"
        c = np.array(arco((x0 + x1) / 2))
        m.pivo(no, c)
        j = Junta()
        tubo_arco(j, [arco(x) for x in np.linspace(x0 - .003, x1 + .003, 3)], [r, r * 1.03, r * .97], ["#C9734E", "#E39A72", "#C9734E"], lados=8, achata=.85)
        j.solta(m, "atlas", no=no, lim=70)
    rabo = [(.098, 0), (.118, -.013), (.128, -.008), (.124, 0), (.128, .008), (.118, .013)]
    m.prisma("atlas", rabo, .004, (0, .016, 0), ch=.001, seg=1, no="corpo", cor="#D65A3A")
    m.pivo("cabeca", (-.020, .02, 0))
    j = Junta()
    tubo_arco(j, [(-.020, .018, 0), (-.035, .020, 0), (-.048, .019, 0), (-.056, .016, 0)], [.0165, .016, .012, .004], ["#C76A48", "#E08A62", "#E39A72", "#C76A48"], lados=9, achata=.8)
    j.solta(m, "atlas", no="cabeca", lim=70)
    for z in (-.008, .008):
        m.torno("atlas", [(.0028, 0), (.0024, .002), (0, .0026)], (-.044, .028, z), lados=6, no="cabeca", cor="#1E1A1A")
        m.tubo("atlas", [(-.054, .020, z * .5), (-.064, .025, z * 2.0), (-.072, .023, z * 3.5)], .0009, lados=4, no="cabeca", cor="#B85A3A")
    for i in range(4):
        for z in (-.007, .007):
            m.tubo("atlas", [(-.030 - .006 * i, .006, z), (-.032 - .006 * i, -.0, z * 1.8)], .0008, lados=4, no="cabeca", cor="#C76A48")
    T = np.concatenate([p["P"] for p in m.pecas])
    c = np.array([(T[:, 0].min() + T[:, 0].max()) / 2, T[:, 1].min(), 0])
    f = .13 / (T[:, 0].max() - T[:, 0].min())
    for p in m.pecas:
        p["P"] = (p["P"] - c) * f
    for k in m.pivos:
        m.pivos[k] = (m.pivos[k] - c) * f
    return m.exportar()


def _monte(id, w, h, d, seed, base_cor):
    m = comida(id, alcance=.02, sombra=.55)
    dm = Domo(w, h, d, p=1.8, q=.7, seed=seed)
    j = Junta()
    P, F = dm.malha(16, (1, .85, .55))
    j.poe(P, F, base_cor)
    return m, dm, j, np.random.default_rng(seed)


def camarao_alho_monte():
    m, d, j, r = _monte("camarao_alho_monte", .08, .02, .07, 11, "#E7A57E")
    for k, (rho, t) in enumerate(d.espalha(9, .9, 2, .5)):
        camarao_limpo(j, d.ponto(rho, t) + [0, .004, 0], alinha(d.normal(rho, t), r.uniform(0, 6.28)), s=.42, ponto=1)
    for rho, t in d.espalha(16, .97, 5, .5):
        P, F = bola(.0034, .0022, .003, 5, 1)
        j.poe(P, F, ["#F2D38A", "#D9A64A"][r.integers(2)], d.ponto(rho, t) + [0, .006, 0])
    for rho, t in d.espalha(10, .9, 8, .5):
        P, F = bola(.003, .0008, .0016, 4, 1)
        j.poe(P, F, "#3F7A2C", d.ponto(rho, t) + [0, .0085, 0], alinha(d.normal(rho, t), r.uniform(0, 6.28)))
    j.solta(m, lim=70)
    ajusta(m, .085, .034, .074).exportar()


def linguica_acebolada_monte():
    m, d, j, r = _monte("linguica_acebolada_monte", .08, .018, .07, 12, "#8E4A2C")
    for k, (rho, t) in enumerate(d.espalha(13, .92, 3, .5)):
        P, F = bola(.0095, .0045, .0095, 9, 2)
        P = np.array(P)
        cor = np.array([mistura("#E7B9A0", "#A3492B", suave(.55, 1.0, np.hypot(p[0], p[2]) / .0095 + abs(p[1]) / .0045 * .4)) for p in P])
        j.poe(P, F, cor, d.ponto(rho, t) + [0, .005, 0], alinha(d.normal(rho, t) + r.normal(0, .25, 3), 0))
    for k, (rho, t) in enumerate(d.espalha(14, .95, 6, .5)):
        a = np.linspace(0, np.pi * r.uniform(.9, 1.3), 6)
        pts = [(.009 * np.cos(x), 0, .009 * np.sin(x)) for x in a]
        jj = Junta()
        tubo_arco(jj, pts, [.0016] * 6, ["#F2E0B8"] * 3 + ["#C9935A"] * 3, lados=5)
        P = np.concatenate(jj.P) @ alinha(d.normal(rho, t), r.uniform(0, 6.28)).T + d.ponto(rho, t) + [0, .009, 0]
        j.poe(P, jj.F, np.concatenate(jj.C))
    j.solta(m, lim=70)
    ajusta(m, .085, .03, .074).exportar()


def carne_sol_bloco():
    m = comida("carne_sol_bloco", alcance=.02, sombra=.5)
    m.caixa("atlas", (.11, .032, .07), base=(0, 0, 0), ch=.009, seg=2, topo=(.94, .92), cor=lambda L: mistura("#7A2E24", "#B5574A", .5 + .5 * np.sin(L[:, 0] * 160 + L[:, 2] * 70)) * 1.0, lim=60)
    m.caixa("atlas", (.104, .006, .064), base=(0, .0315, 0), ch=.004, seg=1, topo=(.95, .93), cor=lambda L: mistura("#F1E4D6", "#D9B5A0", .5 + .5 * np.sin(L[:, 0] * 300) * np.sin(L[:, 2] * 260)))
    m.caixa("atlas", (.11, .010, .072), base=(0, .010, 0), ch=.004, seg=1, cor="#F2E5D2", fora=("y+", "y-"))
    return m.exportar()


def carne_sol_monte():
    m, d, j, r = _monte("carne_sol_monte", .08, .02, .07, 13, "#6B3524")
    for k, (rho, t) in enumerate(d.espalha(16, .94, 4, .5)):
        a, b, c = r.uniform(.008, .011), .0055, r.uniform(.006, .008)
        P = [(x * a, y * b, z * c) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
        F = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        j.poe(P, F, ["#8A3F28", "#A55234", "#6E2F1F"][k % 3], d.ponto(rho, t) + [0, .005, 0], giro(r.uniform(-30, 30), r.uniform(0, 360), r.uniform(-30, 30)))
    for rho, t in d.espalha(10, .9, 9, .5):
        a = np.linspace(0, np.pi, 5)
        jj = Junta()
        tubo_arco(jj, [(.008 * np.cos(x), 0, .008 * np.sin(x)) for x in a], [.0015] * 5, ["#F4E6C4"] * 5, lados=5)
        P = np.concatenate(jj.P) @ alinha(d.normal(rho, t), r.uniform(0, 6.28)).T + d.ponto(rho, t) + [0, .010, 0]
        j.poe(P, jj.F, np.concatenate(jj.C))
    j.solta(m, lim=60)
    ajusta(m, .085, .032, .074).exportar()


def mandioca_frita_monte():
    m, d, j, r = _monte("mandioca_frita_monte", .085, .02, .075, 14, "#D9A24E")
    for k in range(11):
        L = r.uniform(.05, .068)
        a, b = r.uniform(.0075, .0095), r.uniform(.006, .008)
        P = [(x * L / 2, y * b, z * a) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
        F = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        cor = np.array([mistura("#F3D08A", "#C8832F", .5 + .5 * np.sign(p[1]) * .6) for p in P])
        h = .006 + .007 * (k // 4)
        j.poe(P, F, cor, (r.uniform(-.018, .018), h, r.uniform(-.02, .02)), giro(r.uniform(-12, 12), r.uniform(0, 180), r.uniform(-10, 10)))
    j.solta(m, lim=35)
    ajusta(m, .09, .032, .078).exportar()


def farofa_peixe_monte():
    m, d, j, r = _monte("farofa_peixe_monte", .077, .027, .067, 15, "#C89448")
    for k, (rho, t) in enumerate(d.espalha(66, .99, 2, .43)):
        e = k % 9
        if e == 2:
            P, F = bola(.0045, .0026, .0034, 5, 1); c = "#F3EAD8"
        elif e == 5:
            P, F = bola(.0034, .0012, .0020, 4, 1); c = "#3F7A2C"
        elif e == 7:
            P, F = bola(.0030, .0020, .0030, 4, 1); c = "#D64B2E"
        else:
            s = r.uniform(.0021, .0036)
            P, F = bola(s * 1.15, s, s, 4, 1); c = ["#E0B466", "#D29A46", "#EBC982"][r.integers(3)]
        j.poe(P, F, c, d.ponto(rho, t), alinha(d.normal(rho, t), r.uniform(0, 6.28)))
    j.solta(m, lim=60)
    ajusta(m, .08, .03, .07).exportar()


def palito(m, L=.20, r=.0022):
    m.cilindro("atlas", r, L, (-L / 2, .012, 0), eixo="x", lados=6, ch=.0008, seg=1, cor="#E2C38E", r2=r * .6)


def queijo_espeto(ponto):
    m = comida("queijo_espeto_" + ponto, alcance=.02, sombra=.5)
    k = PONTOS[ponto]
    palito(m)
    face = ["#F6EBC8", "#D9963A", "#3E2C22"][k]
    lado = ["#F1E2B6", "#F3D893", "#5A3E2C"][k]
    m.caixa("atlas", (.075, .022, .024), (.02, .012, 0), ch=.004, seg=1, cor=lambda L: mistura(lado, face, suave(.006, .011, np.abs(L[:, 1]))), lim=60)
    if k == 1:
        for x in (-.005, .012, .029, .046):
            for y in (-1, 1):
                m.caixa("atlas", (.004, .001, .024), (x, .012 + y * .0111, 0), ch=0, rot=(0, 30, 0), cor="#9A5A1E", fora=("y-" if y > 0 else "y+",))
    return m.exportar()


def queijo_espeto_cru(): queijo_espeto("cru")
def queijo_espeto_pronto(): queijo_espeto("pronto")
def queijo_espeto_queimado(): queijo_espeto("queimado")


def camarao_espeto(ponto):
    m = comida("camarao_espeto_" + ponto, alcance=.02, sombra=.5)
    palito(m)
    j = Junta()
    for i in range(4):
        camarao_limpo(j, (-.05 + .034 * i, .006, .004), giro(0, 90, 0), s=.62, ponto=PONTOS[ponto])
    j.solta(m, lim=70)
    return m.exportar()


def camarao_espeto_cru(): camarao_espeto("cru")
def camarao_espeto_pronto(): camarao_espeto("pronto")
def camarao_espeto_queimado(): camarao_espeto("queimado")


def isca_peixe(ponto):
    m = comida("isca_peixe_" + ponto, alcance=.015, sombra=.5)
    k = PONTOS[ponto]
    c1, c2 = [("#F2E6DE", "#E8D3C6"), ("#F0B85A", "#C97C28"), ("#3A2A22", "#1E1714")][k]
    r = np.random.default_rng(7)
    P, F = bola(.035, .009, .012, 12, 4)
    P = np.array(P) * (1 + (r.uniform(-.06, .06, (len(P), 1)) if k else 0))
    cor = np.array([mistura(c1, c2, .5 + .5 * np.sin(p[0] * 300 + p[2] * 500)) for p in P])
    m.malha("atlas", P, F, (0, .009, 0), cor=lambda L: cor, lim=70)
    return m.exportar()


def isca_peixe_cru(): isca_peixe("cru")
def isca_peixe_pronto(): isca_peixe("pronto")
def isca_peixe_queimado(): isca_peixe("queimado")


def travessa_praia():
    m = comida("travessa_praia", alcance=.03, sombra=.45, acab={"madeira": MADEIRA_PRAIA})
    m.prisma("madeira", elipse(.30, .22, 30), .016, (0, 0, 0), ch=.006, seg=2)
    m.prisma("madeira", elipse(.27, .19, 30), .006, (0, .014, 0), ch=.003, seg=1, tom=.9)
    pts = [(.115 * np.cos(t) * (1 - .1 * np.sin(t * 2) ** 2), .075 * np.sin(t) * abs(np.cos(t / 2)) ** .3) for t in np.linspace(0, 2 * np.pi, 22, endpoint=False)]
    m.prisma("atlas", pts, .0015, (0, .0205, 0), ch=0, cor=lambda L: mistura("#4E9A45", "#7FC160", suave(.0, .07, np.abs(L[:, 2]))))
    m.caixa("atlas", (.22, .0012, .003), (0, .022, 0), ch=0, cor="#A9D68A")
    return m.exportar()


def copo(id, perfil):
    m = comida(id, alcance=.02, sombra=.35, acab={"vidro": ("#E6F4F2", 0.0, .06, None)})
    m.alfa["vidro"] = .28
    fora = perfil
    dentro = [(max(r - .0025, 0), y + .004) for r, y in perfil[::-1]]
    m.torno("vidro", fora + dentro[1:] + [(0, perfil[0][1] + .006)], (0, 0, 0), lados=18, lim=80, faz_sombra=False)
    return m.exportar()


def copo_alto():
    copo("copo_alto", [(0, 0), (.031, 0), (.033, .004), (.0375, .15)])


def copo_tropical():
    copo("copo_tropical", [(0, 0), (.030, 0), (.031, .006), (.010, .016), (.010, .040), (.026, .062), (.036, .095), (.030, .125), (.034, .15)])


def coco_verde():
    m = comida("coco_verde", alcance=.03, sombra=.5)
    perf = [(0, 0), (.045, .006), (.075, .04), (.085, .09), (.075, .14), (.05, .175)]
    m.torno("atlas", perf, (0, 0, 0), lados=16, lim=60, cor=lambda L: mistura("#5E9E3A", "#8CC34E", suave(0, .17, L[:, 1])))
    m.pivo("tampa", (0, .175, 0))
    m.torno("atlas", [(.05, .175), (.042, .19), (.02, .2), (0, .202)], (0, 0, 0), lados=16, no="tampa", cor="#9ACB5B")
    m.torno("atlas", [(.043, .1755), (0, .1755)], (0, 0, 0), lados=16, no="tampa", cor="#F6F1E2", faz_sombra=False)
    m.torno("atlas", [(.044, .1745), (0, .1745)], (0, 0, 0), lados=16, cor="#F6F1E2", faz_sombra=False)
    return m.exportar()


def gelo_cubo():
    m = comida("gelo_cubo", alcance=.01, sombra=.2, acab={"vidro": ("#EAF7FB", 0.0, .1, None)})
    m.alfa["vidro"] = .55
    m.caixa("vidro", (.028, .028, .028), base=(0, 0, 0), ch=.005, seg=2, faz_sombra=False)
    return m.exportar()


def rodela(id, casca, gomo, miolo, r=.025):
    m = comida(id, alcance=.01, sombra=.3)
    m.cilindro("atlas", r, .006, (0, 0, 0), lados=20, ch=.0015, seg=1, cor=casca)
    for k in range(9):
        a = k * 2 * np.pi / 9
        pts = [(0, 0)] + [(r * .86 * np.cos(a + d), r * .86 * np.sin(a + d)) for d in np.linspace(.05, 2 * np.pi / 9 - .05, 4)]
        m.prisma("atlas", [(x * 1.0, z) for x, z in pts], .0008, (0, .006, 0), ch=0, cor=gomo, faz_sombra=False)
    m.cilindro("atlas", r * .12, .0009, (0, .006, 0), lados=8, ch=0, cor=miolo, faz_sombra=False)
    return m.exportar()


def rodela_limao(): rodela("rodela_limao", "#6DB33F", "#CFE58A", "#F1F6D2")
def rodela_laranja(): rodela("rodela_laranja", "#F28C28", "#FFB654", "#FFE6B0", r=.03)


def cunha_abacaxi():
    m = comida("cunha_abacaxi", alcance=.015, sombra=.4)
    R, h, a = .05, .018, np.radians(50)
    pts = [(0, 0)] + [(R * np.cos(t), R * np.sin(t)) for t in np.linspace(-a / 2, a / 2, 7)]

    def cor(L):
        rr = np.hypot(L[:, 0], L[:, 2]) / R
        polpa = mistura("#FFE07A", "#F5C443", suave(0, .8, rr))
        casca = mistura("#7A5A26", "#B08A3A", .5 + .5 * np.sin(L[:, 1] * 900))
        k = suave(.86, .9, rr)[:, None]
        return polpa * (1 - k) + casca * k
    m.prisma("atlas", pts, h, (0, 0, 0), ch=.0015, seg=1, cor=cor)
    return m.exportar()


def guarda_chuvinha():
    m = comida("guarda_chuvinha", alcance=.01, sombra=.3, acab={"papel": ("#FFFFFF", 0.0, .7, None)})
    m.cilindro("atlas", .0012, .09, (0, 0, 0), lados=5, ch=0, cor="#E9D7B0")
    n = 16
    cor = lambda L: mistura(CORAL, SOL, (np.floor((np.arctan2(L[:, 2], L[:, 0]) + np.pi) / (2 * np.pi) * 8) % 2))
    m.torno("papel", [(.032, .078), (.02, .087), (0, .093)], (0, 0, 0), lados=n, cor=cor, lim=30)
    m.torno("papel", [(0, .0925), (.02, .0865), (.032, .0775)], (0, 0, 0), lados=n, cor=cor, lim=30)
    return m.exportar()


def hortela_ramo():
    m = comida("hortela_ramo", alcance=.01, sombra=.3)
    m.tubo("atlas", [(0, 0, 0), (0, .03, .003), (.002, .06, 0)], .0012, lados=5, cor="#5E8F3A")
    j = Junta()
    for k, (y, a) in enumerate(((.02, 0), (.02, 180), (.038, 90), (.038, 270), (.054, 30), (.054, 210), (.064, 120))):
        s = 1 - k * .08
        P = [(0, 0, 0)] + [(.011 * s * np.cos(t) + .011 * s, .002 * np.sin(t * 3), .0065 * s * np.sin(t)) for t in np.linspace(0, 2 * np.pi, 9, endpoint=False)]
        F = [(0, 1 + (i + 1) % 9, 1 + i) for i in range(9)]
        j.poe(P, F, "#4E9A3A" if k % 2 else "#69B24A", (0, y, 0), giro(0, a, 25), dois_lados=True)
    j.solta(m, lim=60)
    return m.exportar()


def canudo_papel():
    m = comida("canudo_papel", alcance=.01, sombra=.3)
    m.cilindro("atlas", .003, .20, (0, 0, 0), lados=10, ch=0, cor=lambda L: mistura(CORAL, "#FFF6E8", (np.floor((L[:, 1] + np.arctan2(L[:, 2], L[:, 0]) * .006) / .012) % 2)), tampas=(False, False))
    m.cilindro("atlas", .0024, .20, (0, 0, 0), lados=10, ch=0, cor="#F6E8DA", tampas=(False, False), vira=True)
    return m.exportar()


def coqueteleira():
    m = comida("coqueteleira", alcance=.02, sombra=.4, acab={"metal": INOX})
    m.torno("metal", [(0, 0), (.036, 0), (.038, .004), (.042, .14), (.040, .15)], (0, 0, 0), lados=20, lim=60)
    m.pivo("tampa", (0, .15, 0))
    m.torno("metal", [(.043, .148), (.043, .17), (.028, .20), (.016, .21), (.016, .225)], (0, 0, 0), lados=20, lim=60, no="tampa")
    m.torno("metal", [(.019, .225), (.019, .24), (.012, .245), (0, .246)], (0, 0, 0), lados=16, lim=60, no="tampa", tom=1.05)
    return m.exportar()


def abacaxi():
    m = comida("abacaxi", alcance=.03, sombra=.5)
    perf = [(0, 0), (.04, .004), (.055, .03), (.06, .08), (.055, .13), (.04, .155), (.02, .162), (0, .163)]
    m.torno("atlas", perf, (0, 0, 0), lados=16, lim=180, cor=lambda L: mistura("#B9792E", "#E9B14C", .5 + .5 * np.sin(L[:, 1] * 170 + np.arctan2(L[:, 2], L[:, 0]) * 8)))
    j = Junta()
    for k in range(14):
        a = k * 2.4
        L = .07 + .05 * (k % 5) / 4
        inc = 15 + 25 * (k / 14)
        P = [(-.007, 0, 0), (.007, 0, 0), (.0, L, 0)]
        j.poe(P, [(0, 1, 2)], mistura("#3F8A3A", "#79B84E", (k % 3) / 2), (0, .155, 0), giro(0, np.degrees(a), 0) @ giro(inc, 0, 0), dois_lados=True)
    j.solta(m, lim=60)
    return m.exportar()


def maracuja_metade():
    m = comida("maracuja_metade", alcance=.015, sombra=.45)
    r = .035
    m.torno("atlas", [(0, 0), (r * .7, .004), (r, .022), (r * .98, .032), (r * .9, .034)], (0, 0, 0), lados=18, cor="#6B2A4E")
    m.torno("atlas", [(r * .9, .034), (r * .84, .0345), (r * .82, .028), (0, .022)], (0, 0, 0), lados=18, cor="#F6E9C0")
    j = Junta()
    rng = np.random.default_rng(2)
    for k in range(26):
        rr, t = r * .72 * np.sqrt(rng.uniform()), rng.uniform(0, 6.28)
        P, F = bola(.0033, .0026, .0033, 5, 1)
        j.poe(P, F, "#2A1E14" if k % 2 else "#F2B233", (rr * np.cos(t), .027, rr * np.sin(t)))
    j.solta(m, lim=60)
    return m.exportar()


def alho_monte():
    """Cabeça de alho e três dentes soltos."""
    m = comida("alho_monte", alcance=.012, sombra=.45)
    n = 16
    j = Junta()
    perfil = [(0, .004), (.017, .001), (.024, .010), (.022, .021), (.012, .029), (.005, .034), (.0035, .046)]
    P = [(r * (1 + .10 * abs(np.cos(k * np.pi / n * 4)) * (r > .01)) * np.cos(2 * np.pi * k / n), y, r * (1 + .10 * abs(np.cos(k * np.pi / n * 4)) * (r > .01)) * np.sin(2 * np.pi * k / n)) for r, y in perfil for k in range(n)]
    F = [(a * n + k, (a + 1) * n + k, (a + 1) * n + (k + 1) % n, a * n + (k + 1) % n) for a in range(len(perfil) - 1) for k in range(n)]
    F.append(tuple((len(perfil) - 1) * n + k for k in range(n))[::-1])
    L = np.array(P)
    j.poe(P, F, mistura("#F7F0E4", "#D9B7C6", .5 * (np.arange(len(L)) % 2) * (L[:, 1] > .005) * (L[:, 1] < .03)))
    for k, (x, z, a) in enumerate(((.034, .012, 20), (.030, -.016, -50), (-.012, .034, 100))):
        P, F = bola(.0125, .0075, .0065, 9, 5)
        P = np.array(P) * [[1, 1, 1]]
        P[:, 2] *= 1 - .45 * np.clip(P[:, 0] / .0125, 0, 1)
        j.poe(P, F, "#FBF4E6" if k % 2 else "#F1DFD2", (x, .0072, z), giro(0, a, 0))
    j.solta(m, lim=50)
    return m.exportar()


COMIDAS = [alho_monte, camarao_casca, camarao_alho_monte, linguica_acebolada_monte, carne_sol_bloco, carne_sol_monte, mandioca_frita_monte, farofa_peixe_monte,
           queijo_espeto_cru, queijo_espeto_pronto, queijo_espeto_queimado, camarao_espeto_cru, camarao_espeto_pronto, camarao_espeto_queimado,
           isca_peixe_cru, isca_peixe_pronto, isca_peixe_queimado, peixe_frito_cru, peixe_frito_pronto, peixe_frito_queimado, peixe_inteiro,
           travessa_praia, copo_alto, copo_tropical, coco_verde, gelo_cubo, rodela_limao, rodela_laranja, cunha_abacaxi, guarda_chuvinha,
           hortela_ramo, canudo_papel, coqueteleira, abacaxi, maracuja_metade]


# --- D. Pesca ----------------------------------------------------------------------------------------
PESCA = "assets/modelos/produtos/pesca/"
CIDADE = "assets/modelos/cidade/"


def item_pesca(id, **acab):
    base = {"cor": ("#FFFFFF", 0.0, .4, None), "metal": INOX, "bambu": BAMBU, "madeira": MADEIRA_PRAIA,
            "linha": ("#F4F1EA", 0.0, .5, None), "atlas": ("#FFFFFF", 0.0, .55, None)}
    return Modelo(id, PESCA + id + ".glb", {**base, **acab}, sombra=.4, alcance=.05)


def guias(m, alt, n, r0=.012):
    for k in range(n):
        y = alt * (.32 + .62 * (k / max(n - 1, 1)) ** 1.2)
        r = r0 * (1 - .55 * k / max(n - 1, 1))
        m.tubo("metal", [(0, y - .01, 0), (0, y - .004, r * 1.4), (0, y + .004, r * 1.4)], .0012, lados=4)
        m.torno("metal", [(r, -.0015), (r, .0015), (r * .8, .0015), (r * .8, -.0015)], (0, y, r * 1.4 + r), eixo="x", lados=8)


def vara(id, alt, r_cabo, r_ponta, cabo, molinete=None, bambu=False, n_guias=5):
    m = item_pesca(id)
    m.pivo("cor", (0, 0, 0))
    if bambu:
        gomo_bambu(m, (0, 0, 0), (0, alt, 0), r_cabo * .8, nos=6)
        m.cilindro("cor", r_cabo * 1.05, cabo, (0, .02, 0), lados=10, ch=.004, seg=1, no="cor")
        m.tubo("linha", [(0, cabo, 0), (0, alt, r_cabo * .9)], .0008, lados=3)
    else:
        m.cilindro("atlas", r_cabo * 1.1, .03, (0, 0, 0), lados=10, ch=.006, seg=1, cor="#3B3A3C")
        m.cilindro("atlas", r_cabo, cabo, (0, .03, 0), lados=10, ch=.003, seg=1, cor="#5A4A3E", r2=r_cabo * .9)
        m.cilindro("cor", r_cabo * .7, alt - cabo - .03, (0, cabo + .03, 0), lados=8, ch=.001, seg=1, r2=r_ponta, no="cor")
        m.cilindro("atlas", r_cabo * .95, .025, (0, cabo + .015, 0), lados=10, ch=.004, seg=1, cor="#C9A13A")
        guias(m, alt, n_guias)
    if molinete:
        y, rr = cabo * .78, molinete
        m.caixa("metal", (.012, .02, .05), base=(0, y - .01, r_cabo * .9), ch=.004, seg=1)
        m.cilindro("cor", rr, rr * .9, (-rr * .45, y, r_cabo + .05 + rr), eixo="x", lados=14, ch=.006, seg=1, no="cor")
        m.cilindro("metal", rr * .7, rr * .5, (-rr * .25, y, r_cabo + .05 + rr), eixo="x", lados=14, ch=.003, seg=1)
        m.tubo("metal", [(rr * .5, y, r_cabo + .05 + rr), (rr * .5, y - rr * 1.2, r_cabo + .05 + rr)], .003, lados=5)
        m.cilindro("atlas", .007, .02, (rr * .5 - .01, y - rr * 1.2, r_cabo + .05 + rr), eixo="x", lados=8, cor="#3B3A3C")
    m.vazio("ponta", (0, alt, 0))
    return m.exportar()


def vara_bambu(): vara("vara_bambu", 1.35, .016, .006, .28, bambu=True)
def vara_fibra(): vara("vara_fibra", 1.5, .013, .0035, .30, n_guias=5)
def vara_molinete(): vara("vara_molinete", 1.65, .014, .0035, .36, molinete=.032, n_guias=6)
def vara_surf(): vara("vara_surf", 1.8, .017, .004, .50, molinete=.045, n_guias=6)


def boia():
    m = item_pesca("boia")
    m.torno("atlas", [(0, 0), (.012, .006), (.02, .02), (.022, .03)], (0, 0, 0), lados=14, cor="#FFF6E8")
    m.torno("atlas", [(.022, .03), (.02, .04), (.012, .054), (0, .06)], (0, 0, 0), lados=14, cor="#E2553A")
    m.cilindro("atlas", .002, .03, (0, .058, 0), lados=5, ch=0, cor="#3B3A3C")
    m.cilindro("atlas", .002, .012, (0, -.01, 0), lados=5, ch=0, cor="#3B3A3C")
    return m.exportar()


def anzol():
    m = item_pesca("anzol")
    t = np.linspace(0, 1.3 * np.pi, 9)
    pts = [(0, .035, 0), (0, .012, 0)] + [(.008 - .008 * np.cos(a), .012 - .008 * np.sin(a) * 1.0, 0) for a in t[1:]]
    m.tubo("metal", pts, .0009, lados=5)
    m.torno("metal", [(.0022, -.0009), (.0022, .0009), (.0012, .0009), (.0012, -.0009)], (0, .036, 0), eixo="z", lados=8)
    p = np.array(pts[-1])
    m.torno("metal", [(.0012, 0), (0, .004)], p, lados=5, rot=(0, 0, 30))
    return m.exportar()


def balde_pesca():
    m = item_pesca("balde_pesca", pintura=(TURQUESA, 0.0, .45, None))
    m.torno("pintura", [(0, .01), (.1, .01), (.105, .02), (.125, .23), (.13, .235), (.124, .24), (.118, .23), (.098, .03), (0, .03)], (0, 0, 0), lados=20, lim=50)
    m.torno("atlas", [(.096, 0), (.1, .01), (0, .01)], (0, 0, 0), lados=20, cor="#2B8E89")
    m.torno("atlas", [(.124, .1), (.124, .125)], (0, 0, 0), lados=20, cor="#FFF6E8")
    m.cilindro("atlas", .11, .002, (0, .17, 0), lados=20, ch=0, cor="#7FB6C6", faz_sombra=False)
    for s in (-1, 1):
        m.cilindro("metal", .008, .012, (s * .128, .215, 0), eixo="x", lados=8, ch=.002, seg=1)
    m.tubo("metal", curva([(-.13, .22, 0), (-.12, .33, 0), (.12, .33, 0), (.13, .22, 0)], .06, 5), .003, lados=5)
    return m.exportar()


def pote_iscas():
    m = item_pesca("pote_iscas", vidro=("#E6F4F2", 0.0, .08, None))
    m.alfa["vidro"] = .35
    m.torno("atlas", [(0, .002), (.03, .002), (.032, .012), (.032, .06), (0, .06)], (0, 0, 0), lados=16, cor="#6B4A33")
    j = Junta()
    r = np.random.default_rng(4)
    for k in range(6):
        a = r.uniform(0, 6.28)
        pts = [(.02 * np.cos(a + q), .062 + .006 * np.sin(q * 3), .02 * np.sin(a + q)) for q in np.linspace(0, 1.6, 6)]
        tubo_arco(j, pts, [.0028] * 6, ["#D9786A"] * 6, lados=5)
    j.solta(m, lim=60)
    m.torno("vidro", [(0, 0), (.035, 0), (.036, .004), (.036, .08), (.033, .08), (.033, .004), (0, .004)], (0, 0, 0), lados=16, faz_sombra=False)
    m.torno("atlas", [(.038, .078), (.039, .094), (.0, .094)], (0, 0, 0), lados=16, cor=CORAL)
    return m.exportar()


ESPECIES = {
    #             altura largura costas   meio     barriga  nadadeira listras pintas
    "sardinha": (.16, .10, "#3E6E8E", "#9FC2D6", "#EEF3F2", "#7FA3B8", None, None),
    "tainha":   (.19, .13, "#5E7486", "#AEBDC6", "#EEEDE6", "#8697A3", ("#6E8292", 6, "lado"), None),
    "corvina":  (.24, .14, "#8C8E7A", "#C8C5AE", "#F1EAD8", "#B2A98A", None, ("#6F6E5C", 18)),
    "pescada":  (.20, .12, "#A9A49A", "#D9D4C8", "#F4F0E8", "#C9B98E", None, None),
    "robalo":   (.22, .13, "#5D6E5E", "#B6C1B1", "#F0F0E6", "#8C9A88", ("#2E3530", 1, "lado"), None),
    "pargo":    (.27, .13, "#D9534A", "#EF8F7E", "#FBD5C9", "#E06B5B", None, None),
    "cavala":   (.18, .12, "#2F6A86", "#8DB6C8", "#EEF2F0", "#5D879C", ("#23465A", 9, "costas"), None),
    "garoupa":  (.29, .17, "#7A5340", "#A9785B", "#D9B896", "#8F5E45", None, ("#4E3426", 26)),
    "badejo":   (.27, .16, "#6A6A72", "#A3A2A8", "#DADAD6", "#7C7C86", None, ("#3F3F47", 22)),
    "dourado":  (.25, .11, "#3E8E5A", "#B9C84A", "#F4D44A", "#3FA0A6", None, ("#2E6E4C", 14)),
}


def peixe(especie):
    alt, larg, costas, meio, barriga, nad, listras, pintas = ESPECIES[especie]
    m = Modelo("peixe_" + especie, PESCA + "peixe_" + especie + ".glb", None, sombra=.4, alcance=.04)
    L, H0 = .30, .30 * alt
    W0 = .30 * larg
    x0, x1 = -.15, .10
    ns, na = 14, 12
    secs = []
    for i in range(ns):
        t = i / (ns - 1)
        f = np.sin(np.pi * min(1, t * 1.05) ** .75) ** .9 if t > 0 else 0
        f = max(f, .04)
        h = H0 * f * (1 if t < .75 else 1 - (t - .75) * 2.6)
        w = W0 * f * (1 if t < .7 else 1 - (t - .7) * 2.4)
        x = x0 + (x1 - x0) * t
        yc = H0 * .6 + (H0 * .08 * np.sin(np.pi * t) if especie in ("dourado", "pargo") and t < .4 else 0)
        secs.append([(x, yc + h / 2 * np.sin(a), w / 2 * np.cos(a)) for a in np.arange(na) * 2 * np.pi / na])
    if especie == "dourado":
        secs[0] = [(x0 + .006, p[1] + .004, p[2]) for p in secs[0]]

    def pele(Lp):
        y = (Lp[:, 1] - H0 * .6) / (H0 / 2 + 1e-9)
        c = mistura(barriga, meio, suave(-.7, .1, y))
        k = suave(.05, .8, y)[:, None]
        c = c * (1 - k) + linear(costas) * k
        if listras:
            lc, n, onde = listras
            if onde == "lado":
                b = suave(.06, .0, np.abs(y - .12)) if n == 1 else (np.cos(y * n * 3.1) > .7) * (y > -.3)
            else:
                b = (np.sin(Lp[:, 0] * n * 30) > .55) * suave(.3, .5, y) * 1.0
            c = c * (1 - .7 * b[:, None]) + linear(lc) * .7 * b[:, None]
        return c
    m.loft("atlas", secs, tampas=(True, True), cor=pele, lim=70)
    r = np.random.default_rng(len(especie))
    if pintas:
        pc, n = pintas
        j = Junta()
        for k in range(n):
            t = r.uniform(.1, .8)
            a = r.uniform(.15, 1.4) * (1 if k % 2 else -1)
            i = int(t * (ns - 1))
            p = np.array(secs[i][0][:1] + (0,) * 0 + (0, 0), float)
            x = x0 + (x1 - x0) * t
            ff = max(np.sin(np.pi * min(1, t * 1.05) ** .75) ** .9, .04)
            h, w = H0 * ff, W0 * ff
            y = H0 * .6 + h / 2 * np.sin(a) * .9
            z = w / 2 * np.cos(a) * np.sign(a) * 1.0 + .0008 * np.sign(a)
            nrm = np.array([0, np.sin(a) / h, np.cos(a) * np.sign(a) / w])
            P, F = bola(.0045, .0006, .0045, 6, 1)
            j.poe(P, F, pc, (x, y, z), alinha(nrm, 0))
        j.solta(m, lim=80)
    for s in (-1, 1):
        ff = max(np.sin(np.pi * min(1, .07 * 1.05) ** .75) ** .9, .04)
        z = s * (W0 * ff * .5 * .55 + .0012)
        m.torno("atlas", [(.0072, 0), (.0068, .0018), (0, .0024)], (x0 + .022, H0 * .66, z), eixo="z", lados=10, rot=(0, 0 if s > 0 else 180, 0), cor="#F6EEDF", lim=180)
        m.torno("atlas", [(.0042, 0), (0, .0016)], (x0 + .021, H0 * .66, z + s * .0022), eixo="z", lados=8, rot=(0, 0 if s > 0 else 180, 0), cor="#1E1C22", lim=180)
        m.prisma("atlas", [(0, 0), (.022, -.004), (.019, .008)], .002, (x0 + .055, H0 * .45, s * W0 * .4), eixo="y", rot=(s * 25, 0, 0), ch=0, cor=nad)
    dor = [(x0 + .07, H0 * .98), (x0 + .10, H0 * 1.22), (x1 - .07, H0 * 1.08), (x1 - .05, H0 * .95)]
    if especie == "dourado":
        dor = [(x0 + .02, H0 * 1.0), (x0 + .04, H0 * 1.3), (x1 - .02, H0 * 1.05), (x1, H0 * .9)]
    m.prisma("atlas", [(x, -y) for x, y in dor], .003, (0, 0, -.0015), eixo="z", ch=0, cor=nad)
    m.prisma("atlas", [(x, -y) for x, y in [(x1 - .07, H0 * .25), (x1 - .05, H0 * .02), (x1 - .02, H0 * .12), (x1 - .02, H0 * .3)]], .003, (0, 0, -.0015), eixo="z", ch=0, cor=nad)
    m.pivo("rabo", (x1 - .005, H0 * .6, 0))
    ab = H0 * .5 * (1.2 if especie in ("cavala", "dourado", "sardinha", "tainha") else 1)
    rabo = [(x1 - .01, H0 * .6 - .006), (x1 + .03, H0 * .6 - ab * .85), (x1 + .045, H0 * .6 - ab), (x1 + .028, H0 * .6),
            (x1 + .045, H0 * .6 + ab), (x1 + .03, H0 * .6 + ab * .85), (x1 - .01, H0 * .6 + .006)]
    if especie in ("garoupa", "badejo", "pescada", "corvina"):
        rabo[3] = (x1 + .047, H0 * .6)
    m.prisma("atlas", [(x, -y) for x, y in rabo], .004, (0, 0, -.002), eixo="z", ch=.0008, seg=1, cor=nad, no="rabo")
    T = np.concatenate([p["P"] for p in m.pecas])
    c = np.array([(T[:, 0].min() + T[:, 0].max()) / 2, T[:, 1].min(), 0])
    f = L / (T[:, 0].max() - T[:, 0].min())
    for p in m.pecas:
        p["P"] = (p["P"] - c) * f
    for k in m.pivos:
        m.pivos[k] = (m.pivos[k] - c) * f
    return m.exportar()


for _e in ESPECIES:
    globals()["peixe_" + _e] = (lambda e: (lambda: peixe(e)))(_e)
    globals()["peixe_" + _e].__name__ = "peixe_" + _e


def trapiche():
    m = Modelo("trapiche", CIDADE + "trapiche.glb", {"madeira": ("#C9A27A", 0.0, .7, "madeira_larga"), "estaca": ("#7A6150", 0.0, .8, None),
               "metal": ("#3B3A3C", .3, .6, None), "corda": ("#D9C49A", 0.0, .8, None)}, sombra=.4, alcance=.4)
    w, L = 3.0, 24.0
    r = np.random.default_rng(9)
    n = int(L / .2)
    for k in range(n):
        z = .1 + k * .2
        m.caixa("madeira", (w + r.uniform(-.06, .06), .05, .185), base=(r.uniform(-.03, .03), -.05, z), ch=0, tom=r.uniform(.86, 1.08), fora=("y-",))
    for x in (-1.2, 0, 1.2):
        m.caixa("estaca", (.12, .16, L), base=(x, -.21, L / 2), ch=0, fora=("y+",))
    for k in range(9):
        z = .4 + k * (L - .8) / 8
        for x in (-1.38, 1.38):
            m.cilindro("estaca", .13, 2.55, (x, -2.5, z), lados=9, ch=.03, seg=1, tom=r.uniform(.85, 1.05))
            m.torno("atlas", [(.135, 0), (.135, .16)], (x, -.55, z), lados=9, cor="#5E7A5A", faz_sombra=False)
        m.caixa("estaca", (w - .1, .14, .12), base=(0, -.40, z), ch=0)
    for s in (-1, 1):
        m.caixa("madeira", (.12, .10, L), base=(s * (w / 2 - .06), 0, L / 2), ch=.015, seg=1, tom=.9)
    for z in (L - .5, L / 2, 2.0):
        for s in (-1, 1):
            m.torno("metal", [(.08, 0), (.08, .02), (.05, .04), (.05, .22), (.08, .26), (.07, .3), (0, .31)], (s * (w / 2 - .25), .1, z), lados=12)
    m.tubo("corda", curva([(-(w / 2 - .25), .32, L - .5), (-(w / 2 - .1), .25, L - .2), (-(w / 2 + .02), -.4, L - .1)], .15, 4), .02, lados=6)
    return m.exportar("pesos")


def costao_pedras():
    m = Modelo("costao_pedras", CIDADE + "costao_pedras.glb", {"pedra": ("#FFFFFF", 0.0, .9, None)}, sombra=.5, alcance=.8)
    W, D, Y = 14.0, 9.0, .9
    nu, nv = 44, 30

    def ruido(x, z):
        return (np.sin(x * 1.7 + 1.3) * np.sin(z * 2.1 + .4) * .5 + np.sin(x * 4.3 - z * 3.1) * .25 + np.sin(x * 9.1 + z * 7.7) * .12)

    def ponto(u, v):
        x, z = -W / 2 + W * u, -D / 2 + D * v
        bx = 1 - (abs(2 * u - 1) ** 6 + abs(2 * v - 1) ** 6) ** (1 / 6)
        borda = suave(0.0, .16, bx)
        y = Y * borda + .05 * ruido(x, z) * borda + .30 * ruido(x * .7 + 3, z * .7) * (1 - borda) * borda * 4
        if abs(x) < 1.3 and v < .35:
            rampa = suave(0, .35, v)
            y = min(y, Y * rampa) if v < .3 else y
            y = Y * rampa + .03 * ruido(x, z) if abs(x) < 1.0 else min(y, Y * rampa + .3 * (abs(x) - 1.0))
        if u in (0, 1) or v in (0, 1):
            y = -.6
        return (x * (1 + .04 * np.sin(v * 9) * (u in (0, 1))), y, z * (1 + .04 * np.sin(u * 11) * (v in (0, 1))))

    def tom(L):
        n = ruido(L[:, 0] * 2.3, L[:, 2] * 2.3)
        c = mistura("#8C8379", "#B5ADA2", .5 + .5 * n)
        alto = suave(.3, .85, L[:, 1])[:, None]
        return c * (1 - .25 * alto) + linear("#C9C1B4") * .25 * alto
    m.grade("pedra", lambda u, v: ponto(1 - u, v), nu, nv, cor=tom, lim=40)  # u invertido: a face olha pra cima
    r = np.random.default_rng(12)
    j = Junta()
    for k in range(14):
        a = r.uniform(0, 6.28)
        rx = r.uniform(.45, .9)
        x, z = (W / 2 - rx) * np.cos(a), (D / 2 - rx) * np.sin(a)
        if abs(x) < 1.6 and z < 0:
            continue
        P, F = bola(rx, rx * r.uniform(.5, .8), rx * r.uniform(.7, 1.1), 7, 3)
        P = np.array(P) * (1 + r.uniform(-.12, .12, (len(P), 1)))
        j.poe(P, F, mistura("#7E766D", "#A79F94", r.uniform()), (x, r.uniform(-.2, .3), z), giro(0, np.degrees(a), r.uniform(-15, 15)))
    j.solta(m, "pedra", lim=35)
    return m.exportar("pesos")


PESCARIA = [vara_bambu, vara_fibra, vara_molinete, vara_surf, boia, anzol, balde_pesca, pote_iscas] + [globals()["peixe_" + e] for e in ESPECIES] + [trapiche, costao_pedras]


ESTACOES = [fogareiro_praia, brasa_praia, tacho_praia, bar_praia, mesa_peixe, caixa_gelo_praia]
TODOS = ESTACOES + QUIOSQUE + COMIDAS + PESCARIA

if __name__ == "__main__":
    for f in TODOS:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
