#!/usr/bin/env python3
"""Oficina de robôs da loja de tecnologia: peças, encomendas, rivais, o clube secreto, a estação e os textos dela nos três idiomas.

Uso: python3 fontes_dados/robotica.py [modelos]   (com `modelos` refaz também os .glb; depois: godot --headless --import)

Escreve data/robotica.json, data/textos/robotica_<idioma>.json e os serviços da est_robotica em data/servicos/tecnologia.json
(com "de": "robotica"; estacoes.py deixa esses em paz). Como as peças viram robô: src/robotica/robotica.gd (atributos).
"""
import json, sys
from pathlib import Path

import niveis
from robotica_textos import T, t

RAIZ = Path(__file__).resolve().parent.parent
ESTACAO = "est_robotica"
NIVEL = 5  # nível da própria loja em que a estação abre

# id: (tipo no inventário, onde encaixa, preço, peso em kg, raro?, efeitos)
# base: vel e giro multiplicam, atrito é quanto de força a roda passa pro chão, estab de 0 a 1
# motor: força em N, vel em m/s, consumo · engrenagem: força e vel multiplicam · bateria: carga · cabo: perda
PECAS = {
    "roda_pequena": ("roda", "base", 18, 0.4, 0, {"vel": 1.0, "atrito": 0.75, "giro": 1.0, "estab": 0.45}),
    "roda_grande": ("roda", "base", 34, 0.8, 0, {"vel": 1.22, "atrito": 0.70, "giro": 0.85, "estab": 0.38}),
    "roda_esteira": ("roda", "base", 60, 1.8, 0, {"vel": 0.80, "atrito": 1.25, "giro": 0.80, "estab": 0.90}),
    "roda_omni": ("roda", "base", 72, 0.9, 0, {"vel": 0.95, "atrito": 0.62, "giro": 1.50, "estab": 0.60}),
    "roda_chiclete": ("roda", "base", 150, 0.9, 1, {"vel": 1.15, "atrito": 1.20, "giro": 1.10, "estab": 0.75}),
    "motor_brinquedo": ("motor", "motor", 15, 0.3, 0, {"forca": 17, "vel": 1.7, "consumo": 0.70}),
    "motor_passo": ("motor", "motor", 34, 0.5, 0, {"forca": 22, "vel": 1.9, "consumo": 0.90, "prec": 9}),
    "motor_forte": ("motor", "motor", 58, 1.1, 0, {"forca": 44, "vel": 1.7, "consumo": 1.50}),
    "motor_corrida": ("motor", "motor", 64, 0.6, 0, {"forca": 25, "vel": 2.9, "consumo": 1.60}),
    "motor_trovao": ("motor", "motor", 190, 0.8, 1, {"forca": 47, "vel": 2.7, "consumo": 1.70}),
    "eng_simples": ("engrenagem", "engrenagem", 8, 0.15, 0, {"forca": 1.0, "vel": 1.0}),
    "eng_forca": ("engrenagem", "engrenagem", 20, 0.3, 0, {"forca": 1.45, "vel": 0.80}),
    "eng_longa": ("engrenagem", "engrenagem", 20, 0.2, 0, {"forca": 0.72, "vel": 1.30}),
    "eng_cristal": ("engrenagem", "engrenagem", 120, 0.15, 1, {"forca": 1.25, "vel": 1.20}),
    "bat_pilhas": ("bateria", "bateria", 10, 0.4, 0, {"carga": 50}),
    "bat_litio": ("bateria", "bateria", 40, 0.5, 0, {"carga": 88}),
    "bat_blocao": ("bateria", "bateria", 46, 2.6, 0, {"carga": 170}),
    "bat_solar": ("bateria", "bateria", 170, 0.6, 1, {"carga": 165}),
    "placa_basica": ("placa", "cerebro", 14, 0.1, 0, {"prec": 18, "consumo": 0.0}),
    "placa_dupla": ("placa", "cerebro", 36, 0.15, 0, {"prec": 31, "consumo": 0.05}),
    "ctrl_central": ("controlador", "cerebro", 62, 0.2, 0, {"prec": 44, "consumo": 0.10}),
    "ctrl_vagalume": ("controlador", "cerebro", 180, 0.15, 1, {"prec": 58, "consumo": 0.05}),
    "cabo_remendo": ("cabo", "cabo", 4, 0.1, 0, {"perda": 0.15}),
    "cabo_flex": ("cabo", "cabo", 14, 0.1, 0, {"perda": 0.05}),
    "cabo_prata": ("cabo", "cabo", 75, 0.1, 1, {"perda": 0.0}),
    "car_papelao": ("estrutura", "carcaca", 6, 0.3, 0, {"resist": 12}),
    "car_plastico": ("estrutura", "carcaca", 22, 0.8, 0, {"resist": 30}),
    "car_bolha": ("estrutura", "carcaca", 32, 0.9, 0, {"resist": 26, "estab": 0.10}),
    "car_aluminio": ("estrutura", "carcaca", 48, 1.4, 0, {"resist": 50}),
    "car_aco": ("estrutura", "carcaca", 66, 3.4, 0, {"resist": 82, "estab": 0.12}),
    "car_carbono": ("estrutura", "carcaca", 175, 1.0, 1, {"resist": 76, "estab": 0.06}),
    "sen_toque": ("sensor", "sensor", 10, 0.05, 0, {"prec": 5, "faz": []}),
    "sen_ultra": ("sensor", "sensor", 28, 0.1, 0, {"prec": 13, "faz": ["borda"]}),
    "sen_linha": ("sensor", "sensor", 26, 0.1, 0, {"prec": 15, "faz": ["linha"]}),
    "cam_olhao": ("camera", "sensor", 48, 0.2, 0, {"prec": 20, "consumo": 0.10, "faz": ["mira"]}),
    "cam_coruja": ("camera", "sensor", 165, 0.2, 1, {"prec": 28, "consumo": 0.05, "faz": ["borda", "linha", "mira"]}),
    "braco_garra": ("braco", "ferramenta", 46, 0.8, 0, {"acao": "pega", "cabe": 1, "alcance": 0.30}),
    "braco_ima": ("braco", "ferramenta", 58, 0.7, 0, {"acao": "pega", "cabe": 1, "alcance": 0.62, "consumo": 0.20}),
    "braco_bandeja": ("braco", "ferramenta", 40, 0.6, 0, {"acao": "pega", "cabe": 2, "alcance": 0.24, "estab": -0.08}),
    "braco_polvo": ("braco", "ferramenta", 185, 0.8, 1, {"acao": "pega", "cabe": 2, "alcance": 0.55}),
    "atu_pa": ("atuador", "ferramenta", 36, 1.0, 0, {"acao": "empurra", "impulso": 1.55, "espera": 2.2}),
    "atu_mola": ("atuador", "ferramenta", 54, 0.6, 0, {"acao": "mola", "impulso": 2.3, "espera": 4.0}),
    "atu_aspirador": ("atuador", "ferramenta", 44, 0.8, 0, {"acao": "aspira", "alcance": 0.42, "consumo": 0.15}),
}
LUGARES = ["base", "motor", "engrenagem", "bateria", "cerebro", "cabo", "carcaca", "sensor", "ferramenta"]
TIPOS = ["motor", "roda", "engrenagem", "sensor", "bateria", "placa", "cabo", "estrutura", "braco", "camera", "controlador", "atuador"]

