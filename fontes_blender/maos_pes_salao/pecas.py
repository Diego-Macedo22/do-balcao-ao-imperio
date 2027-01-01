import sys, pathlib
import numpy as np
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "estudio"))
import base
from base import Modelo, contorno, elipse

SAIDA = pathlib.Path(__file__).resolve().parents[2] / "assets/modelos/oficina"
SALVIA, CREME, ROSA, CORAL, PETROLEO, LILAS = "#7FA287", "#FFF3E6", "#E9A7A0", "#E8806A", "#2F6F7E", "#B79BD6"


def novo(id, **ac):
    return Modelo(id, str(SAIDA / f"{id}.glb"), {k: v for k, v in ac.items()}, sombra=.45, alcance=.08)


def circ(r, n, y=0, sx=1, sz=1, cx=0, cz=0):
    t = np.arange(n) * 2 * np.pi / n
    return [(cx + r * sx * np.cos(a), y, cz + r * sz * np.sin(a)) for a in t]


def pincel():
    m = novo("pincel_esmalte", pintura=("#2E2F33", 0, .28, None), detalhe=(CREME, 0, .5, None), metal=("#D9A845", .5, .3, None), atlas=("#FFFFFF", 0, .6, None))
    m.chao = False
    m.loft("esmalte", [circ(r, 10, y, 1, .55) for r, y in ((.0012, 0), (.0046, .003), (.0060, .010), (.0056, .020), (.0040, .027))])
    m.acab["esmalte"] = ("#C8433B", 0, .12, None)
    m.cilindro("metal", .0032, .034, base=(0, .024, 0), lados=10, ch=.0006)
    m.torno("metal", [(0, .055), (.0125, .055), (.0135, .057), (.0135, .062), (.0120, .064)], lados=16)
    m.torno("pintura", [(.0125, .063), (.0132, .066), (.0112, .100), (.0098, .135), (.0088, .145), (.0060, .1505), (0, .152)], lados=16, lim=50)
    m.exportar()


def lixa():
    m = novo("lixa_unha", pintura=(ROSA, 0, .85, None), detalhe=(CREME, 0, .9, None))
    m.prisma("detalhe", contorno(.200, .026, .0128, 5), .0026, base=(0, 0, 0), ch=.0005, seg=1)
    m.prisma("pintura", contorno(.196, .022, .0108, 5), .0012, base=(0, .0026, 0), ch=.0004, seg=1)
    m.exportar()


def palito():
    m = novo("palito_cuticula", madeira=("#D9A877", 0, .6, None))
    m.loft("madeira", [[(x, .0050 + s * y, z) for y, z in ((w * np.cos(a), w * np.sin(a)) for a in np.arange(10) * np.pi / 5)] for x, w, s in
                       ((-.095, .0012, .5), (-.088, .0042, .35), (-.074, .0046, .8), (-.050, .0050, 1), (.05, .0050, 1), (.082, .0038, 1), (.096, .0012, 1))])
    m.exportar()


def alicate():
    m = novo("alicate_cuticula", metal=("#C9D1D6", .5, .28, None), pintura=(CORAL, 0, .35, None))
    for s in (-1, 1):
        y = .009 + s * .0016
        pts = [(.000, y, 0), (.020, y, s * .010), (.050, y, s * .021), (.085, y, s * .023), (.112, y, s * .016)]
        cur = base.curva(pts, .03, 3)
        m.tubo("pintura", cur[3:], np.linspace(.0048, .0070, len(cur) - 3).tolist(), lados=8)
        m.tubo("metal", cur[:5], [.0060, .0062, .0056, .0052, .0050][:5], lados=8)
        m.loft("metal", [[(x, y + a * h, -s * 0 + s * zz * w + s * .0004) for a, zz in ((-1, 0), (-1, .7), (-.3, 1), (.3, 1), (1, .7), (1, 0))] for x, w, h in
                         ((.004, .0095, .0045), (-.012, .0105, .0045), (-.024, .0080, .0036), (-.034, .0022, .0014))])
    m.cilindro("metal", .0062, .0135, base=(0, .0022, 0), lados=14, ch=.0012)
    m.exportar()


def separador(nome="separador_dedos", xs=(-.0240, .0040, .0285, .0520), zs=(-.046, -.050, -.040, -.022), k=1, pontas=((-.066, -.030), (.084, .000))):
    m = novo(nome, pintura=(LILAS, 0, .85, None))
    for x, z in zip(xs, zs):
        m.loft("pintura", [[(x + a * w * k, y, z + b * min(.0125, w * 2.1)) for a, b in zip(np.cos(t), np.sin(t))] for y, w in ((.004, .0070), (.018, .0055), (.030, .0066), (.037, .0062), (.0405, .0050), (.0425, .0026))
                           for t in [np.arange(12) * np.pi / 6]], lim=70)
    c = [(-.066, -.030), (-.026, -.046), (.003, -.050), (.029, -.040), (.052, -.022), (.084, .000)] if k == 1 else [pontas[0], *zip(xs, zs), pontas[1]]
    frente, tras = [(x, z - .0125) for x, z in c], [(x, z + .0125) for x, z in c][::-1]
    m.prisma("pintura", frente + tras, .010, base=(0, .001, 0), ch=.0035, seg=2)
    m.exportar()


