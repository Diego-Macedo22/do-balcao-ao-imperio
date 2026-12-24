"""Texturas neutras dos acabamentos (512 px = 1 m, repetem nos dois sentidos).
A cor vem do albedo do material: aqui só tem veio, poro, junta e relevo, quase branco.
O veio da madeira corre no U (horizontal da imagem), igual ao UV em metros do base.py.
Uso: /root/ferr/bl/bin/python fontes_blender/estudio/texturas.py [nomes...]"""
import sys, pathlib
import numpy as np
from PIL import Image

N = 512
SAIDA = pathlib.Path(__file__).resolve().parents[2] / "assets/texturas/materiais"
V, U = np.meshgrid((np.arange(N) + .5) / N, (np.arange(N) + .5) / N, indexing="ij")
TAU = 2 * np.pi


def ruido(sem, fu, fv, queda=2.0):
    """Ruído que repete: branco filtrado no espectro. fu/fv = quantas ondas por metro em cada eixo."""
    r = np.random.default_rng(sem)
    ku = np.fft.fftfreq(N, 1 / N)[None, :] / fu
    kv = np.fft.fftfreq(N, 1 / N)[:, None] / fv
    f = np.exp(-(ku ** 2 + kv ** 2) ** (queda / 2) / 2)
    f[0, 0] = 0
    x = np.fft.ifft2(np.fft.fft2(r.standard_normal((N, N))) * f).real
    return x / (x.std() + 1e-9)


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def pega(img, u, v):
    """Lê a imagem em (u, v) com repetição e interpolação."""
    x, y = (u % 1) * N - .5, (v % 1) * N - .5
    x0, y0 = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - x0, y - y0
    g = lambda i, j: img[j % N, i % N]
    return (g(x0, y0) * (1 - fx) + g(x0 + 1, y0) * fx) * (1 - fy) + (g(x0, y0 + 1) * (1 - fx) + g(x0 + 1, y0 + 1) * fx) * fy


def aneis(r, corte=.72):
    """Perfil do anel de crescimento: sobe devagar e fecha numa linha escura."""
    p = r % 1
    return suave(.15, corte, p) * (1 - suave(corte + .1, 1.0, p))


def poros(sem, comprimento, fino, quanto):
    x = ruido(sem, comprimento, fino, 2)
    return suave(quanto, quanto + .8, x)


def salva(nome, img, tinta=(1., 1., 1.), contraste_max=None):
    """tinta: leve desvio quente/frio do escuro pro claro (a sombra do veio nunca é cinza morto)."""
    img = np.clip(img, 0, 1)
    if img.ndim == 2:
        t = np.array(tinta)
        img = img[..., None] ** t[None, None, :]
    SAIDA.mkdir(parents=True, exist_ok=True)
    Image.fromarray((img * 255 + .5).astype(np.uint8)).save(SAIDA / f"{nome}.png", optimize=True)
    print(nome, "media %.2f min %.2f" % (img.mean(), img.min()))


QUENTE = (.72, 1.0, 1.28)  # expoente por canal: escuro puxa pro marrom


def madeira_fina():
    # veio reto e apertado (freixo/faia): muitas linhas finas, quase paralelas
    w = ruido(1, .9, 4) * .30 + ruido(2, 2, 12) * .07
    r = V * 34 + w * 2.2
    x = .95 - .15 * aneis(r, .8) * (.6 + .4 * suave(-1, 1, ruido(3, 2, 8)))
    x -= .035 * ruido(4, 3, 120) + .10 * poros(5, 9, 170, 1.4)
    salva("madeira_fina", x + .02 * ruido(6, 1.5, 3), QUENTE)


