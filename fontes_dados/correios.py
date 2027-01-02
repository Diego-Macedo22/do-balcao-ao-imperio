#!/usr/bin/env python3
"""Dados da empresa de correios: data/correios.json (regras do serviço, móveis e a papelaria, que usa o motor de varejo) e
data/layouts/correios.json (a agência montada nos três tamanhos). Uso: python3 fontes_dados/correios.py"""
import niveis
import json
from pathlib import Path

DATA = Path(__file__).resolve().parent.parent / "data"


def linhas(d, n=0, fundo=2):
    """JSON legível: dicionários de fora em várias linhas, os de dentro numa linha só."""
    if isinstance(d, dict) and n < fundo and d:
        t = "  " * (n + 1)
        return "{\n" + ",\n".join("%s%s: %s" % (t, json.dumps(k, ensure_ascii=False), linhas(v, n + 1, fundo)) for k, v in d.items()) + "\n" + "  " * n + "}"
    if isinstance(d, list) and n < fundo and d and isinstance(d[0], dict):
        t = "  " * (n + 1)
        return "[\n" + ",\n".join(t + json.dumps(x, ensure_ascii=False) for x in d) + "\n" + "  " * n + "]"
    return json.dumps(d, ensure_ascii=False)


def tipo(onde, cat, cap):
    return {"onde": onde, "categoria": cat, "grade": "unico", "vol": 1, "cap": cap}


def prod(nome, tipo, marca, setor, nivel, qual, custo, preco, cores, tags, peso, lote):
    return {"nome": nome, "tipo": tipo, "marca": marca, "setor": setor, "nivel": nivel, "qual": qual, "custo": custo, "preco": preco,
            "cores": cores, "tags": tags, "publico": "adulto", "peso": peso, "lote": lote}


