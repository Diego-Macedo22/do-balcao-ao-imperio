import bpy, sys, os, json, time, importlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import reset, collection, CTX
import assar

args = sys.argv[sys.argv.index('--') + 1:]
OUT = args[0]
mods = args[1].split(',')
reset()
bpy.context.scene.render.engine = 'CYCLES'
alto = collection('Casas detalhadas')
baixo = collection('Casas jogo')
CTX['bcol'] = alto
rel = []
feitos = []
for i, mn in enumerate(mods):
    mod = importlib.import_module(mn)
    for (nome, fn, orc, res) in mod.ITENS:
        t = time.time()
        root = fn()
        L, info = assar.finalize(root, nome, orc, res, ao_forca=0.55, extrusao=0.07, ao_dist=0.6, proxy=True, quebra=(float(os.environ['QUEBRA']) if os.environ.get('QUEBRA') else None))
        for c in list(L.users_collection):
            c.objects.unlink(L)
        baixo.objects.link(L)
        tam = assar.exportar(L, os.path.join(OUT, 'glb', nome + '.glb'))
        info['kb'] = tam // 1024
        info['segundos'] = round(time.time() - t, 1)
        rel.append(info)
        print('ITEM', json.dumps(info), flush=True)
        root.location = ((i + 1) * 16, 16, 0)
        L.location = ((i + 1) * 16, 0, 0)
        L.hide_render = True
        feitos.append(L)
for c in bpy.data.collections:
    if c.name == '_assar':
        for o in list(c.objects):
            bpy.data.objects.remove(o)
        bpy.data.collections.remove(c)
        break
for L in feitos:
    L.hide_render = False
tag = '_'.join(m.replace('casa_', '') for m in mods)
with open(os.path.join(OUT, 'relatorio_' + tag + '.json'), 'w') as f:
    json.dump(rel, f, indent=1, ensure_ascii=False)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, 'blend', 'casas_' + tag + '.blend'), compress=True)
