from PIL import Image, ImageDraw, ImageFont
import sys
FB = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
CORES = {
    "marinho": (10, 4, "#2D4A7C"),
    "marinho_esc": (11, 4, "#22385E"),
    "refletivo": (12, 4, "#F4E04D"),
    "prata": (13, 4, "#C9CED8"),
    "roxo_rival": (14, 4, "#6E4C9E"),
    "ouro_rival": (15, 4, "#F2C14E"),
}

def celula(nome):
    cx, cy, _ = CORES[nome]
    x = cx * 32 + 16; y = (cy) * 32 + 16
    return (x / 512, 1 - y / 512)

def gerar(base, saida, textos=True):
    im = Image.open(base).convert("RGBA")
    d = ImageDraw.Draw(im)
    for nome, (cx, cy, cor) in CORES.items():
        d.rectangle([cx * 32, cy * 32, cx * 32 + 31, cy * 32 + 31], fill=cor)
    if textos:
        d.rectangle([0, 0, 255, 127], fill=CORES["marinho"][2])
        f = ImageFont.truetype(FB, 35)
        for i, t in enumerate(("VIGILÂNCIA", "SANITÁRIA")):
            w = d.textlength(t, font=f)
            d.text(((256 - w) / 2, 16 + i * 50), t, font=f, fill="#FFFFFF")
        d.rectangle([256, 0, 383, 63], fill=CORES["marinho"][2])
        f2 = ImageFont.truetype(FB, 30)
        w = d.textlength("FISCAL", font=f2)
        d.text((256 + (128 - w) / 2, 14), "FISCAL", font=f2, fill="#FFFFFF")
        d.rectangle([384, 0, 479, 127], fill="#FBF8EF")
        d.rectangle([384, 0, 479, 3], fill="#FBF8EF")
        for i in range(6):
            y = 22 + i * 17
            d.line([402, y, 466, y], fill="#9AA6BC", width=3)
            if i in (0, 1, 3):
                d.line([389, y - 4, 393, y], fill="#3FA65A", width=3); d.line([393, y, 399, y - 9], fill="#3FA65A", width=3)
            elif i == 2:
                d.line([389, y - 8, 398, y], fill="#D9453B", width=3); d.line([389, y, 398, y - 8], fill="#D9453B", width=3)
    im.save(saida)

REG = {
    "costas": (0, 0, 256, 128),
    "frente": (256, 0, 384, 64),
    "papel": (384, 0, 480, 128),
}

def uv_reg(nome, s, t):
    x0, y0, x1, y1 = REG[nome]
    pad = 2
    x = x0 + pad + s * (x1 - x0 - 2 * pad); y = y0 + pad + (1 - t) * (y1 - y0 - 2 * pad)
    return (x / 512, 1 - y / 512)

if __name__ == "__main__":
    gerar(sys.argv[1], sys.argv[2])
