#!/usr/bin/env python3
"""Drive-thru (src/loja/drive_thru.gd): a janela no catálogo, os números em config.json ("drive") e os textos dt_* nas três línguas.
Uso: python3 fontes_dados/drive_thru.py"""
import json
from pathlib import Path

D = Path(__file__).resolve().parent.parent / "data"

DRIVE = {
    "_doc": "Drive-thru (src/loja/drive_thru.gd), em segundos. equipe_s: quanto cada cargo espera você antes de atender pelo fone; cozinheiro_s: só com você longe.",
    "primeiro": 30.0, "intervalo": [45, 75], "max_carros": 6, "totem_digital_s": 5.0, "paciencia": 95.0, "queda": 60.0, "chuva": 0.7, "correria": 0.7,
    "equipe_s": {"atendente": 4.0, "garcom": 7.0, "gerente": 8.0}, "cozinheiro_s": 10.0,
}
JANELA = {"movel": True, "obra": True, "unica": True, "grupo": "obra", "caixa": "g", "categoria": "construcao", "cor": "#EFE6D2", "script": "janela_drive",
          "visual_proprio": True, "interagivel": True, "bloqueia": True, "folga_nav": 0.0, "ladrilho": "parede_creme_cozy", "preco": 1500, "charme": 4,
          "tamanho": [1.5, 3.0, 0.15], "porta": {"vao": [1.3, 2.05], "peitoril": 0.95, "janela": {"cor": "#FFF6E6", "perfil": 0.07, "soleira": 0.26}}}
NIVEL = 4

