"""Cozinhas do Mundo, lote D: o segundo prato de cada cozinha (quesadilla, tortilla espanhola, kimbap, pastel de nata, samosa, lomo saltado,
gỏi cuốn, alfajor, manga com arroz, loukoumades, suya, mac & cheese).
Mesmas regras de pratos.py: um material só (`_atlas`), cor por vértice, pivô no centro da base, frente em +Z.
Uso (Blender como módulo): python fontes_blender/estudio/pratos_mundo_d.py [i/n | cozinha | ids...]
Os ícones destes modelos saem de icones_mundo_d.py."""
import sys
import numpy as np
import pratos_mundo_a as a
import pratos_mundo_b as b
import pratos_mundo_c as c
from base import linear, giro
from pratos import suave, Junta, bola, alinha, Domo, ajusta, LOUCA, LOUCA_DENTRO, TOMATE
from pratos_mundo_a import tira, risco
from pratos_mundo_b import (bloco, gira, fio, disco, redemoinho, pele, pousa, mancha, brilho, salpica, na_malha, altura, fatia, roda, ruido, pote_molho,
                            CARVAO, PETROLEO, MOSTARDA, SALVIA, pi2)
from pratos_mundo_c import mistura, comida, deitada, pedaco, cheio, recheio, moida, anel_cebola, _estados


# --- formas do lote ------------------------------------------------------------------------------
def pinta(P, fn):
    return np.array([fn(*p) for p in np.asarray(P)])


def bolo(m, perfil, cor, nl=36, raio=None, onda=None, lim=70):
    """Peça redonda e baixa (biscoito, tortilla, camada): perfil (raio, altura) de baixo pra cima, com cor por ponto."""
    P, F = gira(perfil, nl, raio); P = np.array(P)
    if onda:
        P[:, 1] += [onda(*p) for p in P]
    P, F = b.por_fora(P, F)
    j = Junta(); j.poe(P, F, pinta(P, cor)); j.solta(m, lim=lim)
    return P, F


def massinha(j, rx, ry, rz, cor, pos=(0, 0, 0), R=None, irreg=.05, seed=0, nl=16, na=8):
    """Bolinha irregular, sem ponta."""
    P, F = bola(1, 1, 1, nl, na); P = np.array(P)
    f = np.random.default_rng(seed).uniform(0, 6.28, 4)
    k = 1 + irreg * (np.sin(3.1 * P[:, 0] + f[0] + 1.3 * P[:, 1]) + np.sin(3.7 * P[:, 2] + f[1]) * .8 + np.sin(4.3 * P[:, 1] + f[2] + 2 * P[:, 0]) * .6)
    P = P * k[:, None] * [rx, ry, rz]
    return j.poe(P, F, pinta(P, cor) if callable(cor) else cor, pos, R)


def lasca(j, w, d, pos, R, r=None, seed=0, e=.0022, curva=5.0, borda="#D9A848", claro="#F3D988", miolo="#FAEAB4"):
    """Fatia fina de batata, meio curva."""
    q = roda(w, d, 10, .04, seed)
    P = [(x, e * .5 + curva * x * x, z) for x, z in q] + [(x * .90, e + curva * x * x * .9, z * .90) for x, z in q] + [(0, e, 0), (0, 0, 0)]
    F = [(i, (i + 1) % 10, 10 + (i + 1) % 10, 10 + i) for i in range(10)] + [(10 + i, 10 + (i + 1) % 10, 20) for i in range(10)] + [((i + 1) % 10, i, 21) for i in range(10)]
    P, F = b.por_fora(P, F)
    j.poe(deitada(P @ np.asarray(R).T + pos), F, np.array([linear(borda)] * 10 + [linear(claro)] * 10 + [linear(miolo), linear(borda)]))


def tigela_media(id, filete, c1, c2, amp=.5, alto=.0060, torce=5.5, bracos=1, rug=.34, seed=2):
    """Tigela de .12 com creme ou massa batida (a mesma da massa_panqueca)."""
    m = comida(id, rug, alcance=.05, sombra=.40)
    n = 28
    m.torno("atlas", [(0, .0025), (.026, .0025), (.028, 0), (.033, .001), (.046, .013), (.0555, .032)], lados=n, cor=LOUCA, lim=60)
    m.torno("atlas", [(.0555, .032), (.0580, .041)], lados=n, cor=filete)
    m.torno("atlas", [(.0580, .041), (.0600, .0480), (.0588, .050), (.0564, .0480), (.0525, .034)], lados=n, cor=LOUCA_DENTRO, lim=60)
    P, F, C, _ = redemoinho(.1095, alto, .1095, c1, c2, 24, (1, .9, .72, .52, .3), amp, bracos, torce, seed, .0385, 0)
    j = Junta(); j.poe(P, F, C); j.solta(m)
    return m


def bolhas(m, lista, claro, escuro, achata=.5):
    arv, j = pele(m), Junta()
    for x, z, s in lista:
        P, F = bola(s, s * achata, s, 9, 2); j.poe(P, F, np.array([mistura(escuro, claro, suave(-.001, s * achata, p[1])) for p in np.array(P)]), pousa(arv, x, z)[0])
    j.solta(m)


def cinta(j, arv, pts, larg, cores, sobe=.0006, s=1):
    """Fita colada na pele, vista de cima: pts (x, z), largura por ponto e um tom por trecho."""
    Q = np.array(pts, float); n = len(Q); T = np.gradient(Q, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True)
    B = np.stack([-T[:, 1], T[:, 0]], 1); L = np.broadcast_to(larg, n)
    def pr(q):
        p, nn = pousa(arv, q[0], q[1]); return None if p is None else p + nn * sobe
    for i in range(n - 1):
        V = [pr(Q[i] - B[i] * L[i] / 2), pr(Q[i]), pr(Q[i] + B[i] * L[i] / 2), pr(Q[i + 1] - B[i + 1] * L[i + 1] / 2), pr(Q[i + 1]), pr(Q[i + 1] + B[i + 1] * L[i + 1] / 2)]
        if any(v is None for v in V):
            continue
        V = np.array(V); V[[1, 4], 1] += sobe * .8
        F = [(0, 1, 4, 3), (1, 2, 5, 4)]
        if np.cross(V[1] - V[0], V[3] - V[0])[1] < 0:
            F = [f[::-1] for f in F]
        cr = cores[i % len(cores)]; cr = linear(cr) if isinstance(cr, str) else cr
        j.poe(V, F, np.array([cr * .88, cr * 1.08, cr * .88] * 2))


def salpica_grao(j, P, F, n, tam, cores, r, **kw):
    salpica(j, P, F, n, tam, cores, r, kw.pop("forma", (1.6, .62, .82)), 4, 1, **kw)


# ===== MÉXICO ===================================================================================
def queijo_oaxaca_monte():
    """Fios roliços e fofos deitados no monte: só o lombo deles existe, então toda normal olha pra cima
    (tira virada de lado, na luz do jogo, fica cinza)."""
    m = comida("queijo_oaxaca_monte", .5, alcance=.010, sombra=.22)
    r = np.random.default_rng(3); d = Domo(.084, .0185, .064, p=2.3, q=.62, seed=4)
    P, F = d.malha(20, (1, .9, .65, .3)); j = Junta()
    j.poe(P, F, np.array([mistura(*(("#C9A468", "#DBBF88") if b.LUZ_DO_JOGO else ("#E2BE78", "#F6DFA0")), suave(0, .012, p[1])) for p in P])); j.solta(m)["fixa"] = True
    j = Junta(); cores = ("#EED8AC", "#E4CA96", "#D9BB80", "#EBD3A2") if b.LUZ_DO_JOGO else ("#FFF1C9", "#FBE8B8", "#F6DFA0", "#FFECBE")
    lug = d.espalha(36, .95, 7, .50)
    for k, (rho, t) in enumerate(lug[::-1]):        # de fora pra dentro: os do meio passam por cima
        o, g = rho * np.array([np.cos(t), np.sin(t)]), r.normal(.35, .55); L, cv = r.uniform(.42, .60), r.choice([-1, 1]) * r.uniform(.10, .50)
        s = np.linspace(-1, 1, 6); u, v = np.array([np.cos(g), np.sin(g)]), np.array([-np.sin(g), np.cos(g)])
        q = o + np.outer(s * L, u) + np.outer(cv * (s * s - .4) * L + .05 * np.sin(s * 5 + k), v)
        R, T = np.clip(np.hypot(*q.T), .02, .93), np.arctan2(q[:, 1], q[:, 0]); w = .0030 * r.uniform(.85, 1.15)
        N = np.array([d.normal(x, y) for x, y in zip(R, T)]); V = np.array([d.ponto(x, y) for x, y in zip(R, T)]) + N * (.0004 + .0016 * suave(.95, .2, R) + .0010 * np.sin(s * 3 + k))[:, None]
        a.cordao(j, V, N, w, cores[k % 4], .58)
    j.P = [np.maximum(p, [-9, 0, -9]) for p in j.P]
    j.solta(m, faz_sombra=False)["fixa"] = True
    ajusta(m, .09, .024, .07).exportar()