PAPELAO = ["#C99A63", "#E8D3A4"]
varejo = {
    "inicial": {"setores": ["embalagens", "papelaria"], "verba": 900, "vitrine": []},
    "grades": {"unico": {"U": 1}},
    "marcas": {"tatu": {"nome": "Cartonagem Tatu-Bola", "cor": "#B98A55"}, "goma": {"nome": "Goma & Grafite", "cor": "#3D7EA6"},
               "ligeiro": {"nome": "Pombo Ligeiro", "cor": "#159A8C"}, "laco": {"nome": "Laço Frouxo", "cor": "#D9698A"}},
    "setores": {"embalagens": {"nivel": 6, "preco": 0, "cor": "#B98A55"}, "papelaria": {"nivel": 6, "preco": 0, "cor": "#3D7EA6"},
                "cartoes": {"nivel": 6, "preco": 260, "cor": "#159A8C"}, "presentes": {"nivel": 7, "preco": 420, "cor": "#D9698A"}},
    "tipos": {"caixa_envio_p": tipo("mesa", "embalagem", 4), "caixa_envio_m": tipo("mesa", "embalagem", 3), "caixa_envio_g": tipo("mesa", "embalagem", 2),
              "rolo_bolha": tipo("mesa", "embalagem", 4), "rolo_fita": tipo("mesa", "embalagem", 6), "lata_barbante": tipo("mesa", "embalagem", 5),
              "rolo_presente": tipo("mesa", "presente", 6), "bloco_envelopes": tipo("gancho", "papel", 6), "cartao_postal": tipo("gancho", "papel", 8),
              "cartela_selos": tipo("gancho", "papel", 8), "caneta_pombo": tipo("gancho", "papel", 7)},
    "produtos": {
        "caixa_p": prod("Caixa de envio P", "caixa_envio_p", "tatu", "embalagens", 6, 1, 2.2, 5.5, [PAPELAO], ["resistente"], 5, 10),
        "caixa_m": prod("Caixa de envio M", "caixa_envio_m", "tatu", "embalagens", 6, 1, 3.4, 8, [PAPELAO], ["resistente"], 5, 10),
        "caixa_g": prod("Caixa de envio G", "caixa_envio_g", "tatu", "embalagens", 6, 1, 5.2, 12, [PAPELAO], ["resistente"], 4, 8),
        "bolha": prod("Plástico-bolha estourável", "rolo_bolha", "tatu", "embalagens", 6, 2, 4.5, 11, [["#CFE6F2", "#E8F5FB"]], ["protege", "relaxante"], 5, 6),
        "fita": prod("Fita que gruda mesmo", "rolo_fita", "goma", "embalagens", 6, 1, 2.8, 7, [["#F4793B", "#FFF3DC"], ["#159A8C", "#FFF3DC"]], ["resistente"], 4, 6),
        "barbante": prod("Barbante da vovó", "lata_barbante", "laco", "embalagens", 6, 2, 5, 12, [["#E8D3A4", "#159A8C"]], ["das_antigas"], 2, 5),
        "envelopes": prod("Bloco de envelopes", "bloco_envelopes", "goma", "papelaria", 6, 1, 3.2, 8.5, [["#FFF3DC", "#3D7EA6"], ["#F6D7C8", "#D8433B"]], ["escritorio"], 5, 6),
        "caneta": prod("Caneta do Pombo", "caneta_pombo", "ligeiro", "papelaria", 6, 1, 3.6, 9.5, [["#159A8C", "#F4793B"], ["#8E5BA6", "#F7C548"]], ["engracado"], 4, 6),
        "selos_bichos": prod("Selos: bichos da rua", "cartela_selos", "ligeiro", "papelaria", 6, 2, 6, 15, [["#4C9F70", "#F7C548"]], ["colecao"], 3, 5),
        "selos_raros": prod("Selos: erro de impressão", "cartela_selos", "ligeiro", "cartoes", 7, 3, 28, 64, [["#8E5BA6", "#D8433B"]], ["colecao", "edicao_limitada"], 2, 3),
        "postal_praia": prod("Postal: Praia da Sardinha", "cartao_postal", "ligeiro", "cartoes", 6, 1, 2.4, 7, [["#7CC7E0", "#F2D9A0"]], ["lembranca"], 4, 8),
        "postal_serra": prod("Postal: Serra do Cuco", "cartao_postal", "ligeiro", "cartoes", 6, 1, 2.4, 7, [["#A9CDE8", "#58A06A"]], ["lembranca"], 4, 8),
        "postal_bairro": prod("Postal: a nossa rua", "cartao_postal", "ligeiro", "cartoes", 6, 2, 3, 9, [["#F6C9A0", "#C8693B"]], ["lembranca", "historia"], 3, 8),
        "presente_festa": prod("Papel de presente: festa", "rolo_presente", "laco", "presentes", 7, 1, 5.5, 14, [["#D9698A", "#F7C548"], ["#8E5BA6", "#FFF3DC"]], ["presente"], 4, 6),
        "presente_craft": prod("Papel de presente: craft", "rolo_presente", "laco", "presentes", 7, 2, 7, 18, [["#C99A63", "#D8433B"]], ["presente", "natural"], 3, 5),
    },
    "fornecedores": {
        "tatu_bola": {"nome": "Cartonagem Tatu-Bola", "nivel": 6, "prazo": 1, "mult": 1.0, "minimo": 0, "frete": 12, "pechincha": 0.1, "cor": "#B98A55", "marcas": ["tatu", "goma", "ligeiro", "laco"]},
        "corre_papel": {"nome": "Corre, Papel!", "nivel": 6, "prazo": 0, "mult": 1.2, "minimo": 0, "frete": 20, "pechincha": 0.04, "cor": "#F4793B", "marcas": ["tatu", "goma", "ligeiro", "laco"]},
        "fabrica_dobra": {"nome": "Fábrica Dobra & Vinca", "nivel": 7, "prazo": 2, "mult": 0.82, "minimo": 220, "frete": 0, "pechincha": 0.07, "cor": "#3D7EA6", "marcas": ["tatu", "goma", "laco"]},
    },
    "perfis": {
        "remetente": {"peso": 5, "setores": {"embalagens": 6, "papelaria": 2}, "gosto": 1.4, "preco": 1.0, "ajuda": 0.2, "itens": 1.7, "paciencia": 70},
        "vende_online": {"peso": 4, "setores": {"embalagens": 9}, "gosto": 1.2, "preco": 1.4, "ajuda": 0.1, "itens": 2.6, "paciencia": 60},
        "saudade": {"peso": 3, "setores": {"cartoes": 5, "papelaria": 4, "presentes": 2}, "gosto": 1.8, "preco": 0.7, "ajuda": 0.35, "itens": 1.8, "paciencia": 85},
        "seleiro": {"peso": 2, "setores": {"papelaria": 3, "cartoes": 6}, "gosto": 2.6, "preco": 0.4, "ajuda": 0.4, "itens": 1.6, "paciencia": 80},
    },
    "numeros": {"_doc": "Os mesmos números dos outros ramos (data/varejo/*.json), só pra papelaria e embalagem.", "ritmo": 13.0, "max_clientes": 12, "demanda": 0.6, "liquida": 0.3,
                "estoque_base": 60, "por_estante": 90, "elasticidade": 1.9, "converte": 0.62, "converte_ajuda": 0.25, "margem_min": 0.6, "margem_max": 1.6,
                "atende_base": 7, "atende_por_nota": 0.2, "caixa_base": 16, "caixa_por_nota": 0.45, "repoe_base": 14, "repoe_por_nota": 0.5, "guarda_base": 20, "guarda_por_nota": 0.7},
}

