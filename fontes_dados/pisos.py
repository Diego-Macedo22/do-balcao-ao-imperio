"""Desenha as texturas dos pisos do modo Obra (assets/texturas/pisos/piso_<id>.png). Cada imagem cobre `m` metros e emenda nela
mesma. As medidas e os preços ficam em data/construcao.json → reforma.pisos ("m": metros por imagem).
    python3 fontes_dados/pisos.py
"""
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

N = 512
PASTA = os.path.join(os.path.dirname(__file__), "..", "assets", "texturas", "pisos")
rng = np.random.default_rng(7)


def cor(h): return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float)


def ruido(esc, seed=0):
    """Ruído suave que emenda nas bordas, de -1 a 1."""
    r = np.random.default_rng(seed)
    f = np.fft.fft2(r.normal(size=(N, N)))
    k = np.hypot(np.fft.fftfreq(N)[:, None], np.fft.fftfreq(N)[None]) * N
    g = np.real(np.fft.ifft2(f * np.exp(-(k / esc) ** 2)))
    return g / np.abs(g).max()


def chapa(h, forca=6, esc=8, seed=0):
    return np.clip(cor(h) + ruido(esc, seed)[..., None] * forca, 0, 255)


def salvar(nome, a):
    if not isinstance(a, Image.Image):
        a = Image.fromarray(np.clip(a, 0, 255).astype("uint8"))
    a.convert("RGB").resize((N, N), Image.LANCZOS).save(os.path.join(PASTA, f"piso_{nome}.png"), optimize=True)


def rejunte(a, n, h, larg=3, chanfro=True):
    p = N // n
    for i in range(n):
        for d in range(-larg, larg + 1):
            k = (i * p + d) % N
            f = cor(h) if abs(d) < larg else None
            for eixo in (0, 1):
                s = (k, slice(None)) if eixo == 0 else (slice(None), k)
                if f is not None:
                    a[s] = f
                elif chanfro:
                    a[s] = np.clip(a[s] * (1.06 if d > 0 else 0.93), 0, 255)
    return a


def ladrilhos(n, tons, rej, forca=5, larg=3, seed=1, xadrez=False):
    a = np.zeros((N, N, 3)); p = N // n; r = np.random.default_rng(seed); g = ruido(12, seed)
    for i in range(n):
        for j in range(n):
            t = cor(tons[(i + j) % len(tons)] if xadrez else tons[r.integers(len(tons))]) + r.uniform(-4, 4)
            a[i * p:(i + 1) * p, j * p:(j + 1) * p] = t
    return rejunte(np.clip(a + g[..., None] * forca, 0, 255), n, rej, larg)


def marmore(base, veio, seed, forca=0.55):
    a = chapa(base, 5, 4, seed)
    v = np.abs(ruido(5, seed + 1) + 0.35 * ruido(16, seed + 2))
    m = np.clip(1 - v / 0.05, 0, 1) * np.clip(ruido(3, seed + 3) * 1.6 + 0.5, 0, 1)
    return a * (1 - m[..., None] * forca) + cor(veio) * m[..., None] * forca


def espinha(tons, seed=3):
    """Espinha de peixe: tábuas 4x1 deitadas e em pé, em degraus."""
    q = 8; L = N * 2 // (q * 2); im = np.zeros((N, N, 3)); r = np.random.default_rng(seed)
    veio = ruido(40, seed); c = N // 8
    quadro = {}
    for y in range(N):
        cy = y // c
        for x0 in range(0, N, c):
            cx = x0 // c
            k = (cx - cy) % 8
            if k < 4:   # tábua deitada
                ch = ("h", (cx - k) % 8, cy); dentro_y = y % c; borda = dentro_y < 2 or dentro_y >= c - 1; ponta = k == 0
            else:
                topo = (cy - (7 - k)) % 8
                ch = ("v", cx, topo); borda = False; ponta = False
            t = quadro.setdefault(ch, cor(tons[r.integers(len(tons))]) + r.uniform(-7, 7))
            im[y, x0:x0 + c] = t
            if ch[0] == "h":
                im[y, x0:x0 + c] += veio[y * 6 % N, x0:x0 + c][:, None] * 9
                if borda: im[y, x0:x0 + c] *= 0.74
                if ponta: im[y, x0:x0 + 2] *= 0.74
            else:
                im[y, x0:x0 + c] += veio[np.arange(x0, x0 + c) * 6 % N, y][:, None] * 9
                im[y, x0:x0 + 2] *= 0.74; im[y, x0 + c - 1] *= 0.8
                if y % c < 2 and cy == topo: im[y, x0:x0 + c] *= 0.74
    return im