def tigela():
    m = novo("tigela_manicure", pintura=(CREME, 0, .3, None), detalhe=(SALVIA, 0, .35, None), atlas=("#FFFFFF", 0, .6, None))
    m.acab["agua"] = ("#9FDCE6", 0, .08, None)
    m.torno("detalhe", [(0, 0), (.050, 0), (.056, .003), (.058, .010), (.054, .014)], lados=28)
    m.torno("pintura", [(.052, .013), (.078, .022), (.094, .040), (.100, .060), (.1015, .064), (.100, .0665), (.0965, .0665), (.0945, .063), (.088, .045), (.070, .030), (0, .025)], lados=28, lim=50)
    m.torno("agua", [(.0925, .0555), (.045, .0558), (0, .0558)][::1], lados=28, no="agua", faz_sombra=False)
    m.pecas[-1]["F"] = m.pecas[-1]["F"][:, ::-1] if np.cross(*(m.pecas[-1]["P"][m.pecas[-1]["F"][0]][1:] - m.pecas[-1]["P"][m.pecas[-1]["F"][0]][0]))[1] < 0 else m.pecas[-1]["F"]
    for k, cor in zip(range(7), (CORAL, CREME, ROSA, CORAL, ROSA, CREME, CORAL)):
        a, r = k * 2.4, .020 + .0085 * k
        m.loft("atlas", [[(r * np.cos(a) + e * (.011 * np.cos(t) * np.cos(a + 1) - .007 * np.sin(t) * np.sin(a + 1)), y, r * np.sin(a) + e * (.011 * np.cos(t) * np.sin(a + 1) + .007 * np.sin(t) * np.cos(a + 1)))
                          for t in np.arange(8) * np.pi / 4] for e, y in ((.75, .0556), (1, .0575), (.55, .0590))], cor=cor, no="petalas", faz_sombra=False)
    m.exportar()


def almofada():
    m = novo("almofada_mao", pintura=(ROSA, 0, .9, None), detalhe=(CREME, 0, .9, None))
    S = []
    for e, y in ((.90, .001), (.97, .006), (1, .016), (.985, .026), (.93, .034), (.80, .040), (.55, .0435), (.25, .045)):
        S.append([(x * e, y, z * e) for x, z in elipse(.290, .130, 28, 3.6)])
    m.loft("pintura", S, lim=80)
    P = [(x * 1.003, .016, z * 1.003) for x, z in elipse(.290, .130, 28, 3.6)]
    m.tubo("detalhe", P, .0034, lados=6, fechado=True)
    m.exportar()


def cabine():
    m = novo("cabine_led", pintura=(CREME, 0, .35, None), detalhe=(ROSA, 0, .4, None), estrutura=("#B9A8E0", 0, .5, None))
    m.acab["luz"] = ("#E6DCFF", 0, .3, None)
    t = np.linspace(0, np.pi, 15)
    def arco(w, h, z, y0=.010):
        return [(w * np.sign(np.cos(a)) * abs(np.cos(a)) ** .62, y0 + h * np.sin(a) ** .62, z) for a in t]
    fora_ = [arco(.128, .104, .088), arco(.134, .110, .080), arco(.136, .112, .0), arco(.134, .110, -.074), arco(.129, .105, -.084), arco(.120, .096, -.088)]
    m.loft("pintura", fora_, tampas=(False, True), lim=60)
    boca, fundo = arco(.108, .084, .088), arco(.102, .078, -.060)
    n = len(boca)
    P = fora_[0] + boca
    m.malha("detalhe", P, [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)], lim=30)
    P = boca + fundo + [(0, .010, -.060)]
    m.malha("estrutura", P, [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)] + [(n + i, n + i + 1, 2 * n) for i in range(n - 1)], lim=50, faz_sombra=False)
    for x, a in ((-.055, 32), (0, 0), (.055, -32)):
        m.caixa("luz", (.030, .003, .115), pos=(x, .0835 - abs(x) * .18, .010), ch=.001, seg=1, rot=(0, 0, a * .45), no="luz", faz_sombra=False)
    m.prisma("pintura", contorno(.272, .190, .03, 5), .0125, base=(0, 0, -.003), ch=.004)
    m.caixa("detalhe", (.150, .002, .110), base=(0, .0125, .008), ch=.001, seg=1)
    m.cilindro("detalhe", .014, .005, base=(0, .119, .030), lados=16, ch=.0015)
    m.exportar()


def lixa_pe():
    m = novo("lixa_pe", pintura=(SALVIA, 0, .4, None), detalhe=("#D8C7B4", 0, .95, None), metal=("#C9D1D6", .5, .3, None))
    def remo(e, n=7):
        cab = [(.050 + .050 * np.cos(a) * 1.0 + 0, .024 * np.sin(a)) for a in np.linspace(-np.pi * .5, np.pi * .5, 9)]
        cabo = [(.030, .024), (.012, .012), (-.010, .0092), (-.070, .0105), (-.098, .0105), (-.106, .0070), (-.109, 0), (-.106, -.0070), (-.098, -.0105), (-.070, -.0105), (-.010, -.0092), (.012, -.012), (.030, -.024)]
        return [(x, z * e) for x, z in cab + cabo]
    m.prisma("pintura", remo(1), .008, base=(0, 0, 0), ch=.0028)
    m.prisma("detalhe", contorno(.068, .038, .016, 4), .0022, base=(.060, .0078, 0), ch=.0007, seg=1)
    m.exportar()


def separador_chibi():
    separador("separador_chibi", (-.0147, .0225, .0577, .0905), (-.0200, -.0190, -.0080, .0100), .50, ((-.060, -.018), (.118, .030)))


TODAS = (pincel, lixa, palito, alicate, separador, separador_chibi, tigela, almofada, cabine, lixa_pe)
if __name__ == "__main__":
    for f in TODAS:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
