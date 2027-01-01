import sys
from nucleo import *
import unha as un
import mao
import pe

MAO = dict(lu=1.56, unha=.96, avanca=.86)
PE = dict(lu=1.50, unha=.88, avanca=.80)


def caixa(p, c, meia, r):
    q = np.abs(p - v(*c)) - (v(*meia) - r)
    return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r


FOFO = [(.84, .012), (1.00, .002), (1.14, .004), (1.25, .016), (1.28, .030), (1.24, .044), (1.12, .054), (.88, .059), (.55, .061)]


def dedos_mao(c):
    r = []
    for nome, x, z, g, l, raio in (("mindinho", -.0570, .010, -17, .047, .0192), ("anelar", -.0205, -.002, -6, .059, .0206),
                                   ("medio", .0180, -.004, 4, .063, .0210), ("indicador", .0555, .004, 15, .057, .0206)):
        a = np.radians(g)
        b = np.array([x, .0255, z]); t = b + np.array([np.sin(a), 0, -np.cos(a)]) * l; t[1] = raio + .0012
        r.append(dict(nome=nome, p=[b, b + (t - b) * .4, b + (t - b) * .75, t], r=[raio * .96, raio * .99, raio * 1.02, raio * 1.04], giro=0))
    a, t = np.array([.056, .028, .062]), np.array([.0990, .0240, .0170])
    r.append(dict(nome="polegar", p=[a, a + (t - a) * .4, a + (t - a) * .75, t], r=[.0215, .0220, .0226, .0230], giro=-8))
    return r


def campo_mao(c):
    D = dedos_mao(c)

    def f(p):
        d = smin(caixa(p, (0, .0310, .046), (.0740, .0302, .050), .0300), elipsoide(p, (0, .034, .056), (.070, .032, .060)), .020)
        d = smin(d, cone(p, (0, .0320, .080), (0, .0320, .180), .0420, .0420, .80), .022)
        sai = d
        for i, q in enumerate(D):
            x = cone(p, q["p"][0], q["p"][1], q["r"][0], q["r"][1])
            for j in (1, 2):
                x = smin(x, cone(p, q["p"][j], q["p"][j + 1], q["r"][j], q["r"][j + 1]), .004)
            x = smin(d, x, .012 if i < 4 else .018)
            sai = x if i == 0 else smin(sai, x, .0025)
        return -smin(-sai, -(.0009 - p[..., 1]), .006)
    return f


def dedos_pe(c):
    r = []
    for i, (nome, x, z, g, l, raio) in enumerate((("dedao", -.0350, -.036, -5, .030, .0250), ("segundo", .0050, -.038, 2, .022, .0172), ("terceiro", .0345, -.031, 9, .022, .0170),
                                                  ("quarto", .0620, -.021, 13, .022, .0168), ("mindinho", .0850, -.004, 21, .022, .0164))):
        a = np.radians(g)
        t = np.array([x, raio + .001, z - .012]); b = t + np.array([-np.sin(a), .0015, np.cos(a)]) * (l + .012)
        r.append(dict(nome=nome, p=[b, b + (t - b) * .4, b + (t - b) * .75, t], r=[raio * .93, raio * .96, raio, raio], giro=(0, 0, 3, 6, 9)[i],
                      lu=c["lu"] if i == 0 else 1.50, unha=c["unha"] if i == 0 else .84, avanca=c["avanca"] if i == 0 else .78))
    return r


TORNO = np.array([.010, .062, .078])
PERNA = np.array([0, .46, .888])


def campo_pe(c):
    D = dedos_pe(c)

    def f(p):
        d = caixa(p, (.0130, .0320, .038), (.0640, .0312, .052), .0310)
        d = smin(d, elipsoide(p, (.0120, .0400, .046), (.0620, .0400, .060)), .024)
        d = smin(d, cone(p, (.010, .048, .050), TORNO, .040, .044), .026)
        d = smin(d, cone(p, TORNO, TORNO + PERNA * .14, .0440, .0430), .026)
        sai = d
        for i, q in enumerate(D):
            x = cone(p, q["p"][0], q["p"][1], q["r"][0], q["r"][1])
            for j in (1, 2):
                x = smin(x, cone(p, q["p"][j], q["p"][j + 1], q["r"][j], q["r"][j + 1]), .004)
            x = smin(d, x, .008)
            sai = x if i == 0 else smin(sai, x, .0060)
        return -smin(-sai, -(.0009 - p[..., 1]), .006)
    return f


def materiais(G, id, img, tecido, punho):
    G.material(f"{id}_pintura", "#F0B48A", .70, tex=G.textura(img, f"{id}_pele", 90))
    G.material(f"{id}_detalhe", "#FFFFFF", .32, tex=G.textura(un.textura_boneca(), f"{id}_unha", 92))
    G.material(f"{id}_tecido", tecido, .9, tex=G.textura(mao.textura_tecido(listra=0, grao=.014), f"{id}_{punho}", 88))


