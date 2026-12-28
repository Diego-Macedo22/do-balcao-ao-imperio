#!/usr/bin/env python3
"""Grupos que esperam mesa e clientes VIP (src/cliente/recepcao.gd): regras em data/grupos.json, textos em data/textos/grupos_*.json
e os móveis de turma no catálogo. Uso: python3 fontes_dados/grupos.py"""
import json
from pathlib import Path

D = Path(__file__).resolve().parent.parent / "data"

REGRAS = {
    "_doc": "Grupos que esperam mesa na entrada e VIPs. Gerado por fontes_dados/grupos.py.",
    "dia": 5, "por_dia": 3, "chance": 0.2, "chance_correria": 0.35,
    "pesos": {"2": 3, "3": 4, "4": 4, "5": 3, "6": 3, "7": 1, "8": 1},  # quantas pessoas vêm (até onde a maior mesa aguenta)
    "acima_do_limite": 3,  # um grupo pode passar um pouco do máximo de clientes da loja
    "grande_demais": 0.1, "grande_demais_s": 25.0,  # às vezes vem um maior que qualquer mesa: vai embora sem raiva e deixa a dica
    "paciencia": 1.5, "ritmo": {"chegando": 0.0, "esperando": 0.6, "seguindo": 0.15, "sentando": 0.0, "pedir": 0.8},
    "janela": 60.0,  # segundos por pessoa pra servir todo mundo e ganhar o brinde
    "equipe_s": {"atendente": 5.0, "garcom": 5.0, "gerente": 10.0},  # quanto a equipe espera você antes de cuidar da turma
    "criancas": ["cliente_normal_12", "cliente_normal_16", "cliente_normal_20", "cliente_normal_24", "cliente_normal_28"],
    "tipos": {  # min/max de gente; criancas: quantas no máximo
        "familia": {"peso": 4, "min": 3, "max": 8, "criancas": 3},
        "amigos": {"peso": 4, "min": 2, "max": 8, "criancas": 0},
        "trabalho": {"peso": 3, "min": 2, "max": 6, "criancas": 0},
        "niver": {"peso": 2, "min": 4, "max": 8, "criancas": 2, "chapeu": "festa"},
    },
    "vip": {
        "dia": 5, "reputacao": 3.5, "chance": 0.22, "por_dia": 1, "preco": 1.8, "gorjeta": 2.5, "reputacao_bonus": 0.15, "nota": 4.0,
        "falta_mesa_dias": 3,
        "perfis": {
            "magnata": [{"modelo": "cliente_exigente", "chapeu": "aba", "cor": "#7A1F35", "oculos": True},
                        {"modelo": "cliente_normal_18", "chapeu": "coco", "cor": "#26222C"}],
            "artista": [{"modelo": "cliente_normal_21", "chapeu": "aba", "cor": "#F4F0E8", "oculos": True},
                        {"modelo": "cliente_normal_18", "oculos": True},
                        {"modelo": "cliente_normal_25", "chapeu": "coco", "cor": "#26222C", "oculos": True}],
            "familia": [{"modelo": "cliente_normal_18", "chapeu": "cartola", "cor": "#2B2433"},
                        {"modelo": "cliente_normal_3", "chapeu": "aba", "cor": "#5B2A86"},
                        {"modelo": "cliente_normal_28", "chapeu": "coroa"},
                        {"modelo": "cliente_normal_20", "chapeu": "cartola", "cor": "#7A1F35"}],
            "realeza": [{"modelo": "cliente_normal_19", "chapeu": "coroa"},
                        {"modelo": "cliente_normal_6", "chapeu": "coroa"},
                        {"modelo": "cliente_normal_24", "chapeu": "coroa"},
                        {"modelo": "cliente_normal_18", "oculos": True},
                        {"modelo": "cliente_normal_25", "oculos": True}],
        },
    },
}

