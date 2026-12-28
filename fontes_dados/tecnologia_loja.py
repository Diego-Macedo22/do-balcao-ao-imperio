#!/usr/bin/env python3
"""Móveis e plantas da loja de tecnologia: escreve data/varejo/moveis_tecnologia.json e data/layouts/tecnologia.json.

As regras de vaga e de `arruma` são as de esportes_loja.py. `compartilha`: móveis de outro ramo que esta loja também usa.
Em cada planta sobra um canto de 2,5 × 1,5 m do lado da porta do depósito, onde fica a bancada de assistência técnica.
"""
import niveis
import json
import os

import esportes_loja as base
from esportes_loja import LOTES, RAIZ, espalhar, grade, linhas

base.P, base.NIVEL = {}, {}  # movel() e expositor() escrevem aqui
P, NIVEL = base.P, base.NIVEL
movel, expositor = base.movel, base.expositor

COMPARTILHA = ["gondola", "vitrine_vidro", "ilha_exposicao", "caixote_ofertas", "estante_estoque", "caixa_expresso", "placa_setor"]

# --- Exposição
expositor("mesa_demonstracao", [1.9, 1.05, .7], 290, ["tela", "console"], [[-.6, .62, .04, 0], [.6, .62, .04, 0]], "um", amostra=True)
expositor("parede_telas", [2.0, 1.6, .4], 360, ["tela"], grade(espalhar(3, 1.95), [1.02, .42], .03), "um", nivel=5, amostra=True)
expositor("mostrador_celulares", [1.3, .95, .55], 300, ["vidro"], grade(espalhar(4, 1.2), [.62], .02) + grade(espalhar(4, 1.2), [.36], .04), "fila")
expositor("painel_acessorios", [1.4, 1.5, .3], 150, ["gancho"], grade(espalhar(5, 1.34), [1.38, .98, .58], .12), "fundo")
expositor("estante_jogos", [1.5, 1.5, .35], 190, ["jogo"], grade(espalhar(5, 1.42), [1.06, .72, .38, .06], .04), "fundo")
expositor("prateleira_caixas", [1.7, 1.5, .4], 180, ["mesa"], grade(espalhar(3, 1.62), [.98, .52, .08], .03), "fila")
expositor("totem_console", [1.0, 1.45, .5], 340, ["console"], [[0, .62, .06, 0]], "um", amostra=True, testa=["consoles", "games"], charme=6)

# --- Caixa, teste e identidade
movel("balcao_tecnologia", [2.1, .7, .8], 320, papel="balcao", interagivel=False, superficie=True,
      pontos={"ponto_pedido": [0, 0, 1.1], "ponto_cliente": [0, 0, .9]})
movel("mesa_gamer", [1.6, 1.1, .8], 480, nivel=5, interagivel=False, testa=["perifericos", "computadores", "monitores", "games"], charme=8)
movel("fliperama", [.7, 1.6, .8], 520, "alta", nivel=5, interagivel=False, testa=["games", "consoles"], charme=10)
for i, (tam, preco, k) in {
    "robo_lata": ([.6, 1.2, .5], 260, {"charme": 8}),
    "poster_jogo": ([.9, 1.2, .06], 60, {"na_parede": True, "elevar": 1.1, "bloqueia": False, "caixa": "tv"}),
    "neon_raio": ([1.2, .6, .08], 140, {"na_parede": True, "elevar": 1.8, "bloqueia": False, "caixa": "tv", "charme": 6}),
    "tapete_pixel": ([2.4, .02, 1.6], 110, {"bloqueia": False, "caixa": "m"}),
}.items():
    movel(i, tam, preco, k.pop("caixa", "g"), interagivel=False, **k)
    P[i]["grupo"] = "decoracao"
P["letreiro_tecnologia"] = {"categoria": "loja", "tamanho": [5.0, .8, .15], "cor": "#5B3FD0", "script": "letreiro", "interagivel": False, "bloqueia": False}
for p in P.values():
    if "ramos" in p:
        p["ramos"] = ["tecnologia"]

# --- Plantas
P0 = {"porta": 3.0, "pecas": [
    ("balcao_tecnologia", 3.3, 2.7, -90), ("caixa_registradora", 3.3, 3.1, -90),
    ("estante_jogos", -3.7, -1.5), ("estante_jogos", -2.1, -1.5), ("totem_console", -.75, -1.4),
    ("mostrador_celulares", -4.15, 1.6, 90), ("painel_acessorios", -4.33, 3.6, 90), ("painel_acessorios", -4.33, 5.3, 90),
    ("mesa_demonstracao", -1.5, 1.9), ("prateleira_caixas", -1.5, 4.35), ("prateleira_caixas", -1.5, 3.93, 180),
    ("fliperama", 4.05, 5.6, -90), ("robo_lata", 2.1, 6.3), ("placa_setor", -2.2, 6.4),
    ("estante_estoque", -3.6, -3.7), ("estante_estoque", -1.9, -3.7), ("estante_estoque", -.2, -3.7),
    ("bancada_servico", 1.15, -1.2),
    ("mesa_computador", 1.7, -3.65), ("suporte_vassoura", 4.2, -2.15),
    ("neon_raio", 4.44, 2.8, -90), ("poster_jogo", 4.45, .6, -90)]}
