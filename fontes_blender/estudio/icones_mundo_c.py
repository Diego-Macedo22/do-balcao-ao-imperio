"""Ícones de Cozinhas do Mundo, lote C: ingredientes, duas ações (acao_pregas, acao_abafar) e os 7 selos novos do passaporte.
Usa os modelos de pratos_mundo_c.py na câmera, luz e adesivo de icones.py.
Uso (Blender como módulo): python fontes_blender/estudio/icones_mundo_c.py [i/n | ids... | selo_peru ...]"""
import os, sys, tempfile
import numpy as np
import icones
import icones_pratos
import pratos_mundo_a as mundo
import pratos_mundo_b as b
import pratos_mundo_c as c
import selos_e_varal as selos
from base import Modelo, giro, linear
from icones import u, INCL, DE_PE
from icones_mundo_b import tres          # também desliga a compensação de luz e aponta pra pasta temporária
from pratos import Junta, bola, suave
from pratos_mundo_c import mistura, roda, fio, pi2

A = icones_pratos.A
P, L = "produtos/lanchonete/", "loja/lanchonete/"
RAIZ = os.path.join(icones.RAIZ, "assets/ui/icones")


# --- apoios que só existem no ícone --------------------------------------------------------------
def caldo_claro():
    """Caldo do pho: dourado e limpo, com anis-estrelado e cebolinha (dentro da tigela_sopa)."""
    m = Modelo("caldo_claro", A + "caldo_claro.glb", {"caldo": ("#E9B964", 0.0, .10, None), "gota": ("#F8DC9C", 0.0, .1, None)}, sombra=.3, alcance=.03, chao=False)
    m.torno("caldo", [(.0885, .0590), (.080, .0600), (0, .0600)], lados=34, lim=60)
    for i in range(11):
        a, q = i * 2.39996 + .5, .068 * np.sqrt((i + .5) / 11); e = (.0080, .0050, .0065, .0042)[i % 4]
        m.torno("gota", [(e, .0601), (e * .8, .0605), (0, .0606)], (q * np.cos(a), 0, q * np.sin(a)), lados=14, lim=180, faz_sombra=False)
    m.exportar()


def anis():
    m = c.comida("anis", alcance=.01, sombra=.4)
    j = Junta()
    for x, z, g, s in ((-.030, .016, 10, 1), (.034, -.018, 30, .8)):
        for k in range(8):
            R = giro(0, g + k * 45, 0)
            Q, F = bola(.0100 * s, .0034 * s, .0040 * s, 8, 3); Q = np.array(Q); Q[:, 2] *= 1 - .5 * suave(0, .010 * s, Q[:, 0])
            j.poe(Q, F, np.array([mistura("#5A2A10", "#A8602A", suave(0, .0034 * s, p[1])) for p in Q]), np.array([x, 0, z]) + R @ [.0115 * s, .002, 0], R)
        j.poe(*bola(.0035 * s, .0040 * s, .0035 * s, 8, 3), "#7A3E18", (x, .002, z))
    for k in range(9):
        t, q = k * 2.4 + 1.1, .052 * np.sqrt((k + .5) / 9)
        mundo._argola(j, (q * np.cos(t) + .008, 0, q * np.sin(t) + .008), giro(8, k * 40, 6), .0068, .0042, ("#3E8A2C", "#6CB044")[k % 2], nl=10)
    j.solta(m, lim=60); m.exportar()


def macarrao_pho():
    """Fitas de arroz aparecendo em cima do caldo."""
    m = c.comida("macarrao_pho", .3, alcance=.01, sombra=.35, chao=False)
    d = c.Domo(.150, .012, .150, p=2.4, q=.7, seed=2, irreg=0)
    j = Junta(); c.fitas(j, d, ("#F6EDD6", "#D9CBA4", "#FFFBEE"), 11, .0080, 3, .7, 14); j.solta(m, lim=80); m.exportar()


