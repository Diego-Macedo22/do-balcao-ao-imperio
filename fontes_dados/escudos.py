"""Escudos dos times fictícios: assets/ui/escudos/<id>.png (256x256, fundo transparente), a partir de `times` em
data/varejo/esportes.json: escudo = [forma, símbolo], casa = [cor 1, cor 2], desenho = estampa da camisa.
Desenho todo original: placa de esmalte com friso claro, a estampa do time no campo e o símbolo num disco.
Uso: python3 fontes_dados/escudos.py [ids...]"""
import json, pathlib, sys
import numpy as np
from PIL import Image, ImageChops, ImageDraw

RAIZ = pathlib.Path(__file__).resolve().parents[1]
SAIDA = RAIZ / "assets/ui/escudos"
L, K = 256, 6  # lado final e quantas vezes maior se desenha
N = L * K
GRAFITE, CREME = "#23242B", "#FFF6E8"
pt = lambda x, y: ((x * .5 + .5) * N, (.5 - y * .5) * N)  # -1..1, y pra cima
rgb = lambda h: tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
luz = lambda h: float(np.dot([.3, .59, .11], rgb(h))) / 255


def suave(P, n=14):
    """Curva fechada que passa pelos pontos (Catmull-Rom)."""
    P = np.array(P, float)
    a, b, c, d = (np.roll(P, k, 0)[:, None] for k in (1, 0, -1, -2))
    t = np.linspace(0, 1, n, endpoint=False)[None, :, None]
    return (.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3)).reshape(-1, 2)


def poli(P, m=None, cor=255):
    m = m or Image.new("L", (N, N))
    ImageDraw.Draw(m).polygon([pt(*p) for p in P], fill=cor)
    return m


def disco(x, y, r, m=None, cor=255):
    m = m or Image.new("L", (N, N))
    (a, b), (c, d) = pt(x - r, y + r), pt(x + r, y - r)
    ImageDraw.Draw(m).ellipse((a, b, c, d), fill=cor)
    return m


def traco(P, w, m=None, cor=255):
    """Linha grossa de ponta redonda."""
    m = m or Image.new("L", (N, N))
    d = ImageDraw.Draw(m)
    Q = [pt(*p) for p in P]
    d.line(Q, fill=cor, width=round(w * N / 2), joint="curve")
    for x, y in Q:
        r = w * N / 4
        d.ellipse((x - r, y - r, x + r, y + r), fill=cor)
    return m


def polar(r, graus, x=0.0, y=0.0):
    a = np.radians(graus)
    return x + r * np.cos(a), y + r * np.sin(a)


def arco(r, a, b, x=0.0, y=0.0, n=24):
    return [polar(r, g, x, y) for g in np.linspace(a, b, n)]


# --- formas da placa: contorno na escala e (1 = por fora do friso) --------------------------------
def redondo(e):
    return arco(.93 * e, 0, 360, n=120)


def escudo(e):
    """Ombros chanfrados e lados que fecham em curva numa ponta curta."""
    b = [np.array(p) for p in ((.86, .12), (.86, -.52), (.40, -.77), (0, -.94))]  # Bézier do lado até a ponta
    lado = [(.60, .93), (.86, .70)] + [tuple((1 - t) ** 3 * b[0] + 3 * t * (1 - t) ** 2 * b[1] + 3 * t * t * (1 - t) * b[2] + t ** 3 * b[3]) for t in np.linspace(0, 1, 30)]
    return [(x * e, (y - .06) * e + .06) for x, y in lado + [(-x, y) for x, y in lado[-2::-1]]]


def losango(e):
    """Losango de lados um pouco cheios e pontas aparadas."""
    P = []
    for g in np.linspace(0, 360, 160, endpoint=False):
        c, s = np.cos(np.radians(g)), np.sin(np.radians(g))
        r = (abs(c) ** 1.22 + abs(s) ** 1.22) ** (-1 / 1.22)
        P.append((r * c * .97 * e, r * s * .97 * e))
    return P


