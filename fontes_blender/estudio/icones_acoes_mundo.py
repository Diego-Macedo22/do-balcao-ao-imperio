"""Ícones de ação de Cozinhas do Mundo (acao_espalhar, acao_enrolar...), na câmera, luz e adesivo de icones.py.
Usa os utensílios de assets/modelos/loja/lanchonete e a comida de pratos_mundo_b.py; o que só existe no ícone é feito aqui.
Uso (Blender como módulo): python fontes_blender/estudio/icones_acoes_mundo.py [ids...]"""
import os, sys
import bpy
import numpy as np
import icones
import icones_mundo_b          # desliga a compensação de luz e aponta pra pasta temporária
import icones_pratos
import pratos_mundo_b as b
from icones import S
from pratos_mundo_b import Junta, bola, bloco, comida, disco, fio, gira, giro, linear, mistura, redemoinho, suave, pi2, TOMATE

A = icones_pratos.A
L = "loja/lanchonete/"


def tubo(j, pts, r, cor, lados=8, afina=None):
    P, F = fio(pts, r, lados, 1, afina); j.poe(P, F, cor)


def chapa_disco():
    """Chapa redonda com a massa sendo espalhada em espiral."""
    m = comida("chapa_disco", alcance=.05)
    m.torno("atlas", [(0, 0), (.112, 0), (.120, .006), (.120, .014), (.115, .018), (.109, .014), (0, .014)], lados=44, cor="#4A474A", lim=50)
    P, F, C, _ = redemoinho(.186, .006, .182, "#FBE3A6", "#D9A850", 34, (1, .95, .84, .7, .55, .4, .25, .12), .30, 1, 9.0, 3, .0142, .05, .35)
    j = Junta(); j.poe(P, F, C); j.solta(m)
    m.exportar()


def esteira_rolo():
    """Esteira de bambu enrolando um rolo de sushi: a ponta do rolo aparece dos lados."""
    m = comida("esteira_rolo", alcance=.05)
    R, w, passo = .040, .190, .0080
    cz, cy = -.030, R + .004
    cam = [(z, .004, 0.0) for z in np.arange(.115, cz, -passo)]
    for a in np.arange(0, 4.35, passo / R):       # abraça o rolo por trás e volta por cima
        cam.append((cz - R * np.sin(a), cy - R * np.cos(a), a))
    for k, (z, y, a) in enumerate(cam):
        m.caixa("atlas", (w, .0066, passo * .86), (0, y, z), ch=.0020, seg=1, rot=(np.degrees(a), 0, 0), cor=["#E2B75C", "#D3A344", "#EBC878"][k * 7 % 3])
    for x in (-.060, 0, .060):                     # barbante
        m.tubo("atlas", [(x, y + .0040 * np.cos(a), z + .0040 * np.sin(a)) for z, y, a in cam], .0016, lados=4, cor="#FFF6E8")
    r = R - .0050
    m.cilindro("atlas", r, w + .056, (-(w + .056) / 2, cy, cz), eixo="x", lados=24, ch=.002, seg=1, cor="#22382E")
    for s in (-1, 1):
        x = s * (w + .056) / 2
        for q, c, e in ((r * .90, "#FBF3E2", .0008), (r * .46, "#F07A48", .0016), (r * .20, "#7FB24A", .0024)):
            m.cilindro("atlas", q, .003, (x + (e - .003 if s > 0 else -e), cy, cz), eixo="x", lados=20, ch=0, cor=c)
    m.exportar()


def bolinha():
    """Bolinha de massa, meio achatada dos lados pelo aperto."""
    m = comida("bolinha", alcance=.06)
    P, F = bola(.054, .052, .054, 24, 11); P = np.array(P)
    P[:, 0] *= 1 - .07 * np.exp(-(P[:, 1] / .03) ** 2)
    P[:, 1] = np.maximum(P[:, 1], -.050) + .050
    j = Junta(); j.poe(P, F, np.array([mistura("#D89A48", "#F8DDA2", suave(0, .09, p[1])) for p in P])); j.solta(m)
    b.brilho(m, b.pele(m), -.018, -.016, .0050, 2.2, -.6)
    m.exportar()


