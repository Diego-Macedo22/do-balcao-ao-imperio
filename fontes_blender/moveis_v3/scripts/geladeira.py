"""Geladeira da lanchonete no estilo da chapa v3: esmalte coral, cantos bem redondos, puxadores cromados.
Mesma caixa da antiga (1,125 x 0,8 x 1,95). Uso: python3 geladeira.py <saida.glb> <saida.blend>"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from estilo import *
from mathutils import Matrix

SAIDA, BLEND = sys.argv[1], sys.argv[2]
P = iniciar()
X = .5625

for sx in (-1, 1):
    for y in (-.3, .27):
        pe_cromo(sx * .45, y)
caixa('corpo', (-X + .01, X - .01), (-.355, .345), (.09, 1.94), P['coral'], .06, 3, 1.0)
caixa('rodape', (-X + .03, X - .03), (-.372, -.30), (.09, .165), P['inox'], .012, 2, 1.1, sem=('+y',))
respiro(-.25, .25, .108, 2, -.372, .028, .012)

# portas: congelador em cima, geladeira embaixo
for nome, z0, z1 in (('porta_cima', 1.33, 1.915), ('porta_baixo', .19, 1.30)):
    caixa(nome, (-X + .02, X - .02), (-.40, -.35), (z0, z1), P['coral'], .035, 3, 1.0, sem=('+y',))
    caixa(nome + '_friso', (-X + .055, X - .055), (-.404, -.39), (z0 + .035, z1 - .035), P['coral_esc'], .012, 2, 1.0, sem=('+y',))
    caixa(nome + '_cara', (-X + .07, X - .07), (-.41, -.395), (z0 + .05, z1 - .05), P['creme'], .02, 2, 1.0, sem=('+y',))
caixa('vedacao', (-X + .02, X - .02), (-.36, -.345), (1.30, 1.33), P['dentro'], .004, 1, .6, sem=('+y',))
# dobradiças
for z in (.25, 1.24, 1.39, 1.86):
    caixa('dobradica', (-X + .005, -X + .04), (-.415, -.345), (z - .03, z + .03), P['cromo'], .01, 2, 1.0)

# puxadores cromados verticais, do lado direito
for z0, z1, zf in ((1.38, 1.62, 1.50), (.98, 1.24, 1.11)):
    tubo('puxador', [(.43, -.455, z0), (.43, -.455, z1)], .013, P['cromo'], 10)
    for z in (z0 + .02, z1 - .02):
        tubo('suporte', [(.43, -.41, z), (.43, -.455, z)], .010, P['cromo'], 8)

# plaquinha de latão e o termômetro do congelador
o = torno('placa', [(0, 0), (.06, 0), (.062, .004), (.055, .008), (0, .008)], P['latao'], (0, -.41, 1.255), '-Y', 18, 1.4)
o.data.transform(Matrix.Translation((0, 0, 1.255)) @ Matrix.Diagonal((1.6, 1, .55, 1)) @ Matrix.Translation((0, 0, -1.255)))
torno('termometro_aro', [(.04, 0), (.04, .008), (.033, .012), (0, .012)], P['cromo'], (-.36, -.41, 1.78), '-Y', 16, 1.3)
torno('termometro', [(.031, 0), (.031, .006), (0, .006)], P['branco'], (-.36, -.418, 1.78), '-Y', 16, 1.3)
o = caixa('ponteiro', (-.0035, .0035), (-.43, -.424), (0, .024), P['verm'], .001, 1, 1.4)
o.data.transform(Matrix.Translation((-.36, 0, 1.78)) @ Matrix.Rotation(-.7, 4, 'Y'))

# lista de compras presa com ímã, e mais três ímãs
o = caixa('lista', (-.13, .13), (-.416, -.411), (-.17, .17), P['papel'], .003, 1, 1.6)
o.data.transform(Matrix.Translation((-.22, 0, .86)) @ Matrix.Rotation(.08, 4, 'Y'))
for k in range(5):
    o = caixa('linha', (-.09, .09 - .03 * (k % 3)), (-.418, -.415), (-.002, .002), P['preto'], 0, 1, 1.6)
    o.data.transform(Matrix.Translation((-.22, 0, .86)) @ Matrix.Rotation(.08, 4, 'Y') @ Matrix.Translation((0, 0, .09 - k * .045)))
torno('ima', [(.022, 0), (.022, .01), (.016, .016), (0, .017)], P['amarelo'], (-.205, -.415, 1.03), '-Y', 12, 1.5)
torno('ima', [(.026, 0), (.026, .012), (.019, .019), (0, .02)], P['azul'], (.12, -.41, 1.16), '-Y', 12, 1.5)
# coração
for dx in (-.013, .013):
    torno('coracao', [(.017, 0), (.017, .01), (.012, .015), (0, .016)], P['verm'], (.2 + dx, -.41, .93), '-Y', 10, 1.5)
o = caixa('coracao_ponta', (-.019, .019), (-.425, -.41), (-.019, .019), P['verm'], .008, 2, 1.5)
o.data.transform(Matrix.Translation((.2, 0, .912)) @ Matrix.Rotation(math.pi / 4, 4, 'Y'))
# estrela (cinco pontas achatadas)
for k in range(5):
    o = caixa('estrela', (-.008, .008), (-.424, -.41), (0, .03), P['verde'], .004, 1, 1.5)
    o.data.transform(Matrix.Translation((.05, 0, .64)) @ Matrix.Rotation(k * 2 * math.pi / 5, 4, 'Y'))

# em cima: cesto de frutas e o pote de biscoito
torno('cesto', [(0, 1.94), (.12, 1.94), (.15, 1.96), (.17, 2.03), (.16, 2.03), (.14, 1.97), (0, 1.97)], P['madeira'], (-.24, -.02, 0), lados=16, dens=1.2)
for px, py, c in ((-.29, -.05, 'amarelo'), (-.19, -.06, 'verm'), (-.24, .04, 'verde'), (-.25, -.01, 'amarelo')):
    z = 2.03 if py != -.01 else 2.075
    esfera('fruta', (px, py, z), (.045, .045, .042), P[c], 12, 8, 1.2)
torno('pote', [(0, 1.94), (.07, 1.94), (.08, 1.96), (.08, 2.1), (.065, 2.12), (0, 2.12)], P['creme'], (.27, .02, 0), lados=16, dens=1.2)
torno('tampa', [(.07, 2.115), (.075, 2.12), (.074, 2.14), (.04, 2.155), (.02, 2.16), (.02, 2.18), (0, 2.185)], P['coral_esc'], (.27, .02, 0), lados=16)
torno('faixa_pote', [(.0805, 2.0), (.0815, 2.002), (.0815, 2.03), (.0805, 2.032)], P['coral'], (.27, .02, 0), lados=16)

finalizar('geladeira', [], SAIDA, BLEND)
