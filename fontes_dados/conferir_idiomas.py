#!/usr/bin/env python3
"""Confere as traduções contra o português (a referência). Sai com 1 se algo está errado.

Uso: python3 fontes_dados/conferir_idiomas.py [en|es ...] [--longos]

- textos_<id>.json: as mesmas chaves do textos_ptbr.json, os mesmos {marcadores}, o "!" que marca ação
  indisponível e as mesmas quebras de linha;
- conteudo_<id>.json: as mesmas chaves do conteúdo em português (falas, acabamentos, ruas);
- sobras de português no meio da tradução.
--longos também lista os textos que cresceram demais (candidatos a não caber num botão).
"""
import json, re, sys
from pathlib import Path

DATA = Path(__file__).resolve().parent.parent / "data"
MARCA = re.compile(r"\{[a-z_0-9]+\}")
# palavras que só existem em português (em cada idioma, o que não pode sobrar)
SOBRA = {
    "en": re.compile(r"\b(não|você|já|pra|pro|uma|com|sem|dos|das|está|são|então|também|cliente|dia|loja|preço|dinheiro|móveis|cozinha|pedido)\b", re.I),
    "es": re.compile(r"\b(não|você|já|pra|pro|uma|com|sem|dos dias|das|são|então|também|loja|preço|dinheiro|móveis|cozinha|lanche|ainda|muito|você)\b|[ãõ]|ç", re.I),
}


def ler(p):
    def sem_repetir(pares):
        d = {}
        for k, v in pares:
            if k in d:
                print(f"{p}: chave repetida {k}")
            d[k] = v
        return d
    return json.loads(Path(p).read_text(encoding="utf-8"), object_pairs_hook=sem_repetir)


def textos(idioma):
    """Os textos do idioma: o arquivo principal e os dos módulos (data/textos/<modulo>_<idioma>.json)."""
    d = ler(DATA / f"textos_{idioma}.json")
    for p in sorted((DATA / "textos").glob(f"*_{idioma}.json")):
        for k, v in ler(p).items():
            if k in d:
                print(f"{p}: chave repetida {k}")
            d[k] = v
    return d


def conteudo_pt():
    """O que tem texto fora do textos_ptbr.json, no formato dos conteudo_<id>.json."""
    cli = ler(DATA / "clientes.json")
    aca = ler(DATA / "acabamentos.json")
    return {
        "clientes": {k: v for k, v in cli.items() if k.startswith("falas_")},
        "clientes_fixos": {f["id"]: {"modificacao_fixa": f["modificacao_fixa"], "falas": f["falas"]}
                           for f in ler(DATA / "clientes_fixos.json")["fixos"]},
        "familias": {k: {a: b["nome"] for a, b in v.items() if isinstance(b, dict)} if "nome" not in v else v["nome"]
                     for k, v in aca["familias"].items()},
        "componentes": {k: v["nome"] for k, v in aca["componentes"].items() if isinstance(v, dict) and "nome" in v},
        "ruas": ler(DATA / "config.json")["delivery"]["ruas"],
    }


def folhas(o, p=""):
    if isinstance(o, dict):
        for k, v in o.items():
            yield from folhas(v, f"{p}/{k}")
    elif isinstance(o, list):
        for i, v in enumerate(o):
            yield from folhas(v, f"{p}/{i}")
    else:
        yield p, o


def comparar(nome, idioma, pt, tr, longos):
    erros = 0
    def ruim(msg):
        nonlocal erros
        erros += 1
        print(f"{nome}: {msg}")
    for k in pt:
        if k not in tr:
            ruim(f"FALTA {k}")
    for k in tr:
        if k not in pt:
            ruim(f"SOBRA {k}")
    for k, v in pt.items():
        t = tr.get(k)
        if t is None:
            continue
        if not isinstance(t, str) or (v.strip() and not t.strip()):
            ruim(f"VAZIO {k}")
            continue
        if sorted(set(MARCA.findall(v))) != sorted(set(MARCA.findall(t))):
            ruim(f"MARCADOR {k}: {v!r} -> {t!r}")
        if v.startswith("!") != t.startswith("!"):
            ruim(f"'!' {k}: {t!r}")
        if v.count("\n") != t.count("\n"):
            ruim(f"LINHAS {k}")
        if (v[:1] == " ") != (t[:1] == " ") or (v[-1:] == " ") != (t[-1:] == " "):
            ruim(f"ESPAÇO {k}: {t!r}")
        if SOBRA[idioma].search(MARCA.sub("", t)):
            print(f"{nome}: (olhar) português? {k}: {t!r}")
        if longos and len(v) >= 4 and len(t) > max(len(v) * 1.35, len(v) + 4):
            print(f"{nome}: (longo) {k}: {len(v)}->{len(t)} {v!r} -> {t!r}")
    return erros


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")] or ["en", "es"]
    longos = "--longos" in sys.argv
    pt = textos("ptbr")
    cpt = dict(folhas(conteudo_pt()))
    erros = 0
    for i in args:
        erros += comparar(f"textos_{i}", i, pt, textos(i), longos)
        erros += comparar(f"conteudo_{i}", i, cpt, dict(folhas(ler(DATA / f"conteudo_{i}.json"))), longos)
    print("idiomas: tudo certo" if erros == 0 else f"idiomas: {erros} erro(s)")
    return 1 if erros else 0


if __name__ == "__main__":
    sys.exit(main())
