"""Os personagens dos universos inventados (fontes_dados/geek.py), em partes que se montam: a Capitã Marola e a Luma da
Raposa-Lua. Cada parte é modelada já no lugar dela na figura em pé (0,34 m, frente +Z). Quem usa:
  - pecas_oficina.py: uma parte por arquivo, pros minijogos da bancada;
  - produtos.py: a figura inteira, menor e mais leve, em `pintura` e `detalhe`.
"""
import pathlib, sys
import numpy as np
RAIZ = pathlib.Path(__file__).resolve().parents[1]
sys.path[:0] = [str(RAIZ / "estudio"), str(RAIZ / "esportes")]
from base import Modelo, giro, contorno, elipse, curva  # noqa: E402,F401
from acessorios import bolha, saco, recorte, casca, fita, move, copia, oval, ret, encolhe, arco  # noqa: E402,F401

PELE_M, PELE_L, CABELO_M, CABELO_L = "#A9683F", "#F3C9A5", "#3B2437", "#F4EFFA"
OLHO, BRILHO, BOCA, BOCHECHA = "#2A1E2B", "#FFFFFF", "#8E3A3A", "#E88B77"
OURO, ACO, LAMINA = "#EDB73A", "#9BA6B2", "#CFE9F2"


LEVE = False  # figura da loja: menos gomos no cabelo e nos membros


class Pinta:
    """Cor de cada parte. fixa: tudo em `atlas` (peça de bancada); senão `traje` e `capa` saem em pintura e detalhe."""
    def __init__(self, traje, capa, n=12, fixa=True):
        global LEVE
        self.cores, self.n, self.fixa, LEVE = {"traje": traje, "capa": capa}, n, fixa, n < 9

    def __call__(self, nome):
        if nome in self.cores:
            return ("atlas", {"cor": self.cores[nome]}) if self.fixa else ({"traje": "pintura", "capa": "detalhe"}[nome], {})
        return "atlas", {"cor": nome}


def usa(m, f, c, *a, **k):
    """Chama `f` (bolha, saco, m.tubo...) com o componente e a cor de `c` = pinta(nome)."""
    comp, kw = c
    return f(comp, *a, **kw, **k) if getattr(f, "__self__", None) is m else f(m, comp, *a, **kw, **k)


def adesivo(m, c, centro, raios, yaw, alt, pts, folga=1.012):
    """Contorno 2D (x, y em metros) colado na cabeça: olho, bochecha, boca. yaw e alt em graus."""
    R, C = np.array(raios, float), np.array(centro, float)
    def p(x, y):
        a, b = np.radians(yaw) + x / R[0], np.radians(alt) + y / R[1]
        return C + R * folga * np.array([np.sin(a) * np.cos(b), np.sin(b), np.cos(a) * np.cos(b)])
    if sum(pts[i - 1][0] * pts[i][1] - pts[i][0] * pts[i - 1][1] for i in range(len(pts))) < 0:
        pts = pts[::-1]
    n = len(pts)
    P = [p(*np.mean(pts, 0))] + [p(*q) for q in pts]
    comp, kw = c
    m.malha(comp, P, [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)], faz_sombra=False, lim=80, **kw)


def rosto(m, c, centro, raios, pele, sorriso=.013, n=9):
    """Olhos grandes com brilho, bochecha e sorriso."""
    for s in (-1, 1):
        adesivo(m, c(OLHO), centro, raios, s * 24, -8, oval(.0175, .026, n))
        adesivo(m, c(BRILHO), centro, raios, s * 24 - 3, -3, oval(.0065, .009, 6), 1.022)
        adesivo(m, c(BOCHECHA), centro, raios, s * 42, -25, oval(.014, .008, 7))
    w = sorriso
    adesivo(m, c(BOCA), centro, raios, 0, -27, [(-w, .003), (-w * .5, -.002), (0, -.0036), (w * .5, -.002), (w, .003), (w * .5, .0015), (0, .0005), (-w * .5, .0015)][::-1])


def calota(m, c, centro, raios, folga, lat, n, inclina=(0, 0, 0)):
    """Capa de cabelo (ou capacete) por cima da cabeça, da latitude `lat` até o alto, fechada por baixo."""
    a = np.radians(np.linspace(lat, 90, 4 if LEVE else 5))
    perf = [(np.cos(a[0]) * .9, np.sin(a[0]))] + [(np.cos(t) * folga if t < 1.57 else 0, np.sin(t) * folga) for t in a]
    comp, kw = c
    p = m.torno(comp, perf, lados=n, lim=70, **kw)
    p["P"] = (p["L"] * raios) @ giro(*inclina).T + np.array(centro, float)


