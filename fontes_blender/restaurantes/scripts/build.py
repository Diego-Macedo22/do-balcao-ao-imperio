import sys, os, importlib, math, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from mathutils import Vector
import lib
from lib import *

UP = '/mnt/user-data/uploads'
OUT = '/home/user/bw/out'
MODS = ['r1', 'r2', 'r3', 'r4', 'r5', 'r6', 'r7']


def item_bbox(c):
    dg = bpy.context.evaluated_depsgraph_get()
    mn = Vector((1e9, 1e9, 1e9))
    mx = -mn
    found = False
    for o in c.all_objects:
        if o.type not in ('MESH',):
            continue
        oe = o.evaluated_get(dg)
        for corner in oe.bound_box:
            w = o.matrix_world @ Vector(corner)
            mn = Vector(map(min, mn, w))
            mx = Vector(map(max, mx, w))
            found = True
    return (mn, mx) if found else (Vector((0, 0, 0)), Vector((0, 0, 0)))


def build_ref(idx, modname):
    mod = importlib.import_module(modname)
    ref = collection(mod.TITLE)
    itens = collection(f'Itens {idx}', ref)
    cena = collection(f'Cena {idx}', ref)
    start = len(lib.ITEMS)
    mod.build(itens)
    created = lib.ITEMS[start:]
    bpy.context.view_layer.update()
    x = 0.0
    items = {}
    for c, root in created:
        mn, mx = item_bbox(c)
        w = mx.x - mn.x
        root.location = (x - mn.x, -idx * 8.0 - 20, 0)
        c.instance_offset = root.location
        items[root.name] = c
        x += w + 0.6
    bpy.context.view_layer.update()
    CTX['root'] = None
    CTX['col'] = cena
    cam, res = mod.scene(cena, items, cena)
    bpy.context.scene.world.name = f'Mundo {idx}'
    return dict(mod=mod, ref=ref, itens=itens, cena=cena, cam=cam, res=res, items=items, world=bpy.context.scene.world)


def layer_col(name, lc=None):
    lc = lc or bpy.context.view_layer.layer_collection
    if lc.collection.name == name:
        return lc
    for ch in lc.children:
        r = layer_col(name, ch)
        if r:
            return r
    return None


def solo(names, vl=None):
    root = (vl or bpy.context.view_layer).layer_collection

    def walk(lc, depth):
        for ch in lc.children:
            ch.exclude = False
        for ch in lc.children:
            walk(ch, depth + 1)
    walk(root, 0)
    keep = set(names)

    def vis(lc):
        if lc.collection.name in keep:
            return True
        r = False
        for ch in lc.children:
            if vis(ch):
                r = True
        return r

    def apply(lc):
        for ch in lc.children:
            if ch.collection.name in keep:
                ch.exclude = False
                continue
            if vis(ch):
                ch.exclude = False
                apply(ch)
            else:
                ch.exclude = True
    apply(root)


def render_setup(res, samples=64, pct=100):
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    s.cycles.device = 'CPU'
    s.cycles.samples = samples
    s.cycles.use_denoising = True
    s.cycles.max_bounces = 8
    s.cycles.transmission_bounces = 8
    s.cycles.use_adaptive_sampling = True
    s.render.resolution_x, s.render.resolution_y = res
    s.render.resolution_percentage = pct
    s.render.film_transparent = False
    s.view_settings.view_transform = 'AgX'
    s.view_settings.look = 'AgX - Punchy'
    s.render.image_settings.file_format = 'PNG'


def render_ref(R, path, samples=64, pct=100):
    solo([R['cena'].name])
    bpy.context.scene.camera = R['cam']
    bpy.context.scene.world = R['world']
    render_setup(R['res'], samples, pct)
    bpy.context.scene.view_settings.exposure = getattr(R['mod'], 'EXPOSURE', 0.0)
    bpy.context.scene.render.filepath = path
    t = time.time()
    bpy.ops.render.render(write_still=True)
    print('rendered', path, round(time.time() - t, 1))


def compare(photo, render, out, H=760, label=None):
    from PIL import Image, ImageDraw, ImageFont
    a = Image.open(photo).convert('RGB')
    b = Image.open(render).convert('RGB')
    a = a.resize((int(a.width * H / a.height), H), Image.LANCZOS)
    b = b.resize((int(b.width * H / b.height), H), Image.LANCZOS)
    top = 56
    W = a.width + b.width + 30
    im = Image.new('RGB', (W, H + top + 10), (245, 241, 234))
    im.paste(a, (10, top))
    im.paste(b, (a.width + 20, top))
    d = ImageDraw.Draw(im)
    f = ImageFont.truetype('/usr/share/fonts/opentype/inter/Inter-Bold.otf', 24)
    d.text((14, 16), 'Referência', font=f, fill=(60, 45, 35))
    d.text((a.width + 24, 16), 'Reconstrução 3D (Blender)', font=f, fill=(60, 45, 35))
    if label:
        f2 = ImageFont.truetype('/usr/share/fonts/opentype/inter/Inter-Medium.otf', 20)
        tw = d.textlength(label, font=f2)
        d.text((W - tw - 14, 18), label, font=f2, fill=(120, 100, 85))
    im.save(out)


if __name__ == '__main__':
    which = sys.argv[1:] or MODS
    lib.reset()
    t = time.time()
    refs = []
    for m in which:
        idx = MODS.index(m) + 1
        refs.append(build_ref(idx, m))
    print('built', round(time.time() - t, 1))
    if os.environ.get('DEV'):
        for R in refs:
            idx = MODS.index(R['mod'].__name__) + 1
            p = f'{OUT}/dev_r{idx}.png'
            render_ref(R, p, int(os.environ.get('SAMPLES', '24')), int(os.environ.get('PCT', '100')))
            compare(f"{UP}/{R['mod'].PHOTO}", p, f'{OUT}/cmp_dev_r{idx}.png')
    if os.environ.get('SAVE'):
        bpy.ops.wm.save_as_mainfile(filepath=os.environ['SAVE'])
