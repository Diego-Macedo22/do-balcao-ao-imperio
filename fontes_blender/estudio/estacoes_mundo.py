"""Cozinhas do Mundo: as seis estações novas (irmãs do estacao_chef, de pratos.py) e os utensílios de cada uma.
Todas: tampo plano a 0,785 m, BOCA em (-0,33; 0,80; 0), PRATO em (0,27; 0,785; 0) com x 0..0,55 e z ±0,24 livres.
Uso (Blender como módulo): python fontes_blender/estudio/estacoes_mundo.py [ids...]"""
import sys
import numpy as np
from base import Modelo, bmesh, linear, giro, contorno, elipse, curva, INOX, CROMADO, LATAO
from cozinha import puxador_barra, TOMATE, CREME, CAFE, BORRACHA
from pratos import Junta, bola, mistura, suave, alinha, torno_em, ajusta, botao_leve, LOJA, COZ

H = .785                       # tampo onde se trabalha
BX, PX = -.33, .27             # centro da boca e do prato
ZT, ZF = -.35, .305            # costas e frente do corpo
FERRO_FUNDIDO = ("#3B3A3C", .25, .6, None)
MARMORE = ("#EFE8E2", 0.0, .34, "marmore")
HINOKI = ("#E8B78A", 0.0, .55, "madeira_fina")


# --- peças que se repetem ----------------------------------------------------------------------
def estacao(id, **acab):
    base = {"puxador": CROMADO, "metal": INOX, "botao": (TOMATE, 0.0, .4, None), "ferro": FERRO_FUNDIDO}
    return Modelo(id, COZ + id + ".glb", {**base, **acab})


def recorte(m, comp, pts, z, esp, ch=.003, seg=1, **kw):
    """Placa em pé com contorno livre: pts em (x, y), costas em z, espessura pra frente."""
    return m.prisma(comp, [(x, -y) for x, y in pts], esp, base=(0, 0, z), eixo="z", ch=ch, seg=seg, **kw)


def sapatas(m, xs, zs=(-.27, .24), alto=.075):
    for x in xs:
        for z in zs:
            m.torno("atlas", [(.031, 0), (.030, .015), (.021, .019)], (x, 0, z), lados=10, cor=BORRACHA, lim=50)
            m.cilindro("metal", .021, alto - .005, (x, .017, z), lados=8, ch=0, tampas=(False, False))


def tampo_furado(m, comp, pts, y0, h, c, r, n=20, ch=.007, seg=1, **kw):
    """Tampo com um furo redondo de verdade (centro c, raio r): os raios do furo cortam o contorno."""
    pts = [np.array(p, float) for p in pts]
    c = np.array(c, float)
    ang = [(np.arctan2(*(p - c)[::-1]) % (2 * np.pi), p) for p in pts]
    for t in np.arange(n) * 2 * np.pi / n:
        if min(abs((t - a + np.pi) % (2 * np.pi) - np.pi) for a, _ in ang[:len(pts)]) < .10:
            continue
        d = np.array([np.cos(t), np.sin(t)])
        melhor = None
        for a, b in zip(pts, pts[1:] + pts[:1]):
            M = np.array([d, a - b]).T
            if abs(np.linalg.det(M)) < 1e-9:
                continue
            s, u = np.linalg.solve(M, a - c)
            if s > 0 and -1e-6 <= u <= 1 + 1e-6 and (melhor is None or s < melhor):
                melhor = s
        ang.append((t, c + d * melhor))
    ang.sort(key=lambda q: q[0])
    bm = bmesh.new()
    k = len(ang)
    fora = {y: [bm.verts.new((p[0], y, p[1])) for _, p in ang] for y in (0, h)}
    dentro = {y: [bm.verts.new((c[0] + r * np.cos(t), y, c[1] + r * np.sin(t))) for t, _ in ang] for y in (0, h)}
    for i in range(k):
        j = (i + 1) % k
        bm.faces.new((fora[h][i], dentro[h][i], dentro[h][j], fora[h][j]))
        bm.faces.new((fora[0][i], fora[0][j], dentro[0][j], dentro[0][i]))
        bm.faces.new((fora[h][i], fora[h][j], fora[0][j], fora[0][i]))
        bm.faces.new((dentro[h][i], dentro[0][i], dentro[0][j], dentro[h][j]))
    dentro_ = {v for v in dentro[h]}
    m._chanfra(bm, ch, seg, 35, so=lambda e: all(v.co.y > h - 1e-6 and v not in dentro_ for v in e.verts))   # só a quina que se vê
    return m._bm(comp, bm, (0, y0, 0), **kw)


def grade_boca(m, x, r, y=.80, bracos=6, prato=True, r_prato=.17):
    """Queimador de duas coroas com grade de ferro; a panela assenta em y."""
    if prato:
        m.torno("puxador", [(r_prato + .014, H - .001), (r_prato + .011, H + .004), (r_prato + .003, H + .0045), (r_prato, H + .001)], (x, 0, 0), lados=26, lim=60)
        m.torno("atlas", [(r_prato + .001, H + .002), (r_prato * .8, H + .0006), (0, H + .0006)], (x, 0, 0), lados=26, cor="#565355", lim=60)
    m.torno("metal", [(r * .60, H), (r * .59, H + .005), (0, H + .006)], (x, 0, 0), lados=20, lim=50)
    m.torno("ferro", [(r * .53, H + .004), (r * .52, H + .010), (r * .46, H + .011), (0, H + .011)], (x, 0, 0), lados=20, lim=50)
    m.torno("puxador", [(.012, H + .0105), (.010, H + .012), (0, H + .0125)], (x, 0, 0), lados=10, lim=60)
    for k in range(12):
        a = (k + .5) * np.pi / 6
        m.caixa("atlas", (.003, .0035, .007), (x + r * .53 * np.cos(a), H + .0072, r * .53 * np.sin(a)), ch=0, rot=(0, -np.degrees(a), 0),
                cor="#F2B33D" if k % 4 == 0 else "#8A8580", fora=("x-", "y-", "z+", "z-"))
    m.tubo("ferro", [(x + r * np.cos(a), y - .0085, r * np.sin(a)) for a in np.arange(18) * np.pi / 9], .0078, lados=5, fechado=True)
    for k in range(bracos):
        a = k * 2 * np.pi / bracos + np.pi / 6
        c, s = np.cos(a), np.sin(a)
        L = r * .82
        m.caixa("ferro", (L, .0115, .0125), (x + (r * 1.12 - L / 2) * c, y - .00575, (r * 1.12 - L / 2) * s), ch=0, rot=(0, -np.degrees(a), 0), topo=(.97, .60), fora=("y-",))


def poco_boca(m, r, fundo=.07, cor="#4A4749"):
    """Poço de fogo forte: aro de inox no furo, bacia escura e queimador de três coroas lá embaixo."""
    n = 22
    m.torno("puxador", [(r + .018, H - .001), (r + .015, H + .0045), (r + .004, H + .005), (r - .003, H - .003), (r - .004, H - .012)], (BX, 0, 0), lados=n, lim=60)
    m.torno("atlas", [(r - .002, H - .008), (r - .012, H - fundo * .6), (r - .05, H - fundo), (0, H - fundo)], (BX, 0, 0), lados=n, lim=60,
            cor=lambda L: mistura("#2E2B2C", cor, suave(H - fundo, H, L[:, 1])))
    y = H - fundo
    for a, b in ((.118, .096), (.068, .048)):
        m.torno("ferro", [(a, y), (a - .003, y + .029), (b + .003, y + .031), (b, y)], (BX, 0, 0), lados=18, lim=50)
    m.torno("metal", [(.022, y), (.020, y + .030), (.013, y + .036), (0, y + .037)], (BX, 0, 0), lados=10, lim=50)
    for k in range(8):           # chamas azuis baixinhas: diz "fogo forte" mesmo parado
        a = k * np.pi / 4
        torno_em(m, "atlas", [(.0055, 0), (.0040, .008), (0, .018)], (BX + .107 * np.cos(a), y + .031, .107 * np.sin(a)), np.eye(3), lados=5, lim=80, cor="#5C8FB0", faz_sombra=False)
    m.vazio("boca", (BX, .80, 0))


def fim(m):
    m.vazio("area_prato", (PX, H, 0))
    m.vazio("ponto_uso", (0, 0, .75))
    return m.exportar("pesos")


def bolinha(m, x, y, z, r=.016, comp="puxador"):
    """Puxador de bolinha com base."""
    m.torno(comp, [(r * .95, 0), (r * .45, .006), (r * .45, .012), (r, .021), (r * .80, .033), (0, .037)], (x, y, z), eixo="z", lados=9, lim=75)


def onda(w, y0, y1, gomos, alt, passo=6):
    """Contorno (x, y): reto em y0 e com gomos (arcos) em y1. alt < 0 vira o gomo pra baixo."""
    pts = [(w / 2, y0), (-w / 2, y0)] if alt > 0 else [(w / 2, y0), (-w / 2, y0)]
    for g in range(gomos):
        for k in range(passo + (g == gomos - 1)):
            u = k / passo
            pts.append((-w / 2 + w * (g + u) / gomos, y1 + alt * np.sin(np.pi * u)))
    return pts


