#!/usr/bin/env python3
"""Catálogo da loja de tecnologia: escreve data/varejo/tecnologia.json. Rode de novo depois de mexer aqui.

Mesmo formato de esportes.py. Marcas, consoles e jogos são inventados. Nome do tipo e descrição ficam nos textos
(vtipo_<tipo>, vdesc_<tipo>, em data/textos/tecnologia_*.json); nome próprio de produto não se traduz.
O preço é o do jogo (celular bom custa como uma bicicleta da loja de esportes), não o da vida real.
"""
import niveis
import json
import os

from esportes import FATIAS, RAIZ, escrever

# --- Tipos: a forma (modelo 3D) e como se expõe e guarda ------------------------------------------
# onde: que móvel mostra. mesa, vidro, gancho e grande são os mesmos dos móveis de esportes (gôndola, vitrine...); tela,
# console e jogo são dos móveis daqui.
TELA, CONSOLE, JOGO, MESA, VIDRO, GANCHO, GRANDE = "tela console jogo mesa vidro gancho grande".split()
T = {}


def tipo(ids, onde, categoria, vol=1, cap=6, **k):
    for i in ids.split():
        T[i] = {"onde": onde, "categoria": categoria, "grade": "unico", "vol": vol, "cap": cap, **k}


tipo("pc_gamer pc_escritorio gabinete_vazio cadeira_gamer", GRANDE, "aparelhos", vol=6, cap=1)
tipo("pc_tudo_junto notebook notebook_gamer tablet tablet_infantil", TELA, "aparelhos", vol=3, cap=1)
tipo("monitor_basico monitor_gamer monitor_curvo tv_smart", TELA, "aparelhos", vol=4, cap=1)
tipo("celular_basico celular_top celular_dobravel celular_tijolo relogio_smart", VIDRO, "aparelhos", cap=4)
tipo("console_moderno console_fliper console_portatil", CONSOLE, "aparelhos", vol=3, cap=1)
tipo("mini_pc roteador", MESA, "aparelhos", vol=2, cap=4)
tipo("processador", VIDRO, "pecas_pc", cap=4)
tipo("placa_video placa_video_tripla", VIDRO, "pecas_pc", vol=2, cap=2)
tipo("placa_mae fonte_pc cooler_torre placa_captura", MESA, "pecas_pc", vol=2, cap=4)
tipo("water_cooler", MESA, "pecas_pc", vol=2, cap=2)
tipo("memoria_ram ssd pasta_termica", GANCHO, "pecas_pc")
tipo("teclado_mecanico kit_teclado_mouse caixa_som luz_anel", MESA, "perifericos", vol=2, cap=2)
tipo("mouse_gamer webcam", MESA, "perifericos", cap=6)
tipo("headset microfone", MESA, "perifericos", vol=2, cap=3)
tipo("mousepad", GANCHO, "perifericos")
tipo("controle controle_fliper", MESA, "perifericos", vol=2, cap=3)
tipo("volante_corrida", MESA, "perifericos", vol=4, cap=1)
tipo("jogo_aventura jogo_corrida jogo_esporte jogo_terror jogo_fofo jogo_luta cartucho", JOGO, "games")
tipo("jogo_colecionador", JOGO, "games", vol=2, cap=3)
tipo("capinha pelicula cabo_usb carregador fone_bluetooth pen_drive bateria_portatil", GANCHO, "acessorios")
tipo("mochila_notebook", MESA, "acessorios", vol=2, cap=2)
T["gabinete_vazio"]["categoria"] = "pecas_pc"
T["cadeira_gamer"]["categoria"] = "perifericos"

MARCAS = {
    "faisca": ["Faísca", "#F2A21B"], "trovoada": ["Trovoada", "#6A4BD8"], "pixelim": ["Pixelim", "#1FA7C4"],
    "cutuca": ["Cutuca", "#E4572E"], "caramelo": ["Caramelo", "#C98A3F"], "jabuti": ["Jabuti", "#4E8F3A"],
    "zuada": ["Zuada", "#D93A7C"], "tatu": ["Tatu-Bola", "#7A6A5C"], "orbita": ["Órbita", "#22283A"], "fliper": ["Fliper", "#C9302C"],
}

