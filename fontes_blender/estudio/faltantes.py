"""Os modelos que o jogo pedia e não existiam (tests/auditoria_visuais.gd): louça suja e os ingredientes que só tinham a pecinha da pizza.
O copo e a xícara saem dos próprios modelos limpos, pra não mudarem de forma quando o cliente termina.
Uso (Blender como módulo): python fontes_blender/estudio/faltantes.py [ids...]"""
import sys
import numpy as np
from base import RAIZ, linear, giro, BVHTree, Vector
from ajustar_duet import ler, acessor
from pratos import COMIDA, TOMATE, Domo, Junta, ajusta, alinha, bola, comida, mistura, suave


def monte(id, w, h, d, seed):
    return comida(id, alcance=.02, sombra=.6), Domo(w, h, d, p=2.0, q=.7, seed=seed), Junta(), np.random.default_rng(seed)


def azeitona():
    """Punhado de azeitona preta sem caroço (a mesma da pizza)."""
    m, _, j, r = monte("azeitona", 1, 1, 1, 3)
    m.acab["atlas"] = ("#FFFFFF", 0.0, .32, None)
    lugares = [(.030 * np.cos(a), .0118, .027 * np.sin(a)) for a in np.arange(6) * np.pi / 3 + .3] + [(0, .0118, 0)] + [
        (.0155 * np.cos(a), .0300, .0145 * np.sin(a)) for a in np.arange(3) * np.pi * 2 / 3 + .8]
    for k, p in enumerate(lugares):
        incl, g = r.uniform(35, 80), (np.degrees(np.arctan2(p[0], p[2])) if k != 6 else 0) + r.uniform(-25, 25)
        P, F = bola(.0122, .0150, .0122, 10, 5)
        P = np.array(P)
        y = P[:, 1] / .015
        fundo = y > .97          # o furo: afunda o polo
        P[fundo, 1] = .0085
        cor = mistura("#1D1A1F", "#352E34", suave(.2, 1.0, y))
        cor[fundo] = linear("#171416")
        j.poe(P, F, cor, p, giro(incl, g, 0))
    j.solta(m, lim=60)
    ajusta(m, .088, .043, .080).exportar()


def bacon_cubo():
    """Montinho de bacon em cubos: carne e gordura em listras."""
    m, d, j, r = monte("bacon_cubo", .078, .026, .068, 5)
    for k, (rho, t) in enumerate(d.espalha(24, .96, 4, .5)):
        a, b, c = .0088 * r.uniform(.9, 1.15), .0070, .0076 * r.uniform(.9, 1.1)
        faixas = [(-1, -.35, "#A04C44"), (-.35, .15, "#EFD3BE"), (.15, 1, "#8E3E38")] if k % 3 else [(-1, .2, "#A04C44"), (.2, 1, "#F1D9C6")]
        R = giro(r.uniform(-25, 25), r.uniform(0, 360), r.uniform(-25, 25))
        p = d.ponto(rho, t) + [0, .0035, 0]
        for x0, x1, cor in faixas:
            P = [(x * a, y * b, z * c) for x in (x0, x1) for y in (-1, 1) for z in (-1, 1)]
            F = [(2, 3, 7, 6), (0, 4, 5, 1), (1, 5, 7, 3), (0, 2, 6, 4)] + ([(0, 1, 3, 2)] if x0 == -1 else []) + ([(4, 6, 7, 5)] if x1 == 1 else [])
            j.poe(P, F, cor, p, R)
    j.solta(m, lim=40)
    ajusta(m, .092, None, .080).exportar()