# --- 1. Bancada de Doces: penteadeira de confeiteira, rosa-antigo e mármore ----------------------
def estacao_doces():
    m = estacao("estacao_doces", pintura=("#CF918D", 0.0, .38, None), detalhe=("#FBF1E6", 0.0, .42, None), puxador=LATAO, tampo=MARMORE,
                botao=("#FBF1E6", 0.0, .35, None), madeira=("#D6A26C", 0.0, .55, "madeira_media"))
    W = 1.2
    # pés torneados e saia de babado
    for x in (-.535, .535):
        for z in (-.29, .245):
            m.torno("pintura", [(.021, 0), (.027, .012), (.016, .040), (.032, .070), (.036, .11)], (x, 0, z), lados=10, lim=60)
    recorte(m, "detalhe", onda(1.03, .125, .098, 7, -.030, 5), ZF - .022, .016, ch=.0)
    # corpo: metade fechada, metade nicho com prateleira
    m.caixa("pintura", (W - .03, .03, ZF - ZT), base=(0, .11, (ZF + ZT) / 2), ch=.006, seg=1)
    xm = .07
    m.caixa("pintura", (xm + .585, .43, ZF - ZT - .01), base=((xm - .585) / 2, .135, (ZF + ZT) / 2), ch=.008, seg=1, malha=.4, fora=("y+", "y-"))
    m.caixa("pintura", (.022, .43, ZF - ZT - .01), base=(.574, .135, (ZF + ZT) / 2), ch=.006, seg=1, malha=.4, fora=("y+", "y-"))
    m.caixa("pintura", (.51, .43, .014), base=(.32, .135, ZT + .012), ch=0, malha=.25, fora=("y+", "y-", "x+", "x-"))
    m.caixa("pintura", (.50, .020, .56), base=(.32, .335, -.03), ch=.004, seg=1, malha=.3, fora=("x+", "x-"))
    # faixa de gavetas
    m.caixa("pintura", (W - .03, .180, ZF - ZT), base=(0, .560, (ZF + ZT) / 2), ch=.008, seg=1, malha=.42, fora=("y+",))
    for x, w in ((.135, .235), (.385, .235)):
        m.caixa("detalhe", (w, .118, .016), (x, .640, ZF + .006), ch=.006, seg=1, fora=("z-",))
        m.caixa("detalhe", (w - .05, .070, .005), (x, .640, ZF + .015), ch=.002, seg=1, fora=("z-",), tom=.95)
        bolinha(m, x, .640, ZF + .016, .0155)
    # painel do fogo: dois botões de louça
    m.caixa("detalhe", (.50, .118, .012), (-.315, .640, ZF + .004), ch=.005, seg=1, fora=("z-",))
    for i, x in enumerate((-.42, -.21)):
        botao_leve(m, x, .640, ZF + .010, .027, [0, 40][i], 0)
    m.cilindro("puxador", .026, .008, (-.315, .640, ZF + .009), eixo="z", lados=16, ch=.002, seg=1, tampas=(False, True))
    m.cilindro("atlas", .020, .0015, (-.315, .640, ZF + .0165), eixo="z", lados=16, ch=0, cor="#FFF6E8", tampas=(False, True))
    m.caixa("atlas", (.003, .016, .002), (-.312, .643, ZF + .0185), ch=0, rot=(0, 0, -35), cor=TOMATE, fora=("z-",))
    # portas de arco
    for s in (-1, 1):
        cx = -.257 + s * .150
        w, y0, y1 = .275, .160, .535
        arco = lambda k: [(cx - w / 2 + k, y0 + k), (cx + w / 2 - k, y0 + k)] + [(cx + (w / 2 - k) * np.cos(a), y1 - .085 + (.085 - k) * np.sin(a)) for a in np.linspace(0, np.pi, 11)]
        recorte(m, "detalhe", arco(0), ZF - .006, .020, ch=.004)
        recorte(m, "pintura", arco(.034), ZF + .012, .005, ch=.002, tom=1.05)
        bolinha(m, cx - s * .112, .345, ZF + .013, .013)
    # no nicho: tigelas empilhadas, pote de confeito e rolo de massa
    for k, (r, cor) in enumerate(((.092, "#F6E7D2"), (.080, "#A9C4BC"), (.068, "#E9B9AE"))):
        y = .355 + .026 * k
        m.torno("atlas", [(r * .45, y), (r * .85, y + .034), (r, y + .066), (r * .90, y + .064), (r * .60, y + .030)] if k == 2 else [(r * .45, y), (r * .85, y + .034), (r, y + .066), (r * .90, y + .064)], (.215, 0, .08), lados=14, cor=cor, lim=60)
    m.torno("atlas", [(.050, .355), (.052, .36), (.052, .455), (.044, .468)], (.44, 0, .10), lados=14, cor="#F3D9C0", lim=40)
    m.torno("madeira", [(.046, .466), (.048, .470), (.048, .486), (.014, .490), (.014, .500), (0, .502)], (.44, 0, .10), lados=14, lim=40)
    j = Junta()
    r = np.random.default_rng(3)
    for k in range(13):
        a = r.uniform(.2, np.pi - .2); yy = r.uniform(.37, .445)
        j.poe(*bola(.009, .006, .006, 5, 1), [TOMATE, "#F2B33D", "#7FA287", "#B86A86"][k % 4], (.44 + .0525 * np.cos(a), yy, .10 + .0525 * np.sin(a)), giro(0, 90 - np.degrees(a), 90))
    j.solta(m, lim=60)
    m.cilindro("madeira", .030, .30, (.17, .173, .15), eixo="x", lados=14, ch=.006, seg=1)
    for x in (.125, .47):
        m.cilindro("madeira", .013, .045, (x, .173, .15), eixo="x", lados=8, ch=.004, seg=1)
    m.torno("atlas", [(.085, .143), (.090, .150), (.090, .245), (.080, .243)], (.42, 0, -.12), lados=16, cor="#C7CDD0", lim=40)
    # tampo de mármore gordinho
    m.prisma("tampo", contorno(W, .715, .045, 4), .046, (0, H - .046, .010), ch=.010, seg=1)
    grade_boca(m, BX, .112, r_prato=.150)
    m.vazio("boca", (BX, .80, 0))
    # encosto de babado com medalhão de cupcake
    recorte(m, "pintura", [(W / 2 - .01, H - .05), (-W / 2 + .01, H - .05)] + [(x * 1.18, y) for x, y in onda(1.0, 0, H + .066, 10, .020, 4)[2:]], ZT - .002, .028, ch=0)
    m.caixa("detalhe", (W - .05, .012, .004), (0, H + .040, ZT + .027), ch=0, fora=("z-",))
    m.prisma("detalhe", elipse(.150, .104, 22), .010, (0, H + .0625, ZT + .022), eixo="z", ch=.003, seg=1)
    zc = ZT + .031
    recorte(m, "atlas", [(-.017, H + .026), (.017, H + .026), (.023, H + .056), (-.023, H + .056)], zc, .004, ch=.001, cor="#C98E5B")
    for y, w in ((H + .062, .029), (H + .074, .021), (H + .085, .012)):
        m.prisma("atlas", elipse(w * 2, .017, 14), .006, (0, y, zc), eixo="z", ch=.002, seg=1, cor="#E59A98")
    m.cilindro("atlas", .0062, .008, (0, H + .096, zc), eixo="z", lados=10, ch=.002, seg=1, cor=TOMATE, tampas=(False, True))
    fim(m)


# --- 2. Chapa de Discos: carrinho de tapioca e taco, mostarda e madeira --------------------------
def roda(m, x, y, z, r, esp=.040):
    """Roda de carroça no plano YZ: pneu, aro de madeira, raios e cubo."""
    m.torno("atlas", [(r - .012, -esp / 2), (r, -esp / 2 + .007), (r, esp / 2 - .007), (r - .012, esp / 2)], (x, y, z), eixo="x", lados=24, cor=BORRACHA, lim=50)
    m.torno("madeira", [(r - .036, esp / 2 - .004), (r - .036, -esp / 2 + .004), (r - .010, -esp / 2 + .002), (r - .010, esp / 2 - .002), (r - .036, esp / 2 - .004)], (x, y, z), eixo="x", lados=22, lim=40)
    for k in range(8):
        a = k * np.pi / 4 + np.pi / 8
        L = r - .055
        m.caixa("madeira", (.016, L, .021), (x, y + (L / 2 + .024) * np.cos(a), z + (L / 2 + .024) * np.sin(a)), ch=0, rot=(np.degrees(a), 0, 0), fora=("y+", "y-"))
    s = 1 if x > 0 else -1
    m.torno("puxador", [(.034, -.006), (.036, 0), (.036, .010), (.026, .016), (.014, .020), (0, .021)], (x, y, z), rot=(0, 0, -90 * s), lados=14, lim=50)
    m.cilindro("madeira", .034, esp, (x - esp / 2, y, z), eixo="x", lados=14, ch=0)


def estacao_discos():
    m = estacao("estacao_discos", pintura=("#DC9633", 0.0, .40, None), detalhe=("#FBEFD8", 0.0, .45, None), puxador=CROMADO,
                tampo=("#B97B48", 0.0, .5, "madeira_media"), madeira=("#A66A3C", 0.0, .5, "madeira_media"), placa=("#4B4A4C", .55, .26, "chapa_usada"))
    W, L = 1.2, 1.05         # tampo e caixa do carrinho
    y0, y1 = .20, .74
    for s in (-1, 1):
        roda(m, s * .572, .205, .02, .205)
    m.cilindro("metal", .013, L + .06, (-(L + .06) / 2, .205, .02), eixo="x", lados=8, ch=0)
    # pés dianteiros torneados e a trave
    for s in (-1, 1):
        for z in (ZF - .045, ZT + .045):
            m.torno("madeira", [(.021, 0), (.022, .012), (.017, .022), (.025, .065), (.030, .21)], (s * .44, 0, z), lados=8, lim=50)
    # caixa: moldura de madeira, ripas mostarda na frente
    m.caixa("pintura", (L - .03, y1 - y0 - .02, ZF - ZT - .03), base=(0, y0 + .01, (ZF + ZT) / 2), ch=.008, seg=1, malha=.4, fora=("y+",))
    for s in (-1, 1):
        for z in (ZF - .020, ZT + .020):
            m.caixa("madeira", (.050, y1 - y0, .050), base=(s * (L / 2 - .025), y0, z), ch=.008, seg=1, fora=("y+",))
        m.caixa("madeira", (.030, .046, ZF - ZT - .06), base=(s * (L / 2 - .015), y0, (ZF + ZT) / 2), ch=.005, seg=1)
    for z, e, c in ((ZF - .010, .030, .005), (ZT + .010, .030, 0)):
        m.caixa("madeira", (L - .09, .046, e), base=(0, y0, z), ch=c, seg=1)
        m.caixa("madeira", (L - .09, .030, e), base=(0, .605, z), ch=c, seg=1)
    n = 11
    lw = (L - .10) / n
    for k in range(n):           # lambril em tons vizinhos
        x = -(L - .10) / 2 + lw * (k + .5)
        m.caixa("pintura", (lw - .003, .362, .014), base=(x, y0 + .044, ZF - .015), ch=.004, seg=1, tom=[1, .93, 1.04, .97][k % 4], fora=("z-", "y+", "y-"))
    # placa redonda: três discos (tapioca, tortilha e crepe) num medalhão creme
    m.cilindro("madeira", .148, .016, (.0, .425, ZF - .004), eixo="z", lados=24, ch=.004, seg=1, tampas=(False, True))
    m.cilindro("detalhe", .130, .004, (.0, .425, ZF + .011), eixo="z", lados=24, ch=0, seg=1, tampas=(False, True))
    for x, y, r, c, b, e in ((-.044, .452, .056, "#F7EFE0", "#E3D3B8", 0), (.046, .444, .054, "#EBB44C", "#C98A2E", .0035), (.0, .380, .058, "#D99A5A", "#B87738", .007)):
        m.cilindro("atlas", r, .004, (x, y, ZF + .014 + e), eixo="z", lados=20, ch=0, cor=b, tampas=(False, True))
        m.cilindro("atlas", r * .86, .0055, (x, y, ZF + .014 + e), eixo="z", lados=16, ch=0, cor=c, tampas=(False, True))
    # painel dos botões
    m.caixa("metal", (.43, .092, .014), (BX + .055, .682, ZF - .010), ch=.004, seg=1, fora=("z-",))
    for i, x in enumerate((-.40, -.275, -.15)):
        botao_leve(m, x, .682, ZF - .003, .025, [0, 45, -30][i], 0)
    # gaveta de trocos
    m.caixa("detalhe", (.44, .092, .016), (.265, .682, ZF - .008), ch=.005, seg=1, fora=("z-",))
    puxador_barra(m, (.16, .682, ZF), (.37, .682, ZF), sai=.032, r=.009, comp="puxador")
    # tampo de madeira grosso com o furo da chapa
    tampo_furado(m, "tampo", contorno(W, .725, .06, 3), H - .046, .046, (BX, 0), .222, ch=.010, veio="x")
    m.torno("puxador", [(.234, H - .001), (.231, H + .004), (.222, H + .0045), (.217, H - .001), (.216, H - .012)], (BX, 0, 0), lados=26, lim=60)
    m.torno("atlas", [(.217, H - .012), (.198, H - .013)], (BX, 0, 0), lados=26, cor="#2B2624", lim=60)
    m.torno("placa", [(.198, H - .014), (.200, H - .008), (.200, H + .0115), (.1965, H + .015), (0, H + .015)], (BX, 0, 0), lados=28, lim=40)
    m.vazio("boca", (BX, .80, 0))
    # encosto vazado: três balaústres e trilho de madeira com ganchinhos
    zc = ZT + .030
    for x in (-.55, 0, .55):
        m.torno("madeira", [(.017, H - .002), (.010, H + .016), (.015, H + .045), (.010, H + .072), (.013, H + .082)], (x, 0, zc), lados=8, lim=60)
    m.caixa("pintura", (W - .03, .036, .024), (0, .882, zc), ch=.008, seg=1)
    m.caixa("madeira", (W - .11, .020, .010), (0, H + .008, zc), ch=.003, seg=1, fora=("y-",))
    fim(m)


