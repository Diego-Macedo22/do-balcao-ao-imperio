"""Forno a lenha de cúpula no estilo da chapa v3. Medidas cruas iguais às do antigo (o catálogo aplica 0,85).
A boca já vem aberta e fica dentro das caixas BOCA/FURO de forno_pizza.gd; o piso de dentro fica em 0,995.
Uso: python3 forno_cupula.py <saida.glb> <saida.blend>"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from estilo import *
import bmesh
from mathutils import Matrix, Vector

SAIDA, BLEND = sys.argv[1], sys.argv[2]
P = iniciar()
CHAO = .995
BZ = 1.03          # centro do arco da boca
BR = .27           # meia largura da boca
BH = .30           # altura do arco acima de BZ

# ---------- base de alvenaria com nicho de lenha ----------
caixa('base', (-.70, .70), (-.68, .72), (0, .87), P['reboco'], .03, 2, .8)
caixa('faixa_tijolo', (-.715, .715), (-.695, .735), (.86, .935), P['tijolo'], .015, 2, 1.0)
for k in range(15):
    x = -.715 + k * 1.43 / 15
    caixa('junta', (x - .003, x + .003), (-.70, -.69), (.86, .935), P['creme'], 0, 1, 1.0, sem=('+y',))
caixa('nicho', (-.42, .42), (-.69, -.6), (.06, .58), P['dentro'], .01, 1, .6)
# arco de tijolinhos em volta do nicho
for i in range(11):
    a = math.pi * i / 10
    o = caixa('tijolo_nicho', (-.05, .05), (-.035, .0), (-.03, .03), P['tijolo'] if i % 2 else P['tijolo2'], .008, 1, 1.0)
    o.data.transform(Matrix.Translation((.46 * math.cos(a), -.69, .44 + .2 * math.sin(a))) @ Matrix.Rotation(a - math.pi / 2, 4, 'Y'))
for sx in (-1, 1):
    for k in range(4):
        caixa('tijolo_ombro', (sx * .46 - .03, sx * .46 + .03), (-.725, -.69), (.06 + k * .095, .14 + k * .095), P['tijolo'] if k % 2 else P['tijolo2'], .008, 1, 1.0)
# lenha empilhada
for fila, (z, n, x0) in enumerate(((.1, 5, -.32), (.21, 4, -.26), (.32, 3, -.2))):
    for k in range(n):
        x = x0 + k * .13
        torno('lenha', [(0, -.035), (.06, -.035), (.06, .02), (.055, .035), (0, .035)], P['madeira'], (x, -.725, z + .01), 'Y', 7, .8)
        torno('ponta_lenha', [(.052, 0), (.052, .004), (0, .004)], P['madeira_cl'], (x, -.725 - .036, z + .01), '-Y', 7, 1.2)

# ---------- laje e balcãozinho de madeira na frente ----------
caixa('laje', (-.72, .72), (-.72, .74), (.935, CHAO), P['creme'], .015, 2, .8)
caixa('balcao_frente', (-.72, .72), (-.75, -.6), (.93, CHAO + .005), P['madeira'], .012, 2, 1.0)
torno('mostrador_aro', [(.045, 0), (.045, .008), (.038, .012), (0, .012)], P['cromo'], (.52, -.735, .55), '-Y', 16, 1.3)
torno('mostrador', [(.037, 0), (.037, .005), (0, .005)], P['branco'], (.52, -.744, .55), '-Y', 16, 1.3)
o = caixa('ponteiro', (-.003, .003), (-.004, 0), (0, .03), P['verm'], .001, 1, 1.4)
o.data.transform(Matrix.Translation((.52, -.75, .55)) @ Matrix.Rotation(-1.1, 4, 'Y'))

# ---------- cúpula, com a boca aberta ----------
def cupula(nome, centro, raios, m, seg=22, aneis=8, abrir=None):
    bm = bmesh.new()
    cx, cy, cz = centro
    rx, ry, rz = raios
    linhas = []
    for j in range(aneis + 1):
        th = (math.pi / 2) * j / aneis
        r, z = math.cos(th), math.sin(th)
        if j == aneis:
            linhas.append([bm.verts.new((cx, cy, cz + rz))])
            continue
        flare = 1 + .06 * (1 - z) ** 3
        linhas.append([bm.verts.new((cx + rx * r * flare * math.cos(2 * math.pi * i / seg), cy + ry * r * flare * math.sin(2 * math.pi * i / seg), cz + rz * z)) for i in range(seg)])
    for a, b in zip(linhas, linhas[1:]):
        for i in range(seg):
            k = (i + 1) % seg
            if len(b) == 1: bm.faces.new((a[i], a[k], b[0]))
            else: bm.faces.new((a[i], a[k], b[k], b[i]))
    if abrir:
        fora = [f for f in bm.faces if abrir(f.calc_center_median())]
        bmesh.ops.delete(bm, geom=fora, context='FACES')
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=.04)
    return guarda(bm, nome, m, .8)

boca = lambda c: c.y < -.45 and abs(c.x) < BR + .04 and (c.z < BZ or (c.x / (BR + .045)) ** 2 + ((c.z - BZ) / (BH + .045)) ** 2 < 1)
cupula('cupula', (0, -.02, CHAO), (.64, .64, .6), P['reboco'], abrir=boca)
torno('faixa_cupula', [(.70, CHAO), (.71, CHAO + .01), (.705, CHAO + .07), (.69, CHAO + .075), (.675, CHAO + .07)], P['tijolo'], (0, -.02, 0), lados=28, dens=1.0)
# piso de dentro e as brasas no fundo
caixa('piso_dentro', (-.5, .5), (-.6, .5), (CHAO - .03, CHAO), P['tijolo2'], 0, 1, .7)
for x, y, s in ((-.14, .3, 1), (.05, .34, 1.2), (.18, .28, .9), (-.02, .24, .8)):
    torno('brasa', [(0, CHAO), (.06 * s, CHAO), (.055 * s, CHAO + .025 * s), (.025 * s, CHAO + .045 * s), (0, CHAO + .05 * s)], P['brasa'], (x, y, 0), lados=9, dens=1.0)
for x0, x1, y in ((-.25, .2, .38), (-.18, .26, .42)):
    tubo('lenha_dentro', [(x0, y, CHAO + .05), (x1, y + .02, CHAO + .06)], .04, P['carvao'], 8)

# arco de tijolos da boca, com profundidade (vira o túnel)
NB = 13
for i in range(NB):
    a = math.pi * i / (NB - 1)
    raio_x, raio_z = BR + .055, BH + .055
    px, pz = raio_x * math.cos(a), BZ + raio_z * math.sin(a)
    o = caixa('tijolo_boca', (-.045, .045), (-.73, -.53), (-.05, .05), P['tijolo'] if i % 2 else P['tijolo2'], .01, 1, 1.0)
    ang = math.atan2(raio_x * math.sin(a), raio_z * math.cos(a)) if False else a - math.pi / 2
    o.data.transform(Matrix.Translation((px, 0, pz)) @ Matrix.Rotation(-ang, 4, 'Y'))
for sx in (-1, 1):
    caixa('ombro_boca', (sx * (BR + .055) - .045, sx * (BR + .055) + .045), (-.73, -.53), (CHAO, BZ + .02), P['tijolo'], .01, 1, 1.0)
caixa('soleira', (-BR - .1, BR + .1), (-.75, -.53), (CHAO - .01, CHAO + .012), P['creme'], .006, 1, 1.0)

# chaminé de cobre na frente da cúpula, com chapéu
tubo('chamine', [(0, -.5, 1.3), (0, -.5, 2.12)], .075, P['latao'], 14)
torno('colar', [(.095, 1.36), (.095, 1.4), (.08, 1.41), (.08, 1.35)], P['latao'], (0, -.5, 0), lados=14)
torno('chapeu', [(0, 2.13), (.085, 2.13), (.16, 2.17), (.15, 2.18), (0, 2.26)], P['latao'], (0, -.5, 0), lados=16)
for a in range(3):
    ang = a * 2 * math.pi / 3
    tubo('pe_chapeu', [(.07 * math.cos(ang), -.5 + .07 * math.sin(ang), 2.11), (.1 * math.cos(ang), -.5 + .1 * math.sin(ang), 2.16)], .007, P['latao'], 6)

# vasinho de manjericão no balcão
torno('vaso', [(0, CHAO), (.05, CHAO), (.065, CHAO + .09), (.07, CHAO + .1), (0, CHAO + .1)], P['coral'], (-.58, -.67, 0), lados=12)
for k in range(5):
    a = k * 2 * math.pi / 5
    esfera('folha', (-.58 + .035 * math.cos(a), -.67 + .035 * math.sin(a), CHAO + .13 + .02 * (k % 2)), (.038, .038, .024), P['verde'], 6, 4, 1.2)

finalizar('forno_cupula', [], SAIDA, BLEND, cores={'pintura': '#F4EBDD', 'detalhe': '#E6DCCB'})
