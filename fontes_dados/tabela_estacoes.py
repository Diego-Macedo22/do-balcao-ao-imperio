#!/usr/bin/env python3
"""Escreve a tabela de estações dentro do ESTACOES.md (entre as marcas), a partir dos dados do jogo."""
import json, glob, pathlib
R = pathlib.Path(__file__).resolve().parent.parent
T = {}
for f in glob.glob(str(R / "data/textos*ptbr.json")) + glob.glob(str(R / "data/textos/*ptbr.json")):
    T.update({k: v for k, v in json.load(open(f)).items() if isinstance(v, str)})
MOV = json.load(open(R / "data/progressao.json"))["moveis"]
CAT = json.load(open(R / "data/construcao.json"))["pecas"]
EST = json.load(open(R / "data/estacoes.json"))
CAT.update(EST.get("pecas", {})); NIV = {**MOV, **{k: v for k, v in EST.get("niveis", {}).items() if not isinstance(v, dict)}}
sai = ["| Ramo | Estação | Abre no nível | Preço | Serviços que ela traz |", "|---|---|---|---|---|"]
total = 0
for ramo in [r for r in ("tecnologia", "esportes", "roupas", "geek", "salao") if (R / f"data/servicos/{r}.json").exists()]:
    d = json.load(open(R / f"data/servicos/{ramo}.json"))
    d = d.get("servicos", d)
    d = d if isinstance(d, dict) else {x["id"]: x for x in d}
    por = {}
    for k, v in d.items():
        if isinstance(v, dict) and v.get("estacao"):
            por.setdefault(v["estacao"], []).append(k)
    for e in sorted(por, key=lambda x: (NIV.get(x) or 0, x)):
        nome = lambda k: next((T[p + k] for p in ("servico_", "sv_", "of_", "serv_") if p + k in T), k)
        total += len(por[e])
        sai.append(f"| {T.get('ramo_' + ramo, ramo)} | {T.get('peca_' + e, e)} | {NIV.get(e, 1)} | R$ {CAT.get(e, {}).get('preco', '?')} | {'; '.join(nome(k) for k in por[e])} |")
p = R / "ESTACOES.md"; s = p.read_text(encoding="utf-8")
a, b = "<!-- tabela -->", "<!-- fim da tabela -->"
p.write_text(s[:s.index(a) + len(a)] + "\n" + "\n".join(sai) + "\n" + s[s.index(b):], encoding="utf-8"); print(total, "serviços em", len(sai) - 2, "estações")
