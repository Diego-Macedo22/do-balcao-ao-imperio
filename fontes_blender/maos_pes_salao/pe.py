import sys
from nucleo import *
import unha as un
import mao

SAIDA = mao.SAIDA
PES = {
    "delicado": dict(grosso=1.0, larg=1.0, comp=1.0, lu=1.46, unha=.92, forma="redonda", avanca=.90),
    "gordinho": dict(grosso=1.14, larg=1.10, comp=.84, lu=1.44, unha=.90, forma="redonda", avanca=.90),
}
DEDOS = [
    ("dedao", (-.043, .000), (-.037, -.098), .0205, .0195),
    ("segundo", (-.008, -.020), (-.0075, -.093), .0135, .0122),
    ("terceiro", (.0160, -.016), (.0195, -.082), .0128, .0116),
    ("quarto", (.0380, -.008), (.0450, -.067), .0124, .0112),
    ("mindinho", (.0575, .006), (.0680, -.046), .0122, .0112),
]
TORNO = np.array([.002, .064, .112])
PERNA = np.array([0, .46, .888])


def dedos(c):
    r = []
    for i, (nome, b, t, ra, rb) in enumerate(DEDOS):
        b, t = np.array(b) * [c["larg"], 1], np.array(t) * [c["larg"], 1]
        t = b + (t - b) * c["comp"]
        ra, rb = ra * c["grosso"], rb * c["grosso"]
        q = lambda s, y: np.array([*(b + (t - b) * s), 0])[[0, 2, 1]] + [0, y, 0]
        if i == 0:
            p = [q(0, .0235), q(.45, ra * 1.03), q(.78, rb * 1.02), q(1, rb)]
            raios = [ra, ra * .88, rb * .98, rb * .97]
        else:
            p = [q(0, .0220), q(.48, .0225 * c["grosso"] ** .5), q(.78, rb * 1.18), q(1, rb * 1.02)]
            raios = [ra, ra * .86, rb * .93, rb]
        r.append(dict(nome=nome, p=p, r=raios, giro=(3, 0, 3, 7, 12)[i], lu=c["lu"] if i == 0 else 1.40, unha=c["unha"] if i == 0 else .82, avanca=.84 if i == 0 else .76))
    return r


def campo(c):
    D = dedos(c)
    g, l = c["grosso"] ** .5, c["larg"]

    def f(p):
        corpo = None
        for i, d in enumerate(D):
            fim = TORNO + [(-.014, -.007, 0, .007, .012)[i] * l, (0, .004, .002, -.008, -.016)[i], .0]
            m = cone(p, d["p"][0] + np.array([0, .001 if i else .002, .010]), fim, (.0215, .0200, .0195, .0185, .0180)[i] * g, .030 * g)
            corpo = m if corpo is None else smin(corpo, m, .024)
        corpo = smin(corpo, elipsoide(p, (.000, .029, .128), (.033 * l, .030, .040)), .030)
        corpo = smin(corpo, elipsoide(p, (.040 * l, .018, .060), (.024, .018, .055)), .022)
        corpo = smin(corpo, elipsoide(p, (-.037 * l, .020, .016), (.022, .020, .028)), .016)
        corpo = smin(corpo, cone(p, TORNO + [0, .002, .008], TORNO + PERNA * .12, .0325 * g, .034 * g), .026)
        for s in (-1, 1):
            corpo = smin(corpo, np.linalg.norm(p - v(.002 + s * .0285 * l, .062, .124), axis=-1) - .0105, .018)
        sai = None
        for i, d in enumerate(D):
            x = None
            for j in range(3):
                y = cone(p, d["p"][j], d["p"][j + 1], d["r"][j], d["r"][j + 1], .96)
                x = y if x is None else smin(x, y, .004)
            x = smin(corpo, x, .014 if i == 0 else .011)
            sai = x if sai is None else smin(sai, x, .0022)
        return -smin(-sai, -(.0009 - p[..., 1]), .004)
    return f


def espelha(m):
    return dict(P=m["P"] * [-1, 1, 1], N=m["N"] * [-1, 1, 1], U=m["U"], T=m["T"][:, ::-1])