# --- 3. Tacho de Frituras: bloco de inox e petróleo com botijão ----------------------------------
def estacao_frituras():
    m = estacao("estacao_frituras", pintura=("#2F6675", 0.0, .38, None), detalhe=("#F2B33D", 0.0, .45, None), puxador=CROMADO)
    W = 1.2
    sapatas(m, (-.53, .53))
    m.caixa("metal", (W - .02, .028, ZF - ZT), base=(0, .085, (ZF + ZT) / 2), ch=.006, seg=1, malha=.4)
    # lado esquerdo fechado (embaixo do tacho), direito aberto com o botijão
    xm = .10
    m.caixa("pintura", (xm + .59, .54, ZF - ZT), base=((xm - .59) / 2, .110, (ZF + ZT) / 2), ch=.012, seg=1, malha=.4, fora=("y+", "y-"))
    m.caixa("pintura", (.026, .54, ZF - ZT), base=(.577, .110, (ZF + ZT) / 2), ch=.006, seg=1, malha=.4, fora=("y+", "y-"))
    m.caixa("pintura", (.48, .54, .014), base=(.335, .110, ZT + .010), ch=0, malha=.25, tom=.8, fora=("y+", "y-", "x+", "x-"))
    # painel de inox inclinado, friso mostarda
    m.perfil("metal", [(ZT, .640), (ZF + .014, .640), (ZF + .030, .654), (ZF + .008, .742), (ZT, .742)], W - .006, ch=.005, seg=1, malha=.34, fora=("x-",))   # aberto em cima: o poço desce por dentro
    m.caixa("detalhe", (W - .010, .014, .012), (0, .630, ZF + .010), ch=.003, seg=1, fora=("z-",))
    inc = np.degrees(np.arctan2(.022, .088))
    for i, x in enumerate((-.46, -.33, -.20)):
        botao_leve(m, x, .697, ZF + .0185, .030, [0, 55, -25][i], -inc)
    # termômetro grande do óleo
    R = giro(90 + inc, 0, 0)
    p = np.array([.02, .697, ZF + .016])
    torno_em(m, "puxador", [(.040, 0), (.040, .012), (.036, .015), (.031, .015)], p, R, lados=20, lim=50)
    torno_em(m, "atlas", [(.032, .013), (0, .013)], p, R, lados=20, cor="#FFF6E8")
    for a, c in ((-100, "#7FA9B2"), (-60, "#7FA9B2"), (-20, "#7FA287"), (20, "#7FA287"), (60, TOMATE), (100, TOMATE)):
        g = np.radians(a)
        m.caixa("atlas", (.0045, .0015, .010), p + R @ [.024 * np.sin(g), .0136, -.024 * np.cos(g)], ch=0, rot=R @ giro(0, -a, 0), cor=c, fora=("y-",))
    m.caixa("atlas", (.0032, .002, .024), p + R @ [.003, .0142, -.007], ch=0, rot=R @ giro(0, -20, 0), cor=CAFE, fora=("y-",))
    # porta com respiro de veneziana
    cx, w = (-.59 + xm) / 2, .62
    m.caixa("pintura", (w, .47, .022), (cx, .365, ZF + .010), ch=.007, seg=1, malha=.32, fora=("z-",), tom=1.05)
    m.caixa("atlas", (w - .14, .20, .003), (cx, .275, ZF + .0215), ch=0, cor="#1F3C44", fora=("z-",))
    for k in range(6):
        m.caixa("metal", (w - .13, .026, .005), (cx, .190 + .034 * k, ZF + .027), ch=0, rot=(-28, 0, 0), fora=("x+", "x-"))
    m.moldura("metal", (w - .10, .24), (w - .14, .20), .010, (cx, .275, ZF + .020), eixo="z", ch=.003, seg=1)
    puxador_barra(m, (cx - .22, .500, ZF + .020), (cx + .22, .500, ZF + .020), sai=.040, r=.0125)
    # botijão com alça e mangueira
    bx, bz = .335, .02
    m.torno("atlas", [(.115, .115), (.120, .120), (.120, .150), (.108, .156)], (bx, 0, bz), lados=18, cor="#3A3D42", lim=40)
    m.torno("detalhe", [(.110, .150), (.142, .175), (.152, .215), (.152, .330), (.140, .372), (.095, .402), (.030, .412), (0, .412)], (bx, 0, bz), lados=18, lim=60)
    m.torno("atlas", [(.1535, .262), (.1535, .284)], (bx, 0, bz), lados=18, cor="#FFF6E8", lim=60)
    m.torno("detalhe", [(.082, .398), (.084, .458), (.074, .456), (.072, .400)], (bx, 0, bz), lados=14, lim=50)
    m.torno("puxador", [(.022, .410), (.022, .440), (.012, .446), (.012, .470), (0, .472)], (bx, 0, bz), lados=10, lim=40)
    m.tubo("atlas", curva([(bx, .460, bz), (bx - .11, .475, bz + .02), (bx - .17, .56, bz - .06), (bx - .20, .56, -.20)], .05, 4), .0085, lados=6, cor="#D9622F")
    m.tubo("metal", [(.112, .30, ZF - .03), (.560, .30, ZF - .03)], .009, lados=8)
    # tampo com poço, abas de proteção e encosto
    tampo_furado(m, "metal", contorno(W, .72, .022, 2), H - .044, .044, (BX, 0), .205, ch=.007)
    poco_boca(m, .205)
    # aro grosso que segura o tacho, com quatro pernas
    y = .80
    m.torno("ferro", [(.128, y - .016), (.128, y - .003), (.132, y), (.150, y), (.154, y - .004), (.154, y - .016), (.128, y - .016)], (BX, 0, 0), lados=26, lim=40)
    for k in range(4):
        a = k * np.pi / 2 + np.pi / 4
        c, s = np.cos(a), np.sin(a)
        m.caixa("ferro", (.072, .014, .022), (BX + .180 * c, y - .009, .180 * s), ch=.003, seg=1, rot=(0, -np.degrees(a), 0), fora=("y-",))
    for s in (-1, 1):
        m.perfil("metal", [(ZT, H - .004), (.26, H - .004), (.26, H + .008), (.20, H + .020), (-.20, H + .108), (ZT, H + .108)], .016, x=s * (W / 2 - .010), ch=.004, seg=1)
    m.perfil("pintura", [(ZT - .008, H - .02), (ZT + .024, H - .02), (ZT + .024, H + .094), (ZT - .008, H + .094)], W - .004, ch=.004, seg=1, malha=.4)
    m.perfil("metal", [(ZT - .008, H + .092), (ZT + .030, H + .092), (ZT + .036, H + .098), (ZT + .036, H + .108), (ZT + .030, H + .115), (ZT - .008, H + .115)], W, ch=.003, seg=1)
    # plaquinha da coxinha
    m.prisma("detalhe", elipse(.16, .070, 18), .007, (0, H + .050, ZT + .022), eixo="z", ch=.002, seg=1)
    recorte(m, "atlas", [(.016 * np.cos(a), H + .040 + .016 * np.sin(a)) for a in np.linspace(-np.pi * 1.12, .12 * np.pi, 9)] + [(.004, H + .074), (-.002, H + .076), (-.006, H + .072)], ZT + .028, .004, ch=.0012, cor="#B5672A")
    fim(m)


