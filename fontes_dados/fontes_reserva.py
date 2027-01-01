#!/usr/bin/env python3
"""As duas fontes de reserva da interface (Tema.RESERVAS): os sinais e os emojis que os textos e as telas usam e a Fredoka não tem.
Procura em src/ e data/ e recorta da DejaVu Sans Bold e da Noto Color Emoji; o que já estava nas reservas continua.

Precisa de fonttools e brotli, e das duas fontes no sistema (fonts-dejavu-core, fonts-noto-color-emoji).
Uso: python3 fontes_dados/fontes_reserva.py        depois: godot --headless --import
"""
from pathlib import Path

from fontTools import subset
from fontTools.ttLib import TTFont

RAIZ = Path(__file__).resolve().parent.parent
PASTA = RAIZ / "assets/ui/fontes"
NOTO = "/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf"
DEJAVU = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
DO_JOGO = set(map(ord, "★☆✔✓🔒✿❤✂"))  # Tema.SINAIS desenha estes com o ícone do jogo


def tem(p):
    return set(TTFont(p).getBestCmap())


def recortar(origem, letras, destino, sabor=None):
    o = subset.Options()
    o.flavor = sabor
    f = subset.load_font(origem, o)
    s = subset.Subsetter(o)
    s.populate(unicodes=letras)
    s.subset(f)
    subset.save_font(f, destino, o)
    print(destino.name, len(letras), "sinais,", destino.stat().st_size // 1024, "KB")


usados = set()
for p in [*RAIZ.glob("src/**/*.gd"), *RAIZ.glob("data/**/*.json")]:
    for linha in p.read_text(encoding="utf-8").splitlines():
        usados |= {ord(c) for c in ("" if linha.lstrip().startswith("#") else linha) if ord(c) > 0x2000}
usados -= tem(PASTA / "fredoka_600.woff2") | DO_JOGO
tinha_sinais, tinha_emoji = tem(PASTA / "reserva_sinais.woff2"), tem(PASTA / "reserva_emoji.ttf")
dejavu, noto = tem(DEJAVU), tem(NOTO)
emojis = {c for c in usados if c in noto and (c >= 0x1F000 or c not in dejavu or c in tinha_emoji)} | tinha_emoji | {c for c in usados & noto if chr(c) in "✅❌❗✨✋⏰⏱⚡"}
sinais = (usados & dejavu) - emojis | tinha_sinais
print("sem desenho:", "".join(map(chr, sorted(c for c in usados - emojis - sinais if c > 0x2100))) or "nenhum")
recortar(DEJAVU, sinais, PASTA / "reserva_sinais.woff2", "woff2")
recortar(NOTO, emojis, PASTA / "reserva_emoji.ttf")
