import sys, os, math, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import lib
from lib import *
import build
from build import *
from PIL import Image, ImageDraw, ImageFont

FIN = '/home/user/bw/final'
os.makedirs(f'{FIN}/fichas', exist_ok=True)
SAMPLES = int(os.environ.get('SAMPLES', '64'))
ONLY = os.environ.get('ONLY')


def studio():
    col = collection('Estudio')
    CTX['col'] = col
    CTX['root'] = None
    g = group('Estudio_raiz')
    sheet_x('Estudio_fundo', [(-30, 0), (8, 0), (11, 0.6), (12, 3), (12, 30)], -40, 40, mat=plain('Fundo estúdio', '#e9e3da', 0.9), parent=g, nx=2)
    smooth(bpy.data.objects['Estudio_fundo'], 60)
    k = light('Estudio_key', 'AREA', (-3, -4, 5), 900, '#fff4e8', 3, (0, 0, 0.5), col)
    f = light('Estudio_fill', 'AREA', (5, -3, 2.5), 300, '#e8f0ff', 4, (0, 0, 0.5), col)
    r = light('Estudio_rim', 'AREA', (1, 5, 4), 400, '#ffffff', 3, (0, 0, 0.5), col)
    for o in (k, f, r):
        o.parent = g
        o['base'] = o.data.energy
    cam = camera('Estudio_cam', (0, -5, 2), (0, 0, 0.5), 50, col)
    w = bpy.data.worlds.new('Mundo estúdio')
    w.use_nodes = True
    bg = w.node_tree.nodes.get('Background')
    bg.inputs[0].default_value = lib.rgb('#f2ede6')
    bg.inputs[1].default_value = 0.5
    return col, g, cam, w


def sheet(R, st):
    col, g, cam, w = st
    idx = build.MODS.index(R['mod'].__name__) + 1
    thumbs = []
    for name, c in R['items'].items():
        solo([c.name, col.name])
        mn, mx = item_bbox(c)
        ctr = (mn + mx) / 2
        size = mx - mn
        rad = max(size.length / 2, 0.05)
        g.location = (ctr.x, ctr.y, mn.z)
        sc_ = max(rad / 1.2, 0.08)
        g.scale = (sc_,) * 3
        for o in g.children:
            if o.type == 'LIGHT':
                o.data.energy = o['base'] * sc_ * sc_
        dirv = Vector((-0.62, -1.0, 0.55)).normalized()
        d = rad / math.tan(math.radians(39.6) / 2) * 1.08
        cam.location = ctr + dirv * d
        look_at(cam, ctr)
        cam.data.clip_start = max(0.01, d * 0.01)
        cam.data.clip_end = d * 20
        bpy.context.scene.camera = cam
        bpy.context.scene.world = w
        render_setup((420, 420), 20)
        bpy.context.scene.view_settings.exposure = 0.0
        p = f'{FIN}/fichas/r{idx}_{name}.png'
        bpy.context.scene.render.filepath = p
        bpy.ops.render.render(write_still=True)
        root = [o for o in c.objects if o.get('item')][0]
        thumbs.append((p, root['label'], name))
    cols = 4
    tw, th = 420, 470
    rows = math.ceil(len(thumbs) / cols)
    im = Image.new('RGB', (cols * tw + 40, rows * th + 110), (246, 241, 234))
    d = ImageDraw.Draw(im)
    f1 = ImageFont.truetype('/usr/share/fonts/opentype/inter/Inter-Bold.otf', 34)
    f2 = ImageFont.truetype('/usr/share/fonts/opentype/inter/Inter-Medium.otf', 19)
    f3 = ImageFont.truetype('/usr/share/fonts/opentype/inter/Inter-Medium.otf', 14)
    d.text((24, 28), f'Foto {idx}: itens modelados', font=f1, fill=(60, 45, 35))
    for k, (p, label, name) in enumerate(thumbs):
        x = 20 + (k % cols) * tw
        y = 90 + (k // cols) * th
        t = Image.open(p).convert('RGB')
        im.paste(t, (x, y))
        d.text((x + 6, y + 426), label, font=f2, fill=(60, 45, 35))
        d.text((x + 6, y + 450), name, font=f3, fill=(130, 110, 95))
    im.save(f'{FIN}/itens_foto{idx}.png')


def view_layers(refs):
    sc = bpy.context.scene
    base = sc.view_layers[0]
    base.name = 'Todos os itens'
    solo([R['itens'].name for R in refs], base)
    for R in refs:
        idx = build.MODS.index(R['mod'].__name__) + 1
        vl = sc.view_layers.new(f'Foto {idx}')
        solo([R['cena'].name], vl)
    est = sc.view_layers.new('Estúdio (fichas)')
    solo(['Estudio'], est)


if __name__ == '__main__':
    lib.reset()
    which = ONLY.split(',') if ONLY else build.MODS
    refs = []
    for m in which:
        refs.append(build_ref(build.MODS.index(m) + 1, m))
    st = studio()
    for R in refs:
        idx = build.MODS.index(R['mod'].__name__) + 1
        p = f'{FIN}/render_foto{idx}.png'
        render_ref(R, p, SAMPLES)
        compare(f"{UP}/{R['mod'].PHOTO}", p, f'{FIN}/comparacao_foto{idx}.png')
    if not os.environ.get('NOSHEET'):
        for R in refs:
            sheet(R, st)
    st[1].location = (0, 0, 0)
    st[1].scale = (1, 1, 1)
    view_layers(refs)
    sc = bpy.context.scene
    sc.camera = refs[0]['cam']
    sc.world = refs[0]['world']
    for R in refs:
        R['cam'].data['mundo'] = R['world'].name
        R['world'].use_fake_user = True
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=f'{FIN}/modelos_restaurantes.blend', compress=True)
    print('SAVED')
