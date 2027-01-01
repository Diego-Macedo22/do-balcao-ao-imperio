#!/usr/bin/env python3
"""Textos das bandejas de andares, do aspirador e das melhorias das motos -> data/textos/equipamentos_*.json.
Uso: python3 fontes_dados/equipamentos_textos.py. Nível, preço e efeito de cada um: data/progressao.json (equipamentos)."""
import json
from pathlib import Path

LINHAS = """
eq_bandeja_dupla|Bandeja dupla|Two-tier tray|Bandeja doble
eqd_bandeja_dupla|Leva até 6 itens. O garçom serve dois pedidos por viagem|Carries up to 6 items. The waiter serves two orders per trip|Lleva hasta 6 cosas. El mesero sirve dos pedidos por viaje
eq_bandeja_tripla|Bandeja tripla|Three-tier tray|Bandeja triple
eqd_bandeja_tripla|Leva até 9 itens. O garçom serve três pedidos por viagem|Carries up to 9 items. The waiter serves three orders per trip|Lleva hasta 9 cosas. El mesero sirve tres pedidos por viaje
"""
for i, l in enumerate(("ptbr", "en", "es")):
    d = {p[0]: p[i + 1] for p in (x.split("|") for x in LINHAS.strip().split("\n"))}
    (Path(__file__).resolve().parent.parent / "data" / "textos" / ("equipamentos_%s.json" % l)).write_text(json.dumps(d, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(d), "textos")