R = ["correios"]


def movel(tam, preco, script, rot, **mais):
    d = {"categoria": "loja", "ramos": R, "grupo": "varejo", "movel": True, "bloqueia": True, "tamanho": tam, "preco": preco, "caixa": "g"}
    if script:
        d["script"] = script
    if rot:
        d["rotulo"] = "obj_" + rot
    d.update(mais)
    return d


def esteira(tam, preco, rot, **mais):
    return movel(tam, preco, "correio_esteira", rot, grupo="esteiras", papel="esteira", folga_nav=0.15, **mais)


pecas = {
    "balcao_postal": movel([2.1, 0.7, 0.8], 340, "correio_balcao", "balcao_postal", papel="balcao", superficie=True, pontos={"ponto_pedido": [0, 0, 1.1], "ponto_cliente": [0, 0, 0.9]}),
    "mesa_embalar": movel([1.9, 0.76, 0.85], 320, "correio_mesa", "mesa_embalar", papel="embalar", pontos={"ponto_uso": [0, 0, 0.85]}),
    "gaiola_postal": movel([0.95, 1.4, 0.75], 180, "correio_gaiola", "gaiola_postal", papel="gaiola", cabe=14, pontos={"ponto_uso": [0, 0, 0.85]}),
    "estante_retirada": movel([1.9, 1.62, 0.46], 260, "correio_estante", "estante_retirada", papel="retirada", cabe=12, pontos={"ponto_uso": [0, 0, 0.75]}),
    # esteiras: correm no +X, com a borracha a 0,62 do chão, e se ligam umas às outras pela ponta (MapaEsteiras tem as bocas de cada uma).
    # Tudo múltiplo de 0,5 m pra cair certo na grade da Obra em qualquer giro.
    "esteira_entrada": esteira([1.0, 0.62, 0.5], 240, "esteira_entrada"),
    "esteira_reta": esteira([1.0, 0.62, 0.5], 130, "esteira_reta"),
    "esteira_postal": esteira([2.0, 0.62, 0.5], 230, "esteira_postal"),
    "esteira_curva": esteira([1.0, 0.62, 1.0], 190, "esteira_curva"),
    "esteira_saida": esteira([0.5, 0.62, 0.5], 210, "esteira_saida"),
    "esteira_juncao": esteira([0.5, 0.62, 0.5], 260, "esteira_juncao"),
    "esteira_desvio": esteira([0.5, 0.62, 0.5], 340, "esteira_desvio"),
    "esteira_triagem": esteira([1.0, 0.62, 1.0], 1400, "esteira_triagem"),
    "esteira_auto": esteira([0.5, 0.62, 0.5], 2900, "esteira_auto", limite=2),
    "esteira_passagem": esteira([2.0, 1.02, 0.5], 480, "esteira_passagem", blocos_nav=[[-0.79, 0, 0.42, 0.5], [0.79, 0, 0.42, 0.5]]),
    "esteira_serpentina": esteira([1.5, 0.62, 1.5], 720, "esteira_serpentina"),
    "balanca_postal": movel([0.42, 0.34, 0.4], 90, "correio_balanca", "balanca_postal", papel="balanca", caixa="p", bloqueia=False, em_cima=True, interagivel=False),
    "pombo_ligeiro": movel([0.62, 1.05, 0.62], 240, "", "", grupo="decoracao", interagivel=False, charme=12),
    "mapa_rotas": movel([1.5, 1.0, 0.06], 130, "", "", grupo="decoracao", bloqueia=False, interagivel=False, na_parede=True, elevar=1.05, caixa="tv", charme=6),
    "letreiro_correios": {"categoria": "loja", "tamanho": [5.0, 0.8, 0.15], "cor": "#159A8C", "script": "letreiro", "interagivel": False, "bloqueia": False},
}