def madeira_media():
    # carvalho: linhas onduladas com espaçamento irregular e poros curtos
    w = ruido(11, 0.8, 2.2) * .62 + ruido(12, 1.8, 6) * .16
    r = V * 15 + w * 2.0
    x = .95 - .22 * aneis(r) * (.55 + .45 * suave(-1, 1, ruido(13, 1.5, 6)))
    x -= .035 * ruido(14, 4, 110) + .20 * poros(15, 14, 150, 1.5)
    salva("madeira_media", x + .025 * ruido(16, 1.2, 2.5), QUENTE)


def madeira_larga():
    # catedral (nogueira/imbuia): arcos largos no meio de cada tábua de 25 cm
    n = 4
    k = np.floor(V * n).astype(int) % n
    v = (V * n) % 1 - .5
    x = np.zeros((N, N))
    rng = np.random.default_rng(21)
    for i in range(n):
        desl, inv, arcos = rng.uniform(-.14, .14), rng.choice([-1, 1]), rng.integers(4, 7)
        vv = v - desl + .035 * ruido(40 + i, 1.0, 1.6)
        # parábolas encaixadas (corte tangencial): abrem no meio e viram linhas retas nas beiradas
        r = 34 * vv ** 2 / (1 + 1.1 * np.abs(vv)) + inv * arcos * U + ruido(30 + i, 1.6, 4) * .17 + rng.random()
        y = .94 - .27 * aneis(r, .78) + rng.uniform(-.035, .025)
        x = np.where(k == i, y, x)
    x -= .04 * ruido(22, 3, 100) + .13 * poros(23, 10, 140, 1.5)
    junta = np.abs(v)
    x *= 1 - .42 * suave(.488, .4965, junta)
    salva("madeira_larga", x, QUENTE)


def madeira_nos():
    # pinho rústico: tábuas de 20 cm, veio que desvia dos nós
    rng = np.random.default_rng(31)
    nt = 5
    k = np.floor(V * nt).astype(int)
    r = V * 17 + ruido(32, 1, 3) * .9 + ruido(33, 3, 9) * .15
    escuro = np.zeros((N, N))
    tons = rng.uniform(-.05, .04, nt)
    r = r + np.array([0, .37, .71, .22, .55])[k] * 3
    for (t, u0) in [(0, .22), (1, .74), (2, .40), (3, .90), (4, .55), (2, .93), (4, .12)]:
        v0 = (t + rng.uniform(.36, .64)) / nt
        du = ((U - u0 + .5) % 1) - .5
        dv = V - v0
        s = rng.uniform(.75, 1.15)
        so_tabua = (k == t)
        d = np.sqrt((du / 1.7) ** 2 + dv ** 2) / s
        empurra = np.sign(dv) * 1.9 * np.exp(-(d / .036) ** 2)  # as linhas abrem em volta do nó
        r = r - np.where(so_tabua, empurra * 1.0, 0)
        no = 1 - suave(.013, .019, d)
        anel_no = .5 + .5 * np.sin(d * TAU * 210)
        escuro = np.maximum(escuro, np.where(so_tabua, no * (.42 + .16 * anel_no), 0))
        escuro = np.maximum(escuro, np.where(so_tabua, .20 * (1 - suave(.018, .042, d)), 0))
    x = .95 - .20 * aneis(r, .75) - .03 * ruido(34, 3, 100) + tons[k]
    v = (V * nt) % 1
    x = x * (1 - escuro)
    x *= 1 - .45 * suave(.480, .494, np.abs(v - .5))
    salva("madeira_nos", x, QUENTE)


