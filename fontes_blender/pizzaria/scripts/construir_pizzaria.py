import bpy, sys, os, json, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import reset, collection, CTX
import pizzaria as padaria
import assar

OUT = sys.argv[1]
so = sys.argv[2].split(',') if len(sys.argv) > 2 and sys.argv[2] else None
reset()
bpy.context.scene.render.engine = 'CYCLES'
m = padaria.M()
alto = collection('Pizzaria detalhado')
baixo = collection('Pizzaria jogo')
CTX['bcol'] = alto
rel = []
for i, (nome, fn, orc, res) in enumerate(padaria.ITENS):
    if so and nome not in so:
        continue
    t = time.time()
    root = fn(m)
    L, info = assar.finalize(root, nome, orc, res)
    for c in list(L.users_collection):
        c.objects.unlink(L)
    baixo.objects.link(L)
    tam = assar.exportar(L, os.path.join(OUT, 'glb', nome + '.glb'))
    info['kb'] = tam // 1024
    info['segundos'] = round(time.time() - t, 1)
    rel.append(info)
    print('ITEM', json.dumps(info), flush=True)
    root.location = (i * 2.4, 3.0, 0)
    L.location = (i * 2.4, 0, 0)
    L.hide_render = True
for c in bpy.data.collections:
    if c.name == '_assar':
        for o in list(c.objects):
            bpy.data.objects.remove(o)
        bpy.data.collections.remove(c)
        break
nome_rel = 'relatorio.json' if not so else 'relatorio_parcial.json'
with open(os.path.join(OUT, nome_rel), 'w') as f:
    json.dump(rel, f, indent=1, ensure_ascii=False)
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, 'pizzaria.blend' if not so else 'pizzaria_parcial.blend'), compress=True)