P = {}


def prod(id_, nome, tp, marca, setor, nivel, qual, preco, cores, tags="", publico="adulto", peso=3, **k):
    P[id_] = {"nome": nome, "tipo": tp, "marca": marca, "setor": setor, "nivel": nivel, "qual": qual, "custo": 0, "preco": preco,
              "cores": [c.split("/") for c in cores.split()], "tags": tags.split(), "publico": publico, "peso": peso, **k}


# cores que se repetem: preto e roxo, branco e ciano, grafite e laranja
PR, BC, GL, PT = "#23252D/#7B5BF0", "#F2F3F5/#27C4D9", "#4A4F5C/#F08A24", "#23252D/#E4572E"

# --- Celulares e relógio
C = "celulares"
prod("jabuti_devagar", "Jabuti Devagarinho", "celular_basico", "jabuti", C, 4, 1, 189, "#4E8F3A/#F2F3F5 #23252D/#8C93A3 #2F6FD6/#F2F3F5", "bateria resistente", peso=5)
prod("caramelo_mini", "Caramelo Filhote", "celular_basico", "caramelo", C, 4, 2, 329, "#C98A3F/#F7E9CF #F27BB0/#F2F3F5", "leve camera", peso=4)
prod("caramelo_max", "Caramelo Vira-Lata Max", "celular_top", "caramelo", C, 5, 3, 629, "#C98A3F/#23252D #23252D/#C98A3F #F2F3F5/#C9CED6", "camera rapido", peso=4)
prod("orbita_lua", "Órbita Lua 9", "celular_top", "orbita", C, 7, 3, 749, "#22283A/#7B5BF0 #C9CED6/#27C4D9", "camera rapido tela_bonita", peso=3)
prod("orbita_dobra", "Órbita Marmita", "celular_dobravel", "orbita", C, 9, 3, 949, "#22283A/#27C4D9 #6A4BD8/#F2F3F5", "tela_bonita estiloso", peso=2)
prod("tijolao", "Jabuti Tijolão", "celular_tijolo", "jabuti", C, 4, 1, 99, "#4A4F5C/#8FD14F #2F6FD6/#F2F3F5 #D9382E/#F2F3F5", "bateria facil", peso=4)
prod("relogio_puxao", "Pixelim Puxão de Orelha", "relogio_smart", "pixelim", C, 5, 2, 189, "#23252D/#27C4D9 #F27BB0/#F2F3F5", "impermeavel pratico", peso=3)