# --- 4. Balcão de Sushi: hinoki, laca preta, noren índigo e vitrine -------------------------------
def estacao_sushi():
    m = estacao("estacao_sushi", pintura=("#2F2C2E", 0.0, .32, None), detalhe=("#2D3F73", 0.0, .8, None), madeira=HINOKI,
                tampo=("#38353A", 0.0, .30, None), puxador=("#3A3D42", .3, .5, None), vidro=("#9FC4C6", 0.0, .06, None))
    m.alfa["vidro"] = .22
    W = 1.2
    # base de laca recuada e corpo de ripas de hinoki entre pilares
    m.caixa("pintura", (W - .10, .10, .58), base=(0, 0, -.02), ch=.006, seg=1, fora=("y-", "y+"))
    m.caixa("pintura", (W - .02, .030, ZF - ZT + .01), base=(0, .090, (ZF + ZT) / 2), ch=.006, seg=1)
    m.caixa("madeira", (W - .06, .62, ZF - ZT - .04), base=(0, .115, (ZF + ZT) / 2), ch=.004, seg=1, malha=.4, veio="y", tom=.80, fora=("y+", "y-"))
    for x in (-.571, .571):
        for z in (ZF - .022, ZT + .022):
            m.caixa("madeira", (.052, .625, .052), base=(x, .118, z), ch=.007, seg=1, fora=("y+", "y-"))
    n = 18
    for k in range(n):
        x = -.505 + 1.01 * k / (n - 1)
        m.caixa("madeira", (.030, .600, .016), base=(x, .122, ZF - .024), ch=.004, seg=1, veio="y", tom=[1, .95, 1.03][k % 3], fora=("z-", "y+", "y-"))
    for s in (-1, 1):
        for k in range(8):
            m.caixa("madeira", (.012, .600, .034), base=(s * .572, .122, -.262 + .070 * k), ch=0, veio="y", tom=[1, .94][k % 2], fora=("y+", "y-"))
    m.caixa("pintura", (W - .02, .028, ZF - ZT + .012), base=(0, .712, (ZF + ZT) / 2), ch=.005, seg=1, fora=("y+",))
    # noren: varão de bambu e quatro panos com a onda branca
    yv, zv = .690, ZF + .034
    m.cilindro("madeira", .0115, 1.13, (-.565, yv, zv), eixo="x", lados=10, ch=.003, seg=1, tom=.9)
    for s in (-1, 1):
        m.caixa("pintura", (.018, .040, .052), (s * .530, yv, ZF + .016), ch=.004, seg=1)
    np4 = 4
    lp = 1.00 / np4
    for k in range(np4):
        x0 = -.50 + lp * k + .004
        alt = .285
        def fn(u, v, x0=x0, k=k, t=0.0):
            yy = yv + .013 - (alt + .013) * v
            on = .010 * np.sin(u * np.pi * 3 + k * 1.7) * suave(.05, 1, v) + .006 * v
            return (x0 + (lp - .008) * u + .004 * np.sin(v * 3 + k), yy, zv + .0135 + on - t)
        m.grade("detalhe", lambda u, v, f=fn: f(u, 1 - v), 9, 3, lim=80)
        m.grade("detalhe", lambda u, v, f=fn: f(u, v, t=.0015), 9, 3, lim=80, tom=.8)
        for i in range(2):           # alças que abraçam o varão
            xa = x0 + (lp - .008) * (.22 + .56 * i)
            m.tubo("detalhe", [(xa, yv + .0145 * np.cos(a), zv + .0145 * np.sin(a)) for a in np.arange(8) * np.pi / 4], .0022, lados=3, fechado=True)
            m.caixa("detalhe", (.034, .010, .030), (xa, yv + .012, zv), ch=0, fora=("y-",))
        # desenho: círculo branco com o peixe (panos do meio) e ondas (das pontas), colado na ondulação
        def cola(px, py, e=.0018, fn=fn, x0=x0):
            u = (px - x0) / (lp - .008); v = (yv + .013 - py) / (alt + .013)
            p = fn(u, v)
            return (px, py, p[2] + e)
        cx, cy = x0 + lp / 2 - .004, yv - .150
        if k in (1, 2):
            P = [cola(cx, cy, .006)] + [cola(cx + .062 * np.cos(a), cy + .062 * np.sin(a), .004) for a in np.arange(18) * np.pi / 9]
            m.malha("atlas", P, [(0, 1 + i, 1 + (i + 1) % 18) for i in range(18)], cor="#FBF4E6", lim=80, faz_sombra=False)
            s = 1 if k == 1 else -1
            peixe = [(-.040, .0), (-.022, .016), (.006, .018), (.022, .0095), (.046, .017), (.037, .0), (.046, -.017), (.022, -.0095), (.006, -.018), (-.022, -.016)]
            P = [cola(cx, cy, .0085)] + [cola(cx + s * a, cy + b, .0085) for a, b in peixe]
            f = [(0, 1 + (i + 1) % 10, 1 + i) if s > 0 else (0, 1 + i, 1 + (i + 1) % 10) for i in range(10)]
            m.malha("atlas", P, f, cor="#E4704E" if k == 1 else "#2D3F73", lim=80, faz_sombra=False)
        else:
            for yy in (.232, .252):
                for g in range(5):
                    xg = x0 + (lp - .008) * (g + .5) / 5
                    a = np.linspace(np.pi, 0, 6)
                    P = [cola(xg + r * np.cos(t), yv - yy + r * np.sin(t)) for r in (.0205, .0150) for t in a]
                    m.malha("atlas", P, [(i, i + 6, i + 7, i + 1) for i in range(5)], cor="#FBF4E6", lim=80, faz_sombra=False)
    # tampo de laca com a tábua de hinoki rente e o descanso da tina
    m.prisma("tampo", contorno(W, .735, .012, 2), .046, (0, H - .046, 0), ch=.007, seg=2)
    m.prisma("madeira", contorno(.560, .485, .010, 2), .012, (PX, H - .0112, .0), ch=.002, seg=1, veio="x", fora=("y-",))
    for z in (-.10, .10):
        m.caixa("atlas", (.556, .0006, .0016), (PX, H + .0009, z), ch=0, cor="#A87C48", fora=("y-", "x+", "x-", "z+", "z-"))
    m.torno("madeira", [(.168, H - .001), (.168, H + .010), (.163, H + .015), (.128, H + .015), (.124, H + .011), (.124, H - .001)], (BX, 0, 0), lados=28, lim=40, veio="x")
    m.torno("pintura", [(.1245, H + .0010), (0, H + .0010)], (BX, 0, 0), lados=28)
    m.vazio("boca", (BX, .80, 0))
    # vitrine baixa: base de laca, gelo, peixes, vidro e tampa de hinoki
    za, zb = -.3675, -.252
    y0, y1 = H, 1.10
    m.caixa("pintura", (W, .034, zb - za), base=(0, y0 - .001, (za + zb) / 2), ch=.004, seg=1, fora=("y-",))
    zi = (za + zb) / 2
    m.caixa("atlas", (W - .06, .030, zb - za - .018), base=(0, y0 + .032, zi), ch=.006, seg=1, cor="#E8F1F1", fora=("y-",))
    for s in (-1, 1):
        m.caixa("madeira", (.030, y1 - y0 - .036, zb - za), base=(s * (W / 2 - .015), y0 + .031, zi), ch=.005, seg=1, veio="y", fora=("y-", "y+"))
    m.caixa("madeira", (W, .030, zb - za), base=(0, y1 - .030, zi), ch=.007, seg=1)
    m.caixa("pintura", (W - .06, .008, zb - za - .02), base=(0, y1 - .038, zi), ch=0, fora=("y+", "x+", "x-"))
    # aberta pro lado de quem corta, como as de verdade; vidro do lado do cliente e um filete baixo na frente
    m.caixa("vidro", (W - .058, y1 - y0 - .070, .004), base=(0, y0 + .033, za + .006), ch=0, fora=("z+", "x+", "x-", "y-", "y+"), faz_sombra=False)
    m.caixa("vidro", (W - .058, .062, .004), base=(0, y0 + .033, zb - .006), ch=0, fora=("z-", "x+", "x-", "y-"), faz_sombra=False)
    m.caixa("vidro", (W - .06, .005, .070), base=(0, y0 + .165, zi - .010), ch=0, fora=("x+", "x-"), faz_sombra=False)
    yg = y0 + .0605
    peixes_vitrine(m, yg, y0 + .170, zi)
    fim(m)


def peixes_vitrine(m, y, y2, z):
    """O que está atrás do vidro: salmão, atum, peixe branco, camarões e ovas; em cima, polvo, tamago e limão."""
    def bloco(x, w, h, d, a, b, faixas, yy, cor_faixa="#F9D3B4"):
        # lombo com gomos: seção arredondada e veios claros pintados por anel
        n = 10
        sec, C = [], []
        for k in range(n + 1):
            t = k / n
            f = 1 - .22 * abs(2 * t - 1) ** 3
            sec.append([(x + (t - .5) * w + .012 * np.sin(a_) * .5, yy + h * f * (max(np.sin(a_), 0) ** .7), z + d / 2 * f * np.sign(np.cos(a_)) * abs(np.cos(a_)) ** .8) for a_ in np.linspace(-.15, np.pi + .15, 8)])
            C += [linear(cor_faixa if (k % 2 and faixas) else (a if k % 4 else b))] * 8
        C = np.array(C)
        m.loft("atlas", sec, cor=lambda L: C, lim=70)
    bloco(-.445, .20, .045, .072, "#F0803F", "#EE7434", True, y)
    bloco(-.215, .19, .042, .070, "#B8323B", "#A92B35", False, y)
    bloco(.015, .19, .038, .068, "#F6E4DA", "#EFCFC6", True, y, "#E9A9A0")
    j = Junta()
    for k in range(5):                 # camarões deitados em fila
        x = .165 + .040 * k
        for s in range(6):
            a = np.radians(-30 + s * 42)
            r = .017
            j.poe(*bola(.0105 - s * .0010, .0098 - s * .0009, .0075, 6, 1), "#F28A5B" if s % 2 else "#FBD9C2", (x + r * np.cos(a) * .7, y + .010, z + r * np.sin(a) * 1.35))
        j.poe([(0, 0, 0), (.010, .003, -.018), (-.010, .003, -.018)], [(0, 1, 2)], "#E4572E", (x - .010, y + .012, z - .014), dois_lados=True)
    # caixinha de ovas
    r = np.random.default_rng(5)
    for k in range(24):
        j.poe(*bola(.0098, .0098, .0098, 5, 1), "#F26A25" if k % 3 else "#F88C3C", (.455 + r.uniform(-.055, .055), y + .020 + r.uniform(0, .010), z + r.uniform(-.026, .026)))
    j.solta(m, lim=70)
    m.moldura("madeira", (.142, .082), (.126, .066), .026, (.455, y - .002, z), ch=0, tom=.9)
    # prateleira de vidro: tamago com faixa de nori, atum gordo e limões
    for k, x in enumerate((-.44, -.36, -.28)):
        m.caixa("atlas", (.062, .034, .050), base=(x, y2, z - .008), ch=.007, seg=1, cor="#F3C755")
        m.caixa("atlas", (.014, .0350, .0512), base=(x, y2, z - .008), ch=0, cor="#24352B", fora=("y-",))
    for x in (-.10, .02):
        m.caixa("atlas", (.10, .030, .050), base=(x, y2, z - .008), ch=.008, seg=1, cor="#E98C86")
        for q in (-.025, 0, .025):
            m.caixa("atlas", (.004, .0306, .0506), base=(x + q, y2, z - .008), ch=0, rot=None, cor="#F9D8CE", fora=("y-",))
    for k, x in enumerate((.20, .245, .29)):
        p, f = bola(.021, .019, .019, 9, 3)
        m.malha("atlas", p, f, (x, y2 + .018, z - .008), cor="#8DB548" if k != 1 else "#F2CE45", lim=80)


