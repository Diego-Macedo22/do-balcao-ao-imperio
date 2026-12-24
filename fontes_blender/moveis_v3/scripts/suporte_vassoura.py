"""Cantinho da limpeza (id suporte_vassoura) no estilo da chapa v3: régua de ganchos na parede, bandejinha no chão
pro balde e o spray. Os ganchos ficam onde o código já encosta as ferramentas
(LUGARES em suporte_vassoura.gd). Parede atrás = +Y. Uso: python3 suporte_vassoura.py <saida.glb> <saida.blend>"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from estilo import *
from mathutils import Matrix

SAIDA, BLEND = sys.argv[1], sys.argv[2]
P = iniciar()
W = .2  # a parede fica em y = +0,2

# régua de ganchos
caixa('regua', (-.5, .62), (W - .025, W), (1.06, 1.30), P['creme'], .014, 2, 1.1, sem=('+y',))
caixa('moldura', (-.515, .635), (W - .03, W), (1.045, 1.315), P['coral'], .014, 2, 1.0, sem=('+y',))
caixa('moldura_miolo', (-.49, .61), (W - .034, W - .02), (1.07, 1.29), P['creme'], .01, 2, 1.1, sem=('+y',))
for x in (-.45, .57):
    torno('parafuso', [(.012, 0), (.01, .004), (0, .005)], P['latao'], (x, W - .034, 1.18), '-Y', 8)
# ganchos: vassoura, pá/esfregão, pano e o do bloquinho
for x, z in ((-.32, 1.2), (.12, 1.2), (.32, 1.2)):
    torno('base_gancho', [(.018, 0), (.018, .006), (0, .008)], P['cromo'], (x, W - .034, z), '-Y', 10)
    tubo('gancho', [(x, W - .04, z), (x, W - .09, z), (x, W - .105, z + .03)], .0065, P['cromo'], 8)
# pano azul xadrez pendurado num gancho
pano_pendurado(.27, .37, (W - .095, 1.205), nx=8, comp=.18, m=P['pano_azul'])
# prateleirinha com papel-toalha e luvas
caixa('prateleira', (.44, .62), (W - .12, W - .03), (1.325, 1.345), P['coral'], .006, 2, 1.0)
for x in (.46, .6):
    prisma('mao_francesa', [(W - .03, 1.325), (W - .11, 1.325), (W - .03, 1.25)], x - .008, x + .008, P['coral_esc'], .003)
torno('papel_toalha', [(0, -.07), (.045, -.07), (.048, -.066), (.048, .066), (.045, .07), (0, .07)], P['branco'], (.53, W - .075, 1.393), 'X', 14, 1.1)
caixa('luvas', (.455, .5), (W - .11, W - .04), (1.345, 1.36), P['amarelo'], .006, 2, 1.3)
# ganchinho do taco, mais embaixo
caixa('plaquinha_taco', (.43, .53), (W - .02, W), (.82, .9), P['coral'], .01, 2, 1.0, sem=('+y',))
tubo('gancho_taco', [(.48, W - .02, .86), (.48, W - .07, .86), (.48, W - .085, .885)], .0065, P['cromo'], 8)

# bandejinha de borracha no chão, pro balde e o spray
caixa('bandeja', (-.06, .52), (-.16, W - .01), (0, .018), P['coral_esc'], .01, 2, 1.0)
caixa('bandeja_miolo', (-.04, .50), (-.14, W - .03), (.012, .02), P['coral'], .006, 1, 1.0)
for k in range(9):
    x = -.02 + k * .06
    caixa('friso_borracha', (x, x + .02), (-.13, W - .04), (.02, .025), P['coral_esc'], .004, 1, 1.0)

finalizar('suporte_vassoura', [], SAIDA, BLEND)