def jalapeno_rodelas():
    m = comida("jalapeno_rodelas", .34, alcance=.010, sombra=.45)
    j = Junta()
    for k, (x, y, z, rx, rz, w) in enumerate(((-.0185, 0, .0085, 0, 0, .0112), (.0060, 0, .0130, 0, 0, .0105), (.0195, 0, -.0045, 0, 0, .0110), (-.0060, 0, -.0125, 0, 0, .0108), (-.0055, .0045, .0010, 9, 8, .0102), (.0110, .0046, .0035, 5, -12, .0098))):
        R = giro(rx, k * 50, rz)
        fatia(j, roda(w, w * .95, 12, .03, k), .0048, [(1, "#1F5E16", 0), (.86, "#A8CC5E", 0)], "#1C5814", (x, y, z), R, "#8FBE4C", .95)
        for i in range(3):               # três lojas, com as sementes
            t = i * pi2 / 3 + k
            Q = [(w * .38 * np.cos(t) + u * np.cos(t) - v * np.sin(t), .0059, w * .38 * np.sin(t) + u * np.sin(t) + v * np.cos(t)) for u, v in roda(w * .25, w * .23, 7)]
            j.poe(Q, [tuple(range(7))[::-1]], "#3E6E1C", (x, y, z), R)
            for s in (-1, 1):
                j.poe(*bola(.0014, .0007, .0010, 4, 1), "#FBF2CE", np.array([x, y, z]) + R @ [w * .40 * np.cos(t + s * .26), .0061, w * .40 * np.sin(t + s * .26)])
    j.solta(m, lim=45)
    ajusta(m, .06, .012, .05).exportar()


def quesadilla_dobrada():
    """Mesma dobra, orientação e origem da tapioca_dobrada: dobra em −Z, boca em +Z."""
    m = comida("quesadilla_dobrada", .5, alcance=.02, sombra=.42)
    R, rb = .100, .0085
    vs = np.array([-.985, -.80, -.50, -.21, -.13, -.06, 0, .06, .13, .24, .50, .78, .985])
    nu, nv = 12, len(vs) - 1
    jit = np.random.default_rng(3).normal(0, .0004, (nv + 1, nu + 1))
    def fn(u, v):
        k, i = int(round(v * nv)), int(round(u * nu)); w = vs[k]
        x = R * np.sin((2 * u - 1) * np.pi / 2) * np.sqrt(1 - w * w)
        l = w * R; g = np.clip(l / rb, -np.pi / 2, np.pi / 2)
        z, y = -rb * np.cos(g), rb + rb * np.sin(g)
        resto = max(abs(l) - rb * np.pi / 2, 0); z += resto
        if w > 0:
            q = resto / (R - rb * np.pi / 2)
            y += .0042 * np.sin(np.pi * min(q * 1.1, 1)) * (1 - (x / R) ** 2) + .0010 * np.sin(x * 80 + 1) * q - .0016 * q
        return (x, y + jit[k, i] * (w > .1), z)
    p = m.grade("atlas", lambda u, v: fn(1 - u, v), nu, nv, esp=.0036, lim=70)
    p["cor"] = lambda L: mistura("#C98A3C", "#EDC07A", .5 + .5 * ruido(L[:, 0], L[:, 2], .8))
    lo, hi = p["P"].min(0), p["P"].max(0); p["P"] = p["P"] - [0, lo[1], (lo[2] + hi[2]) / 2]
    arv, j = pele(m), Junta()
    for k, (x, z, q) in enumerate(((-.058, -.020, .0095), (-.026, .004, .0120), (.012, -.024, .0100), (.038, .002, .0110), (.068, -.024, .0075), (.006, .026, .0085), (-.052, .014, .0065), (-.020, -.034, .0065), (.050, -.036, .0060), (-.080, -.034, .0060), (.030, .030, .0050))):
        mancha(j, arv, x, z, q, "#7A3C12", "#B8712A", k, estica=1.35, gira_=k)
    j.solta(m, faz_sombra=False)
    zf = p["P"][:, 2].max(); j = Junta(); cq = lambda P: np.array([mistura("#DFA63A", "#FBE08C", suave(-.004, .004, q[1])) for q in P])
    arco = lambda t, q, y: np.array([q * np.cos(t), y, zf - .0985 + q * np.sin(t)])
    ts = np.radians(np.linspace(14, 166, 17)); r = np.random.default_rng(6)          # queijo derretido aparecendo em toda a boca
    pts = [arco(t, .0955 + r.uniform(-.0010, .0022), .0100 + r.uniform(-.0008, .0008)) for t in ts]
    P, F = fio(pts, r.uniform(.0048, .0068, 17), 6, .95, .6); y0 = np.repeat([q[1] for q in pts], 6)
    j.poe(P, F, np.array([mistura("#DFA63A", "#FBE08C", suave(-.004, .005, q[1] - y)) for q, y in zip(P, y0)]))
    for g, L in ((48, .013), (90, .018), (130, .012)):          # escorridos até o prato
        t = np.radians(g); u = np.array([np.cos(t), 0, np.sin(t)])
        o = arco(t, .0965, .0090)
        P, F = fio([o, o + u * .0040 + [0, -.0022, 0], o + u * .0052 + [0, -.0058, 0], o + u * (L * .5) + [0, -.0070, 0], o + u * L * .72 + [0, -.0066, 0]], [.0095, .0100, .0084, .0062, .0040], 8, .50, .8)
        j.poe(deitada(P), F, cq(P - [0, .0055, 0]))
    j.solta(m, lim=80)
    ajusta(m, .20, .028, .11).exportar()


# ===== ESPANHA ==================================================================================
def tortilla_esp(ponto):
    m = comida("tortilla_esp_" + ponto, {"cru": .22, "pronto": .42, "queimado": .7}[ponto], alcance=.02, sombra=.45)
    R, h = .095, .034
    raio = lambda t: 1 + .006 * np.sin(5 * t) + .005 * np.sin(8 * t + 1)
    perfil = [(0, 0), (.080, 0), (.0915, .0050), (R, .0130), (.0945, .0215), (.0905, .0285), (.0830, .0328), (.0700, h), (.045, h), (.021, h), (0, h)]
    if ponto == "cru":
        cor = lambda x, y, z: mistura("#DDA22E", "#F8DC7A", suave(.004, .034, y) * (.80 + .20 * ruido(x, z, .5)))
    elif ponto == "pronto":
        cor = lambda x, y, z: mistura(mistura("#D88F22", "#F0BE4C", suave(.016, .006, abs(y - .013) + .004)), mistura("#94561C", "#B9802E", .5 + .5 * ruido(x, z, .5)), suave(.0225, .0310, y))
    else:
        cor = lambda x, y, z: mistura(mistura("#6E4020", "#4A2C1C", suave(.004, .02, y)), mistura(CARVAO[0], CARVAO[1], .5 + .5 * ruido(x, z, .6)), suave(.020, .030, y))
    onda = lambda x, y, z: (.0007 * ruido(x, z, .55)) * (y > .030)
    bolo(m, perfil, cor, 34, raio, onda)
    arv, j, r = pele(m), Junta(), np.random.default_rng(5)
    if ponto == "cru":                   # fatias de batata boiando no ovo
        for k, (rho, t) in enumerate(Domo(1, 1, 1).espalha(16, .84, 3)):
            x, z = .088 * rho * np.cos(t), .088 * rho * np.sin(t); w = r.uniform(.0150, .0200); p, nn = pousa(arv, x, z)
            lasca(j, w, w * .74, p - nn * .0011, alinha(nn + r.normal(0, .035, 3), r.uniform(0, 6.28)), seed=k, e=.0026, curva=0, borda="#C48A20", claro="#F2D68A", miolo="#FCF0C8")
        for k in range(7):
            t, q = k * 2.4 + 1, .072 * np.sqrt((k + .5) / 7); p, nn = pousa(arv, q * np.cos(t), q * np.sin(t)); s = r.uniform(.0024, .0040)
            j.poe(*bola(s, s * .5, s, 7, 1), "#FCEBA6", p)
        j.solta(m, lim=50)
        brilho(m, arv, -.040, -.050, .0040, 3, -.8); brilho(m, arv, -.060, -.024, .0026, 2.4, -1.1)
    else:
        cc = ("#693412", "#86501C") if ponto == "pronto" else (CARVAO[2], CARVAO[0])
        for k, (rho, t) in enumerate(Domo(1, 1, 1).espalha(15, .82, 7)):
            mancha(j, arv, .084 * rho * np.cos(t), .084 * rho * np.sin(t), r.uniform(.0060, .0115), cc[0], cc[1], k, estica=1.5, gira_=k * 1.7, n=10)
        if ponto == "pronto":            # batata aparecendo na lateral
            for k in range(13):
                t = k * pi2 / 13 + r.uniform(-.1, .1); y = .010 + .008 * (k % 2)
                Q = np.array([(u, v, 0) for u, v in roda(.0095, .0024, 8)]); g = giro(0, 90 - np.degrees(t), 0)
                q0 = raio(t) * np.interp(y, [.005, .013, .0215], [.0915, .095, .0945]) + .0006
                V = np.array([(q0 * np.cos(t - q[0] / R), y + q[1], q0 * np.sin(t - q[0] / R)) for q in Q])
                f = tuple(range(8)); f = f if np.cross(V[1] - V[0], V[2] - V[0]) @ [np.cos(t), 0, np.sin(t)] > 0 else f[::-1]
                j.poe(V, [f], "#F8E2A0")
        j.solta(m, faz_sombra=False)
        if ponto == "pronto":
            brilho(m, arv, -.044, -.046, .0036, 3, -.8, cor="#F6CE84")
    ajusta(m, .19, .034, .19).exportar()