def macarrao_panela():
    """Água e um feixe de espaguete em pé, pra dentro da panela_funda (boca a .20, raio .17)."""
    m = comida("macarrao_panela", alcance=.06)
    m.torno("atlas", [(.167, .160), (.120, .163), (0, .163)], lados=30, cor="#CFE4E2", lim=80)
    r, j = np.random.default_rng(3), Junta()
    for k in range(30):
        a, q = k * 2.39996, np.sqrt((k + .5) / 30)
        p = np.array([.030 * q * np.cos(a) - .010, .150, .030 * q * np.sin(a)])
        v = np.array([.150 * q * np.cos(a), .235 * r.uniform(.92, 1.06), .110 * q * np.sin(a)])
        c = ["#F2C65A", "#E8B240", "#F8D87E"][k % 3]
        tubo(j, [p, p + v * .5, p + v * [1.04, 1, 1.04]], .0074, c, 6)
    for x, z, s in ((-.10, .06, .016), (.09, .08, .013), (-.05, .115, .012), (.115, -.01, .015), (.03, .125, .010), (-.125, -.01, .011)):       # fervura
        P, F = bola(s, s * .6, s, 10, 3); j.poe(P, F, "#F4FBF8", (x, .163, z))
    j.solta(m, lim=60)
    m.exportar()


def salto_wok():
    """Legumes, camarão e macarrão saltando por cima do wok (boca a .13, raio .18)."""
    m = comida("salto_wok", alcance=.05, chao=False)
    r, j = np.random.default_rng(5), Junta()
    d = b.Domo(.27, .045, .27, p=2.4, q=.6, seed=2, y0=.080)
    P, F = d.malha(20, (1, .85, .5)); j.poe(P, F, "#C98A2C")
    b.fios(j, d, 22, .085, .0075, ["#F0BE54", "#E2A438", "#F8D480"], r, 5, 1, .6, .95, 6, .012)
    j.solta(m, lim=70)
    def brocolis(j, p, R, s):
        P, F = fio([(0, -.9 * s, 0), (0, 0, 0)], .30 * s, 7, 1, None); j.poe(P, F, "#A9CC62", p, R)
        for x, y, z, q in ((0, .30, 0, .62), (.48, .10, .1, .46), (-.44, .12, .14, .48), (.05, .10, .46, .46), (-.02, .10, -.46, .46)):
            P, F = bola(q * s, q * s * .85, q * s, 9, 4); j.poe(P, F, np.array([mistura("#2C6E2A", "#5BAA3E", suave(-.4 * s, .5 * s, v[1])) for v in np.array(P)]), np.array(p) + R @ (np.array([x, y, z]) * s), R)
    j = Junta()
    brocolis(j, (-.110, .240, .010), giro(10, 0, 24), .036)
    brocolis(j, (.082, .315, .000), giro(-8, 40, -30), .034)
    b.camarao(j, (-.022, .335, .010), giro(62, -30, 0) @ giro(0, 40, 0), 3.0, "#F0703A", "#FBC4A0", "#D8431C")
    b.camarao(j, (.125, .185, .050), giro(50, 60, 10), 2.5, "#F0703A", "#FBC4A0", "#D8431C")
    for x, y, z, R in ((.028, .235, .050, giro(60, 0, 20)), (-.150, .170, .030, giro(50, 0, 40)), (-.095, .335, -.02, giro(70, 0, -20))):
        b.fatia(j, b.roda(.030, .030, 14), .012, [(1, "#F08A28", 0), (.55, "#F8AC54", 0)], "#E0660E", (x, y, z), R)
    for x, y, z, g in ((-.040, .215, .060, 30), (.150, .275, -.01, -40), (.030, .385, 0, 60)):
        P, F = bloco(.042, .012, .024, .004); j.poe(P, F, "#D8301E", (x, y, z), giro(50, 0, g))
    j.solta(m, lim=55)
    m.exportar()


def ninho_garfo():
    """Ninho de espaguete enrolado nos dentes do garfo_massa (eixo em X, dentes em −X)."""
    m = comida("ninho_garfo", alcance=.03, chao=False)
    r, j = np.random.default_rng(2), Junta()
    n = 13
    for k in range(n):
        u = 2 * (k + .5) / n - 1
        q = .044 * np.sqrt(max(1 - u * u, 0)) ** .7
        f, tomba = r.uniform(0, 6.28), r.uniform(-.22, .22)
        for casca in (1.0, .62):
            pts = [(-.098 + .043 * u + tomba * q * casca * np.cos(a + f), .015 + q * casca * np.cos(a), q * casca * np.sin(a)) for a in np.linspace(0, 6.6, 20) + f]
            tubo(j, pts, .0060, ["#F2C45A", "#E6AE3E", "#F9D884"][k % 3], 6, .6)
    for s, g in ((1, .4), (-1, 2.6)):              # fios soltos pendurados
        tubo(j, [(-.120, .015 + .030 * np.cos(g), .030 * np.sin(g)), (-.150, .015 + .024 * s, .024), (-.178, .015 + .018 * s, .010 * s), (-.200, .015 + .026 * s, .016 * s)], .0056, "#F2C45A", 6, .6)
    j.solta(m, lim=70)
    m.exportar()


