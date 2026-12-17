import bpy, sys, os, json, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import reset, collection, CTX
import assar, predios2 as predios

args = sys.argv[sys.argv.index('--') + 1:]
OUT = args[0]
filtro = args[1].split(',') if len(args) > 1 and args[1] != 'todos' else None
reset()
bpy.context.scene.render.engine = 'CYCLES'
alto = collection('Detalhados')
baixo = collection('Jogo')
CTX['bcol'] = alto
rel = []
feitos = []
for i, (nome, fn, orc, res) in enumerate(predios.ITENS):
    if filtro and nome not in filtro:
        continue
    t = time.time()
    root = fn()
    L, info = assar.finalize(root, nome, orc, res, ao_forca=0.55, extrusao=(0.42 if nome.startswith(('predio', 'torre', 'loja')) else 0.12), ao_dist=0.8, proxy=True, quebra=50)
    for c in list(L.users_collection):
        c.objects.unlink(L)
    baixo.objects.link(L)
    tam = assar.exportar(L, os.path.join(OUT, 'glb', nome + '.glb'))
    info['kb'] = tam // 1024
    info['segundos'] = round(time.time() - t, 1)
    rel.append(info)
    print('ITEM', json.dumps(info), flush=True)
    root.location = (i * 30, 40, 0)
    L.location = (i * 30, 0, 0)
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
tag = 'todos' if not filtro else '_'.join(filtro)[:60]
with open(os.path.join(OUT, 'relatorio_' + tag + '.json'), 'w') as f:
    json.dump(rel, f, indent=1, ensure_ascii=False)
os.makedirs(os.path.join(OUT, 'blend'), exist_ok=True)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, 'blend', 'predios_' + tag + '.blend'), compress=True)
