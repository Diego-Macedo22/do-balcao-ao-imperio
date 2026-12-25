"""Ícone "ver a loja toda" do modo Obra: o cômodo no meio de quatro cantoneiras, com o contorno de adesivo dos outros.
Feito em 2D (não precisa do Blender): python3 fontes_blender/estudio/icone_ver_tudo.py"""
from PIL import Image, ImageDraw, ImageFilter

PASTA = "assets/ui/icones/"
K = 4
N = 256 * K


def cantos(cor, desloca=0):
    im = Image.new("RGBA", (N, N))
    d = ImageDraw.Draw(im)
    a, l, g = 34 * K, 66 * K, 26 * K
    for sx in (0, 1):
        for sy in (0, 1):
            x0, y0 = (a, N - a)[sx], (a, N - a)[sy]
            px, py = (1, -1)[sx], (1, -1)[sy]
            for dx, dy in ((l, g), (g, l)):
                xs, ys = sorted((x0, x0 + px * dx)), sorted((y0, y0 + py * dy))
                d.rounded_rectangle([xs[0], ys[0] + desloca, xs[1], ys[1] + desloca], 9 * K, fill=cor)
    return im


def engorda(im, r):
    m = im.getchannel("A")
    for _ in range(r // 4):
        m = m.filter(ImageFilter.MaxFilter(9))
    return m


corpo = cantos((46, 88, 96, 255), 5 * K)
corpo.alpha_composite(cantos((68, 119, 127, 255)))
brilho = cantos((104, 158, 165, 255))
fino = Image.new("L", (N, N))
fino.paste(brilho.getchannel("A").point(lambda v: v * 0.5))
fundo = brilho.getchannel("A")
desce = Image.new("L", (N, N))
desce.paste(fundo, (0, 5 * K))
corpo.paste(brilho, (0, 0), Image.composite(Image.new("L", (N, N)), fino, desce))
meio = Image.open(PASTA + "obra_comodo.png").convert("RGBA").resize((132 * K, 132 * K), Image.LANCZOS)

saida = Image.new("RGBA", (N, N))
for cor, r in (((122, 92, 72, 255), 9 * K), ((255, 248, 238, 255), 7 * K)):
    saida.paste(Image.new("RGBA", (N, N), cor), (0, 0), engorda(corpo, r))
saida.alpha_composite(corpo)
saida.alpha_composite(meio, ((N - meio.width) // 2, (N - meio.height) // 2))
saida.resize((256, 256), Image.LANCZOS).save(PASTA + "obra_ver_tudo.png")
