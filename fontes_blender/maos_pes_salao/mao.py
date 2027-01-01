import sys
import numpy as np
from PIL import Image, ImageFilter
from nucleo import *
import unha as un

SAIDA = pathlib.Path(__file__).resolve().parents[2] / "assets/modelos/oficina"
UNHAS = SAIDA.parents[2] / "fontes_dados/unhas_modelos.json"


def guarda(id, dados):
    t = json.loads(UNHAS.read_text()) if UNHAS.exists() else {}
    t[id] = dados
    UNHAS.write_text(json.dumps(dict(sorted(t.items())), indent=1) + "\n")

MAOS = {
    "delicada": dict(comp=.88, grosso=1.06, palma=1.03, unha=1.18, forma="amendoada", lu=1.50),
    "gordinha": dict(comp=.72, grosso=1.26, palma=1.16, unha=1.12, forma="redonda", lu=1.50),
}
DEDOS = [
    ("mindinho", (-.066, .008), (-.107, -.096), .0148, .0120),
    ("anelar", (-.0315, -.006), (-.0365, -.156), .0168, .0134),
    ("medio", (.0065, -.010), (.0100, -.174), .0174, .0138),
    ("indicador", (.0445, -.004), (.0660, -.150), .0172, .0136),
]


def dedos(c):
    r = []
    for nome, b, t, ra, rb in DEDOS:
        b, t = np.array(b) * [c["palma"], 1], np.array(t) * [c["palma"], 1]
        t = b + (t - b) * c["comp"]
        ra, rb = ra * c["grosso"], rb * c["grosso"]
        q = lambda s, y: np.array([*(b + (t - b) * s), 0])[[0, 2, 1]] + [0, y, 0]
        pts = [q(0, .030 * c["grosso"] ** .5), q(.44, .0325 * c["grosso"] ** .5), q(.76, .0235 * c["grosso"] ** .5), q(1, rb + .0015)]
        r.append(dict(nome=nome, p=pts, r=[ra, ra * .955, (ra + rb) / 2 * .98, rb], giro=0))
    g = c["grosso"]
    k = c["palma"]
    a, b_, d = np.array([.060 * k, .025, .074]), np.array([.090 * k, .0235, .030]), np.array([.116 * k, .0190 * g ** .5, -.006])
    d = b_ + (d - b_) * (1 + .6 * (c["comp"] - .9))
    r.append(dict(nome="polegar", p=[a, (a + b_) / 2 + [.002, .002, 0], b_, d], r=[.0215 * g, .0200 * g, .0178 * g, .0150 * g], giro=-16))
    return r


def campo(c):
    D = dedos(c)
    k = c["palma"]
    pulso = [(-.030 * k, .030, .128), (-.010 * k, .032, .130), (.010 * k, .032, .130), (.026 * k, .030, .128)]

    def f(p):
        palma = None
        for i, d in enumerate(D[:4]):
            m = cone(p, d["p"][0] + np.array([0, -.001, .006]), pulso[i], .0215 * c["grosso"] ** .6, .0235 * c["grosso"] ** .4, .95)
            palma = m if palma is None else smin(palma, m, .022)
        palma = smin(palma, cone(p, (-.022 * k, .031, .125), (-.020 * k, .033, .235), .030, .031, .92), .03)
        palma = smin(palma, cone(p, (.012 * k, .031, .125), (.008 * k, .033, .235), .030, .031, .92), .03)
        te = D[4]
        palma = smin(palma, cone(p, te["p"][0], (.026 * k, .029, .122), .0235 * c["grosso"] ** .6, .021, .95), .026)
        palma = smin(palma, elipsoide(p, (-.050 * k, .020, .070), (.020, .018, .040)), .016)
        sai = palma
        for i, d in enumerate(D):
            x = None
            for j in range(3):
                y = cone(p, d["p"][j], d["p"][j + 1], d["r"][j], d["r"][j + 1], .94)
                x = y if x is None else smin(x, y, .005)
            x = smin(x, np.linalg.norm((p - (d["p"][1] + [0, .0006, 0]).astype(F)) * v(1, 1.04, .9), axis=-1) - d["r"][1] * 1.0, .006)
            sai = np.minimum(sai, smin(palma, x, .016 if i < 4 else .022)) if i == 0 else smin(sai, smin(palma, x, .016 if i < 4 else .022), .0035)
            if i < 4:
                sai = smin(sai, np.linalg.norm((p - (d["p"][0] + [0, .0045, .004]).astype(F)), axis=-1) - d["r"][0] * .96, .014)
        chao = .0009 - p[..., 1]
        return -smin(-sai, -chao, .004)
    return f