# O que um robô de casa precisa pra cumprir a função. quer: atributo -> mínimo; acao/faz/modelo: o que a montagem tem que ter
FUNCOES = {
    "aspirador": {"acao": "aspira", "quer": {"autonomia": 40, "precisao": 25}, "prova": "casa", "base": 210},
    "auxiliar": {"acao": "pega", "faz": "mira", "quer": {"precisao": 45}, "prova": "entrega", "base": 260},
    "organizador": {"acao": "pega", "quer": {"precisao": 38, "estabilidade": 40}, "prova": "entrega", "base": 235},
    "transporte": {"acao": "pega", "quer": {"forca": 42, "estabilidade": 45}, "prova": "entrega", "base": 250},
    "vigia": {"tipo": "camera", "quer": {"autonomia": 50, "velocidade": 30}, "prova": "casa", "base": 240},
}
FREGUESES = ["Dona Zuleide", "Seu Ademar", "Kauê", "Professora Inês", "Tia Neném", "Otávio", "Lurdinha", "Seu Gaspar", "Yara", "Nando"]


def robo(nome, cores, *pecas, q=0.9):
    d = {}
    for p in pecas:
        d[PECAS[p][1]] = {"m": p, "q": q}
    assert set(LUGARES) - set(d) <= {"ferramenta", "sensor"}, nome
    return {"nome": nome, "cores": cores, "pecas": d}