T = {
    # móveis
    "peca_mesa_familia": ("Mesa de família (6 lugares)", "Family table (seats 6)", "Mesa familiar (6 lugares)"),
    "peca_mesa_grande": ("Mesa de banquete (8 lugares)", "Banquet table (seats 8)", "Mesa de banquete (8 lugares)"),
    "peca_mesa_vip": ("Mesa VIP de mármore (4 ou 5 lugares)", "VIP marble table (seats 4 or 5)", "Mesa VIP de mármol (4 o 5 lugares)"),
    "peca_cadeira_vip": ("Cadeira VIP de veludo", "VIP velvet chair", "Silla VIP de terciopelo"),
    # quem chega
    "gr_familia_1": ("A família Lima", "The Lima family", "La familia Lima"),
    "gr_familia_2": ("A família Tanaka", "The Tanaka family", "La familia Tanaka"),
    "gr_familia_3": ("A família Batista", "The Batista family", "La familia Batista"),
    "gr_familia_4": ("A família Rossi", "The Rossi family", "La familia Rossi"),
    "gr_amigos_1": ("A turma do futsal", "The futsal crew", "El grupo del futsal"),
    "gr_amigos_2": ("Os amigos do bairro", "The neighborhood friends", "Los amigos del barrio"),
    "gr_amigos_3": ("O pessoal da faculdade", "The college gang", "La gente de la facultad"),
    "gr_trabalho_1": ("O pessoal do escritório", "The office team", "La gente de la oficina"),
    "gr_trabalho_2": ("A equipe da obra", "The construction crew", "El equipo de la construcción"),
    "gr_niver_1": ("A festa de aniversário da Lara", "Lara's birthday party", "La fiesta de cumpleaños de Lara"),
    "gr_niver_2": ("A festa de aniversário do Téo", "Téo's birthday party", "La fiesta de cumpleaños de Téo"),
    "gr_vip_magnata": ("Madame Celeste e o mordomo", "Madame Celeste and her butler", "Madame Celeste y su mayordomo"),
    "gr_vip_artista": ("Luna Estrela e a equipe dela", "Luna Estrela and her entourage", "Luna Estrela y su equipo"),
    "gr_vip_familia": ("A família Monteiro d'Ouro", "The Monteiro d'Ouro family", "La familia Monteiro d'Ouro"),
    "gr_vip_realeza": ("A família real de Valdória", "The royal family of Valdoria", "La familia real de Valdoria"),
    # avisos
    "gr_chegou": ("{nome} chegou: mesa pra {n}!", "{nome}: table for {n}!", "{nome}: ¡mesa para {n}!"),
    "gr_vip_chegou": ("VIP na porta! {nome} quer a mesa VIP. Capricha!", "VIP at the door! {nome} wants the VIP table. Make it special!", "¡VIP en la puerta! {nome} quiere la mesa VIP. ¡Lúcete!"),
    "gr_primeira": ("Fale com a turma na entrada, leve até uma mesa com lugar pra todos e anote o pedido lá.", "Talk to the group at the entrance, lead them to a table with room for everyone and take their order there.", "Habla con el grupo en la entrada, llévalo a una mesa con lugar para todos y toma el pedido allí."),
    "gr_seguindo": ("A turma está te seguindo: escolha uma mesa marcada no chão.", "The group is following you: pick a table marked on the floor.", "El grupo te sigue: elige una mesa marcada en el suelo."),
    "gr_sentou": ("Todos sentados! Vá até a mesa anotar o pedido.", "Everyone is seated! Go to the table and take the order.", "¡Todos sentados! Ve a la mesa a tomar el pedido."),
    "gr_anotado": ("Mesa anotada: {n} pedidos de uma vez.", "Table noted: {n} orders at once.", "Mesa anotada: {n} pedidos de una vez."),
    "gr_desistiu": ("{nome} cansou de esperar e foi embora.", "{nome} got tired of waiting and left.", "{nome} se cansó de esperar y se fue."),
    "gr_grande_demais": ("{nome} foi embora: eram {n} e a maior mesa tem {max} cadeiras. Mesas maiores estão em Móveis.", "{nome} left: they were {n} and your biggest table has {max} chairs. Find bigger tables under Furniture.", "{nome} se fue: eran {n} y tu mesa más grande tiene {max} sillas. Hay mesas más grandes en Muebles."),
    "gr_vip_sem_mesa": ("Uma celebridade passou na porta e não viu mesa VIP. Com a mesa e as cadeiras VIP, ela entra!", "A celebrity walked by and saw no VIP table. With a VIP table and chairs, they'd come in!", "Una celebridad pasó por la puerta y no vio mesa VIP. ¡Con la mesa y las sillas VIP, entra!"),
    "gr_vip_amou": ("{nome} adorou! A reputação da casa subiu.", "{nome} loved it! Your reputation went up.", "¡A {nome} le encantó! La reputación de la casa subió."),
    "gr_equipe_sentou": ("{quem} levou a turma pra mesa.", "{quem} seated the group.", "{quem} llevó al grupo a la mesa."),
    "gr_colega_anotou": ("{quem} anotou o pedido #{n} no balcão.", "{quem} took order #{n} at the counter.", "{quem} tomó el pedido #{n} en el mostrador."),
    # falas
    "gr_fala_esperando": ("Mesa pra {n}, por favor!", "Table for {n}, please!", "¡Mesa para {n}, por favor!"),
    "gr_fala_vip": ("Mesa VIP pra {n}, por gentileza.", "VIP table for {n}, if you please.", "Mesa VIP para {n}, por favor."),
    "gr_fala_seguindo": ("Vamos lá!", "Let's go!", "¡Vamos!"),
    "gr_fala_grande": ("Somos {n}... Não tem mesa grande?", "There are {n} of us... No big table?", "Somos {n}... ¿No hay mesa grande?"),
    "gr_fala_pedir": ("Já escolhemos!", "We're ready to order!", "¡Ya elegimos!"),
    "gr_fala_pedido": ("Pra mesa: {pedidos}.", "For the table: {pedidos}.", "Para la mesa: {pedidos}."),
    # ações
    "gr_acao_levar": ("Levar a turma pra mesa ({n})", "Lead the group to a table ({n})", "Llevar al grupo a la mesa ({n})"),
    "gr_acao_esperar": ("Pedir pra turma esperar na entrada", "Ask the group to wait at the entrance", "Pedir al grupo que espere en la entrada"),
    "gr_acao_sentar": ("Sentar a turma aqui ({n})", "Seat the group here ({n})", "Sentar al grupo aquí ({n})"),
    "gr_acao_anotar": ("Anotar o pedido da mesa ({n})", "Take the table's order ({n})", "Anotar el pedido de la mesa ({n})"),
    "gr_nao_sem_mesa": ("!Nenhuma mesa com {n} cadeiras livres agora", "!No table with {n} free chairs right now", "!Ninguna mesa con {n} sillas libres ahora"),
    "gr_nao_sem_vip": ("!A mesa VIP não tem {n} cadeiras livres agora", "!The VIP table doesn't have {n} free chairs right now", "!La mesa VIP no tiene {n} sillas libres ahora"),
    "gr_nao_cabe": ("!Aqui tem {livres} de {n} lugares", "!Only {livres} of {n} seats here", "!Aquí hay {livres} de {n} lugares"),
    "gr_nao_vip": ("!Esta mesa é só pra VIP", "!This table is for VIPs only", "!Esta mesa es solo para VIP"),
    "gr_nao_quer_vip": ("!Eles querem a mesa VIP", "!They want the VIP table", "!Quieren la mesa VIP"),
    # HUD
    "gr_lugares": ("{n} lugares", "{n} seats", "{n} lugares"),
    "gr_hud_esperando": ("Mesa pra {n}: {nome}", "Table for {n}: {nome}", "Mesa para {n}: {nome}"),
    "gr_hud_pedir": ("Anotar na mesa: {nome}", "Take the order: {nome}", "Anotar en la mesa: {nome}"),
    "coz_fazendo": ("{quem} está fazendo", "{quem} is cooking it", "{quem} lo está haciendo"),
    "coz_falta": ("{quem}: falta {ing}", "{quem}: out of {ing}", "{quem}: falta {ing}"),
    "coz_janela": ("Na janela: leve pro cliente", "At the window: take it out", "En la ventana: llévalo"),
    "coz_nao_sabe": ("{quem} ainda não aprendeu {prato}: esse é com você (ou ensine fazendo).", "{quem} hasn't learned {prato} yet: this one's yours (or teach by cooking it).", "{quem} aún no aprendió {prato}: este es tuyo (o enséñale haciéndolo)."),
    # Mods
    "lab_grupo": ("Chega um grupo", "A group arrives", "Llega un grupo"),
    "lab_grupo_n": ("{n} pessoas", "{n} people", "{n} personas"),
    "lab_vip": ("Chega um VIP", "A VIP arrives", "Llega un VIP"),
}