def queijo_ralador():
    """Cunha de queijo raspando o ralador (mesma origem dele: face em +Y, cabo em +Z)."""
    m = comida("queijo_ralador", alcance=.05, chao=False)
    y, h = .026, .050
    c = [(-.040, -.074), (.040, -.074), (.034, .004), (-.034, .004)]
    P = [(x, y, z) for x, z in c] + [(x * .92, y + h, z * .92 - .002) for x, z in c]
    m.malha("atlas", *b.convexo(P, [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]), ch=.006, seg=2, lim=50,
            cor="#F6C23C")
    arv, j = b.pele(m), Junta()
    for k, (x, z, s) in enumerate(((-.016, -.050, .0090), (.016, -.028, .0100), (-.014, -.016, .0070), (.020, -.058, .0060))):
        b.mancha(j, arv, x, z, s, "#C98A18", "#DDA028", k, n=12, sobe=.0006)
    for k, (x, yy, s) in enumerate(((-.014, .054, .0080), (.014, .044, .0065))):
        b.mancha(j, arv, x, yy, s, "#C98A18", "#DDA028", k + 5, "z", 1, n=12, sobe=.0006)
    j.solta(m, lim=80, faz_sombra=False)
    m.exportar()


def lascas():
    m = comida("lascas", alcance=.03)
    r = np.random.default_rng(5)
    d = b.Domo(.150, .034, .100, p=2, q=.7, seed=7)
    j = Junta(); j.poe(*d.malha(16, (1, .85, .5)), "#D89A2C"); j.solta(m)
    j = Junta(); b.fios(j, d, 34, .050, .0060, ["#F6C84C", "#EDB83A", "#FBDC84"], r, 4, .8, .4, 1.0, 4, .008); j.solta(m, lim=55)
    m.exportar()


def fogo_macarico():
    """Jato do maçarico: azul no bico, laranja e amarelo pra fora (sai em −Z)."""
    m = comida("fogo_macarico", alcance=.01, sombra=0, chao=False)
    eixo, y, z = giro(-90 - 0, 0, 0), BICO[1], BICO[2]
    def cone(perfil, cor, dx=0.0, dy=0.0):
        P, F = gira(perfil, 16); j = Junta(); j.poe(P, F, cor, (BICO[0] + dx, y + dy, z), eixo); j.solta(m)
    cone([(0, 0), (.012, .002), (.023, .022), (.027, .044), (.021, .070), (.010, .096), (0, .116)], "#F0602A")
    cone([(0, .001), (.0125, .004), (.0205, .024), (.0195, .044), (.010, .070), (0, .088)], "#F8BC38", -.0105, .0075)
    cone([(0, .002), (.0125, .005), (.0150, .018), (.0105, .034), (0, .050)], "#8AD6EE", -.0185, .0125)
    m.exportar()


def disco_dobrando():
    """Disco de massa com metade já levantada."""
    m = comida("disco_dobrando", alcance=.06)
    R, rb, a0 = .110, .016, np.radians(118)
    vs = np.array([-.995, -.93, -.75, -.5, -.25, -.08, 0, .08, .16, .24, .34, .55, .78, .93, .995])
    def fn(u, v):
        w = vs[int(round(v * 14))]
        x = R * np.sin((2 * u - 1) * np.pi / 2) * np.sqrt(1 - w * w)
        l = w * R
        if l <= 0:
            return (x, .007 + .0015 * np.sin(x * 60), -l)
        a = min(l / rb, a0); resto = max(l - rb * a0, 0)
        return (x, .007 + rb * (1 - np.cos(a)) + resto * np.sin(a0), -(rb * np.sin(a) + resto * np.cos(a0)))
    p = m.grade("atlas", lambda u, v: fn(u, v), 18, 14, esp=.007, lim=70)
    nb = 19 * 15
    def cor(P):
        C = mistura("#E9AE4E", "#F8D691", .5 + .5 * b.ruido(P[:, 0], P[:, 2] + P[:, 1], .4)); C[nb:] = linear("#D98E32"); return C
    p["cor"] = cor
    arv, j = b.pele(m), Junta()
    for k, (x, z, s) in enumerate(((-.050, .030, .011), (.010, .060, .012), (.050, .026, .010), (-.012, .024, .008), (-.044, .072, .008))):
        b.mancha(j, arv, x, z, s, "#B4661E", "#D48E3A", k, n=11, sobe=.0009)
    j.solta(m, faz_sombra=False)
    j, r = Junta(), np.random.default_rng(1)       # recheio na metade de baixo
    for k in range(9):
        a = np.pi * (k + .5) / 9
        q = .050 + .022 * (k % 2)
        P, F = bola(.0135, .0105, .0125, 9, 4); j.poe(P, F, ["#D8301E", "#F6EEDC", "#D8301E"][k % 3], (q * 1.15 * np.cos(a), .014, .012 + q * .85 * np.sin(a)), giro(0, k * 50, 0))
    j.solta(m)
    m.exportar()


