#!/usr/bin/env python3
"""Fotos com fundo transparente -> ícones de adesivo (256x256, borda creme, sombra leve) em assets/ui/icones/.
    python3 fontes_dados/adesivos.py <pasta das fotos>      (fotos: tests/assar_icones.tscn)
Não troca desenho feito à mão: o que já existe e não está em REFAZER fica como está."""
import sys
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

RAIZ = Path(__file__).resolve().parent.parent
FEITOS = RAIZ / "fontes_dados" / "adesivos.txt"  # os que saíram daqui (podem ser refeitos)


def adesivo(im):
    im = im.convert("RGBA")
    a = im.getchannel("A").point(lambda v: 255 if v > 24 else 0)
    im = im.crop(a.getbbox())
    e = 214 / max(im.size)
    im = im.resize((max(1, round(im.width * e)), max(1, round(im.height * e))), Image.LANCZOS)
    im = ImageEnhance.Color(im).enhance(1.12)
    tela = Image.new("RGBA", (256, 256))
    tela.alpha_composite(im, ((256 - im.width) // 2, (256 - im.height) // 2))
    a = tela.getchannel("A")
    gordo = a.point(lambda v: 255 if v > 60 else 0).filter(ImageFilter.MaxFilter(13)).filter(ImageFilter.GaussianBlur(1.6)).point(lambda v: min(255, max(0, (v - 90) * 3)))
    sombra = ImageChops.offset(gordo, 2, 5).filter(ImageFilter.GaussianBlur(3)).point(lambda v: int(v * 0.35))
    out = Image.new("RGBA", (256, 256))
    out.paste(Image.new("RGBA", (256, 256), (74, 52, 40, 255)), mask=sombra)
    out.alpha_composite(Image.merge("RGBA", (*Image.new("RGB", (256, 256), (255, 246, 230)).split(), gordo)))
    out.alpha_composite(tela)
    return out


# Aplicativos do Balcão-PC: o adesivo dentro do quadradinho arredondado, igual aos que a Marin desenhou em assets/ui/pc/
APPS = {"casa": "#D98A4B", "imoveis": "#2E8B80", "rede": "#B5532E", "varal": "#8A63C4", "jogos": "#3A4080", "correio": "#6FC0B4", "mercadoria": "#F2C46B", "fornecedores": "#D9822B", "vendas": "#5FA58A", "campeonato": "#5B7FC4"}


def quadrado(im, cor):
    e = 4
    c = tuple(int(cor[i:i + 2], 16) for i in (1, 3, 5))
    n = 256 * e
    def ret(x0, y0, x1, y1, r):
        m = Image.new("L", (n, n))
        ImageDraw.Draw(m).rounded_rectangle([x0 * e, y0 * e, x1 * e, y1 * e], r * e, 255)
        return m.resize((256, 256), Image.LANCZOS)
    out = Image.new("RGBA", (256, 256))
    out.paste((255, 246, 230, 255), mask=ret(14, 18, 242, 246, 56))  # a base creme
    out.paste((*[int(v * 0.78) for v in c], 255), mask=ret(16, 14, 240, 238, 54))
    grad = Image.new("RGBA", (256, 256))
    for y in range(256):
        k = 1.16 - 0.24 * y / 255
        grad.paste((*[min(255, int(v * k)) for v in c], 255), (0, y, 256, y + 1))
    out.paste(grad, mask=ret(20, 16, 236, 230, 50))
    brilho = Image.new("RGBA", (256, 256), (255, 255, 255, 0))
    d = ImageDraw.Draw(brilho)
    for x, y, r in ((52, 60, 9), (206, 48, 7), (212, 190, 6)):
        d.polygon([(x, y - r), (x + r * 0.28, y - r * 0.28), (x + r, y), (x + r * 0.28, y + r * 0.28), (x, y + r), (x - r * 0.28, y + r * 0.28), (x - r, y), (x - r * 0.28, y - r * 0.28)], (255, 250, 235, 235))
    out.alpha_composite(brilho)
    m = im.convert("RGBA").resize((176, 176), Image.LANCZOS)
    out.alpha_composite(m, (40, 36))
    return out


if __name__ == "__main__":
    pasta = Path(sys.argv[1])
    feitos = set(FEITOS.read_text().split()) if FEITOS.exists() else {"ramo_correios", "app_correio"}
    for f in sorted(pasta.glob("*.png")):
        alvo = RAIZ / "assets/ui/icones" / f.name
        if alvo.exists() and f.stem not in feitos:
            continue
        adesivo(Image.open(f)).save(alvo, optimize=True)
        feitos.add(f.stem)
    for app, cor in APPS.items():
        fonte = RAIZ / "assets/ui/icones" / ("app_%s.png" % app)
        alvo = RAIZ / "assets/ui/pc" / fonte.name
        if fonte.exists() and (not alvo.exists() or "pc_" + app in feitos):
            quadrado(Image.open(fonte), cor).save(alvo, optimize=True)
            feitos.add("pc_" + app)
    FEITOS.write_text("\n".join(sorted(feitos)) + "\n")
    print(len(feitos), "adesivos")