def frango_desfiado():
    """Montinho de frango desfiado: fiapos deitados em todas as direções."""
    m, d, j, r = monte("frango_desfiado", .080, .026, .070, 7)
    P, F = d.malha(16, (1, .85, .5))
    j.poe(P, F, "#B98A58")
    for k, (rho, t) in enumerate(d.espalha(38, .97, 6, .5)):
        c, l, e = r.uniform(.010, .016), r.uniform(.0030, .0044), r.uniform(.0022, .0032)
        curva = r.uniform(-.004, .004)
        anel = [(x * c, -.0012 * abs(x) ** 2 * 3 + dy * e * f, curva * x * x + dz * l * f) for x, f in ((-1, .35), (-.35, 1), (.4, .95), (1, .3)) for dy, dz in ((1, 0), (0, 1), (-1, 0), (0, -1))]
        F = [(4 * i + q, 4 * i + (q + 1) % 4, 4 * i + 4 + (q + 1) % 4, 4 * i + 4 + q) for i in range(3) for q in range(4)] + [(3, 2, 1, 0), (12, 13, 14, 15)]
        j.poe(anel, F, ["#DDB889", "#E9CDA2", "#C99A66", "#D6AE7C"][k % 4], d.ponto(rho, t) + [0, .0016, 0], alinha(d.normal(rho, t), r.uniform(0, 6.28)))
    j.solta(m, lim=60)
    ajusta(m, .092, None, .080).exportar()


def molho_bbq_asinha():
    """Tigelinha de molho barbecue, a mesma do ícone."""
    m = comida("molho_bbq_asinha", acab={"caldo": ("#5E1A0C", 0.0, .2, None)})
    n = 26
    m.torno("atlas", [(0, 0), (.026, 0), (.029, .003), (.0405, .030), (.0415, .034), (.0395, .0355), (.0372, .033), (.0355, .027)], lados=n, cor="#F0DFC2", lim=50)
    m.torno("atlas", [(.0372, .0215), (.0400, .0285)], lados=n, cor=TOMATE)
    m.torno("caldo", [(.0368, .0290), (.030, .0305), (0, .0305)], lados=n, lim=80)
    pts = [(.0055 * a * np.cos(a * 1.9), .0305 + .0012 * (4.3 - a), .0055 * a * np.sin(a * 1.9)) for a in np.linspace(.35, 4.3, 22)]
    m.tubo("caldo", pts, np.interp(np.linspace(0, 1, 22), [0, .15, .85, 1], [.0032, .0044, .0036, .0010]), lados=6)
    m.exportar()


def copo_sujo():
    """O copo de refri, suco ou milkshake depois de tomado: aberto, risco do que tinha, um restinho no fundo e o canudo torto."""
    m = comida("copo_sujo", acab={"caldo": ("#6E3B22", 0.0, .22, None)}, alcance=.10, sombra=.6)
    n = 28
    r = lambda y: .055 + .020 * y / .22
    m.torno("atlas", [(0, .0), (.053, 0), (.055, .002), (r(.214), .214), (.0765, .217), (.0755, .2205), (.0725, .2195), (r(.20) - .0035, .20)], lados=n, cor="#F6EBDA", lim=50)
    # por dentro: papel limpo em cima, marca do nível e parede suja até o restinho
    y = [.20, .170, .160, .120, .070, .022]
    cor = ["#EFE2CE", "#E2CDB2", "#8A5636", "#C29A78", "#B98C68", "#7A4A2E"]
    m.torno("atlas", [(r(k) - .0035, k) for k in y], lados=n, lim=60, cor=lambda L: np.stack([np.interp(L[:, 1], y[::-1], [linear(c)[i] for c in cor[::-1]]) for i in range(3)], 1))
    m.torno("caldo", [(r(.026) - .003, .026), (.030, .0245), (0, .0245)], lados=n, lim=80)
    # pingo que escorreu por fora e boca do canudo mordida
    P, F = bola(.0052, .014, .0026, 8, 4)
    m.malha("atlas", P, F, (.020, .188, .0695), rot=(5, 16, 0), cor="#8A5230", lim=80)
    P, F = bola(.0036, .0045, .0026, 8, 3)
    m.malha("atlas", P, F, (.020, .160, .0670), rot=(5, 16, 0), cor="#8A5230", lim=80)
    pts = [(-.022, .028, .012), (.030, .150, .004), (.060, .222, -.004), (.074, .262, -.008), (.100, .292, -.016), (.128, .312, -.024)]
    m.tubo("atlas", pts, [.0105, .0105, .0105, .0098, .0105, .0105], lados=9, cor=TOMATE)
    # gelo quase derretido
    for x, z, g in ((-.018, -.020, 20), (.020, .024, 55)):
        m.caixa("atlas", (.022, .012, .020), (x, .028, z), ch=.004, seg=1, rot=(6, g, 8), cor="#E9E4DA")
    m.exportar()


