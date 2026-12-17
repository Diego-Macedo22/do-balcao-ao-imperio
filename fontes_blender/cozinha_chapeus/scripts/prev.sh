#!/bin/bash
# uso: prev.sh <pasta_glb> <saida.png> nome1,nome2,...
cd /home/user/cz
for v in tres_quartos frente; do python3 scripts/render_glb.py "$1" prev "$3" $v 2>&1 | grep -c RENDER; done
python3 - "$2" "$3" <<'PY'
import sys
from PIL import Image
out, ns = sys.argv[1], sys.argv[2].split(',')
W = Image.new('RGB', (350 * len(ns), 700))
for j, v in enumerate(['tres_quartos', 'frente']):
    for i, n in enumerate(ns):
        W.paste(Image.open(f'prev/{n}_{v}.png').resize((350, 350)), (i * 350, j * 350))
W.save(out)
PY
