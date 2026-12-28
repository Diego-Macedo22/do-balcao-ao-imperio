"""A frota da cidade: popular, sedã, SUV, van, picape, caminhãozinho baú e táxi, desenhados aqui do zero.
    python3 fontes_blender/vida/veiculos.py
UV.x = parte (0 fixa, 1 lataria: cor da instância, 2 farol, 3 lanterna, 4 roda da frente, 5 roda de trás, 6 letreiro);
UV.y = x do centro da roda; UV2 = (y, z) do eixo da roda. Frente em -Z, centro no meio do carro, no chão."""
import json, sys
import numpy as np
sys.path.insert(0, __file__.rsplit("/", 1)[0])
sys.path.insert(0, __file__.rsplit("/", 2)[0] + "/estudio")
from base import Modelo, linear, srgb  # noqa: E402
from comum import RAIZ, SAIDA, gravar  # noqa: E402

VIDRO, BORRACHA, PRETO, CALOTA, PARA = "#33485A", "#26282C", "#2E3136", "#C9CED3", "#4A4E55"


class Carro:
    """z cresce pra frente aqui (o sinal vira no fim)."""
    def __init__(self, id, larg):
        self.m, self.id, self.w = Modelo(id, "assets/modelos/vida/x.glb", alcance=.3), id, larg
        self.partes = []

    def p(self, peca, parte=0, eixo=(0, 0, 0)):
        self.partes.append((peca, parte, eixo))
        return peca

    def corpo(self, perfil, ch=.055, larg=None, x=0, cor="#FFFFFF", parte=1, seg=2):
        return self.p(self.m.perfil("lataria", perfil, larg or self.w, x=x, ch=ch, seg=seg, cor=cor, lim=38), parte)

    def caixa(self, t, pos, cor, parte=0, ch=.015, **kw):
        kw.setdefault("seg", 1)
        return self.p(self.m.caixa("p", t, pos=pos, ch=ch, cor=cor, **kw), parte)

    def rodas(self, r, zf, zt, esp=.2):
        for z, parte in ((zf, 4), (zt, 5)):
            for s in (-1, 1):
                x = s * (self.w / 2 - esp / 2 + .015)
                e = (x, r, z)
                a = self.m.cilindro("p", r, esp, base=(x - esp / 2, r, z), eixo="x", lados=16, ch=.03, seg=1, cor=BORRACHA, lim=40)
                self.p(a, parte, e)
                c = self.m.cilindro("p", r * .6, .03, base=(x + s * (esp / 2 - .012) - .015, r, z), eixo="x", lados=10, ch=.008, seg=1, cor=CALOTA, lim=30)
                self.p(c, parte, e)
                for g in (0, 90):  # os dois rasgos da calota: sem eles não se vê a roda girar
                    self.p(self.m.caixa("p", (.012, r * .84, r * .2), pos=(x + s * (esp / 2 + .012), r, z), rot=(g, 0, 0), ch=0, cor=PARA), parte, e)
                # caixa de roda: meia-lua preta colada na lataria
                n = 10
                arco = [((r + .055) * np.cos(t), (r + .055) * np.sin(t)) for t in np.linspace(-.12, np.pi + .12, n)]
                self.p(self.m.prisma("p", [(-py, pz) for pz, py in arco], .02, base=(s * (self.w / 2 - .004) - .01, r, z), eixo="x", ch=0, cor=PRETO, lim=20))

    def cabine(self, base, topo, y0, y1, recua=.13, teto="#FFFFFF", pilares=(.5,), vidro_tras=True, borda=.055):
        """Estufa: base=(z trás, z frente) embaixo, topo idem em cima; vidros um dedo pra fora da lataria."""
        wb, wt = self.w / 2 - .03, self.w / 2 - recua
        q = np.array([[-wb, y0, base[0]], [wb, y0, base[0]], [wb, y0, base[1]], [-wb, y0, base[1]],
                      [-wt, y1, topo[0]], [wt, y1, topo[0]], [wt, y1, topo[1]], [-wt, y1, topo[1]]], float)
        F = [(7, 6, 5, 4), (0, 4, 5, 1), (2, 6, 7, 3), (1, 5, 6, 2), (3, 7, 4, 0)]
        self.p(self.m.malha("lataria", q, F, ch=.045, seg=2, cor=teto, lim=40), 1)
        faces = {"tras": (0, 4, 5, 1), "frente": (2, 6, 7, 3), "dir": (1, 5, 6, 2), "esq": (3, 7, 4, 0)}
        for nome, f in faces.items():
            if nome == "tras" and not vidro_tras:
                continue
            a, b, c, d = q[list(f)]  # baixo1, cima1, cima2, baixo2
            n = np.cross(b - a, d - a); n /= np.linalg.norm(n)
            if n @ (q[list(f)].mean(0) - q.mean(0)) < 0:
                n = -n
            cortes = [0.0, *pilares, 1.0] if nome in ("dir", "esq") else [0.0, 1.0]
            for u0, u1 in zip(cortes, cortes[1:]):
                lb, lt = np.linalg.norm(d - a), np.linalg.norm(c - b)
                h = np.linalg.norm((b + c) / 2 - (a + d) / 2)
                v0, v1 = .045 / h, 1 - .075 / h

                def pt(u, v, m):
                    e0, e1 = a + (b - a) * v, d + (c - d) * v
                    L = np.linalg.norm(e1 - e0)
                    return e0 + (e1 - e0) * np.clip(u + m / L, 0, 1)
                b0 = borda if u0 == 0 else .025
                b1 = -borda if u1 == 1 else -.025
                P = np.array([pt(u0, v0, b0), pt(u0, v1, b0), pt(u1, v1, b1), pt(u1, v0, b1)]) + n * .009
                fc = (0, 1, 2, 3)
                if np.cross(P[1] - P[0], P[2] - P[0]) @ n < 0:
                    fc = (3, 2, 1, 0)
                self.p(self.m.malha("vidro", P, [fc], cor=VIDRO, tom=1.0, faz_sombra=False))

    def frente(self, z, y, dx=None, t=(.24, .13, .05), cor="#FFF6DC"):
        dx = dx or self.w / 2 - .2
        for s in (-1, 1):
            self.caixa(t, (s * dx, y, z), cor, 2, ch=.02)

    def tras(self, z, y, dx=None, t=(.2, .12, .05)):
        dx = dx or self.w / 2 - .17
        for s in (-1, 1):
            self.caixa(t, (s * dx, y, z), "#C8322B", 3, ch=.015)

    def comum(self, zf, zt, y=.27, placa_y=None):
        """Para-choques, placas, grade e retrovisores."""
        self.caixa((self.w - .06, .13, .12), (0, y, zf), PARA, ch=.035)
        self.caixa((self.w - .06, .13, .12), (0, y, zt), PARA, ch=.035)
        self.caixa((.3, .09, .02), (0, y + .01, zf + .065), "#EDEFF0", ch=0)
        self.caixa((.3, .09, .02), (0, (placa_y or y + .01), zt - .065), "#EDEFF0", ch=0)

    def espelhos(self, z, y):
        for s in (-1, 1):
            self.caixa((.13, .1, .07), (s * (self.w / 2 + .05), y, z), "#FFFFFF", 1, ch=.02)

    def macanetas(self, zs, y):
        for z in zs:
            for s in (-1, 1):
                self.caixa((.02, .025, .13), (s * (self.w / 2 + .006), y, z), PARA, ch=0)

    def fechar(self):
        saida = []
        for pc, parte, eixo in self.partes:
            P, F = pc["P"], pc["F"]
            n, N = Modelo._normais(P, F, pc["lim"])
            Q, Nq = P[F].reshape(-1, 3), N.reshape(-1, 3)
            cor = linear(pc["cor"])
            if parte in (4, 5) or pc["comp"] == "vidro":
                s = np.ones(len(Q))
            else:
                s = self.m._sombra(Q + Nq * .012, Nq)
                s = 1 - .5 * (1 - s)
            C = srgb(cor[None] * (s ** 1.0)[:, None])
            if pc["comp"] == "vidro":  # um degradê do céu no vidro
                C = C * (0.82 + .5 * np.clip((Q[:, 1:2] - Q[:, 1].min()) / max(np.ptp(Q[:, 1]), .01), 0, 1))
            k = len(Q)
            saida.append(dict(P=Q, N=Nq, C=C, UV=np.tile([parte, -eixo[0]], (k, 1)).astype(float), UV2=np.tile([eixo[1], -eixo[2]], (k, 1)).astype(float)))
        m = {k: np.concatenate([s[k] for s in saida]) for k in saida[0]}
        m["P"] = m["P"] * [-1, 1, -1]; m["N"] = m["N"] * [-1, 1, -1]
        return m