T = {
    "peca_janela_drive": ("Janela do drive-thru", "Drive-thru window", "Ventana del drive-thru"),
    # computador
    "dt_titulo": ("Drive-thru", "Drive-thru", "Drive-thru"),
    "dt_explica": ("Os carros dão a volta na loja, pedem no totem e pegam o pacote na janela. Atendente, garçom e gerente atendem o interfone por você.",
                   "Cars circle the shop, order at the menu board and pick up at the window. Attendants, waiters and managers answer the intercom for you.",
                   "Los autos rodean el local, piden en el tótem y recogen en la ventana. El dependiente, el mesero y el gerente atienden el intercomunicador por ti."),
    "dt_comprar": ("Instalar o drive-thru · R$ {preco}", "Install the drive-thru · R$ {preco}", "Instalar el drive-thru · R$ {preco}"),
    "dt_nivel": ("Drive-thru no nível {n}", "Drive-thru at level {n}", "Drive-thru en el nivel {n}"),
    "dt_instalado_card": ("Instalado. Pra mudar a janela de parede, use a Obra.", "Installed. To move the window to another wall, use Build mode.", "Instalado. Para mover la ventana a otra pared, usa la Obra."),
    "dt_ja_tem": ("A loja já tem um drive-thru.", "The shop already has a drive-thru.", "El local ya tiene un drive-thru."),
    "dt_sem_rua": ("Neste terreno a loja encosta nos vizinhos: não sobra espaço pros carros.", "On this lot the shop is too close to its neighbors: there's no room for cars.", "En este terreno el local está pegado a los vecinos: no queda espacio para los autos."),
    "dt_sem_parede": ("Libere 1,5 m de parede dos lados ou de trás pra janela do drive-thru.", "Clear 1.5 m of side or back wall for the drive-thru window.", "Libera 1,5 m de pared lateral o trasera para la ventana del drive-thru."),
    "dt_so_lados": ("A janela do drive-thru vai numa parede de fora: dos lados ou de trás.", "The drive-thru window goes on an outer wall: the sides or the back.", "La ventana del drive-thru va en una pared exterior: los lados o el fondo."),
    "dt_perto_da_rua": ("Muito perto da rua: os carros precisam de espaço pra pedir antes da janela.", "Too close to the street: cars need room to order before the window.", "Muy cerca de la calle: los autos necesitan espacio para pedir antes de la ventana."),
    "dt_ampliar_perde": ("Atenção: ampliada, a loja encosta nos vizinhos e o drive-thru para de funcionar.", "Heads up: once expanded, the shop reaches its neighbors and the drive-thru stops working.", "Atención: al ampliarla, el local llega a los vecinos y el drive-thru deja de funcionar."),
    # avisos
    "dt_instalado": ("Drive-thru pronto! Os primeiros carros já vêm.", "Drive-thru ready! The first cars are on their way.", "¡Drive-thru listo! Ya vienen los primeros autos."),
    "dt_primeiro": ("Drive-thru: atenda o interfone na janela, faça o pedido e entregue o pacote por ela.", "Drive-thru: answer the intercom at the window, make the order and hand the bag through it.", "Drive-thru: atiende el intercomunicador en la ventana, prepara el pedido y entrega la bolsa por ella."),
    "dt_carro_chegou": ("Carro {cor} no drive-thru: atenda pela janela!", "{cor} car at the drive-thru: answer at the window!", "Auto {cor} en el drive-thru: ¡atiende por la ventana!"),
    "dt_desistiu": ("O carro {cor} cansou de esperar no drive-thru.", "The {cor} car got tired of waiting at the drive-thru.", "El auto {cor} se cansó de esperar en el drive-thru."),
    "dt_abriu": ("Drive-thru aberto.", "Drive-thru open.", "Drive-thru abierto."),
    "dt_fechou": ("Drive-thru fechado: não entra mais carro até você abrir.", "Drive-thru closed: no more cars until you open it.", "Drive-thru cerrado: no entran más autos hasta que lo abras."),
    # ações
    "dt_acao_anotar": ("Atender o interfone", "Answer the intercom", "Atender el intercomunicador"),
    "dt_acao_entregar": ("Entregar no carro (#{n})", "Hand it to the car (#{n})", "Entregar en el auto (#{n})"),
    "dt_acao_fechar": ("Fechar o drive-thru", "Close the drive-thru", "Cerrar el drive-thru"),
    "dt_acao_abrir": ("Abrir o drive-thru", "Open the drive-thru", "Abrir el drive-thru"),
    "dt_nao_e_deste": ("!O #{n} é do carro de trás", "!#{n} is for the next car", "!El #{n} es del auto de atrás"),
    "dt_nao_chegou": ("!Nenhum carro na janela agora", "!No car at the window right now", "!Ningún auto en la ventana ahora"),
    "dt_falta": ("!O carro espera o pedido #{n}", "!The car is waiting for order #{n}", "!El auto espera el pedido #{n}"),
    # falas e placas
    "dt_fala_pedindo": ("Alô? Quero fazer um pedido!", "Hello? I'd like to order!", "¿Hola? ¡Quiero hacer un pedido!"),
    "dt_fala_feliz": ("Rapidinho! Valeu!", "So fast! Thanks!", "¡Rapidísimo! ¡Gracias!"),
    "dt_fala_ok": ("Obrigado, tchau!", "Thanks, bye!", "¡Gracias, chau!"),
    "dt_fala_bravo": ("Isso aqui não é o meu pedido!", "This isn't my order!", "¡Esto no es mi pedido!"),
    "dt_totem": ("PEÇA AQUI", "ORDER HERE", "PIDE AQUÍ"),
    "dt_letreiro_fechado": ("FECHADO", "CLOSED", "CERRADO"),
    "dt_ticket": ("#{n} CARRO · {pedido}", "#{n} CAR · {pedido}", "#{n} AUTO · {pedido}"),
    "dt_hud": ("Carro {cor}", "{cor} car", "Auto {cor}"),
    "dt_cor_vermelho": ("vermelho", "red", "rojo"), "dt_cor_azul": ("azul", "blue", "azul"), "dt_cor_amarelo": ("amarelo", "yellow", "amarillo"),
    "dt_cor_verde": ("verde", "green", "verde"), "dt_cor_branco": ("branco", "white", "blanco"), "dt_cor_roxo": ("roxo", "purple", "morado"),
    "dt_cor_laranja": ("laranja", "orange", "naranja"),
    # Mods
    "lab_drive": ("Carro no drive-thru", "Car at the drive-thru", "Auto en el drive-thru"),
    "lab_drive_instalar": ("Instalar o drive-thru", "Install the drive-thru", "Instalar el drive-thru"),
}

for i, idioma in enumerate(("ptbr", "en", "es")):
    (D / f"textos/drive_{idioma}.json").write_text(json.dumps({k: v[i] for k, v in T.items()}, ensure_ascii=False, indent=1) + "\n")


def por_linha(arq, chave, linha, antes):
    """Troca a linha da chave ou põe uma nova antes de `antes`; o resto do arquivo fica como está."""
    p = D / arq
    txt = p.read_text()
    if chave in txt:
        i = txt.index(chave)
        txt = txt[:i] + linha + txt[txt.index("\n", i):]
    else:
        assert antes in txt, antes
        txt = txt.replace(antes, linha + "\n" + antes, 1)
    json.loads(txt)
    p.write_text(txt)


por_linha("construcao.json", '    "janela_drive": ', f'    "janela_drive": {json.dumps(JANELA, ensure_ascii=False)},', '    "vitrine_loja": ')
por_linha("config.json", '  "drive": ', f'  "drive": {json.dumps(DRIVE, ensure_ascii=False)},', '  "especial_casa": ')
por_linha("progressao.json", '    "janela_drive": ', f'    "janela_drive": {NIVEL},', '    "porta_saloon": 2,')
print(len(T), "textos")
