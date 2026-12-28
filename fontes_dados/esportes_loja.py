#!/usr/bin/env python3
"""Móveis e plantas da loja de esportes: escreve data/varejo/moveis_esportes.json e data/layouts/esportes.json.

Vaga de exposição: [x, y, z, giro] no espaço do móvel (metros, graus). O tipo do produto (esportes.py) diz em que móvel ele
entra; `arruma` diz como as unidades se espalham na vaga: um (só a amostra), fila (lado a lado em x), fundo (uma atrás da
outra), pilha, arara (cabides ao longo de x), monte.
"""
import niveis
import json
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def grade(cols, linhas, z=0.0, giro=0):
    return [[round(x, 3), round(y, 3), z, giro] for y in linhas for x in cols]


def espalhar(n, largura):
    p = largura / n
    return [-largura / 2 + p * (i + .5) for i in range(n)]


P, NIVEL = {}, {}


def movel(id_, tam, preco, caixa="g", nivel=0, **k):
    P[id_] = {"categoria": "loja", "ramos": ["esportes"], "grupo": "varejo", "movel": True, "bloqueia": True, "tamanho": tam, "preco": preco,
              "caixa": caixa, **k}
    if nivel:
        NIVEL[id_] = nivel


def expositor(id_, tam, preco, aceita, vagas, arruma, nivel=0, **k):
    ex = {"aceita": aceita, "vagas": vagas, "arruma": arruma}
    for c in ("amostra", "rende", "liquida"):
        if c in k:
            ex[c] = k.pop(c)
    movel(id_, tam, preco, nivel=nivel, script="expositor", rotulo="obj_" + id_, pontos={"ponto_uso": [0, 0, round(tam[2] / 2 + .45, 2)]}, expo=ex, **k)


# --- Exposição
expositor("parede_calcados", [2.0, 1.5, .35], 260, ["calcado"], grade(espalhar(5, 1.9), [1.18, .80, .42], .02, 65), "um", amostra=True)
expositor("painel_camisas", [2.0, 1.7, .35], 220, ["cabide"], grade(espalhar(4, 1.9), [1.62, .86], .05), "fundo", rende=.5)
expositor("arara", [1.4, 1.25, .5], 140, ["cabide"], grade(espalhar(4, 1.3), [1.12]), "arara", cor="#4A4F5C")
expositor("gondola", [1.6, 1.2, .7], 190, ["mesa"], grade(espalhar(2, 1.5), [.92, .54, .16], .19) + grade(espalhar(2, 1.5), [.92, .54, .16], -.19, 180), "fila")
expositor("expositor_ganchos", [1.4, 1.5, .3], 150, ["gancho"], grade(espalhar(4, 1.3), [1.36, .94, .52], .12), "fundo")
expositor("cesto_bolas", [1.2, 1.2, .45], 160, ["bola"], grade([0], [.86, .5, .14], .02), "fila")
expositor("mesa_dobrados", [1.3, .62, .8], 170, ["dobrado"], grade(espalhar(3, 1.2), [.62], .19) + grade(espalhar(3, 1.2), [.62], -.19), "pilha")
expositor("manequim", [.5, 1.35, .5], 180, ["cabide"], [[0, .93, 0, 0, "cima"], [0, .575, 0, 0, "baixo"]], "um", amostra=True, caixa="alta")
expositor("vitrine_vidro", [1.2, .95, .5], 280, ["vidro"], grade(espalhar(3, 1.1), [.70, .40], .02), "fila", nivel=6)
expositor("rack_halteres", [1.3, .85, .5], 210, ["peso"], grade(espalhar(4, 1.2), [.62], -.08) + grade(espalhar(4, 1.2), [.24], .06), "fila")
expositor("suporte_raquetes", [1.0, 1.4, .4], 190, ["raquete"], grade(espalhar(4, .95), [.52], .06), "fundo", nivel=7, caixa="alta")
expositor("suporte_bike", [1.5, .4, .5], 240, ["bike"], [[0, .06, 0, 90]], "um", nivel=9, amostra=True)
expositor("ilha_exposicao", [2.0, .16, 1.4], 230, ["grande"], [[-.5, .16, 0, 0], [.5, .16, 0, 0]], "um", amostra=True)
expositor("caixote_ofertas", [1.0, .7, .8], 110, ["dobrado", "gancho", "mesa", "bola"], [[-.25, .5, 0, 0], [.25, .5, 0, 0]], "monte", rende=2.0, liquida=True)

