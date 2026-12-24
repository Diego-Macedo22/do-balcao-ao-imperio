import sys
from PIL import Image, ImageDraw, ImageFont
antes, depois, titulo, saida = sys.argv[1:5]
f = None
for c in ('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',):
    try: f = ImageFont.truetype(c, 30)
    except Exception: pass
f = f or ImageFont.load_default()
a, b = Image.open(antes).convert('RGB'), Image.open(depois).convert('RGB')
W = Image.new('RGB', (a.width + b.width + 12, a.height + 60), (253, 243, 226))
W.paste(a, (0, 60)); W.paste(b, (a.width + 12, 60))
d = ImageDraw.Draw(W)
for x, t in ((a.width // 2, 'Antes'), (a.width + 12 + b.width // 2, 'Depois')):
    w = d.textlength(t, font=f); d.text((x - w / 2, 14), t, fill=(70, 50, 40), font=f)
d.text((12, 14), titulo, fill=(160, 110, 90), font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 20) if f else f)
W.save(saida, quality=90)