# --- Acessórios de celular e cabos
A = "cabos"
prod("capa_casco", "Tatu-Bola Casco", "capinha", "tatu", A, 4, 1, 25, "#7A6A5C/#F2B33D #27C4D9/#F2F3F5 #F27BB0/#F2F3F5 #23252D/#8FD14F", "protecao", peso=5)
prod("capa_brilho", "Caramelo Capa Coleira", "capinha", "caramelo", A, 5, 2, 45, "#C98A3F/#D9382E #6A4BD8/#F7C531", "protecao estiloso", peso=3)
prod("pelicula_escudo", "Tatu-Bola Pele Dura", "pelicula", "tatu", A, 4, 1, 19, "#27C4D9/#F2F3F5", "protecao", peso=5)
prod("cabo_eterno", "Tatu-Bola Cabo Eterno", "cabo_usb", "tatu", A, 4, 1, 22, "#F2F3F5/#27C4D9 #23252D/#E4572E #F27BB0/#F2F3F5", "resistente", peso=5)
prod("cabo_cadarco", "Faísca Cadarço Turbo", "cabo_usb", "faisca", A, 5, 2, 39, "#F2A21B/#23252D #6A4BD8/#F2F3F5", "rapido resistente", peso=3)
prod("carregador_faisca", "Faísca Tomada Feliz", "carregador", "faisca", A, 4, 1, 45, "#F2F3F5/#F2A21B #23252D/#F2A21B", "rapido", peso=4)
prod("fone_grilo", "Zuada Grilo", "fone_bluetooth", "zuada", A, 4, 1, 79, "#F2F3F5/#D93A7C #23252D/#27C4D9 #F27BB0/#F2F3F5", "sem_fio pratico", peso=5)
prod("fone_cigarra", "Zuada Cigarra Pro", "fone_bluetooth", "zuada", A, 6, 3, 189, "#23252D/#C9CED6 #F2F3F5/#C98A3F", "sem_fio som_bom", peso=3)
prod("pen_chaveiro", "Tatu-Bola Guarda-Tudo", "pen_drive", "tatu", A, 4, 1, 29, "#D9382E/#F2F3F5 #2F6FD6/#F2F3F5 #23252D/#8FD14F", "pratico", peso=4)
prod("bateria_marmita", "Faísca Quentinha", "bateria_portatil", "faisca", A, 4, 1, 65, "#23252D/#F2A21B #F2F3F5/#27C4D9", "bateria pratico", peso=4)
prod("bateria_tijolo", "Trovoada Reserva Moral", "bateria_portatil", "trovoada", A, 6, 2, 119, PR, "bateria resistente", peso=2)
prod("mochila_note", "Tatu-Bola Mochila Casulo", "mochila_notebook", "tatu", A, 5, 2, 119, "#4A4F5C/#27C4D9 #23252D/#E4572E", "protecao espacoso", peso=3)
prod("roteador_antena", "Pixelim Chapéu de Antena", "roteador", "pixelim", A, 5, 1, 159, "#23252D/#27C4D9 #F2F3F5/#D9382E", "rapido facil", peso=4)

# --- Periféricos
R = "perifericos"
prod("teclado_toc", "Cutuca Toc-Toc", "teclado_mecanico", "cutuca", R, 4, 2, 149, PT + " " + BC + " #F2B8CF/#F2F3F5", "resistente estiloso", peso=5)
prod("teclado_trovao", "Trovoada Granizo", "teclado_mecanico", "trovoada", R, 6, 3, 259, PR + " #F2F3F5/#7B5BF0", "rapido profissional", peso=3)
prod("kit_repartir", "Jabuti Kit Repartição", "kit_teclado_mouse", "jabuti", R, 4, 1, 59, "#23252D/#8C93A3 #F2F3F5/#4E8F3A", "sem_fio confortavel", peso=4)
prod("mouse_cutuca", "Cutuca Dedinho", "mouse_gamer", "cutuca", R, 4, 1, 65, PT + " " + BC + " #F27BB0/#F2F3F5", "leve aderente", peso=5)
prod("mouse_raio", "Trovoada Relâmpago", "mouse_gamer", "trovoada", R, 6, 3, 169, PR + " #F2F3F5/#7B5BF0", "leve rapido profissional", peso=3)
prod("mousepad_tapete", "Cutuca Tapetão", "mousepad", "cutuca", R, 4, 1, 35, "#6A4BD8/#27C4D9 #23252D/#E4572E #F27BB0/#F7C531", "antiderrapante", peso=4)
prod("headset_zuada", "Zuada Orelhão", "headset", "zuada", R, 4, 2, 139, "#23252D/#D93A7C #F2F3F5/#27C4D9 #6A4BD8/#F7C531", "confortavel som_bom", peso=5)
prod("headset_estudio", "Zuada Orelhão Estúdio", "headset", "zuada", R, 7, 3, 289, "#23252D/#C9CED6 #C98A3F/#23252D", "som_bom profissional", peso=2)
prod("webcam_olho", "Pixelim Zoião", "webcam", "pixelim", R, 4, 1, 89, "#23252D/#27C4D9 #F2F3F5/#F27BB0", "pratico camera", peso=3)
prod("microfone_galo", "Zuada Canta-Galo", "microfone", "zuada", R, 5, 2, 199, "#23252D/#E4572E #F27BB0/#F2F3F5", "som_bom profissional", peso=3)
prod("som_paredinha", "Zuada Paredinha", "caixa_som", "zuada", R, 4, 1, 99, PR + " #C98A3F/#23252D", "som_bom", peso=3)
prod("luz_anel_halo", "Pixelim Auréola", "luz_anel", "pixelim", R, 5, 1, 79, "#23252D/#F2F3F5 #F27BB0/#F2F3F5", "ajustavel", peso=3)
prod("cadeira_trono", "Trovoada Trono", "cadeira_gamer", "trovoada", R, 6, 2, 489, PR + " #23252D/#D9382E #F2F3F5/#F27BB0", "confortavel ajustavel", peso=3)