def assenta(c, dedos=None, campo=None):
    dedos, campo = dedos or globals()["dedos"], campo or globals()["campo"]
    c["_unhas"] = []
    f = campo(c)
    U = []
    for d in dedos(c):
        a, b = d["p"][2], d["p"][3]
        ei = (b - a) / np.linalg.norm(b - a)
        r = d["r"][3]
        w = d.get("lu", c["lu"]) * r
        L = w * d.get("unha", c["unha"])
        frente = b + ei * r * d.get("avanca", c.get("avanca", 1.10))
        lado = np.cross(ei, [0, 1, 0]); lado /= np.linalg.norm(lado)
        cima = np.cross(lado, ei)
        g = np.radians(d["giro"])
        cima = cima * np.cos(g) + lado * np.sin(g)
        def topo(s):
            o = frente - ei * s
            t = .05
            for _ in range(60):
                t -= float(f((o + cima * t)[None].astype(F))[0]) * .9
            return o + cima * t
        p0, p1 = topo(L * .93), topo(r * .75)
        z = (p0 - p1) / np.linalg.norm(p0 - p1)
        x = np.cross(cima, z); x /= np.linalg.norm(x)
        y = np.cross(z, x)
        M = np.stack([x, y, z], 1)
        h = (un.RAIO - np.sqrt(un.RAIO ** 2 - .25)) * w
        U.append(dict(nome=d["nome"], pos=p0 - y * (h - .078 * w), M=M, w=w, L=L))
    c["_unhas"] = U
    return U