KIT = ["roda_pequena", "motor_brinquedo", "eng_simples", "bat_pilhas", "placa_basica", "cabo_remendo", "car_papelao", "sen_toque", "atu_pa"]

# Liga do bairro: quatro rivais em cada modalidade. taxa pra entrar, prêmio, esperteza do piloto (0 a 1)
LIGA = {
    "sumo": [
        {"quem": "Juninho", "astucia": 0.15, "taxa": 0, "premio": 60, "robo": robo("Lata Velha", ["#9AA2AA", "#D9382E"], "roda_pequena", "motor_brinquedo", "eng_simples", "bat_pilhas", "placa_basica", "cabo_remendo", "car_papelao", q=0.7)},
        {"quem": "Bia Parafuso", "astucia": 0.40, "taxa": 20, "premio": 130, "robo": robo("Trator Rosa", ["#E07A9A", "#3A3D45"], "roda_esteira", "motor_passo", "eng_forca", "bat_litio", "placa_basica", "cabo_flex", "car_plastico", "atu_pa")},
        {"quem": "Seu Torque", "astucia": 0.60, "taxa": 45, "premio": 240, "robo": robo("Cupim de Aço", ["#7A5230", "#F2B33D"], "roda_esteira", "motor_forte", "eng_simples", "bat_litio", "placa_dupla", "cabo_flex", "car_aco", "sen_ultra", "atu_pa")},
        {"quem": "Dra. Alavanca", "astucia": 0.80, "taxa": 80, "premio": 420, "robo": robo("Muralha", ["#2F4A6D", "#F4793B"], "roda_esteira", "motor_forte", "eng_forca", "bat_blocao", "ctrl_central", "cabo_flex", "car_aco", "sen_ultra", "atu_mola")}],
    "corrida": [
        {"quem": "Duda", "astucia": 0.20, "taxa": 0, "premio": 60, "robo": robo("Chinelinho", ["#3FA7D6", "#F7C548"], "roda_pequena", "motor_brinquedo", "eng_simples", "bat_pilhas", "placa_basica", "cabo_remendo", "car_papelao", q=0.7)},
        {"quem": "Téo Turbina", "astucia": 0.45, "taxa": 20, "premio": 130, "robo": robo("Vento Sul", ["#1F7A4D", "#F5F5F5"], "roda_grande", "motor_passo", "eng_longa", "bat_litio", "placa_basica", "cabo_flex", "car_plastico", "sen_toque")},
        {"quem": "Marina Marcha", "astucia": 0.65, "taxa": 45, "premio": 240, "robo": robo("Gafanhoto", ["#8BC34A", "#2A2D33"], "roda_grande", "motor_corrida", "eng_simples", "bat_litio", "placa_dupla", "cabo_flex", "car_plastico", "sen_linha")},
        {"quem": "Comandante Pista", "astucia": 0.85, "taxa": 80, "premio": 420, "robo": robo("Cometa Azul", ["#1E88E5", "#FFD23F"], "roda_grande", "motor_corrida", "eng_longa", "bat_litio", "ctrl_central", "cabo_flex", "car_bolha", "sen_linha")}],
    "entrega": [
        {"quem": "Caio Caixote", "astucia": 0.20, "taxa": 0, "premio": 60, "robo": robo("Carrinho de Mão", ["#C99A63", "#2F6FD6"], "roda_pequena", "motor_brinquedo", "eng_simples", "bat_pilhas", "placa_basica", "cabo_remendo", "car_papelao", "atu_pa", q=0.7)},
        {"quem": "Lia Logística", "astucia": 0.45, "taxa": 20, "premio": 130, "robo": robo("Mordomo", ["#3A3D45", "#FFFFFF"], "roda_pequena", "motor_passo", "eng_simples", "bat_litio", "placa_dupla", "cabo_flex", "car_plastico", "sen_toque", "braco_garra")},
        {"quem": "Seu Empilha", "astucia": 0.65, "taxa": 45, "premio": 240, "robo": robo("Girafa", ["#F2B33D", "#7A5230"], "roda_omni", "motor_passo", "eng_simples", "bat_litio", "placa_dupla", "cabo_flex", "car_aluminio", "cam_olhao", "braco_ima")},
        {"quem": "Irmã Precisão", "astucia": 0.85, "taxa": 80, "premio": 420, "robo": robo("Abelha Rainha", ["#F7C548", "#2A2D33"], "roda_omni", "motor_passo", "eng_longa", "bat_litio", "ctrl_central", "cabo_flex", "car_plastico", "cam_olhao", "braco_bandeja")}],
}