def popular():
    c = Carro("popular", 1.5)
    c.corpo([(-1.36, .2), (-1.42, .42), (-1.38, .74), (-1.2, .8), (.62, .8), (1.22, .68), (1.4, .52), (1.42, .32), (1.36, .2)])
    c.cabine((-1.3, .74), (-1.0, .2), .77, 1.38, pilares=(.52,))
    c.rodas(.29, .9, -.88); c.frente(1.37, .55); c.tras(-1.4, .62, t=(.15, .22, .05)); c.comum(1.42, -1.42)
    c.espelhos(.5, .86); c.macanetas((-.1,), .68)
    c.caixa((.5, .07, .03), (0, .5, 1.405), PRETO)
    return c, (1.5, 1.4, 2.9)


def seda(id="seda", taxi=False):
    c = Carro(id, 1.55)
    c.corpo([(-1.62, .2), (-1.7, .4), (-1.68, .72), (-1.58, .78), (.72, .78), (1.5, .66), (1.68, .5), (1.7, .32), (1.62, .2)])
    c.cabine((-1.16, .84), (-.62, .22), .75, 1.34, pilares=(.48,))
    c.rodas(.3, 1.08, -1.05); c.frente(1.65, .54, t=(.3, .11, .06)); c.tras(-1.68, .6, t=(.32, .12, .05)); c.comum(1.69, -1.69)
    c.espelhos(.58, .84); c.macanetas((.0, -.72), .66)
    c.caixa((.62, .08, .03), (0, .52, 1.685), PRETO)
    if taxi:
        c.caixa((.5, .16, .2), (0, 1.43, -.2), "#FFD84A", 6, ch=.03)
        for s in (-1, 1):
            c.caixa((.012, .1, 2.3), (s * (c.w / 2 + .003), .52, 0), "#2D6CA8", ch=0)
    return c, (1.55, 1.4 if not taxi else 1.52, 3.45)


