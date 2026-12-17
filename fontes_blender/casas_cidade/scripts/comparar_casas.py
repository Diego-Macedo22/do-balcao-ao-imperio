import sys, os
from PIL import Image, ImageDraw, ImageFont
R = sys.argv[1]
P = sys.argv[2]
OUT = sys.argv[3]
NOMES = {'americana': 'Americana', 'brasileira': 'Brasileira', 'japonesa': 'Japonesa', 'europeia': 'Europeia',
         'latina': 'Latina', 'arabe': 'Árabe', 'africana': 'Africana',
         'holandesa': 'Holandesa', 'escandinava': 'Escandinava', 'alpina': 'Alpina', 'chinesa': 'Chinesa',
         'indiana': 'Indiana', 'inglesa': 'Inglesa', 'russa': 'Russa', 'tailandesa': 'Tailandesa'}


def fonte(s):
    return ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', s)


os.makedirs(OUT, exist_ok=True)
for n, titulo in NOMES.items():
    if not os.path.exists(os.path.join(P, n + '_tres_quartos.png')):
        continue
    H = 700
    ref = Image.open(os.path.join(R, n + '.jpg')).convert('RGB')
    ref = ref.resize((int(ref.width * H / ref.height), H))
    vs = [Image.open(os.path.join(P, f'{n}_{v}.png')).convert('RGB').resize((H, H)) for v in ('tres_quartos', 'frente', 'cinza')]
    rw = max(ref.width, 560)
    W = rw + 3 * H + 40
    out = Image.new('RGB', (W, H + 60), (245, 242, 238))
    d = ImageDraw.Draw(out)
    out.paste(ref, ((rw - ref.width) // 2, 60))
    d.text((10, 15), f'Casa {titulo}: foto de referência (Pexels)', fill=(40, 40, 40), font=fonte(24))
    x = rw + 40
    for i, (im, lab) in enumerate(zip(vs, ('modelo do jogo', 'de frente', 'só a forma (cinza)'))):
        out.paste(im, (x + i * H, 60))
        d.text((x + i * H + 10, 15), lab, fill=(40, 40, 40), font=fonte(24))
    out.save(os.path.join(OUT, f'comparacao_{n}.jpg'), quality=88)
    print(n)
