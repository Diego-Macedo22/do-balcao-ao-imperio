from PIL import Image, ImageDraw, ImageFont
import os, sys
src, out = sys.argv[1], sys.argv[2]
ordem = sys.argv[3].split(',') if len(sys.argv) > 3 else None
fs = sorted(f for f in os.listdir(src) if f.endswith('.png'))
if ordem:
    fs = [f'{n}_tres_quartos.png' for n in ordem if f'{n}_tres_quartos.png' in fs]
cols = 6; w = 300
rows = (len(fs) + cols - 1) // cols
sheet = Image.new('RGB', (cols * w, rows * (w + 28)), (238, 233, 225))
d = ImageDraw.Draw(sheet)
try:
    fnt = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 16)
except Exception:
    fnt = None
for i, f in enumerate(fs):
    im = Image.open(os.path.join(src, f)).convert('RGB')
    s = im.size[0]
    im = im.crop((int(s * 0.12), int(s * 0.12), int(s * 0.88), int(s * 0.88))).resize((w, w))
    x, y = (i % cols) * w, (i // cols) * (w + 28)
    sheet.paste(im, (x, y))
    d.text((x + 6, y + w + 5), f.replace('_tres_quartos.png', ''), fill=(40, 34, 30), font=fnt)
sheet.save(out, quality=88)
print(sheet.size)