# --- Estoque, caixa e prova
movel("estante_estoque", [1.6, 1.8, .5], 160, script="estante_estoque", rotulo="obj_estante_estoque", papel="estoque", guarda=90,
      pontos={"ponto_uso": [0, 0, .7]})
movel("balcao_esportes", [2.1, .7, .8], 320, papel="balcao", interagivel=False, superficie=True,
      pontos={"ponto_pedido": [0, 0, 1.1], "ponto_cliente": [0, 0, .9]})
movel("caixa_expresso", [1.1, .95, .7], 480, nivel=6, script="caixa_expresso", rotulo="obj_caixa", papel="caixa",
      pontos={"ponto_cliente": [0, 0, .85], "ponto_uso": [0, 0, -.75]})
movel("banco_prova", [1.2, .42, .45], 130, "m", interagivel=False, papel="prova", folga_nav=.05,
      assento={"altura": .42, "lugares": [[-.3, 0], [.3, 0]]})
movel("provador", [1.1, 2.0, 1.1], 260, "alta", interagivel=False, papel="provador", pontos={"ponto_uso": [0, 0, .85]})
movel("medidor_pe", [.42, .12, .5], 90, "p", script="medidor_pe", rotulo="obj_medidor_pe", papel="medidor", pontos={"ponto_uso": [0, 0, .5]})
movel("espelho_loja", [.6, 1.5, .2], 110, "alta", interagivel=False, papel="espelho")

# --- Zona de teste (quem experimenta compra mais) e identidade
movel("mini_gol", [1.8, 1.0, .8], 350, nivel=6, interagivel=False, testa=["futebol", "torcida"], charme=8)
movel("esteira_teste", [.75, 1.15, 1.5], 620, nivel=7, interagivel=False, testa=["corrida", "academia"], charme=8)
movel("tabela_basquete", [1.2, 2.2, .7], 420, "alta", nivel=7, interagivel=False, testa=["quadra", "moda"], charme=8)
movel("placa_setor", [.8, 1.7, .3], 70, "alta", script="placa_setor", rotulo="obj_placa_setor", charme=5)
for i, (tam, preco, k) in {
    "vitrine_trofeus": ([1.0, 1.3, .4], 340, {}), "poster_atleta": ([.9, 1.2, .06], 60, {"na_parede": True, "elevar": 1.1, "bloqueia": False, "caixa": "tv"}),
    "flamulas": ([1.6, .5, .06], 45, {"na_parede": True, "elevar": 1.9, "bloqueia": False, "caixa": "tv"}),
    "tapete_quadra": ([2.4, .02, 1.6], 120, {"bloqueia": False, "caixa": "m"}),
    "placar_eletronico": ([1.4, .7, .12], 380, {"na_parede": True, "elevar": 1.8, "bloqueia": False, "caixa": "tv", "script": "placar"}),
}.items():
    cx = k.pop("caixa", "g")
    movel(i, tam, preco, cx, interagivel=False, **{**k})
    P[i]["grupo"] = "decoracao"
P["placar_eletronico"].update(interagivel=True, rotulo="obj_placar")
P["letreiro_esportes"] = {"categoria": "loja", "tamanho": [5.0, .8, .15], "cor": "#2F6FD6", "script": "letreiro", "interagivel": False, "bloqueia": False}