def tabuas(tons, n=6, seed=5, junta="#000000"):
    a = np.zeros((N, N, 3)); r = np.random.default_rng(seed); veio = ruido(60, seed); g = ruido(5, seed + 9)
    for i in range(n):
        y0, y1 = i * N // n, (i + 1) * N // n
        corte = int(r.integers(N))
        for k in range(2):
            t = cor(tons[r.integers(len(tons))]) + r.uniform(-6, 6)
            xs = (np.arange(corte + k * N // 2, corte + (k + 1) * N // 2)) % N
            ys = np.arange(y0, y1)
            est = veio[np.ix_(ys * 5 % N, xs // 3)][..., None] * 12 + g[np.ix_(ys, xs)][..., None] * 6
            a[np.ix_(ys, xs)] = t + est
            a[ys[:, None], xs[:2][None]] *= 0.7
        a[y0:y0 + 2] *= 0.7
    return a


def hexagonos(tons, rej, seed=4):
    S = 4; im = Image.new("RGB", (N * S, N * S), rej); d = ImageDraw.Draw(im); r = np.random.default_rng(seed)
    cols, lins = 6, 6; w = N * S / cols; h = N * S / lins; R = h / 1.5
    for j in range(-1, lins + 1):
        for i in range(-1, cols + 1):
            rr = np.random.default_rng((j % lins) * 97 + (i % cols) * 13 + seed)
            t = tuple(int(v) for v in np.clip(cor(tons[rr.integers(len(tons))]) + rr.uniform(-4, 4), 0, 255))
            cx = (i + 0.5 * (j % 2)) * w + w / 2; cy = j * h + h / 2
            k = 0.95
            d.polygon([(cx + k * w / math.sqrt(3) * math.sin(a) * 1.0, cy + k * R * math.cos(a)) for a in [math.pi / 3 * q for q in range(6)]], fill=t)
    a = np.array(im.resize((N, N), Image.LANCZOS), float)
    return a + ruido(14, seed)[..., None] * 4


def hidraulico(fundo, c1, c2, c3):
    """Ladrilho hidráulico: 4 peças por imagem, o desenho fecha uma flor no encontro."""
    S = 4; p = N * S // 2; q = Image.new("RGB", (p, p), fundo); d = ImageDraw.Draw(q)
    for cx, cy in ((0, 0), (p, 0), (0, p), (p, p)):
        for rr, c in ((0.46, c1), (0.38, fundo), (0.33, c2), (0.16, c3), (0.08, fundo)):
            d.ellipse([cx - rr * p, cy - rr * p, cx + rr * p, cy + rr * p], fill=c)
    m = p / 2
    for a in range(8):
        t = math.pi / 4 * a; l = 0.3 if a % 2 == 0 else 0.22
        d.polygon([(m, m), (m + l * p * 0.5 * math.cos(t - .32), m + l * p * 0.5 * math.sin(t - .32)), (m + l * p * math.cos(t), m + l * p * math.sin(t)),
                   (m + l * p * 0.5 * math.cos(t + .32), m + l * p * 0.5 * math.sin(t + .32))], fill=c1 if a % 2 == 0 else c3)
    d.ellipse([m - p * .05, m - p * .05, m + p * .05, m + p * .05], fill=fundo)
    t = Image.new("RGB", (N * S, N * S))
    for i in (0, 1):
        for j in (0, 1): t.paste(q, (i * p, j * p))
    a = np.array(t.resize((N, N), Image.LANCZOS), float) + ruido(10, 9)[..., None] * 5
    return rejunte(np.clip(a, 0, 255), 2, "#B9AE9C", 2)


def carpete(h, h2=None, seed=0, risco=False):
    r = np.random.default_rng(seed); fio = r.normal(size=(N, N)); fio = (fio + np.roll(fio, 1, 0) + np.roll(fio, 1, 1)) * 5
    a = cor(h) + fio[..., None] + ruido(6, seed)[..., None] * 5
    if h2:
        x, y = np.meshgrid(np.arange(N), np.arange(N)); L = N // 4
        m = ((np.abs((x + y) % L - L / 2) < 7) | (np.abs((x - y) % L - L / 2) < 7)) if risco else (((x // (N // 2)) + (y // (N // 2))) % 2 == 0)
        a[m] = (cor(h2) + fio[..., None])[m]
    return a


def granilite(base, pedras, seed=2, n=900):
    S = 2; im = Image.new("RGB", (N * S, N * S), base); d = ImageDraw.Draw(im); r = np.random.default_rng(seed)
    for _ in range(n):
        x, y = r.uniform(0, N * S, 2); t = r.uniform(4, 13); g = r.integers(4, 7); f = r.uniform(0, 6)
        pts = [(t * r.uniform(.6, 1) * math.cos(f + k * math.tau / g), t * r.uniform(.6, 1) * math.sin(f + k * math.tau / g)) for k in range(g)]
        c = pedras[r.integers(len(pedras))]
        for dx in (-N * S, 0, N * S):
            for dy in (-N * S, 0, N * S): d.polygon([(x + a + dx, y + b + dy) for a, b in pts], fill=c)
    return np.array(im.resize((N, N), Image.LANCZOS), float)


def gerar():
    os.makedirs(PASTA, exist_ok=True)
    salvar("porcelanato", rejunte(marmore("#F1EDE6", "#C9BFB2", 11, .4), 2, "#D5CEC3", 2))
    salvar("porcelanato_grafite", rejunte(marmore("#4A4E55", "#7D838C", 21, .45), 2, "#3A3D43", 2))
    salvar("marmore_verde", rejunte(marmore("#DDE7DF", "#6E9A82", 31, .6), 2, "#C5D2C8", 2))
    salvar("espinha_peixe", espinha(["#C99A63", "#BE8C55", "#D3A670", "#C49259"]))
    salvar("tabua_cinza", tabuas(["#B4ACA2", "#A79F95", "#C0B8AE", "#ABA49B"]))
    salvar("cozinha_antiderrapante", ladrilhos(8, ["#B9583F", "#AE5039", "#C26248"], "#7E6A5F", 6, 3, 6))
    salvar("cozinha_cinza", ladrilhos(6, ["#C9D0D2", "#BFC7CA", "#D2D8DA"], "#8F989C", 4, 3, 7))
    salvar("hexagono", hexagonos(["#F2EDE2", "#E9E2D4", "#8FB8AE", "#F2EDE2", "#D9A86C", "#EFE8DB"], "#CFC6B6"))
    salvar("xadrez_preto", ladrilhos(4, ["#F3EFE6", "#33343A"], "#9A958B", 5, 1, 8, True))
    salvar("hidraulico", hidraulico("#F3E9D6", "#2F6B7E", "#D9824B", "#8C3B3B"))
    salvar("comercial", granilite("#D9D6CE", ["#B8B2A6", "#9FA8AC", "#C9A98C", "#EFEBE2", "#8E9296"]))
    salvar("cimento", chapa("#A9A7A2", 11, 5, 41) + ruido(30, 42)[..., None] * 6)
    salvar("carpete_azul", carpete("#3E5C86", "#365279", 1))
    salvar("carpete_bordo", carpete("#8B3A45", "#B5656A", 2, True))
    salvar("carpete_grafite", carpete("#5A5C63", "#50525A", 3))
    g = carpete("#4F9A4A", None, 4); g[:, :N // 2] *= 1.1
    salvar("grama", g)
    q = tabuas(["#D88A4B", "#CF8143", "#DE9455"], 8, 15); salvar("quadra", q)
    c = chapa("#232149", 9, 5, 51); r = np.random.default_rng(5)
    neb = np.clip(ruido(4, 52), 0, 1)[..., None]; c = c * (1 - neb * .5) + cor("#7A3F9D") * neb * .5
    im = Image.fromarray(np.clip(c, 0, 255).astype("uint8")); d = ImageDraw.Draw(im)
    for _ in range(90):
        x, y = r.uniform(8, N - 8, 2); t = r.choice([1, 1, 1.5, 2.4]); d.ellipse([x - t, y - t, x + t, y + t], fill=(255, 246, 214))
    for x, y, t in ((120, 90, 9), (380, 330, 11), (250, 430, 7)):
        d.polygon([(x, y - t), (x + t * .25, y - t * .25), (x + t, y), (x + t * .25, y + t * .25), (x, y + t), (x - t * .25, y + t * .25), (x - t, y), (x - t * .25, y - t * .25)], fill=(255, 226, 130))
    salvar("galaxia", im)
    c = chapa("#20242E", 4, 9, 61); im = Image.fromarray(c.astype("uint8")); br = Image.new("RGB", (N, N)); d = ImageDraw.Draw(br)
    for k in (0, N):
        d.line([(k, 0), (k, N)], fill=(46, 210, 220), width=8); d.line([(0, k), (N, k)], fill=(46, 210, 220), width=8)
    d.line([(N // 2, 0), (N // 2, N)], fill=(70, 74, 92), width=4); d.line([(0, N // 2), (N, N // 2)], fill=(70, 74, 92), width=4)
    b = np.array(br, float); halo = np.array(Image.fromarray(np.tile(b, (3, 3, 1)).astype("uint8")).filter(ImageFilter.GaussianBlur(9)).crop((N, N, 2 * N, 2 * N)), float)
    salvar("circuito", np.array(im, float) + b * .9 + halo * .8)


if __name__ == "__main__":
    gerar()
    if len(sys.argv) > 1:  # folha de conferência: cada textura repetida 2x2
        fs = sorted(f for f in os.listdir(PASTA) if f.endswith(".png")); W = Image.new("RGB", (6 * 250, ((len(fs) + 5) // 6) * 250))
        for i, f in enumerate(fs):
            t = Image.open(os.path.join(PASTA, f)).resize((122, 122))
            for a in (0, 1):
                for b in (0, 1): W.paste(t, (i % 6 * 250 + a * 122, i // 6 * 250 + b * 122))
        W.save(sys.argv[1]); print(fs)