correios = {
    "_doc": "Empresa de correios (fontes_dados/correios.py gera este arquivo). preço = (base + por_kg x peso) x mult do destino x (expresso); "
            "destinos: cep é o primeiro algarismo, nivel e preco abrem a rota, dias de viagem, combustivel por viagem. `varejo` tem a forma de data/varejo/<ramo>.json (papelaria e embalagem); "
            "pecas, niveis e compartilha, a de data/varejo/moveis_<ramo>.json.",
    "tarifa": {"base": 9.0, "por_kg": 2.3, "expresso": 1.55, "avulsa": 1.6},
    "destinos": {
        "bairro": {"cep": 1, "nivel": 1, "preco": 0, "mult": 1.0, "dias": 1, "combustivel": 4, "cor": "#4C9F70", "peso": 4},
        "serra": {"cep": 2, "nivel": 1, "preco": 0, "mult": 1.35, "dias": 1, "combustivel": 9, "cor": "#D9822B", "peso": 3},
        "litoral": {"cep": 3, "nivel": 1, "preco": 0, "mult": 1.5, "dias": 2, "combustivel": 11, "cor": "#3D7EA6", "peso": 3},
        "capital": {"cep": 4, "nivel": 1, "preco": 0, "mult": 1.75, "dias": 2, "combustivel": 14, "cor": "#8E5BA6", "peso": 3},
        "ilha": {"cep": 5, "nivel": niveis.pedido("correios", niveis.CORREIO["ilha"]), "preco": 1800, "mult": 2.5, "dias": 3, "combustivel": 24, "cor": "#C0392B", "peso": 2},
        "alem_mar": {"cep": 9, "nivel": niveis.pedido("correios", niveis.CORREIO["alem_mar"]), "preco": 4200, "mult": 3.3, "dias": 4, "combustivel": 38, "cor": "#C99A1C", "peso": 2},
    },
    "conteudos": {
        "meias": {"tam": "p", "peso": [0.3, 0.9], "fragil": False}, "livros": {"tam": "p", "peso": [0.9, 2.4], "fragil": False},
        "queijo": {"tam": "p", "peso": [0.8, 2.0], "fragil": False}, "bule": {"tam": "p", "peso": [0.7, 1.5], "fragil": True, "protege": {"bolha": 1.0, "papel": 0.6, "flocos": 0.8}},
        "gnomo": {"tam": "m", "peso": [2.0, 5.0], "fragil": True, "protege": {"bolha": 0.8, "papel": 1.0, "flocos": 0.6}},
        "cacto": {"tam": "m", "peso": [1.2, 3.0], "fragil": True, "protege": {"bolha": 0.0, "papel": 1.0, "flocos": 0.7}},
        "trompete": {"tam": "m", "peso": [1.4, 3.2], "fragil": False}, "urso": {"tam": "m", "peso": [0.8, 2.2], "fragil": False},
        "globo": {"tam": "g", "peso": [2.8, 6.0], "fragil": True, "protege": {"bolha": 0.8, "papel": 0.5, "flocos": 1.0}}, "violao": {"tam": "g", "peso": [4.0, 9.0], "fragil": False},
        # especiais: cada um muda o trabalho (ver CORREIOS.md)
        "caracol": {"tam": "p", "peso": [0.2, 0.4], "fragil": False, "especial": "vivo", "extra": 1.4},
        "sorvete": {"tam": "m", "peso": [2.0, 4.0], "fragil": False, "especial": "gelado", "extra": 1.4},
        "tapete": {"tam": "g", "peso": [12.0, 19.0], "fragil": False, "especial": "gigante", "extra": 1.25},
        "mala": {"tam": "m", "peso": [2.0, 5.0], "fragil": False, "especial": "diplomatico", "extra": 2.6},
        # volumes: móvel e aparelho de verdade, pro caminhão (fontes_dados/volumes.py tem a medida e o trabalho de cada um)
        "bicicleta": {"tam": "g", "peso": [11.0, 15.0], "fragil": False, "especial": "volume", "pede": "volume", "extra": 1.2},
        "mesa": {"tam": "g", "peso": [21.0, 29.0], "fragil": False, "especial": "volume", "pede": "volume", "extra": 0.85},
        "sofa": {"tam": "g", "peso": [38.0, 52.0], "fragil": False, "especial": "volume", "pede": "volume", "extra": 0.62},
        "televisao": {"tam": "g", "peso": [15.0, 22.0], "fragil": True, "especial": "volume", "pede": "volume_fragil", "extra": 1.35},
        "geladeira": {"tam": "g", "peso": [54.0, 68.0], "fragil": True, "especial": "volume", "pede": "volume_fragil", "extra": 0.66},
        "colchao": {"tam": "g", "peso": [18.0, 24.0], "fragil": False, "especial": "volume", "pede": "volume", "extra": 0.95},
        "cama": {"tam": "g", "peso": [34.0, 44.0], "fragil": False, "especial": "volume", "pede": "volume", "extra": 0.72},
        "pebolim": {"tam": "g", "peso": [40.0, 52.0], "fragil": False, "especial": "volume", "pede": "volume", "extra": 0.66},
        "fogao": {"tam": "g", "peso": [44.0, 56.0], "fragil": False, "especial": "volume", "pede": "volume_fragil", "extra": 0.68},
        "lavadora": {"tam": "g", "peso": [58.0, 72.0], "fragil": False, "especial": "volume", "pede": "volume_fragil", "extra": 0.64},
        "guarda_roupa": {"tam": "g", "peso": [62.0, 80.0], "fragil": False, "especial": "volume", "pede": "volume_fragil", "extra": 0.62},
        "aquario": {"tam": "g", "peso": [30.0, 40.0], "fragil": True, "especial": "volume", "pede": "volume_pesado", "extra": 1.15},
        "contrabaixo": {"tam": "g", "peso": [12.0, 18.0], "fragil": True, "especial": "volume", "pede": "volume_pesado", "extra": 1.75},
        "carrossel": {"tam": "g", "peso": [48.0, 62.0], "fragil": True, "especial": "volume", "pede": "volume_pesado", "extra": 0.98},
        "escultura": {"tam": "g", "peso": [46.0, 60.0], "fragil": True, "especial": "volume", "pede": "volume_pesado", "extra": 0.9},
        "piano": {"tam": "g", "peso": [118.0, 150.0], "fragil": True, "especial": "volume", "pede": "volume_pesado", "extra": 0.55},
        "poltrona": {"tam": "g", "peso": [18.0, 27.0], "fragil": False, "especial": "volume", "pede": "volume", "extra": 1.03},
        "cadeira": {"tam": "g", "peso": [7.0, 10.0], "fragil": False, "especial": "volume", "pede": "volume", "extra": 1.53},
        "escrivaninha": {"tam": "g", "peso": [31.0, 42.0], "fragil": False, "especial": "volume", "pede": "volume", "extra": 0.83},
        "estante": {"tam": "g", "peso": [28.0, 36.0], "fragil": False, "especial": "volume", "pede": "volume", "extra": 0.86},
        "freezer": {"tam": "g", "peso": [52.0, 68.0], "fragil": True, "especial": "volume", "pede": "volume_fragil", "extra": 0.83},
        "secadora": {"tam": "g", "peso": [41.0, 55.0], "fragil": True, "especial": "volume", "pede": "volume_fragil", "extra": 0.77},
        "ar_portatil": {"tam": "g", "peso": [23.0, 32.0], "fragil": True, "especial": "volume", "pede": "volume_fragil", "extra": 1.1},
        "microondas": {"tam": "g", "peso": [14.0, 19.0], "fragil": True, "especial": "volume", "pede": "volume_fragil", "extra": 1.47},
        "aspirador": {"tam": "g", "peso": [8.0, 12.0], "fragil": False, "especial": "volume", "pede": "volume", "extra": 1.45},
        "ergometrica": {"tam": "g", "peso": [32.0, 48.0], "fragil": False, "especial": "volume", "pede": "volume_pesado", "extra": 0.84},
        "computador": {"tam": "g", "peso": [16.0, 24.0], "fragil": True, "especial": "volume", "pede": "volume_fragil", "extra": 1.51},
        "impressora": {"tam": "g", "peso": [28.0, 35.0], "fragil": True, "especial": "volume", "pede": "volume_pesado", "extra": 1.32},
        "cafeteira": {"tam": "g", "peso": [49.0, 62.0], "fragil": True, "especial": "volume", "pede": "volume_pesado", "extra": 1.03},
    },
    "protecoes": {"bolha": {"cor": "#CFEFFF"}, "papel": {"cor": "#D9B98A", "custo": 0.6}, "flocos": {"cor": "#FFF6E2", "custo": 1.4}},
    "trabalhos": {k: {"nivel": niveis.pedido("correios", niveis.CORREIO[k])} for k in ("etiqueta", "protecao", "rastrear", "carga", "vivo", "gelado", "gigante", "diplomatico", "volume", "volume_fragil", "volume_pesado")},
    "enderecos": {"ruas": 12, "nomes": ["Dona Cotinha", "Seu Arlindo", "Tia Zuleide", "Vô Belarmino", "Marisol Pinga", "Otávio Trovão", "Genoveva Lima", "Beto Carambola",
                                         "Ivone Pestana", "Dirceu Batuta", "Neide Farofa", "Tobias Cuíca", "Lurdes Vaga-Lume", "Osmar Canjica", "Celeste Moita",
                                         "Juvenal Pipoca", "Rosana Ventania", "Plínio Goiaba", "Alzira Bolero", "Nestor Caramujo", "Filó Andorinha", "Waldir Tamanco"]},
    "equipamentos": {"digital": {"nivel": niveis.pedido("correios", niveis.CORREIO["digital"]), "preco": 650}, "leitor": {"nivel": niveis.pedido("correios", niveis.CORREIO["leitor"]), "preco": 900}, "carimbeira": {"nivel": niveis.pedido("correios", niveis.CORREIO["carimbeira"]), "preco": 1900}},
    "veiculos": [{"id": "van", "nivel": 1, "preco": 0, "cabe": 14, "kg": 240, "volumes": 2, "modelo": "van_postal", "volta": 26}, {"id": "furgao", "nivel": niveis.pedido("correios", niveis.CORREIO["furgao"]), "preco": 4600, "cabe": 28, "kg": 560, "volumes": 4, "modelo": "furgao_postal", "volta": 20}],
    "numeros": {"ritmo": 15.0, "enviar": 0.66, "retirar": 0.18, "chegadas": [2, 4], "guarda_dias": 5, "multa": 6.0, "bolsa": 5, "gorjeta_local": 5.0,
                "atende_base": 16, "atende_por_nota": 0.3, "separa_base": 13, "separa_por_nota": 0.3, "leva_base": 20, "leva_por_nota": 0.45, "demanda": 0.8, "esteira_vel": 0.75,
                "auto_aguenta": 45, "auto_erra": [0.03, 0.3],
                "duvida": 0.3, "duvida_erra": 0.65, "ausente": 0.04, "especial": 0.14, "volume": 0.16, "ocupa_volume": 4, "volumes_na_loja": 3, "montagem": 28.0, "rastrear": 0.08, "isopor": 2.0, "ocupa_gigante": 3, "combustivel_ordem": 0.75, "volta_ordem": 0.7},
    "varejo": niveis.loja("correios", varejo), "pecas": pecas,
    "niveis": niveis.moveis("correios", dict.fromkeys(niveis.MOVEIS["correios"])),
    "compartilha": ["gondola", "expositor_ganchos", "caixote_ofertas", "estante_estoque", "caixa_expresso", "placa_setor"],
}
(DATA / "correios.json").write_text(linhas(correios, 0, 3) + "\n", encoding="utf-8")