# --- Plantas -------------------------------------------------------------------------------------
def planta(x0, x1, z0, ordem):
    """Paredes de fora, depósito atrás da parede de z=-1.8, porta e letreiro; `ordem` são os móveis."""
    p = [{"id": "parede_fundo", "pos": [0, 0, z0 - 1.1]}, {"id": "parede_esquerda", "pos": [x0 - .1, 0, 1]}, {"id": "parede_direita", "pos": [x1 + .1, 0, 1]},
         {"id": "parede_frente_esq", "pos": [-3.6, 0, 7.1]}, {"id": "parede_frente_dir", "pos": [3.6, 0, 7.1]},
         {"id": "parede_frente_verga", "pos": [0, 2.6, 7.1]}, {"id": "letreiro_esportes", "pos": [0, 3.0, 7.25]}, {"id": "porta", "pos": [0, 0, 7.0]}]
    x = x0 + .5
    while x < x1:
        if abs(x - ordem["porta"]) < .1:
            p += [{"id": "parede_porta", "pos": [x, 0, -1.8]}]
        else:
            p.append({"id": "parede", "pos": [x, 0, -1.8]})
        x += 1
    for id_, x, z, *giro in ordem["pecas"]:
        d = {"id": id_, "pos": [x, .7 if id_ == "caixa_registradora" else 0, z]}
        if giro and giro[0]:
            d["giro"] = giro[0]
        p.append(d)
    return p


P0 = {"porta": 3.0, "pecas": [
    ("balcao_esportes", 3.3, 2.7, -90), ("caixa_registradora", 3.3, 3.1, -90),
    ("parede_calcados", -3.4, -1.5), ("parede_calcados", -1.3, -1.5), ("painel_camisas", .9, -1.5),
    ("banco_prova", -3.0, .55, 180), ("medidor_pe", -1.7, .5), ("bancada_servico", 1.6, .4),
    ("painel_camisas", -4.3, 2.0, 90), ("expositor_ganchos", -4.33, 3.9, 90), ("arara", -4.15, 5.6, 90),
    ("gondola", -1.7, 2.6), ("mesa_dobrados", -1.7, 4.7), ("cesto_bolas", 4.2, .3, -90),
    ("provador", 3.9, 5.2, -90), ("manequim", 2.1, 6.3), ("manequim", -2.1, 6.3),
    ("estante_estoque", -3.6, -3.7), ("estante_estoque", -1.9, -3.7), ("estante_estoque", -.2, -3.7),
    ("mesa_computador", 1.7, -3.65), ("suporte_vassoura", 4.2, -2.15)]}
P1 = {"porta": 4.0, "pecas": [
    ("balcao_esportes", 4.3, 2.9, -90), ("caixa_registradora", 4.3, 3.3, -90),
    ("parede_calcados", -4.4, -1.5), ("parede_calcados", -2.3, -1.5), ("painel_camisas", -.1, -1.5), ("painel_camisas", 2.0, -1.5),
    ("banco_prova", -4.0, .55, 180), ("banco_prova", -2.4, .55, 180), ("medidor_pe", -1.2, .5), ("bancada_servico", 1.8, .5),
    ("painel_camisas", -5.3, 2.2, 90), ("expositor_ganchos", -5.33, 4.1, 90), ("expositor_ganchos", -5.33, 5.7, 90),
    ("arara", -2.9, 6.1), ("gondola", -2.6, 2.7), ("gondola", -.2, 2.7), ("mesa_dobrados", -2.6, 4.6), ("cesto_bolas", 5.2, .1, -90),
    ("rack_halteres", .1, 5.4, 180), ("provador", 4.9, 5.1, -90), ("provador", 4.9, 6.35, -90), ("manequim", 2.0, 6.3), ("manequim", 2.9, 6.3), ("espelho_loja", 3.6, 5.0, -90),
    ("estante_estoque", -4.6, -4.7), ("estante_estoque", -2.9, -4.7), ("estante_estoque", -1.2, -4.7), ("estante_estoque", .5, -4.7),
    ("mesa_computador", 2.4, -4.65), ("suporte_vassoura", 5.2, -2.15)]}