def calda():
    """Xarope escorrendo por cima da pilha de panquecas, com a manteiga."""
    m = c.comida("calda", .14, alcance=.02, sombra=.3, chao=False)
    j = Junta()
    r_ = lambda t: .043 * (1 + .10 * np.sin(3 * t + 1) + .07 * np.sin(5 * t))
    Q, F, C = c.disco(lambda t: (r_(t) * np.cos(t), r_(t) * np.sin(t)), lambda x, z, q: .0050 * (1 - .45 * suave(.8, 1, q)), lambda x, z, q, y: mistura("#7A2E08", "#B4561A", suave(.9, .3, q)), "#7A2E08", 36, (.94, .8, .5), 1.0)
    j.poe(Q, F, C, (0, .0470, 0))
    for t, desce in ((95, .034), (62, .020), (128, .024), (20, .028), (160, .016)):          # escorridos
        t = np.radians(t); u_ = lambda q, y: (q * np.cos(t), y, q * np.sin(t))
        Q, F = fio([u_(.030, .0490), u_(.052, .0492), u_(.0635, .0462), u_(.0672, .0400), u_(.0675, .0440 - desce), u_(.0672, .0410 - desce)], [.0085, .0085, .0080, .0070, .0068, .0088], 9, 1, .8)
        j.poe(Q, F, np.array([mistura("#8A360A", "#C4661E", suave(.01, .054, p[1])) for p in Q]))
    j.solta(m, lim=80)
    m.caixa("atlas", (.028, .013, .026), base=(.004, .0505, -.004), ch=.003, seg=2, rot=(0, 24, 0), cor="#FFE08A")
    m.exportar()


def mao():
    """Dedos beliscando a crista do jiaozi: indicador atrás, polegar na frente; punho de dólmã."""
    m = Modelo("mao", A + "mao.glb", None, sombra=.45, alcance=.03, chao=False)
    pele, claro = "#C9824E", "#E8A772"
    j = Junta()
    def dedo(pts, rs):
        Q = np.array(pts, float); n = 14; s = np.linspace(0, len(Q) - 1, n)
        def cr(k):               # curva macia pelos nós
            i = min(int(k), len(Q) - 2); f = k - i; q = [Q[max(i - 1, 0)], Q[i], Q[i + 1], Q[min(i + 2, len(Q) - 1)]]
            return .5 * (2 * q[1] + (q[2] - q[0]) * f + (2 * q[0] - 5 * q[1] + 4 * q[2] - q[3]) * f * f + (3 * q[1] - q[0] - 3 * q[2] + q[3]) * f ** 3)
        C = [cr(k) for k in s]; R = np.interp(s, range(len(Q)), rs)
        T = C[-1] - C[-2]; T /= np.linalg.norm(T); fim = R[-1]
        C += [C[-1] + T * fim * a for a in (.45, .78, .96)]; R = list(R) + [fim * a for a in (.90, .62, .25)]      # ponta redonda
        V, F = fio(C, R, 14, 1, None); j.poe(V, F, np.array([mistura(pele, claro, suave(-.6, 1, a)) for a in np.tile(np.cos(np.arange(14) * pi2 / 14), len(C))]))
        return C, T
    dedo([(.066, .088, -.018), (.044, .087, -.020), (.022, .066, -.018), (.0140, .0420, -.0135)], [.0125, .0110, .0100, .0088])
    dedo([(.074, .074, .004), (.050, .062, .012), (.0300, .0470, .0130), (.0175, .0360, .0080)], [.0140, .0118, .0112, .0100])
    for k, (x, y, z) in enumerate(((.052, .096, -.004), (.056, .088, .008), (.062, .078, .017))):         # os outros três, recolhidos
        Q, F = bola(.0165, .0115, .0110, 14, 7); j.poe(Q, F, np.array([mistura(pele, claro, suave(-.008, .010, p[1])) for p in Q]), (x, y, z), giro(0, 0, 30))
    Q, F = bola(.0270, .0230, .0230, 18, 9); j.poe(Q, F, np.array([mistura(pele, claro, suave(-.02, .02, p[1])) for p in Q]), (.076, .092, -.002), giro(0, 0, 35))
    # unha do polegar, virada pra frente
    U = roda(.0052, .0066, 14); o, n = np.array([.0215, .0405, .0208]), np.array([-.10, .35, 1.0])
    j.poe([o] + [o + R_ for R_ in (np.array([[x, 0, z] for x, z in U]) @ c.alinha(n, 0).T)], [(0, 1 + (i + 1) % 14, 1 + i) for i in range(14)], "#F6CDA8", dois_lados=True)
    j.solta(m)
    R = giro(0, 0, -52); o = np.array([.090, .104, -.002])            # punho
    for r0, r1, y0, y1, cor in ((.0265, .0275, 0, .011, "#E4572E"), (.0285, .0320, .010, .046, "#FFF8EC")):
        Q, F = b.gira([(0, y0), (r0 * .94, y0), (r0, y0 + .002), (r1, y1 - .002), (r1 * .95, y1), (0, y1)], 26)
        jj = Junta(); jj.poe(Q, F, cor, o, R); jj.solta(m, lim=50)
    m.exportar()