FORMAS = {"redondo": redondo, "escudo": escudo, "losango": losango}


# --- estampa do campo, a mesma ideia da camisa ----------------------------------------------------
def campo(desenho):
    """Máscara da segunda cor (lisa: vazia)."""
    m = Image.new("L", (N, N))
    if desenho == "listras":
        for x in (-.78, -.39, 0, .39, .78):
            poli([(x - .098, -1), (x + .098, -1), (x + .098, 1), (x - .098, 1)], m)
    elif desenho == "faixa":
        poli([(-1, .62), (-1, .10), (1, -.62), (1, -.10)], m)
    elif desenho == "chevron":
        poli([(-1, 1), (-1, .52), (0, -.46), (1, .52), (1, 1), (0, .06)], m)
    elif desenho == "metades":
        poli([(0, -1), (1, -1), (1, 1), (0, 1)], m)
    elif desenho == "aros":
        for y in (-.72, -.24, .24, .72):
            poli([(-1, y - .12), (1, y - .12), (1, y + .12), (-1, y + .12)], m)
    elif not desenho:  # basquete: gomos de bola
        traco([(-1, 0), (1, 0)], .06, m), traco([(0, -1), (0, 1)], .06, m)
        for s in (-1, 1):
            traco(arco(.80, 0, 360, s * 1.10, 0, 90), .06, m)
    return m


# --- símbolos, no círculo de raio 1 ---------------------------------------------------------------
def leme():
    m = Image.new("L", (N, N))
    for g in range(0, 360, 60):
        traco([polar(.2, g + 30), polar(.86, g + 30)], .15, m)
        disco(*polar(.88, g + 30), .13, m)
    disco(0, 0, .66, m), disco(0, 0, .44, m, 0)
    for g in range(0, 360, 60):
        traco([(0, 0), polar(.5, g + 30)], .13, m)
    disco(0, 0, .22, m), disco(0, 0, .09, m, 0)
    return m


def curva(a, b, c, n=16):
    """Bézier de três pontos."""
    t = np.linspace(0, 1, n)[:, None]
    return [tuple(p) for p in (1 - t) ** 2 * np.array(a) + 2 * t * (1 - t) * np.array(b) + t * t * np.array(c)]


def asa():
    """Uma asa aberta: borda de cima em arco e quatro penas em degrau."""
    P = curva((-.80, -.80), (-.98, .62), (.98, .86), 30)
    pontas, vales = ((.98, .86), (.86, .26), (.60, -.26), (.24, -.70)), ((.34, .30), (.18, -.10), (-.06, -.46), (-.42, -.62))
    for k, (q, v) in enumerate(zip(pontas, vales)):
        P += curva(q, (q[0] * .5 + v[0] * .5 + .08, q[1] * .5 + v[1] * .5 - .16), v)
    m = poli(P + [(-.80, -.80)])
    for (x, y), (dx, dy) in zip(vales[:3], ((-.52, -.10), (-.52, -.16), (-.44, -.16))):  # corte entre as penas
        traco(curva((x + .02, y), (x + dx * .4, y + .02), (x + dx, y + dy)), .075, m, 0)
    return m


def folha():
    m = poli(suave([(-.70, -.74), (-.74, -.10), (-.34, .52), (.36, .80), (.86, .86), (.80, .30), (.52, -.32), (-.06, -.68)]))
    traco([(-.92, -.94), (-.4, -.42), (.52, .54)], .10, m, 0)
    for t, a in ((-.26, .52), (.06, .50), (.34, .34)):
        traco([(t, t), (t - .10, t + a)], .075, m, 0), traco([(t, t), (t + a, t - .10)], .075, m, 0)
    traco([(-.92, -.94), (-.62, -.64)], .12, m)
    return m


