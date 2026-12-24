"""Cozinhas do Mundo, lote C (GASTRONOMIA.md): Peru, Tailândia, EUA, Vietnã, Grécia, Argentina, China e África Ocidental.
Mesmas regras de pratos.py: um material só (`_atlas`), cor por vértice, pivô no centro da base, frente em +Z.
Meia-lua (empanada, jiaozi): a dobra reta fica em −Z e a borda curva em +Z, comprimento em X.
Uso (Blender como módulo): python fontes_blender/estudio/pratos_mundo_c.py [i/n | cozinha | ids...]
Os ícones destes modelos saem de icones_mundo_c.py."""
import sys
import numpy as np
import pratos_mundo_a as a
import pratos_mundo_b as b
from base import linear, giro, Modelo
from pratos import suave, Junta, bola, alinha, Domo, ajusta, LOUCA, LOUCA_DENTRO, TOMATE
from pratos_mundo_a import tira, casca, caminho, risco
from pratos_mundo_b import (bloco, gira, fio, disco, redemoinho, pele, pousa, mancha, brilho, salpica, altura, fatia, roda, ruido, pote_molho, potinho,
                            no_cilindro, garrafinha, CARVAO, PETROLEO, MOSTARDA, SALVIA, pi2)

LOJA = "assets/modelos/loja/lanchonete/"


def mistura(x, y, t):
    """mistura() de pratos.py que também aceita cor já em linear."""
    x, y = (linear(c) if isinstance(c, str) else np.asarray(c, float) for c in (x, y))
    t = np.asarray(t, float)[..., None]
    return x * (1 - t) + y * t


def comida(id, rug=None, **kw):
    if rug is not None:
        kw["acab"] = {"atlas": ("#FFFFFF", 0.0, rug, None)}
    return b.comida(id, **kw)


def deitada(P):
    P = np.array(P); P[:, 1] = np.maximum(P[:, 1], 0); return P


def pedaco(j, d, rho, t, tam, cor, r, torto=.16, ch=0, sobe=.25, tomba=.35):
    """Pedacinho picado pousado no monte."""
    P, F = bloco(*tam, ch=ch, r=r, torto=torto)
    P = P @ alinha(d.normal(rho, t) + r.normal(0, tomba, 3), r.uniform(0, 6.28)).T + d.ponto(rho, t) + [0, tam[1] * sobe, 0]
    P = deitada(P); c = linear(cor)
    j.poe(P, F, np.array([c * (.82 + .30 * suave(-.5, .5, (p[1] - P[:, 1].mean()) / tam[1])) for p in P]))


# ===== PERU =====================================================================================
def peixe_branco_bloco():
    """Lombo de peixe branco: o corte do salmao_bloco, com outras cores."""
    velho = a.fresco, a.SALMAO, a.SALMAO2, a.VEIO
    def outro(id, rug, **kw):
        m = comida("peixe_branco_bloco", rug, **kw)
        grava = m.exportar
        def exportar(ver=True):
            for p in m.pecas:
                p["fixa"] = True         # as cores daqui já vêm no tom da luz do jogo
            return grava(ver)
        m.exportar = exportar
        return m
    a.fresco, a.SALMAO, a.SALMAO2, a.VEIO = outro, "#E8D0C4", "#D8AC9E", "#C67E6E"
    try:
        a.salmao_bloco()
    finally:
        a.fresco, a.SALMAO, a.SALMAO2, a.VEIO = velho


def anel_cebola(j, c, R, raio, a0, a1, w, h, fora="#6A1E5C", dentro="#E2C2D6", nl=7):
    """Pluma de cebola: tira curva, roxa por fora e clara por dentro."""
    P, C = [], []
    for k in range(nl):
        t = a0 + (a1 - a0) * k / (nl - 1); e = np.sin(np.pi * (.12 + .76 * k / (nl - 1)))
        for q, y, cor in ((raio + w / 2, -h / 2 * e, fora), (raio + w / 2, h / 2 * e, fora), (raio - w / 2, h / 2 * e, dentro), (raio - w / 2, -h / 2 * e, dentro)):
            P.append((q * np.cos(t), y, q * np.sin(t))); C.append(linear(cor))
    F = [(4 * k + i, 4 * k + (i + 1) % 4, 4 * k + 4 + (i + 1) % 4, 4 * k + 4 + i) for k in range(nl - 1) for i in range(4)] + [(3, 2, 1, 0), tuple(range(4 * nl - 4, 4 * nl))]
    P, F = b.por_fora(P, F)
    j.poe(deitada(np.array(P) @ np.asarray(R).T + c), F, np.array(C))


def plumas(j, d, n, raio, w, h, r, seed=3, **kw):
    for k, (rho, t) in enumerate(d.espalha(n, .80, seed)):
        q = raio * r.uniform(.8, 1.2); g = r.uniform(0, 6.28)
        R = alinha(d.normal(rho * .8, t) + r.normal(0, .22, 3), g)
        c = d.ponto(rho, t) - R @ np.array([q * .80, 0, 0]) * .9 + [0, h * .30, 0]
        anel_cebola(j, c, R, q, -1.25, 1.25, w, h, **kw)


def cebola_roxa_monte():
    m = comida("cebola_roxa_monte", .42, alcance=.012, sombra=.45)
    r = np.random.default_rng(4)
    d = Domo(.050, .013, .042, p=2, q=.7, seed=4)
    j = Junta(); j.poe(*d.malha(14, (1, .85, .5)), "#5E2450"); j.solta(m)
    j = Junta(); plumas(j, d, 18, .0135, .0032, .0050, r, nl=6); j.solta(m, lim=50)
    ajusta(m, .07, .025, .06).exportar()


def ceviche_base():
    m = comida("ceviche_base", .3, alcance=.02, sombra=.42)
    d = Domo(.150, .0135, .140, p=5, q=.7, seed=6, irreg=.05)
    P, F = d.malha(30, (1, .95, .84, .6, .3)); P = np.array(P)
    P[:, 1] += .0007 * ruido(P[:, 0], P[:, 2], .7) * (P[:, 1] > .009)
    j = Junta(); j.poe(P, F, np.array([mistura("#D6CB82", "#F1E8C0", suave(.0, .013, p[1]) * (.86 + .14 * ruido(p[0], p[2], .8))) for p in P])); j.solta(m, lim=70)
    r = np.random.default_rng(2); j = Junta()
    lug = [(.048 * np.cos(t), .043 * np.sin(t)) for t in np.arange(7) * pi2 / 7 + .3] + [(.021 * np.cos(t), .019 * np.sin(t)) for t in np.arange(4) * pi2 / 4 + .9] + [(.002, .001)]
    for k, (x, z) in enumerate(lug):
        s = np.array([.024, .019, .021]) * r.uniform(.9, 1.1, 3)
        P, F = bloco(*s, ch=.0030, r=r, torto=.12)
        y = .0145 if k < 7 else (.0195 if k < 11 else .0265)
        P = P @ giro(r.uniform(-14, 14), k * 47, r.uniform(-14, 14)).T
        C = np.array([mistura("#DDB4A4", "#FBF1E6", suave(-.009, .006, p[1]) * (.9 + .1 * np.sin(p[0] * 500 + p[1] * 300))) for p in P])
        j.poe(P, F, C, (x, y, z))
    j.solta(m, lim=30)
    arv, j = pele(m), Junta()
    for k in range(12):                  # aliche picado
        t, q = k * 2.4 + .8, .062 * np.sqrt((k + .5) / 12)
        p, nn = pousa(arv, q * np.cos(t), q * .93 * np.sin(t))
        P, F = bloco(.0088, .0022, .0042, 0, r, .2); j.poe(P, F, ["#8E3A22", "#A8502E", "#6E2A1A"][k % 3], p + nn * .0006, alinha(nn, k * 1.7))
    for k, (x, z) in enumerate(((-.036, .040), (.030, .046), (.052, -.006), (-.022, .010), (.018, -.020))):      # rodelinhas de pimenta
        p, nn = pousa(arv, x, z)
        a._argola(j, p + nn * .0008, alinha(nn, k), .0064, .0024, "#D3260F", "#F39A5A", 7)
    for k, (x, z) in enumerate(((.040, .020), (-.012, .034), (-.030, -.030), (.030, -.040), (-.004, -.006))):
        p, nn = pousa(arv, x, z); b.folhinha(j, p + nn * .0016, alinha(nn + [0, 1, 0], k * 1.3), .0092, "#3A8A2C")
    j.solta(m, lim=60)
    ajusta(m, .15, .035, .14).exportar()