def nuca(m, c, centro, raios, folga, ya, lat0, lat1, n):
    """Cabelo atrás e dos lados, deixando o rosto livre: de `ya` a 360 - ya graus."""
    R, C = np.array(raios, float), np.array(centro, float)
    def f(u, v):
        a, b = np.radians(360 - ya - (360 - 2 * ya) * u), np.radians(lat0 + (lat1 - lat0) * v)
        k = folga - .04 * v + .06 * (1 - v)
        return C + R * k * np.array([np.sin(a) * np.cos(b), np.sin(b), np.cos(a) * np.cos(b)])
    comp, kw = c
    m.grade(comp, f, n - 1 if LEVE else n, 2 if LEVE else 3, esp=.006, lim=75, **kw)


def mecha(m, c, pts, r, lados=6, achata=.7):
    comp, kw = c
    m.tubo(comp, pts, r, lados - 1 if LEVE else lados, achata=achata, lim=75, **kw)


def membro(m, c, pts, r, lados=7):
    comp, kw = c
    m.tubo(comp, pts, r, lados, lim=75, **kw)


def pes_e_pernas(m, c, bota, meia, abre=.027, cano=.045):
    n = max(5, c.n - 4)
    for s in (-1, 1):
        x = s * abre
        usa(m, saco, c(bota), [(.018, .030, .046, 2.6, x, .006), (.030, .031, .046, 2.6, x, .006), (.038, .024, .026, 2.2, x, -.002), (.018 + cano, .027, .027, 2, x, -.003)], n)
        usa(m, saco, c(meia), [(.018 + cano, .022, .022, 2, x, -.003), (.108, .030, .030, 2, x * .82, -.002)], n, (False, True))
        usa(m, m.tubo, c("capa" if bota != "capa" else OURO), [(x + .0135 * np.cos(t), .018 + cano, -.003 + .0135 * np.sin(t)) for t in np.arange(n) * 2 * np.pi / n], .0022, 3, fechado=True)


# --- Capitã Marola -------------------------------------------------------------------------------
CM, RM = (0, .262, 0), (.060, .055, .053)


def m_base(m, c):
    n = c.n * 2
    m.torno("atlas", [(0, 0), (.080, 0), (.084, .004), (.080, .013), (.070, .018), (0, .018)], lados=n, cor="#2B3350", lim=40)
    usa(m, m.torno, c("traje"), [(.066, .0184), (.052, .0184)], lados=n)
    m.caixa("atlas", (.050, .010, .004), (0, .0075, .0815), ch=.0015, seg=1, rot=(-12, 0, 0), cor=OURO)


def m_pernas(m, c):
    pes_e_pernas(m, c, "capa", "traje")
    usa(m, saco, c("traje"), [(.098, .050, .032, 2.4), (.110, .062, .042, 2.4), (.121, .054, .036, 2.3)], c.n)


def m_tronco(m, c):
    n = c.n
    usa(m, saco, c("traje"), [(.119, .052, .035, 2.3), (.142, .046, .032, 2.2), (.170, .062, .042, 2.3), (.190, .062, .040, 2.3), (.202, .034, .028, 2)], n)
    usa(m, saco, c(PELE_M), [(.200, .020, .020), (.214, .019, .019)], max(6, n - 4), (False, True))
    usa(m, saco, c(OURO), [(.120, .058, .041, 2.3), (.131, .055, .039, 2.3)], n, (True, True))
    usa(m, m.cilindro, c("capa"), .008, .004, (0, .1255, .0195), "z", lados=8, ch=0)
    # onda no peito
    x = np.linspace(-.021, .021, 7)
    y = .176 + .005 * np.sin(x / .021 * np.pi)
    P = [(a, b, .0212 - 8 * a * a) for a, b in zip(x, y - .0045)] + [(a, b, .0212 - 8 * a * a) for a, b in zip(x, y + .0045)]
    usa(m, m.malha, c("#F7F5F0"), P, [(i, i + 1, i + 8, i + 7) for i in range(6)], faz_sombra=False)


def m_braco_e(m, c):
    """Mão na cintura."""
    n = max(5, c.n - 4)
    usa(m, bolha, c("traje"), (.0125, .0125, .0125), (.034, .188, 0), n, 3 if LEVE else 4)
    membro(m, c("traje"), [(.034, .188, 0), (.054, .172, -.004), (.066, .154, -.004)], [.0115, .0105, .010], n)
    membro(m, c("capa"), [(.064, .157, -.004), (.066, .150, -.003), (.052, .138, .008), (.040, .131, .013)], [.0115, .0135, .0115, .010], n)
    usa(m, bolha, c("capa"), (.011, .0115, .010), (.036, .129, .013), n, 3 if LEVE else 4)