def batata_lascas_monte():
    m = comida("batata_lascas_monte", .36, alcance=.012, sombra=.5)
    r = np.random.default_rng(5); d = Domo(.062, .0130, .052, p=2, q=.7, seed=3)
    j = Junta(); j.poe(*d.malha(14, (1, .8, .4)), "#C9A050"); j.solta(m)
    j = Junta()
    for k, (rho, t) in enumerate(d.espalha(17, .96, 3)):
        w = r.uniform(.0112, .0142); n = d.normal(rho, t)
        lasca(j, w, w * .74, d.ponto(rho, t) + n * .0012, alinha(n + r.normal(0, .28, 3), r.uniform(0, 6.28)), seed=k)
    j.solta(m, lim=60)
    ajusta(m, .08, .025, .07).exportar()


def ovo_batido_tigela():
    m = tigela_media("ovo_batido_tigela", MOSTARDA, "#F9BE2C", "#E08E10", .55, .0050, 6.5, 2, .2)
    bolhas(m, ((.028, .012, .0046), (.022, .021, .0030), (-.032, .014, .0040), (-.010, .034, .0034), (.018, -.028, .0036), (.034, -.010, .0026), (-.026, -.020, .0030)), "#FFE48A", "#E89C18")
    arv = pele(m); brilho(m, arv, -.024, -.024, .0030, 2.8, -.7); brilho(m, arv, -.008, -.034, .0018, 2, -.4)
    ajusta(m, .12, .05, .12).exportar()


def aioli_potinho():
    def e(m, arv, R, y):                 # azeite, páprica e um dente de alho
        j = Junta()
        for k, (x, z, s) in enumerate(((.36, .30, .0040), (.10, .52, .0030), (-.50, .10, .0034), (.52, -.12, .0024), (-.18, -.50, .0028))):
            mancha(j, arv, x * R, z * R, s, "#B8961C", "#CFAE34", k, n=9, sobe=.0006)
        r = np.random.default_rng(3)
        for k in range(14):
            t, q = k * 2.4, R * .72 * np.sqrt((k + .5) / 14); p, nn = pousa(arv, q * np.cos(t), q * np.sin(t))
            j.poe(*bola(.0012, .0006, .0010, 4, 1), "#C2401A", p + nn * .0004, alinha(nn, k))
        j.solta(m, faz_sombra=False)
        P, F = gira([(0, 0), (.0054, .001), (.0078, .0055), (.0066, .0115), (.0032, .0168), (0, .0196)], 10); j = Junta()
        for x, z, g in ((-.16, -.06, 25), (.12, .10, 160)):
            j.poe(P * [1, 1, .8], F, np.array([mistura("#C9907E", "#FBF3E2", suave(.0, .006, p[1])) for p in P]), (x * R, y + .0050, z * R), giro(0, g, 0) @ giro(0, 0, 72))
        j.solta(m)
        j = Junta(); b.folhinha(j, pousa(arv, R * .34, -R * .36)[0] + [0, .0014, 0], giro(6, 40, 0), .0085, "#3F8A34"); j.solta(m, lim=60, faz_sombra=False)
    pote_molho("aioli_potinho", "#F7E3A0", "#D9B254", MOSTARDA, (.07, .035, .07), 5, .16, e).exportar()


