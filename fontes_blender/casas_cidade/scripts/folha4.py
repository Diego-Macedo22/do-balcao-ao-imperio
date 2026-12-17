import sys
from PIL import Image
ns = sys.argv[1].split(',')
out = sys.argv[2]
v = sys.argv[3] if len(sys.argv) > 3 else 'tres_quartos'
S = 400
cols = 3
rows = (len(ns) + cols - 1) // cols
o = Image.new('RGB', (cols * S, rows * S), 'white')
for i, n in enumerate(ns):
    o.paste(Image.open(f'out4/prev/{n}_{v}.png').resize((S, S)), ((i % cols) * S, (i // cols) * S))
o.save(out, quality=85)