def m_braco_d(m, c):
    """Braço da espada, levantado pro lado."""
    n = max(5, c.n - 4)
    usa(m, bolha, c("traje"), (.0125, .0125, .0125), (-.034, .188, 0), n, 3 if LEVE else 4)
    membro(m, c("traje"), [(-.034, .188, 0), (-.056, .180, .004), (-.070, .178, .010)], [.0115, .0105, .010], n)
    membro(m, c("capa"), [(-.067, .178, .009), (-.074, .180, .013), (-.081, .194, .024)], [.0115, .0135, .0105], n)
    usa(m, bolha, c("capa"), (.0125, .0125, .0125), (-.083, .203, .029), n, 3 if LEVE else 4)


def m_cabeca(m, c):
    n = c.n + 2
    usa(m, bolha, c(PELE_M), RM, CM, n, 5 if LEVE else 7)
    for s in (-1, 1):
        usa(m, bolha, c(PELE_M), (.008, .010, .006), (s * .059, .255, 0), 6, 3)
    rosto(m, c, CM, RM, PELE_M)
    cab = c(CABELO_M)
    calota(m, cab, CM, RM, 1.10, 26, n, (-10, 0, 0))
    nuca(m, cab, CM, RM, 1.07, 68, -52, 30, n)
    # a onda: topete que sobe e quebra pra frente, com espuma clara na ponta
    mecha(m, cab, [(.030, .292, .036), (.012, .312, .046), (-.014, .326, .044), (-.040, .322, .034), (-.056, .304, .032), (-.050, .292, .040)], [.012, .021, .023, .018, .010, .002], 7, .8)
    mecha(m, c("traje"), [(.024, .300, .046), (.004, .316, .058), (-.020, .323, .056), (-.043, .314, .046), (-.054, .299, .042)], [.002, .0085, .009, .006, .001], 5, .7)
    for s in (-1, 1):
        mecha(m, cab, [(s * .054, .275, .018), (s * .061, .245, .020), (s * .056, .220, .024), (s * .062, .208, .026)], [.010, .011, .007, .001], 5)
    # tiara dourada
    a = np.radians(np.linspace(-78, 78, 9))
    b = np.radians(24)
    usa(m, m.tubo, c(OURO), [(CM[0] + RM[0] * 1.115 * np.sin(t) * np.cos(b), CM[1] + RM[1] * 1.115 * np.sin(b) + .004 * np.cos(t), CM[2] + RM[2] * 1.12 * np.cos(t) * np.cos(b) + .003) for t in a], .0032, 4)


def m_capa(m, c):
    def f(u, v):
        x = (u - .5) * 2
        larg = .034 + .052 * v ** .8
        y = .200 - .150 * v + .006 * v * np.cos(x * 5)
        z = -.022 - .056 * v ** 1.15 + (.007 * v) * np.sin(x * 7) + .012 * (abs(x) ** 2) * (1 - v)
        return x * larg, y, z
    usa(m, m.grade, c("capa"), lambda u, v: f(1 - u, 1 - v), max(6, c.n - 2), 3 if LEVE else 5, esp=.004, lim=70)
    for s in (-1, 1):
        usa(m, bolha, c(OURO), (.007, .007, .005), (s * .026, .198, -.005), 6, 3)
    membro(m, c("capa"), [(-.026, .199, -.006), (-.024, .202, -.018), (0, .203, -.022), (.024, .202, -.018), (.026, .199, -.006)], .0055, 5)


def m_espada(m, c):
    """Peixe-espada: o bico é a lâmina e a cauda é a guarda."""
    ini = len(m.pecas)
    lam = [(-.0085, .030), (.0085, .030), (.0075, .080), (.0045, .125), (0, .150), (-.0045, .125), (-.0075, .080)]
    usa(m, recorte, c(LAMINA), lam, .006, -.003, .0025, 1)
    usa(m, recorte, c("traje"), [(-.0022, .034), (.0022, .034), (.0012, .115), (-.0012, .115)], .0085, -.00425, 0, 1)
    usa(m, recorte, c("capa"), [(0, .036), (-.012, .031), (-.027, .044), (-.022, .024), (-.007, .017), (.007, .017), (.022, .024), (.027, .044), (.012, .031)], .009, -.0045, .002, 1)
    usa(m, m.cilindro, c(OLHO), .0055, .034, (0, -.016, 0), lados=6, ch=0)
    usa(m, bolha, c(OURO), (.0075, .0075, .0075), (0, -.018, 0), 6, 4)
    move(m, ini, (-.083, .203, .029), (14, 0, 38))


