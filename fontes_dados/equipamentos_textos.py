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
eq_aspirador|Aspirador|Vacuum cleaner|Aspiradora
eqd_aspirador|Liga e passa por cima: puxa a sujeira seca. Não tira mancha|Switch it on and walk over dry dirt. Won't remove stains|Se enciende y se pasa por encima: aspira lo seco. No quita manchas
asp_ligar|Ligar o aspirador|Turn the vacuum on|Encender la aspiradora
asp_desligar|Desligar o aspirador|Turn the vacuum off|Apagar la aspiradora
asp_cheio|Aspirador cheio: esvazie na lixeira|Vacuum full: empty it in the trash bin|Aspiradora llena: vacíala en la basura
asp_encheu|O copo do aspirador encheu. Esvazie na lixeira.|The vacuum cup is full. Empty it in the trash bin.|El depósito de la aspiradora se llenó. Vacíalo en la basura.
asp_esvaziar|Esvaziar o aspirador ({n}/{t})|Empty the vacuum ({n}/{t})|Vaciar la aspiradora ({n}/{t})
asp_nao_tira|!Aspirador não tira mancha: use o esfregão|!The vacuum can't remove stains: use the mop|!La aspiradora no quita manchas: usa el trapeador
"""
for i, l in enumerate(("ptbr", "en", "es")):
    d = {p[0]: p[i + 1] for p in (x.split("|") for x in LINHAS.strip().split("\n"))}
    (Path(__file__).resolve().parent.parent / "data" / "textos" / ("equipamentos_%s.json" % l)).write_text(json.dumps(d, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
print(len(d), "textos")