def pitanga():
    """Creme em estrela saindo do bico."""
    m = comida("pitanga", alcance=.05)
    j = Junta()
    n, volta = 14, 3.1
    pts, rs = [], []
    ts = np.linspace(0, 1, 46)
    for t in ts:
        a, q = t * volta * pi2 + 1.0, .062 * (1 - t) ** .75
        pts.append(np.array([q * np.cos(a), .018 + .080 * t ** 1.15, q * np.sin(a)])); rs.append(.0205 * (1 - .55 * t) * (.30 + .70 * min(1, t / .05) ** .6))
    P, C = [], []
    for i, (p, q) in enumerate(zip(pts, rs)):
        T = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]; T /= np.linalg.norm(T)
        B = np.cross(T, [0, 1.0, 0]); B /= np.linalg.norm(B); N = np.cross(B, T)
        for k in range(12):
            e = q * (1.0 if k % 2 == 0 else .74); a = k * pi2 / 12 + i * .09
            P.append(p + e * (np.cos(a) * N + np.sin(a) * B)); C.append(linear("#F6A23C" if k % 2 == 0 else "#C46A18"))
    P = np.array(P); P[:, 1] = np.maximum(P[:, 1], 0)
    F = [(k * 12 + i, k * 12 + (i + 1) % 12, (k + 1) * 12 + (i + 1) % 12, (k + 1) * 12 + i) for k in range(len(pts) - 1) for i in range(12)] + [tuple(range(12))[::-1], tuple(range(len(P) - 12, len(P)))]
    P, F = b.por_fora(P, F); j.poe(P, F, np.array(C)); j.solta(m, lim=65)
    m.exportar()


def tres_camadas():
    """Biscoito, creme e cacau, com um vão entre elas pra contar três."""
    m = comida("tres_camadas", alcance=.05, sombra=.6)
    sup = lambda c: np.sign(c) * abs(c) ** (2 / 5.0)
    for y, w, d, h, c1, c2, am in ((0, .150, .110, .030, "#E2A04A", "#B06A24", .0012), (.040, .142, .103, .030, "#FFF6E4", "#E8D3A4", .0026), (.080, .134, .096, .026, "#6E3A1E", "#40200F", .0010)):
        forma = lambda t: (w / 2 * sup(np.cos(t)), d / 2 * sup(np.sin(t)))
        alt = lambda x, z, q: (h + am * np.sin(x * 120 + z * 50) * suave(1, .9, q)) * (1 if q < .99 else .92)
        P, F, C = disco(forma, alt, lambda x, z, q, yy: mistura(c1, c2, .22 + .2 * np.sin(x * 120 + z * 50)), c2 if am != .0026 else "#F4E4BE", 48, (.955, .86, .66, .4), .955)
        j = Junta(); j.poe(P, F, C, (0, y, 0)); j.solta(m, lim=60)
    m.exportar()


def fio_mel():
    """Fio de mel caindo do pegador e enrolando em espiral em cima de uma panqueca."""
    m = comida("fio_mel", alcance=.05)
    forma = lambda t: (.105 * np.cos(t), .100 * np.sin(t))
    P, F, C = disco(forma, lambda x, z, q: .030 - .004 * (q > .9), lambda x, z, q, y: mistura("#F4CE88", "#D9963E", suave(.70, .97, q)), "#EFC67A", 40, (.95, .86, .6, .3), .94)
    j = Junta(); j.poe(P, F, C); j.solta(m, lim=70)
    mel = lambda t: mistura("#D9780A", "#F9B42A", t)
    a = np.linspace(0, 3.2 * pi2, 74); q = .082 * (1 - a / a[-1]) ** .9
    esp = [(k * np.cos(t + 1.2), .036 + .030 * (1 - k / .082) ** 3, k * np.sin(t + 1.2)) for k, t in zip(q, a)]
    P, F = fio(esp, .0092, 8, .9, .8); j = Junta(); j.poe(P, F, np.array([mel(suave(.028, .046, p[1])) for p in P]))
    P, F = fio([esp[-1], (.002, .100, 0), (.004, .150, 0), (.006, .190, 0), (.008, .215, 0)], [.0110, .0068, .0072, .0095, .0140], 8, 1, None)
    j.poe(P, F, "#F6A81E"); j.solta(m)
    # pegador de mel: gomos de madeira e cabo, inclinado
    R, o = giro(0, 0, -58), np.array([.010, .232, 0])
    pf = [(0, -.040)]
    for k in range(5):
        y, q = -.036 + k * .0165, .0265 * np.sqrt(1 - ((k - 2) / 3.2) ** 2)
        pf += [(q * .72, y), (q, y + .003), (q, y + .0095), (q * .72, y + .0125)]
    pf += [(.0080, .048), (.0070, .110), (.0085, .150), (.0060, .158), (0, .160)]
    P, F = gira(pf, 16); C = np.array([linear("#F2A018") if p[1] < .030 and np.hypot(p[0], p[2]) < .021 else linear("#C98240") for p in P])
    j = Junta(); j.poe(P, F, C, o, R); j.solta(m, lim=50)
    m.exportar()