def vapor():
    """Três fiapos de vapor subindo por cima da tampa."""
    m = Modelo("vapor", A + "vapor.glb", {"vapor": ("#EAF4F6", 0.0, .7, None)}, sombra=.25, alcance=.03, chao=False)
    for x, y0, h, s, f in ((-.085, .150, .115, 1.0, 0), (.0, .175, .150, 1.15, .5), (.085, .150, .115, 1.0, 1.0)):
        t = np.linspace(0, 1, 18)
        pts = [(x + .017 * s * np.sin(k * 6.0 + f), y0 + h * k, 0) for k in t]
        m.tubo("vapor", pts, [max(.0125 * s * np.sin(np.pi * min(k * .82 + .12, 1)) ** .6, .002) for k in t], lados=10)
    m.exportar()


def rolo_massa():
    """Rolo de abrir massa, deitado em X."""
    m = c.comida("rolo_massa", .45, alcance=.02, sombra=.45)
    pf = [(0, -.098), (.0070, -.096), (.0085, -.086), (.0062, -.066), (.0062, -.060), (.0160, -.058), (.0178, -.054), (.0178, .054), (.0160, .058), (.0062, .060), (.0062, .066), (.0085, .086), (.0070, .096), (0, .098)]
    Q, F = b.gira(pf, 20); Q, F = b.por_fora(Q, F)
    j = Junta(); j.poe(Q, F, np.array([linear("#B5642C" if abs(p[1]) > .059 else "#E0A868") for p in Q]), (0, .0178, 0), giro(0, 0, 90)); j.solta(m, lim=50)
    m.exportar()