P1 = {"porta": 4.0, "pecas": [
    ("balcao_tecnologia", 4.3, 2.9, -90), ("caixa_registradora", 4.3, 3.3, -90),
    ("estante_jogos", -4.7, -1.5), ("estante_jogos", -3.1, -1.5), ("totem_console", -1.7, -1.4), ("totem_console", -.5, -1.4),
    ("parede_telas", -5.28, 1.4, 90), ("painel_acessorios", -5.33, 3.6, 90), ("painel_acessorios", -5.33, 5.3, 90),
    ("mesa_demonstracao", -2.7, 1.9), ("mesa_demonstracao", .1, 1.9),
    ("gondola", -2.7, 4.3), ("prateleira_caixas", .1, 4.5), ("prateleira_caixas", .1, 4.08, 180), ("mostrador_celulares", 1.95, 4.3, 90),
    ("mesa_gamer", 4.9, 5.4, -90), ("fliperama", 2.5, 6.3, 180), ("robo_lata", -1.9, 6.4), ("placa_setor", -3.0, 6.4),
    ("estante_estoque", -4.6, -4.7), ("estante_estoque", -2.9, -4.7), ("estante_estoque", -1.2, -4.7), ("estante_estoque", .5, -4.7),
    ("bancada_servico", 2.15, -1.2),
    ("mesa_computador", 2.4, -4.65), ("suporte_vassoura", 5.2, -2.15),
    ("neon_raio", 5.44, 3.0, -90), ("poster_jogo", 5.45, .8, -90)]}
P2 = {"porta": 6.0, "pecas": [
    ("balcao_tecnologia", 6.2, 2.4, -90), ("caixa_registradora", 6.2, 2.8, -90), ("caixa_expresso", 6.2, 4.6, -90),
    ("estante_jogos", -6.7, -1.5), ("estante_jogos", -5.1, -1.5), ("estante_jogos", -3.5, -1.5), ("totem_console", -2.1, -1.4), ("totem_console", -.9, -1.4), ("parede_telas", .9, -1.48),
    ("parede_telas", -7.28, 1.4, 90), ("painel_acessorios", -7.33, 3.6, 90), ("painel_acessorios", -7.33, 5.3, 90),
    ("mesa_demonstracao", -4.6, 1.7), ("mesa_demonstracao", -1.9, 1.7), ("mesa_demonstracao", .8, 1.7),
    ("gondola", -4.6, 4.0), ("prateleira_caixas", -1.9, 4.2), ("prateleira_caixas", -1.9, 3.78, 180), ("gondola", .8, 4.0),
    ("mostrador_celulares", 2.9, 1.6, -90), ("mostrador_celulares", 2.9, 3.7, -90),
    ("ilha_exposicao", -4.7, 6.1), ("ilha_exposicao", 2.7, 6.1), ("caixote_ofertas", -2.6, 6.2),
    ("mesa_gamer", 6.9, 6.2, -90), ("fliperama", 4.7, 6.3, 180), ("robo_lata", -1.6, 6.4), ("placa_setor", -6.4, 6.5),
    ("estante_estoque", -6.6, -5.7), ("estante_estoque", -4.9, -5.7), ("estante_estoque", -3.2, -5.7), ("estante_estoque", -1.5, -5.7), ("estante_estoque", .2, -5.7), ("estante_estoque", 1.9, -5.7),
    ("bancada_servico", 4.15, -1.2),
    ("mesa_computador", 4.0, -5.65), ("suporte_vassoura", 7.2, -2.15),
    ("neon_raio", 7.44, 2.6, -90), ("poster_jogo", 7.45, .4, -90)]}


def planta(lote, ordem):
    pecas = base.planta(lote[0][0], lote[0][1], lote[1][0], ordem)
    for p in pecas:
        if p["id"] == "letreiro_esportes":
            p["id"] = "letreiro_tecnologia"
    return pecas


plantas = [planta(lote, o) for lote, o in zip(LOTES, (P0, P1, P2))]
layout = {
    "_doc": "Loja de tecnologia (fontes_dados/tecnologia_loja.py). plantas: a loja já montada em cada tamanho; as filiais grandes nascem com a delas.",
    "lote": {"x": LOTES[0][0], "z": LOTES[0][1]}, "rua": {"x": [-10.0, 10.0], "z": [7.2, 13.0], "nascer": [0, 0, 11.0]},
    "pintura": "tecnologia", "piso": "tecnologia", "versao": 1, "pecas": plantas[0],
    "ampliacoes": [{"lote": {"x": x, "z": z}, **e} for (x, z), e in zip(LOTES, niveis.ampliacoes("tecnologia", [{}, {"preco": 2200}, {"preco": 4800}]))],
    "plantas": plantas,
}

if __name__ == "__main__":
    with open(os.path.join(RAIZ, "data", "varejo", "moveis_tecnologia.json"), "w", encoding="utf-8") as f:
        f.write('{\n  "_doc": "Gerado por fontes_dados/tecnologia_loja.py. compartilha: móveis de outro ramo que esta loja também usa.",\n')
        f.write('  "pecas": {\n%s\n  },\n  "niveis": %s,\n  "compartilha": %s\n}\n' % (linhas(P, "    "), json.dumps(niveis.moveis("tecnologia", NIVEL)), json.dumps(COMPARTILHA)))
    with open(os.path.join(RAIZ, "data", "layouts", "tecnologia.json"), "w", encoding="utf-8") as f:
        f.write("{\n%s\n}\n" % linhas(layout, "  "))
    print(len(P), "móveis;", [len(p) for p in plantas], "peças por planta")