# ===== COREIA ===================================================================================
def espinafre_tira():
    m = comida("espinafre_tira", .3, alcance=.010, sombra=.45)
    r = np.random.default_rng(4); j = Junta(); xs = np.linspace(-.095, .095, 11)
    for k, (y, z, w) in enumerate(((.0040, -.0040, .0040), (.0040, .0040, .0040), (.0085, .0, .0042), (.0060, .0015, .0040))):
        f = r.uniform(0, 6.28, 2)
        pts = [(x * (.97 + .03 * (k % 2)), y + .0011 * np.sin(x * 90 + f[0]), z + .0016 * np.sin(x * 70 + f[1])) for x in xs]
        rr = w * (1 + .22 * np.sin(xs * 130 + f[0])); rr[[0, -1]] *= .6
        P, F = fio(pts, rr, 6, .8, None)
        j.poe(deitada(P), F, np.array([linear(("#1F5A1E", "#2C6E24", "#38802C", "#A6C46A")[k]) * (.75 + .4 * suave(-.003, .003, P[i][1] - pts[i // 6][1])) for i in range(len(P))]))
    for k, x in enumerate(np.linspace(-.078, .078, 9)):          # folhas murchas dobradas por cima
        a.folhinha(j, (x, .0112, (.0022, -.0022)[k % 2]), giro(r.uniform(-14, 14), (18, -16, 8)[k % 3], r.uniform(-4, 4)), .031, .0125, ("#2A6A22", "#3A8630", "#1E541C")[k % 3], "#7DB356", .10, 4)
    j.solta(m, lim=70)
    ajusta(m, .19, .014, .016).exportar()


def cenoura_tira():
    m = comida("cenoura_tira", .4, alcance=.010, sombra=.45)
    j = Junta(); r = np.random.default_rng(2)
    for k, (y, z, L, dx) in enumerate(((.0021, -.0040, .182, -.003), (.0021, .0004, .186, .002), (.0021, .0046, .180, .000), (.0062, -.0021, .184, .003), (.0062, .0024, .186, -.002), (.0100, .0002, .176, .001))):
        P, F = bloco(L, .0043, .0043, .0009)
        P[:, 1] += .0006 * np.sin(P[:, 0] * 40 + k); P[:, 2] += .0010 * np.sin(P[:, 0] * 26 + k * 2)
        cc = linear(("#D9600E", "#E87A1E", "#CC520A")[k % 3]); j.poe(deitada(P @ giro(0, r.uniform(-.6, .6), 0).T + [dx, y, z]), F, np.array([cc * (.85 + .3 * suave(-.002, .002, p[1])) for p in P]))
    j.solta(m, lim=40)
    ajusta(m, .19, .012, .012).exportar()


def danmuji_tira():
    m = comida("danmuji_tira", .22, alcance=.010, sombra=.45)
    xs = np.linspace(-.095, .095, 19); q = np.array([(-.0050, 0), (.0050, 0), (.0060, .0012), (.0060, .0100), (.0048, .0120), (-.0048, .0120), (-.0060, .0100), (-.0060, .0012)])
    sec = [[(x, y + (.0007 * (-1) ** i if y > .009 and 0 < i < 18 else 0), z * (.90 if i in (0, 18) else 1)) for z, y in q] for i, x in enumerate(xs)]       # em cima, a ondinha do cortador
    P, F = a.casca(sec); j = Junta()
    j.poe(P, F, np.array([mistura("#D9A206", "#FFD61E", suave(.001, .011, p[1])) * (1 if i // 8 % 2 else .93) for i, p in enumerate(P)])); j.solta(m, lim=30)
    j = Junta()
    for x in (-.058, .010, .066):
        j.poe([(x - .012, .01235, -.0032), (x + .012, .01235, -.0036), (x + .013, .01235, -.0022), (x - .011, .01235, -.0018)], [(3, 2, 1, 0)], "#FFF0A0")
    j.solta(m, faz_sombra=False)
    ajusta(m, .19, .012, .012).exportar()


# ===== PORTUGAL ==================================================================================
def massa_folhada_rolinho():
    """Rodela de massa folhada em pé no corte: a espiral aparece em cima."""
    m = comida("massa_folhada_rolinho", .5, alcance=.012, sombra=.45)
    R, h, V, n = .0275, .040, 3.6, 58; passo = (R - .0030) / V; e = passo * .74
    j = Junta(); P, C = [], []
    for k in range(n + 1):
        t = pi2 * V * k / n; q = .0030 + passo * V * k / n; alto = h - .0050 * suave(.010, R, q) + .0007 * np.sin(t * 2.3)
        u = np.array([np.cos(t), 0, np.sin(t)])
        for d_, y, cr in ((-e / 2, .001, "#B47E38"), (-e / 2, alto - .0018, "#C08838"), (0, alto, "#FBE8BE"), (e / 2, alto - .0018, "#E0B064"), (e / 2, h * .52, "#F3D79C"), (e / 2, .001, "#D9AA60")):
            P.append(u * max(q + d_, .0004) + [0, y, 0]); C.append(linear(cr))
    F = [(6 * k + i, 6 * k + i + 1, 6 * k + 7 + i, 6 * k + 6 + i) for k in range(n) for i in range(5)] + [tuple(range(6)), tuple(range(6 * n, 6 * n + 6))[::-1]]
    P = np.array(P); f = F[2 + 5 * (n // 2)]
    if np.cross(P[f[1]] - P[f[0]], P[f[2]] - P[f[0]])[1] < 0:
        F = [f[::-1] for f in F]
    j.poe(P, F, np.array(C)); j.solta(m, lim=70)
    m.torno("atlas", [(0, 0), (R - passo * 1.2, 0), (R - passo * 1.2, .004), (R - passo * 1.25, h - .0075), (0, h - .0060)], lados=18, cor="#A86E2C", lim=50)
    ajusta(m, .055, .04, .055).exportar()


def nata_forminha():
    """Pastel de nata: creme liso e chato em y = .036, raio .046 (o jogo pinta as queimadinhas por cima)."""
    m = comida("nata_forminha", .42, alcance=.02, sombra=.45)
    n = 36; j = Junta()
    # casca em folhas: três degraus por fora e a boca irregular
    onda = lambda t, k: 1 - .5 * (1 + np.sin(11 * t + k * 1.7)) * .022 - .5 * (1 + np.sin(17 * t + k)) * .012
    an = [(.0440, 0, "#A8621E"), (.0490, .0030, "#BE7626"), (.0535, .0120, "#DDA048"), (.0520, .0135, "#A05A18"), (.0580, .0240, "#E2A850"), (.0562, .0255, "#A8621C"), (.0628, .0370, "#E8B25A"), (.0608, .0382, "#AE681E"),
          (.0650, .0440, "#EDBB66"), (.0625, .0450, "#F6D088"), (.0565, .0438, "#C27A2A"), (.0535, .0446, "#F0C070"), (.0482, .0420, "#CE8A34"), (.0458, .0352, "#C98A36")]
    P, C = [(0, 0, 0)], [linear("#A8621E")]
    for k, (q, y, cr) in enumerate(an):
        for i in range(n):
            t = i * pi2 / n; w = onda(t, k // 2) if 2 <= k < 13 else 1
            yy = y + (.0010 * np.sin(9 * t + k) - .0010 if 8 <= k <= 11 else 0)
            P.append((q * w * np.cos(t), yy, q * w * np.sin(t))); C.append(linear(cr) * (1 + .12 * np.sin(7 * t + k * 2.2)))
    F = [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)] + [(1 + k * n + (i + 1) % n, 1 + k * n + i, 1 + (k + 1) * n + i, 1 + (k + 1) * n + (i + 1) % n) for k in range(len(an) - 1) for i in range(n)]
    P = np.array(P); j.poe(P, F, np.array(C)); j.solta(m, lim=50)
    m.torno("atlas", [(.0466, .0360), (.030, .0360), (0, .0360)], lados=n, lim=60, cor=lambda L: mistura("#F6D982", "#EBBE58", suave(.036, .0466, np.hypot(L[:, 0], L[:, 2]))))
    ajusta(m, .13, .045, .13).exportar()


def creme_nata_tigela():
    m = tigela_media("creme_nata_tigela", PETROLEO, "#FBE7A2", "#E6BC58", .62, .0075, 5.0, 2, .24, 4)
    arv, j = pele(m), Junta()            # casquinha de limão e pau de canela
    pts = []
    for k in range(10):
        t = .3 + k * .42; q = .0105 + .0006 * k; p = np.array([.018 + q * np.cos(t), 0, .012 + q * np.sin(t)]); p[1] = pousa(arv, p[0], p[2])[0][1] + .0028 + .0012 * np.sin(k); pts.append(p)
    tira(j, pts, .0032, .0011, ["#F6C81E", "#FFE04A"] * 5, 5)
    g = giro(0, 32, 0); o = np.array([-.020, .0482, -.004])
    for s in (-1, 1):
        P, F = fio([o + g @ [-.024, 0, s * .0028], o + g @ [.024, 0, s * .0028]], .0036, 8, 1, None); j.poe(P, F, np.array([mistura("#5E2A10", "#A35A28", suave(.045, .052, p[1])) for p in P]))
    j.solta(m, lim=60)
    brilho(m, arv, -.012, .034, .0024, 2.6, .3)
    ajusta(m, .12, .05, .12).exportar()


def po(m, d, c1, c2, r, n=30, tam=.0016):
    """Pó amontoado: cobre a base do cheio() com relevo fino e grumos."""
    P, F = d.malha(24, (1, .84, .62, .4, .2)); P = np.array(P); P[:, 1] += .0006 + .0011 * ruido(P[:, 0], P[:, 2], 2.0)
    j = Junta(); j.poe(P, F, np.array([mistura(c2, c1, .5 + .5 * ruido(p[0], p[2], 2.0)) for p in P])); j.solta(m)
    j = Junta(); salpica(j, P, F, n, tam, [c1, c2], r); j.solta(m, lim=70)


def canela_potinho():
    m, d, r = cheio("canela_potinho", PETROLEO, "#7A3814", .0070, 5, .7)
    po(m, d, "#8E4C24", "#663214", r, 22)
    j = Junta()
    for x, z, g, L in ((-.02, .10, 24, .021), (.10, -.24, -30, .019)):         # paus de canela enrolados
        A = giro(0, g, 0); o = np.array([x * d.w, altura(d, x * d.w, z * d.d) + .0040, z * d.d])
        for s in (-1, 1):
            P, F = fio([o + A @ [-L, 0, s * .0026], o + A @ [L, 0, s * .0026]], .0034, 9, 1, None)
            j.poe(P, F, np.array([mistura("#5A2A10", "#B0683A", suave(-.003, .003, p[1] - o[1])) for p in P]))
            for e in (-1, 1):            # miolo escuro na ponta
                q = o + A @ [e * (L + .0002), 0, s * .0026]
                V = np.array([q + A @ [0, .0019 * np.sin(t), .0019 * np.cos(t)] for t in np.arange(7) * pi2 / 7]); f = tuple(range(7))
                j.poe(V, [f if np.cross(V[1] - V[0], V[2] - V[0]) @ (A @ [e, 0, 0]) > 0 else f[::-1]], "#3E1C0C")
    j.solta(m, lim=60)
    ajusta(m, .07, .035, .07).exportar()


# ===== ÍNDIA =====================================================================================
def samosa_disco():
    m = comida("samosa_disco", .62, alcance=.012, sombra=.35)
    forma = lambda t: tuple(.075 * (1 + .006 * np.sin(5 * t) + .005 * np.sin(8 * t + 1)) * np.array([np.cos(t), np.sin(t)]))
    alt = lambda x, z, q: .005 * (.86 + .10 * ruido(x, z, .6) + .06 * suave(.8, .95, q)) * (1 if q < .99 else .9)
    P, F, C = disco(forma, alt, lambda x, z, q, y: mistura("#DDBB7C", "#EED8A8", .5 + .5 * ruido(x, z, .6)) * (1 - .10 * (q > .93)), "#C9A05E", 36, (.965, .88, .66, .36), .97)
    j = Junta(); j.poe(P, F, C); j.solta(m, lim=70)
    arv, j, r = pele(m), Junta(), np.random.default_rng(3)
    for k, (rho, t) in enumerate(Domo(1, 1, 1).espalha(22, .90, 5)):        # sementinhas de ajowan
        p, nn = pousa(arv, .073 * rho * np.cos(t), .073 * rho * np.sin(t)); g = r.uniform(0, 6.28)
        Q = [p + nn * .0004 + np.array([x * np.cos(g) - z * np.sin(g), 0, x * np.sin(g) + z * np.cos(g)]) for x, z in roda(.0021, .0009, 6)]
        j.poe(Q, [(5, 4, 3, 2, 1, 0)], ["#8A6A34", "#A8854A"][k % 2])
    j.solta(m, faz_sombra=False)
    ajusta(m, .15, .005, .15).exportar()


def batata_ervilha_monte():
    def erv(j, d, rho, t, r):
        P, F = bola(.0042, .0042, .0042, 7, 3); n = d.normal(rho, t); j.poe(P, F, np.array([linear("#5E9E26") * (.75 + .5 * suave(-.004, .004, p[1])) for p in P]), d.ponto(rho, t) + n * .0022)
    pim = lambda j, d, rho, t, r: pedaco(j, d, rho, t, (.0040, .0028, .0034), "#C8321A", r, .15, 0, .6)
    fol = lambda j, d, rho, t, r: b.folhinha(j, d.ponto(rho, t) + d.normal(rho, t) * .0042, alinha(d.normal(rho, t) + [0, .5, 0], r.uniform(0, 6)), .0066, "#3F8A2E")
    recheio("batata_ervilha_monte", (.07, .025, .05), "#B8801C", [(19, moida(.0062, ("#E8B43A", "#D99E26", "#F2C85A"))), (9, erv), (2, pim), (3, fol)], 5)


def samosa(ponto):
    """Pirâmide gordinha de três quinas; a aresta da frente (+Z) é a emenda beliscada."""
    m = comida("samosa_" + ponto, .34 if ponto == "pronto" else .55, alcance=.018, sombra=.45)
    c1, c2, c3 = {"cru": ("#F0D8A6", "#D9B272", "#C99C58"), "pronto": ("#D08A34", "#A8581A", "#E8B05A"), "queimado": (CARVAO[1], CARVAO[2], "#5C4636")}[ponto]
    nl, H = 36, .045; ts = np.arange(nl) * pi2 / nl
    def lado(t, k):                      # triângulo de quinas redondas: k = 0 redondo, 1 pontudo; quinas em +Z e atrás
        g = ((t - np.pi / 2 + np.pi / 3) % (pi2 / 3)) - np.pi / 3
        tri = .5 / np.cos(g - np.sign(g) * np.pi / 3) if g else 1.0
        return (tri ** -8 + (.62 + .38 * k) ** -8 * 1.0) ** (-1 / 8) if False else tri ** k * .80 ** (1 - k)
    aneis = [(.72, 0, .80), (.90, .0008, .84), (.985, .0050, .86), (.97, .0105, .88), (.86, .0190, .90), (.69, .0275, .90), (.49, .0345, .86), (.29, .0400, .74), (.12, .0438, .4)]
    P, C = [(0, 0, -.004)], [linear(c2)]
    for q, y, k in aneis:
        for t in ts:
            rr = .050 * q * lado(t, k); x, z = rr * np.cos(t), rr * np.sin(t) - .004 * (1 - y / H)
            barriga = 1 + .10 * np.sin(np.pi * y / H) * (1 - np.clip((lado(t, 1) - .5) * 2, 0, 1))      # faces estufadas
            P.append((x * barriga, y, z * barriga)); u = suave(.0, .040, y); s = .5 + .5 * ruido(x + y, z - y, .7)
            C.append(mistura(mistura(c2, c1, .35 + .65 * s), c3, suave(.62, 1, lado(t, 1)) * .8) * (.88 + .16 * u))
    P.append((0, H, 0)); C.append(linear(c3)); u = len(P) - 1
    F = [(0, 1 + i, 1 + (i + 1) % nl) for i in range(nl)] + [(1 + k * nl + (i + 1) % nl, 1 + k * nl + i, 1 + (k + 1) * nl + i, 1 + (k + 1) * nl + (i + 1) % nl) for k in range(len(aneis) - 1) for i in range(nl)]
    F += [(1 + (len(aneis) - 1) * nl + (i + 1) % nl, 1 + (len(aneis) - 1) * nl + i, u) for i in range(nl)]
    P, F = b.por_fora(P, F); j = Junta(); j.poe(P, F, np.array(C)); j.solta(m, lim=75)
    j = Junta(); zy = [(max(p[2] for p in P[1 + k * nl:1 + (k + 1) * nl]), y) for k, (q, y, _) in enumerate(aneis)][2:]
    zs, ys = np.array([q[0] for q in zy]), np.array([q[1] for q in zy])
    for k in range(9):                   # beliscões: gominhos deitados, um por cima do outro
        y = .0050 + .0345 * k / 8; z = np.interp(y, ys, zs); f = 1 - .045 * k
        Q, G = bola(.0074 * f, .0030, .0052 * f, 7, 2); inc = np.degrees(np.arctan2(zs[0] - zs[-1], ys[-1] - ys[0]))
        j.poe(deitada(np.array(Q) @ (giro(-inc, 0, 0) @ giro(0, 0, 38)).T + [0, y, z - .0004]), G, np.array([mistura(c2, c3, suave(-.001, .0045, q[2])) for q in np.array(Q)]))
    j.solta(m)
    arv = pele(m)
    if ponto == "pronto":                # bolhinhas da fritura
        j, r = Junta(), np.random.default_rng(4)
        for k, (x, y, s) in enumerate(((-.018, .012, .0032), (-.012, .024, .0026), (.016, .016, .0034), (.010, .029, .0022), (.026, .008, .0024), (-.028, .007, .0024), (-.022, .020, .0018), (.020, .024, .0018))):
            p, nn = pousa(arv, x, y, "z")
            if p is not None:
                Q, G = bola(s, s * .40, s, 8, 2); j.poe(Q, G, np.array([mistura("#A8581A", "#D9963E", suave(-.0004, s * .38, q[1])) for q in np.array(Q)]), p, alinha(nn))
        j.solta(m)
    ajusta(m, .09, .045, .075).exportar()


# ===== PERU ======================================================================================
def lomo_monte():
    m = comida("lomo_monte", .2, alcance=.02, sombra=.5)
    d = Domo(.140, .030, .130, p=2.3, q=.62, seed=5)
    r = np.random.default_rng(4)
    j = Junta()                          # molho escuro que escorre no pé
    P, F, C = disco(lambda t: (.0745 * (1 + .03 * np.sin(4 * t)) * np.cos(t), .0695 * (1 + .03 * np.sin(5 * t + 1)) * np.sin(t)), lambda x, z, q: .0042 * (1 if q < .97 else .7), lambda x, z, q, y: linear("#4A1E0C"), "#35140A", 22, (.93,), .97)
    j.poe(P, F, C); P, F = d.malha(16, (1, .8, .4)); j.poe(P, F, "#4A200E"); j.solta(m)
    j = Junta()
    for k, (rho, t) in enumerate(d.espalha(12, .86, 3)):
        p = d.ponto(rho, t) + d.normal(rho, t) * .0045
        a._tira_carne(j, p, r.uniform(0, 180), r.uniform(.040, .050), .0088, .0056, ("#64341C", "#452010", "#8E5630"), r, .0030, 6, 4)
    for k, (rho, t) in enumerate(((.62, 1.2), (.55, 2.9), (.66, 4.4), (.60, 5.7), (.18, .6))):          # gomos de tomate
        n = d.normal(rho, t); Q, G = bola(.0150, .0068, .0070, 7, 2); Q = np.array(Q); Q[:, 1] += .0055 * (1 - (Q[:, 0] / .015) ** 2)
        j.poe(Q, G, np.array([mistura("#B0200E", "#EE5232", suave(-.002, .011, q[1])) for q in Q]), d.ponto(rho, t) + n * .0065, alinha(n + r.normal(0, .15, 3), r.uniform(0, 6.28)))
    for k, (rho, t) in enumerate(((.46, .5), (.40, 2.0), (.52, 3.6), (.44, 5.1), (.80, 1.9))):          # cebola roxa
        n = d.normal(rho, t); R = alinha(n + r.normal(0, .15, 3), r.uniform(0, 6.28))
        anel_cebola(j, d.ponto(rho, t) + n * .0115 - R @ np.array([.0105, 0, 0]), R, .0135, -1.2, 1.2, .0042, .0062, nl=6)
    for k, (rho, t) in enumerate(((.25, 1.5), (.50, 4.0), (.62, .2), (.70, 2.4), (.30, 4.9))):
        b.folhinha(j, d.ponto(rho, t) + d.normal(rho, t) * .0165, alinha(d.normal(rho, t) + [0, 1, 0], k * 1.3), .0110, "#3F9A2E")
    j.solta(m, lim=65)
    ajusta(m, .15, .05, .14).exportar()


def fritas_lomo_monte():
    m = comida("fritas_lomo_monte", .5, alcance=.014, sombra=.5)
    r = np.random.default_rng(8); j = Junta()
    lug = [(-.004, .0048, -.022, 6), (.002, .0048, -.008, -8), (-.003, .0048, .007, 5), (.003, .0048, .021, -6), (-.026, .0145, .001, 78), (-.008, .0145, -.002, 97), (.012, .0145, .003, 84), (.029, .0145, -.001, 100), (-.004, .0240, -.010, 18), (.004, .0240, .006, -24), (.0, .0290, -.002, 62)]
    for k, (x, y, z, g) in enumerate(lug):
        L = r.uniform(.060, .072) * (.80 if 4 <= k < 8 else 1) * (.8 if k > 7 else 1); P, F = bloco(L, .0092, .0092, .0014, r, .05); P[:, 1] += .0012 * np.cos(P[:, 0] * 45)
        C = np.array([mistura(mistura("#D08A22", "#F6CC5C", suave(-.004, .004, p[1])), "#B8661A", suave(L * .40, L * .5, abs(p[0])) * .75) for p in P])
        j.poe(P, F, C, (x, y, z), giro(r.uniform(-3, 3), g, r.uniform(-3, 3)))
    j.solta(m, lim=40)
    ajusta(m, .09, .03, .07).exportar()


# ===== VIETNÃ ====================================================================================
def papel_arroz():
    m = comida("papel_arroz", .3, alcance=.012, sombra=.3)
    R, h = .105, .0034; raio = lambda t: 1 + .004 * np.sin(6 * t) + .003 * np.sin(11 * t + 1)
    bolo(m, [(0, 0), (R * .985, 0), (R, h * .5), (R * .985, h), (R * .9, h), (0, h)], lambda x, y, z: mistura("#F1EFE4", "#C9C6B2", suave(.092, .105, np.hypot(x, z))), 40, raio)
    j = Junta(); w = .0008
    for q, dy in ((0, .0002), (1, .0004)):          # trama da esteira de bambu marcada no papel
        for s in np.linspace(-.086, .086, 11):
            c_ = np.sqrt((R * .95) ** 2 - s * s); V = [(-c_, h + dy, s - w), (c_, h + dy, s - w), (c_, h + dy, s + w), (-c_, h + dy, s + w)]
            V = [(z, y, x) for x, y, z in V] if q else V
            j.poe(np.array(V) @ giro(0, 45, 0).T, [(0, 1, 2, 3) if q else (3, 2, 1, 0)], ("#BDB9A2" if q else "#C9C5AE") if b.LUZ_DO_JOGO else "#ABA68A")
    j.solta(m, faz_sombra=False)
    ajusta(m, .21, .004, .21).exportar()


def goi_cuon():
    """Rolo de papel de arroz ao longo de Z, com o recheio aparecendo por cima."""
    m = comida("goi_cuon", .16, alcance=.016, sombra=.42)
    zs = np.array([-.080, -.0775, -.070, -.050, -.025, 0, .025, .050, .070, .0775, .080]); fs = np.array([.62, .84, .97, 1, 1.01, 1, 1.01, 1, .97, .84, .62])
    ts = np.arange(18) * pi2 / 18
    sec = [[(.025 * f * np.sign(np.cos(t)) * abs(np.cos(t)) ** .90, .0225 + .0225 * f * np.sign(np.sin(t)) * abs(np.sin(t)) ** .85, z) for t in ts] for z, f in zip(zs, fs)]
    P, F = a.casca(sec, (.001, .001)); P = np.array(P)
    dentro = lambda x, y, z: mistura("#B4C2A0", "#E9E7D6", .60 + .45 * np.sin(z * 90 + x * 160))          # o recheio adivinhado por baixo do papel
    j = Junta(); j.poe(P, F, np.array([mistura("#D5D3C2", dentro(*p), suave(.004, .034, p[1])) for p in P])); j.solta(m, lim=80)
    arv, j = pele(m), Junta()
    for k in range(9):                   # macarrão
        x = -.018 + .0045 * k; pts = [(x + .0022 * np.sin(z * 120 + k * 2), z) for z in np.linspace(-.066, .066, 9)]
        cinta(j, arv, pts, .0020, ["#FBFAF4"], .0003)
    for k, (x, z, g) in enumerate(((.0060, -.068, .3), (-.0080, -.024, 2.6), (.0090, -.022, .6), (-.0080, .024, 2.4), (.0090, .026, .5), (-.0040, .068, 2.9))):      # folhas
        mancha(j, arv, x, z, .0062, "#4E9A3C", "#8CBE78", k, estica=2.0, gira_=g, n=10, sobe=.0009)
    for k, z0 in enumerate((-.047, 0, .047)):          # três camarões em C
        t = np.radians(np.linspace(-150, 95, 9)); q = .0126
        pts = [(q * np.cos(u) * 1.0 - .0005, z0 + q * np.sin(u)) for u in t]
        cinta(j, arv, pts, [.0052, .0104, .0122, .0124, .0116, .0104, .0090, .0072, .0046], ["#EE7A3E", "#F9B48A"], .0016)
        p0, p1 = np.array(pts[-1]), np.array(pts[-2]); v = (p0 - p1) / np.linalg.norm(p0 - p1)
        cinta(j, arv, [p0, p0 + v * .0032, p0 + v * .0064], [.0046, .0096, .0116], ["#DE4E22"], .0016)
    j.solta(m, faz_sombra=False)
    brilho(m, arv, -.0165, -.030, .0013, 4.5, 1.57); brilho(m, arv, -.0165, .040, .0011, 3.5, 1.57)
    ajusta(m, .05, .045, .16).exportar()


# ===== ARGENTINA =================================================================================
def alfajor_base():
    m = comida("alfajor_base", .75, alcance=.015, sombra=.42)
    R, h = .065, .018
    cor = lambda x, y, z: mistura(mistura("#E2C08A", "#F2DDB6", suave(0, .014, y) * (.75 + .25 * ruido(x, z, .7))), "#DDB673", suave(.050, .064, np.hypot(x, z)) * (.75 if y > .012 else .45))
    bolo(m, [(0, 0), (.058, 0), (.0640, .0030), (R, .0085), (.0640, .0138), (.0600, .0168), (.052, h), (.036, h), (.018, h), (0, h)], cor, 34, lambda t: 1 + .004 * np.sin(7 * t) + .004 * np.sin(4 * t + 1), lambda x, y, z: .0004 * ruido(x, z, .8) * (y > .016))
    arv, j, r = pele(m), Junta(), np.random.default_rng(3)
    for k in range(12):                  # furinhos do garfo
        t, q = k * pi2 / 12, .036
        if k % 2: q = .020
        mancha(j, arv, q * np.cos(t), q * np.sin(t), .0018, "#B98A4A", "#CFA362", k, n=7)
    for k, (x, z, g, L) in enumerate(((.048, .024, 1.2, .010), (-.046, -.030, .5, .011), (-.020, .050, 2.6, .009))):          # rachadinhas
        pts = [(x + (s - .5) * L * np.cos(g) + .0012 * (-1) ** i, z + (s - .5) * L * np.sin(g)) for i, s in enumerate(np.linspace(0, 1, 5))]
        cinta(j, arv, pts, [.0003, .0011, .0013, .0010, .0003], ["#C79A58"], .0004)
    j.solta(m, faz_sombra=False)
    ajusta(m, .13, .018, .13).exportar()


def doce_leite_camada():
    m = comida("doce_leite_camada", .2, alcance=.015, sombra=.42)
    R, h = .065, .014
    raio = lambda t: .955 + .032 * np.sin(9 * t) + .013 * np.sin(5 * t + 1)
    on = lambda x, y, z: (.0009 * np.sin(3 * np.arctan2(z, x) + np.hypot(x, z) * 260) * suave(.060, .045, np.hypot(x, z))) * (y > .012)
    cor = lambda x, y, z: mistura("#6E3410", "#AE6C2E", suave(.001, .0135, y) * (.80 + .20 * np.sin(3 * np.arctan2(z, x) + np.hypot(x, z) * 260)))
    bolo(m, [(0, 0), (.058, 0), (.0640, .0022), (R, .0062), (.0632, .0105), (.0580, .0134), (.050, h), (.038, h), (.026, h), (.013, h), (0, h)], cor, 45, raio, on, 80)
    arv = pele(m); brilho(m, arv, -.030, -.034, .0034, 3.2, -.8, cor="#FBE0AC"); brilho(m, arv, .040, -.020, .0020, 2.4, .9, cor="#FBE0AC")
    ajusta(m, .13, .014, .13).exportar()


# ===== TAILÂNDIA =================================================================================
def _arroz(m, P, F, n, r, seed_cor=("#FBF7EC", "#EFE7D2", "#F6F0E0")):
    j = Junta(); P = np.array(P); alto = P[:, 1].max()
    j.poe(P, F, np.array([mistura("#CDC2A4", "#EDE5D0", suave(0, alto * .8, p[1])) for p in P])); j.solta(m)
    j = Junta(); salpica(j, P, F, n, .0036, list(seed_cor), r, (1.35, .62, .82), 6, 1, afunda=.12); j.solta(m, lim=180)


def arroz_glutinoso_bola():
    m = comida("arroz_glutinoso_bola", .24, alcance=.014, sombra=.45)
    P, F = bola(.0258, .0215, .0258, 14, 6); P = np.array(P); P[:, 1] = np.maximum(P[:, 1], -.0165) + .0165
    P *= 1 + .03 * np.sin(P[:, [2]] * 150 + 1)
    _arroz(m, P, F, 78, np.random.default_rng(3)); ajusta(m, .055, .045, .055).exportar()


def arroz_glutinoso_montinho():
    m = comida("arroz_glutinoso_montinho", .22, alcance=.016, sombra=.45)
    d = Domo(.084, .031, .069, p=2.5, q=.55, seed=3, irreg=.02); P, F = d.malha(18, (1, .95, .82, .6, .35))
    r = np.random.default_rng(5); _arroz(m, P, F, 88, r)
    j = Junta()                          # feijãozinho mungo torrado
    for k, (rho, t) in enumerate(d.espalha(9, .60, 4)):
        n = d.normal(rho, t); j.poe(*bola(.0027, .0017, .0021, 6, 1), ("#E2A21E", "#C9820E")[k % 2], d.ponto(rho, t) + n * .0036, alinha(n, k))
    j.solta(m)
    ajusta(m, .09, .035, .075).exportar()


def manga_fatias_monte():
    """Meia manga fatiada e aberta em leque."""
    m = comida("manga_fatias_monte", .26, alcance=.016, sombra=.45)
    j = Junta(); n = 9
    for k in range(n):
        s = -1 + 2 * k / (n - 1); f = np.sqrt(1 - (s * .80) ** 2)
        W, H, e = .0345 * f, .0245 * f ** .8, .0062
        t = np.linspace(0, np.pi, 11); q = [(W * np.cos(u), H * np.sin(u) ** .82) for u in t]              # corte em D
        P = [(-e / 2, y, z) for z, y in q] + [(e / 2, y * .97, z * .97) for z, y in q] + [(-e / 2, H * .35, 0), (e / 2, H * .35, 0)]
        N = len(q); F = [(i, i + 1, N + i + 1, N + i) for i in range(N - 1)] + [(N - 1, 0, N, 2 * N - 1)] + [((i + 1) % N, i, 2 * N) for i in range(N)] + [(N + i, N + (i + 1) % N, 2 * N + 1) for i in range(N)]
        P, F = b.por_fora(P, F)
        C = np.array([linear("#DE7E10")] * N + [linear("#F2A81E")] * N + [linear("#F8B830"), linear("#FFD050")])
        R = giro(0, -s * 26, 0) @ giro(0, 0, -38)          # cada fatia deitada na outra, abrindo no leque
        V = np.array(P) @ R.T; j.poe(V - [0, V[:, 1].min(), 0] + [s * .040, 0, .006 * s * s], F, C)
    j.solta(m, lim=50)
    ajusta(m, .10, .024, .075).exportar()


# ===== GRÉCIA ====================================================================================
def massa_loukoumades_tigela():
    m = tigela_media("massa_loukoumades_tigela", TOMATE, "#F7E7C2", "#DDBE86", .26, .0088, 3.0, 2, .4, 6)
    bolhas(m, ((.026, .014, .0066), (.012, .030, .0050), (-.030, .012, .0062), (-.012, .024, .0036), (.030, -.014, .0052), (.006, -.028, .0044), (-.022, -.022, .0056), (-.002, .004, .0070), (.040, .002, .0034), (-.040, -.004, .0032)), "#FFF4D6", "#D2AC6C", .55)
    ajusta(m, .12, .05, .12).exportar()


def loukoumade_massa():
    m = comida("loukoumade_massa", .4, alcance=.010, sombra=.45)
    j = Junta(); massinha(j, .016, .016, .016, lambda x, y, z: mistura("#D9B87E", "#FAEBC6", suave(-.013, .008, y)), irreg=.05, seed=2, nl=16, na=7)
    P, F = gira([(.0048, 0), (.0030, .0030), (.0012, .0052), (0, .0062)], 8)           # biquinho de massa que ficou da colher
    j.poe(P, F, "#FAEBC6", (.003, .0142, 0), giro(0, 0, -26)); j.solta(m)
    brilho(m, pele(m), -.005, .007, .0018, 2.0, .6, "z")
    ajusta(m, .032, .032, .032).exportar()


def loukoumade(ponto):
    m = comida("loukoumade_" + ponto, .22 if ponto == "pronto" else .5, alcance=.010, sombra=.45)
    c1, c2, c3 = {"cru": ("#F6E4B8", "#DDB978", "#FBEFD0"), "pronto": ("#B4641C", "#824010", "#DD9C44"), "queimado": (CARVAO[1], CARVAO[2], "#4E3A2E")}[ponto]
    def cor(x, y, z):                    # fritura: mais clara no cinturão que ficou fora do óleo
        u = .5 + .5 * np.sin(x * 210 + z * 130 + 1) * np.sin(y * 170 + z * 90)
        return mistura(mistura(c2, c1, u * .7 + .3 * suave(-.012, .012, y)), c3, suave(.0062, .0010, abs(y - .001 + .0015 * np.sin(x * 160))) * .8)
    j = Junta(); massinha(j, .018, .017, .018, cor, irreg=.055, seed=5, nl=18, na=9); j.solta(m)
    arv = pele(m); r = np.random.default_rng(2)
    if ponto == "pronto":
        brilho(m, arv, -.0055, .0075, .0021, 2.2, .7, "z"); brilho(m, arv, -.0060, -.0050, .0016, 2.2, -.6)
    elif ponto == "cru":
        brilho(m, arv, -.0055, .0075, .0017, 2.0, .7, "z")
    ajusta(m, .036, .034, .036).exportar()


def nozes_potinho():
    m, d, r = cheio("nozes_potinho", SALVIA, "#7A4A22" if b.LUZ_DO_JOGO else "#A56C38", .0075, 7, .55)
    j = Junta()
    for k, (rho, t) in enumerate(d.espalha(24, .94, 2)):
        s = r.uniform(.0044, .0064); pedaco(j, d, rho, t, (s * 1.25, s * .72, s * .9), ["#B4763A", "#8E5426", "#CE9654", "#A0642E"][k % 4], r, .30)
    j.solta(m, lim=50); j = Junta()
    for x, z, g in ((-.26, .20, 25), (.28, -.04, 130)):          # duas metades de noz, enrugadas
        P, F = bola(.0104, .0066, .0084, 18, 4); P = np.array(P); u = np.arctan2(P[:, 2], P[:, 0]); kk = np.hypot(P[:, 0] / .010, P[:, 2] / .0084)
        gomo = np.cos(9 * u) * suave(.1, .7, kk); P[:, [0, 2]] *= (1 + .035 * gomo)[:, None]; P[:, 1] *= 1 + .13 * gomo; P[:, 1] -= .0024 * np.exp(-(P[:, 2] / .0014) ** 2) * (P[:, 1] > 0)
        j.poe(P, F, np.array([mistura("#8A5226", "#E0AC68", suave(-.6, 1, q) * (.4 + .6 * suave(-.002, .005, p[1]))) for p, q in zip(P, gomo)]), (x * d.w, altura(d, x * d.w, z * d.d) + .0044, z * d.d), giro(6, g, 5))
    j.solta(m, lim=70)
    ajusta(m, .07, .035, .07).exportar()


# ===== ÁFRICA OCIDENTAL ============================================================================
def espeto_suya(ponto):
    """Fatias finas de carne costuradas no espeto em zigue-zague."""
    m = comida("espeto_suya_" + ponto, {"cru": .34, "pronto": .5, "queimado": .7}[ponto], alcance=.015, sombra=.45)
    c1, c2, c3 = {"cru": ("#C8373A", "#A2242C", "#EFC4B6"), "pronto": ("#A8421A", "#742A10", "#D0622A"), "queimado": (CARVAO[1], CARVAO[2], "#5C4030")}[ponto]
    m.tubo("atlas", [(-.105, .0105, 0), (-.1035, .0105, 0), (.096, .0105, 0), (.105, .0105, 0)], [.0014, .0021, .0021, .0004], lados=6, cor="#D8A85E" if ponto != "queimado" else "#7A5430")
    r = np.random.default_rng(6)
    for k, (x0, x1) in enumerate(((-.086, -.034), (-.031, .022), (.025, .074))):
        f = r.uniform(0, 6.28, 3); W = (.0185, .0200, .0180)[k]; nu, nv = 14, 4
        def fn(u, v):
            q = 2 * v - 1; e = min(u, 1 - u); bor = W * (1 + .10 * np.sin(u * 13 + f[0] + (2 if q > 0 else 0))) * (.72 + .28 * suave(0, .16, e))
            x = x0 + (x1 - x0) * u + .0028 * q * np.sin(f[1] + 3 * u)
            y = .0105 + .0078 * np.sin(u * pi2 * 1.75 + k * 2.2) * (1 - .15 * q * q) + .0022 * q * np.sin(u * 9 + f[2])
            return (x, y, bor * q)
        p = m.grade("atlas", fn, nu, nv, esp=.0034, lim=75)
        def cor(L, k=k, f=f):
            t = .5 + .5 * np.sin(L[:, 0] * 420 + L[:, 2] * 160 + f[0]); C = mistura(c2, c1, .25 * t + .75 * suave(.003, .018, L[:, 1]))
            bd = suave(.0125, .0175, abs(L[:, 2])) * (.85 if ponto == "cru" else .55); return C + (linear(c3) - C) * bd[:, None]
        p["cor"] = cor
    arv, j = pele(m), Junta()
    if ponto == "pronto":                # crosta de yaji: pimenta e amendoim moído
        for k in range(34):
            x, z = r.uniform(-.083, .072), r.uniform(-.015, .015); p, nn = pousa(arv, x, z)
            if p is None or p[1] < .010: continue
            s = r.uniform(.0012, .0021); j.poe(*bola(s * 1.3, s * .6, s, 4, 1), ["#E8541A", "#F0A040", "#C4300E", "#F6C878"][k % 4], p + nn * .0003, alinha(nn, r.uniform(0, 6)))
        for k, (x, z, s) in enumerate(((-.070, .010, .0036), (-.018, -.008, .0040), (.040, .009, .0038), (.004, .012, .0030), (.066, -.008, .0030))):
            mancha(j, arv, x, z, s, "#4A1808", "#6A240C", k, estica=1.5, gira_=k, n=8)
        j.solta(m, lim=60, faz_sombra=False)
    elif ponto == "cru":
        for k, x in enumerate((-.070, -.044, -.018, .006, .036, .060)):          # gordura marmoreada
            cinta(j, arv, [(x + .003 * np.sin(z * 200 + k), z) for z in np.linspace(-.012, .010, 5)], [.0005, .0015, .0018, .0014, .0005], ["#F0C8BA"], .0004)
        j.solta(m, faz_sombra=False)
    ajusta(m, .21, .022, .04).exportar()


def yaji_potinho():
    m, d, r = cheio("yaji_potinho", MOSTARDA, "#A83A10", .0080, 6, .7)
    po(m, d, "#DE5A1C", "#B23C10", r, 14)
    j = Junta()
    for k, (rho, t) in enumerate(d.espalha(24, .90, 4)):
        s = r.uniform(.0026, .0044); pedaco(j, d, rho, t, (s * 1.2, s * .7, s * .9), ["#F0C27C", "#DDA050", "#F6D498"][k % 3], r, .25, sobe=.5)
    for k, (x, z, g) in enumerate(((.18, .22, 30), (-.22, -.10, 110))):          # pimentinha seca
        A = giro(0, g, 0); o = np.array([x * d.w, altura(d, x * d.w, z * d.d) + .0034, z * d.d])
        tira(j, [o + A @ [-.0095, 0, .002], o + A @ [-.003, .0008, 0], o + A @ [.004, .0008, 0], o + A @ [.0105, 0, .003]], [.0018, .0030, .0026, .0006], [.0016, .0026, .0022, .0006], ["#5E7A24", "#C2200C", "#D8341A", "#A81808"], 6)
    j.solta(m, lim=60)
    ajusta(m, .07, .035, .07).exportar()


# ===== EUA =======================================================================================
def cotovelo(j, pos, R, s, cor, furo, lados=6, seg=4):
    """Macarrão cotovelo: canudo em arco, com a boca escura."""
    t = np.radians(np.linspace(-62, 62, seg)); q = .0078 * s
    pts = [np.array([q * np.sin(u), q * (np.cos(u) - .75), 0]) for u in t]
    P, F = fio(pts, .0037 * s, lados, 1, None); k = linear(cor) if isinstance(cor, str) else cor
    j.poe(P, F[:-2], np.array([k * (.80 + .34 * suave(-1, 1, (P[i] - pts[i // lados])[1] / (.0037 * s))) for i in range(len(P))]), pos, R)
    for f in F[-2:]:
        V = P[list(f)]; o = V.mean(0); n = np.cross(V[1] - V[0], V[2] - V[0]); n /= np.linalg.norm(n)
        j.poe(V, [tuple(range(lados))], k * 1.12, pos, R)
        j.poe(o + (V - o) * .58 + n * .0003, [tuple(range(lados))], furo, pos, R)


def cotovelos(j, d, n, s, cores, furo, r, seed=3, ate=.95, sobe=.0030, tomba=.45, **kw):
    for k, (rho, t) in enumerate(d.espalha(n, ate, seed, .48)):
        nn = d.normal(rho, t); R = alinha(nn + r.normal(0, tomba, 3), r.uniform(0, 6.28)) @ giro(r.choice([70, -70, 20]) + r.uniform(-15, 15), 0, 0)
        p = d.ponto(rho, t) + nn * sobe; J = Junta(); cotovelo(J, p, R, s * r.uniform(.93, 1.07), cores[r.integers(len(cores))], furo, **kw)
        P = np.concatenate(J.P); dy = max(-P[:, 1].min(), 0)
        j.poe(P + [0, dy, 0], J.F, np.concatenate(J.C))


def macarrao_cotovelo_monte():
    m = comida("macarrao_cotovelo_monte", .5, alcance=.014, sombra=.5)
    d = Domo(.078, .0175, .068, p=2, q=.65, seed=4); j = Junta(); j.poe(*d.malha(14, (1, .8, .4)), "#D09E3E"); j.solta(m)
    j = Junta(); cotovelos(j, d, 24, 1.18, ("#F0CB6E", "#E2B450", "#F7DA8C") if b.LUZ_DO_JOGO else ("#FFE08C", "#F8D070", "#FFECB0"), "#8A5A18", np.random.default_rng(3), ate=1.0, lados=5); j.solta(m, lim=80)
    ajusta(m, .10, .03, .09).exportar()


def macarrao_cotovelo_solto():
    m = comida("macarrao_cotovelo_solto", .22, alcance=.016, sombra=.5)
    d = Domo(.104, .0165, .104, p=2.4, q=.6, seed=6); j = Junta(); j.poe(*d.malha(16, (1, .85, .5)), "#D2A850"); j.solta(m)
    j = Junta(); cotovelos(j, d, 28, 1.46, ("#F0D080", "#E4BE64", "#F6DC98"), "#9A7430", np.random.default_rng(5), 5, 1.0, lados=5); j.solta(m, lim=75)
    ajusta(m, .13, .03, .13).exportar()


MOLHO = ("#E8821C", "#DA6E10", "#F09A34")


def mac_cheese_monte():
    m = comida("mac_cheese_monte", .16, alcance=.016, sombra=.5)
    d = Domo(.128, .0215, .128, p=2.6, q=.58, seed=7, irreg=.06); j = Junta(); r = np.random.default_rng(6)
    P, F = d.malha(22, (1, .93, .78, .55, .28)); P = np.array(P); P[:, 1] += .0010 * ruido(P[:, 0], P[:, 2], 1.1) * (P[:, 1] > .004)
    j.poe(P, F, np.array([mistura("#B8560A", "#E88418", suave(0, .020, p[1])) for p in P])); j.solta(m)
    j = Junta(); cotovelos(j, d, 24, 1.52, MOLHO, "#9E4406", r, 5, .93, .0014, lados=5); j.solta(m, lim=80)
    arv = pele(m)
    for x, z, s in ((-.024, -.018, .0022), (.020, -.030, .0018), (-.036, .014, .0018), (.030, .012, .0020)):
        brilho(m, arv, x, z, s, 2.4, x * 30, cor="#FFE8B4")
    ajusta(m, .14, .035, .14).exportar()


def cheddar_potinho():
    pote_molho("cheddar_potinho", "#F6962A", "#CE660C", PETROLEO, (.085, .045, .085), 2, .22).exportar()


def travessa_mac():
    """Travessa de cerâmica com duas alças. Topo do mac & cheese quase plano em y = .045, raio .068 (o jogo põe a crosta)."""
    m = comida("travessa_mac", .3, alcance=.03, sombra=.42)
    n = 26
    m.torno("atlas", [(0, .0020), (.060, .0020), (.062, 0), (.068, .0010), (.0735, .0100), (.0770, .0300)], lados=n, cor=TOMATE, lim=60)
    m.torno("atlas", [(.0770, .0300), (.0785, .0400), (.0800, .0470), (.0785, .0496), (.0745, .0498), (.0705, .0482), (.0680, .0420)], lados=n, cor=LOUCA, lim=60)
    for s in (-1, 1):                    # alças
        m.tubo("atlas", [(s * .0765, .0385, -.024), (s * .0850, .0405, -.0235), (s * .0890, .0410, -.013), (s * .0890, .0410, .013), (s * .0850, .0405, .0235), (s * .0765, .0385, .024)], [.0048, .0050, .0046, .0046, .0050, .0048], lados=6, cor=TOMATE)
    P, F = Domo(.137, .0010, .137, p=6, q=1, seed=2, y0=.0415, irreg=0).malha(24, (1, .8, .5)); P = np.array(P)
    j = Junta(); j.poe(P, F, np.array([mistura("#C8640E", "#E07C16", .5 + .5 * ruido(p[0], p[2])) for p in P])); j.solta(m)
    r = np.random.default_rng(4); j = Junta()
    for k, (rho, t) in enumerate(Domo(1, 1, 1).espalha(17, .84, 3)):          # cotovelos deitados, só o lombo pra fora do molho
        cotovelo(j, (.064 * rho * np.cos(t), .0398, .064 * rho * np.sin(t)), giro(0, r.uniform(0, 360), 0) @ giro(90 + r.uniform(-12, 12), 0, 0), 1.75, ("#F2A040", "#EE9028", "#F6B054")[k % 3], "#9E4406", 5, 4)
    p = j.solta(m, lim=80); p["P"][:, 1] = np.minimum(p["P"][:, 1], .0456)
    ajusta(m, .18, .05).exportar()


COZINHAS = {
    "mexico": [queijo_oaxaca_monte, jalapeno_rodelas, quesadilla_dobrada],
    "espanha": [*_estados(tortilla_esp, "tortilla_esp"), batata_lascas_monte, ovo_batido_tigela, aioli_potinho],
    "coreia": [espinafre_tira, cenoura_tira, danmuji_tira],
    "portugal": [massa_folhada_rolinho, nata_forminha, creme_nata_tigela, canela_potinho],
    "india": [samosa_disco, batata_ervilha_monte, *_estados(samosa, "samosa")],
    "peru": [lomo_monte, fritas_lomo_monte],
    "vietna": [papel_arroz, goi_cuon],
    "argentina": [alfajor_base, doce_leite_camada],
    "tailandia": [arroz_glutinoso_bola, arroz_glutinoso_montinho, manga_fatias_monte],
    "grecia": [massa_loukoumades_tigela, loukoumade_massa, *_estados(loukoumade, "loukoumade"), nozes_potinho],
    "africa_ocidental": [*_estados(espeto_suya, "espeto_suya"), yaji_potinho],
    "eua": [macarrao_cotovelo_monte, macarrao_cotovelo_solto, mac_cheese_monte, cheddar_potinho, travessa_mac],
}
TODOS = [f for c_ in COZINHAS.values() for f in c_]
if __name__ == "__main__":
    args = sys.argv[1:]
    fila = TODOS
    if args and "/" in args[0]:
        i, n = map(int, args[0].split("/")); fila = TODOS[i::n]
    elif args:
        fila = [f for q, fs in COZINHAS.items() for f in fs if q in args or f.__name__ in args]
    for f in fila:
        try:
            f()
        except Exception as e:
            import traceback; traceback.print_exc(); print("FALHOU", f.__name__, repr(e)[:200])
