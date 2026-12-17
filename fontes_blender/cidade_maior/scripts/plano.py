import json, sys
from PIL import Image, ImageDraw
L = json.load(open('/home/user/cid/out/layout.json'))
U1, V1, U2, V2 = L['janela']
s = 1.4
W, H = int((U2 - U1 + 40) * s), int((V2 - V1 + 140) * s)
im = Image.new('RGB', (W, H), (125, 131, 150))
d = ImageDraw.Draw(im)
def P(x, y): return ((x - U1 + 20) * s, (110 - y) * s)
d.rectangle([P(U1 - 20, 110), P(U2 + 20, L['orla']['mar'][0])], fill=(127, 207, 218))
d.rectangle([P(U1 - 20, L['orla']['mar'][0]), P(U2 + 20, L['orla']['areia'][0])], fill=(243, 217, 164))
d.rectangle([P(U1 - 20, L['orla']['calcadao'][1]), P(U2 + 20, L['orla']['calcadao'][0])], fill=(250, 245, 235))
for q in L['quadras']:
    d.polygon([P(*p) for p in q['ext']], fill=(234, 220, 196))
d.polygon([P(*p) for p in L['praca']], fill=(169, 213, 143))
cores = {'torre': (159, 211, 238), 'predio_artdeco': (205, 184, 230), 'predio_faixas_amarelo': (247, 220, 142), 'predio_faixas_menta': (168, 220, 197),
         'predio_faixas_rosa': (245, 181, 200), 'loja_toldo_azul': (127, 179, 224), 'loja_toldo_tomate': (240, 138, 108), 'casa': (217, 119, 90), 'terreno': (216, 185, 138)}
import math
for c in L['predios']:
    col = next((v for k, v in cores.items() if c['tipo'].startswith(k)), (200, 200, 200))
    w, dd, a = c['w'], c['d'], c['rot']
    pts = [(-w / 2, -dd / 2), (w / 2, -dd / 2), (w / 2, dd / 2), (-w / 2, dd / 2)]
    pts = [(c['x'] + x * math.cos(a) - y * math.sin(a), c['y'] + x * math.sin(a) + y * math.cos(a)) for x, y in pts]
    out = (228, 87, 46) if c.get('papel') == 'terreno' else (74, 52, 40)
    d.polygon([P(*p) for p in pts], fill=col, outline=out, width=3 if c.get('papel') == 'terreno' else 1)
    if c.get('papel') == 'endereco':
        x, y = P(*c['frente']); r = 5
        d.ellipse([x - r, y - r, x + r, y + r], fill={'perto': (111, 174, 94), 'medio': (242, 193, 78), 'longe': (214, 69, 65)}[c['faixa']])
    if c.get('papel') == 'loja':
        x, y = P(*c['frente']); r = 9
        d.ellipse([x - r, y - r, x + r, y + r], fill=(228, 87, 46), outline=(255, 255, 255), width=3)
for a in L['arvores']:
    x, y = P(*a); d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(111, 191, 115))
im.save(sys.argv[1] if len(sys.argv) > 1 else '/home/user/cid/out/plano.png')
print(im.size)