APOIOS = [b.manteiga_cubo, rolo_massa, caldo_claro, anis, macarrao_pho, calda, mao, vapor]
PHO = [(P + "tigela_sopa.glb", (0, 0, 0), (0, 0, 0), 1), (A + "caldo_claro.glb", (0, 0, 0), (0, 0, 0), 1)]
E = A + "espetinho_%s.glb"
# posições na régua do Blender (x, −z, y)
ICONES = {
    "peixe_branco": u(A + "peixe_branco_bloco.glb", (14, 0, 30)), "cebola_roxa": u(A + "cebola_roxa_monte.glb", (8, 0, 0)), "batata_doce": u(A + "batata_doce_rodelas.glb", (22, 0, 0)),
    "choclo": u(A + "choclo_monte.glb"), "macarrao_arroz": u(A + "macarrao_arroz_ninho.glb", (10, 0, 0)), "tamarindo": u(A + "tamarindo_potinho.glb"), "amendoim": u(A + "amendoim_potinho.glb"),
    "manteiga": u(A + "manteiga_cubo.glb", (18, 0, 32)),
    "massa_panqueca": u(A + "massa_panqueca_tigela.glb"), "xarope_bordo": u(A + "xarope_bordo_garrafa.glb", (0, 0, 14)), "carne_fina": u(A + "carne_fina_crua.glb", (24, 0, 8)),
    "caldo_pho": PHO + [(A + "anis.glb", (0, 0, .0600), (0, 0, 0), 1)], "ervas_pho": u(A + "ervas_pho_monte.glb"),
    "espetinho": [(E % "cru", (-.004, .020, 0), (0, 0, 36), 1), (E % "cru", (.004, -.020, .004), (0, 0, 36), 1)], "tzatziki": u(A + "tzatziki_potinho.glb"), "oregano_grego": u(A + "oregano_potinho.glb"),
    "massa_empanada": [(A + "empanada_disco.glb", (0, .004, 0), (0, 0, 0), 1), (A + "empanada_disco.glb", (.004, 0, .0062), (0, 0, 70), 1), (A + "rolo_massa.glb", (.010, .006, .0122), (0, 0, 32), 1)],
    "carne_empanada": u(A + "recheio_empanada_monte.glb", (8, 0, 0)), "chimichurri": u(A + "chimichurri_potinho.glb"),
    "massa_jiaozi": [(A + "jiaozi_disco.glb", (-.030, .012, 0), (14, 0, 0), 1), (A + "jiaozi_disco.glb", (.004, .002, .004), (18, -5, 0), 1), (A + "jiaozi_disco.glb", (.036, -.012, .010), (22, -7, 0), 1)],
    "carne_jiaozi": u(A + "recheio_jiaozi_monte.glb", (8, 0, 0)), "banana_terra": u(A + "banana_terra_monte.glb", (10, 0, 0)),
}
ACOES = {
    "acao_pregas": [(A + "jiaozi_cru.glb", (-.006, 0, 0), (0, 0, 0), 1.25), (A + "mao.glb", (.0, .0, .0065), (0, 0, 0), 1)],
    "acao_abafar": [(L + "frigideira_grande.glb", (0, 0, 0), (0, 0, 40), 1), (A + "jiaozi_pronto.glb", (-.055, .02, .014), (0, 0, 10), 1.15), (A + "jiaozi_pronto.glb", (.050, -.035, .014), (0, 0, -14), 1.15),
                    (A + "tampa_panela.glb", (0, 0, .050), (0, 0, 0), 1.16), (A + "vapor.glb", (0, 0, .012), (0, 0, 0), 1)],
}
# --- selos ------------------------------------------------------------------------------------------
PRATOS = {
    "ceviche": [(A + "ceviche_base.glb", (0, 0, 0), (0, 0, 0), 1), (A + "cebola_roxa_monte.glb", (.004, .006, .0290), (0, 0, 20), .72)],
    "padthai": u(A + "padthai_monte.glb", (8, 0, 0)),
    "panquecas": [(A + "panqueca_pronto.glb", (.003, 0, 0), (0, 0, 0), 1), (A + "panqueca_pronto.glb", (-.003, .002, .0158), (0, 0, 70), 1), (A + "panqueca_pronto.glb", (.001, 0, .0316), (0, 0, 150), 1), (A + "calda.glb", (0, 0, 0), (0, 0, 0), 1)],
    "pho": PHO + [(A + "macarrao_pho.glb", (0, 0, .0600), (0, 0, 0), .90), (A + "carne_fina_cozida.glb", (-.018, -.020, .0705), (10, 0, 14), 1.22), (A + "ervas_pho_monte.glb", (.026, .030, .0670), (0, 0, 0), 1.25)],
    "espetinhos": [(E % "pronto", (-.004, .021, 0), (0, 0, 34), 1), (E % "pronto", (.004, -.021, .004), (0, 0, 34), 1)],
    "empanada": u(A + "empanada_pronto.glb", (22, 0, 6)), "jollof": u(A + "jollof_monte.glb", (6, 0, 0)),
}
# cozinha: (cor 1, cor 2, recorte, enfeite, prato, largura do prato)
SELOS = {
    "peru": ("#8C1D3F", "#CBD64A", "degraus", "chacana", "ceviche", 172), "tailandia": ("#43308F", "#F4BE3E", "ogiva", "chama", "padthai", 172),
    "eua": ("#D2322F", "#CFE4F3", "mordida", "estrela", "panquecas", 166), "vietna": ("#93D3B9", "#8A3320", "folhas", "folha", "pho", 162),
    "grecia": ("#1794CC", "#FBF7EA", "grega", "gancho", "espetinhos", 178), "argentina": ("#7CC4EC", "#F5AF1E", "repulgue", "losango", "empanada", 178),
    "africa_ocidental": ("#3A2017", "#F28C13", "kente", "ampulheta", "jollof", 166),
}