def coroa():
    m = poli([(-.72, -.42), (-.90, .38), (-.42, .02), (0, .70), (.42, .02), (.90, .38), (.72, -.42)])
    for x, y in ((-.90, .44), (0, .76), (.90, .44)):
        disco(x, y, .14, m)
    poli([(-.72, -.74), (.72, -.74), (.72, -.52), (-.72, -.52)], m)
    for x in (-.40, 0, .40):
        disco(x, -.22, .09, m, 0)
    return m


def peixe():
    m = poli(suave([(-.50, .02), (-.10, .46), (.42, .46), (.94, .04), (.44, -.36), (-.10, -.36)]))
    poli(suave([(-.34, .04), (-.94, .62), (-.80, .04), (-.94, -.54)], 10), m)
    poli(suave([(-.16, .36), (.10, .84), (.44, .40)]), m), poli(suave([(-.02, -.28), (.04, -.68), (.30, -.32)]), m)
    disco(.56, .14, .085, m, 0)
    traco(arco(.44, 142, 218, .66, .04), .07, m, 0)
    return m


def estrela():
    return poli([polar(.98 if k % 2 == 0 else .43, 90 + 36 * k, 0, -.06) for k in range(10)])


def crista():
    """Cabeça de galo de perfil, com a crista em três bicos."""
    m = poli(suave([(-.62, -.88), (-.52, -.10), (-.34, .34), (.06, .46), (.36, .24), (.40, -.14), (.24, -.50), (.30, -.88)]))
    for x, y, r in ((-.42, .42, .23), (-.12, .66, .25), (.22, .60, .22)):
        disco(x, y, r, m)
    poli([(.32, .24), (.92, -.02), (.34, -.12)], m)
    poli(suave([(.34, -.20), (.54, -.34), (.46, -.62), (.28, -.44)]), m)
    disco(.10, .14, .09, m, 0)
    traco([(-.42, .16), (-.08, .36), (.24, .30)], .06, m, 0)
    return m


def sol():
    m = disco(0, 0, .46)
    for k in range(12):
        g, r = k * 30, .98 if k % 2 == 0 else .80
        poli([polar(.56, g - 11), polar(r, g), polar(.56, g + 11)], m)
    return m


def lanca():
    """Duas lanças cruzadas."""
    m = Image.new("L", (N, N))
    for s in (-1, 1):
        d, n = np.array([s * .7071, .7071]), np.array([.7071, -s * .7071])
        if s > 0:
            traco([d * -.92, d * .5], .26, m, 0)
        traco([d * -.88, d * .45], .13, m)
        poli([d * .36 - n * .06, d * .54 - n * .21, d * 1.08, d * .54 + n * .21, d * .36 + n * .06], m)
        traco([d * .36 - n * .17, d * .36 + n * .17], .09, m)
    return m


def juba():
    """Leão de frente: juba em pontas e a cara recortada."""
    m = poli([polar(.98 if k % 2 == 0 else .74, 90 + 15 * k) for k in range(24)])
    poli(suave([(-.46, .34), (0, .44), (.46, .34), (.44, -.12), (.22, -.52), (0, -.60), (-.22, -.52), (-.44, -.12)]), m, 0)
    for s in (-1, 1):
        poli([(s * .36, .22), (s * .10, .10), (s * .32, .04)], m)
        traco([(0, -.30), (s * .10, -.40), (s * .20, -.36)], .06, m)
    poli([(-.15, -.08), (.15, -.08), (0, -.28)], m)
    return m


def onda():
    """Onda quebrando: a crista enrola por cima do vão, com respingo e marola."""
    m = disco(.02, .06, .86)
    poli([(-1, -.34), (1, -.34), (1, -1), (-1, -1)], m, 0)
    disco(.34, .00, .60, m, 0), poli([(.34, .2), (1, .30), (1, -.4), (.34, -.4)], m, 0)
    poli(curva((.40, .60), (.98, .52), (.66, -.02)) + curva((.66, -.02), (.62, .30), (.30, .42)), m)  # ponta que cai
    traco(curva((-.66, -.24), (-.62, .52), (.12, .70), 24), .06, m, 0)  # risco de espuma
    poli([(-.98, -.30), (.98, -.30), (.98, -.44), (-.98, -.44)], m)
    traco([(x, -.68 + .08 * np.sin(x * 10)) for x in np.linspace(-.74, .74, 40)], .15, m)
    return m


