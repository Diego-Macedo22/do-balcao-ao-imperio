import os, random, math
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import numpy as np

OUT = '/home/user/bw/tex'
F_SERIF = '/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf'
F_SANS = '/usr/share/fonts/opentype/inter/Inter-Bold.otf'
F_SANSM = '/usr/share/fonts/opentype/inter/Inter-Medium.otf'
F_SCRIPT = '/usr/share/fonts/truetype/dejavu/DejaVuSerif-BoldItalic.ttf' if os.path.exists('/usr/share/fonts/truetype/dejavu/DejaVuSerif-BoldItalic.ttf') else F_SERIF
F_COND = '/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf'


def ft(p, s):
    return ImageFont.truetype(p, s)


def chalk_bg(w, h, base=(28, 28, 30), seed=0):
    rng = np.random.default_rng(seed)
    a = np.ones((h, w, 3)) * np.array(base)
    n = rng.normal(0, 6, (h // 4 + 1, w // 4 + 1))
    n = np.kron(n, np.ones((4, 4)))[:h, :w]
    a += n[..., None]
    smear = rng.normal(0, 3, (h, w))
    a += smear[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype('uint8'))


def chalkify(img):
    return img.filter(ImageFilter.GaussianBlur(0.6))


def cup_icon(d, x, y, s, fill, rim=(240, 235, 225)):
    d.rounded_rectangle([x - s * 0.35, y - s * 0.55, x + s * 0.35, y + s * 0.5], radius=int(s * 0.12), fill=fill, outline=rim, width=max(2, int(s * 0.05)))
    d.ellipse([x - s * 0.3, y - s * 0.75, x + s * 0.3, y - s * 0.45], fill=(250, 245, 235))
    d.line([x + s * 0.1, y - s * 0.75, x + s * 0.18, y - s * 1.0], fill=(230, 230, 230), width=max(2, int(s * 0.05)))


def r1_menus():
    W, H = 512, 700
    titles = [('CAFÉS QUENTES', ['Expresso', 'Americano', 'Cappuccino', 'Latte', 'Mocha', 'Macchiato', 'Chocolate']),
              ('BEBIDAS GELADAS', None), ('ESPECIAIS DA CASA', None)]
    for i in range(3):
        im = chalk_bg(W, H, seed=i)
        d = ImageDraw.Draw(im)
        t, items = titles[i]
        f1 = ft(F_SANS, 34)
        f2 = ft(F_SANSM, 30)
        tw = d.textlength(t, font=f1)
        d.text(((W - tw) / 2, 26), t, font=f1, fill=(245, 240, 228))
        d.line([60, 76, W - 60, 76], fill=(200, 200, 190), width=2)
        if i == 0:
            d.text((W / 2 - 50, 95), '- MENU -', font=ft(F_SANSM, 26), fill=(230, 220, 160))
            for k, it in enumerate(items):
                yy = 150 + k * 70
                d.text((50, yy), it.upper(), font=f2, fill=(240, 238, 230))
                d.text((W - 130, yy), f'{6 + k},50', font=f2, fill=(230, 215, 150))
                for xx in range(300, W - 140, 12):
                    d.ellipse([xx, yy + 24, xx + 3, yy + 27], fill=(150, 150, 140))
        elif i == 1:
            cols = [(222, 170, 70), (120, 190, 90), (240, 210, 120), (230, 140, 60), (200, 120, 80), (110, 170, 80)]
            for k in range(6):
                cx = 110 + (k % 3) * 150
                cy = 215 + (k // 3) * 240
                d.rounded_rectangle([cx - 40, cy - 70, cx + 40, cy + 60], radius=10, fill=cols[k], outline=(240, 240, 235), width=3)
                d.ellipse([cx - 44, cy - 90, cx + 44, cy - 60], fill=(250, 248, 240))
                d.line([cx + 12, cy - 90, cx + 22, cy - 130], fill=(230, 230, 230), width=4)
                d.text((cx - 40, cy + 75), f'{12 + k},00', font=ft(F_SANSM, 24), fill=(240, 235, 225))
            d.text((W / 2 - 110, 640), 'DOCES & BOLOS', font=ft(F_SANS, 28), fill=(245, 240, 228))
        else:
            cols = [(230, 170, 60), (170, 120, 70), (120, 180, 80), (240, 200, 90), (210, 110, 60), (250, 230, 170), (160, 100, 60), (110, 160, 90), (230, 140, 90), (200, 170, 110), (250, 210, 120), (130, 90, 60)]
            for k in range(12):
                a = k * math.tau / 12
                cx = W / 2 + 160 * math.cos(a)
                cy = 380 + 210 * math.sin(a)
                d.ellipse([cx - 34, cy - 34, cx + 34, cy + 34], fill=cols[k], outline=(245, 240, 230), width=3)
                d.ellipse([cx - 12, cy - 12, cx + 12, cy + 12], fill=(60, 40, 30))
            d.ellipse([W / 2 - 70, 310, W / 2 + 70, 450], outline=(245, 240, 230), width=3)
            d.text((W / 2 - 50, 360), 'DONUTS', font=ft(F_SANS, 24), fill=(245, 240, 228))
        chalkify(im).save(f'{OUT}/r1_menu_{i}.png')


def r1_header():
    W, H = 1400, 300
    im = Image.new('RGB', (W, H), (16, 16, 16))
    d = ImageDraw.Draw(im)
    cx, cy = 300, 150
    d.rounded_rectangle([cx - 55, cy - 75, cx + 55, cy + 90], radius=16, fill=(140, 200, 60))
    d.rectangle([cx - 70, cy - 95, cx + 70, cy - 70], fill=(240, 240, 235))
    d.polygon([(cx - 60, cy - 40), (cx - 140, cy - 80), (cx - 120, cy - 20)], fill=(240, 240, 235))
    d.polygon([(cx - 60, cy - 10), (cx - 150, cy - 30), (cx - 120, cy + 20)], fill=(240, 240, 235))
    f = ft(F_SANS, 150)
    d.text((420, 40), 'COFFEE', font=f, fill=(245, 245, 240))
    f2 = ft(F_SANSM, 46)
    d.line([430, 236, 560, 236], fill=(220, 220, 215), width=3)
    d.text((580, 208), 'CAFÉ PARA LEVAR', font=f2, fill=(220, 220, 215))
    d.line([1010, 236, 1140, 236], fill=(220, 220, 215), width=3)
    im.save(f'{OUT}/r1_header.png')


def r1_sidelogo():
    W, H = 400, 400
    im = Image.new('RGB', (W, H), (18, 18, 18))
    d = ImageDraw.Draw(im)
    cx, cy = 200, 140
    d.rounded_rectangle([cx - 45, cy - 60, cx + 45, cy + 70], radius=12, fill=(140, 200, 60))
    d.rectangle([cx - 58, cy - 78, cx + 58, cy - 56], fill=(240, 240, 235))
    d.polygon([(cx - 50, cy - 30), (cx - 115, cy - 64), (cx - 100, cy - 14)], fill=(240, 240, 235))
    f = ft(F_SANS, 70)
    tw = d.textlength('COFFEE', font=f)
    d.text(((W - tw) / 2, 240), 'COFFEE', font=f, fill=(245, 245, 240))
    f2 = ft(F_SANSM, 30)
    tw = d.textlength('para levar', font=f2)
    d.text(((W - tw) / 2, 330), 'para levar', font=f2, fill=(220, 220, 215))
    im.save(f'{OUT}/r1_sidelogo.png')


def r2_chalk():
    W, H = 600, 1300
    im = chalk_bg(W, H, (24, 24, 24), seed=5)
    d = ImageDraw.Draw(im)
    def ct(y, t, f, c=(240, 236, 226)):
        tw = d.textlength(t, font=f)
        d.text(((W - tw) / 2, y), t, font=f, fill=c)
    ct(40, 'Caffe Latte', ft(F_SCRIPT, 92))
    ct(150, 'café com leite vaporizado', ft(F_SANSM, 30), (200, 196, 186))
    d.line([80, 205, W - 80, 205], fill=(210, 205, 195), width=3)
    ct(225, 'PURO', ft(F_SANS, 56))
    ct(290, 'Vanilla', ft(F_SCRIPT, 80))
    ct(390, 'LATTE', ft(F_SANS, 44))
    d.line([80, 455, W - 80, 455], fill=(210, 205, 195), width=3)
    ct(480, 'Macchiato', ft(F_SCRIPT, 92))
    ct(590, 'expresso com espuma', ft(F_SANSM, 30), (200, 196, 186))
    d.ellipse([170, 670, 430, 930], fill=(120, 78, 50), outline=(235, 230, 220), width=6)
    d.ellipse([215, 715, 385, 885], fill=(210, 170, 120))
    d.arc([250, 750, 350, 850], 200, 340, fill=(250, 240, 225), width=8)
    ct(960, 'Avelã', ft(F_SCRIPT, 74))
    ct(1060, 'cappuccino da casa', ft(F_SANSM, 30), (200, 196, 186))
    ct(1140, 'R$ 12', ft(F_SANS, 54), (232, 214, 150))
    chalkify(im).save(f'{OUT}/r2_chalk.png')


def r5_screens():
    W, H = 640, 360
    pal = [((246, 238, 226), (120, 70, 40)), ((240, 236, 230), (60, 90, 60)), ((248, 242, 232), (150, 90, 50)), ((236, 240, 236), (70, 70, 90))]
    names = [['Croissant', 'Pão de queijo', 'Bolo de cenoura'], ['Suco verde', 'Chá gelado', 'Limonada'],
             ['Cappuccino', 'Latte', 'Mocha'], ['Combo manhã', 'Combo tarde', 'Kids']]
    foods = [(200, 140, 70), (120, 170, 90), (170, 110, 70), (220, 170, 90)]
    for i in range(4):
        bg, ink = pal[i]
        im = Image.new('RGB', (W, H), bg)
        d = ImageDraw.Draw(im)
        d.rectangle([0, 0, W, 54], fill=ink)
        d.text((20, 10), ['PADARIA', 'BEBIDAS', 'CAFÉS', 'COMBOS'][i], font=ft(F_SANS, 32), fill=(250, 246, 238))
        for k in range(3):
            x = 30 + k * 205
            d.ellipse([x + 20, 80, x + 160, 200], fill=foods[(i + k) % 4], outline=(255, 255, 255), width=4)
            d.ellipse([x + 55, 110, x + 125, 170], fill=tuple(min(255, c + 40) for c in foods[(i + k + 1) % 4]))
            d.text((x + 10, 220), names[i][k], font=ft(F_SANSM, 26), fill=ink)
            d.text((x + 10, 262), f'R$ {9 + i * 3 + k},90', font=ft(F_SANS, 28), fill=(200, 90, 50))
        im.save(f'{OUT}/r5_screen_{i}.png')


def r5_mural():
    W, H = 900, 1200
    rng = random.Random(3)
    im = Image.new('RGB', (W, H))
    d = ImageDraw.Draw(im)
    for y in range(H // 2):
        t = y / (H / 2)
        c = (int(250 - 40 * t), int(205 - 10 * t), int(140 + 50 * t))
        d.line([0, y, W, y], fill=c)
    d.ellipse([640, 120, 760, 240], fill=(255, 236, 190))
    ranges = [(380, (120, 140, 170)), (430, (90, 130, 120)), (500, (60, 120, 70)), (600, (70, 140, 60)), (720, (50, 110, 45))]
    for k, (base, col) in enumerate(ranges):
        pts = [(0, H)]
        x = 0
        while x <= W:
            yy = base + 60 * math.sin(x / (120 + 30 * k) + k) + rng.uniform(-25, 25) - (180 if 250 < x < 600 and k == 2 else 0)
            pts.append((x, yy))
            x += 20
        pts.append((W, H))
        d.polygon(pts, fill=col)
    for k in range(18):
        y = 650 + k * 30
        d.arc([-200 + k * 20, y - 60, W + 200 - k * 15, y + 60], 190, 350, fill=(100, 170, 70), width=10)
    d.rectangle([560, 780, 700, 850], fill=(240, 236, 226))
    d.polygon([(550, 780), (630, 730), (710, 780)], fill=(170, 80, 50))
    for k in range(70):
        x, y = rng.randint(0, W), rng.randint(880, H)
        r = rng.randint(30, 70)
        d.ellipse([x - r, y - r, x + r, y + r], fill=(rng.randint(20, 60), rng.randint(90, 140), rng.randint(30, 60)))
    for k in range(40):
        x, y = rng.randint(0, W), rng.randint(950, H)
        d.ellipse([x - 12, y - 12, x + 12, y + 12], fill=(rng.choice([200, 220, 180]), rng.randint(30, 70), rng.randint(40, 70)))
    im = im.filter(ImageFilter.GaussianBlur(1.2))
    im.save(f'{OUT}/r5_mural.png')


def gingham():
    n = 512
    cells = 8
    a = np.zeros((n, n, 3))
    x = (np.arange(n) // (n // cells)) % 2
    sx = x[None, :].repeat(n, 0)
    sy = x[:, None].repeat(n, 1)
    k = sx + sy
    white = np.array([238, 232, 226])
    pink = np.array([190, 118, 128])
    red = np.array([140, 28, 40])
    a[k == 0] = white
    a[k == 1] = pink
    a[k == 2] = red
    rng = np.random.default_rng(1)
    a += rng.normal(0, 5, (n, n))[..., None]
    wv = (np.sin(np.arange(n) * math.pi) * 0)
    Image.fromarray(np.clip(a, 0, 255).astype('uint8')).filter(ImageFilter.GaussianBlur(0.8)).save(f'{OUT}/gingham.png')


def perforated(color=(40, 70, 62)):
    n = 256
    im = Image.new('RGB', (n, n), color)
    d = ImageDraw.Draw(im)
    step = 32
    for y in range(0, n, step):
        for x in range(0, n, step):
            ox = step // 2 if (y // step) % 2 else 0
            d.ellipse([x + ox + 8, y + 8, x + ox + 24, y + 24], fill=(12, 18, 16))
    im.save(f'{OUT}/perforated.png')


def posters():
    data = [((205, 70, 45), (245, 220, 170), 'ROUTE', 'CAFÉ & TORTAS'), ((30, 60, 80), (240, 215, 150), 'SODA', 'GELADA'), ((240, 225, 190), (150, 40, 40), 'BURGER', 'DESDE 1958')]
    for i, (bg, fg, t1, t2) in enumerate(data):
        W, H = 400, 560
        im = Image.new('RGB', (W, H), bg)
        d = ImageDraw.Draw(im)
        d.rectangle([14, 14, W - 14, H - 14], outline=fg, width=6)
        f = ft(F_COND, 92)
        tw = d.textlength(t1, font=f)
        d.text(((W - tw) / 2, 50), t1, font=f, fill=fg)
        if i == 0:
            d.polygon([(200, 190), (120, 400), (280, 400)], fill=fg)
            d.rectangle([190, 260, 210, 400], fill=bg)
        elif i == 1:
            d.rounded_rectangle([160, 180, 240, 420], radius=30, fill=fg)
            d.rectangle([185, 150, 215, 185], fill=fg)
        else:
            d.ellipse([110, 210, 290, 290], fill=(200, 140, 60))
            d.rectangle([110, 290, 290, 320], fill=(110, 60, 40))
            d.rectangle([110, 320, 290, 335], fill=(90, 160, 60))
            d.ellipse([110, 320, 290, 390], fill=(210, 150, 70))
        f2 = ft(F_SANS, 34)
        tw = d.textlength(t2, font=f2)
        d.text(((W - tw) / 2, 450), t2, font=f2, fill=fg)
        im = im.filter(ImageFilter.GaussianBlur(0.5))
        a = np.array(im).astype(float)
        a = a * 0.9 + np.array([20, 15, 5])
        Image.fromarray(np.clip(a, 0, 255).astype('uint8')).save(f'{OUT}/poster_{i}.png')


def menu_card():
    W, H = 300, 420
    im = Image.new('RGB', (W, H), (246, 240, 226))
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, W, 90], fill=(160, 32, 40))
    d.text((24, 22), 'CARDÁPIO', font=ft(F_COND, 46), fill=(250, 245, 235))
    items = ['Hambúrguer', 'Batata frita', 'Milk-shake', 'Torta de maçã', 'Café coado']
    for k, it in enumerate(items):
        d.text((24, 120 + k * 56), it, font=ft(F_SANSM, 26), fill=(60, 40, 30))
        d.text((210, 120 + k * 56), f'{14 + k * 3},00', font=ft(F_SANS, 24), fill=(160, 32, 40))
    im.save(f'{OUT}/menu_card.png')


def blade_sign():
    W, H = 400, 520
    im = Image.new('RGB', (W, H), (20, 20, 22))
    d = ImageDraw.Draw(im)
    d.rectangle([12, 12, W - 12, H - 12], outline=(220, 215, 205), width=5)
    cx, cy = 200, 190
    d.rounded_rectangle([cx - 70, cy - 70, cx + 60, cy + 60], radius=22, outline=(235, 230, 220), width=12)
    d.arc([cx + 40, cy - 40, cx + 100, cy + 20], 270, 90, fill=(235, 230, 220), width=12)
    for k in range(3):
        d.arc([cx - 50 + k * 35, cy - 150, cx - 20 + k * 35, cy - 85], 100, 260, fill=(235, 230, 220), width=6)
    f = ft(F_SANS, 62)
    tw = d.textlength('CAFÉ', font=f)
    d.text(((W - tw) / 2, 320), 'CAFÉ', font=f, fill=(240, 236, 228))
    f2 = ft(F_SANSM, 28)
    tw = d.textlength('torra da casa', font=f2)
    d.text(((W - tw) / 2, 410), 'torra da casa', font=f2, fill=(200, 196, 186))
    im.save(f'{OUT}/blade_sign.png')


def screen_dark():
    im = Image.new('RGB', (64, 64), (10, 10, 12))
    im.save(f'{OUT}/dark.png')


def _main():
    os.makedirs(OUT, exist_ok=True)
    r1_menus()
    r1_header()
    r1_sidelogo()
    r2_chalk()
    r5_screens()
    r5_mural()
    gingham()
    perforated()
    posters()
    menu_card()
    blade_sign()
    print('ok')


def sunset():
    W, H = 1600, 700
    a = np.zeros((H, W, 3))
    top = np.array([120, 70, 140])
    mid = np.array([235, 110, 140])
    low = np.array([255, 170, 120])
    for y in range(H):
        t = y / H
        if t < 0.55:
            c = top + (mid - top) * (t / 0.55)
        else:
            c = mid + (low - mid) * ((t - 0.55) / 0.45)
        a[y] = c
    rng = np.random.default_rng(2)
    for k in range(14):
        cy = rng.integers(60, 380)
        cx = rng.integers(0, W)
        ys, xs = np.mgrid[0:H, 0:W]
        d = ((xs - cx) / rng.integers(200, 500)) ** 2 + ((ys - cy) / rng.integers(10, 30)) ** 2
        a += (np.exp(-d)[..., None] * np.array([40, 10, 20]) * rng.uniform(0.5, 1.2))
    im = Image.fromarray(np.clip(a, 0, 255).astype('uint8'))
    d = ImageDraw.Draw(im)
    pts = [(0, H)]
    for x in range(0, W + 20, 20):
        pts.append((x, 520 + 40 * math.sin(x / 140) + 20 * math.sin(x / 47)))
    pts.append((W, H))
    d.polygon(pts, fill=(70, 50, 80))
    d.rectangle([0, 600, W, H], fill=(90, 70, 85))
    im.filter(ImageFilter.GaussianBlur(1.5)).save(f'{OUT}/sunset.png')


def neon_none():
    pass


if __name__ == '__main__':
    _main()
    sunset()