P2 = {"porta": 6.0, "pecas": [
    ("balcao_esportes", 6.2, 2.4, -90), ("caixa_registradora", 6.2, 2.8, -90), ("caixa_expresso", 6.2, 4.6, -90),
    ("parede_calcados", -6.4, -1.5), ("parede_calcados", -4.3, -1.5), ("parede_calcados", -2.2, -1.5),
    ("painel_camisas", .0, -1.5), ("painel_camisas", 2.1, -1.5), ("painel_camisas", 4.2, -1.5),
    ("banco_prova", -5.9, .6, 180), ("banco_prova", -4.2, .6, 180), ("banco_prova", -2.5, .6, 180), ("medidor_pe", -1.2, .5), ("bancada_servico", .5, .5),
    ("painel_camisas", -7.3, 2.2, 90), ("expositor_ganchos", -7.33, 4.1, 90), ("expositor_ganchos", -7.33, 5.7, 90),
    ("gondola", -4.8, 2.8), ("gondola", -2.4, 2.8), ("gondola", 0, 2.8), ("mesa_dobrados", -4.8, 4.7), ("mesa_dobrados", -2.4, 4.7),
    ("arara", .1, 4.6), ("arara", 2.4, 1.4), ("cesto_bolas", 7.2, -.2, -90), ("rack_halteres", 2.4, 3.0),
    ("ilha_exposicao", -4.6, 6.2), ("caixote_ofertas", 2.3, 4.6), ("vitrine_vidro", 4.4, .6, 180),
    ("provador", 6.9, 6.35, -90), ("provador", 5.7, 6.35, 180), ("espelho_loja", 4.7, 6.8, 180), ("manequim", 1.9, 6.3), ("manequim", 2.8, 6.3), ("manequim", -2.1, 6.3),
    ("estante_estoque", -6.6, -5.7), ("estante_estoque", -4.9, -5.7), ("estante_estoque", -3.2, -5.7), ("estante_estoque", -1.5, -5.7), ("estante_estoque", .2, -5.7), ("estante_estoque", 1.9, -5.7),
    ("mesa_computador", 4.0, -5.65), ("suporte_vassoura", 7.2, -2.15)]}
LOTES = [([-4.5, 4.5], [-4, 7]), ([-5.5, 5.5], [-5, 7]), ([-7.5, 7.5], [-6, 7])]
plantas = [planta(x[0], x[1], z[0], o) for (x, z), o in zip(LOTES, (P0, P1, P2))]
layout = {
    "_doc": "Loja de esportes (fontes_dados/esportes_loja.py). plantas: a loja já montada em cada tamanho; as filiais grandes nascem com a delas.",
    "lote": {"x": LOTES[0][0], "z": LOTES[0][1]}, "rua": {"x": [-10.0, 10.0], "z": [7.2, 13.0], "nascer": [0, 0, 11.0]},
    "pintura": "esportes", "piso": "esportes", "versao": 1, "pecas": plantas[0],
    "ampliacoes": [{"lote": {"x": x, "z": z}, **e} for (x, z), e in zip(LOTES, niveis.ampliacoes("esportes", [{}, {"preco": 2200}, {"preco": 4800}]))],
    "plantas": plantas,
}


def linhas(d, recuo):
    return ",\n".join("%s%s: %s" % (recuo, json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in d.items())


if __name__ == "__main__":
    with open(os.path.join(RAIZ, "data", "varejo", "moveis_esportes.json"), "w", encoding="utf-8") as f:
        f.write('{\n  "_doc": "Gerado por fontes_dados/esportes_loja.py. Entra no catálogo de móveis (data/construcao.json) quando o jogo carrega.",\n')
        f.write('  "pecas": {\n%s\n  },\n  "niveis": %s\n}\n' % (linhas(P, "    "), json.dumps(niveis.moveis("esportes", NIVEL))))
    with open(os.path.join(RAIZ, "data", "layouts", "esportes.json"), "w", encoding="utf-8") as f:
        f.write("{\n%s\n}\n" % linhas(layout, "  "))
    print(len(P), "móveis;", [len(p) for p in plantas], "peças por planta")
