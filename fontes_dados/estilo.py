#!/usr/bin/env python3
"""Junta acervo + pedidos do provador: data/estilo/{pecas,cosplay,moda}.json e data/textos/estilo*_<idioma>.json.
Rodar: python3 fontes_dados/estilo.py   (confere também se toda pista tem peça que a cumpre)"""
import json, runpy, sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
pecas = runpy.run_path(str(Path(__file__).parent / "estilo_pecas.py"), run_name="__main__")
from estilo_cosplay import COSPLAY
from estilo_moda import MODA, GENTE

RAIZ = Path(__file__).resolve().parent.parent
PECAS, COLS = pecas["PECAS"], pecas["COLECOES"]
# nome próprio da peça, pras pistas que só ela cumpre de verdade
SO_DELA = {"cb_coelho": "coelho", "cb_lobo": "lobo", "cb_gatinho": "gato", "dt_medalhao": "medalhao", "dt_coracao": "coracao", "mo_sacola": "sacola", "cb_palitos": "palitos",
    "tr_smoking": "smoking", "tr_macacao": "jardineira", "pe_mocassim": "mocassim", "tr_cardiga": "cardiga"}
for i, e in SO_DELA.items():
    PECAS[i]["e"] = list(PECAS[i]["e"]) + [e]
TXT = {"ptbr": {}, "en": {}, "es": {}}
erros = []


def cumpre(m, lugar_peca):
    d = lugar_peca
    return (("onde" not in m or d["lugar"] in m["onde"]) and ("e" not in m or set(m["e"]) & set(d["e"]))
            and ("tema" not in m or any(d["temas"].get(t, 0) >= 2 for t in m["tema"])))


def sai(nome, banco, campos, prefixo, ramo):
    todos = {t for p in PECAS.values() for t in p["temas"]}
    tipos = {t for p in PECAS.values() for t in p["e"]} | {t for p in PECAS.values() for t in p.get("sil", [])}
    dados = {}
    for id, (d, pt, en, es) in banco.items():
        for t in list(d["quer"]) + d.get("foge", []):
            if t not in todos: erros.append(f"{id}: tema {t}")
        for jeito in [d] + d.get("alt", []):
            for m in jeito["marcas"]:
                for e in m.get("e", []):
                    if e not in tipos: erros.append(f"{id}: tipo {e}")
                if not any(cumpre(m, p) for p in PECAS.values() if ramo in p["ramo"]):
                    erros.append(f"{id}: nenhuma peça cumpre {m}")
        dados[id] = d
        for l, t in zip(("ptbr", "en", "es"), (pt, en, es)):
            for c, v in zip(campos, t):
                TXT[l][f"{prefixo}{id}_{c}"] = v
    return dados


cos = sai("cosplay", COSPLAY, ("fala", "dica", "quem", "obra", "dica_alt"), "cos_", "c")
mod = sai("moda", MODA, ("fala", "dica", "nome", "dica_alt"), "mod_", "m")
gente = {}
for id, (g, nome, *frases) in GENTE.items():
    gente[id] = g
    for l, f in zip(("ptbr", "en", "es"), frases):
        TXT[l][f"mod_gente_{id}"] = nome if l == "ptbr" else nome.replace("Dona Dalva", "Mrs. Dalva" if l == "en" else "Doña Dalva").replace("Seu Tonho", "Mr. Tonho" if l == "en" else "Don Tonho")
        TXT[l][f"mod_gente_{id}_frase"] = f


def grava(p, d):
    (RAIZ / p).write_text("{\n" + ",\n".join(f"{json.dumps(k)}: {json.dumps(v, ensure_ascii=False)}" for k, v in d.items()) + "\n}\n")


# o "e" das marcas também olha a silhueta (longa, larga, volumosa, justa, solta): ela entra no `e` da peça
j = json.loads((RAIZ / "data/estilo/pecas.json").read_text())
for i, p in j["pecas"].items():
    p["e"] = list(dict.fromkeys(p["e"] + [s for s in p.get("sil", [])] + ([SO_DELA[i]] if i in SO_DELA else [])))
(RAIZ / "data/estilo/pecas.json").write_text('{\n"_doc": "Gerado por fontes_dados/estilo.py",\n"colecoes": ' + json.dumps(j["colecoes"], ensure_ascii=False)
    + ',\n"pecas": {\n' + ",\n".join(f"{json.dumps(k)}: {json.dumps(v, ensure_ascii=False)}" for k, v in j["pecas"].items()) + "\n}}\n")
grava("data/estilo/cosplay.json", cos)
grava("data/estilo/moda.json", mod)
grava("data/estilo/gente.json", gente)
for l, t in TXT.items():
    (RAIZ / f"data/textos/estilo_pedidos_{l}.json").write_text(json.dumps(t, ensure_ascii=False, indent=0) + "\n")

print(len(cos), "cosplays", len(mod), "ocasiões", len(gente), "fregueses")
for nome, b, ramo in (("cosplay", cos, "c"), ("moda", mod, "m")):
    print(nome, "raridade", Counter(d["rar"] for d in b.values()), "dificuldade", Counter(d["dif"] for d in b.values()), "tribos", Counter(d["tribo"] for d in b.values()))
    tem = {c for c, v in COLS.items() if v[0] == ramo and v[2] == 0}
    for c in [None] + [c for c, v in COLS.items() if v[0] == ramo and v[2] > 0]:
        if c: tem.add(c)
        meu = [p for p in j["pecas"].values() if set(p["colecao"]) & tem]
        da = sum(any(sum(any(cumpre(m, p) for p in meu) for m in x["marcas"]) >= len(x["marcas"]) - 0 for x in [d] + d.get("alt", [])) for d in b.values())
        print("   com", len(tem), "coleções:", da, "pedidos com todas as pistas possíveis,", len(meu), "peças")
if erros:
    print("\n".join(erros)); sys.exit(1)