# Clube do Curto-Circuito: só entra com convite. Vence um, o próximo aceita o desafio. provas: melhor da maioria
CLUBE = {
    "marca": 2, "vitorias": 4,  # o convite chega com a marca neste nível e estas vitórias na liga
    "degraus": [
        {"id": "solda", "quem": "Dona Cida Solda", "provas": ["sumo"], "astucia": 0.60, "fama": 10, "premio": 250, "peca": "eng_cristal",
         "robo": robo("Panela de Pressão", ["#C0392B", "#C6CCD2"], "roda_esteira", "motor_forte", "eng_simples", "bat_blocao", "placa_dupla", "cabo_flex", "car_aluminio", "sen_ultra", "atu_pa")},
        {"id": "bobina", "quem": "Beto Bobina", "provas": ["corrida"], "astucia": 0.70, "fama": 15, "premio": 320, "peca": "roda_chiclete",
         "robo": robo("Pé de Vento", ["#7B4BB7", "#4BE0C4"], "roda_grande", "motor_corrida", "eng_simples", "bat_litio", "ctrl_central", "cabo_flex", "car_bolha", "sen_linha", "atu_mola")},
        {"id": "nina", "quem": "Nina Engrenagem", "provas": ["entrega"], "astucia": 0.78, "fama": 20, "premio": 400, "peca": "braco_polvo",
         "robo": robo("Formiga Atômica", ["#8E2B3A", "#FFD23F"], "roda_omni", "motor_passo", "eng_longa", "bat_litio", "ctrl_central", "cabo_flex", "car_plastico", "cam_olhao", "braco_ima")},
        {"id": "valvula", "quem": "Professor Válvula", "provas": ["sumo", "entrega"], "astucia": 0.82, "fama": 30, "premio": 560, "peca": "car_carbono",
         "robo": robo("Jabuti de Ferro", ["#2E6B4F", "#C9A227"], "roda_esteira", "motor_forte", "eng_forca", "bat_blocao", "ctrl_central", "cabo_prata", "car_aco", "sen_ultra", "braco_garra")},
        {"id": "faiscas", "quem": "Irmãs Faísca", "provas": ["corrida", "sumo"], "astucia": 0.88, "fama": 40, "premio": 720, "peca": "motor_trovao",
         "robo": robo("Raio Duplo", ["#FF7A1A", "#1B1E5A"], "roda_chiclete", "motor_corrida", "eng_cristal", "bat_litio", "ctrl_central", "cabo_prata", "car_aluminio", "sen_linha", "atu_mola")},
        {"id": "mascarada", "quem": "A Mecânica Mascarada", "provas": ["sumo", "corrida", "entrega"], "astucia": 0.95, "fama": 60, "premio": 1100, "peca": "ctrl_vagalume",
         "robo": robo("Meia-Noite", ["#1A1630", "#9B30FF"], "roda_chiclete", "motor_trovao", "eng_simples", "bat_solar", "ctrl_central", "cabo_prata", "car_carbono", "cam_coruja", "braco_ima")}],
    "revanche": {"fama": 5, "premio": 160},
    "entregas": ["bat_solar", "cam_coruja", "cabo_prata"],  # campeão: a cada 3 revanches vencidas vem uma destas
}