def batata_doce_rodelas():
    m = comida("batata_doce_rodelas", .45, alcance=.012, sombra=.45)
    j = Junta()
    for k, (x, y, z, rx, rz, w) in enumerate(((-.0215, 0, -.004, 0, 0, .0205), (.0205, 0, .002, 0, 0, .0200), (.001, .0060, .004, 9, 13, .0195))):
        fatia(j, roda(w, w * .93, 18, .025, k + 2), .0085, [(1, "#A83A0C", 0), (.93, "#CC500E", 0), (.62, "#DE6C20", 0)], "#6A2434", (x, y, z), giro(rx, 0, rz), "#CC500E", .95)
        for i in range(5):
            t = i * pi2 / 5 + k; q = w * .76
            Q = [(q * np.cos(t) + u, .0085 + .0009, q * .93 * np.sin(t) + v) for u, v in roda(.0019, .0010, 6)]
            j.poe(Q, [(5, 4, 3, 2, 1, 0)], "#B0420A", (x, y, z), giro(rx, 0, rz))
    j.solta(m, lim=45)
    ajusta(m, .08, .02, .05).exportar()


def choclo_monte():
    m = comida("choclo_monte", .42, alcance=.010, sombra=.5)
    r = np.random.default_rng(3)
    d = Domo(.044, .013, .036, p=2, q=.65, seed=4)
    j = Junta(); j.poe(*d.malha(12, (1, .8, .4)), "#A8863C"); j.solta(m)
    j = Junta()
    for k, (rho, t) in enumerate(d.espalha(21, .97, 3)):
        P, F = bola(.0072, .0044, .0060, 7, 3); P = np.array(P)
        u = P[:, 0] / .0072
        P[:, 2] *= 1 - .42 * suave(0, 1, u); P[:, 1] *= 1 - .3 * suave(0, 1, u)        # dente: gordo de um lado, fino no pé
        C = np.array([mistura("#F2DFA4", "#CF9A34", suave(.35, 1, q)) * (.80 + .26 * suave(-.004, .003, p[1])) for p, q in zip(P, u)])
        n = d.normal(rho, t)
        j.poe(deitada(P * r.uniform(.92, 1.08) @ alinha(n + r.normal(0, .22, 3), r.uniform(0, 6.28)).T + d.ponto(rho, t) + n * .0012), F, C)
    j.solta(m)
    ajusta(m, .06, .025, .05).exportar()


def limao_espremido():
    """Metade do limão já espremida: casca murcha, gomos afundados."""
    m = comida("limao_espremido", .42, alcance=.012, sombra=.45)
    n = 24
    torto = lambda t: 1 + .030 * np.cos(2 * t + .4) + .022 * np.cos(5 * t)
    j = Junta()
    P, F = gira([(0, 0), (.011, 0), (.0205, .0050), (.0262, .0120), (.0268, .0168), (.0255, .0182)], n, torto)
    P[:, 1] += .0011 * np.cos(3 * np.arctan2(P[:, 2], P[:, 0]) + 1) * (P[:, 1] > .010)
    P, F = b.por_fora(P, F)
    j.poe(P, F, np.array([mistura("#2F6A1C", "#5C9A2C", .5 + .5 * np.sin(np.arctan2(p[2], p[0]) * 6)) for p in P]))
    P, F = gira([(0, .0100), (.0120, .0108), (.0215, .0150), (.0258, .0180)], n, torto)
    P[:, 1] += .0011 * np.cos(3 * np.arctan2(P[:, 2], P[:, 0]) + 1) * (P[:, 1] > .0145)
    j.poe(P, [f if np.cross(P[f[1]] - P[f[0]], P[f[2]] - P[f[0]])[1] > 0 else f[::-1] for f in F], np.array([mistura("#C6CC7E", "#E9EBB8", suave(.017, .025, np.hypot(p[0], p[2]))) for p in P]))
    j.solta(m, lim=70)
    arv, j = pele(m), Junta()
    for k in range(7):                   # gominhos murchos
        t = k * pi2 / 7 + .2; q = .0135
        mancha(j, arv, q * np.cos(t), q * np.sin(t), .0056, "#7FA032", "#9AB540", k, estica=1.5, gira_=t, n=9, sobe=.0007)
    j.solta(m, faz_sombra=False)
    ajusta(m, .045, .02, .045).exportar()