# --- Consoles e controles
G = "consoles"
prod("orbita_one", "Órbita One", "console_moderno", "orbita", G, 4, 3, 649, "#F2F3F5/#27C4D9 #22283A/#7B5BF0", "rapido tela_bonita", peso=5)
prod("fliper_64k", "Fliper 64K", "console_fliper", "fliper", G, 4, 1, 259, "#8C8577/#C9302C #4A4F5C/#F7C531", "das_antigas facil", peso=5)
prod("fliper_bolso", "Fliper de Bolso", "console_portatil", "fliper", G, 5, 2, 349, "#C9302C/#F7E9CF #6A4BD8/#F7C531 #27C4D9/#F2F3F5", "leve das_antigas", "infantil", peso=4)
prod("controle_one", "Órbita Volta", "controle", "orbita", G, 4, 2, 129, "#F2F3F5/#27C4D9 #22283A/#7B5BF0 #D9382E/#F2F3F5 #F27BB0/#F2F3F5", "sem_fio confortavel", peso=5)
prod("controle_64k", "Fliper Manche", "controle_fliper", "fliper", G, 4, 1, 59, "#23252D/#C9302C #8C8577/#F7C531", "das_antigas resistente", peso=3)
prod("volante_vovo", "Cutuca Volante da Firma", "volante_corrida", "cutuca", G, 6, 2, 399, "#23252D/#D9382E", "profissional", peso=2)

# --- Jogos (mídia física; os cartuchos são do Fliper 64K)
J = "games"
prod("lendas_garoa", "Lendas da Garoa", "jogo_aventura", "orbita", J, 4, 3, 129, "#2F6F7E/#F7C531", "historia", peso=5)
prod("assalto_brejo", "O Sapo que Roubou a Lua", "jogo_aventura", "orbita", J, 5, 2, 99, "#4E8F3A/#F7E9CF", "historia engracado", peso=3)
prod("kart_vovo", "Kart da Vovó", "jogo_corrida", "orbita", J, 4, 2, 89, "#F27BB0/#F7C531", "engracado pra_galera", "infantil", peso=5)
prod("motoboy_noturno", "Motoboy Noturno", "jogo_corrida", "orbita", J, 6, 2, 99, "#22283A/#E4572E", "dificil", peso=3)
prod("craque_varzea", "Craque de Várzea 27", "jogo_esporte", "orbita", J, 4, 2, 119, "#1F8A4C/#F2F3F5", "pra_galera", peso=5)
prod("peteca_mundial", "Peteca Mundial", "jogo_esporte", "orbita", J, 5, 1, 59, "#F08A24/#F2F3F5", "engracado pra_galera", "infantil", peso=2)
prod("assombracao_302", "Assombração do 302", "jogo_terror", "orbita", J, 4, 2, 89, "#3B1F4A/#8FD14F", "assustador historia", peso=4)
prod("fazendinha_marte", "Fazendinha em Marte", "jogo_fofo", "orbita", J, 4, 2, 79, "#E4572E/#8FD14F", "relaxante", "infantil", peso=4)
prod("padaria_gatos", "Padaria dos Gatos", "jogo_fofo", "orbita", J, 5, 1, 59, "#F7C9A0/#6A4BD8", "relaxante engracado", "infantil", peso=4)
prod("boleto_final", "Boleto Final", "jogo_luta", "orbita", J, 4, 3, 129, "#C9302C/#F7C531", "dificil engracado", peso=4)
prod("capivara_ninja", "Capivara Ninja", "jogo_luta", "orbita", J, 6, 2, 99, "#7A4E2D/#27C4D9", "pra_galera engracado", peso=3)
prod("pega_pipa", "Pega-Pipa", "cartucho", "fliper", J, 4, 1, 39, "#2F6FD6/#F7C531", "das_antigas facil", "infantil", peso=4)
prod("jacare_elevador", "Jacaré no Elevador", "cartucho", "fliper", J, 4, 1, 45, "#4E8F3A/#E4572E", "das_antigas dificil", peso=4)
prod("nave_mae", "Nave Mãe, Filha Nave", "cartucho", "fliper", J, 5, 2, 69, "#23252D/#27C4D9", "das_antigas dificil", peso=3)
prod("boleto_colecao", "Boleto Final: 12 Parcelas", "jogo_colecionador", "orbita", J, 7, 3, 249, "#C9302C/#E2AC3C", "edicao_rara", peso=2)
prod("fliper_colecao", "Fliper: Caixa das Antigas", "jogo_colecionador", "fliper", J, 6, 2, 189, "#8C8577/#C9302C", "edicao_rara das_antigas", peso=2)