def p(pid, x, z, giro=0, y=0, **mais):
    d = {"id": pid, "pos": [x, y, z]}
    if giro:
        d["giro"] = giro
    d.update(mais)
    return d


def casca(x, fundo):
    return [p("parede_fundo", 0, fundo), p("parede_esquerda", -x, 1), p("parede_direita", x, 1), p("parede_frente_esq", -3.6, 7.1), p("parede_frente_dir", 3.6, 7.1),
            p("parede_frente_verga", 0, 7.1, y=2.6), p("letreiro_correios", 0, 7.25, y=3.0), p("porta", 0, 7.0)]


def gaiolas(destinos, x0, z, passo=1.12):
    return [p("gaiola_postal", round(x0 + i * passo, 2), z, destino=d) for i, d in enumerate(destinos)]


def linha_do_balcao(x, x_mesa, z=1.25):
    """Da ponta esquerda do balcão até a cabeceira da mesa de embalar, sem passar na frente de quem atende."""
    return [p("esteira_entrada", x, z, 180)] + [p("esteira_reta", x - 1.0 - i, z, 180) for i in range(int(x - x_mesa) - 1)] + [
        p("esteira_curva", x_mesa, z, 180), p("esteira_saida", x_mesa, z - 0.75, 90)]


# a agência não tem cozinha: na frente o público, atrás do balcão a triagem, tudo à vista
pequena = casca(4.6, -4.1) + [
    p("balcao_postal", 0.0, 1.5), p("caixa_registradora", 0.72, 1.5, y=0.7), p("balanca_postal", -0.72, 1.45, y=0.7),
    p("mesa_embalar", -3.95, -0.4, 90)] + gaiolas(["bairro", "serra", "litoral", "capital"], -1.55, -3.5) + [
    p("estante_retirada", 4.22, 0.1, -90), p("estante_estoque", -3.5, -3.65), p("mesa_computador", 3.55, -3.55), p("suporte_vassoura", 4.2, -1.6),
    p("gondola", -3.0, 4.3, 90), p("expositor_ganchos", 4.3, 3.4, -90), p("expositor_ganchos", 4.3, 5.2, -90), p("pombo_ligeiro", -2.1, 6.2),
    p("mapa_rotas", -4.42, 2.3, 90)]