# Cada usado da oficina e cada conserto rendem peças que fazem sentido
DESMANCHE = {
    "pc": ["placa_dupla", "ctrl_central", "cabo_flex", "eng_simples", "car_aluminio", "bat_litio"],
    "console": ["placa_basica", "motor_passo", "sen_ultra", "cabo_flex", "car_plastico"],
    "portatil": ["bat_litio", "cam_olhao", "placa_basica", "cabo_flex", "car_plastico"],
    "outro": ["motor_brinquedo", "eng_simples", "roda_pequena", "cabo_remendo", "bat_pilhas", "placa_basica", "sen_toque"],
}
SERVICOS = {
    "robo_brinquedo": {"estacao": ESTACAO, "de": "robotica", "quem": "ambos", "precisa": 2, "paga": 76, "xp": 22, "item": {"modelo": "robo_brinquedo", "cores": ["#E8643C", "#FFF3DC"], "largura": 0.24},
                       "passos": [["parafusos", {"modo": "tirar", "n": 4, "base": "robo_brinquedo", "largura": 0.34, "cores": ["#E8643C", "#FFF3DC"]}], ["cabos", {"n": 4}], ["sequencia", {"rodadas": 2, "teclas": 4}]]},
    "braco_mecanico": {"estacao": ESTACAO, "de": "robotica", "quem": "encomenda", "precisa": 6, "paga": 118, "xp": 28, "item": {"modelo": "robo_brinquedo", "cores": ["#2F6FD6", "#F7C548"], "largura": 0.24},
                       "passos": [["traco", {"desenho": "solda"}], ["cabos", {"n": 5}], ["equilibrio", {"txt": "bench", "segundos": 8}]]},
}