# --- 5. Cozinha de Massas: mesa de nonna, oliva, creme e mármore, com cozedor -------------------
def estacao_massas():
    m = estacao("estacao_massas", pintura=("#7C8050", 0.0, .42, None), detalhe=("#F6EAD0", 0.0, .45, None), puxador=LATAO, tampo=MARMORE,
                madeira=("#C08A55", 0.0, .55, "madeira_media"), agua=("#A9CFC6", 0.0, .08, None), botao=("#F6EAD0", 0.0, .4, None))
    m.alfa["agua"] = .72
    W = 1.5
    xa, xb = -.75, -.485          # módulo de inox do cozedor
    # --- cozedor
    cx, cw = -.62, xb - xa
    for z in (-.27, .24):
        for x in (xa + .05, xb - .04):
            m.torno("atlas", [(.028, 0), (.027, .015), (.020, .019)], (x, 0, z), lados=10, cor=BORRACHA, lim=50)
            m.cilindro("metal", .019, .075, (x, .017, z), lados=8, ch=0, tampas=(False, False))
    m.caixa("metal", (cw - .008, .560, ZF - ZT), base=((xa + xb) / 2, .085, (ZF + ZT) / 2), ch=.010, seg=1, malha=.35, fora=("y+",))
    m.perfil("metal", [(ZT, .640), (ZF + .012, .640), (ZF + .026, .652), (ZF + .008, .745), (ZT, .745)], cw - .002, x=(xa + xb) / 2, ch=.005, seg=1, malha=.3, fora=("x-",))
    m.moldura("metal", (cw, .72), (.215, .375), .050, ((xa + xb) / 2, H - .050, 0), ch=.007, seg=1, desloca=(cx - (xa + xb) / 2, 0))
    m.moldura("puxador", (.240, .400), (.212, .372), .008, (cx, H - .003, 0), ch=.003, seg=1)
    m.cuba("metal", (.215, .20, .375), (cx, H - .21, 0), ch=.03, tom=.72)
    m.caixa("agua", (.212, .002, .372), (cx, H - .045, 0), ch=0, fora=("y-", "x+", "x-", "z+", "z-"), faz_sombra=False)
    m.caixa("metal", (cw - .055, .455, .018), ((xa + xb) / 2, .350, ZF + .008), ch=.006, seg=1, fora=("z-",))
    m.caixa("metal", (cw - .115, .395, .006), ((xa + xb) / 2, .350, ZF + .019), ch=.003, seg=1, fora=("z-",))
    puxador_barra(m, (xb - .055, .36, ZF + .016), (xb - .055, .52, ZF + .016), sai=.034, r=.0105)
    inc = np.degrees(np.arctan2(.018, .093))
    botao_leve(m, (xa + xb) / 2, .697, ZF + .016, .031, 30, -inc)
    # torneira de encher a panela, em arco
    m.torno("puxador", [(.021, H - .002), (.021, H + .006), (.013, H + .012)], (cx, 0, -.295), lados=12, lim=50)
    m.tubo("puxador", curva([(cx, H + .005, -.295), (cx, H + .104, -.295), (cx, H + .104, -.150), (cx, H + .066, -.150)], .045, 3), .0098, lados=7)
    m.caixa("puxador", (.052, .010, .011), (cx + .034, H + .036, -.295), ch=.003, seg=1)
    # --- mesa: gaveteiro embaixo da boca, pés torneados e prateleira do lado do mármore
    xc, xd = xb + .006, -.045
    lx, ww = (xc + xd) / 2, xd - xc
    m.caixa("pintura", (ww, .625, ZF - ZT), base=(lx, .11, (ZF + ZT) / 2), ch=.010, seg=1, malha=.4, fora=("y+",))
    for x in (xc + .04, xd - .04):
        for z in (ZT + .05, ZF - .05):
            m.torno("madeira", [(.021, 0), (.028, .014), (.016, .042), (.031, .072), (.030, .112)], (x, 0, z), lados=8, lim=50)
    m.caixa("detalhe", (ww - .035, .115, .014), (lx, .685 - .005, ZF + .004), ch=.005, seg=1, fora=("z-",))
    botao_leve(m, lx, .680, ZF + .011, .028, 0, 0)
    for k, (y, h) in enumerate(((.520, .150), (.360, .150), (.200, .150))):
        m.caixa("detalhe", (ww - .035, h, .018), (lx, y, ZF + .006), ch=.006, seg=1, fora=("z-",))
        m.caixa("pintura", (ww - .095, h - .055, .004), (lx, y, ZF + .015), ch=0, fora=("z-",), tom=1.05)
        # puxador de concha
        p = m.torno("puxador", [(.046, 0), (.042, .014), (0, .021)], (lx, y + .012, ZF + .017), eixo="z", lados=12, lim=60)
        p["P"][:, 1] = np.where(p["P"][:, 1] < y + .008, y + .008, p["P"][:, 1])
    # prateleira e travessas
    xe = W / 2 - .045
    for z in (ZT + .040, ZF - .035):
        m.torno("pintura", [(.023, 0), (.030, .014), (.018, .042), (.034, .075), (.034, .235), (.022, .258), (.037, .36), (.030, .50), (.022, .528), (.034, .552), (.034, .600)], (xe - .005, 0, z), lados=9, lim=50)
        m.caixa("pintura", (.072, .15, .072), base=(xe - .005, .592, z), ch=.006, seg=1, fora=("y+",))
    m.caixa("madeira", (xe - xd + .035, .026, .56), base=((xe + xd) / 2 + .015, .182, -.02), ch=.006, seg=1, malha=.3)
    for z, f in ((ZF - .020, "z-"), (ZT + .020, "z+")):       # saia do tampo com recorte em arco
        x0, x1 = xd - .005, xe - .035
        topo = [(x1, .742), (x0, .742), (x0, .630)] + [(x0 + (x1 - x0) * u, .630 + .045 * np.sin(np.pi * u) ** .6) for u in np.linspace(.04, .96, 9)] + [(x1, .630)]
        recorte(m, "pintura", topo, z - .010, .020, ch=.003)
    m.caixa("pintura", (.020, .10, ZF - ZT - .12), base=(xe + .004, .642, (ZF + ZT) / 2), ch=.003, seg=1)
    # saco de farinha, caixa com ninhos e rolo
    saco_farinha(m, .115, .208, -.02)
    x, y, z = .455, .208, .03
    m.moldura("madeira", (.31, .30), (.286, .276), .085, (x, y, z), ch=.003, seg=1, tom=.92)
    m.caixa("atlas", (.288, .003, .278), base=(x, y + .040, z), ch=0, cor="#EFE0BC", fora=("y-", "x+", "x-", "z+", "z-"))
    for i in range(3):
        for k in range(2):
            px, pz = x - .090 + .090 * i, z - .066 + .132 * k
            fios = np.array([linear(["#F4D27A", "#DFAE4E"][q % 2]) for q in range(14)])
            m.torno("atlas", [(.036, .0), (.043, .014), (.030, .029), (.010, .018), (0, .013)], (px, y + .042, pz), lados=13, rot=(0, 40 * i + 25 * k, 0), lim=60,
                    cor=lambda L, f=fios: f[(np.round(np.arctan2(L[:, 2], L[:, 0]) / (2 * np.pi) * 14 + np.hypot(L[:, 0], L[:, 2]) * 90).astype(int)) % 14])
    # tampo de mármore e boca
    m.prisma("tampo", contorno(W / 2 - xb - .001, .725, [.030, .030, .004, .004], 4), .046, ((W / 2 + xb) / 2, H - .046, 0), ch=.010, seg=1)
    grade_boca(m, BX, .112, r_prato=.132)
    m.vazio("boca", (BX, .80, 0))
    m.vazio("cozedor", (cx, H - .045, 0))
    # encosto: rodapé de azulejos creme e oliva com capa de madeira
    m.caixa("metal", (cw - .002, .060, .018), base=((xa + xb) / 2, H - .004, ZT + .003), ch=.004, seg=1)
    x0 = xb + .004
    m.caixa("detalhe", (W / 2 - x0, .074, .020), base=((W / 2 + x0) / 2, H - .004, ZT + .004), ch=.002, seg=1, fora=("y-",))
    n = 14
    la = (W / 2 - x0) / n
    for k in range(0, n):
        if k % 2:
            m.prisma("pintura", [(la * .44, 0), (0, .026), (-la * .44, 0), (0, -.026)], .003, (x0 + la * (k + .5), H + .033, ZT + .0235), eixo="z", ch=0)
    m.caixa("madeira", (W / 2 - x0 + .0, .016, .034), base=((W / 2 + x0) / 2, H + .069, ZT + .017), ch=.004, seg=1)
    fim(m)


def saco_farinha(m, x, y, z):
    """Saco de papel com boca dobrada, etiqueta de trigo."""
    sec = []
    for yy, a, b in ((0, .076, .056), (.018, .090, .070), (.10, .092, .074), (.185, .086, .064), (.222, .080, .034), (.236, .082, .015)):
        sec.append([(x + px, y + yy, z + pz) for px, pz in contorno(a * 2, b * 2, min(a, b) * .55, 2)])
    m.loft("atlas", sec, cor="#EADBBE", lim=45)
    m.caixa("atlas", (.150, .030, .026), base=(x, y + .222, z + .010), ch=.005, seg=1, rot=(12, 0, 0), cor="#DCC9A4")
    m.cilindro("atlas", .044, .004, (x, y + .105, z + .0715), eixo="z", lados=16, ch=0, cor="#8A8F55", tampas=(False, True))
    j = Junta()
    for s in (-1, 1):
        for k in range(3):
            j.poe(*bola(.0055, .010, .003, 5, 1), "#F2D48A", (x + s * .009, y + .100 + .014 * k, z + .077), giro(0, 0, -s * 32))
    j.poe(*bola(.0055, .011, .003, 5, 1), "#F2D48A", (x, y + .146, z + .077))
    j.solta(m, lim=60)
    m.caixa("atlas", (.003, .060, .002), (x, y + .105, z + .0765), ch=0, cor="#F2D48A", fora=("z-",))


