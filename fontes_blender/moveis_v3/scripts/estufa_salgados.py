"""Estufa de salgados (de chão) no estilo da chapa v3. Os salgados ficam no piso da vitrine (0,73), como antes.
Uso: python3 estufa_salgados.py <saida.glb> <saida.blend>"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from estilo import *
from mathutils import Matrix

SAIDA, BLEND = sys.argv[1], sys.argv[2]
P = iniciar()
X, F, T = .6, -.33, .34

for sx in (-1, 1):
    for y in (-.25, .26):
        pe_cromo(sx * .52, y)
caixa('lado_e', (-X, -X + .04), (F, T), (.08, .70), P['coral'], .012, sem=('+y',))
caixa('lado_d', (X - .04, X), (F, T), (.08, .70), P['coral'], .012, sem=('+y',))
caixa('base', (-X + .03, X - .03), (F + .005, T), (.08, .115), P['coral'], .008, sem=('+y',))
caixa('costas', (-X + .03, X - .03), (T - .03, T), (.11, .70), P['coral'], .006, 1, .5)
# duas portas com almofada e puxador
for sx in (-1, 1):
    x0, x1 = (-X + .045, -.006) if sx < 0 else (.006, X - .045)
    caixa('porta', (x0, x1), (F - .017, F + .025), (.125, .555), P['coral'], .014, 2, 1.1, sem=('+y',))
    caixa('almofada', (x0 + .05, x1 - .05), (F - .025, F - .005), (.17, .51), P['coral_esc'], .01, 2, 1.1, sem=('+y',))
    xp = -.07 if sx < 0 else .07
    tubo('puxador', [(xp, F - .06, .27), (xp, F - .06, .41)], .011, P['cromo'], 10)
    for z in (.285, .395):
        tubo('suporte', [(xp, F - .015, z), (xp, F - .06, z)], .008, P['cromo'], 8)
# painel creme com botão, luzinha e termômetro
caixa('painel', (-X - .005, X + .005), (F - .027, F + .03), (.565, .70), P['creme'], .014, 2, 1.3, sem=('+y',))
caixa('friso', (-X - .005, X + .005), (F - .034, F + .0), (.556, .571), P['inox'], .005, 1, sem=('+y',))
zb = .633
torno('espelho', [(.052, 0), (.052, .006), (.045, .01), (0, .01)], P['inox'], (-.44, F - .026, zb), '-Y', 18, 1.2)
torno('botao', [(.039, 0), (.039, .012), (.033, .02), (.031, .043), (.025, .05), (0, .05)], P['coral_esc'], (-.44, F - .034, zb), '-Y', 14, 1.4)
o = caixa('risco', (-.004, .004), (-.006, .0), (.004, .03), P['branco'], .0015, 1, 1.4)
o.data.transform(Matrix.Translation((-.44, F - .083, zb)) @ Matrix.Rotation(.5, 4, 'Y'))
torno('led', [(.011, 0), (.010, .005), (0, .008)], P['led'], (-.36, F - .026, zb + .04), '-Y', 10, 1.4)
torno('termo_aro', [(.05, 0), (.05, .008), (.042, .013), (0, .013)], P['cromo'], (.44, F - .026, zb), '-Y', 18, 1.2)
torno('termo', [(.041, 0), (.041, .005), (0, .005)], P['branco'], (.44, F - .035, zb), '-Y', 18, 1.2)
o = caixa('termo_ponteiro', (-.003, .003), (-.004, 0), (0, .032), P['verm'], .001, 1, 1.4)
o.data.transform(Matrix.Translation((.44, F - .041, zb)) @ Matrix.Rotation(-.8, 4, 'Y'))
for k in range(3):
    z = zb - .02 + k * .02
    caixa('fenda', (-.16, .16), (F - .034, F - .025), (z, z + .009), P['preto'], .003, 1, 1.2, sem=('+y',))

# piso da vitrine (os salgados ficam aqui, a 0,73)
caixa('tampo', (-X - .01, X + .01), (F - .04, T + .005), (.70, .728), P['inox'], .008, 2, 1.1)
prisma('beirada', [(F - .02, .69), (F - .045, .695), (F - .055, .71), (F - .055, .73), (F - .045, .738), (F - .02, .738)], -X - .01, X + .01, P['inox'], 0, 1.1)
caixa('fundo_vitrine', (-X + .03, X - .03), (T - .025, T - .02), (.728, 1.215), P['dentro'], 0, 1, .4, sem=('+y',))
# colunas, teto e a barra de luz
for sx in (-1, 1):
    xa = (-X, -X + .035) if sx < 0 else (X - .035, X)
    for y0, y1 in ((F - .035, F + .0), (T - .035, T)):
        caixa('coluna', xa, (y0, y1), (.728, 1.22), P['coral'], .012, 2, 1.0)
caixa('teto', (-X - .01, X + .01), (F - .045, T + .01), (1.215, 1.275), P['creme'], .022, 2, 1.1)
caixa('tampa', (-X + .02, X - .02), (F - .02, T - .015), (1.27, 1.295), P['coral'], .012, 2, 1.0)
caixa('lampada', (-X + .05, X - .05), (-.06, .0), (1.192, 1.215), P['led'], .009, 2, 1.2)
caixa('lampada_fundo', (-X + .04, X - .04), (-.07, .01), (1.208, 1.216), P['inox'], .004, 1, .7)
# plaquinha com a coxinha na frente do teto
caixa('placa', (-.16, .16), (F - .06, F - .045), (1.222, 1.27), P['coral_esc'], .012, 2, 1.4)
torno('coxinha_icone', [(0, -.016), (.012, -.016), (.017, -.008), (.016, .002), (.01, .012), (.003, .02), (0, .022)],
      P['amarelo'], (0, F - .062, 1.246), lados=12, dens=1.4)

# prateleiras de cima com bandeja forrada de papel
for z in (.93, 1.08):
    caixa('prateleira', (-X + .035, X - .035), (F + .005, T - .03), (z, z + .012), P['inox'], .004, 1, 1.0)
    caixa('beira', (-X + .035, X - .035), (F + .005, F + .015), (z + .008, z + .028), P['cromo'], .003, 1, 1.0)
    for x in (-.36, 0, .36):
        caixa('bandeja', (x - .16, x + .16), (-.22, .2), (z + .012, z + .02), P['inox'], .004, 1, 1.0)
        caixa('papel', (x - .145, x + .145), (-.205, .185), (z + .02, z + .023), P['papel'], .002, 1, 1.0)

# vidros: frente e lados (o fundo é fechado e quentinho)
caixa('vidro_frente', (-X + .035, X - .035), (F - .022, F - .016), (.728, 1.215), P['vidro'], 0)
for sx in (-1, 1):
    caixa('vidro_lado', (sx * X - .006, sx * X + .006), (F, T - .035), (.728, 1.215), P['vidro'], 0)

finalizar('estufa_salgados', [], SAIDA, BLEND)