# ===== TAILÂNDIA ================================================================================
def fitas(j, d, cores, n, larg, seed=1, voltas=.75, seg=15, alto=.0016, espiral=True, saia=True):
    """Macarrão de fita deitado no monte: chato, com a beirada mais escura."""
    q = np.random.default_rng(seed); s = np.linspace(0, 1, seg)
    def poe(rho, t, sobe, cor):
        N = np.array([d.normal(x, y) for x, y in zip(rho, t)]); P = np.array([d.ponto(x, y) for x, y in zip(rho, t)]) + N * sobe[:, None]
        T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True)
        B = np.cross(T, N); B /= np.linalg.norm(B, axis=1, keepdims=True)
        w = np.full(seg, larg / 2); w[[0, -1]] *= .6
        c = linear(cor); Q, C = [], []
        for i in range(seg):
            for u, h, k in ((-1, -alto, .50), (-.72, alto * .3, 1.06), (.72, alto * .3, 1.06), (1, -alto, .50)):
                Q.append(P[i] + B[i] * u * w[i] + N[i] * h); C.append(c * k)
        Q = deitada(Q)
        F = [(4 * i + k, 4 * i + k + 1, 4 * i + 5 + k, 4 * i + 4 + k) for i in range(seg - 1) for k in range(3)]
        f = F[(seg // 2) * 3 + 1]
        if np.cross(Q[f[1]] - Q[f[0]], Q[f[2]] - Q[f[0]]) @ N[seg // 2] < 0:
            F = [f[::-1] for f in F]
        j.poe(Q, F, np.array(C))
    for k in range(3 if saia else 0):    # saia: esconde o pé
        t = np.linspace(0, 2.7, seg) + k * pi2 / 3
        poe(.93 - .05 * np.sin(s * 8 + k), t, np.full(seg, alto), cores[k % len(cores)])
    for k in range(n):
        if espiral:
            t = pi2 * k / n + q.uniform(-.15, .15) + s * pi2 * voltas * q.uniform(.85, 1.15)
            rho = .90 - (.90 - q.uniform(.08, .32)) * s ** q.uniform(1, 1.4) + .03 * np.sin(s * 9 + k * 2)
        else:
            g = k * 2.39996 + q.uniform(-.2, .2); c = .42 * q.uniform(.6, 1.1); R = q.uniform(.42, .56)
            v = g + q.uniform(-.5, .5) + (s - .5) * q.uniform(4.0, 5.0)
            x, z = c * np.cos(g) + R * np.cos(v), c * np.sin(g) + R * np.sin(v)
            rho, t = np.clip(np.hypot(x, z), .02, .93), np.unwrap(np.arctan2(z, x))
        poe(np.clip(rho, .03, .96), t, alto * (1.0 + .9 * np.sin(s * 7 + k * 1.9)) + .0004 * (k % 3), cores[k % len(cores)])


def macarrao_arroz_ninho():
    m = comida("macarrao_arroz_ninho", .16, alcance=.015, sombra=.42)
    d = Domo(.126, .0295, .126, p=2.3, q=.6, seed=3, irreg=.04)
    j = Junta(); j.poe(*d.malha(20, (1, .85, .5)), "#C2C2B2"); j.solta(m)
    j = Junta(); fitas(j, d, ("#E9E9DE", "#CDD2C6", "#F6F4EA"), 7, .0074, 2, .62, 10); fitas(j, d, ("#F6F4EA", "#D6DACE", "#EDEDE2"), 6, .0074, 7, .8, 11, espiral=False, saia=False); j.solta(m, lim=80)
    ajusta(m, .13, .035, .13).exportar()


def tamarindo_potinho():
    def e(m, arv, R, y):                 # uma vagem quebrada, com a polpa aparecendo
        j = Junta(); g = giro(0, 28, 0)
        pts = [np.array([x * R, y + .0055 + .0015 * np.cos(x * 3), .10 * R + .22 * R * x * x]) for x in np.linspace(-.72, .50, 8)]
        k = np.array([.45, .92, 1.0, .78, 1.0, .80, 1.0, .85]) * .0068
        tira(j, [g @ p for p in pts], k, k * .88, ["#8A5424", "#A86C32", "#BC7E3E", "#9A602A", "#BC7E3E", "#9A602A", "#B4763A", "#9A602A"], 8)
        p = pts[-1]; v = pts[-1] - pts[-2]; v /= np.linalg.norm(v)
        tira(j, [g @ (p + v * s) for s in (-.002, .003, .0075)], [.0046, .0050, .0030], [.0040, .0044, .0026], ["#5A2410", "#7A3416", "#5A2410"], 7)
        j.solta(m, lim=80)
    pote_molho("tamarindo_potinho", "#7E3514", "#471808", MOSTARDA, (.07, .035, .07), 4, .16, e).exportar()


def cheio(id, filete, base, R_h=.0075, seed=5, rug=.5):
    """Potinho cheio de miudeza: devolve o monte onde espalhar."""
    m = comida(id, rug, alcance=.025, sombra=.4)
    R, y = potinho(m, filete, .035, .035, 26)
    d = Domo(R * 2.02, R_h, R * 2.02, p=2.2, q=.8, seed=seed, y0=y - .002, irreg=0)
    j = Junta(); j.poe(*d.malha(18, (1, .7, .35)), base); j.solta(m)
    return m, d, np.random.default_rng(seed)


def amendoim_potinho():
    m, d, r = cheio("amendoim_potinho", TOMATE, "#A2662A")
    j = Junta()
    for k, (rho, t) in enumerate(d.espalha(28, .93, 2)):
        s = r.uniform(.0042, .0062)
        pedaco(j, d, rho, t, (s * 1.15, s * .75, s * .9), ["#E0A254", "#C98338", "#F0C27C", "#D9964A"][k % 4], r, .25)
    for x, z, g in ((-.30, .22, 20), (.32, -.10, 120)):      # duas bandas inteiras
        P, F = bola(.0080, .0044, .0050, 10, 4); P = np.array(P); P[:, 2] *= 1 - .22 * np.exp(-(P[:, 0] / .0026) ** 2)
        j.poe(P, F, np.array([mistura("#C07A34", "#F2C47E", suave(-.003, .004, p[1])) for p in P]), (x * d.w, altura(d, x * d.w, z * d.d) + .0036, z * d.d), giro(8, g, 6))
    j.solta(m, lim=60)
    ajusta(m, .07, .035, .07).exportar()


def padthai_monte():
    m = comida("padthai_monte", .3, alcance=.02, sombra=.5)
    d = Domo(.152, .041, .142, p=2.2, q=.62, seed=9, irreg=.07)
    j = Junta(); j.poe(*d.malha(18, (1, .85, .45)), "#B4581C"); j.solta(m)
    j = Junta(); fitas(j, d, ("#D9782A", "#C4611C", "#E8954A"), 5, .0084, 5, .55, 7); fitas(j, d, ("#E8954A", "#CE6C22", "#DC7E30"), 4, .0084, 8, .8, 8, espiral=False, saia=False); j.solta(m, lim=80)
    q = np.random.default_rng(4); j = Junta()
    for x, z, s in ((-.046, -.012, .0130), (.030, -.038, .0125), (-.012, .046, .0115), (.054, .008, .0110)):
        a._coalho(j, (x, altura(d, x, z) + .003, z), s, q, 6, 2)
    for x, z, g in ((-.030, .026, 20), (.030, .022, -95), (.002, -.010, 165)):
        a._camarao(j, (x, altura(d, x, z) + .002, z), alinha(d.normal(min(np.hypot(x / d.w, z / d.d), .9), np.arctan2(z, x)) + [0, .6, 0], np.radians(g)), .98, ("#D8501E", "#F6B48C", "#C23A14"), 5, 8, 3)
    for x, z, g in ((.004, .038, 25), (.012, .050, -30), (-.056, .012, 80), (.052, -.018, 110), (-.026, -.022, -10)):      # broto
        A = giro(0, g, 0); y = altura(d, x, z) + .0050
        tira(j, [np.array([x, y, z]) + A @ [s * .0145, .003 * (1 - s * s), .0055 * s * s] for s in (-1, 0, 1)], .0022, .0022, ["#E6D8AE", "#FBF4E0", "#F3E9C8"], 5)
    for x, z, g in ((.014, .012, 70), (-.016, .004, -20), (.044, -.004, 30), (-.040, .038, 10), (.036, .042, 100), (-.036, -.034, 60)):   # cebolinha
        A = giro(0, g, 0); y = altura(d, x, z) + .0058
        tira(j, [np.array([x, y, z]) + A @ [s * .0120, .002 * (1 - s * s), 0] for s in (-1, 1)], .0026, .0020, ["#3E8F2A", "#5DAE3C"], 5)
    j.solta(m, lim=70)
    ajusta(m, .16, .06, .15).exportar()


# ===== EUA ======================================================================================
def panqueca(ponto):
    m = comida("panqueca_" + ponto, .6 if ponto != "cru" else .32, alcance=.015, sombra=.42)
    forma = lambda t: tuple(.065 * (1 + .010 * np.sin(3 * t + .5) + .006 * np.sin(5 * t)) * np.array([np.cos(t), np.sin(t)]))
    alt = lambda x, z, q: .0160 - .0034 * suave(.84, 1, q) + .0004 * ruido(x, z, .5)
    r = np.random.default_rng(6)
    if ponto == "cru":
        cor = lambda x, z, q, y: mistura("#F2DAA2", "#E2B870", suave(.80, 1, q)); lado = "#E2B05A"
    elif ponto == "pronto":              # face corada com a borda clarinha
        cor = lambda x, z, q, y: mistura(mistura("#A65A1E", "#C07A34", .5 + .5 * ruido(x, z, .55)) if q < .90 else linear("#F0C878"), "#F0C878", 0 if q < .90 else suave(.9, .95, q)); lado = "#F3D08A"
    else:
        cor = lambda x, z, q, y: mistura(CARVAO[0], CARVAO[1], .4 + .4 * ruido(x, z, .7)) if q < .90 else linear("#5C4030"); lado = "#6E4E36"
    P, F, C = disco(forma, alt, cor, lado, 36, (.965, .915, .885, .60, .30), .95)
    j = Junta(); j.poe(P, F, C); j.solta(m, lim=70)
    arv, j = pele(m), Junta()
    if ponto == "cru":                   # bolhas: umas inteiras, outras já furadas
        for k, (rho, t) in enumerate(Domo(1, 1, 1).espalha(19, .84, 4)):
            x, z, s = .065 * rho * np.cos(t), .065 * rho * np.sin(t), r.uniform(.0030, .0056)
            if k % 3 == 0:
                mancha(j, arv, x, z, s, "#B9803A", "#DDA850", k, n=9)
            else:
                p, nn = pousa(arv, x, z); Q, G = bola(s, s * .42, s, 7, 1); j.poe(Q, G, np.array([mistura("#D9A648", "#FFF0BE", suave(-.001, s * .36, v[1])) for v in np.array(Q)]), p - [0, s * .06, 0])
        brilho(m, arv, -.028, -.034, .0030, 3, -.8)
    else:
        c = ("#8A4414", "#9E5520") if ponto == "pronto" else (CARVAO[2], CARVAO[0])
        for k, (rho, t) in enumerate(Domo(1, 1, 1).espalha(11, .74, 7)):
            mancha(j, arv, .065 * rho * np.cos(t), .065 * rho * np.sin(t), r.uniform(.0045, .0085), c[0], c[1], k, estica=1.4, gira_=k * 1.7, n=10)
    j.solta(m, lim=60, faz_sombra=False)
    ajusta(m, .13, .016, .13).exportar()


def massa_panqueca_tigela():
    """Massa grossa, com a fita da concha marcada em cima e um escorrido na borda."""
    m = comida("massa_panqueca_tigela", .34, alcance=.05, sombra=.40)
    n = 28
    m.torno("atlas", [(0, .0025), (.026, .0025), (.028, 0), (.033, .001), (.046, .013), (.0555, .032)], lados=n, cor=LOUCA, lim=60)
    m.torno("atlas", [(.0555, .032), (.0580, .041)], lados=n, cor=PETROLEO)
    m.torno("atlas", [(.0580, .041), (.0600, .0480), (.0588, .050), (.0564, .0480), (.0525, .034)], lados=n, cor=LOUCA_DENTRO, lim=60)
    P, F, C, _ = redemoinho(.1095, .0060, .1095, "#F0D6A0", "#CFA25C", 24, (1, .9, .72, .52, .3), .5, 1, 5.5, 2, .0385, 0)
    j = Junta(); j.poe(P, F, C); j.solta(m)
    j = Junta(); massa = lambda P: np.array([mistura("#D6A65E", "#F4DDAC", suave(-.001, .003, p[1])) for p in np.array(P)])
    for x, z, s in ((.028, .012, .0048), (.020, -.026, .0040), (-.034, .010, .0044), (-.010, .034, .0036)):
        P, F = bola(s, s * .5, s, 9, 3); j.poe(P, F, massa(P), (x, .0440, z))
    for t, L in ((62, .024), (76, .014)):            # escorrido por cima da borda
        c, s = np.cos(np.radians(t)), np.sin(np.radians(t))
        pr = lambda y: np.interp(y, [.013, .032, .041, .048], [.046, .0555, .058, .060]) + .0012
        ys = np.linspace(.0475, .0475 - L, 4)
        pts = [(.052 * c, .0445, .052 * s), (.0575 * c, .0515, .0575 * s)] + [(pr(y) * c, y, pr(y) * s) for y in ys]
        tira(j, pts, [.0050, .0050, .0046, .0036, .0038, .0044], [.0022, .0018, .0018, .0016, .0020, .0026], "#EBCB90", 7, pontas=.0014, up=(c, .3, s))
    j.solta(m, lim=80)
    ajusta(m, .12, .05, .12).exportar()


def xarope_bordo_garrafa():
    x_, v = "#5A1E08", "#A8683A"
    m = garrafinha("xarope_bordo_garrafa", [(0, 0, x_), (.0195, 0, x_), (.0225, .003, x_), (.0225, .014, x_), (.0229, .0145, "#F3E2BE"), (.0229, .0515, "#F3E2BE"), (.0225, .052, x_), (.0216, .062, x_),
                                            (.0165, .075, x_), (.0100, .084, x_), (.0084, .088, v), (.0080, .100, v), (.0108, .1005, "#F3E2BE"), (.0112, .105, TOMATE), (.0112, .117, TOMATE), (.0098, .120, TOMATE), (0, .120, TOMATE)], 18)
    # alcinha redonda no gargalo
    m.tubo("atlas", [(.0072, .0960, 0), (.0170, .0975, 0), (.0245, .0915, 0), (.0262, .0810, 0), (.0225, .0715, 0), (.0170, .0690, 0)], [.0030, .0034, .0034, .0034, .0034, .0030], lados=7, cor="#8A4A20")
    j = Junta()
    meia = [(0, .0135), (.0022, .0085), (.0046, .0100), (.0042, .0050), (.0088, .0066), (.0082, .0040), (.0125, .0012), (.0072, -.0022), (.0082, -.0052), (.0012, -.0044)]
    f = meia + [(.0008, -.0110), (-.0008, -.0110)] + [(-x, y) for x, y in meia[:0:-1]]
    for g in (90, 270):                  # folha de bordo no rótulo
        no_cilindro(j, [(x * 1.16, y * 1.16) for x, y in f], .0229, .0335, "#C8321A", g, .0006)
    for y0, y1, r0 in ((.004, .0125, .0225), (.0535, .061, .0220)):
        no_cilindro(j, [(-.0022, 0), (.0022, 0), (.0018, y1 - y0), (-.0018, y1 - y0)], r0, y0, "#C87A48", 128, .0005)
    j.solta(m, faz_sombra=False)
    ajusta(m, .05, .12, .045).exportar()


# ===== VIETNÃ ===================================================================================
def carne_fina(ponto):
    m = comida("carne_fina_" + ponto, .34, alcance=.012, sombra=.45)
    cru = ponto == "crua"
    c1, c2, borda, veio = ("#C42A2C", "#A31A20", "#F0CDBE", "#E8A79C") if cru else ("#856A5A", "#664E42", "#BFA48E", "#A58C7C")
    r = np.random.default_rng(5)
    for k, (x, y, z, g) in enumerate(((-.0215, 0, -.002, 26), (.0005, .0030, .001, 2), (.0220, .0060, -.001, -24))):
        f = r.uniform(0, 6.28, 2)
        forma = lambda t: (.0215 * np.cos(t) * (1 + .05 * np.sin(3 * t + f[0])), .0290 * np.sin(t) * (1 + .04 * np.sin(4 * t + f[1])) * (1 - .10 * np.cos(t)))
        amp = .0007 if cru else .0016
        alt = lambda X, Z, q: .0032 + amp * np.sin(Z * 300 + X * 90 + f[0]) * suave(.2, 1, q)
        cor = lambda X, Z, q, yy: linear(borda) if q > .93 and X < 0 else mistura(c1, c2, .5 + .5 * np.sin(X * 260 + Z * 70 + f[1]))
        P, F, C = disco(forma, alt, cor, borda if cru else "#8E7464", 22, (.96, .86, .55, .25), .97)
        P = np.array(P) @ giro(0, g, 0).T; P[:, 1] += y - .10 * (P[:, 0]) * (1 if k else 0); P[:, 1] = np.maximum(P[:, 1], 0)
        j = Junta(); j.poe(P, F, C, (x, 0, z)); j.solta(m, lim=60)
        arv, j = pele(m), Junta()
        A = giro(0, g, 0)
        for s, (u, v0, v1) in enumerate(((-.007, -.017, .012), (.003, -.010, .020), (.012, -.012, .008))):        # marmoreio
            pts = []
            for v in np.linspace(v0, v1, 6):
                q = A @ [u + .0014 * np.sin(v * 170 + k + s * 2), 0, v]; p, _ = pousa(arv, q[0] + x, q[2] + z)
                pts.append(p + [0, .0005, 0])
            risco(j, pts, .0013, veio, .15)
        j.solta(m, faz_sombra=False)
    ajusta(m, .09, .012, .06).exportar()


def ervas_pho_monte():
    m = comida("ervas_pho_monte", .45, alcance=.012, sombra=.5)
    r = np.random.default_rng(3); j = Junta()
    d = Domo(.040, .012, .036, seed=2, irreg=.15); j.poe(*d.malha(10, (1, .6)), "#1E4E1A")
    for x, z, g in ((-.018, .012, 40), (-.012, .020, 62), (.020, .010, 130)):         # talos
        A = giro(0, g, 0)
        tira(j, [np.array([x, .0035, z]) + A @ [s * .012, .0012 * s, 0] for s in (-1, 1)], .0015, .0015, ["#8E3A62", "#6A8A3A"], 5)
    for i, (q, t, y, c, L) in enumerate([(.0165, k * pi2 / 6 + .2, .0085, .027, .0165) for k in range(6)] + [(.0070, k * pi2 / 3 + .9, .0165, .025, .0155) for k in range(3)]):
        a.folhinha(j, (q * np.cos(t), y, q * .92 * np.sin(t)), giro(r.uniform(-16, 16), -np.degrees(t) + r.uniform(-30, 30), r.uniform(-22, -6)), c, L, ("#2C7426", "#3A8A2E", "#246420")[i % 3], "#5FA848", .24, 5)
    for i, (x, y, z, s) in enumerate(((.006, .0265, .008, .0088), (-.012, .0215, .016, .0082), (.020, .0190, -.004, .0080), (-.006, .0255, -.008, .0084), (.014, .0160, .019, .0076), (-.023, .0150, .000, .0074))):
        for du, dv, k in ((0, .85, 1), (-.75, -.2, .82), (.75, -.2, .82)):            # coentro: três folhinhas crespas por raminho
            A = giro(r.uniform(4, 18), i * 67, r.uniform(-10, 10))
            b.folhinha(j, np.array([x, y, z]) + A @ [du * s, 0, dv * s], A @ giro(0, np.degrees(np.arctan2(du, dv)), 0), s * k, ("#4E9A30", "#5CA83A")[i % 2])
    j.solta(m, lim=60)
    ajusta(m, .06, .03, .055).exportar()


# ===== GRÉCIA ===================================================================================
def espetinho(ponto):
    m = comida("espetinho_" + ponto, .42, alcance=.015, sombra=.45)
    c1, c2, gord = {"cru": ("#DE7F76", "#C65A58", "#F6DDCB"), "pronto": ("#A05A24", "#74360F", "#C98E52"), "queimado": (CARVAO[1], CARVAO[2], "#5C473A")}[ponto]
    r = np.random.default_rng(7)
    m.tubo("atlas", [(-.100, .014, 0), (-.0985, .014, 0), (.090, .014, 0), (.100, .014, 0)], [.0014, .0022, .0022, .0004], lados=7, cor="#D8A85E" if ponto != "queimado" else "#7A5430")
    j, xs = Junta(), []
    for k in range(5):
        x = -.056 + k * .0272; xs.append(x)
        s = np.array([.0245, .0265, .0270]) * r.uniform(.94, 1.06, 3)
        P, F = bloco(*s, ch=.0048, r=r, torto=.08)
        C = []
        for p in P:
            t = .5 + .5 * np.sin(p[0] * 260 + p[1] * 200 + k * 2)
            C.append(linear(gord) if (k % 2 == 0 and p[2] * np.cos(k) + p[1] * .6 > .0118) else mistura(c1, c2, t * .6 + .4 * suave(.004, -.012, p[1])))
        j.poe(P, F, np.array(C), (x, .0140, 0), giro(r.uniform(-9, 9), r.uniform(-6, 6), 0))
    j.solta(m, lim=40)
    arv, j = pele(m), Junta()
    if ponto != "cru":                   # marcas da grelha, na diagonal: por cima e na frente
        c = ("#4A1C08", "#6E2E0E") if ponto == "pronto" else ("#120C0A", CARVAO[2])
        for k, x in enumerate(xs):
            for dx in (-.0058, .0058):
                mancha(j, arv, x + dx, -.001, .0021, c[0], c[1], k, "y", 1, 10, .0006, 4.6, 1.15)
                for s in (1, -1):
                    mancha(j, arv, x + dx + .003, .0145, .0020, c[0], c[1], k + 9, "z", s, 10, .0006, 4.2, 1.15)
    if ponto == "pronto":
        for k in range(26):              # orégano
            x, z = xs[k % 5] + r.uniform(-.009, .009), r.uniform(-.009, .009)
            p, nn = (pousa(arv, x, z) if k % 3 else pousa(arv, x, .014 + z * .8, "z"))
            Q, G = bloco(.0034, .0008, .0019, 0, r, .2); j.poe(Q, G, ["#5E7A22", "#86A038", "#46601A"][k % 3], p + nn * .0008, alinha(nn, r.uniform(0, 6)))
    if ponto == "cru":
        for k, x in enumerate(xs):
            mancha(j, arv, x + .002, .002, .0022, "#F6DDCB", "#EBAFA2", k, "y", 1, 9, .0005, 2.6, .5 + k)
        for x in (xs[1], xs[3]):
            brilho(m, arv, x - .005, -.007, .0014, 2.4)
    if j.P:
        j.solta(m, lim=60, faz_sombra=False)
    ajusta(m, .20, .03, .03).exportar()


def tzatziki_potinho():
    def e(m, arv, R, y):
        r = np.random.default_rng(2); j = Junta()
        for k, (x, z, g, rx) in enumerate(((.16, .30, 10, -34), (-.20, .34, -14, -34), (-.02, .02, 0, -30))):       # rodelas de pepino fincadas
            A = giro(0, g, 0) @ giro(-rx, 0, 0)
            fatia(j, roda(.0082, .0082, 12), .0026, [(1, "#9CC060", 0), (.88, "#DCEBB0", 0), (.46, "#B9D27C", 0)], "#2F6E22", np.array([x * R, y + .0040, z * R]), A)
        for k in range(12):              # endro e pepino ralado
            t, q = k * 2.4, R * .84 * np.sqrt((k + .5) / 12); p, nn = pousa(arv, q * np.cos(t), q * np.sin(t))
            Q, G = bloco(.0036, .0010, .0013, 0, r, .1); j.poe(Q, G, ["#4F9236", "#78B24C"][k % 2], p + nn * .0004, alinha(nn, r.uniform(0, 6)))
        j.solta(m, lim=60, faz_sombra=False)
    pote_molho("tzatziki_potinho", "#F8F4E8", "#C6CDB4", PETROLEO, (.07, .035, .07), 3, .18, e).exportar()


def oregano_potinho():
    m, d, r = cheio("oregano_potinho", SALVIA, "#3E4A1C" if b.LUZ_DO_JOGO else "#64723A", .0085, 6, .7)
    j = Junta()
    for k, (rho, t) in enumerate(d.espalha(80, .97, 3)):
        s = r.uniform(.0066, .0092); n = d.normal(rho, t)
        P = np.array([(-s / 2, 0, 0), (0, .0009, s * .28), (s / 2, 0, 0), (0, .0009, -s * .28), (0, .0002, 0)])
        c = linear(["#6E8430", "#8EA048", "#55692A", "#A7AE62", "#7A7A34"][k % 5]) * (1 if b.LUZ_DO_JOGO else 1.5)
        j.poe(P, [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], np.array([c, c * 1.1, c, c * .9, c * .7]), d.ponto(rho, t) + n * .0010, alinha(n + r.normal(0, .24, 3), r.uniform(0, 6.28)))
    for x, z, g in ((-.10, .20, 24), (.22, -.28, 118)):      # dois raminhos secos
        A = giro(0, g, 0); o = np.array([x * d.w, altura(d, x * d.w, z * d.d) + .0024, z * d.d])
        tira(j, [o + A @ [s * .0115, 0, .001 * s * s] for s in (-1, 0, 1)], .0010, .0010, "#8A6A34", 4)
        for i, u in enumerate((-.6, -.1, .4, .9)):
            for s in (-1, 1):
                a.folhinha(j, o + A @ [u * .0115, .0008, s * .0030], A @ giro(0, -s * 62, 0), .0068, .0044, "#7E9440", "#A2B05C", .15, 2)
    j.solta(m, lim=60)
    ajusta(m, .07, .035, .07).exportar()


# ===== meia-luas: massa aberta, empanada e jiaozi =================================================
def disco_massa(id, medida, cor1, cor2, lado, farinha, seed=1):
    m = comida(id, .62, alcance=.012, sombra=.35)
    R, h = medida[0] / 2, medida[1]
    forma = lambda t: tuple(R * (1 + .006 * np.sin(5 * t) + .005 * np.sin(8 * t + 1)) * np.array([np.cos(t), np.sin(t)]))
    alt = lambda x, z, q: h * (.86 + .10 * ruido(x, z, .6) + .06 * suave(.8, .95, q)) * (1 if q < .99 else .9)
    cor = lambda x, z, q, y: mistura(cor2, cor1, .5 + .5 * ruido(x, z, .6)) * (1 - .10 * (q > .93))
    P, F, C = disco(forma, alt, cor, lado, 36, (.965, .88, .66, .36), .97)
    j = Junta(); j.poe(P, F, C); j.solta(m, lim=70)
    arv, j, r = pele(m), Junta(), np.random.default_rng(seed)
    for k, (rho, t) in enumerate(Domo(1, 1, 1).espalha(9, .80, seed)):          # farinha da bancada
        mancha(j, arv, R * rho * np.cos(t), R * rho * np.sin(t), R * r.uniform(.05, .10), farinha, cor1, k, estica=1.5, gira_=k, n=9, sobe=.0003)
    j.solta(m, faz_sombra=False)
    ajusta(m, *medida).exportar()


def empanada_disco(): disco_massa("empanada_disco", (.15, .006, .15), "#EBCFA0", "#DDB67C", "#C99C5E", "#F8ECD2")
def jiaozi_disco(): disco_massa("jiaozi_disco", (.10, .004, .10), "#F3E8D0", "#E3D3B2", "#CDB992", "#FFFBF0", 4)


EW, ED, EH = .075, .080, .035                       # empanada: meia largura, fundo, altura
def _empanada(ponto, trancada=True):
    id = "empanada_" + ponto if trancada else "empanada_lisa"
    m = comida(id, .5 if ponto != "pronto" else .36, alcance=.02, sombra=.45)
    arco = [(EW * np.cos(t), -ED / 2 + ED * np.sin(t)) for t in np.linspace(0, np.pi, 25)]      # da ponta direita, pela frente, até a esquerda
    reta = [(EW * u, -ED / 2 - .0022 * (1 - u * u)) for u in np.linspace(-.90, .90, 9)]
    B = arco + reta; n = len(B)
    def alt(x, z, q):
        f = max(z + ED / 2 + .0018, 0); rho = np.hypot(x / EW, f / ED)
        dobra = np.sqrt(1 - (1 - min(f / .020, 1)) ** 2) if f < .020 else 1
        miolo = max(1 - (min(rho, .90) / .90) ** 2.4, 0) ** .62
        return .0062 * (1 if rho < .985 else .9) * (.55 + .45 * dobra) + (EH - .0062) * miolo * dobra
    c = {"cru": ("#EBCD9C", "#D8AE72", "#C89A5C"), "pronto": ("#BE7430", "#8E4A18", "#D69C52"), "queimado": (CARVAO[1], CARVAO[2], CARVAO[0])}[ponto]
    def cor(x, z, q, y):
        r_ = np.hypot(x / EW, (z + ED / 2) / ED); k = ruido(x, z, .5)
        if ponto == "pronto":            # corada no alto, clara no vinco
            return mistura(mistura(c[2], c[0], suave(.006, .018, y)), c[1], suave(.021, .036, y + .005 * k))
        return mistura(c[1], c[0], suave(.004, .026, y) * .8 + .2 * (.5 + .5 * k))
    P, F, C = disco(lambda t: B[int(round(t / pi2 * n)) % n], alt, cor, c[1] if ponto != "pronto" else "#C07A2C", n, (.965, .90, .83, .68, .42, .18), .965)
    j = Junta(); j.poe(P, F, C); j.solta(m, lim=80)
    if trancada:                         # repulgue: gominhos torcidos em cima da borda
        j, N = Junta(), 15
        for k in range(N):
            t = np.pi * (k + .5) / N
            p = np.array([EW * .945 * np.cos(t), .0064, -ED / 2 + ED * .945 * np.sin(t)])
            v = np.array([-EW * np.sin(t), 0, ED * np.cos(t)]); v /= np.linalg.norm(v)
            g = np.degrees(np.arctan2(-v[2], v[0]))
            Q, G = bola(.0112, .0058, .0056, 7, 2); Q = np.array(Q)
            cc = {"cru": ("#C0905A", "#F0D6A8"), "pronto": ("#8A4A1A", "#DCA458"), "queimado": (CARVAO[2], "#5A463A")}[ponto]
            j.poe(deitada(Q @ (giro(0, g, 0) @ giro(0, 38, 0) @ giro(0, 0, 12)).T + p), G, np.array([mistura(cc[0], cc[1], suave(-.002, .0045, q[1])) for q in Q]))
        j.solta(m)
    arv = pele(m)
    if ponto == "pronto":
        j = Junta()
        for k, (x, z, s) in enumerate(((-.034, -.012, .0052), (.026, -.016, .0060), (.004, .004, .0046), (.046, -.022, .0036), (-.016, -.024, .0040), (-.052, -.022, .0034))):
            mancha(j, arv, x, z, s, "#6E3410", "#8A4818", k, estica=1.4, gira_=k * 1.3, n=9)
        j.solta(m, faz_sombra=False)
        brilho(m, arv, -.016, -.002, .0026, 3.0, .2, cor="#F6C67A")
    ajusta(m, .15, .035, .08).exportar()


def empanada_lisa(): _empanada("cru", False)


def recheio(id, medida, base, itens, seed=3, h=.6):
    """Monte de miudeza: itens = [(vezes, função(j, d, rho, t, r))], sorteados pelo monte."""
    m = comida(id, .4, alcance=.012, sombra=.5)
    w, a_, d_ = medida; r = np.random.default_rng(seed)
    d = Domo(w * .86, a_ * h, d_ * .84, p=2.1, q=.65, seed=seed)
    j = Junta(); j.poe(*d.malha(14, (1, .85, .5)), base); j.solta(m)
    fila = [f for q, f in itens for _ in range(q)]; r.shuffle(fila)
    j = Junta()
    for (rho, t), f in zip(d.espalha(len(fila), .97, seed), fila):
        f(j, d, rho, t, r)
    j.solta(m, lim=76)
    ajusta(m, *medida).exportar()


def moida(tam, cores):
    def f(j, d, rho, t, r):
        s = tam * r.uniform(.85, 1.2); P, F = bola(s, s * .72, s * .85, 6, 2); P = np.array(P) * (1 + r.uniform(-.14, .14, (len(P), 1)))
        c = linear(cores[r.integers(len(cores))]); n = d.normal(rho, t)
        j.poe(deitada(P @ alinha(n, r.uniform(0, 6)).T + d.ponto(rho, t) + n * s * .2), F, np.array([c * (.78 + .36 * suave(-s, s * .6, p[1])) for p in P]))
    return f


def recheio_empanada_monte():
    def ovo(j, d, rho, t, r):
        pedaco(j, d, rho, t, (.0082, .0062, .0074), "#FBF3E0", r, .12, .0014, .45)
        P, F = bola(.0031, .0016, .0029, 7, 2); n = d.normal(rho, t); j.poe(P, F, "#F2AE1E", d.ponto(rho, t) + n * .0052, alinha(n))
    def oliva(j, d, rho, t, r):
        n = d.normal(rho, t); a._argola(j, d.ponto(rho, t) + n * .0022, alinha(n + r.normal(0, .2, 3), 0), .0048, .0040, "#6E8A1E", "#A8B84A", 9)
    pim = lambda j, d, rho, t, r: pedaco(j, d, rho, t, (.0048, .0040, .0042), "#D22A14", r, .15, 0, .5)
    ceb = lambda j, d, rho, t, r: pedaco(j, d, rho, t, (.0044, .0036, .0040), "#EBD3A0", r, .15, 0, .5)
    recheio("recheio_empanada_monte", (.07, .025, .05), "#43281A", [(24, moida(.0050, ("#7E4626", "#683820", "#965A36"))), (4, ovo), (4, oliva), (4, pim), (2, ceb)], 6)


def recheio_jiaozi_monte():
    ceb = lambda j, d, rho, t, r: a._argola(j, d.ponto(rho, t) + d.normal(rho, t) * .0014, alinha(d.normal(rho, t) + r.normal(0, .2, 3), 0), .0024, .0024, "#4A9A2C", nl=6)
    cen = lambda j, d, rho, t, r: pedaco(j, d, rho, t, (.0036, .0024, .0026), "#E8761E", r, .15, 0, .6)
    rep = lambda j, d, rho, t, r: pedaco(j, d, rho, t, (.0044, .0018, .0034), "#D3E29A", r, .2, 0, .6)
    recheio("recheio_jiaozi_monte", (.045, .02, .035), "#A8604E", [(17, moida(.0040, ("#DE8E80", "#CE7468", "#EBA898"))), (7, ceb), (4, cen), (3, rep)], 4)


def _jiaozi(ponto, pregado=True):
    """Fundo chato, barriga pra frente, crista em pé ao comprido com as pregas viradas pra +Z."""
    id = "jiaozi_" + ponto if pregado else "jiaozi_liso"
    m = comida(id, .34, alcance=.012, sombra=.42)
    L, H, NP = .0425, .035, 6
    us = np.linspace(-.97, .97, NP * 4 + 1) if pregado else np.linspace(-.97, .97, 17)
    nl, sec, C = 14, [], []
    cc = {"cru": ("#F5EAD4", "#D9C29A", "#E3D0AC"), "pronto": ("#F0D9AE", "#CDA25E", "#B45E16"), "queimado": ("#5A4636", CARVAO[1], CARVAO[2])}[ponto]
    for u in us:
        e = max(1 - abs(u) ** 2.6, 0)
        h = .0105 + (H - .0105) * e ** .60
        f, t = .0035 + .0225 * e ** .55, .0030 + .0125 * e ** .7                   # barriga da frente e das costas
        zc = -.0050 + .0050 * u * u                                                  # crista
        s = ((u / .97 + 1) / 2 * NP) % 1 if pregado else 0
        s = 0 if abs(u) > .969 else s
        dente = (.0042 * (1 - s) if s > 0 else 0) if pregado else 0                  # serra: cada prega passa por cima da outra
        ond = .0012 * np.cos(s * pi2) if pregado else 0
        perfil = [(t * .0 - t * .82, 0), (-t, h * .20), (-t * .92, h * .45), (zc - .0052 - (t * .28), h * .66), (zc - .0020, h * .80), (zc - .0026, h * .97), (zc + .0002, h * 1.0 + ond),
                  (zc + .0036 + dente, h * .96 + ond), (zc + .0028 + dente * .7, h * .80), (zc + (f - zc) * .42 + dente * .28, h * .67), (f * .90, h * .48), (f, h * .20), (f * .86, 0), (f * .1, 0)]
        sec.append([(L * u, y, z) for z, y in perfil])
        for i, (z, y) in enumerate(perfil):
            k = mistura(cc[1], cc[0], suave(.0, .45, y / H) * (1 if 7 > i or i > 10 else ((.72 if i == 9 else .25) + (.28 if i == 9 else .75) * (dente / .0042 if s else 0))) if pregado else suave(0, .45, y / H))
            if ponto == "pronto":
                k = k + (linear(cc[2]) - k) * suave(.0125, .0060, y + .0015 * np.sin(u * 19))
            elif ponto == "queimado":
                k = k + (linear(cc[2]) - k) * suave(.020, .006, y + .003 * np.sin(u * 19))
            C.append(k)
    P, F = casca(sec, (.0012, .0012)); C = np.array(C + [C[0], C[-1]])
    if ponto == "pronto":
        C[[i for i in range(len(P)) if P[i][1] < .0005]] = linear("#8E420C")
    P = np.array(P); P[:, 1] = np.maximum(P[:, 1], 0)
    m.malha("atlas", P, F, cor=lambda q: C, lim=75 if not pregado else 48)
    ajusta(m, .085, .035, .04).exportar()


def jiaozi_liso(): _jiaozi("cru", False)


# ===== ARGENTINA: molho ===========================================================================
def chimichurri_potinho():
    def e(m, arv, R, y):
        r = np.random.default_rng(3); j = Junta()
        for k in range(34):
            t, q = k * 2.4, R * .92 * np.sqrt((k + .5) / 34); p, nn = pousa(arv, q * np.cos(t), q * np.sin(t))
            v = k % 6 == 2; s = r.uniform(.0030, .0050)
            Q, G = bloco(s, .0016, s * .62, 0, r, .25)
            j.poe(Q, G, "#D2280E" if v else "#F0E2B4" if k % 11 == 5 else ["#3E7A1E", "#5A9A2A", "#2C5E16"][k % 3], p + nn * .0005, alinha(nn + r.normal(0, .2, 3), r.uniform(0, 6)))
        j.solta(m, lim=60, faz_sombra=False)
    pote_molho("chimichurri_potinho", *(("#6E7E1A", "#465814") if b.LUZ_DO_JOGO else ("#98A62C", "#667A1E")), TOMATE, (.07, .035, .07), 2, .10, e).exportar()


# ===== ÁFRICA OCIDENTAL =============================================================================
def jollof_monte():
    m = comida("jollof_monte", .42, alcance=.02, sombra=.5)
    d = Domo(.142, .047, .132, p=2.2, q=.62, seed=4)
    j = Junta(); q = np.random.default_rng(7)
    P, F = d.malha(18, (1, .93, .78, .6, .4, .2))
    P = np.array(P) + q.normal(0, .0015, (len(P), 3)); P[:, 1] = np.maximum(P[:, 1], 0)
    tosta = lambda p: suave(.030, .012, np.hypot(p[0] - .030, p[2] - .040))       # o tostadinho do fundo da panela
    j.poe(P, F, np.array([mistura(mistura("#9E2C0A", "#D9561A", u), "#5A1E0C", tosta(p) * .8) for p, u in zip(P, q.uniform(0, 1, len(P)))]))
    j.solta(m, lim=8)
    j = Junta()
    for rho, t in d.espalha(104, 1.0, 5, .45):
        P, F = bola(.0046, .0088, .0046, 3, 1); p, n = d.ponto(rho, t), d.normal(rho, t)
        c = mistura(("#E2621E", "#CC4712", "#F07E34")[q.integers(3)], ("#6A260E", "#8A3812")[q.integers(2)], tosta(p) * .9)
        j.poe(np.array(P)[:, [1, 2, 0]], F, c, p + n * .0012, alinha(n + q.normal(0, .16, 3), q.uniform(0, 6.28)))
    for i, (rho, t) in enumerate(d.espalha(11, .88, 11)):
        j.poe(*bola(.0056, .0056, .0056, 7, 2), ("#5C9E22", "#78B436")[i % 2], d.ponto(rho, t) + d.normal(rho, t) * .0026, giro(0, i * 40, 20))
    for x, z, g, rx in ((-.018, -.004, 32, 8), (-.002, -.020, 78, -10)):           # duas folhas de louro
        a.folhinha(j, (x, altura(d, x, z) + .0085, z), giro(rx, g, 4), .052, .021, "#3E5E22", "#7E9A48", .12, 6)
    j.solta(m, lim=70)
    ajusta(m, .15, .055, .14).exportar()


def banana_terra_monte():
    m = comida("banana_terra_monte", .3, alcance=.012, sombra=.45)
    j = Junta(); topo = []
    for k, (x, y, z, rx, g, rz) in enumerate(((-.026, 0, .010, 0, 22, 0), (.000, 0, .017, 0, -12, 0), (.026, 0, .008, 0, 28, 0), (-.014, 0, -.014, 0, -20, 0), (.014, 0, -.015, 0, 14, 0), (-.010, .0074, .002, 8, 48, 8), (.013, .0076, .001, 5, -28, -9))):
        R = giro(rx, g, rz)
        fatia(j, roda(.0158, .0102, 14, .03, k), .0074, [(1, "#944610", 0), (.88, "#BC6414", 0), (.64, "#D98C22", 0)], "#7A360C", (x, y, z), R, "#B45C10", .93)
        topo.append((np.array([x, y, z]), R))
    j.solta(m, lim=50)
    j = Junta()
    for k, (p, R) in enumerate(topo):
        for i, (u, v, w) in enumerate(((-.0055, .0022, .0026), (.0045, -.0020, .0030))):          # caramelo
            g = k + i * 2; Q = [(u + x * np.cos(g) - z * np.sin(g), .0084, v + x * np.sin(g) + z * np.cos(g)) for x, z in roda(w, w * .62, 7, .1, k + i)]
            j.poe(Q, [(6, 5, 4, 3, 2, 1, 0)], "#A04E10", p, R)
    j.solta(m, faz_sombra=False)
    arv = pele(m)
    for x, z in ((-.013, .000), (.011, -.002), (.002, .021)):
        brilho(m, arv, x, z, .0011, 2.6, .4)
    ajusta(m, .08, .02, .06).exportar()


# ===== utensílio ================================================================================
def tampa_panela():
    """Tampa de vidro com aro de inox e pegador laranja."""
    m = Modelo("tampa_panela", (b.PASTA + "tampa_panela.glb") if b.PASTA else LOJA + "tampa_panela.glb",
               {"metal": ("#CBD3D8", .5, .28, None), "puxador": ("#E8621E", 0.0, .38, None), "vidro": ("#D3EDEA", 0.0, .06, None)}, sombra=.4, alcance=.05)
    if b.PASTA:
        m.caminho = type(m.caminho)(b.PASTA + "tampa_panela.glb")
    m.alfa["vidro"] = .34
    n = 30
    fora = [(.143, .0085), (.136, .0150), (.118, .0245), (.092, .0330), (.060, .0395), (.028, .0425), (.012, .0430)]
    m.torno("vidro", fora, lados=n, lim=60, faz_sombra=False)
    m.torno("metal", [(.1410, .0010), (.1470, 0), (.1500, .0020), (.1500, .0068), (.1485, .0092), (.1430, .0104), (.1395, .0098), (.1405, .0060), (.1410, .0010)], lados=n, lim=50)
    m.torno("metal", [(.0180, .0412), (.0190, .0432), (.0175, .0452), (.0085, .0462), (.0075, .0500)], lados=20, lim=50)
    m.torno("puxador", [(.0085, .0485), (.0130, .0500), (.0200, .0560), (.0215, .0610), (.0200, .0665), (.0140, .0695), (0, .0700)], lados=22, lim=60)
    m.torno("metal", [(.0062, .0420), (.0062, .0350), (.0045, .0335), (0, .0335)], lados=10, lim=50, vira=True) if False else None
    x, z = -.052, .070                   # respiro do vapor
    y = float(np.interp(np.hypot(x, z), [.060, .092], [.0395, .0330]))
    from pratos import torno_em
    torno_em(m, "metal", [(.0070, -.0004), (.0078, .0012), (.0062, .0022), (.0034, .0020), (.0030, .0006)], (x, y, z), alinha([x * 3, 1, z * 3]), lados=12, lim=50)
    ajusta(m, .30, .07, .30).exportar()


def _estados(f, nome, estados=b.ESTADOS):
    sai = []
    for e in estados:
        g = lambda e=e: f(e)
        g.__name__ = nome + "_" + e
        sai.append(g)
    return sai


COZINHAS = {
    "peru": [peixe_branco_bloco, ceviche_base, cebola_roxa_monte, batata_doce_rodelas, choclo_monte, limao_espremido],
    "tailandia": [macarrao_arroz_ninho, tamarindo_potinho, amendoim_potinho, padthai_monte],
    "eua": [*_estados(panqueca, "panqueca"), massa_panqueca_tigela, xarope_bordo_garrafa],
    "vietna": [*_estados(carne_fina, "carne_fina", ("crua", "cozida")), ervas_pho_monte],
    "grecia": [*_estados(espetinho, "espetinho"), tzatziki_potinho, oregano_potinho],
    "argentina": [empanada_disco, recheio_empanada_monte, empanada_lisa, *_estados(_empanada, "empanada"), chimichurri_potinho],
    "china": [jiaozi_disco, recheio_jiaozi_monte, jiaozi_liso, *_estados(_jiaozi, "jiaozi")],
    "africa_ocidental": [jollof_monte, banana_terra_monte],
    "loja": [tampa_panela],
}
TODOS = [f for c in COZINHAS.values() for f in c]
if __name__ == "__main__":
    args = sys.argv[1:]
    fila = TODOS
    if args and "/" in args[0]:
        i, n = map(int, args[0].split("/")); fila = TODOS[i::n]
    elif args:
        fila = [f for c, fs in COZINHAS.items() for f in fs if c in args or f.__name__ in args]
    for f in fila:
        try:
            f()
        except Exception as e:
            import traceback; traceback.print_exc(); print("FALHOU", f.__name__, repr(e)[:200])
