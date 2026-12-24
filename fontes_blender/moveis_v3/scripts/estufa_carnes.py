"""Estufa de carnes (de balcão) no estilo da chapa v3. Mesma caixa e os mesmos slot_1..8 e ponto_uso.
Uso: python3 estufa_carnes.py <saida.glb> <saida.blend>"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from estilo import *
from mathutils import Matrix

SAIDA, BLEND = sys.argv[1], sys.argv[2]
P = iniciar()
X, F, T = .41, -.27, .255

for sx in (-1, 1):
    for y in (-.2, .19):
        torno('pezinho', [(0, 0), (.022, 0), (.025, .008), (.018, .016), (.016, .025)], P['cromo'], (sx * .36, y, 0), lados=10, dens=.6)
caixa('base', (-X, X), (F + .01, T), (.025, .15), P['coral'], .018, 2, 1.0)
caixa('painel', (-X + .015, X - .015), (F - .008, F + .05), (.04, .135), P['creme'], .012, 2, 1.3, sem=('+y',))
caixa('friso', (-X + .015, X - .015), (F - .014, F + .02), (.142, .152), P['inox'], .004, 1, 1.1, sem=('+y',))
# botão e luzinha, como na chapa
torno('espelho', [(.036, 0), (.036, .005), (.03, .008), (0, .008)], P['inox'], (-.29, F - .007, .088), '-Y', 16, 1.4)
torno('botao', [(.027, 0), (.027, .01), (.022, .016), (.021, .032), (.016, .037), (0, .037)], P['coral_esc'], (-.29, F - .014, .088), '-Y', 14, 1.4)
o = caixa('risco', (-.003, .003), (-.004, .0), (.003, .021), P['branco'], .001, 1, 1.4)
o.data.transform(Matrix.Translation((-.29, F - .049, .088)) @ Matrix.Rotation(.5, 4, 'Y'))
torno('led', [(.009, 0), (.008, .004), (0, .007)], P['led'], (-.225, F - .007, .115), '-Y', 10, 1.4)
# termômetro redondo
torno('termo_aro', [(.032, 0), (.032, .006), (.026, .01), (0, .01)], P['cromo'], (.29, F - .007, .088), '-Y', 16, 1.3)
torno('termo', [(.025, 0), (.025, .004), (0, .004)], P['branco'], (.29, F - .014, .088), '-Y', 16, 1.3)
o = caixa('termo_ponteiro', (-.0025, .0025), (-.004, 0), (0, .019), P['verm'], .001, 1, 1.4)
o.data.transform(Matrix.Translation((.29, F - .019, .088)) @ Matrix.Rotation(-.9, 4, 'Y'))
# grade de ventilação
for k in range(3):
    z = .062 + k * .022
    caixa('fenda', (-.12, .12), (F - .012, F - .006), (z, z + .009), P['preto'], .003, 1, 1.2, sem=('+y',))

# colunas de canto e o teto
for sx in (-1, 1):
    for y0, y1 in ((F + .005, F + .045), (T - .04, T)):
        caixa('coluna', (sx * X - .025 if sx > 0 else -X, sx * X if sx > 0 else -X + .025), (y0, y1), (.15, .52), P['coral'], .01, 2, 1.0)
caixa('teto', (-X - .006, X + .006), (F - .004, T + .006), (.515, .565), P['creme'], .02, 2, 1.1)
caixa('tampa', (-X + .02, X - .02), (F + .02, T - .02), (.56, .58), P['coral'], .012, 2, 1.0)
tubo('alca', [(-.16, -.01, .578), (-.16, -.01, .62), (.16, -.01, .62), (.16, -.01, .578)], .011, P['cromo'], 10)
# barra de luz quente embaixo do teto
caixa('lampada', (-X + .04, X - .04), (-.03, .03), (.495, .515), P['led'], .008, 2, 1.2)
caixa('lampada_fundo', (-X + .03, X - .03), (-.04, .04), (.508, .516), P['inox'], .004, 1, .8)

# prateleiras de inox (os slots ficam logo acima)
for z in (.15, .315):
    caixa('prateleira', (-X + .025, X - .025), (F + .045, T - .04), (z, z + .015), P['inox'], .004, 1, 1.0)
    caixa('beira_prat', (-X + .025, X - .025), (F + .045, F + .055), (z + .01, z + .03), P['cromo'], .003, 1, 1.0)
caixa('fundo_quente', (-X + .025, X - .025), (T - .045, T - .04), (.15, .5), P['dentro'], 0, 1, .4, sem=('+y',))

# vidros
caixa('vidro_frente', (-X + .025, X - .025), (F + .02, F + .026), (.152, .513), P['vidro'], 0)
for sx in (-1, 1):
    caixa('vidro_lado', (sx * X - .006, sx * X + .006), (F + .045, T - .04), (.152, .513), P['vidro'], 0)

slots = [(f'slot_{i + 1}', (x, -.01, z)) for i, (z, x) in enumerate([(z, x) for z in (.17, .335) for x in (-.27, -.09, .09, .27)])]
finalizar('estufa_carnes', [('ponto_uso', (0, -.85, 0))] + slots, SAIDA, BLEND)