def rampa(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def textura(f, lo, hi, n, eixos, unhas, rosados, sombra=.85, borda=.34, macio=0):
    W, Hh = hi[0] - lo[0], hi[2] - lo[2]
    lado = max(W, Hh)
    px = lado / n
    Z, X = np.mgrid[0:n, 0:n] * px + px / 2
    X, Z = (X + lo[0]).astype(F), (Z + lo[2]).astype(F)
    Y = np.full_like(X, hi[1] + .002)
    g = 4
    y = np.full_like(X[::g, ::g], hi[1] + .002)
    for _ in range(30):
        y = np.maximum(y - em_partes(f, np.stack([X[::g, ::g], y, Z[::g, ::g]], -1)) * .8, 0)
    y = np.asarray(Image.fromarray(y).resize((n, n), Image.BILINEAR))
    Y = np.minimum(y + .0015, hi[1])
    for _ in range(5):
        Y = np.maximum(Y - em_partes(f, np.stack([X, Y, Z], -1)) * .85, 0)
    P = np.stack([X, Y, Z], -1)
    N = normal(f, P)
    ao = np.zeros_like(X)
    for h, peso in ((.004, 1.1), (.009, .8), (.018, .55), (.030, .3)):
        ao += np.clip(h - em_partes(f, P + N * h), 0, h) / h * peso
    ao = np.clip(ao / 2.0, 0, 1)
    if macio:
        perto = np.full_like(X, 9)
        for u in unhas:
            l = (P - u["pos"].astype(F)) @ u["M"].astype(F)
            perto = np.minimum(perto, np.hypot(np.maximum(np.abs(l[..., 0]) / u["w"] - .5, 0), np.maximum(np.maximum(l[..., 2], -l[..., 2] - u["L"]) / u["w"], 0)))
        ao = ao * (.10 + .90 * rampa(perto, 0, .55))
        unhas = []
    fora = (em_partes(f, P) > .002) | (N[..., 1] < .34)
    cor = np.ones((n, n, 3))
    def junta(k, tom):
        nonlocal cor
        cor = cor * (1 - np.clip(k, 0, 1)[..., None] * (1 - np.array(tom)))
    cor *= 1.0
    for (c0, raio, forca) in rosados:
        q = np.sqrt(((P - np.array(c0, F)) ** 2).sum(-1)) / raio
        junta(np.exp(-q ** 2 * 1.6) * forca, [1.0, .80, .76])
    for (c0, dirz, r, forca, n_linhas) in eixos:
        d = np.array(dirz) / np.linalg.norm(dirz)
        q = P - np.array(c0, F)
        s = q @ d.astype(F)
        lat = q @ np.cross([0, 1, 0], d).astype(F)
        for j, (ds, am, lg) in enumerate([(0, 1, .70), (.24, .45, .42), (-.24, .40, .42)][:n_linhas]):
            curva_ = ds * r + .30 * r * (lat / r) ** 2 * (1 if ds > 0 else -1 if ds < 0 else .3)
            k = np.exp(-((s - curva_) / (.050 * r)) ** 2) * (1 - rampa(np.abs(lat) / r, lg * .45, lg)) * am
            junta(k * forca * .62, [.84, .68, .62])
            k2 = np.exp(-((s - curva_ - .055 * r) / (.045 * r)) ** 2) * (1 - rampa(np.abs(lat) / r, lg * .45, lg)) * am
            cor = cor * (1 + .045 * (k2 * forca)[..., None])
    for u in unhas:
        l = (P - u["pos"].astype(F)) @ u["M"].astype(F)
        a, b = l[..., 0] / u["w"], -l[..., 2] / u["L"]
        fora_u = np.maximum(np.abs(a) - .5, np.maximum(-b * .9, b - .95))
        junta(np.exp(-np.clip(fora_u, 0, 9) ** 2 / .020) * borda * (np.abs(l[..., 1]) < u["w"]), [.98, .78, .74])
        embaixo = (np.abs(a) < .56) & (b > -.08) & (b < 1.0) & (np.abs(l[..., 1]) < u["w"])
        ao = np.where(embaixo, ao * .15, ao)
    junta(ao * sombra, [.72, .52, .46])
    cor = np.clip(cor, 0, 1)
    img = Image.fromarray((cor * 255).astype(np.uint8))
    A = np.asarray(img, float) * ~fora[..., None]
    M = (~fora).astype(float)
    for raio in (1, 2, 4, 8, 16, 32):
        g1 = np.exp(-.5 * (np.fft.fftfreq(n) * 2 * np.pi * raio) ** 2)
        g2 = np.exp(-.5 * (np.fft.rfftfreq(n) * 2 * np.pi * raio) ** 2)
        bl = lambda q: np.fft.irfft2(np.fft.rfft2(q) * g1[:, None] * g2, (n, n))
        m2 = bl(M)
        cheio = (M < .5) & (m2 > .02)
        A2 = np.stack([bl(A[..., k] * (M > .5)) for k in range(3)], -1) / np.maximum(bl((M > .5).astype(float)), 1e-4)[..., None]
        A[cheio] = A2[cheio]; M[cheio] = 1
    A[M < .5] = 240
    if macio:
        A[A.sum(-1) == 720] = 252
        k = np.exp(-.5 * (np.arange(-4 * macio, 4 * macio + 1) / macio) ** 2); k /= k.sum()
        B = np.pad(A, ((4 * macio,) * 2, (4 * macio,) * 2, (0, 0)), "edge")
        for e in (0, 1):
            B = np.apply_along_axis(lambda q: np.convolve(q, k, "valid"), e, B)
        A = B
    borr = Image.fromarray(np.clip(A, 0, 255).astype(np.uint8))
    return borr, lambda V: np.stack([(V[:, 0] - lo[0]) / lado, (V[:, 2] - lo[2]) / lado], 1)


def punho(z0, comp, rx, ry, cy, cx=0.0, n=26, piso=.0008, perfil=None):
    perfil = perfil or [(.80, .010), (.90, .002), (1.06, .0), (1.15, .005), (1.20, .016), (1.18, .029), (1.10, .0375), (1.055, .040), (1.065, .046), (1.085, comp - .016), (1.05, comp - .008), (.94, comp - .002), (.70, comp + .001)]
    t = np.linspace(0, 2 * np.pi, n, endpoint=False)
    P, T = [], []
    for s, z in perfil:
        onda = 1 + .012 * np.sin(5 * t + z * 90)
        x = np.sign(np.cos(t)) * np.abs(np.cos(t)) ** .9 * rx * s * onda + cx
        y = np.maximum(np.sign(np.sin(t)) * np.abs(np.sin(t)) ** .9 * ry * s * onda + cy, piso)
        P.append(np.stack([x, y, 0 * t + z0 + z], 1))
    for j in range(len(perfil) - 1):
        for i in range(n):
            a, b = j * n + i, j * n + (i + 1) % n
            T += [(a, b, b + n), (a, b + n, a + n)]
    P.append(np.array([[cx, max(cy, piso + .002), z0 + comp + .002]]))
    k = len(perfil) * n
    T += [(k - n + i, k - n + (i + 1) % n, k) for i in range(n)]
    P = np.concatenate(P)
    U = np.stack([(np.arange(len(P)) % n) / n, (P[:, 2] - z0) / comp], 1)
    tampa = np.arange(len(P)) >= (len(perfil) - 2) * n
    U[tampa] = np.stack([.5 + (P[tampa, 0] - cx) * 2.2, .28 + (P[tampa, 1] - cy) * 1.6], 1)
    return facetas(P, T, U, 70)


def textura_tecido(n=128, listra=.22, grao=.028):
    rng = np.random.default_rng(4)
    a = rng.random((n, n * 4))
    g = Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.1))
    g = np.asarray(g, float); g = (g - g.mean()) / g.std()
    y = np.mgrid[0:n, 0:n * 4][0] / n
    t = np.clip(.95 + grao * g, 0, 1) * (1 - listra * np.exp(-((y - .60) / .035) ** 2)) * (1 - .18 * np.exp(-(y / .05) ** 2))
    return Image.fromarray((np.stack([t, t * .985, t * .965], -1).clip(0, 1) * 255).astype(np.uint8))