# --- Notebooks e tablets
N = "portateis"
prod("note_jabuti", "Jabuti Casco 14", "notebook", "jabuti", N, 5, 1, 429, "#8C93A3/#4E8F3A #23252D/#4E8F3A", "bateria resistente", peso=5)
prod("note_caramelo", "Caramelo Latido Air", "notebook", "caramelo", N, 6, 2, 689, "#C9CED6/#C98A3F #F2B8CF/#F2F3F5", "leve bateria", peso=4)
prod("note_trovoada", "Trovoada Temporal 17", "notebook_gamer", "trovoada", N, 8, 3, 1090, "#23252D/#7B5BF0 #23252D/#D9382E", "rapido tela_bonita profissional", peso=3)
prod("tablet_pixelim", "Pixelim Prancheta", "tablet", "pixelim", N, 5, 2, 349, "#C9CED6/#27C4D9 #23252D/#8C93A3", "tela_bonita leve", peso=4)
prod("tablet_joaninha", "Pixelim Joaninha", "tablet_infantil", "pixelim", N, 5, 1, 229, "#D9382E/#23252D #27C4D9/#F7C531", "resistente facil", "infantil", peso=4)

# --- Computadores prontos
K = "computadores"
prod("pc_repartir", "Jabuti Repartição", "pc_escritorio", "jabuti", K, 6, 1, 459, "#23252D/#4E8F3A #F2F3F5/#8C93A3", "resistente", peso=4)
prod("pc_faisca", "Faísca Estopim", "pc_gamer", "faisca", K, 6, 2, 790, "#23252D/#F2A21B #F2F3F5/#27C4D9", "rapido estiloso", peso=5)
prod("pc_trovoada", "Trovoada Ciclone", "pc_gamer", "trovoada", K, 8, 3, 1190, PR + " #F2F3F5/#F27BB0", "rapido profissional", peso=3)
prod("pc_tudo", "Caramelo Tudo Junto", "pc_tudo_junto", "caramelo", K, 6, 2, 749, "#F2F3F5/#C98A3F #2F6FD6/#F2F3F5", "facil tela_bonita", peso=3)
prod("pc_lancheira", "Jabuti Lancheira", "mini_pc", "jabuti", K, 6, 1, 299, "#23252D/#8FD14F #F2F3F5/#8C93A3", "leve pratico", peso=3)

