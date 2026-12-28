import sys
from PIL import Image, ImageDraw

PARES = {
    "cabelo_branco": (0, 0, "#D8D4DE"),
    "rosa_cardiga": (2, 0, "#E88A9E"),
    "creme_avental": (4, 0, "#F4E3C2"),
    "tartaruga": (6, 0, "#8C5634"),
    "dourado": (8, 0, "#EDB54A"),
    "vermelho_camisa": (10, 0, "#D9512F"),
    "jeans": (12, 0, "#4A6B9A"),
    "grisalho_escuro": (14, 0, "#5C5559"),
    "bigode_grisalho": (10, 1, "#857C80"),
    "saia_lilas": (12, 1, "#A497C6"),
    "xadrez": (14, 1, None),
}


def _misturar(c, f):
    return tuple(max(0, min(255, int(round(x * f)))) for x in c)


def _rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def gerar(base, saida):
    im = Image.open(base).convert("RGBA")
    ref = [im.getpixel((48, 128 + y)) for y in range(128)]
    lum = [sum(p[:3]) / 3 for p in ref]
    perfil = [l / lum[0] for l in lum]
    d = ImageDraw.Draw(im)
    for nome, (c, r, cor) in PARES.items():
        x0, y0 = c * 32, r * 128
        if cor is None:
            for yy in range(128):
                for xx in range(64):
                    verm = ((xx // 8) + (yy // 8)) % 2 == 0
                    im.putpixel((x0 + xx, y0 + yy), (214, 70, 58, 255) if verm else (250, 244, 232, 255))
            continue
        rgb = _rgb(cor)
        d.rectangle([x0, y0, x0 + 31, y0 + 127], fill=rgb + (255,))
        for yy in range(128):
            topo = _misturar(rgb, 1.06)
            px = _misturar(topo, perfil[yy])
            d.line([x0 + 32, y0 + yy, x0 + 63, y0 + yy], fill=px + (255,))
    im.save(saida)


def celula(nome, gradiente=False):
    c, r, _ = PARES[nome]
    return c + (1 if gradiente else 0), r


if __name__ == "__main__":
    gerar(sys.argv[1], sys.argv[2])
