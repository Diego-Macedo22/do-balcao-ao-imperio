import sys, os
from PIL import Image, ImageDraw, ImageFont
VEL, NOV, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
F = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', s)
velhas = [('americana', 'Americana'), ('brasileira', 'Brasileira'), ('japonesa', 'Japonesa'), ('europeia', 'Europeia'), ('latina', 'Latina'), ('arabe', 'Árabe'), ('africana', 'Africana')]
novas = [('holandesa', 'Holandesa'), ('escandinava', 'Escandinava'), ('alpina', 'Alpina'), ('chinesa', 'Chinesa'), ('indiana', 'Indiana'), ('inglesa', 'Inglesa'), ('russa', 'Russa'), ('tailandesa', 'Tailandesa')]
T = 300
W = 8 * T
cab = 70
im = Image.new('RGB', (W, cab + T + 40 + cab + T + 40), '#FFF3E2')
d = ImageDraw.Draw(im)


def linha(lista, pasta, y, titulo):
    d.text((20, y + 18), titulo, font=F(34), fill='#4A3428')
    x0 = (W - len(lista) * T) // 2
    for i, (n, nome) in enumerate(lista):
        p = Image.open(os.path.join(pasta, n + '_tres_quartos.png')).convert('RGB').resize((T, T))
        im.paste(p, (x0 + i * T, y + cab))
        tw = d.textlength(nome, font=F(22))
        d.text((x0 + i * T + (T - tw) / 2, y + cab + T + 6), nome, font=F(22), fill='#4A3428')


linha(velhas, VEL, 0, 'Antigas (lote 1, já no jogo)')
linha(novas, NOV, cab + T + 40, 'Novas fofas (lote 2, esperando sua decisão)')
im.save(OUT, quality=90)
