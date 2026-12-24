"""Pia da cozinha no estilo da chapa v3: gabinete coral, cortininha xadrez, cuba funda, torneira pescoço de ganso
e escorredor de arame. Mesmos pontos: pilha_suja, prato_limpo_1..6, torneira, ponto_uso.
Uso: python3 pia_cozinha.py <saida.glb> <saida.blend>"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from estilo import *
import bmesh
from mathutils import Matrix, Vector

SAIDA, BLEND = sys.argv[1], sys.argv[2]
P = iniciar()
X, F, T, TOPO = .61, -.285, .30, .85

for sx in (-1, 1):
    for y in (-.22, .24):
        pe_cromo(sx * .53, y)
caixa('lado_e', (-X + .01, -X + .05), (F, T), (.08, .80), P['coral'], .012, sem=('+y',))
caixa('lado_d', (X - .05, X - .01), (F, T), (.08, .80), P['coral'], .012, sem=('+y',))
caixa('base', (-X + .03, X - .03), (F + .005, T), (.08, .115), P['coral'], .008, sem=('+y',))
caixa('costas', (-X + .03, X - .03), (T - .03, T), (.11, .80), P['coral'], .006, 1, .5)
caixa('fundo_vao', (-X + .05, .0), (T - .035, T - .03), (.115, .73), P['dentro'], 0, 1, .5, sem=('+y',))
caixa('divisoria', (-.005, .03), (F, T - .03), (.11, .74), P['coral'], .01, sem=('+y',))
# cano e balde atrás da cortina (aparecem pela fresta)
tubo('cano', [(-.3, .2, .65), (-.3, .2, .45), (-.3, .26, .4)], .022, P['cromo'], 8)
torno('balde', [(0, .115), (.09, .115), (.11, .3), (.105, .3), (0, .3)], P['azul'], (-.4, .05, 0), lados=14, dens=.8)

# cortininha xadrez no vão da esquerda
def cortina(x0, x1, z0, z1, y, ondas=7, fund=.018, nx=28, nz=6):
    bm = bmesh.new()
    cam = bm.loops.layers.uv.new('tmp')
    grade = []
    for j in range(nz + 1):
        v = j / nz
        z = z1 - (z1 - z0) * v
        lin = []
        for i in range(nx + 1):
            u = i / nx
            x = x0 + (x1 - x0) * u
            yy = y - fund * (.5 + .5 * math.sin(u * ondas * 2 * math.pi)) * (1 + .4 * v)
            lin.append((bm.verts.new((x, yy, z)), (x - x0) / .03, (z1 - z) / .03))
        grade.append(lin)
    for a, b in zip(grade, grade[1:]):
        for i in range(nx):
            q = (a[i], a[i + 1], b[i + 1], b[i])
            f = bm.faces.new([w[0] for w in q])
            for lp, w in zip(f.loops, q):
                lp[cam].uv = w[1:]
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.004)
    o = guarda(bm, 'cortina', P['pano'], 1.6)
    marcar_xadrez(o)

cortina(-X + .06, -.02, .13, .715, F - .005)
tubo('varao', [(-X + .04, F - .02, .725), (.0, F - .02, .725)], .008, P['cromo'], 8)
for x in (-X + .05, -.01):
    torno('ponteira', [(0, -.012), (.013, -.012), (.014, 0), (.013, .012), (0, .012)], P['latao'], (x, F - .02, .725), 'X', 10)

# porta da direita
caixa('porta', (.045, X - .055), (F - .017, F + .025), (.128, .715), P['coral'], .014, 2, 1.1, sem=('+y',))
caixa('almofada', (.095, X - .105), (F - .025, F - .005), (.175, .668), P['coral_esc'], .01, 2, 1.1, sem=('+y',))
torno('puxador', [(.0, 0), (.032, 0), (.034, .007), (.028, .017), (.017, .023), (0, .023)], P['latao'], (.11, F - .024, .55), '-Y', 14, 1.3)

# faixa creme com friso
caixa('faixa', (-X, X), (F - .027, F + .03), (.735, .805), P['creme'], .012, 2, 1.2, sem=('+y',))
caixa('friso', (-X, X), (F - .034, F + .0), (.727, .741), P['inox'], .005, 1, sem=('+y',))

# tampo de inox com o buraco da cuba
CX0, CX1, CY0, CY1 = -.54, -.06, -.215, .185
FT = -.319
caixa('tampo_e', (-X, CX0), (FT + .01, T), (.805, TOPO), P['inox'], .008, 1, 1.1)
caixa('tampo_d', (CX1, X), (FT + .01, T), (.805, TOPO), P['inox'], .008, 1, 1.1)
caixa('tampo_f', (CX0 - .01, CX1 + .01), (FT + .01, CY0), (.805, TOPO), P['inox'], .006, 1, 1.1)
caixa('tampo_t', (CX0 - .01, CX1 + .01), (CY1, T), (.805, TOPO), P['inox'], .006, 1, 1.1)
prisma('beirada', [(FT + .02, .80), (FT - .005, .80), (FT - .015, .812), (FT - .017, .832), (FT - .012, .846), (FT, TOPO), (FT + .02, TOPO)], -X, X, P['inox'], 0, 1.1)
# cuba: paredes finas e o fundo com ralo
for (x, y) in (((CX0, CX0 + .008), (CY0, CY1)), ((CX1 - .008, CX1), (CY0, CY1)), ((CX0, CX1), (CY0, CY0 + .008)), ((CX0, CX1), (CY1 - .008, CY1))):
    caixa('parede_cuba', x, y, (.64, TOPO - .002), P['inox_z'], .003, 1, .9)
caixa('fundo_cuba', (CX0, CX1), (CY0, CY1), (.632, .65), P['inox'], .003, 1, .9)
torno('ralo', [(.03, 0), (.03, .003), (.02, .003), (.017, .0012), (0, .0012)], P['preto'], (-.3, -.015, .65), lados=14)
# rodabanca de azulejo e capa coral
caixa('azulejo', (-X, X), (T - .025, T), (TOPO, .975), P['creme'], .004, 1, 1.1)
for k in range(1, 12):
    x = -X + k * 2 * X / 12
    caixa('rejunte', (x - .002, x + .002), (T - .028, T - .024), (TOPO, .97), P['papel'], 0, 1, 1.0, sem=('+y',))
caixa('rejunte_h', (-X, X), (T - .028, T - .024), (.91, .914), P['papel'], 0, 1, 1.0, sem=('+y',))
caixa('capa', (-X - .005, X + .005), (T - .035, T + .005), (.97, .99), P['coral'], .008, 2, 1.1)

# torneira pescoço de ganso: a boca fica em (-0,3; 0,09; 0,975), igual à antiga
torno('base_torneira', [(0, TOPO), (.034, TOPO), (.034, TOPO + .012), (.024, TOPO + .02), (.022, .9), (0, .9)], P['cromo'], (-.3, .23, 0), lados=14)
tubo('pescoco', [(-.3, .23, .89), (-.3, .23, 1.0), (-.3, .222, 1.045), (-.3, .195, 1.075), (-.3, .155, 1.082), (-.3, .118, 1.065),
                 (-.3, .098, 1.03), (-.3, .09, .995), (-.3, .09, .98)], .013, P['cromo'], 10)
torno('boca', [(.017, -.012), (.017, .0), (0, .0)], P['cromo'], (-.3, .09, .98), lados=10)
for sx, cor in ((-1, 'azul'), (1, 'verm')):
    x = -.3 + sx * .12
    torno('registro', [(0, TOPO), (.022, TOPO), (.022, TOPO + .03), (.012, TOPO + .04), (0, TOPO + .04)], P['cromo'], (x, .23, 0), lados=12)
    for a in (0, math.pi / 2):
        o = caixa('cruzeta', (-.035, .035), (-.006, .006), (-.006, .006), P['cromo'], .004, 1, 1.0)
        o.data.transform(Matrix.Translation((x, .23, TOPO + .046)) @ Matrix.Rotation(a, 4, 'Z'))
    torno('tampinha', [(0, 0), (.01, 0), (.009, .006), (0, .007)], P[cor], (x, .23, TOPO + .051), lados=10)

# escorredor de arame à direita, com bandeja de pingos
caixa('bandeja_pingos', (.12, .55), (-.19, .17), (TOPO, TOPO + .014), P['inox'], .006, 2, 1.0)
caixa('bico_pingos', (.12, .55), (-.215, -.19), (TOPO, TOPO + .006), P['inox'], .003, 1, 1.0)
for y in (-.12, .1):
    tubo('trilho', [(.14, y, .885), (.53, y, .885)], .005, P['cromo'], 6)
    tubo('trilho', [(.14, y, .95), (.53, y, .95)], .005, P['cromo'], 6)
for x in (.14, .53):
    for y in (-.12, .1):
        tubo('poste', [(x, y, TOPO + .014), (x, y, .95)], .005, P['cromo'], 6)
xs = [.209 + i * (.441 - .209) / 5 for i in range(6)]
for x in [xs[0] - .0232] + [x + .0232 for x in xs]:
    for y in (-.12, .1):
        tubo('vareta', [(x, y, .885), (x, y, .985)], .0035, P['cromo'], 6)
# copo de talheres na ponta do escorredor
torno('porta_talher', [(0, TOPO + .014), (.035, TOPO + .014), (.04, .99), (.036, .99), (0, .9)], P['cromo'], (.5, .14, 0), lados=12)
for dx, dy, cor in ((-.01, 0, 'madeira'), (.012, .006, 'madeira'), (0, -.012, 'cromo')):
    tubo('cabo_talher', [(.5 + dx, .14 + dy, .93), (.5 + dx * 1.6, .14 + dy * 1.6, 1.04)], .006, P[cor], 6)

# esponja e detergente
caixa('esponja', (-.035, .035), (-.022, .022), (TOPO, TOPO + .018), P['amarelo'], .006, 2, 1.4)
o = partes[-1]; o.data.transform(Matrix.Translation((.01, -.14, 0)) @ Matrix.Rotation(.3, 4, 'Z'))
caixa('esponja_verde', (-.035, .035), (-.022, .022), (TOPO + .018, TOPO + .026), P['verde'], .004, 1, 1.4)
o = partes[-1]; o.data.transform(Matrix.Translation((.01, -.14, 0)) @ Matrix.Rotation(.3, 4, 'Z'))
torno('detergente', [(0, TOPO), (.03, TOPO), (.033, TOPO + .01), (.033, TOPO + .1), (.022, TOPO + .125), (.012, TOPO + .13)], P['menta'], (.02, .14, 0), lados=12, dens=1.3)
torno('tampa_deterg', [(.012, TOPO + .128), (.012, TOPO + .145), (.005, TOPO + .158), (0, TOPO + .16)], P['branco'], (.02, .14, 0), lados=10)
torno('rotulo_deterg', [(.0335, TOPO + .04), (.034, TOPO + .042), (.034, TOPO + .08), (.0335, TOPO + .082)], P['branco'], (.02, .14, 0), lados=12)

emp = [('ponto_uso', (0, -.75, 0)), ('pilha_suja', (-.3, -.015, .66)), ('torneira', (-.3, .09, .975))]
emp += [(f'prato_limpo_{i + 1}', (x, -.01, 1.015)) for i, x in enumerate(xs)]
finalizar('pia_cozinha', emp, SAIDA, BLEND)