def madeira_espinha():
    # espinha de peixe: tacos de 6,25 x 25 cm
    K, W = 4, 1 / 16
    i, j = np.floor(U / W).astype(int), np.floor(V / W).astype(int)
    m = (i - j) % (2 * K)
    deitado = m < K
    al = np.where(deitado, (m + (U / W) % 1), ((2 * K - 1 - m) + (V / W) % 1)) / K  # 0..1 ao longo do taco
    at = np.where(deitado, (V / W) % 1, (U / W) % 1)
    ini = np.where(deitado, i - m, i)
    lin = np.where(deitado, j, j - (2 * K - 1 - m))
    chave = ((ini % 16) * 73 + (lin % 16) * 151 + np.where(deitado, 0, 977)) % 4099
    tab = np.random.default_rng(41).random((4099, 3))
    base = .95 - .20 * aneis(V * 24 + ruido(42, 1.4, 4) * 1.6) - .035 * ruido(43, 4, 110) - .10 * poros(44, 12, 150, 1.5)
    x = pega(base, al * K * W + tab[chave, 0], at * W + tab[chave, 1]) + (tab[chave, 2] - .5) * .17
    borda = np.minimum(np.minimum(at, 1 - at) * W, np.minimum(al, 1 - al) * K * W)
    x *= 1 - .45 * (1 - suave(.0006, .0026, borda))
    salva("madeira_espinha", x - .01, QUENTE)


def marmore():
    wu = ruido(51, 2, 2) * .055 + ruido(52, 6, 6) * .014
    wv = ruido(53, 2, 2) * .055 + ruido(54, 6, 6) * .014
    def veio(sem, f, larg):
        n = pega(ruido(sem, f, f * 1.5), U + wu, V + wv)
        return np.exp(-np.abs(n) / larg)
    forca = suave(-.6, 1.4, ruido(58, 2, 2))
    x = .955 - (.34 * veio(55, 1.6, .035) + .24 * veio(55, 1.6, .16)) * (.35 + .65 * forca) - .20 * veio(56, 3.2, .08) * forca
    x -= .10 * suave(-.5, 2, pega(ruido(57, 2.4, 2.4), U + wu, V + wv)) + .012 * ruido(59, 30, 30)
    salva("marmore", x, (1.08, 1.0, .92))


def _celulas(sem, n):
    """Voronoi que repete: (distância, 2ª distância, dono) e os sorteios de cada célula."""
    from scipy.spatial import cKDTree
    rng = np.random.default_rng(sem)
    p = rng.random((n, 2))
    todos = np.concatenate([p + [a, b] for a in (-1, 0, 1) for b in (-1, 0, 1)])
    d, i = cKDTree(todos).query(np.stack([U.ravel(), V.ravel()], 1), k=2)
    return d[:, 0].reshape(N, N), d[:, 1].reshape(N, N), (i[:, 0] % n).reshape(N, N), rng


def granilite():
    # pedrinhas de tamanhos e tons variados na massa clara
    x = np.repeat((.93 + .012 * ruido(61, 60, 60))[..., None], 3, 2)
    for sem, n, lim in [(62, 3200, .50), (63, 900, .60), (64, 330, .60)]:
        d1, d2, dono, rng = _celulas(sem, n)
        aparece = rng.random(n) < (.55 if n > 400 else .62)
        quina = d2 - d1
        larg = .55 / np.sqrt(n)
        dentro = suave(larg * .16, larg * .26, quina) * suave(lim + .08, lim, d1 * np.sqrt(n)) * aparece[dono]
        tom = rng.choice([.52, .66, .77, .85, .99], n, p=[.12, .20, .24, .24, .20])
        cor = tom[:, None] * (1 + rng.uniform(-1, 1, (n, 1)) * np.array([[.045, .01, -.035]]) + np.array([[.015, 0, -.02]]))
        x = x * (1 - dentro[..., None]) + cor[dono] * dentro[..., None]
    salva("granilite", x)


def ceramica():
    # azulejo de 12,5 cm com rejunte e esmalte que varia de peça pra peça
    n = 8
    i, j = np.floor(U * n).astype(int), np.floor(V * n).astype(int)
    tab = np.random.default_rng(71).random((n, n))
    a, b = (U * n) % 1, (V * n) % 1
    borda = np.minimum(np.minimum(a, 1 - a), np.minimum(b, 1 - b)) / n
    x = .955 + (tab[j, i] - .5) * .055 - .012 * ruido(72, 7, 7)
    x -= .07 * (1 - suave(.003, .011, borda))  # quina boleada
    x += .03 * suave(.004, .007, a / n) * (1 - suave(.007, .012, a / n))
    x = np.where(borda < .0022, .70 + .02 * ruido(73, 60, 60), x)
    salva("ceramica", x)