def escreve(cam, d):
    (RAIZ / cam).write_text("{\n" + ",\n".join("  %s: %s" % (json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in d.items()) + "\n}\n", encoding="utf-8")


def dados():
    assert {p[0] for p in PECAS.values()} == set(TIPOS) and {p[1] for p in PECAS.values()} == set(LUGARES)
    for lista in DESMANCHE.values():
        assert all(p in PECAS and not PECAS[p][4] for p in lista)
    nome = T["obj_" + ESTACAO]
    t("peca_" + ESTACAO, *nome)
    for p in PECAS:
        assert "rob_p_" + p in T, p
    for g in [*("rob_tipo_" + x for x in TIPOS), *("rob_lugar_" + x for x in LUGARES), *("rob_f_" + x for x in FUNCOES), *("sv_%s%s" % (s, k) for s in SERVICOS for k in ("", "_desc", "_fala"))]:
        assert g in T, g
    escreve("data/robotica.json", {
        "_doc": "Gerado por fontes_dados/robotica.py: a oficina de robôs (peças, encomendas, liga, clube) e a estação dela.",
        "pecas": {ESTACAO: {"categoria": "loja", "ramos": ["tecnologia"], "grupo": "varejo", "movel": True, "bloqueia": True, "tamanho": [1.9, 1.5, 0.85], "preco": 1150, "caixa": "g", "script": "bancada_servico",
                            "estacao": True, "rotulo": "obj_" + ESTACAO, "papel": "servico", "pontos": {"ponto_uso": [0, 0, 0.9]}, "charme": 9}},
        "niveis": {ESTACAO: niveis.pedido("tecnologia", NIVEL)},
        "atividades": {"robo_pronto": {"cat": "producao", "xp": 30, "cheio": 2}, "robo_vendido": {"cat": "atendimento", "xp": 34, "cheio": 3}, "robo_prova": {"cat": "producao", "xp": 8, "cheio": 3},
                       "robo_torneio": {"cat": "conquista", "xp": 30, "cheio": 3}, "robo_clube": {"cat": "conquista", "xp": 90, "unico": True}, "sucata": {"cat": "mundo", "xp": 6, "cheio": 6}},
        "componentes": {k: {"tipo": p[0], "lugar": p[1], "preco": p[2], "peso": p[3], "raro": bool(p[4]), **p[5]} for k, p in PECAS.items()},
        "lugares": LUGARES, "tipos": TIPOS, "kit": KIT, "funcoes": FUNCOES, "fregueses": FREGUESES, "liga": LIGA, "clube": CLUBE, "desmanche": DESMANCHE,
        "marca": [0, 20, 60, 130, 240],
    })
    arq = RAIZ / "data/servicos/tecnologia.json"
    d = {k: v for k, v in json.loads(arq.read_text(encoding="utf-8")).items() if v.get("de") != "robotica"}
    d.update(SERVICOS)
    escreve("data/servicos/tecnologia.json", d)
    for i, l in enumerate(("ptbr", "en", "es")):
        escreve("data/textos/robotica_%s.json" % l, {k: v[i] for k, v in T.items()})
    print("%d peças, %d rivais, %d textos" % (len(PECAS), sum(map(len, LIGA.values())) + len(CLUBE["degraus"]), len(T)))


def modelos():
    from correios_modelos import Malha, METAL, ESCURO, BRANCO, AMARELO
    COR, MAD = "#0E8F8A", "#C08A55"
    l = 1.9
    m = Malha(ESTACAO)
    m.caixa((l, 0.05, 0.76), (0, 0.735, 0.0), "tampo:" + MAD, 0.018)
    for s in (-1, 1):
        m.caixa((0.34, 0.62, 0.62), (s * (l / 2 - 0.20), 0.38, -0.02), "pintura:" + COR, 0.025)
        for y in (0.22, 0.42, 0.60):
            m.caixa((0.27, 0.15, 0.02), (s * (l / 2 - 0.20), y, 0.30), "detalhe:" + BRANCO, 0.012)
            m.caixa((0.10, 0.018, 0.022), (s * (l / 2 - 0.20), y + 0.03, 0.315), "metal:" + METAL, 0.007)
        m.caixa((0.36, 0.06, 0.58), (s * (l / 2 - 0.20), 0.035, -0.02), ESCURO, 0.012)
    m.caixa((l, 0.66, 0.045), (0, 1.09, -0.355), "pintura:" + COR, 0.02)
    m.caixa((l - 0.10, 0.56, 0.02), (0, 1.09, -0.332), "detalhe:" + BRANCO, 0.015)
    # planta do robô no quadro azul
    m.caixa((0.56, 0.42, 0.014), (0.0, 1.10, -0.318), "#1F4E79", 0.006)
    for t_, p in (((0.18, 0.015), (0, 1.17)), ((0.18, 0.015), (0, 1.04)), ((0.015, 0.145), (-0.083, 1.105)), ((0.015, 0.145), (0.083, 1.105)), ((0.10, 0.012), (0, 1.235)), ((0.012, 0.07), (0, 1.20))):
        m.caixa((*t_, 0.006), (*p, -0.309), "#CFE8FF", 0.002)
    for x in (-0.06, 0.06):
        m.tubo(0.028, 0.006, (x, 1.01, -0.309), "#CFE8FF", (90, 0, 0), lados=14)
        m.tubo(0.014, 0.008, (x * 0.6, 1.12, -0.308), AMARELO, (90, 0, 0), lados=12)
    # engrenagens de parede e ferramentas
    for x, y, r, c in ((-0.62, 1.20, 0.105, AMARELO), (-0.46, 1.06, 0.075, "#E8643C"), (-0.70, 1.00, 0.06, METAL)):
        m.tubo(r, 0.03, (x, y, -0.305), c, (90, 0, 0), lados=20)
        for k in range(8):
            m.caixa((r * 0.34, r * 2.26, 0.026), (x, y, -0.305), c, 0.006, (0, 0, k * 22.5)) if k < 8 else None
        m.tubo(r * 0.34, 0.036, (x, y, -0.303), ESCURO, (90, 0, 0), lados=12)
    for i, c in enumerate(("#D9382E", "#2F6FD6", AMARELO, "#1F7A4D")):
        x = 0.46 + i * 0.10
        m.tubo(0.012, 0.05, (x, 1.30, -0.30), METAL, (90, 0, 0), lados=8)
        m.caixa((0.032, 0.15, 0.02), (x, 1.22, -0.30), c, 0.008)
        m.caixa((0.013, 0.08, 0.012), (x, 1.11, -0.30), METAL, 0.004)
    # em cima: um robozinho pela metade, o braço de bancada e a caixinha de peças
    m.caixa((0.24, 0.11, 0.18), (0.0, 0.86, -0.10), "#E8643C", 0.03)
    for x in (-0.13, 0.13):
        for z in (-0.16, -0.04):
            m.tubo(0.045, 0.035, (x, 0.805, z), "mtborracha:" + ESCURO, (0, 0, 90), lados=14)
    m.bola(0.022, (-0.05, 0.875, -0.008), BRANCO); m.bola(0.022, (0.05, 0.875, -0.008), BRANCO)
    m.bola(0.011, (-0.05, 0.875, 0.012), ESCURO); m.bola(0.011, (0.05, 0.875, 0.012), ESCURO)
    m.tubo(0.006, 0.10, (0.07, 0.96, -0.14), METAL, lados=8); m.bola(0.016, (0.07, 1.015, -0.14), "#D9382E", lados=10, aneis=6)
    m.tubo(0.07, 0.04, (0.50, 0.78, -0.18), ESCURO, lados=16); m.caixa((0.05, 0.26, 0.05), (0.47, 0.91, -0.18), AMARELO, 0.012, (0, 0, 12))
    m.caixa((0.22, 0.045, 0.045), (0.36, 1.02, -0.18), AMARELO, 0.012, (0, 0, -18)); m.tubo(0.032, 0.06, (0.445, 1.03, -0.18), ESCURO, (90, 0, 0), lados=12)
    for z in (-0.20, -0.16):
        m.caixa((0.012, 0.07, 0.012), (0.255, 1.015, z), METAL, 0.004)
    m.caixa((0.34, 0.07, 0.20), (-0.60, 0.795, -0.16), "#2F6FD6", 0.012)
    for i, c in enumerate((METAL, AMARELO, "#D9382E", "#4BE0C4")):
        m.caixa((0.066, 0.03, 0.17), (-0.72 + i * 0.08, 0.83, -0.16), c, 0.012)
    m.salvar("loja/tecnologia")

    m = Malha("robo_brinquedo")  # o da bancada de conserto: deitado de costas, peito pra cima
    m.caixa((0.15, 0.07, 0.16), (0, 0.037, 0.0), "pintura:" + BRANCO, 0.018)
    m.caixa((0.11, 0.07, 0.09), (0, 0.037, -0.135), "detalhe:" + BRANCO, 0.018)
    m.caixa((0.085, 0.006, 0.04), (0, 0.074, -0.14), "#16324A", 0.002)
    for x in (-0.021, 0.021):
        m.tubo(0.011, 0.004, (x, 0.079, -0.14), "#4BE0C4", lados=12)
        m.caixa((0.045, 0.045, 0.10), (x * 2.0, 0.026, 0.13), "detalhe:" + BRANCO, 0.012)
        m.caixa((0.052, 0.055, 0.045), (x * 2.0, 0.029, 0.185), ESCURO, 0.012)
        m.caixa((0.035, 0.035, 0.13), (x * 4.7, 0.03, 0.01), "detalhe:" + BRANCO, 0.012, (0, x * 500, 0))
        m.bola(0.02, (x * 5.1, 0.03, 0.085), "#C6CCD2", lados=10, aneis=6)
    m.caixa((0.10, 0.006, 0.10), (0, 0.073, 0.0), "detalhe:" + BRANCO, 0.003)
    m.salvar("oficina")


if __name__ == "__main__":
    dados()
    if "modelos" in sys.argv[1:]:
        modelos()