BICO = (0, .150, -.066)          # ponta do bico em macarico.glb
FEITOS = [chapa_disco, esteira_rolo, bolinha, macarrao_panela, salto_wok, ninho_garfo, queijo_ralador, lascas, fogo_macarico, disco_dobrando, pitanga, tres_camadas, fio_mel,
          b.tigela_rosca] + [f for f in b.TODOS if f.__name__ == "coxinha_casa_cru"]
G = (20, -52, 0)                  # garfo em pé, dentes pra baixo
ACOES = {       # posições na régua do Blender (x, −z, y)
    "acao_espalhar": [(A + "chapa_disco.glb", (0, 0, 0), (0, 0, 0), 1), (L + "rodinho_crepe.glb", (.036, -.050, .042), (-18, 0, 36), 1.62)],
    "acao_enrolar": [(A + "esteira_rolo.glb", (0, 0, 0), (0, 0, 24), 1)],
    "acao_moldar": [(A + "bolinha.glb", (0, 0, 0), (0, 0, 0), 1), (S + "seta_dir", (-.112, -.010, .050), (0, 0, 0), .044), (S + "seta_esq", (.112, -.010, .050), (0, 0, 0), .044)],
    "acao_empanar": [(A + "tigela_rosca.glb", (0, 0, 0), (0, 0, 0), 1), (A + "coxinha_casa_cru.glb", (.004, -.004, .030), (12, 14, 0), 1.35)],
    "acao_cozer": [(L + "panela_funda.glb", (0, 0, 0), (0, 0, 0), 1), (A + "macarrao_panela.glb", (0, 0, 0), (0, 0, 0), 1)],
    "acao_wok": [(L + "wok.glb", (0, 0, 0), (0, 0, 55), 1), (A + "salto_wok.glb", (0, 0, 0), (0, 0, 0), 1)],
    "acao_garfo": [(L + "garfo_massa.glb", (0, 0, 0), G, 1), (A + "ninho_garfo.glb", (0, 0, 0), G, 1)],
    "acao_ralar": [(L + "ralador.glb", (0, 0, .085), (42, 0, -28), 1.0), (A + "queijo_ralador.glb", (0, 0, .085), (42, 0, -28), 1.0), (A + "lascas.glb", (.030, -.105, -.030), (0, 0, 0), .8)],
    "acao_macarico": [(L + "macarico.glb", (0, 0, 0), (0, 0, 62), 1), (A + "fogo_macarico.glb", (0, 0, 0), (0, 0, 62), 1)],
    "acao_dobrar": [(A + "disco_dobrando.glb", (0, 0, 0), (0, 0, 62), 1), (S + "volta", (.000, .010, .170), (0, 0, 0), .078)],
    "acao_espremer": [(A + "pitanga.glb", (0, 0, 0), (0, 0, 0), 1), (L + "saco_confeitar.glb", (.004, 0, .092), (0, 24, 0), 1.0)],
    "acao_camadas": [(A + "tres_camadas.glb", (0, 0, 0), (0, 0, 22), 1)],
    "acao_regar": [(A + "fio_mel.glb", (0, 0, 0), (0, 0, 0), 1)],
}


if __name__ == "__main__":
    icones.AO_IMPORTAR.append(icones_pratos.cor_do_estudio)
    ids = sys.argv[1:] or list(ACOES)
    usados = {os.path.basename(p[0])[:-4] for n in ids for p in ACOES[n]}
    for f in FEITOS:
        if f.__name__ in usados:
            f()
    for n in ids:
        icones.render(n, ACOES[n], os.path.join(icones.RAIZ, "assets/ui/icones", n + ".png"))