def recorte(tipo, n=360, velho=selos.borda):
    t = np.linspace(0, 2 * np.pi, n, endpoint=False)
    s = lambda k: np.abs(np.sin(k * t / 2))
    d = lambda k: np.abs(((t * k / (2 * np.pi)) % 1) * 2 - 1)
    v = lambda k: (t * k / (2 * np.pi)) % 1
    pula = lambda x, a: suave(a - .05, a + .05, x)
    f = {"degraus": lambda: .85 + .075 * pula(d(12), .34) + .075 * pula(d(12), .70),        # degraus andinos
         "ogiva": lambda: .82 + .18 * d(10) ** .62,                                          # telhado de templo
         "mordida": lambda: 1 - .13 * s(12) ** .8,                                           # tampinha de garrafa
         "folhas": lambda: .84 + .10 * s(8) ** .7 + .06 * s(24) ** .7,
         "grega": lambda: .885 + .115 * pula(d(16), .50),                                    # meandro
         "repulgue": lambda: .87 + .13 * np.sin(np.pi * v(18) ** .45),                       # trança da empanada
         "kente": lambda: .84 + .16 * np.clip(d(12) * 2.6 - .8, 0, 1) * np.where(((t * 12 / (2 * np.pi) + .5) // 1) % 2 == 0, 1, .45)}
    if tipo not in f:
        return velho(tipo)
    return [(q * np.cos(a), q * np.sin(a)) for q, a in zip(f[tipo](), t)]


selos.borda = recorte
selos.SELOS.update(SELOS)
selos.ENFEITE.update(
    chacana=[(-.4, -1.1), (.4, -1.1), (.4, -.4), (1.1, -.4), (1.1, .4), (.4, .4), (.4, 1.1), (-.4, 1.1), (-.4, .4), (-1.1, .4), (-1.1, -.4), (-.4, -.4)],
    estrela=[((1.35 if k % 2 == 0 else .58) * np.cos(k * np.pi / 5), (1.35 if k % 2 == 0 else .58) * np.sin(k * np.pi / 5)) for k in range(10)],
    folha=[(1.5, 0), (.7, .55), (-.4, .65), (-1.3, 0), (-.4, -.65), (.7, -.55)],
    gancho=[(-1.0, -1.35), (1.0, -1.35), (1.0, 1.35), (-1.0, 1.35), (-1.0, -.25), (.2, -.25), (.2, .45), (-.3, .45), (-.3, .75), (.45, .75), (.45, -.75), (-1.0, -.75)],
    ampulheta=[(-1.2, -1.0), (0, -.3), (1.2, -1.0), (1.2, 1.0), (0, .3), (-1.2, 1.0)])
selos.ENFEITE.update({n: [(x * k, y * k) for x, y in selos.ENFEITE[n]] for n, k in (("chacana", .80), ("estrela", .60), ("folha", .74), ("gancho", .62), ("ampulheta", .72))})
selos.ENFEITE["chama"] = [(1.15, 0), (.3, .55), (-.45, .6), (-.8, 0), (-.45, -.6), (.3, -.55)]
selos.QTD.update(chama=20, chacana=16, estrela=10, folha=16, gancho=16, ampulheta=16)


def faz(nome):
    if nome.startswith("selo_"):
        tmp, prato = tempfile.gettempdir(), SELOS[nome[5:]][4]
        icones.render("prato_" + prato, PRATOS[prato], os.path.join(tmp, f"prato_{prato}.png"))
        velho = icones.sinal
        try:
            selos.selo(nome[5:], tmp)
        finally:
            icones.sinal = velho
    elif nome in ACOES:
        icones.render(nome, ACOES[nome], os.path.join(RAIZ, nome + ".png"))
    else:
        icones.render(nome, ICONES[nome], os.path.join(RAIZ, "ingredientes", nome + ".png"))


if __name__ == "__main__":
    icones.AO_IMPORTAR.append(icones_pratos.cor_do_estudio)
    args, ids = sys.argv[1:], [*ICONES, *ACOES, *("selo_" + n for n in SELOS)]
    if args and "/" in args[0]:
        i, n = map(int, args[0].split("/")); ids = ids[i::n]
    elif args:
        ids = args
    pecas = lambda n: PRATOS[SELOS[n[5:]][4]] if n.startswith("selo_") else {**ICONES, **ACOES}[n]
    usados = {os.path.basename(p[0])[:-4] for n in ids for p in pecas(n)}
    for f in c.TODOS + APOIOS:
        if f.__name__ in usados:
            f()
    for n in ids:
        try:
            faz(n)
        except Exception as e:
            import traceback; traceback.print_exc(); print("FALHOU", n, repr(e)[:200], file=sys.stderr)