media = casca(5.6, -5.1) + [
    p("balcao_postal", -1.2, 1.5), p("caixa_registradora", -0.48, 1.5, y=0.7), p("balanca_postal", -1.92, 1.45, y=0.7),
    p("balcao_postal", 1.6, 1.5), p("caixa_registradora", 2.32, 1.5, y=0.7), p("balanca_postal", 0.88, 1.45, y=0.7),
    p("mesa_embalar", -4.95, -0.85, 90)] + linha_do_balcao(-3.0, -5.0) + gaiolas(["bairro", "serra", "litoral", "capital"], -1.35, -4.5) + [
    p("estante_retirada", 5.22, 0.0, -90), p("estante_retirada", 5.22, -2.1, -90), p("estante_estoque", -4.5, -4.65), p("estante_estoque", -2.8, -4.65),
    p("mesa_computador", 3.9, -4.55), p("suporte_vassoura", 5.2, -3.6), p("gondola", -4.0, 4.4, 90), p("gondola", 3.4, 4.9, 90),
    p("expositor_ganchos", 5.3, 3.3, -90), p("expositor_ganchos", 5.3, 5.1, -90), p("caixote_ofertas", -2.4, 6.1), p("pombo_ligeiro", 2.0, 6.3), p("mapa_rotas", -5.42, 2.3, 90)]