# --- 6. Fogão Wok: laca vermelha, porta-lua e cestos de bambu ------------------------------------
def estacao_wok():
    m = estacao("estacao_wok", pintura=("#A02A25", 0.0, .26, None), detalhe=("#D9A845", .35, .35, None), puxador=LATAO,
                madeira=("#D9B173", 0.0, .6, "madeira_fina"), botao=("#2F2C2E", 0.0, .35, None))
    W = 1.2
    # pernas de inox quadradas com prateleira; a cabine de laca pende do lado do fogo
    for x in (-.555, .555):
        for z in (ZT + .045, ZF - .030):
            m.caixa("metal", (.050, .625, .050), base=(x, .022, z), ch=.006, seg=1, fora=("y+", "y-"), veio="y")
            m.torno("atlas", [(.034, 0), (.033, .016), (.026, .024)], (x, 0, z), lados=10, cor=BORRACHA, lim=50)
    m.caixa("metal", (W - .12, .026, ZF - ZT - .04), base=(0, .130, (ZF + ZT) / 2), ch=.006, seg=1, malha=.4)
    xm = .125
    ca, cw = (xm - .528) / 2, xm + .528
    m.caixa("pintura", (cw, .490, ZF - ZT - .015), base=(ca, .154, (ZF + ZT) / 2), ch=.012, seg=1, malha=.4, fora=("y+",))
    m.caixa("pintura", (.42, .490, .012), base=(.325, .154, ZT + .010), ch=0, malha=.25, tom=.75, fora=("x+", "x-", "y+", "y-"))
    # porta-lua: dois meios-círculos dentro de um aro dourado
    zc = ZF - .008
    cy, R = .392, .205
    m.torno("detalhe", [(R + .020, 0), (R + .018, .014), (R + .002, .018), (R - .003, .008)], (ca, cy, zc), eixo="z", lados=30, lim=45)
    for s in (-1, 1):
        a = np.linspace(-np.pi / 2, np.pi / 2, 13)
        meia = [(ca + s * (.003 + (R - .004) * np.cos(t)), cy + (R - .004) * np.sin(t)) for t in a]
        recorte(m, "pintura", meia, zc, .014, ch=.004, tom=1.08)
        # argola
        m.torno("puxador", [(.024, 0), (.018, .008), (0, .011)], (ca + s * .036, cy + .012, zc + .013), eixo="z", lados=12, lim=60)
        m.tubo("puxador", [(ca + s * .036 + .023 * np.sin(t), cy - .012 + .026 * np.cos(t), zc + .026) for t in np.arange(10) * np.pi / 5], .0042, lados=4, fechado=True)
    # cantoneiras de latão e treliça de "muralha" nos cantos
    for sx in (-1, 1):
        for sy in (-1, 1):
            px, py = ca + sx * (cw / 2 - .034), cy + sy * .206 - .0
            for dx, dy, w, h in ((-.030, 0, .072, .008), (0, -.030, .008, .072), (-.040, -.018, .046, .007), (-.018, -.040, .007, .046)):
                m.caixa("detalhe", (w, h, .006), (px + sx * dx, py + sy * dy, zc + .001), ch=0, fora=("z-",))
    # painel de inox com três botões grandes e a alavanca de joelho
    m.perfil("metal", [(ZT, .640), (ZF + .012, .640), (ZF + .026, .652), (ZF + .008, .742), (ZT, .742)], W - .006, ch=.005, seg=1, malha=.34, fora=("x-",))   # aberto em cima: o poço desce por dentro
    m.caixa("detalhe", (W - .010, .010, .010), (0, .633, ZF + .008), ch=.002, seg=1, fora=("z-",))
    inc = np.degrees(np.arctan2(.018, .090))
    for i, x in enumerate((-.45, -.33, -.21)):
        botao_leve(m, x, .697, ZF + .016, [.026, .033, .026][i], [0, 60, -30][i], -inc)
    # tampo com o poço de fogo e o anel alto
    tampo_furado(m, "metal", contorno(W, .72, .022, 2), H - .044, .044, (BX, 0), .205, ch=.007)
    poco_boca(m, .205)
    # anel: cone de ferro com janelas; a borda de cima (raio 0,121) acompanha a barriga do wok a 4 cm do fundo
    n = 24
    for k in range(6):
        a0 = k * np.pi / 3
        a = np.linspace(a0 + .16, a0 + np.pi / 3 - .16, 4)
        P = [(BX + r * np.cos(t), y, r * np.sin(t)) for r, y in ((.190, H - .002), (.186, H + .008), (.140, H + .038), (.128, H + .046)) for t in a]
        F = [(j * 4 + i, j * 4 + i + 4, j * 4 + i + 5, j * 4 + i + 1) for j in range(3) for i in range(3)]
        if k % 3 != 1:
            m.malha("ferro", P, F, lim=60)
            m.malha("ferro", [(p[0] * 1 + (BX - p[0]) * .03, p[1] - .002, p[2] * .97) for p in P], [f[::-1] for f in F], lim=60, tom=.7)
        for t in (a0 + .10,):
            m.tubo("ferro", [(BX + r * np.cos(t), y, r * np.sin(t)) for r, y in ((.193, H + .001), (.188, H + .008), (.128, H + .048))], .0085, lados=5)
    m.torno("ferro", [(.121, .840), (.126, .846), (.136, .843), (.141, .834), (.134, .828), (.123, .831), (.121, .840)], (BX, 0, 0), lados=n, lim=60)
    m.torno("ferro", [(.199, H), (.198, H + .008), (.186, H + .011), (.180, H + .004)], (BX, 0, 0), lados=n, lim=60)
    # encosto com calha e bica giratória
    m.perfil("metal", [(ZT - .008, H - .01), (ZT + .022, H - .01), (ZT + .022, H + .070), (ZT + .016, H + .078), (ZT - .008, H + .078)], W, ch=.004, seg=1, malha=.4)
    m.perfil("pintura", [(ZT - .008, H + .076), (ZT + .024, H + .076), (ZT + .030, H + .082), (ZT + .030, H + .096), (ZT + .024, H + .102), (ZT - .008, H + .102)], W, ch=.004, seg=1)
    px, pz = -.045, -.300
    m.torno("puxador", [(.022, H - .002), (.022, H + .008), (.014, H + .014), (.014, H + .060)], (px, 0, pz), lados=12, lim=50)
    m.tubo("puxador", curva([(px, H + .055, pz), (px, H + .105, pz), (px - .10, H + .105, pz + .06), (px - .10, H + .080, pz + .06)], .022, 4), .0088, lados=8)
    m.caixa("botao", (.012, .012, .048), (px, H + .036, pz + .026), ch=.003, seg=1)
    # cestos de bambu empilhados e a tigela de galos
    y = .156
    for k, (r, h) in enumerate(((.142, .078), (.142, .078), (.142, .064))):
        m.torno("madeira", [(r - .010, y + .002), (r, y + .002), (r, y + h * .42), (r - .007, y + h * .5), (r, y + h * .58), (r, y + h - .002), (r - .010, y + h - .002)], (.335, 0, .02), lados=17, lim=35, tom=[1, .93, 1.05][k])
        y += h
    m.torno("madeira", [(.142, y), (.142, y + .012), (.105, y + .038), (0, y + .050)], (.335, 0, .02), lados=20, lim=50, tom=.96)
    m.tubo("madeira", [(.335 + .026 * np.cos(a), y + .046 + .026 * np.sin(a), .02) for a in np.linspace(0, np.pi, 7)], .0052, lados=6, tom=.8)
    fim(m)


# --- utensílios --------------------------------------------------------------------------------
def util(id, **kw):
    ac = {"madeira": ("#D29A5E", 0.0, .55, "madeira_fina"), "metal": ("#CBD3D8", .5, .28, None), "puxador": CROMADO, "ferro": FERRO_FUNDIDO, **kw}
    return Modelo(id, LOJA + id + ".glb", ac, sombra=.5, alcance=.05)


def esteira_bambu():
    m = util("esteira_bambu", madeira=("#D8BE7E", 0.0, .6, "madeira_fina"))
    n = 22
    for k in range(n):
        z = -.11 + .22 * (k + .5) / n
        m.caixa("madeira", (.26, .0074, .0093), base=(0, 0, z), ch=.0022, seg=1, tom=[1, .90, 1.06, .95][k % 4], veio="x", fora=("y-", "x-", "x+") if k % 13 else ("y-",))
    for x in (-.095, -.032, .032, .095):          # os cordões que costuram as varetas
        m.caixa("atlas", (.0030, .0009, .218), (x, .0076, 0), ch=0, cor="#F6EEDC", fora=("y-",))
    ajusta(m, .26, .008, .22).exportar()


def faca_sushi():
    """Yanagiba deitada: lâmina comprida em −X, cabo de madeira clara com anel preto em +X."""
    m = util("faca_sushi", metal=("#D6DEE2", .6, .2, None))
    pts = [(-.150, .012), (-.146, .004), (-.125, -.009), (-.085, -.0165), (-.030, -.019), (.032, -.019), (.032, .010), (-.030, .0125), (-.120, .0145)]
    # fio em +Z (pra quem corta): seção em cunha
    P, F = [], []
    pts = [(x, -z) for x, z in pts]
    n = len(pts)
    c = (-.05, -.002)
    for x, z in pts:
        e = .0021 if z < 0 else .0004
        P += [(x, .009 + e, z), (x, .009 - e, z)]
    P += [(c[0], .0114, c[1]), (c[0], .0066, c[1])]
    for i in range(n):
        j = (i + 1) % n
        F += [(2 * i, 2 * j, 2 * j + 1, 2 * i + 1), (2 * i, 2 * n, 2 * j), (2 * i + 1, 2 * j + 1, 2 * n + 1)]
    bm_lado = sum(pts[i - 1][0] * pts[i][1] - pts[i][0] * pts[i - 1][1] for i in range(n))
    F = F if bm_lado < 0 else [f[::-1] for f in F]
    m.malha("metal", P, F, lim=25)
    m.cilindro("metal", .0045, .020, (.026, .009, .001), eixo="x", lados=8, ch=0, tampas=(False, False))
    m.torno("pintura", [(0, 0), (.0082, 0), (.0088, .002), (.0088, .016)], (.040, .009, .001), eixo="x", lados=8, lim=40)
    m.acab["pintura"] = ("#2F2C2E", 0.0, .4, None)
    m.torno("madeira", [(.0088, .016), (.0082, .060), (.0088, .104), (.0080, .110), (0, .110)], (.040, .009, .001), eixo="x", lados=8, lim=40)
    ajusta(m, .30, .018, .04).exportar()


def hashi():
    m = util("hashi", pintura=("#A93A30", 0.0, .3, None))
    for s in (-1, 1):
        g = s * 1.0
        y = .0055
        z = s * .0055
        m.tubo("madeira", [(-.118, y - .0025, z * .55), (-.06, y - .001, z * .8), (.050, y, z)], [.0022, .0032, .0046], lados=8, lim=60)
        m.tubo("pintura", [(.050, y, z), (.052, y, z), (.114, y + .0004, z * 1.05), (.120, y + .0004, z * 1.05)], [.0046, .0049, .0056, .0040], lados=8, lim=50)
        m.tubo("atlas", [(.060, y + .0001, z), (.066, y + .0001, z)], .0054, lados=8, cor="#F2B33D", lim=50)
    ajusta(m, .24, .012, .02).exportar()