def faz_mao(alvo=2400, n=640, h=.0022):
    c = dict(MAO)
    U = mao.assenta(c, dedos_mao, campo_mao)
    f = campo_mao(c)
    corte = .126
    V, Q = casca(lambda p: np.maximum(f(p), p[..., 2] - corte), [-.110, -.004, -.110], [.135, .078, corte + .01], h)
    P, T, N = reduz(V, Q, alvo, f, tira=lambda x: x.calc_center_median().z > corte - .004)
    mn, mx = P.min(0), P.max(0)
    D = dedos_mao(c)
    rosa = [(d["p"][3] + [0, .004, 0], d["r"][3] * 1.6, .20) for d in D]
    img, uv = mao.textura(f, [mn[0], 0, mn[2]], mx, n, [], U, rosa, .42, .16, 5)
    G = Glb("mao_chibi")
    materiais(G, "mao_chibi", img, "#FFF1DC", "punho")
    G.malha("pele", [("mao_chibi_pintura", dict(P=P, N=N, U=uv(P), T=T))])
    G.malha("unha", [("mao_chibi_detalhe", un.lamina("redonda"))])
    m = mao.medida(P, corte - .022, corte - .008)
    G.malha("punho", [("mao_chibi_tecido", mao.punho(corte - .022, .064, *m, 24, perfil=FOFO))])
    G.no("pele", "pele")
    for i, q in enumerate(U):
        G.no(f"unha_{i + 1}", "unha", q["pos"], quat(q["M"]), (q["w"], q["w"], q["L"]))
    G.no("punho", "punho")
    G.salvar(mao.SAIDA / "mao_chibi.glb")
    mao.guarda("mao_chibi", [dict(no=f"unha_{i + 1}", dedo=q["nome"], pos=q["pos"].round(4).tolist(), largura=round(float(q["w"]), 4), comprimento=round(float(q["L"]), 4),
                                  giro_y=round(float(np.degrees(np.arctan2(q["M"][0, 2], q["M"][2, 2]))), 1)) for i, q in enumerate(U)])


def faz_pes(alvo=1600, n=640, h=.0022):
    c = dict(PE)
    U = mao.assenta(c, dedos_pe, campo_pe)
    f = campo_pe(c)
    e = (PERNA / np.linalg.norm(PERNA)).astype(F)
    o = (TORNO + PERNA * .056).astype(F)
    V, Q = casca(lambda p: np.maximum(f(p), (p - o) @ e), [-.100, -.004, -.105], [.120, .165, .205], h)
    P, T, N = reduz(V, Q, alvo, f, tira=lambda x: (np.array(x.calc_center_median()) - o) @ e > -.004)
    mn, mx = P.min(0), P.max(0)
    rosa = [(d["p"][3] + [0, .004, 0], d["r"][3] * 1.6, .20) for d in dedos_pe(c)]
    img, uv = mao.textura(f, [mn[0], 0, mn[2]], mx, n, [], U, rosa, .42, .16, 5)
    G = Glb("pes_chibi")
    materiais(G, "pes_chibi", img, "#8FC1CC", "barra")
    b = mao.punho(0, .060, .0440, .0440, 0, n=20, piso=-9, perfil=FOFO)
    R = np.stack([[1, 0, 0], np.cross(e, [1, 0, 0]), e], 1)
    barra = dict(P=b["P"] @ R.T + TORNO + PERNA * .026, N=b["N"] @ R.T, U=b["U"], T=b["T"])
    pele = dict(P=P, N=N, U=uv(P), T=T)
    for lado, m in (("d", lambda x: x), ("e", pe.espelha)):
        G.malha(f"pele_{lado}", [("pes_chibi_pintura", m(pele))]); G.malha(f"barra_{lado}", [("pes_chibi_tecido", m(barra))])
    G.malha("unha", [("pes_chibi_detalhe", un.lamina("redonda", 10, 4))])
    dados = []
    for lado, s in (("e", -1), ("d", 1)):
        x0 = s * .084
        pai = G.no(f"pe_{lado}", pos=(x0, 0, 0))
        G.no(f"pele_{lado}", f"pele_{lado}", pai=pai); G.no(f"barra_{lado}", f"barra_{lado}", pai=pai)
        for i, q in enumerate(U):
            E = np.diag([s, 1, 1]); M = E @ q["M"] @ E; pos = q["pos"] * [s, 1, 1]
            G.no(f"unha_{lado}{i + 1}", "unha", pos, quat(M), (q["w"], q["w"], q["L"]), pai=pai)
            dados.append(dict(no=f"unha_{lado}{i + 1}", dedo=q["nome"], pos=(pos + [x0, 0, 0]).round(4).tolist(), largura=round(float(q["w"]), 4),
                              comprimento=round(float(q["L"]), 4), giro_y=round(float(np.degrees(np.arctan2(M[0, 2], M[2, 2]))), 1)))
    G.salvar(mao.SAIDA / "pes_chibi.glb")
    mao.guarda("pes_chibi", dados)


if __name__ == "__main__":
    for x in sys.argv[1:] or ("mao", "pes"):
        dict(mao=faz_mao, pes=faz_pes)[x]()
