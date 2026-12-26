"""Os pinos que flutuam em cima de quem pede ajuda: o ícone da categoria dentro de um pino da cor dela (Missoes.CORES).
Uso: python3 fontes_blender/mundo/pinos.py  (depois de icones_mundo.py)"""
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

PASTA = Path(__file__).resolve().parents[2] / "assets/ui/icones"
PINOS = {"missao_entrega": "#D9822B", "missao_achar": "#7B4BB7", "missao_gato": "#7B4BB7", "missao_vender": "#3E8A5E", "missao_foto": "#1F8FB0",
         "missao_ajudar": "#D93A7C", "missao_visita": "#2F7FD6", "estrela": "#C9302C",
         **{f"evento_{e}": "#E0901B" for e in ("queda_luz", "desafio", "cachorro", "feira", "influenciador", "relampago")}}
L, A, K = 192, 248, 4  # tamanho, e quantas vezes maior se desenha pra borda sair lisa
CREME = "#FFF6E4"


def mascara(desenha):
    m = Image.new("L", (L * K, A * K), 0)
    desenha(ImageDraw.Draw(m))
    return m.resize((L, A), Image.LANCZOS)


def pino(nome, cor):
    cx, cy, r, a = 96 * K, 94 * K, 80 * K, math.radians(38)

    def forma(d):
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=255)
        d.polygon([(cx - r * math.cos(a), cy + r * math.sin(a)), (cx + r * math.cos(a), cy + r * math.sin(a)), (cx, 238 * K)], fill=255)

    corpo = mascara(forma)
    sai = Image.new("RGBA", (L, A), (0, 0, 0, 0))
    sai.paste(Image.new("RGBA", sai.size, CREME), (0, 0), corpo.filter(ImageFilter.MaxFilter(11)).filter(ImageFilter.GaussianBlur(.8)))
    rgb = [int(cor[i:i + 2], 16) for i in (1, 3, 5)]
    faixa = Image.new("RGBA", (1, A))
    for y in range(A):
        faixa.putpixel((0, y), tuple(min(255, int(v * (1.12 - .30 * y / A))) for v in rgb) + (255,))
    sai.paste(faixa.resize((L, A)), (0, 0), corpo)
    sai.paste(Image.new("RGBA", sai.size, CREME), (0, 0), mascara(lambda d: d.ellipse((cx - 62 * K, cy - 62 * K, cx + 62 * K, cy + 62 * K), fill=255)))
    sai.alpha_composite(Image.open(PASTA / f"{nome}.png").convert("RGBA").resize((106, 106), Image.LANCZOS), (96 - 53, 94 - 53))
    sai.save(PASTA / f"pino_{nome}.png", optimize=True)


for n, c in PINOS.items():
    pino(n, c)