def cimento():
    x = .90 + .030 * ruido(81, 3, 3) + .018 * ruido(82, 9, 9) + .013 * ruido(83, 70, 70)
    d1, _, dono, rng = _celulas(84, 260)  # bolhinhas de ar
    raio = rng.uniform(.0008, .0034, 260)
    x -= .24 * (1 - suave(raio[dono] * .6, raio[dono], d1))
    n = pega(ruido(85, 2, 2), U + .03 * ruido(86, 5, 5), V)
    x -= .035 * np.exp(-np.abs(n) / .035)
    salva("cimento", x, (.97, 1.0, 1.04))


def metal_escovado():
    x = .95 + .011 * ruido(91, 3, 220) + .007 * ruido(92, 10, 250) + .006 * ruido(93, 1.5, 4)
    x -= .05 * poros(94, 6, 220, 2.6)
    salva("metal_escovado", x)


def tecido():
    # trama de linho: fios de ~6 mm cruzando por cima e por baixo
    n = 80
    a, b = (U * n) % 1, (V * n) % 1
    i, j = np.floor(U * n).astype(int), np.floor(V * n).astype(int)
    cima = (i + j) % 2 == 0
    fio = np.where(cima, np.sin(np.pi * b) ** .6 * (.72 + .28 * np.sin(np.pi * a)),
                   np.sin(np.pi * a) ** .6 * (.72 + .28 * np.sin(np.pi * b)))
    tab = np.random.default_rng(101)
    tu, tv = tab.random(n), tab.random(n)
    tom = np.where(cima, tu[j], tv[i])
    x = .66 + .30 * fio + (tom - .5) * .07 + .02 * ruido(102, 40, 40)
    salva("tecido", x)


def couro():
    # grão em gominhos e vincos largos
    d1, d2, dono, rng = _celulas(111, 5200)
    q = (d2 - d1) * np.sqrt(5200)
    x = .80 + .14 * suave(.0, .45, q) + (rng.random(5200)[dono] - .5) * .035
    n = pega(ruido(112, 3, 3), U + .02 * ruido(113, 8, 8), V + .02 * ruido(114, 8, 8))
    x -= .075 * np.exp(-np.abs(n) / .05) - .022 * ruido(115, 3, 3)
    salva("couro", x)


def chapa_usada():
    # aço curado: riscos de espátula no comprimento, manchas redondas de carne e brilho de gordura
    x = .80 + .05 * ruido(121, 2.2, 2.2) + .035 * ruido(122, 3, 150) + .02 * ruido(123, 2, 40)
    rng = np.random.default_rng(124)
    for _ in range(13):
        u0, v0, r = rng.random(), rng.random(), rng.uniform(.045, .075)
        du, dv = (U - u0 + .5) % 1 - .5, (V - v0 + .5) % 1 - .5
        d = np.hypot(du, dv) / r + .10 * ruido(int(rng.integers(1e6)), 9, 9) * .5
        x -= rng.uniform(.06, .15) * (np.exp(-((d - 1) / .13) ** 2) + .45 * (1 - suave(.75, 1.05, d)))
    x += .16 * poros(125, 3.5, 170, 2.0)
    salva("chapa_usada", x, (.82, 1.0, 1.12))


TODAS = [chapa_usada, madeira_fina, madeira_media, madeira_larga, madeira_nos, madeira_espinha, marmore, granilite,
         ceramica, cimento, metal_escovado, tecido, couro]

if __name__ == "__main__":
    for f in TODAS:
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