MOVEIS = {
    "mesa_familia": {"tamanho": [2.0, 0.76, 1.0], "preco": 340, "caixa": "g", "superficie": True},
    "mesa_grande": {"tamanho": [2.6, 0.76, 1.05], "preco": 520, "caixa": "g", "superficie": True},
    "mesa_vip": {"tamanho": [1.9, 0.76, 1.1], "preco": 950, "caixa": "g", "superficie": True, "vip": True},
    "cadeira_vip": {"tamanho": [0.5, 1.2, 0.5], "preco": 190, "caixa": "p", "assento": {"altura": 0.5}},
}
NIVEIS = {"mesa_familia": 2, "mesa_grande": 4, "mesa_vip": 5, "cadeira_vip": 5}

for i, idioma in enumerate(("ptbr", "en", "es")):
    (D / f"textos/grupos_{idioma}.json").write_text(json.dumps({k: v[i] for k, v in T.items()}, ensure_ascii=False, indent=1) + "\n")
(D / "grupos.json").write_text(json.dumps(REGRAS, ensure_ascii=False, indent=1) + "\n")

c = D / "construcao.json"  # mexe só nas quatro peças: o resto do arquivo fica como está
txt = c.read_text()
for m, d in MOVEIS.items():
    peca = {"categoria": "decoracao", "grupo": "salao", "interagivel": False, "bloqueia": True, "movel": True, **d}
    linha = f'    "{m}": {json.dumps(peca, ensure_ascii=False)},\n'
    if f'    "{m}": ' in txt:
        i = txt.index(f'    "{m}": ')
        txt = txt[:i] + linha + txt[txt.index("\n", i) + 1:]
    else:  # do lado dos parecidos
        antes = '    "cadeira_madeira": {' if "superficie" in d else '    "banqueta": {'
        assert antes in txt
        txt = txt.replace(antes, linha + antes, 1)
json.loads(txt)
c.write_text(txt)

p = D / "progressao.json"
s = p.read_text()
if '"mesa_vip"' not in s:
    s = s.replace('    "porta_saloon": 2,', '    ' + "".join(f'"{k}": {n}, ' for k, n in NIVEIS.items()).strip() + '\n    "porta_saloon": 2,', 1)
    json.loads(s)
    p.write_text(s)
print(len(T), "textos,", len(MOVEIS), "móveis")