# --- Monitores e TV
M = "monitores"
prod("mon_janelinha", "Pixelim Janelinha", "monitor_basico", "pixelim", M, 6, 1, 249, "#23252D/#8C93A3 #F2F3F5/#27C4D9", "pratico", peso=5)
prod("mon_vulto", "Trovoada Vulto 165", "monitor_gamer", "trovoada", M, 6, 2, 449, PR + " #23252D/#D9382E", "rapido tela_bonita", peso=5)
prod("mon_banana", "Pixelim Banana", "monitor_curvo", "pixelim", M, 8, 3, 690, "#23252D/#27C4D9 #F2F3F5/#7B5BF0", "tela_bonita profissional", peso=3)
prod("tv_sofa", "Pixelim Cinemão", "tv_smart", "pixelim", M, 7, 2, 590, "#23252D/#C9CED6", "tela_bonita facil", peso=4)

# --- Componentes
O = "componentes"
prod("cpu_pavio", "Faísca Pavio 5", "processador", "faisca", O, 7, 1, 279, "#F2A21B/#23252D", "economico", peso=4)
prod("cpu_busca", "Faísca Busca-Pé 9", "processador", "faisca", O, 8, 3, 549, "#D9382E/#F7C531", "rapido profissional", peso=3)
prod("mobo_terreiro", "Faísca Terreiro", "placa_mae", "faisca", O, 7, 2, 289, "#23252D/#F2A21B #F2F3F5/#27C4D9", "resistente", peso=4)
prod("ram_dupla", "Trovoada Dupla Caipira", "memoria_ram", "trovoada", O, 7, 2, 149, "#6A4BD8/#27C4D9 #23252D/#D9382E", "rapido", peso=5)
prod("ssd_ligeiro", "Faísca Ligeirinho", "ssd", "faisca", O, 7, 2, 169, "#F2A21B/#23252D #27C4D9/#23252D", "rapido silencioso", peso=5)
prod("fonte_usina", "Faísca Usina 650", "fonte_pc", "faisca", O, 7, 2, 219, "#23252D/#F2A21B", "resistente silencioso", peso=4)
prod("cooler_leque", "Trovoada Leque", "cooler_torre", "trovoada", O, 7, 1, 119, "#23252D/#7B5BF0 #F2F3F5/#27C4D9", "silencioso", peso=4)
prod("wc_bica", "Trovoada Bica d'Água", "water_cooler", "trovoada", O, 8, 3, 389, PR + " #F2F3F5/#27C4D9", "silencioso estiloso", peso=3)
prod("pasta_manteiga", "Faísca Manteiga Fria", "pasta_termica", "faisca", O, 7, 1, 19, "#F2A21B/#C9CED6", "pratico", peso=4)
prod("gab_aquario", "Trovoada Aquário", "gabinete_vazio", "trovoada", O, 7, 2, 289, "#23252D/#C9CED6 #F2F3F5/#C9CED6 #F27BB0/#F2F3F5", "espacoso estiloso", peso=3)

# --- Placas de vídeo
V = "placas"
prod("gpu_garoa", "Trovoada Garoa 4G", "placa_video", "trovoada", V, 7, 1, 349, "#23252D/#8C93A3", "economico", peso=5)
prod("gpu_pancada", "Trovoada Pancada 8G", "placa_video", "trovoada", V, 8, 2, 629, "#F2F3F5/#7B5BF0 #23252D/#27C4D9", "rapido", peso=4)
prod("gpu_diluvio", "Trovoada Dilúvio 16G", "placa_video_tripla", "trovoada", V, 9, 3, 1090, "#23252D/#7B5BF0 #F2F3F5/#27C4D9", "rapido profissional", peso=3)
prod("captura_flagra", "Pixelim Flagra", "placa_captura", "pixelim", V, 7, 2, 249, "#23252D/#D9382E", "pratico profissional", peso=3)

SETORES = {
    "celulares": [4, 0, "#1FA7C4"], "cabos": [4, 0, "#D9822B"], "perifericos": [4, 0, "#E4572E"], "games": [4, 0, "#C9302C"], "consoles": [4, 0, "#6A4BD8"],
    "portateis": [5, 400, "#4E8F3A"], "computadores": [6, 600, "#3D5A99"], "monitores": [6, 450, "#0E9AA7"], "componentes": [7, 550, "#B07A12"], "placas": [7, 800, "#D93A7C"],
}