def suv():
    c = Carro("suv", 1.65)
    c.corpo([(-1.68, .26), (-1.74, .46), (-1.7, .88), (-1.6, .95), (.78, .95), (1.52, .86), (1.7, .68), (1.73, .4), (1.66, .26)])
    c.cabine((-1.6, .86), (-1.38, .34), .92, 1.6, recua=.12, pilares=(.36, .7))
    c.rodas(.35, 1.08, -1.08, .23); c.frente(1.67, .7, t=(.28, .14, .06)); c.tras(-1.7, .78, t=(.16, .26, .05)); c.comum(1.72, -1.72, .34)
    c.espelhos(.6, 1.02); c.macanetas((.05, -.72), .8)
    c.caixa((.74, .15, .03), (0, .68, 1.7), PRETO)
    for s in (-1, 1):
        c.caixa((.05, .05, 1.5), (s * .58, 1.65, -.5), PARA)
        c.caixa((.02, .1, 1.5), (s * (c.w / 2 + .004), .34, 0), PARA, ch=0)
    return c, (1.65, 1.7, 3.5)


def van():
    c = Carro("van", 1.65)
    c.corpo([(-1.8, .24), (-1.84, .4), (-1.82, 1.72), (-1.72, 1.86), (.72, 1.86), (.95, 1.78), (1.42, 1.02), (1.78, .84), (1.84, .6), (1.84, .36), (1.78, .24)], ch=.06)
    # vidros próprios: para-brisa inclinado e janelas da frente
    y0, z0, y1, z1 = 1.06, 1.42, 1.72, 1.02
    n = np.array([0, z0 - z1, y1 - y0]); n = n / np.linalg.norm(n) * .012
    P = np.array([[-.66, y0, z0], [.66, y0, z0], [.6, y1, z1], [-.6, y1, z1]]) + n
    c.p(c.m.malha("vidro", P, [(0, 1, 2, 3)], cor=VIDRO, faz_sombra=False))
    for s in (-1, 1):
        x = s * (c.w / 2 + .006)
        P = np.array([[x, 1.04, 1.28], [x, 1.04, .42], [x, 1.62, .42], [x, 1.62, .94]])
        c.p(c.m.malha("vidro", P, [(0, 1, 2, 3) if s > 0 else (3, 2, 1, 0)], cor=VIDRO, faz_sombra=False))
        c.caixa((.012, .03, 1.5), (s * (c.w / 2 + .004), 1.02, -.75), PARA, ch=0)
        c.caixa((.012, 1.2, .02), (s * (c.w / 2 + .004), 1.05, .34), PARA, ch=0)
        P = np.array([[s * .1, 1.15, -1.845], [s * .62, 1.15, -1.845], [s * .62, 1.6, -1.845], [s * .1, 1.6, -1.845]])
        c.p(c.m.malha("vidro", P, [(3, 2, 1, 0) if s > 0 else (0, 1, 2, 3)], cor=VIDRO, faz_sombra=False))
    c.rodas(.32, 1.2, -1.14); c.frente(1.79, .68, t=(.2, .2, .08)); c.tras(-1.84, .82, t=(.12, .3, .05)); c.comum(1.84, -1.84, .33)
    c.espelhos(1.18, 1.12); c.macanetas((.5, .18), .92)
    c.caixa((.72, .1, .03), (0, .68, 1.835), PRETO)
    return c, (1.65, 1.95, 3.75)