def medida(P, a, b):
    q = P[(P[:, 2] > a) & (P[:, 2] < b)]
    x0, x1, y0, y1 = q[:, 0].min(), q[:, 0].max(), q[:, 1].min(), q[:, 1].max()
    return (x1 - x0) / 2 + .0015, (y1 - y0) / 2 + .0015, (y0 + y1) / 2, (x0 + x1) / 2


def faz(nome, alvo=3000, n=768, h=.0021):
    c = dict(MAOS[nome])
    U = assenta(c)
    f = campo(c)
    corte = .150
    lo = [-.135 * c["palma"], -.004, -.19]; hi = [.15 * c["palma"], .072, corte + .01]
    V, Q = casca(lambda p: np.maximum(f(p), p[..., 2] - corte), lo, hi, h)
    g = f
    P, T, N = reduz(V, Q, alvo, g, tira=lambda x: x.calc_center_median().z > corte - .004)
    mn, mx = P.min(0), P.max(0)
    D = dedos(c)
    eixos, rosa = [], []
    for i, d in enumerate(D):
        dr = d["p"][1] - d["p"][0]
        if i < 4:
            eixos.append((d["p"][1], dr, d["r"][1], .85, 3)); eixos.append((d["p"][2], d["p"][3] - d["p"][2], d["r"][2], .6, 2))
            rosa += [(d["p"][1] + [0, d["r"][1], 0], d["r"][1] * 1.25, .42), (d["p"][0] + [0, d["r"][0], 0], d["r"][0] * 1.3, .34)]
        else:
            eixos.append((d["p"][2], d["p"][3] - d["p"][2], d["r"][2], .75, 3))
            rosa.append((d["p"][2] + [0, d["r"][2], 0], d["r"][2] * 1.2, .36))
        rosa.append((d["p"][3], d["r"][3] * 1.5, .42))
    img, uv = textura(f, [mn[0], 0, mn[2]], mx, n, eixos, U, rosa)
    id = f"mao_{nome}"
    G = Glb(id)
    G.material(f"{id}_pintura", "#F3C7A4", .58, tex=G.textura(img, f"{id}_pele", 88))
    G.material(f"{id}_detalhe", "#FFFFFF", .32, tex=G.textura(un.textura_natural(), f"{id}_unha", 92))
    G.material(f"{id}_tecido", "#7FA287", .9, tex=G.textura(textura_tecido(), f"{id}_punho", 88))
    G.malha("pele", [(f"{id}_pintura", dict(P=P, N=N, U=uv(P), T=T))])
    G.malha("unha", [(f"{id}_detalhe", un.lamina(c["forma"]))])
    k = c["palma"]
    G.malha("punho", [(f"{id}_tecido", punho(corte - .018, .062, *medida(P, corte - .018, corte - .006), 24))])
    G.no("pele", "pele")
    for i, q in enumerate(U):
        G.no(f"unha_{i + 1}", "unha", q["pos"], quat(q["M"]), (q["w"], q["w"], q["L"]))
    G.no("punho", "punho")
    G.salvar(SAIDA / f"{id}.glb")
    dados = [dict(no=f"unha_{i + 1}", dedo=q["nome"], pos=q["pos"].round(4).tolist(), largura=round(float(q["w"]), 4), comprimento=round(float(q["L"]), 4),
                  giro_y=round(float(np.degrees(np.arctan2(q["M"][0, 2], q["M"][2, 2]))), 1)) for i, q in enumerate(U)]
    guarda(id, dados)


if __name__ == "__main__":
    for x in sys.argv[1:] or MAOS:
        faz(x)