MAROLA = {"base": m_base, "pernas": m_pernas, "tronco": m_tronco, "braco_e": m_braco_e, "braco_d": m_braco_d, "cabeca": m_cabeca, "capa": m_capa, "espada": m_espada}


# --- Luma da Raposa-Lua --------------------------------------------------------------------------
CL, RL = (0, .260, 0), (.060, .054, .053)


def l_base(m, c):
    n = c.n * 2
    m.torno("atlas", [(0, 0), (.080, 0), (.084, .004), (.080, .013), (.070, .018), (0, .018)], lados=n, cor="#37265C", lim=40)
    # lua crescente no tablado
    t = np.radians(np.linspace(-120, 120, 9))
    fora, dentro = [(.060 * np.cos(a), .060 * np.sin(a)) for a in t], [(.018 + .050 * np.cos(a) * .92, .0545 * np.sin(a)) for a in t]
    P = [(x - .006, .0186, z) for x, z in fora] + [(x - .034, .0186, z) for x, z in dentro]
    m.malha("atlas", P, [(i, i + 9, i + 10, i + 1) for i in range(8)], cor="#F6E3A1", faz_sombra=False)
    m.caixa("atlas", (.050, .010, .004), (0, .0075, .0815), ch=.0015, seg=1, rot=(-12, 0, 0), cor="#E9E2F7")


def l_pernas(m, c):
    pes_e_pernas(m, c, "#33284A", "#F4EFFA", .024, .034)
    n = c.n
    # saia pregueada
    S = []
    for y, r, k in ((.094, .049, .0045), (.110, .037, .002), (.122, .027, 0)):
        S.append([((r + k * (-1) ** i) * np.cos(t), y, (r + k * (-1) ** i) * .78 * np.sin(t)) for i, t in enumerate(np.arange(n * 2) * np.pi / n)])
    usa(m, casca, c("traje"), S, lim=30)


def l_tronco(m, c):
    n = c.n
    usa(m, saco, c("#33284A"), [(.119, .050, .036, 2.3), (.142, .046, .033, 2.2), (.170, .058, .041, 2.3), (.190, .058, .039, 2.3), (.202, .032, .027, 2)], n)
    usa(m, saco, c(PELE_L), [(.200, .019, .019), (.214, .018, .018)], max(6, n - 4), (False, True))
    usa(m, m.malha, c("#F4EFFA"), [(0, .162, .0215), (.016, .196, .0185), (-.016, .196, .0185)], [(0, 1, 2)], faz_sombra=False)  # gola
    usa(m, recorte, c("#F6E3A1"), [(-.010, .186), (0, .181), (.010, .186), (.010, .174), (0, .179), (-.010, .174)], .006, .017, .0015, 1)
    usa(m, saco, c("#F6E3A1"), [(.119, .054, .040, 2.3), (.127, .052, .039, 2.3)], n)


def l_braco_e(m, c):
    """Braço esquerdo estendido, com a mão aberta pra equilibrar."""
    n = max(5, c.n - 4)
    usa(m, bolha, c("#33284A"), (.012, .012, .012), (.032, .188, 0), n, 3 if LEVE else 4)
    membro(m, c("#33284A"), [(.032, .188, 0), (.052, .172, .004), (.070, .164, .014)], [.011, .0115, .0145], n)
    usa(m, bolha, c("traje"), (.0155, .0155, .006), (.0715, .1635, .0150), n, 3, (0, 55, 0))
    usa(m, bolha, c(PELE_L), (.0105, .0105, .0105), (.080, .161, .020), n, 3 if LEVE else 4)


def l_braco_d(m, c):
    n = max(5, c.n - 4)
    usa(m, bolha, c("#33284A"), (.012, .012, .012), (-.032, .188, 0), n, 3 if LEVE else 4)
    membro(m, c("#33284A"), [(-.032, .188, 0), (-.052, .176, .008), (-.066, .182, .022)], [.011, .0115, .0145], n)
    usa(m, bolha, c("traje"), (.0155, .0155, .006), (-.067, .1828, .0232), n, 3, (-25, -45, 0))
    usa(m, bolha, c(PELE_L), (.0115, .0115, .0115), (-.074, .188, .031), n, 3 if LEVE else 4)


