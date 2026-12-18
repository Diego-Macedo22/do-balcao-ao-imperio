#!/bin/bash
cd /home/user/w
for v in tres_quartos frente; do python3 scripts/render_glb.py "$1" prev "$3" $v 2>&1 | grep -c RENDER; done
python3 - "$2" "$3" <<'PY'
import sys
from PIL import Image
out, ns = sys.argv[1], sys.argv[2].split(',')
W = Image.new('RGB', (450 * len(ns), 900))
for j, v in enumerate(['tres_quartos', 'frente']):
    for i, n in enumerate(ns):
        W.paste(Image.open(f'prev/{n}_{v}.png').resize((450, 450)), (i * 450, j * 450))
W.save(out)
PY