def xicara_suja():
    """A xícara com pires da casa, vazia: borra no fundo, marca do gole na borda, anel de café no pires e a colherinha."""
    m = comida("xicara_suja", acab={"porcelana": ("#F6F0E4", 0.0, .35, None), "caldo": ("#3B2014", 0.0, .3, None), "metal": ("#AEB6BC", .5, .25, None)}, alcance=.03, sombra=.6)
    E = .39                       # MaquinaBebida.ESCALA_XICARA
    g, b = ler((RAIZ / (COMIDA + "xicara_vazia.glb")).read_bytes())
    for no in g["nodes"]:
        if "mesh" not in no or no["name"] == "pires":
            continue
        p = g["meshes"][no["mesh"]]["primitives"][0]
        P = acessor(g, b, p["attributes"]["POSITION"]).astype(float)
        F = acessor(g, b, p["indices"]).reshape(-1, 3).astype(int)
        if no["name"] == "alca":   # giro de 90° em X
            P = np.stack([P[:, 0], -P[:, 2], P[:, 1]], 1)
        P = (P + no.get("translation", [0, 0, 0])) * E
        _, u, inv = np.unique(P.round(5), axis=0, return_index=True, return_inverse=True)
        inv = inv.reshape(-1)
        F = [tuple(inv[f]) for f in F if len(set(inv[f])) == 3]
        m.malha("porcelana", P[u], F, lim=40)
        if no["name"] == "xicara_cafe":   # marca do gole: escorreu por fora, pro lado de quem bebeu
            parede = BVHTree.FromPolygons([Vector(v) for v in P[u]], F)
            for dx, y, r, h in ((.0, .0500, .0042, .0050), (.0015, .0400, .0020, .0085), (.0, .0290, .0030, .0036), (-.011, .0505, .0026, .0036)):
                p0, nn, _, _ = parede.ray_cast(Vector((dx, y, .2)), Vector((0, 0, -1)))
                if p0 is not None:
                    Q, G = bola(r, .0007, h, 8, 2)
                    m.malha("caldo", np.array(Q) @ alinha(np.array(nn) * np.sign(nn[2])).T, G, tuple(p0), lim=80, faz_sombra=False)
    n = 12
    m.torno("porcelana", [(0, 0), (.0577, 0), (.0694, .0101), (.0694, .0148), (.0600, .0148), (.0402, .0086), (0, .0086)], lados=n, lim=30)
    y0 = .0086 + .0004
    m.torno("caldo", [(.0468, y0 + .0024), (.0440, y0 + .0010)], (.004, 0, .003), lados=22, lim=60, faz_sombra=False)     # anel de café no pires
    m.torno("caldo", [(.0295, .0200), (.020, .0192), (0, .0190)], (0, 0, .0), lados=8, lim=60, faz_sombra=False)            # borra
    for x, z, r in ((.052, .022, .0032), (.049, .030, .0020), (-.044, .034, .0024)):
        P, F = bola(r, .0008, r * .8, 7, 2)
        m.malha("caldo", P, F, (x, .0118, z), lim=80, faz_sombra=False)
    # colherinha apoiada no pires
    m.tubo("metal", [(-.020, .0150, .058), (.010, .0165, .0545), (.040, .0185, .0440), (.060, .0190, .0330)], [.0016, .0014, .0016, .0024], lados=6)
    P, F = bola(.0105, .0022, .0068, 10, 4)
    m.malha("metal", P, F, (-.029, .0150, .0585), rot=(0, 5, 0), lim=80)
    m.exportar()


TODOS = [azeitona, bacon_cubo, frango_desfiado, molho_bbq_asinha, copo_sujo, xicara_suja]
if __name__ == "__main__":
    for f in TODOS:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