def tina_arroz():
    """Hangiri: aduelas de cipreste, dois aros de cobre e arroz fofo com um pouco de brilho."""
    m = util("tina_arroz", madeira=HINOKI, metal=("#C9764A", .55, .28, None))
    n = 24
    r = .146
    for k in range(n):           # aduelas em tons vizinhos
        a = np.arange(2) * 2 * np.pi / n + k * 2 * np.pi / n
        P = [(q * np.cos(t), y, q * np.sin(t)) for q, y in ((r - .004, 0), (r + .002, .088), (r - .010, .090), (r - .014, .040)) for t in a]
        m.malha("madeira", P, [(0, 2, 3, 1), (2, 4, 5, 3), (4, 6, 7, 5)], tom=[1, .88, 1.05, .94][k % 4], veio="y", lim=35)
    for y in (.020, .062):
        m.torno("metal", [(r - .002, y - .006), (r + .0040, y - .005), (r + .0044, y + .005), (r, y + .006)], lados=24, lim=50)
    g = np.random.default_rng(7)
    fase = g.uniform(0, 6.28, 6)
    def alto(x, z):
        return .058 + .012 * (1 - (x * x + z * z) / .0185) + .0035 * np.sin(x * 60 + fase[0]) * np.sin(z * 52 + fase[1]) + .002 * np.sin((x + z) * 95 + fase[2])
    P = [(0, alto(0, 0), 0)]
    an = (.035, .070, .103, .1335)
    for q in an:
        for t in np.arange(16) * np.pi / 8:
            P.append((q * np.cos(t), alto(q * np.cos(t), q * np.sin(t)), q * np.sin(t)))
    F = [(0, 1 + (i + 1) % 16, 1 + i) for i in range(16)]
    for j in range(3):
        F += [(1 + j * 16 + i, 1 + j * 16 + (i + 1) % 16, 17 + j * 16 + (i + 1) % 16, 17 + j * 16 + i) for i in range(16)]
    P = np.array(P)
    C = linear("#E4DAC4") * (.84 + .16 * np.clip((P[:, 1:2] - .056) / .014, 0, 1))
    m.malha("atlas", P, F, cor=lambda L: C, lim=70)
    j = Junta()
    for k in range(34):          # grãos soltos por cima: textura de arroz
        q, t = .125 * np.sqrt((k + .5) / 34), k * 2.4
        x, z = q * np.cos(t), q * np.sin(t)
        P, F = bola(.0078, .0034, .0036, 4, 1)
        j.poe(P, F, "#FFFDF5", (x, alto(x, z) + .0008, z), giro(0, g.uniform(0, 180), g.uniform(-20, 20)))
    j.solta(m, lim=180)
    ajusta(m, .30, .09, .30).exportar()


def cesto_massa():
    """Cesto de cozedor: aro, tela vazada e cabo que sobe e vem pro lado de quem cozinha."""
    m = util("cesto_massa", arame=("#C9CED1", .6, .25, None), pintura=(TOMATE, 0.0, .42, None))
    zc, w, d, h = -.035, .185, .150, .125
    aro = lambda k, y, r, lados=5: m.tubo("arame", [(x * k, y, zc + z * k) for x, z in contorno(w, d, .035, 2)], r, lados=lados, fechado=True)
    aro(1, h, .0055, 6); aro(.95, h * .52, .0024, 4); aro(.90, .004, .0035, 4)
    for k in range(8):
        x = (k / 7 - .5) * (w - .05)
        for s in (-1, 1):
            m.tubo("arame", [(x, h, zc + s * d / 2), (x * .9, .004, zc + s * d / 2 * .9)], .0022, lados=3)
        m.tubo("arame", [(x * .9, .003, zc - d * .45), (x * .9, .003, zc + d * .45)], .0022, lados=3)
    for k in range(6):
        z = (k / 5 - .5) * (d - .05)
        for s in (-1, 1):
            m.tubo("arame", [(s * w / 2, h, zc + z), (s * w / 2 * .9, .004, zc + z * .9)], .0022, lados=3)
        m.tubo("arame", [(-w * .45, .003, zc + z * .9), (w * .45, .003, zc + z * .9)], .0022, lados=3)
    zf = zc + d / 2
    for s in (-1, 1):
        m.tubo("arame", curva([(s * .035, h - .035, zf - .001), (s * .035, h + .004, zf + .004), (s * .009, .158, zf + .030)], .02, 2), .0042, lados=5)
    m.tubo("pintura", [(0, .150, zf + .020), (0, .156, zf + .027), (0, .182, zf + .058), (0, .190, zf + .068)], [.0085, .0125, .0135, .008], lados=8)
    ajusta(m, .20, .20, .24).exportar()


def garfo_massa():
    """Garfão de duas pontas (as pontas em −X)."""
    m = util("garfo_massa")
    for s in (-1, 1):
        m.tubo("metal", curva([(-.150, .010, s * .0115), (-.075, .013, s * .0125), (-.055, .014, s * .0030), (-.040, .0145, s * .0022)], .014, 3), [.0012] + [.0030] * 8 + [.0036], lados=6)
    m.tubo("metal", [(-.045, .0145, 0), (.045, .0150, 0)], .0050, lados=8, achata=.8)
    m.tubo("puxador", [(.036, .015, 0), (.050, .015, 0)], [.0085, .0100], lados=10)
    m.tubo("madeira", [(.050, .015, 0), (.054, .015, 0), (.095, .015, 0), (.135, .015, 0), (.147, .015, 0), (.150, .015, 0)], [.0095, .0118, .0135, .0150, .0125, .0070], lados=10)
    ajusta(m, .30, .03, .03).exportar()


def ralador():
    """Ralador de mão deitado: moldura de inox, chapa furada e cabo de madeira em +Z."""
    m = util("ralador")
    m.tubo("puxador", [(x, .010, z - .040) for x, z in contorno(.092, .150, .018, 2)], .0045, lados=6, fechado=True)
    def fn(u, v):
        return ((u - .5) * .088, .012 + .010 * np.sin(np.pi * u), -.112 + .146 * v)
    m.grade("metal", lambda u, v: fn(u, 1 - v), 6, 4, esp=.0015, lim=50)
    j = Junta()
    for a in range(5):
        for b in range(8):
            u, v = (a + 1) / 6, (b + .7 + .4 * (a % 2)) / 8.6
            p = np.array(fn(u, v)) + [0, .0008, 0]
            R = giro(0, 0, -np.degrees(np.arctan(.0357 * np.cos(np.pi * u) * 10)) * .35)
            j.poe([(-.0048, 0, .003), (.0048, 0, .003), (0, 0, -.0045), (0, .0045, .0030)], [(0, 1, 3), (1, 2, 3), (2, 0, 3)], np.array([linear("#5E666B")] * 3 + [linear("#E9EEF0")]), p, R)
    j.solta(m, lim=20)
    m.tubo("madeira", [(0, .012, .034), (0, .013, .038), (0, .015, .070), (0, .015, .110), (0, .014, .118), (0, .014, .120)], [.009, .0125, .0140, .0145, .0110, .006], lados=10)
    ajusta(m, .10, .03, .24).exportar()


