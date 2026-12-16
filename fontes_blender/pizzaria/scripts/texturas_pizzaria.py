import math, random
from PIL import Image, ImageDraw, ImageFilter
from texturas_padaria import ft, chalk_bg, F_HAND, F_SANS, TEX


def farinhas():
    w, h = 1024, 512
    im = Image.new('RGB', (w, h), (40, 66, 52))
    rnd = random.Random(2)
    d = ImageDraw.Draw(im)
    for _ in range(w * h // 50):
        x, y = rnd.randrange(w), rnd.randrange(h)
        c = rnd.randint(-10, 14)
        d.point((x, y), fill=(46 + c, 74 + c, 58 + c))
    im = im.filter(ImageFilter.GaussianBlur(1))
    d = ImageDraw.Draw(im)
    nomes = [['Farinha 00', 'Sêmola', 'Integral'], ['Fubá', 'Centeio', 'Manitoba']]
    cw, ch = w // 3, h // 2
    for r in range(2):
        for c in range(3):
            x0, y0 = c * cw, r * ch
            d.rectangle((x0 + 6, y0 + 6, x0 + cw - 6, y0 + ch - 6), outline=(26, 40, 32), width=10)
            d.text((x0 + cw / 2, y0 + ch / 2 - 18), nomes[r][c], font=ft(F_HAND, 46), fill=(238, 234, 222), anchor='mm')
            d.line((x0 + cw / 2 - 70, y0 + ch / 2 + 30, x0 + cw / 2 + 70, y0 + ch / 2 + 30), fill=(220, 214, 200), width=3)
    im.save(TEX + '/piz_farinhas.png')


def caixa():
    w = h = 512
    im = Image.new('RGB', (w, h), (244, 238, 226))
    d = ImageDraw.Draw(im)
    for k, c in enumerate([(200, 46, 40), (244, 238, 226), (46, 120, 70)]):
        d.rectangle((0, 40 + k * 14, w, 54 + k * 14), fill=c)
        d.rectangle((0, h - 82 + k * 14, w, h - 68 + k * 14), fill=c)
    d.ellipse((w / 2 - 130, h / 2 - 130, w / 2 + 130, h / 2 + 130), outline=(200, 46, 40), width=10)
    d.text((w / 2, h / 2 - 20), 'PIZZA', font=ft(F_HAND, 84), fill=(200, 46, 40), anchor='mm')
    d.text((w / 2, h / 2 + 52), 'quentinha', font=ft(F_HAND, 38), fill=(46, 120, 70), anchor='mm')
    im.save(TEX + '/piz_caixa.png')
    lat = Image.new('RGB', (512, 64), (244, 238, 226))
    d = ImageDraw.Draw(lat)
    for k, c in enumerate([(200, 46, 40), (244, 238, 226), (46, 120, 70)]):
        d.rectangle((0, 18 + k * 9, 512, 27 + k * 9), fill=c)
    lat.save(TEX + '/piz_caixa_lado.png')


def placa():
    w, h = 1024, 220
    im = Image.new('RGB', (w, h), (122, 52, 34))
    rnd = random.Random(5)
    d = ImageDraw.Draw(im)
    for y in range(h):
        v = int(10 * math.sin(y * 0.21 + rnd.random()))
        d.line((0, y, w, y), fill=(122 + v, 52 + v // 2, 34 + v // 3))
    d.text((w / 2, h / 2 + 4), 'PIZZARIA', font=ft(F_HAND, 150), fill=(60, 30, 20), anchor='mm')
    d.text((w / 2 - 4, h / 2), 'PIZZARIA', font=ft(F_HAND, 150), fill=(226, 200, 150), anchor='mm')
    im.save(TEX + '/piz_placa.png')


def cardapio():
    w, h = 512, 768
    im = Image.new('RGB', (w, h), (244, 230, 196))
    d = ImageDraw.Draw(im)
    ink = (70, 40, 24)
    red = (170, 50, 36)
    d.text((w / 2, 60), 'Cardápio', font=ft(F_HAND, 64), fill=red, anchor='mm')
    d.line((60, 110, w - 60, 110), fill=ink, width=3)
    itens = [('Margherita', '42'), ('Calabresa', '45'), ('Quatro queijos', '52'), ('Portuguesa', '48'), ('Napolitana', '46'), ('Marinara', '38')]
    y = 160
    for n, p in itens:
        d.text((60, y), n, font=ft(F_HAND, 34), fill=ink, anchor='lm')
        d.text((w - 60, y), p, font=ft(F_HAND, 34), fill=red, anchor='rm')
        for x in range(60, w - 60, 14):
            d.point((x, y + 26), fill=(150, 120, 90))
        y += 70
    d.text((w / 2, y + 20), 'Bebidas', font=ft(F_HAND, 46), fill=red, anchor='mm')
    y += 80
    for n, p in [('Suco da casa', '12'), ('Refrigerante', '8'), ('Vinho taça', '22')]:
        d.text((60, y), n, font=ft(F_HAND, 30), fill=ink, anchor='lm')
        d.text((w - 60, y), p, font=ft(F_HAND, 30), fill=red, anchor='rm')
        y += 50
    im.save(TEX + '/piz_cardapio.png')


def mostrador():
    s = 256
    im = Image.new('RGB', (s, s), (240, 232, 214))
    d = ImageDraw.Draw(im)
    c = s / 2
    for k in range(41):
        a = math.radians(200 - k * 220 / 40)
        r0 = 0.40 * s if k % 5 else 0.34 * s
        d.line((c + r0 * math.cos(a), c - r0 * math.sin(a), c + 0.46 * s * math.cos(a), c - 0.46 * s * math.sin(a)), fill=(40, 30, 24), width=2 if k % 5 else 4)
    for k in range(5):
        a = math.radians(200 - k * 55)
        d.text((c + 0.26 * s * math.cos(a), c - 0.26 * s * math.sin(a)), str(k * 2), font=ft(F_SANS, 20), fill=(40, 30, 24), anchor='mm')
    a = math.radians(140)
    d.line((c, c, c + 0.42 * s * math.cos(a), c - 0.42 * s * math.sin(a)), fill=(190, 40, 30), width=4)
    d.ellipse((c - 8, c - 8, c + 8, c + 8), fill=(40, 30, 24))
    im.save(TEX + '/piz_mostrador.png')


def mosaico():
    s = 1024
    im = Image.new('RGB', (s, s), (60, 48, 40))
    d = ImageDraw.Draw(im)
    n = 32
    t = s / n
    rnd = random.Random(9)
    for j in range(n):
        for i in range(n):
            band = (j // 4) % 2 == 0 and ((i // 2 + j // 4) % 2 == 0)
            base = (232, 220, 196) if band else (184, 52, 36)
            v = rnd.randint(-14, 14)
            col = tuple(max(0, min(255, b + v)) for b in base)
            d.rectangle((i * t + 2, j * t + 2, (i + 1) * t - 2, (j + 1) * t - 2), fill=col)
    im.save(TEX + '/piz_mosaico.png')


def pizza():
    s = 512
    im = Image.new('RGBA', (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = s / 2
    d.ellipse((8, 8, s - 8, s - 8), fill=(214, 160, 90, 255))
    d.ellipse((40, 40, s - 40, s - 40), fill=(196, 58, 34, 255))
    rnd = random.Random(4)
    for _ in range(40):
        a = rnd.uniform(0, 2 * math.pi)
        r = rnd.uniform(0, 190)
        x, y = c + r * math.cos(a), c + r * math.sin(a)
        q = rnd.uniform(20, 40)
        d.ellipse((x - q, y - q * 0.8, x + q, y + q * 0.8), fill=(246, 232, 196, 255))
    for _ in range(14):
        a = rnd.uniform(0, 2 * math.pi)
        r = rnd.uniform(0, 180)
        x, y = c + r * math.cos(a), c + r * math.sin(a)
        d.ellipse((x - 14, y - 9, x + 14, y + 9), fill=(52, 120, 46, 255))
    for _ in range(80):
        a = rnd.uniform(0, 2 * math.pi)
        r = rnd.uniform(215, 245)
        x, y = c + r * math.cos(a), c + r * math.sin(a)
        d.ellipse((x - 6, y - 6, x + 6, y + 6), fill=(110, 62, 30, 255))
    im.convert('RGB').save(TEX + '/piz_pizza.png')


if __name__ == '__main__':
    farinhas(); caixa(); placa(); cardapio(); mostrador(); mosaico(); pizza()
    print('ok')