FORNECEDORES = {
    "tomada_central": {"nome": "Tomada Central", "nivel": 4, "prazo": 1, "mult": 1.0, "minimo": 0, "frete": 15, "pechincha": 0.10, "cor": "#1FA7C4",
                       "marcas": ["jabuti", "caramelo", "tatu", "faisca", "zuada", "cutuca", "pixelim"]},
    "ja_chegou": {"nome": "Já Chegou Express", "nivel": 4, "prazo": 0, "mult": 1.16, "minimo": 0, "frete": 25, "pechincha": 0.04, "cor": "#E4572E",
                  "marcas": ["jabuti", "caramelo", "tatu", "faisca", "zuada", "cutuca", "pixelim", "trovoada", "orbita", "fliper"]},
    "bau_fliper": {"nome": "Baú do Fliper", "nivel": 4, "prazo": 1, "mult": 0.98, "minimo": 0, "frete": 20, "pechincha": 0.09, "cor": "#C9302C",
                   "marcas": ["fliper", "orbita"]},
    "atacadao_bits": {"nome": "Atacadão dos Bits", "nivel": 5, "prazo": 2, "mult": 0.84, "minimo": 900, "frete": 0, "pechincha": 0.06, "cor": "#4E8F3A",
                      "marcas": ["jabuti", "tatu", "faisca", "zuada", "cutuca", "pixelim", "fliper"]},
    "solda_forte": {"nome": "Solda Forte Componentes", "nivel": 6, "prazo": 1, "mult": 0.96, "minimo": 200, "frete": 25, "pechincha": 0.10, "cor": "#F2A21B",
                    "marcas": ["trovoada", "faisca"]},
    "cargueiro_lunar": {"nome": "Cargueiro Lunar", "nivel": 7, "prazo": 3, "mult": 0.92, "minimo": 700, "frete": 40, "pechincha": 0.12, "cor": "#22283A",
                        "marcas": ["orbita", "caramelo", "trovoada"]},
}

# verba: multiplica quanto a pessoa traz no bolso (aparelho custa mais que camiseta)
PERFIS = {
    "gamer": {"peso": 5, "setores": {"games": 4, "consoles": 4, "perifericos": 5, "computadores": 3, "placas": 3, "monitores": 2}, "gosto": 2.4, "preco": 0.7, "ajuda": 0.35, "itens": 1.6, "paciencia": 50, "verba": 1.4},
    "estudante": {"peso": 5, "setores": {"cabos": 5, "celulares": 3, "portateis": 4, "perifericos": 2, "games": 2}, "gosto": 1.4, "preco": 1.2, "ajuda": 0.45, "itens": 1.6, "paciencia": 55, "verba": 1.2},
    "streamer": {"peso": 3, "setores": {"perifericos": 7, "placas": 2, "monitores": 3, "celulares": 1}, "gosto": 2.7, "preco": 0.5, "ajuda": 0.5, "itens": 1.9, "paciencia": 40, "verba": 1.4},
    "vovo": {"peso": 4, "setores": {"games": 4, "consoles": 3, "celulares": 4, "portateis": 2, "cabos": 1}, "gosto": 1.8, "preco": 0.8, "ajuda": 0.95, "itens": 1.3, "paciencia": 75, "verba": 1.4},
    "tecnico": {"peso": 3, "setores": {"componentes": 8, "placas": 4, "cabos": 3, "perifericos": 1}, "gosto": 2.0, "preco": 1.0, "ajuda": 0.15, "itens": 2.2, "paciencia": 50, "verba": 1.3},
    "cacador_cartucho": {"peso": 2, "setores": {"games": 7, "consoles": 5}, "gosto": 2.6, "preco": 0.4, "ajuda": 0.4, "itens": 1.8, "paciencia": 60, "verba": 1.3},
    "home_office": {"peso": 4, "setores": {"computadores": 4, "portateis": 4, "monitores": 4, "perifericos": 3, "cabos": 2, "celulares": 1}, "gosto": 2.1, "preco": 0.8, "ajuda": 0.6, "itens": 1.6, "paciencia": 50, "verba": 1.5},
    "familia": {"peso": 3, "setores": {"celulares": 3, "portateis": 3, "consoles": 3, "games": 3, "monitores": 2}, "gosto": 1.5, "preco": 1.2, "ajuda": 0.6, "itens": 1.8, "paciencia": 65, "verba": 1.4},
    "tela_quebrada": {"peso": 4, "setores": {"celulares": 6, "cabos": 6}, "gosto": 1.9, "preco": 0.9, "ajuda": 0.5, "itens": 1.6, "paciencia": 45, "verba": 1.4},
}

