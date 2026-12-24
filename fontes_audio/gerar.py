"""Gera todos os sons do jogo em assets/audio/.
Uso: python3 fontes_audio/gerar.py [pasta de saída] [nomes...]   (sem nomes, gera tudo; precisa de numpy, scipy, soundfile e ffmpeg)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ambientes import AMBIENTES
from efeitos import RAIZ, SONS, VOZES, original
from sintese import mestre, rng, salvar

saida = sys.argv[1] if len(sys.argv) > 1 else str(RAIZ / "assets" / "audio")
so = sys.argv[2:]
for nome, (f, variacoes, alvo, laco) in SONS.items():
    if so and nome not in so:
        continue
    for v in range(variacoes):
        arq = nome if variacoes == 1 else "%s_%d" % (nome, v + 1)
        salvar(os.path.join(saida, "sfx"), arq + ".wav", mestre(f(rng(arq), v), alvo, laco))
for nome, f in AMBIENTES.items():
    if not so or nome in so:
        salvar(os.path.join(saida, "sfx"), nome + ".ogg", f())
for nome in VOZES:
    if not so or nome in so:
        salvar(os.path.join(saida, "vozes"), nome + ".wav", mestre(original("assets/audio/vozes/%s.wav" % nome), -18))
print("sons prontos em", saida)