def picape():
    c = Carro("picape", 1.65)
    c.corpo([(-1.8, .28), (-1.88, .44), (-1.86, .62), (.9, .62), (.9, .92), (1.6, .84), (1.82, .68), (1.86, .42), (1.78, .28)])
    # caçamba: três paredes e o fundo escuro
    for s in (-1, 1):
        c.caixa((.09, .36, 1.62), (s * (c.w / 2 - .045), .78, -1.06), "#FFFFFF", 1, ch=.025)
    c.caixa((c.w, .36, .09), (0, .78, -1.83), "#FFFFFF", 1, ch=.025)
    c.caixa((c.w - .16, .03, 1.6), (0, .635, -1.04), PRETO, ch=0)
    c.caixa((c.w, .34, 1.2), (0, .77, .32), "#FFFFFF", 1, ch=.03)
    c.cabine((-.26, .98), (-.14, .46), .91, 1.52, pilares=(.45,))
    c.rodas(.36, 1.2, -1.14, .24); c.frente(1.81, .7, t=(.26, .15, .06)); c.tras(-1.88, .78, t=(.12, .24, .04)); c.comum(1.86, -1.88, .36)
    c.espelhos(.74, 1.0); c.macanetas((.2,), .8)
    c.caixa((.78, .17, .03), (0, .68, 1.835), PRETO)
    return c, (1.65, 1.6, 3.8)