LOTES = {TELA: 2, CONSOLE: 2, JOGO: 5, MESA: 3, VIDRO: 2, GANCHO: 6, GRANDE: 1}
for _p in P.values():
    _p["custo"] = round(_p["preco"] * next(f for ate, f in FATIAS if _p["preco"] < ate))
    _p["lote"] = 1 if _p["custo"] >= 200 else LOTES[T[_p["tipo"]]["onde"]]

doc = {
    "_doc": "Gerado por fontes_dados/tecnologia.py (mexa lá). Loja de tecnologia: tipos (forma, onde se expõe), produtos, marcas, setores, "
            "fornecedores e perfis de freguês. Tudo inventado. Mesmo formato de esportes.json, sem times.",
    "inicial": {"setores": [s for s, v in SETORES.items() if v[1] == 0], "verba": 2200,
                "vitrine": ["fliper_64k", "jabuti_devagar", "caramelo_mini", "caramelo_max", "tijolao", "relogio_puxao", "orbita_one", "note_jabuti", "pc_faisca", "mon_vulto", "fliper_bolso", "tablet_pixelim", "mon_janelinha", "pc_repartir", "tv_sofa", "tablet_joaninha",
                            "note_caramelo", "pc_tudo", "cadeira_trono", "note_trovoada", "mon_banana", "pc_trovoada"]},
    "grades": {"unico": {"U": 1}}, "marcas": {k: {"nome": v[0], "cor": v[1]} for k, v in MARCAS.items()},
    "setores": {k: {"nivel": v[0], "preco": v[1], "cor": v[2]} for k, v in SETORES.items()},
    "tipos": T, "produtos": P, "fornecedores": FORNECEDORES, "perfis": PERFIS,
    "numeros": {
        "_doc": "O que cada número faz: veja esportes.json.",
        "ritmo": 15.0, "max_clientes": 12, "demanda": 0.34, "liquida": 0.25, "estoque_base": 40, "por_estante": 90, "elasticidade": 2.0, "converte": 0.42, "converte_ajuda": 0.3, "margem_min": 0.6, "margem_max": 1.6,
        "atende_base": 7, "atende_por_nota": 0.20, "caixa_base": 16, "caixa_por_nota": 0.45, "repoe_base": 14, "repoe_por_nota": 0.5,
        "guarda_base": 20, "guarda_por_nota": 0.7},
}
assert all(p["tipo"] in T and p["setor"] in SETORES for p in P.values())
assert set(T) == {p["tipo"] for p in P.values()}, set(T) - {p["tipo"] for p in P.values()}
assert all(any(p["marca"] in f["marcas"] for f in FORNECEDORES.values()) for p in P.values())


if __name__ == "__main__":
    with open(os.path.join(RAIZ, "data", "varejo", "tecnologia.json"), "w", encoding="utf-8") as f:
        f.write(escrever(niveis.loja("tecnologia", doc)))
    print(len(P), "produtos,", len(T), "tipos,", len(SETORES), "setores,", len(FORNECEDORES), "fornecedores")
