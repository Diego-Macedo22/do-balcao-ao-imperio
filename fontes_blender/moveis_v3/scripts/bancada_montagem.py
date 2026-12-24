"""Bancada de montagem no estilo da chapa v3. Tampo plano em 0,85 (o código põe cubas, tábua e faca nele).
Uso: python3 bancada_montagem.py <saida.glb> <saida.blend>"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from estilo import *

SAIDA, BLEND = sys.argv[1], sys.argv[2]
P = iniciar()
F, T, TOPO = -.345, .36, .85

for sx in (-1, 1):
    for y in (-.29, .29):
        pe_cromo(sx * .55, y)
caixa('lado_e', (-.62, -.58), (F, T), (.08, .80), P['coral'], .012, sem=('+y',))
caixa('lado_d', (.58, .62), (F, T), (.08, .80), P['coral'], .012, sem=('+y',))
caixa('base', (-.59, .59), (F + .005, T), (.08, .115), P['coral'], .008, sem=('+y',))
caixa('costas', (-.59, .59), (.32, T), (.11, .80), P['coral'], .006, 1, .5)

# nicho aberto à esquerda, com prateleira
caixa('fundo_nicho', (-.585, -.07), (.30, .32), (.11, .73), P['dentro'], 0, dens=.5, sem=('+y', '+x', '-x', '+z', '-z'))
caixa('teto_nicho', (-.585, -.07), (F + .02, .32), (.70, .735), P['dentro'], 0, dens=.4, sem=('+z', '+x', '-x', '+y', '-y'))
caixa('forro_nicho', (-.582, -.578), (F + .03, .31), (.115, .73), P['dentro'], 0, dens=.5, sem=('-x', '+y', '-y', '+z', '-z'))
caixa('prateleira', (-.58, -.07), (F + .01, .31), (.40, .425), P['coral'], .008, 1)
caixa('divisoria', (-.075, -.035), (F, .32), (.11, .74), P['coral'], .01, sem=('+y',))

# caixote de pães embaixo
cx, cy = -.33, -.06
caixa('caixote', (cx - .17, cx + .17), (cy - .2, cy + .2), (.115, .135), P['madeira'], .006, 1)
for sx in (-1, 1):
    caixa('caixote_lado', (cx + sx * .17 - .012, cx + sx * .17 + .012), (cy - .2, cy + .2), (.115, .27), P['madeira'], .006, 1)
for sy in (-1, 1):
    for z0 in (.15, .22):
        caixa('ripa', (cx - .17, cx + .17), (cy + sy * .2 - .012, cy + sy * .2 + .012), (z0, z0 + .04), P['madeira'], .006, 1)
for i, (px, py) in enumerate([(-.09, -.1), (0, -.1), (.09, -.1), (-.09, 0), (0, .0), (.09, 0), (-.045, .1), (.045, .1), (-.04, -.05), (.05, .05)]):
    z = .19 if i < 8 else .245
    torno('pao', [(0, z - .03), (.04, z - .03), (.05, z - .015), (.048, z + .01), (.03, z + .03), (0, z + .036)],
          P['amarelo'], (cx + px * 1.1, cy + py * 1.3, 0), lados=8, dens=1.2)

# em cima da prateleira: pilha de pratos, rolo de papel e o pote de picles
perfil = [(0, .425)]
for k in range(5):
    z = .425 + k * .022
    perfil += [(.105, z + .002), (.112, z + .012), (.108, z + .02)]
perfil += [(.07, .425 + 5 * .022), (0, .425 + 5 * .022)]
torno('pratos', perfil, P['branco'], (-.46, -.04, 0), lados=14, dens=1.1)
torno('rolo', [(0, .425), (.05, .425), (.055, .43), (.055, .64), (.05, .645), (.02, .645), (.02, .6), (0, .6)], P['branco'], (-.285, .1, 0), lados=14, dens=1.1)
torno('pote', [(0, .425), (.055, .425), (.06, .44), (.06, .57), (.05, .59), (.045, .6), (0, .6)], P['verde'], (-.21, -.12, 0), lados=12, dens=1.2)
torno('tampa_pote', [(.047, .598), (.05, .598), (.05, .625), (0, .628)], P['coral_esc'], (-.21, -.12, 0), lados=12)
torno('rotulo_pote', [(.0605, .48), (.0615, .482), (.0615, .54), (.0605, .542)], P['papel'], (-.21, -.12, 0), lados=12)

# três gavetas à direita com puxador de latão
for i, (z0, z1) in enumerate(((.13, .33), (.345, .545), (.56, .72))):
    caixa('gaveta', (-.025, .57), (-.362, -.32), (z0, z1), P['coral'], .014, 2, 1.1, sem=('+y',))
    caixa('gaveta_almofada', (.02, .525), (-.370, -.35), (z0 + .035, z1 - .035), P['coral_esc'], .01, 2, 1.1, sem=('+y',))
    zc = (z0 + z1) / 2
    torno('puxador', [(.0, 0), (.036, 0), (.038, .007), (.032, .018), (.02, .025), (0, .025)], P['latao'], (.2725, -.369, zc), '-Y', 14, 1.3)
    caixa('etiqueta', (.395, .495), (-.372, -.366), (zc - .022, zc + .022), P['papel'], .003, 1, 1.3, sem=('+y',))
    caixa('moldura_etq', (.39, .50), (-.371, -.367), (zc - .027, zc + .027), P['latao'], .002, 1, 1.0, sem=('+y',))

# faixa creme com friso, como o painel da chapa
caixa('faixa', (-.625, .625), (-.372, -.30), (.735, .805), P['creme'], .012, 2, 1.2, sem=('+y',))
caixa('friso', (-.625, .625), (-.379, -.33), (.725, .74), P['inox'], .005, 1, sem=('+y',))
for x in (-.52, -.44, -.36):
    torno('gancho', [(.009, 0), (.008, .025), (0, .027)], P['cromo'], (x, -.372, .775), '-Y', 8)
# utensílios pendurados na faixa: concha e escumadeira
tubo('cabo_concha', [(-.52, -.4, .77), (-.52, -.405, .62)], .007, P['cromo'], 8)
torno('concha', [(0, -.05), (.03, -.045), (.04, -.025), (.038, 0), (0, -.004)], P['cromo'], (-.52, -.41, .6), lados=12)
tubo('cabo_escum', [(-.44, -.4, .77), (-.44, -.405, .64)], .007, P['madeira'], 8)
caixa('escumadeira', (-.475, -.405), (-.413, -.401), (.565, .645), P['cromo'], .004, 1)

# tampo de inox, plano e com a beirada da frente arredondada pra baixo
caixa('tampo', (-.625, .625), (-.33, .375), (.805, TOPO), P['inox'], .01, 2, 1.2)
prisma('beirada', [(-.32, .80), (-.36, .80), (-.375, .81), (-.379, .83), (-.375, .846), (-.36, TOPO), (-.32, TOPO)], -.625, .625, P['inox'], .0, 1.2)
# rodabanca de azulejo creme atrás, com capa coral
caixa('azulejo', (-.625, .625), (.348, .375), (TOPO, .955), P['creme'], .004, 1, 1.2)
for k in range(1, 12):
    x = -.625 + k * 1.25 / 12
    caixa('rejunte', (x - .002, x + .002), (.345, .349), (TOPO, .95), P['papel'], 0, 1, 1.0, sem=('+y',))
caixa('rejunte_h', (-.625, .625), (.345, .349), (.9, .904), P['papel'], 0, 1, 1.0, sem=('+y',))
caixa('capa', (-.63, .63), (.338, .378), (.95, .972), P['coral'], .008, 2, 1.2)

# tábua do modelo (o código troca pela tábua nova e esconde esta)
caixa('tabua', (-.5, .0), (-.17, .17), (TOPO, TOPO + .03), P['madeira_cl'], .008, 2, 1.0, grupo='tabua')

import json
CORES = json.loads(sys.argv[3]) if len(sys.argv) > 3 else None
finalizar('bancada_montagem', [('ponto_uso', (0, -.6, 0))], SAIDA, BLEND, cores=CORES)
