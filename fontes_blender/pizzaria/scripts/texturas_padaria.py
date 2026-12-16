import os, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter

TEX = '/home/user/bw/tex'
F_HAND = '/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf'
F_SANS = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'


def ft(p, s):
    try:
        return ImageFont.truetype(p, s)
    except Exception:
        return ImageFont.load_default()


def chalk_bg(w, h, seed=0):
    rnd = random.Random(seed)
    im = Image.new('RGB', (w, h), (34, 38, 36))
    d = ImageDraw.Draw(im)
    for _ in range(w * h // 60):
        x, y = rnd.randrange(w), rnd.randrange(h)
        c = rnd.randint(40, 62)
        d.point((x, y), fill=(c, c + 3, c + 1))
    for _ in range(12):
        x = rnd.randrange(w)
        y = rnd.randrange(h)
        d.line((x, y, x + rnd.randint(40, 200), y + rnd.randint(-20, 20)), fill=(58, 62, 60), width=rnd.randint(6, 20))
    return im.filter(ImageFilter.GaussianBlur(1.2))


def chalkify(im, seed=1):
    rnd = random.Random(seed)
    px = im.load()
    w, h = im.size
    for _ in range(w * h // 25):
        x, y = rnd.randrange(w), rnd.randrange(h)
        r, g, b = px[x, y]
        if r > 120:
            px[x, y] = (r - 60, g - 60, b - 60)
    return im


def lousa():
    w, h = 512, 720
    im = chalk_bg(w, h, 3)
    d = ImageDraw.Draw(im)
    cream = (236, 232, 220)
    gold = (232, 196, 120)
    d.text((w / 2, 70), 'PÃO', font=ft(F_HAND, 88), fill=cream, anchor='mm')
    d.text((w / 2, 150), 'de fermentação', font=ft(F_HAND, 40), fill=gold, anchor='mm')
    d.text((w / 2, 196), 'natural', font=ft(F_HAND, 40), fill=gold, anchor='mm')
    d.line((80, 240, w - 80, 240), fill=cream, width=4)
    linhas = [('Italiano', '12'), ('Integral', '14'), ('Baguete', '8'), ('Brioche', '16'), ('Croissant', '9')]
    y = 290
    for n, p in linhas:
        d.text((70, y), n, font=ft(F_HAND, 38), fill=cream, anchor='lm')
        d.text((w - 70, y), p, font=ft(F_HAND, 38), fill=gold, anchor='rm')
        y += 64
    d.ellipse((w / 2 - 60, h - 110, w / 2 + 60, h - 40), outline=cream, width=5)
    d.arc((w / 2 - 40, h - 100, w / 2 + 40, h - 50), 200, 340, fill=gold, width=5)
    im = chalkify(im, 4)
    im.save(os.path.join(TEX, 'pad_lousa.png'))


def etiquetas():
    w, h = 512, 128
    im = Image.new('RGB', (w, h), (38, 40, 38))
    d = ImageDraw.Draw(im)
    nomes = ['Italiano', 'Rústico', 'Centeio', 'Baguete']
    for i, n in enumerate(nomes):
        x = i * 128 + 64
        d.rectangle((i * 128 + 4, 4, i * 128 + 124, 124), outline=(200, 196, 186), width=3)
        d.text((x, 48), n, font=ft(F_HAND, 22), fill=(236, 232, 220), anchor='mm')
        d.text((x, 88), str(10 + i * 2), font=ft(F_HAND, 30), fill=(232, 196, 120), anchor='mm')
    chalkify(im, 5).save(os.path.join(TEX, 'pad_etiquetas.png'))


def rotulos_potes():
    w, h = 512, 128
    im = Image.new('RGB', (w, h), (236, 226, 204))
    d = ImageDraw.Draw(im)
    for i, n in enumerate(['Café', 'Cacau', 'Aveia', 'Açúcar']):
        x = i * 128 + 64
        d.rectangle((i * 128 + 6, 10, i * 128 + 122, 118), outline=(120, 86, 50), width=3)
        d.text((x, 64), n, font=ft(F_HAND, 26), fill=(90, 60, 34), anchor='mm')
    im.save(os.path.join(TEX, 'pad_rotulos.png'))


def saco_kraft():
    w, h = 256, 256
    im = Image.new('RGB', (w, h), (196, 160, 118))
    d = ImageDraw.Draw(im)
    rnd = random.Random(7)
    for _ in range(3000):
        x, y = rnd.randrange(w), rnd.randrange(h)
        c = rnd.randint(-14, 14)
        d.point((x, y), fill=(196 + c, 160 + c, 118 + c))
    d.ellipse((78, 90, 178, 190), outline=(90, 62, 38), width=5)
    d.text((128, 140), 'grãos', font=ft(F_HAND, 26), fill=(90, 62, 38), anchor='mm')
    im.save(os.path.join(TEX, 'pad_kraft.png'))


if __name__ == '__main__':
    os.makedirs(TEX, exist_ok=True)
    lousa()
    etiquetas()
    rotulos_potes()
    saco_kraft()