def bainha(c):
    g = c["grosso"] ** .5
    m = mao.punho(0, .060, .0345 * g, .0345 * g, 0, n=18, piso=-9)
    P, N = m["P"], m["N"]
    e = PERNA / np.linalg.norm(PERNA)
    R = np.stack([[1, 0, 0], np.cross(e, [1, 0, 0]), e], 1)
    return dict(P=P @ R.T + TORNO + PERNA * .046, N=N @ R.T, U=m["U"], T=m["T"])


def faz(nome, alvo=1650, n=768, h=.0020):
    c = dict(PES[nome])
    U = mao.assenta(c, dedos, campo)
    f = campo(c)
    e = (PERNA / np.linalg.norm(PERNA)).astype(F)
    o = (TORNO + PERNA * .080).astype(F)
    V, Q = casca(lambda p: np.maximum(f(p), (p - o) @ e), [-.082 * c["larg"], -.004, -.128], [.098 * c["larg"], .155, .215], h)
    P, T, N = reduz(V, Q, alvo, f, tira=lambda x: (np.array(x.calc_center_median()) - o) @ e > -.004)
    mn, mx = P.min(0), P.max(0)
    D = dedos(c)
    eixos, rosa = [], []
    for i, d in enumerate(D):
        k = 2 if i == 0 else 1
        eixos.append((d["p"][k], d["p"][k + 1] - d["p"][k], d["r"][k], .8 if i == 0 else .7, 3 if i == 0 else 2))
        rosa += [(d["p"][k] + [0, d["r"][k], 0], d["r"][k] * 1.3, .36), (d["p"][3], d["r"][3] * 1.5, .42)]
    rosa += [((-.050 * c["larg"], .024, .004), .026, .34), ((.072 * c["larg"], .018, .022), .020, .30), ((.000, .020, .160), .030, .30)]
    img, uv = mao.textura(f, [mn[0], 0, mn[2]], mx, n, eixos, U, rosa)
    id = f"pes_{nome}"
    G = Glb(id)
    G.material(f"{id}_pintura", "#F3C7A4", .58, tex=G.textura(img, f"{id}_pele", 88))
    G.material(f"{id}_detalhe", "#FFFFFF", .32, tex=G.textura(un.textura_natural(), f"{id}_unha", 92))
    G.material(f"{id}_tecido", "#5F8FA3", .9, tex=G.textura(mao.textura_tecido(), f"{id}_barra", 88))
    pele, lam, bar = dict(P=P, N=N, U=uv(P), T=T), un.lamina(c["forma"], 10, 4), bainha(c)
    for lado, m in (("d", lambda x: x), ("e", espelha)):
        G.malha(f"pele_{lado}", [(f"{id}_pintura", m(pele))]); G.malha(f"barra_{lado}", [(f"{id}_tecido", m(bar))])
    G.malha("unha", [(f"{id}_detalhe", lam)])
    dados = []
    for lado, s in (("e", -1), ("d", 1)):
        x0 = s * .083 * c["larg"]
        pai = G.no(f"pe_{lado}", pos=(x0, 0, 0))
        G.no(f"pele_{lado}", f"pele_{lado}", pai=pai); G.no(f"barra_{lado}", f"barra_{lado}", pai=pai)
        for i, q in enumerate(U):
            E = np.diag([s, 1, 1])
            M = E @ q["M"] @ E
            pos = q["pos"] * [s, 1, 1]
            G.no(f"unha_{lado}{i + 1}", "unha", pos, quat(M), (q["w"], q["w"], q["L"]), pai=pai)
            dados.append(dict(no=f"unha_{lado}{i + 1}", dedo=q["nome"], pos=(pos + [x0, 0, 0]).round(4).tolist(), largura=round(float(q["w"]), 4),
                              comprimento=round(float(q["L"]), 4), giro_y=round(float(np.degrees(np.arctan2(M[0, 2], M[2, 2]))), 1)))
    G.salvar(SAIDA / f"{id}.glb")
    mao.guarda(id, dados)


if __name__ == "__main__":
    for x in sys.argv[1:] or PES:
        faz(x)
