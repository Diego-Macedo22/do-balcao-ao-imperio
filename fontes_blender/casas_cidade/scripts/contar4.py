import bpy, sys, os, importlib
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from lib import reset, collection, CTX
from collections import Counter
args = sys.argv[sys.argv.index('--') + 1:]
mod = importlib.import_module(args[0])
for nome, fn, orc, res in mod.ITENS:
    reset(); CTX['bcol'] = collection('det')
    root = fn()
    dg = bpy.context.evaluated_depsgraph_get()
    c = Counter(); tot = 0
    for o in bpy.context.scene.objects:
        if o.type == 'MESH' and not o.get('so_alto'):
            e = o.evaluated_get(dg); m = e.to_mesh()
            t = sum(len(p.vertices) - 2 for p in m.polygons)
            c[o.name.split('.')[0]] += t; tot += t
    print('TOTAL', nome, tot, ' | ', ', '.join('%s %d' % kv for kv in c.most_common(6)), flush=True)