grande = casca(7.6, -6.1) + [
    p("balcao_postal", -3.4, 1.5), p("caixa_registradora", -2.68, 1.5, y=0.7), p("balanca_postal", -4.12, 1.45, y=0.7),
    p("balcao_postal", 0.0, 1.5), p("caixa_registradora", 0.72, 1.5, y=0.7), p("balanca_postal", -0.72, 1.45, y=0.7),
    p("balcao_postal", 3.4, 1.5), p("caixa_registradora", 4.12, 1.5, y=0.7), p("balanca_postal", 2.68, 1.45, y=0.7),
    p("mesa_embalar", -6.95, -0.85, 90), p("mesa_embalar", -6.95, -3.1, 90)] + linha_do_balcao(-5.0, -7.0) + gaiolas(["bairro", "serra", "litoral", "capital", "ilha", "alem_mar"], -2.3, -5.5) + [
    p("estante_retirada", 7.22, 0.0, -90), p("estante_retirada", 7.22, -2.1, -90), p("estante_estoque", -6.5, -5.65), p("estante_estoque", -4.8, -5.65), p("estante_estoque", 7.1, -4.4, -90),
    p("mesa_computador", 5.4, -5.55), p("suporte_vassoura", 7.2, 1.6), p("gondola", -6.0, 4.4, 90), p("gondola", -3.6, 4.7, 90), p("gondola", 5.0, 4.6, 90),
    p("expositor_ganchos", 7.3, 3.6, -90), p("expositor_ganchos", 7.3, 5.4, -90), p("caixote_ofertas", 2.7, 6.1), p("pombo_ligeiro", -2.0, 6.3), p("mapa_rotas", -7.42, 2.3, 90)]