def l_cabeca(m, c):
    n = c.n + 2
    usa(m, bolha, c(PELE_L), RL, CL, n, 5 if LEVE else 7)
    rosto(m, c, CL, RL, PELE_L, .010)
    cab = c(CABELO_L)
    calota(m, cab, CL, RL, 1.10, 27, n, (-9, 0, 0))
    nuca(m, cab, CL, RL, 1.07, 66, -60, 30, n)
    for x0, x1, y, r in ((.030, .046, .268, .013), (.008, .018, .272, .014), (-.016, -.010, .270, .014), (-.036, -.048, .266, .012)):  # franja em pontas
        mecha(m, cab, [(x0 * .8, .306, .034), (x0, .290, .054), (x1, y, .053)], [r, r, .001], 5, .55)
    for s in (-1, 1):  # mechas compridas dos lados
        mecha(m, cab, [(s * .055, .272, .016), (s * .063, .240, .020), (s * .059, .206, .024), (s * .052, .180, .030)], [.010, .012, .009, .001], 5)
        # orelha de raposa
        ini = len(m.pecas)
        usa(m, casca, cab, [[(-.022, 0, -.007), (.022, 0, -.007), (.022, 0, .007), (-.022, 0, .007)], [(-.013, .026, -.006), (.013, .026, -.006), (.013, .026, .004), (-.013, .026, .004)], [(-.001, .052, -.004), (.001, .052, -.004), (.001, .052, -.003), (-.001, .052, -.003)]], lim=40)
        usa(m, m.malha, c("traje"), [(-.014, .004, .0078), (.014, .004, .0078), (.0085, .024, .0052), (0, .042, .0008), (-.0085, .024, .0052)], [(0, 1, 2, 3, 4)], faz_sombra=False)
        move(m, ini, (s * .034, .300, .004), (-6, s * 12, -s * 24))


def l_capa(m, c):
    """Cachecol: volta no pescoço e duas pontas voando pra trás."""
    n = max(6, c.n - 2)
    P = [(.026 * np.cos(t), .205 + .003 * np.sin(2 * t), .024 * np.sin(t)) for t in np.arange(n) * 2 * np.pi / n]
    usa(m, m.tubo, c("capa"), P, .011, 6, fechado=True, lim=75)
    for s, comp_, alto in ((1, .150, .0), (-1, .115, -.030)):
        t = np.linspace(0, 1, 7)
        pts = [(s * .008 + s * .062 * k, .202 + alto * k + .012 * np.sin(k * 5), -.020 - comp_ * k * .62) for k in t]
        usa(m, fita, c("capa"), pts, [.022 + .016 * k for k in t], .0045, (0, 1, .15), lim=70)
        a = np.array(pts[-1]); d = a - np.array(pts[-2]); d /= np.linalg.norm(d)
        usa(m, fita, c("traje"), [tuple(a - d * .010), tuple(a + d * .008)], .0405, .0062, (0, 1, .15))


def l_espada(m, c):
    """Lâmina em lua crescente num cabo comprido."""
    ini = len(m.pecas)
    t = np.radians(np.linspace(-62, 128, 9))
    fora = [(.046 * np.cos(a) - .012, .098 + .046 * np.sin(a)) for a in t]
    dentro = [(.034 * np.cos(a) - .020, .096 + .040 * np.sin(a)) for a in t[1:-1]]
    usa(m, recorte, c(LAMINA), fora + dentro[::-1], .007, -.0035, .002, 1)
    usa(m, m.cilindro, c("#33284A"), .0052, .100, (0, -.035, 0), lados=6, ch=0)
    usa(m, m.cilindro, c("traje"), .0095, .010, (0, .055, 0), lados=8, ch=.002, seg=1)
    usa(m, bolha, c("#F6E3A1"), (.0075, .0075, .0075), (0, -.038, 0), 6, 4)
    move(m, ini, (-.074, .188, .031), (12, 0, 30))


LUMA = {"base": l_base, "pernas": l_pernas, "tronco": l_tronco, "braco_e": l_braco_e, "braco_d": l_braco_d, "cabeca": l_cabeca, "capa": l_capa, "espada": l_espada}
PERSONAGENS = {"figura": (MAROLA, ("#1FA9A6", "#FF6F59")), "figura2": (LUMA, ("#7A55D8", "#E0408F"))}


def inteira(m, partes, c, sem=()):
    for nome, f in partes.items():
        if nome not in sem:
            f(m, c)