def vela():
    """Jangada: a vela grande, o mastro e o casco baixo."""
    m = poli([(-.06, .94)] + list(suave([(-.06, .94), (.62, .30), (.72, -.34), (.30, -.36), (-.06, -.36), (-.06, .3)])[0:28]) + [(-.06, -.36)])
    poli([(-.20, .70), (-.20, -.36), (-.72, -.36)], m)
    poli([(-.94, -.50), (.94, -.50), (.66, -.78), (-.66, -.78)], m)
    return m


SIMBOLOS = {f.__name__: f for f in (leme, asa, folha, coroa, peixe, estrela, crista, sol, lanca, juba, onda, vela)}


def encaixa(m, r, x, y):
    """Encolhe o símbolo (feito no quadro inteiro) pro raio r, centrado em (x, y)."""
    c = m.crop(m.getbbox())
    b, a = np.nonzero(np.asarray(c) > 127)
    e = float(r * N / 2 / np.hypot(a - c.width / 2, b - c.height / 2).max())
    c = c.resize((round(c.width * e), round(c.height * e)), Image.LANCZOS)
    s = Image.new("L", (N, N))
    px, py = pt(x, y)
    s.paste(c, (round(px - c.width / 2), round(py - c.height / 2)))
    return s


def faz(id, t):
    (forma, simbolo), (c1, c2) = t["escudo"], t["casa"]
    F = FORMAS[forma]
    # disco da cor que mais aparece; símbolo na outra (ou creme/grafite, se as duas forem parecidas)
    fundo, tinta = c2, c1
    if abs(luz(c1) - luz(c2)) < .22:
        tinta = CREME if luz(fundo) < .55 else GRAFITE
    im = Image.new("RGBA", (N, N))

    def pinta(m, cor):
        im.paste(Image.new("RGBA", (N, N), rgb(cor) + (255,)), (0, 0), m)
    pinta(poli(F(1.03)), GRAFITE)           # contorno
    pinta(poli(F(.975)), CREME)             # friso claro
    miolo = poli(F(.905))
    pinta(miolo, c1)
    pinta(ImageChops.multiply(miolo, campo(t.get("desenho", ""))), c2)
    # disco com o símbolo
    y0 = {"escudo": .12}.get(forma, 0)
    r = {"redondo": .63, "escudo": .60, "losango": .57}[forma]
    anel = CREME if luz(fundo) < .8 else GRAFITE
    pinta(disco(0, y0, r + .055), GRAFITE)
    pinta(disco(0, y0, r + .030), anel)
    pinta(disco(0, y0, r - .008), fundo)
    pinta(encaixa(SIMBOLOS[simbolo](), r * .92, 0, y0), tinta)
    # luz de esmalte: brilho em cima à esquerda, sombra embaixo
    y, x = np.mgrid[0:N, 0:N] / N
    t_ = np.clip((x * .35 + y) / 1.35, 0, 1)
    a = np.asarray(im).astype(float)
    a[..., :3] = a[..., :3] * (1.05 - .17 * t_)[..., None] + 255 * (.10 * np.clip(.42 - t_, 0, 1) / .42)[..., None]
    im = Image.fromarray(np.clip(a, 0, 255).astype("uint8"), "RGBA")
    # reduz com alfa pré-multiplicado, pra borda não puxar pro preto
    p = im.convert("RGBa").resize((L, L), Image.LANCZOS).convert("RGBA")
    p.save(SAIDA / f"{id}.png", optimize=True)


if __name__ == "__main__":
    SAIDA.mkdir(parents=True, exist_ok=True)
    times = json.loads((RAIZ / "data/varejo/esportes.json").read_text())["times"]
    for id in sys.argv[1:] or times:
        faz(id, times[id])
    print(len(sys.argv[1:] or times), "escudos")