def bau():
    c = Carro("bau", 1.7)
    c.corpo([(.72, .34), (.72, 1.7), (.86, 1.78), (1.6, 1.74), (1.98, 1.06), (2.08, .92), (2.1, .4), (2.04, .34)], ch=.06)
    y0, z0, y1, z1 = 1.08, 1.985, 1.62, 1.67
    n = np.array([0, z0 - z1, y1 - y0]); n = n / np.linalg.norm(n) * .012
    P = np.array([[-.7, y0, z0], [.7, y0, z0], [.66, y1, z1], [-.66, y1, z1]]) + n
    c.p(c.m.malha("vidro", P, [(0, 1, 2, 3)], cor=VIDRO, faz_sombra=False))
    for s in (-1, 1):
        x = s * (c.w / 2 + .006)
        P = np.array([[x, 1.06, 1.84], [x, 1.06, .98], [x, 1.6, .98], [x, 1.6, 1.56]])
        c.p(c.m.malha("vidro", P, [(0, 1, 2, 3) if s > 0 else (3, 2, 1, 0)], cor=VIDRO, faz_sombra=False))
        c.caixa((.014, .24, 1.9), (s * .853, 1.3, -.72), "#E4572E", ch=0)
        c.caixa((.016, .08, 1.9), (s * .853, 1.13, -.72), "#FFC94D", ch=0)
    c.caixa((1.7, 1.62, 2.72), (0, 1.36, -.72), "#F2EFE8", ch=.04, seg=2)
    c.caixa((1.1, .16, 4.0), (0, .42, -.08), PRETO)
    c.caixa((.02, 1.4, .02), (0, 1.36, -2.09), PARA, ch=0)
    c.rodas(.36, 1.4, -1.36, .26); c.frente(2.07, .68, t=(.24, .16, .06)); c.tras(-2.09, .5, t=(.24, .1, .04)); c.comum(2.09, -2.06, .4)
    c.espelhos(1.8, 1.24)
    c.caixa((.9, .14, .03), (0, .68, 2.09), PRETO)
    return c, (1.72, 2.2, 4.25)


def de_longe(nome, medidas, cab, alto=False):
    """O carro a mais de 70 m: duas caixas, rodas de sombra e as luzes. `cab` = (z trás, z frente, y do capô)."""
    c = Carro(nome, medidas[0])
    w, h, l = medidas
    c.caixa((w, cab[2] - .22, l), (0, (cab[2] + .22) / 2, 0), "#FFFFFF", 1, ch=0)
    c.p(c.m.caixa("p", (w * .94, h - cab[2], cab[1] - cab[0]), pos=(0, (h + cab[2]) / 2, (cab[0] + cab[1]) / 2), ch=0, cor=VIDRO, topo=(.86, .72)))
    c.caixa((w * .8, .05, (cab[1] - cab[0]) * .72), (0, h, (cab[0] + cab[1]) / 2), "#FFFFFF", 1, ch=0)
    for z in (l * .31, -l * .31):
        c.caixa((w * .98, .3, .55), (0, .17, z), BORRACHA, ch=0)
    c.caixa((w * .9, .1, .03), (0, .58, l / 2), "#FFF6DC", 2, ch=0)
    c.caixa((w * .9, .1, .03), (0, .62, -l / 2), "#C8322B", 3, ch=0)
    return c


if __name__ == "__main__":
    malhas, ficha = {}, {}
    for f in (popular, seda, suv, van, picape, bau, lambda: seda("taxi", True)):
        c, med = f()
        malhas[c.id] = c.fechar()
        ficha[c.id] = {"larg": med[0], "alt": med[1], "comp": med[2]}
    malhas["longe"] = de_longe("longe", (1.58, 1.42, 3.4), (-1.1, .7, .8)).fechar()
    malhas["longe_alto"] = de_longe("longe_alto", (1.68, 1.95, 3.9), (-1.9, 1.1, .8)).fechar()
    gravar(SAIDA / "veiculos.glb", malhas)
    (RAIZ / "data/vida_veiculos.json").write_text(json.dumps(ficha, indent=1) + "\n")