def wok():
    """Tigela de 0,36 m de aço curado, cabo curto de madeira pra frente e alcinha atrás. A 4 cm do fundo tem raio 0,12 (o anel da estação)."""
    m = util("wok", placa=("#47454A", .45, .34, None))
    n = 26
    m.torno("placa", [(0, 0), (.052, 0), (.088, .0155), (.120, .040), (.150, .0705), (.172, .101), (.178, .107), (.180, .110), (.1765, .110), (.1690, .102), (.1465, .072), (.1165, .0425), (.085, .0195), (.050, .0060), (0, .0045)], lados=n, lim=60,
            cor=lambda L: mistura("#8A7E78", "#FFFFFF", suave(.02, .17, np.hypot(L[:, 0], L[:, 2]))))
    m.loft("metal", [[(x * w, y + a * .5 * h, z) for x, a in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for z, y, w, h in ((.160, .0880, .022, .010), (.182, .0980, .018, .012), (.205, .1040, .012, .012))], lim=30)
    m.tubo("madeira", [(0, .1040, .200), (0, .1048, .204), (0, .109, .235), (0, .114, .272), (0, .1155, .284), (0, .1158, .288)], [.0105, .0135, .0150, .0165, .0130, .007], lados=10)
    m.tubo("metal", curva([(-.034, .098, -.166), (-.034, .110, -.196), (.034, .110, -.196), (.034, .098, -.166)], .018, 2), .0050, lados=6)
    m.exportar()


def _haste(m, pts, raios, comp="metal", lados=8, **kw):
    return m.tubo(comp, pts, raios, lados=lados, **kw)


def concha_wok():
    """Concha rasa em −Z, haste comprida e cabo de madeira em +Z."""
    m = util("concha_wok")
    z0 = -.150
    m.torno("metal", [(0, 0), (.018, .0015), (.032, .009), (.0395, .0215), (.0400, .0235), (.0380, .0235), (.0305, .0125), (.0170, .0052), (0, .0040)], (0, 0, z0), lados=20, lim=60)
    m.tubo("metal", curva([(0, .018, z0 + .036), (0, .030, z0 + .060), (0, .048, .085)], .02, 3), .0048, lados=7)
    m.tubo("madeira", [(0, .0445, .070), (0, .0455, .074), (0, .050, .130), (0, .0515, .180), (0, .0520, .190)], [.0075, .0098, .0108, .0100, .005], lados=10)
    ajusta(m, .08, .06, .38).exportar()


def tacho():
    """Tacho de ferro batido com duas alças; o fundo chato assenta no aro da estação."""
    m = util("tacho", placa=("#5A5350", .40, .42, None))
    n = 26
    m.torno("placa", [(0, 0), (.128, 0), (.142, .006), (.158, .050), (.165, .084), (.1690, .088), (.1680, .092), (.1625, .0905), (.1540, .052), (.1380, .0110), (.1250, .0065), (0, .0060)], lados=n, lim=50)
    for s in (-1, 1):
        m.tubo("puxador", curva([(s * .160, .070, -.046), (s * .178, .092, -.046), (s * .178, .092, .046), (s * .160, .070, .046)], .02, 3), .0062, lados=7)
        for z in (-.046, .046):
            m.torno("puxador", [(.014, 0), (.010, .005), (0, .006)], (s * .1600, .068, z), rot=(0, 0, -78 * s), lados=8, lim=70)
    ajusta(m, .36, .10, .36).exportar()


def escumadeira():
    """Disco furado e fundo em −Z, haste e cabo em +Z."""
    m = util("escumadeira")
    z0 = -.130
    r = .050
    m.torno("metal", [(0, .0008), (.022, .0015), (.038, .0050), (.0485, .0110), (r, .0128), (.0485, .0138), (.0375, .0068), (.022, .0033), (0, .0026)], (0, 0, z0), lados=22, lim=60)
    for q, k in ((0, 1), (.015, 6), (.0295, 11)):
        for i in range(k):
            a = i * 2 * np.pi / k
            y = .0028 if q < .01 else (.0031 if q < .02 else .0054)
            torno_em(m, "atlas", [(.0036, 0), (0, .0002)], (q * np.cos(a), y, z0 + q * np.sin(a)), alinha([-np.cos(a) * q * 5, 1, -np.sin(a) * q * 5]), lados=6, cor="#3A3634", faz_sombra=False)
    m.tubo("metal", curva([(0, .010, z0 + .046), (0, .020, z0 + .070), (0, .038, .085)], .02, 3), .0045, lados=7, achata=.8)
    m.tubo("madeira", [(0, .0355, .070), (0, .0362, .074), (0, .041, .125), (0, .0420, .170), (0, .0422, .180)], [.0070, .0092, .0102, .0095, .005], lados=10)
    ajusta(m, .10, .05, .36).exportar()


def saco_confeitar():
    """Em pé, bico de estrela pra baixo (ponta no pivô) e boca torcida em cima."""
    m = util("saco_confeitar", tecido=("#F7EDE0", 0.0, .7, None), pintura=("#DDA7A2", 0.0, .6, None))
    sec = []
    n = 12
    for y, r in ((0, .0045), (.010, .0062), (.034, .0118), (.036, .0128)):
        sec.append([(r * (1 if (k % 2 == 0 or y > .02) else .62) * np.cos(t), y, r * (1 if (k % 2 == 0 or y > .02) else .62) * np.sin(t)) for k, t in enumerate(np.arange(n) * 2 * np.pi / n)])
    m.loft("puxador", sec, lim=40)
    an = [(.034, .0120, 0), (.060, .0190, .02), (.100, .0290, .04), (.140, .0345, .05), (.168, .0320, .09), (.186, .0190, .22), (.194, .0110, .30), (.202, .0135, .22), (.222, .0230, .18), (.240, .0290, .16)]
    s2 = [[(r * (1 + g * np.cos(5 * t + y * 14)) * np.cos(t), y, r * (1 + g * np.cos(5 * t + y * 14)) * np.sin(t)) for t in np.arange(20) * np.pi / 10] for y, r, g in an]
    m.loft("tecido", s2, lim=70, tampas=(False, False))
    m.loft("tecido", [[(p[0] * .94, p[1] - .001, p[2] * .94) for p in s][::1] for s in s2[-3:]][::-1], tampas=(False, True), lim=70, tom=.8, vira=True)
    m.tubo("pintura", [(.0135 * np.cos(t), .194, .0135 * np.sin(t)) for t in np.arange(12) * np.pi / 6], .0035, lados=5, fechado=True)
    ajusta(m, .07, .24, .07).exportar()


def macarico():
    """Maçarico de cozinha: cartucho em pé, cabeça com bico em −Z e gatilho."""
    m = util("macarico", pintura=("#2F6F7E", 0.0, .4, None), detalhe=("#2F2C2E", 0.0, .5, None), puxador=LATAO)
    zc = .030
    m.torno("pintura", [(0, 0), (.026, 0), (.030, .004), (.030, .072), (.027, .086), (.016, .096), (.012, .098)], (0, 0, zc), lados=18, lim=50)
    m.torno("atlas", [(.0304, .024), (.0304, .050)], (0, 0, zc), lados=18, cor="#FFF6E8", lim=60)
    m.torno("atlas", [(.0307, .034), (.0307, .040)], (0, 0, zc), lados=18, cor=TOMATE, lim=60)
    m.torno("metal", [(.016, .095), (.017, .098), (.017, .106), (.012, .108)], (0, 0, zc), lados=14, lim=40)
    m.perfil("detalhe", [(.060, .106), (.012, .106), (.004, .120), (.000, .150), (.012, .163), (.050, .160), (.064, .146)], .026, ch=.005, seg=2)
    m.caixa("botao", (.012, .026, .012), (0, .128, -.004), ch=.003, seg=1, rot=(-14, 0, 0))
    m.acab["botao"] = (TOMATE, 0.0, .4, None)
    m.torno("botao", [(.011, 0), (.010, .008), (0, .009)], (.0125, .140, .040), rot=(0, 0, -90), lados=10, lim=50)
    # bico: tubo de latão com a boca aberta e escura
    R = giro(-90, 0, 0)
    m.torno("puxador", [(.010, 0), (.010, .018), (.0075, .021), (.0075, .038), (.0120, .043), (.0125, .078), (.0105, .078), (.0095, .060)], (0, .146, .002), rot=(-90, 0, 0), lados=14, lim=45)
    m.torno("atlas", [(.0098, .062), (0, .062)], (0, .146, .002), rot=(-90, 0, 0), lados=14, cor="#2B2624")
    ajusta(m, .06, .17, .14).exportar()


def rodinho_crepe():
    m = util("rodinho_crepe")
    m.cilindro("madeira", .010, .15, (-.075, .010, -.090), eixo="x", lados=14, ch=.003, seg=1)
    m.tubo("madeira", [(0, .010, -.092), (0, .010, -.05), (0, .010, .030), (0, .010, .070), (0, .010, .094), (0, .010, .100)], [.0058, .0055, .0062, .0088, .0085, .0045], lados=10, tom=.93)
    ajusta(m, .15, .02, .20).exportar()


def espatula_longa():
    """Espátula de virar crepe: lâmina fina e comprida em −Z."""
    m = util("espatula_longa", metal=("#D6DEE2", .55, .22, None))
    pts = [(.017, .050), (-.017, .050)] + [(-.020, z) for z in (.02, -.140)] + [(.020 * np.cos(a), -.150 + .020 * np.sin(a) * 1.0) for a in np.linspace(np.pi, 2 * np.pi, 9)] + [(.020, -.140), (.020, .02)]
    m.prisma("metal", pts, .0020, (0, .0012, 0), ch=.0006, seg=1)
    m.loft("metal", [[(x * w, y + a * h, z) for x, a in ((-1, -1), (1, -1), (1, 1), (-1, 1))] for z, y, w, h in ((.042, .0022, .012, .0012), (.058, .0045, .008, .0022), (.075, .0060, .006, .0026))], lim=30)
    m.tubo("madeira", [(0, .006, .066), (0, .006, .070), (0, .006, .115), (0, .006, .158), (0, .006, .168), (0, .006, .170)], [.0075, .0098, .0085, .0105, .0085, .004], lados=10, achata=.62)
    ajusta(m, .04, .012, .34).exportar()


def peneirinha():
    m = util("peneirinha", arame=("#C9CED1", .6, .25, None))
    zc, r = -.050, .056
    m.tubo("puxador", [(r * np.cos(t), .043, zc + r * np.sin(t)) for t in np.arange(20) * np.pi / 10], .0045, lados=5, fechado=True)
    def b(rho, t):
        return (r * rho * np.cos(t), .043 - .042 * (1 - rho ** 2) ** .6, zc + r * rho * np.sin(t))
    # tela: bojo claro com trama escura por cima (de longe lê como peneira)
    P = [b(0, 0)] + [b(q, t) for q in (.45, .75, .93, 1) for t in np.arange(18) * np.pi / 9]
    F = [(0, 1 + i, 1 + (i + 1) % 18) for i in range(18)] + [(1 + k * 18 + i, 19 + k * 18 + i, 19 + k * 18 + (i + 1) % 18, 1 + k * 18 + (i + 1) % 18) for k in range(3) for i in range(18)]
    C = np.array([linear("#AEB6BA" if i % 2 else "#D9DFE2") for i in range(len(P))])
    m.malha("atlas", P, F, cor=lambda L: C, lim=80)
    m.malha("atlas", [(p[0] * .98, p[1] + .001, zc + (p[2] - zc) * .98) for p in P], [f[::-1] for f in F], cor=lambda L: C * .8, lim=80)
    for k in range(6):
        a = k * np.pi / 6
        m.tubo("arame", [b(q, a + (np.pi if s else 0)) for q, s in ((1, 0), (.7, 0), (.35, 0), (0, 0), (.35, 1), (.7, 1), (1, 1))], .0012, lados=3, faz_sombra=False)
    m.tubo("puxador", [(0, .043, zc + r), (0, .044, .035)], .0045, lados=6)
    m.tubo("madeira", [(0, .044, .026), (0, .044, .030), (0, .0435, .075), (0, .0430, .102), (0, .0430, .108)], [.0070, .0090, .0098, .0090, .004], lados=10)
    m.tubo("puxador", curva([(-.012, .043, zc - r + .002), (-.012, .043, zc - r - .010), (.012, .043, zc - r - .010), (.012, .043, zc - r + .002)], .008, 2), .0032, lados=5)
    ajusta(m, .12, .05, .22).exportar()


def panela_doce():
    """Panelinha esmaltada de brigadeiro com duas orelhas."""
    m = util("panela_doce", esmalte=("#E8C9BE", 0.0, .3, None), madeira=("#A66A3C", 0.0, .5, "madeira_fina"))
    n = 28
    m.torno("esmalte", [(0, .002), (.078, .002), (.084, 0), (.0915, .005), (.0955, .020), (.0970, .078)], lados=n, lim=50)
    m.torno("puxador", [(.0970, .078), (.1005, .081), (.1000, .087), (.0960, .090), (.0930, .086)], lados=n, lim=60)
    m.torno("atlas", [(.0932, .087), (.0925, .040), (.0905, .018), (.082, .0095), (0, .0090)], lados=n, lim=60, cor=lambda L: mistura("#CDB99A", "#F2E6D0", suave(.0, .09, L[:, 1])))
    for s in (-1, 1):
        m.tubo("puxador", curva([(s * .092, .066, -.024), (s * .110, .070, -.024), (s * .110, .070, .024), (s * .092, .066, .024)], .010, 2), .0048, lados=6)
    ajusta(m, .22, .09, .22).exportar()


def bandeja_empanar():
    m = util("bandeja_empanar")
    m.cuba("metal", (.134, .026, .134), (0, .0030, 0), ch=.014, seg=3, afina=.86)
    m.loft("metal", [[(x, y, z) for x, z in contorno(w, w, r, 4)] for y, w, r in ((0, .108, .018), (.004, .118, .020), (.0265, .1365, .022))], lim=60, tampas=(True, False))
    aro = [(x, z) for x, z in contorno(.142, .142, .024, 4)]
    m.tubo("metal", [(x, .0265, z) for x, z in aro], .0042, lados=6, fechado=True)
    ajusta(m, .15, .03, .15).exportar()


ESTACOES = [estacao_doces, estacao_discos, estacao_frituras, estacao_sushi, estacao_massas, estacao_wok]
UTENSILIOS = [esteira_bambu, faca_sushi, hashi, tina_arroz, cesto_massa, garfo_massa, ralador, wok, concha_wok, tacho, escumadeira,
              saco_confeitar, macarico, rodinho_crepe, espatula_longa, peneirinha, panela_doce, bandeja_empanar]
if __name__ == "__main__":
    for f in ESTACOES + UTENSILIOS:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