layout = {
    "_doc": "Agência de correios (fontes_dados/correios.py). Sem parede no meio: público na frente, triagem atrás do balcão. plantas: a loja já montada em cada tamanho; `destino` na gaiola é a rota dela.",
    "lote": {"x": [-4.5, 4.5], "z": [-4, 7]}, "rua": {"x": [-10.0, 10.0], "z": [7.2, 13.0], "nascer": [0, 0, 11.0]}, "pintura": "menta", "piso": "madeira_clara", "versao": 1,
    "z_cozinha": -1.8, "cozinha_completa": True, "pecas": pequena,
    "ampliacoes": niveis.ampliacoes("correios", [{"lote": {"x": [-4.5, 4.5], "z": [-4, 7]}}, {"lote": {"x": [-5.5, 5.5], "z": [-5, 7]}, "preco": 2400}, {"lote": {"x": [-7.5, 7.5], "z": [-6, 7]}, "preco": 5200}]),
    "plantas": [None, media, grande]}
layout["plantas"][0] = pequena
t = "{\n" + ",\n".join('  %s: %s' % (json.dumps(k), "[\n" + ",\n".join("    " + json.dumps(x, ensure_ascii=False) for x in v) + "\n  ]" if k in ("pecas", "ampliacoes") else
     "[\n" + ",\n".join("    [\n" + ",\n".join("      " + json.dumps(x, ensure_ascii=False) for x in q) + "\n    ]" for q in v) + "\n  ]" if k == "plantas" else json.dumps(v, ensure_ascii=False)) for k, v in layout.items()) + "\n}\n"
json.loads(t)
(DATA / "layouts" / "correios.json").write_text(t, encoding="utf-8")
print("ok", len(pequena), len(media), len(grande))
