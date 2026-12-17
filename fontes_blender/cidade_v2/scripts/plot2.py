import json, sys
from PIL import Image, ImageDraw
L = json.load(open('/home/user/cid/out/layout2.json'))
S = 1.6
U1, V1, U2, V2 = L['janela']
W, H = int((U2 - U1 + 80) * S), int((140 - V1 + 40) * S)
im = Image.new('RGB', (W, H), (240, 240, 240))
d = ImageDraw.Draw(im)
f = lambda x, y: ((x - U1 + 40) * S, (140 - y) * S)
COR = {'orla_apartamentos': (150, 190, 230), 'centro': (240, 180, 120), 'centro_sul': (240, 200, 150), 'latino': (250, 150, 150), 'europeu': (200, 160, 230),
       'parque': (140, 210, 130), 'eua': (130, 200, 220), 'estadio': (180, 180, 180), 'asiatico': (250, 210, 230), 'condominio': (220, 230, 140), 'misto': (210, 200, 180), 'nobre': (190, 230, 190), 'ilha': (100, 180, 100)}
R_ = lambda a, b, c: d.polygon([f(a[0], a[1]), f(b[0], a[1]), f(b[0], b[1]), f(a[0], b[1])], fill=c)
R_((U1 - 40, 95), (U2 + 40, 140), (130, 200, 220))
R_((U1 - 40, 22), (U2 + 40, 95), (245, 220, 170))
R_((U1 - 40, 0), (U2 + 40, -900), (150, 150, 160))
for q in L['quadras']:
    d.polygon([f(*p) for p in q['ext']], fill=COR.get(q['bairro'], (255, 255, 255)), outline=(90, 90, 90))
for k in ('gramados', 'parques'):
    for a in L['areas'][k]:
        d.polygon([f(*p) for p in a['ext']], fill=(160, 215, 140))
for k, c in (('lagos', (110, 180, 230)), ('caminhos', (235, 220, 200)), ('pracas', (230, 220, 200)), ('estacionamentos', (160, 160, 170)), ('ruas_internas', (150, 150, 160))):
    for a in L['areas'][k]:
        d.polygon([f(*p) for p in a['ext']], fill=c)
for c in L['predios']:
    import math
    w, dd, a = c['w'], c['d'], c['rot']
    pts = []
    for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        x, y = sx * w / 2, sy * dd / 2
        pts.append(f(c['x'] + x * math.cos(a) - y * math.sin(a), c['y'] + x * math.sin(a) + y * math.cos(a)))
    p = c.get('papel')
    col = (60, 60, 60)
    if c['tipo'].startswith('casa'):
        col = (200, 90, 70)
    if c['tipo'].startswith('loja'):
        col = (70, 120, 200)
    if p == 'terreno':
        col = (250, 230, 0)
    if p == 'rival':
        col = (130, 60, 180)
    if p == 'loja':
        col = (255, 0, 0)
    if p == 'endereco':
        col = (0, 160, 0)
    d.polygon(pts, fill=col)
for e in L['enfeites']:
    x, y = f(e['x'], e['y'])
    d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(255, 120, 0))
for a in L['arvores']:
    x, y = f(a[0], a[1])
    d.ellipse([x - 1.5, y - 1.5, x + 1.5, y + 1.5], fill=(40, 130, 50))
for n, r in L['ruas'].items():
    pts = r['pontos']
    seqs = [pts] if pts and isinstance(pts[0][0], (int, float)) else pts
    for sq in seqs:
        d.line([f(*p) for p in sq], fill=(255, 255, 255), width=1)
im.save(sys.argv[1] if len(sys.argv) > 1 else '/home/user/cid/out/plot2.png')
print(im.size)
