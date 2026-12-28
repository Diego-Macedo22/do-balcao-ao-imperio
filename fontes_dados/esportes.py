#!/usr/bin/env python3
"""Catálogo da loja de esportes: escreve data/varejo/esportes.json. Rode de novo depois de mexer aqui.

Marcas, times e fornecedores são inventados. Nome do tipo e descrição ficam nos textos (vtipo_<tipo>, vdesc_<tipo>);
nome próprio de produto, marca e time não se traduz.
"""
import niveis
import json
import os

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# --- Tipos: a forma (modelo 3D) e como se expõe, prova e guarda -----------------------------------
# onde: que móvel mostra (calcado, cabide, gancho, mesa, bola, peso, vidro, raquete, grande, bike). dobrado: também
# fica bem dobrado na mesa. grade: tamanhos. prova: banco (calçado) ou provador (roupa). vol: espaço no estoque.
CALC, CAB, GAN, MESA, BOLA, PESO, VIDRO, RAQ, GRANDE, BIKE = "calcado cabide gancho mesa bola peso vidro raquete grande bike".split()
T = {}


def tipo(ids, onde, categoria, grade="unico", prova="", vol=1, cap=6, **k):
    for i in ids.split():
        T[i] = {"onde": onde, "categoria": categoria, "grade": grade, "vol": vol, "cap": cap, **({"prova": prova} if prova else {}), **k}


tipo("chuteira_campo chuteira_society tenis_futsal tenis_corrida tenis_basquete tenis_treino tenis_casual tenis_quadra bota_trilha "
     "sapatilha_bike", CALC, "calcados", "calcado", "banco", cap=0)
tipo("chinelo_slide", CALC, "calcados", "calcado", cap=0)
tipo("camisa_time_lisa camisa_time_listras camisa_time_faixa camisa_time_chevron camisa_time_metades camisa_time_aros", CAB, "roupas",
     "roupa", "provador", dobrado=True)
tipo("camiseta_treino regata_basquete regata_corrida top_fitness camisa_ciclismo jaqueta_corta_vento agasalho calcao short_corrida "
     "bermuda_basquete calca_treino legging bermuda_ciclismo maio sunga kimono", CAB, "roupas", "roupa", "provador", dobrado=True)
for x in ("agasalho", "jaqueta_corta_vento", "kimono"):
    T[x]["cap"] = 4
tipo("meiao meias_kit caneleira luva_goleiro manguito munhequeira testeira luva_treino luva_ciclismo bandagem protetor_bucal "
     "cinto_corrida touca oculos_natacao elasticos corda_pular bomba_bola kit_ferramentas bandeira_torcida cachecol_torcida",
     GAN, "acessorios", cap=8)
for x in ("meiao", "luva_goleiro", "luva_treino", "luva_ciclismo"):
    T[x]["grade"] = "pmg"
tipo("bone garrafa garrafa_termica lanterna_camping capacete_bike capacete_skate capacete_luta luva_boxe peteca tubo_bolas_tenis cones "
     "raquetes_mesa caneleira_peso", MESA, "acessorios", cap=5)
tipo("bolsa_treino mochila_esportiva mochila_trilha", MESA, "acessorios", cap=3, vol=2)
tipo("relogio oculos_esportivo", VIDRO, "acessorios", cap=3)
tipo("bola_campo bola_futsal bola_basquete bola_volei bola_futebol_americano", BOLA, "bolas", cap=5, vol=2)
tipo("halter kettlebell anilha", PESO, "equipamentos", "peso", cap=4, vol=2)
tipo("raquete_tenis raquete_beach", RAQ, "equipamentos", cap=3)
tipo("prancha_natacao nadadeira", GAN, "equipamentos", cap=4)
tipo("skate patins", MESA, "equipamentos", cap=2, vol=2)
T["patins"].update(grade="calcado", prova="banco")
T["nadadeira"]["grade"] = "pmg"
tipo("barra colchonete rolo_liberacao bola_pilates saco_pancada barraca saco_dormir cadeira_dobravel rede_gol", GRANDE, "equipamentos",
     cap=2, vol=4)
tipo("bicicleta_mtb bicicleta_urbana bicicleta_infantil", BIKE, "equipamentos", "aro", cap=1, vol=8)

GRADES = {  # tamanho: quanto sai (a grade de compra e a procura seguem isso)
    "unico": {"U": 1},
    "pmg": {"P": 3, "M": 4, "G": 3},
    "roupa": {"P": 2, "M": 4, "G": 3, "GG": 2},
    "calcado": {"34": 1, "36": 2, "38": 3, "40": 4, "42": 3, "44": 1},
    "peso": {"2 kg": 3, "5 kg": 4, "10 kg": 3},
    "aro": {"M": 3, "G": 2},
}

MARCAS = {  # qual: 1 básica, 2 boa, 3 de ponta
    "garra7": ["Garra 7", "#D9382E"], "tupa": ["Tupã", "#1F7A4D"], "vendaval": ["Vendaval", "#2F6FD6"],
    "quadranova": ["Quadra Nova", "#F08A24"], "jacauna": ["Jacaúna", "#0E9AA7"], "ferragil": ["Ferragil", "#4A4F5C"],
    "punho": ["Punho Cerrado", "#A3231F"], "pedaleiro": ["Pedaleiro", "#E3B21B"], "serrana": ["Serrana", "#6B7F3A"],
    "basica": ["Básica+", "#8C93A3"], "aurora": ["Aurora Street", "#8A4FD0"], "orbita": ["Órbita", "#22283A"],
}

P = {}


def prod(id_, nome, tp, marca, esporte, setor, nivel, qual, custo, preco, cores, tags="", publico="adulto", peso=3, **k):
    P[id_] = {"nome": nome, "tipo": tp, "marca": marca, "esporte": esporte, "setor": setor, "nivel": nivel, "qual": qual,
              "custo": custo, "preco": preco, "cores": [c.split("/") for c in cores.split()], "tags": tags.split(), "publico": publico,
              "peso": peso, **k}


# --- Futebol
F = ("futebol", "futebol")
prod("raio_campo", "Vendaval Raio", "chuteira_campo", "vendaval", *F, 5, 1, 62, 129, "#2F6FD6/#FFD23F #1E1E24/#4BE0C4", "leve")
prod("arisca_campo", "Garra 7 Arisca", "chuteira_campo", "garra7", *F, 6, 2, 112, 219, "#D9382E/#FFFFFF #F5F5F5/#D9382E", "leve aderente")
prod("trovao_pro", "Tupã Trovão Pro", "chuteira_campo", "tupa", *F, 8, 3, 205, 389, "#1F7A4D/#F7E463 #F27BB0/#22283A", "leve aderente profissional", peso=2)
prod("terrao", "Quadra Nova Terrão", "chuteira_society", "quadranova", *F, 5, 1, 46, 99, "#F08A24/#1E1E24 #1E1E24/#F5F5F5", "resistente", peso=4)
prod("rebote_society", "Vendaval Rebote", "chuteira_society", "vendaval", *F, 7, 2, 98, 189, "#8FD14F/#22283A #2F6FD6/#FFFFFF", "aderente")
prod("salao", "Quadra Nova Salão", "tenis_futsal", "quadranova", *F, 5, 1, 58, 119, "#F5F5F5/#D9382E #1E1E24/#FFD23F", "antiderrapante")
prod("pivo", "Garra 7 Pivô", "tenis_futsal", "garra7", *F, 7, 2, 110, 209, "#D9382E/#FFD23F #2F6FD6/#FFFFFF", "antiderrapante amortecido")
prod("bola_copa", "Garra 7 Copa", "bola_campo", "garra7", *F, 5, 1, 42, 89, "#FFFFFF/#D9382E #FFFFFF/#2F6FD6", "resistente", peso=5)
prod("bola_oficial", "Tupã Oficial", "bola_campo", "tupa", *F, 7, 3, 122, 229, "#FFFFFF/#1F7A4D #FFE45C/#22283A", "profissional", peso=2)
prod("bola_salao", "Quadra Nova 62", "bola_futsal", "quadranova", *F, 6, 1, 37, 79, "#FF9F1C/#22283A #FFFFFF/#8A4FD0", "resistente")
prod("meiao_copa", "Garra 7 Meião Copa", "meiao", "garra7", *F, 5, 1, 9, 24, "#D9382E/#FFFFFF #FFFFFF/#22283A #2F6FD6/#FFFFFF", "respiravel", peso=4)
prod("caneleira_casco", "Garra 7 Casco", "caneleira", "garra7", *F, 5, 1, 16, 39, "#1E1E24/#D9382E #FFFFFF/#2F6FD6", "protecao leve")
prod("calcao_varzea", "Quadra Nova Várzea", "calcao", "quadranova", *F, 5, 1, 19, 45, "#22283A/#FFFFFF #D9382E/#FFFFFF #1F7A4D/#FFFFFF", "respiravel")
prod("luva_paredao", "Tupã Paredão", "luva_goleiro", "tupa", *F, 6, 2, 45, 99, "#8FD14F/#22283A #F08A24/#FFFFFF", "aderente protecao", peso=2)
prod("cones_treino", "Quadra Nova Cones", "cones", "quadranova", *F, 6, 1, 21, 49, "#F08A24/#FFFFFF", "treino", peso=1)
prod("bomba_mao", "Quadra Nova Sopro", "bomba_bola", "quadranova", *F, 5, 1, 11, 29, "#D9382E/#1E1E24", "pratico", peso=2)
prod("mini_trave", "Quadra Nova Golzinho", "rede_gol", "quadranova", *F, 7, 2, 85, 159, "#FFFFFF/#D9382E", "desmontavel", "infantil", peso=1)

# --- Corrida
C = ("corrida", "corrida")
prod("passada", "Vendaval Passada", "tenis_corrida", "vendaval", *C, 5, 1, 88, 169, "#2F6FD6/#FFFFFF #F27BB0/#FFFFFF", "amortecido", peso=5)
prod("brisa", "Vendaval Brisa 2", "tenis_corrida", "vendaval", *C, 6, 2, 152, 279, "#8FD14F/#22283A #1E1E24/#FF7A3D", "amortecido leve", peso=4)
prod("orbita_zero", "Órbita Zero G", "tenis_corrida", "orbita", *C, 9, 3, 305, 549, "#F5F5F5/#FF4F6D #22283A/#4BE0C4", "amortecido leve profissional", peso=2)
prod("regata_vento", "Vendaval Regata Vento", "regata_corrida", "vendaval", *C, 5, 1, 24, 55, "#4BE0C4/#22283A #FF7A3D/#FFFFFF", "respiravel leve")
prod("short_vento", "Vendaval Short Vento", "short_corrida", "vendaval", *C, 5, 1, 26, 59, "#22283A/#4BE0C4 #2F6FD6/#FFFFFF", "respiravel leve")
prod("jaqueta_garoa", "Vendaval Garoa", "jaqueta_corta_vento", "vendaval", *C, 7, 2, 92, 179, "#FFD23F/#22283A #2F6FD6/#FFFFFF", "impermeavel leve", peso=2)
prod("cronos", "Órbita Cronos", "relogio", "orbita", *C, 8, 3, 210, 399, "#22283A/#FF7A3D #F5F5F5/#4BE0C4", "gps impermeavel", peso=2)
prod("ritmo", "Básica+ Ritmo", "relogio", "basica", *C, 6, 1, 46, 99, "#1E1E24/#8FD14F #2F6FD6/#FFFFFF", "impermeavel", peso=2)
prod("cinto_folego", "Vendaval Fôlego", "cinto_corrida", "vendaval", *C, 6, 1, 21, 49, "#1E1E24/#FF7A3D", "leve pratico", peso=2)
prod("testeira_suor", "Básica+ Testeira", "testeira", "basica", *C, 5, 1, 7, 19, "#FFFFFF/#D9382E #22283A/#4BE0C4", "respiravel", peso=2)
prod("bone_trote", "Vendaval Trote", "bone", "vendaval", *C, 5, 1, 23, 55, "#2F6FD6/#FFFFFF #F5F5F5/#22283A", "respiravel leve")
prod("garrafa_gole", "Básica+ Gole", "garrafa", "basica", *C, 5, 1, 11, 29, "#4BE0C4/#22283A #FF7A3D/#FFFFFF #8A4FD0/#FFFFFF", "pratico", peso=4)

# --- Academia
A = ("academia", "academia")
prod("tenis_forca", "Ferragil Base", "tenis_treino", "ferragil", *A, 6, 2, 118, 219, "#4A4F5C/#FFD23F #F5F5F5/#4A4F5C", "estavel resistente")
prod("camiseta_seca", "Básica+ Seca Rápido", "camiseta_treino", "basica", *A, 5, 1, 17, 42, "#22283A/#FFFFFF #D9382E/#FFFFFF #2F6FD6/#FFFFFF #F5F5F5/#8C93A3", "respiravel", peso=5)
prod("camiseta_foco", "Jacaúna Foco", "camiseta_treino", "jacauna", *A, 7, 2, 36, 79, "#0E9AA7/#22283A #8A4FD0/#FFFFFF", "respiravel leve")
prod("top_firme", "Jacaúna Firme", "top_fitness", "jacauna", *A, 5, 2, 31, 75, "#F27BB0/#22283A #22283A/#0E9AA7", "sustentacao", peso=4)
prod("legging_mare", "Jacaúna Maré", "legging", "jacauna", *A, 5, 2, 42, 99, "#22283A/#F27BB0 #0E9AA7/#22283A #6B2D5C/#FFFFFF", "elastico respiravel", peso=5)
prod("calca_aquece", "Básica+ Aquece", "calca_treino", "basica", *A, 6, 1, 38, 85, "#22283A/#FFFFFF #8C93A3/#22283A", "confortavel")
prod("halter_hexa", "Ferragil Hexa", "halter", "ferragil", *A, 5, 1, 24, 55, "#4A4F5C/#FFD23F #D9382E/#1E1E24", "resistente", peso=4)
prod("kettlebell_sino", "Ferragil Sino", "kettlebell", "ferragil", *A, 6, 2, 44, 95, "#4A4F5C/#D9382E #2F6FD6/#1E1E24", "resistente")
prod("anilha_disco", "Ferragil Disco", "anilha", "ferragil", *A, 7, 1, 31, 69, "#1E1E24/#D9382E #1E1E24/#2F6FD6", "resistente", peso=2)
prod("barra_reta", "Ferragil Barra Reta", "barra", "ferragil", *A, 8, 2, 128, 239, "#C9CED6/#1E1E24", "resistente profissional", peso=1)
prod("caneleira_areia", "Ferragil Areia", "caneleira_peso", "ferragil", *A, 6, 1, 25, 55, "#8A4FD0/#1E1E24 #1E1E24/#F27BB0", "ajustavel", peso=2)
prod("elastico_trio", "Jacaúna Trio", "elasticos", "jacauna", *A, 5, 1, 15, 39, "#F27BB0/#4BE0C4 #FFD23F/#D9382E", "elastico pratico")
prod("tapete_calma", "Jacaúna Calma", "colchonete", "jacauna", *A, 5, 1, 32, 75, "#8A4FD0/#FFFFFF #0E9AA7/#FFFFFF", "antiderrapante confortavel")
prod("corda_salto", "Punho Cerrado Salto", "corda_pular", "punho", *A, 5, 1, 13, 35, "#D9382E/#1E1E24 #1E1E24/#8FD14F", "pratico")
prod("rolo_alivio", "Jacaúna Alívio", "rolo_liberacao", "jacauna", *A, 7, 2, 37, 79, "#FF7A3D/#22283A #0E9AA7/#22283A", "recuperacao", peso=2)
prod("bola_equilibrio", "Jacaúna Equilíbrio", "bola_pilates", "jacauna", *A, 7, 1, 34, 79, "#F27BB0/#FFFFFF #2F6FD6/#FFFFFF", "resistente", peso=2)
prod("luva_pegada", "Ferragil Pegada", "luva_treino", "ferragil", *A, 6, 1, 18, 42, "#1E1E24/#D9382E #1E1E24/#F27BB0", "protecao aderente", peso=2)
prod("bolsa_vestiario", "Básica+ Vestiário", "bolsa_treino", "basica", *A, 6, 1, 45, 99, "#22283A/#FF7A3D #8C93A3/#22283A", "resistente espacoso", peso=2)
prod("munhequeira_firme", "Ferragil Firme", "munhequeira", "ferragil", *A, 5, 1, 8, 22, "#D9382E/#FFFFFF #22283A/#FFFFFF", "ajustavel", peso=2)

# --- Quadra (basquete e vôlei)
B = ("basquete", "quadra")
V = ("volei", "quadra")
prod("enterrada", "Aurora Enterrada", "tenis_basquete", "aurora", *B, 6, 2, 175, 319, "#D9382E/#1E1E24 #FFFFFF/#8A4FD0", "amortecido estavel", peso=4)
prod("orbita_alta", "Órbita Alta", "tenis_basquete", "orbita", *B, 9, 3, 320, 579, "#22283A/#FFD23F #4BE0C4/#F27BB0", "amortecido leve profissional", peso=2)
prod("bola_rua", "Quadra Nova Rua", "bola_basquete", "quadranova", *B, 6, 1, 44, 95, "#E2712B/#1E1E24 #8A4FD0/#FFD23F", "resistente", peso=4)
prod("bola_arena", "Aurora Arena", "bola_basquete", "aurora", *B, 8, 3, 118, 219, "#C75B1E/#F5E6C8", "aderente profissional", peso=2)
prod("bermuda_garrafao", "Aurora Garrafão", "bermuda_basquete", "aurora", *B, 6, 1, 36, 79, "#1E1E24/#D9382E #2F6FD6/#FFD23F", "respiravel")
prod("manguito_arremesso", "Aurora Arremesso", "manguito", "aurora", *B, 6, 1, 14, 35, "#1E1E24/#FFFFFF #FFFFFF/#D9382E", "elastico", peso=2)
prod("cortada", "Quadra Nova Cortada", "tenis_quadra", "quadranova", *V, 6, 2, 105, 199, "#FFFFFF/#2F6FD6 #0E9AA7/#FFD23F", "antiderrapante leve")
prod("bola_saque", "Tupã Saque", "bola_volei", "tupa", *V, 6, 2, 52, 109, "#FFD23F/#2F6FD6 #FFFFFF/#D9382E", "macio", peso=4)
prod("bola_oval", "Aurora Oval", "bola_futebol_americano", "aurora", "futebol_americano", "quadra", 8, 2, 62, 129, "#8A4B2A/#FFFFFF", "aderente", peso=1)

# --- Moda esportiva
M = ("casual", "moda")
prod("esquina", "Aurora Esquina", "tenis_casual", "aurora", *M, 6, 2, 125, 239, "#F5F5F5/#8A4FD0 #1E1E24/#F5F5F5 #F2E3C6/#1F7A4D", "confortavel estiloso", peso=5)
prod("basico_branco", "Básica+ Dia a Dia", "tenis_casual", "basica", *M, 6, 1, 64, 129, "#F5F5F5/#8C93A3 #22283A/#FFFFFF", "confortavel", peso=4)
prod("agasalho_retro", "Aurora Retrô 88", "agasalho", "aurora", *M, 6, 2, 98, 199, "#8A4FD0/#FFD23F #1F7A4D/#F5F5F5", "estiloso confortavel", peso=3)
prod("slide_folga", "Básica+ Folga", "chinelo_slide", "basica", *M, 6, 1, 19, 49, "#1E1E24/#FFFFFF #2F6FD6/#FFFFFF #F27BB0/#FFFFFF", "confortavel", peso=4)
prod("bone_muro", "Aurora Muro", "bone", "aurora", *M, 6, 2, 34, 79, "#1E1E24/#8A4FD0 #F2E3C6/#D9382E", "estiloso")
prod("meias_trio", "Básica+ Trio", "meias_kit", "basica", *M, 6, 1, 13, 32, "#FFFFFF/#22283A #22283A/#FFD23F", "confortavel", peso=4)
prod("mochila_aula", "Aurora Corre", "mochila_esportiva", "aurora", *M, 6, 2, 68, 139, "#8A4FD0/#1E1E24 #22283A/#FF7A3D", "espacoso resistente")
prod("oculos_vento", "Órbita Visor", "oculos_esportivo", "orbita", *M, 8, 3, 98, 199, "#1E1E24/#FF7A3D #FFFFFF/#2F6FD6", "protecao leve", peso=2)

# --- Torcida (as camisas são geradas dos times)
prod("bandeira", "Bandeira da Torcida", "bandeira_torcida", "basica", "futebol", "torcida", 6, 1, 14, 39, "#1F7A4D/#FFD23F #1E1E24/#FFFFFF #D9382E/#1E1E24 #2F6FD6/#FFFFFF", "estiloso", peso=3)
prod("cachecol", "Cachecol da Torcida", "cachecol_torcida", "basica", "futebol", "torcida", 6, 1, 18, 45, "#D9382E/#FFFFFF #1F7A4D/#FFFFFF #1E1E24/#FFFFFF #2F6FD6/#D9382E", "confortavel", peso=3)

# --- Raquetes
prod("raquete_lob", "Quadra Nova Lob", "raquete_tenis", "quadranova", "tenis", "raquetes", 7, 1, 92, 189, "#2F6FD6/#FFFFFF #D9382E/#1E1E24", "leve", peso=3)
prod("raquete_ace", "Órbita Ace", "raquete_tenis", "orbita", "tenis", "raquetes", 9, 3, 265, 489, "#22283A/#8FD14F", "leve profissional", peso=1)
prod("raquete_areia", "Jacaúna Areia", "raquete_beach", "jacauna", "beach_tennis", "raquetes", 7, 2, 130, 249, "#0E9AA7/#FFD23F #F27BB0/#22283A", "leve resistente", peso=4)
prod("mesa_kit", "Quadra Nova Pingue", "raquetes_mesa", "quadranova", "tenis_mesa", "raquetes", 7, 1, 28, 65, "#D9382E/#1E1E24", "pratico", "infantil", peso=3)
prod("peteca_praca", "Tupã Praça", "peteca", "tupa", "peteca", "raquetes", 7, 1, 12, 32, "#FFFFFF/#D9382E #FFFFFF/#1F7A4D", "leve", "infantil", peso=2)
prod("bolas_tenis", "Quadra Nova Set", "tubo_bolas_tenis", "quadranova", "tenis", "raquetes", 7, 1, 17, 39, "#D7F03F/#2F6FD6", "resistente", peso=4)

# --- Natação
N = ("natacao", "natacao")
prod("maio_raia", "Jacaúna Raia", "maio", "jacauna", *N, 7, 2, 44, 99, "#22283A/#0E9AA7 #8A4FD0/#F27BB0", "secagem elastico", peso=4)
prod("sunga_raia", "Jacaúna Turma", "sunga", "jacauna", *N, 7, 1, 24, 59, "#2F6FD6/#FFFFFF #1E1E24/#0E9AA7", "secagem elastico", peso=4)
prod("oculos_raia", "Jacaúna Mergulho", "oculos_natacao", "jacauna", *N, 7, 1, 19, 49, "#0E9AA7/#1E1E24 #F27BB0/#FFFFFF", "antiembacante", peso=5)
prod("touca_raia", "Jacaúna Touca", "touca", "jacauna", *N, 7, 1, 8, 25, "#D9382E/#FFFFFF #2F6FD6/#FFFFFF #FFD23F/#22283A", "elastico", peso=4)
prod("prancha_raia", "Jacaúna Prancha", "prancha_natacao", "jacauna", *N, 7, 1, 21, 49, "#0E9AA7/#FFD23F #F27BB0/#FFFFFF", "flutua", "infantil", peso=2)
prod("nadadeira_raia", "Jacaúna Impulso", "nadadeira", "jacauna", *N, 8, 2, 43, 89, "#2F6FD6/#1E1E24 #FF7A3D/#1E1E24", "elastico", peso=2)

# --- Lutas
L = ("artes_marciais", "lutas")
prod("kimono_dojo", "Punho Cerrado Dojô", "kimono", "punho", *L, 8, 2, 112, 219, "#FFFFFF/#1E1E24 #2F6FD6/#FFFFFF", "resistente", peso=4)
prod("luva_boxe_round", "Punho Cerrado Round", "luva_boxe", "punho", "boxe", "lutas", 8, 2, 70, 149, "#D9382E/#FFFFFF #1E1E24/#FFD23F", "protecao resistente", peso=5)
prod("bandagem_round", "Punho Cerrado Bandagem", "bandagem", "punho", "boxe", "lutas", 8, 1, 9, 25, "#D9382E/#1E1E24 #1E1E24/#FFFFFF", "elastico protecao", peso=4)
prod("bucal_round", "Punho Cerrado Bucal", "protetor_bucal", "punho", "boxe", "lutas", 8, 1, 8, 25, "#2F6FD6/#FFFFFF #D9382E/#FFFFFF", "protecao", peso=3)
prod("capacete_round", "Punho Cerrado Guarda", "capacete_luta", "punho", "boxe", "lutas", 9, 2, 82, 169, "#D9382E/#1E1E24 #1E1E24/#D9382E", "protecao", peso=2)
prod("saco_round", "Punho Cerrado Gigante", "saco_pancada", "punho", "boxe", "lutas", 9, 2, 140, 269, "#1E1E24/#D9382E", "resistente", peso=1)

# --- Ciclismo
I = ("ciclismo", "ciclismo")
prod("bike_trilha", "Pedaleiro Trilheira", "bicicleta_mtb", "pedaleiro", *I, 9, 2, 560, 980, "#D9382E/#1E1E24 #1F7A4D/#FFD23F", "resistente", peso=3)
prod("bike_cidade", "Pedaleiro Calçadão", "bicicleta_urbana", "pedaleiro", *I, 9, 1, 430, 760, "#4BE0C4/#F2E3C6 #22283A/#FF7A3D", "confortavel", peso=3)
prod("bike_infantil", "Pedaleiro Rodinha", "bicicleta_infantil", "pedaleiro", *I, 9, 1, 205, 389, "#F27BB0/#FFFFFF #2F6FD6/#FFD23F", "seguro", "infantil", peso=3, grade="unico")
prod("capacete_pedal", "Pedaleiro Casco", "capacete_bike", "pedaleiro", *I, 9, 1, 52, 109, "#FFD23F/#1E1E24 #FFFFFF/#D9382E", "protecao leve", peso=5)
prod("luva_pedal", "Pedaleiro Punho", "luva_ciclismo", "pedaleiro", *I, 9, 1, 20, 49, "#1E1E24/#FFD23F", "protecao respiravel", peso=3)
prod("camisa_pedal", "Pedaleiro Pelotão", "camisa_ciclismo", "pedaleiro", *I, 9, 2, 62, 129, "#FFD23F/#1E1E24 #D9382E/#FFFFFF", "respiravel secagem", peso=3)
prod("bermuda_pedal", "Pedaleiro Acolchoada", "bermuda_ciclismo", "pedaleiro", *I, 9, 2, 58, 119, "#1E1E24/#FFD23F #1E1E24/#FFFFFF", "elastico confortavel", peso=3)
prod("sapatilha_pedal", "Pedaleiro Clique", "sapatilha_bike", "pedaleiro", *I, 10, 3, 165, 309, "#1E1E24/#D9382E #FFFFFF/#1E1E24", "leve profissional", peso=2)
prod("ferramentas_pedal", "Pedaleiro Resgate", "kit_ferramentas", "pedaleiro", *I, 9, 1, 29, 65, "#D9382E/#1E1E24", "pratico", peso=3)

# --- Aventura
G = ("aventura", "aventura")
prod("bota_serra", "Serrana Mantiqueira", "bota_trilha", "serrana", *G, 10, 2, 158, 299, "#8A5A33/#F08A24 #4A4F5C/#8FD14F", "impermeavel resistente", peso=4)
prod("mochila_serra", "Serrana Travessia", "mochila_trilha", "serrana", *G, 10, 2, 122, 239, "#6B7F3A/#F08A24 #2F6FD6/#1E1E24", "impermeavel espacoso", peso=3)
prod("barraca_serra", "Serrana Refúgio", "barraca", "serrana", *G, 10, 2, 175, 339, "#F08A24/#4A4F5C #6B7F3A/#F2E3C6", "impermeavel desmontavel", peso=3)
prod("lanterna_serra", "Serrana Vaga-lume", "lanterna_camping", "serrana", *G, 10, 1, 33, 75, "#D9382E/#1E1E24 #6B7F3A/#1E1E24", "recarregavel", peso=4)
prod("termica_serra", "Serrana Geada", "garrafa_termica", "serrana", *G, 10, 1, 38, 85, "#6B7F3A/#C9CED6 #22283A/#C9CED6", "termico resistente", peso=4)
prod("saco_serra", "Serrana Casulo", "saco_dormir", "serrana", *G, 10, 1, 72, 149, "#2F6FD6/#F08A24 #6B7F3A/#F2E3C6", "termico", peso=2)
prod("cadeira_serra", "Serrana Prosa", "cadeira_dobravel", "serrana", *G, 10, 1, 48, 99, "#D9382E/#4A4F5C #0E9AA7/#4A4F5C", "desmontavel confortavel", peso=3)

# --- Skate e patins
K = ("skate", "skate")
prod("skate_ladeira", "Aurora Ladeira", "skate", "aurora", *K, 11, 2, 118, 229, "#8A4FD0/#FFD23F #FF4F6D/#22283A", "resistente estiloso", peso=5)
prod("patins_orla", "Aurora Orla", "patins", "aurora", "patins", "skate", 11, 2, 150, 289, "#F27BB0/#FFFFFF #1E1E24/#4BE0C4", "ajustavel", peso=4)
prod("capacete_ladeira", "Aurora Casco", "capacete_skate", "aurora", *K, 11, 1, 49, 99, "#1E1E24/#8A4FD0 #4BE0C4/#1E1E24", "protecao", peso=4)

# --- Times: [nome, onde, desenho da camisa, casa, fora, nível, força 1..5, esporte]. Escudo e uniforme próprios (escudo: forma+símbolo).
TIMES = {}


def time(id_, nome, liga, desenho, casa, fora, nivel, forca, escudo, esporte="futebol", torcida=3):
    TIMES[id_] = {"nome": nome, "liga": liga, "desenho": desenho, "casa": casa.split("/"), "fora": fora.split("/"), "nivel": nivel,
                  "forca": forca, "escudo": escudo.split("/"), "esporte": esporte, "torcida": torcida}


time("timao", "Timão Paulista", "br", "faixa", "#F5F5F5/#1E1E24", "#1E1E24/#F5F5F5", 5, 4, "redondo/leme", torcida=6)
time("rubro", "Rubro-Negro Carioca", "br", "aros", "#C4242B/#1E1E24", "#F5F5F5/#C4242B", 5, 5, "escudo/asa", torcida=7)
time("verdao", "Verdão Paulistano", "br", "chevron", "#14663F/#F5F5F5", "#F5F5F5/#14663F", 5, 5, "redondo/folha", torcida=6)
time("tricolor", "Tricolor da Capital", "br", "faixa", "#F5F5F5/#C4242B", "#C4242B/#1E1E24", 5, 4, "losango/coroa", torcida=5)
time("peixe", "Peixe Litorâneo", "br", "lisa", "#F5F5F5/#1E1E24", "#1E1E24/#F5F5F5", 5, 3, "escudo/peixe", torcida=4)
time("raposa", "Raposa das Alterosas", "br", "chevron", "#1D4FA8/#F5F5F5", "#F5F5F5/#1D4FA8", 6, 4, "redondo/estrela", torcida=4)
time("galo", "Galo da Serra", "br", "listras", "#1E1E24/#F5F5F5", "#F5F5F5/#1E1E24", 6, 4, "escudo/crista", torcida=4)
time("guaiba", "Vermelho do Guaíba", "br", "metades", "#C4242B/#F5F5F5", "#F5F5F5/#C4242B", 6, 3, "redondo/sol", torcida=3)
time("pampas", "Azul dos Pampas", "br", "listras", "#3E8FD0/#1E1E24", "#F5F5F5/#3E8FD0", 6, 3, "losango/lanca", torcida=3)
time("leao_ilha", "Leão da Ilha Grande", "br", "aros", "#C4242B/#E0B021", "#1E1E24/#E0B021", 7, 2, "escudo/juba", torcida=3)
time("dende", "Tricolor do Dendê", "br", "metades", "#1D4FA8/#C4242B", "#F5F5F5/#1D4FA8", 7, 3, "redondo/onda", torcida=3)
time("jangada", "Jangada do Mucuripe", "br", "faixa", "#1D4FA8/#C4242B", "#F5F5F5/#C4242B", 7, 3, "losango/vela", torcida=3)
time("corsarios", "Corsários de Lisvânia", "int", "metades", "#8E1B2E/#14663F", "#F5F5F5/#8E1B2E", 8, 4, "redondo/leme", torcida=3)
time("dragoes", "Dragões de Avelar", "int", "listras", "#F5F5F5/#3AA7A3", "#3AA7A3/#22283A", 8, 3, "escudo/asa", torcida=2)
time("touros", "Touros de Andaluz", "int", "chevron", "#E0B021/#8E1B2E", "#22283A/#E0B021", 8, 5, "losango/coroa", torcida=4)
time("lordes", "Lordes de Kingsbury", "int", "lisa", "#6B2D8C/#E0B021", "#F5F5F5/#6B2D8C", 8, 5, "escudo/coroa", torcida=4)
time("vespas", "Vespas de Lombardina", "int", "listras", "#E0B021/#22283A", "#F5F5F5/#E0B021", 9, 4, "redondo/asa", torcida=3)
time("aguias", "Águias de Rheinmark", "int", "faixa", "#22283A/#FF7A3D", "#FF7A3D/#22283A", 9, 5, "escudo/asa", torcida=3)
time("samurais", "Samurais de Kiyomori", "int", "aros", "#1B3E7A/#F27BB0", "#F5F5F5/#1B3E7A", 9, 3, "redondo/sol", torcida=2)
time("selecao", "Seleção Canarinha FC", "sel", "chevron", "#FFD91A/#1F8A4C", "#1D4FA8/#FFD91A", 7, 5, "escudo/estrela", torcida=7)
time("cometas", "Cometas do Planalto", "basq", "", "#6B2D8C/#FFD23F", "#F5F5F5/#6B2D8C", 6, 4, "redondo/estrela", "basquete", 4)
time("botos", "Botos de Manaus", "basq", "", "#0E9AA7/#F27BB0", "#22283A/#0E9AA7", 6, 3, "redondo/onda", "basquete", 3)
time("trovoes", "Trovões de Oakvale", "basq", "", "#1E1E24/#E2712B", "#F5F5F5/#E2712B", 8, 5, "losango/lanca", "basquete", 4)

for i, t in TIMES.items():
    br, basq = t["liga"] == "br", t["esporte"] == "basquete"
    prod("camisa_" + i, t["nome"], "regata_basquete" if basq else "camisa_time_" + t["desenho"], "aurora" if basq else ("orbita" if t["liga"] == "int" else "tupa"),
         t["esporte"], "quadra" if basq else ("futebol" if t["nivel"] == 5 else "torcida"), t["nivel"], 2 if br or basq else 3,
         *((68, 149) if basq else (74, 159) if br else (98, 209)), "/".join(t["casa"]) + " " + "/".join(t["fora"]), "respiravel oficial", peso=t["torcida"] / 2, time=i)

SETORES = {  # corredor da loja: o que abre junto, em que nível e quanto custa
    "futebol": [5, 0, "#1F7A4D"], "corrida": [5, 0, "#2F6FD6"], "academia": [5, 350, "#4A4F5C"], "torcida": [6, 300, "#D9382E"],
    "quadra": [6, 450, "#F08A24"], "moda": [6, 400, "#8A4FD0"], "raquetes": [7, 450, "#0E9AA7"], "natacao": [7, 400, "#3AA7E0"],
    "lutas": [8, 550, "#A3231F"], "ciclismo": [9, 900, "#E3B21B"], "aventura": [10, 800, "#6B7F3A"], "skate": [11, 600, "#FF4F6D"],
}

FORNECEDORES = {  # mult: sobre o custo do catálogo. rel: desconto máximo pela parceria. pechincha: até onde aceita baixar.
    "meio_campo": {"nome": "Distribuidora Meio-Campo", "nivel": 5, "prazo": 1, "mult": 1.0, "minimo": 0, "frete": 15, "pechincha": 0.10, "cor": "#1F7A4D",
                   "marcas": ["garra7", "tupa", "quadranova", "vendaval", "basica"]},
    "rota_express": {"nome": "Rota Sport Express", "nivel": 5, "prazo": 0, "mult": 1.16, "minimo": 0, "frete": 25, "pechincha": 0.04, "cor": "#2F6FD6",
                     "marcas": ["garra7", "tupa", "quadranova", "vendaval", "basica", "jacauna", "ferragil", "aurora", "punho", "pedaleiro", "serrana"]},
    "ferro_forte": {"nome": "Ferro Forte Equipamentos", "nivel": 5, "prazo": 1, "mult": 0.98, "minimo": 0, "frete": 30, "pechincha": 0.09, "cor": "#4A4F5C",
                    "marcas": ["ferragil", "jacauna", "punho"]},
    "atacadao": {"nome": "Atacadão do Esporte", "nivel": 6, "prazo": 2, "mult": 0.84, "minimo": 700, "frete": 0, "pechincha": 0.06, "cor": "#D9382E",
                 "marcas": ["garra7", "quadranova", "vendaval", "basica", "ferragil", "jacauna", "punho", "aurora"]},
    "rua_nova": {"nome": "Rua Nova Streetwear", "nivel": 6, "prazo": 1, "mult": 0.97, "minimo": 150, "frete": 15, "pechincha": 0.08, "cor": "#8A4FD0",
                 "marcas": ["aurora", "basica"]},
    "orbita_import": {"nome": "Órbita Importadora", "nivel": 8, "prazo": 3, "mult": 1.0, "minimo": 600, "frete": 40, "pechincha": 0.12, "cor": "#22283A",
                      "marcas": ["orbita", "tupa"]},
    "pedal_serra": {"nome": "Pedal & Serra", "nivel": 9, "prazo": 2, "mult": 0.95, "minimo": 300, "frete": 45, "pechincha": 0.10, "cor": "#6B7F3A",
                    "marcas": ["pedaleiro", "serrana"]},
}

PERFIS = {  # setores: o que procura. gosto: 1 quer barato, 3 quer o melhor. preco: quanto o preço pesa. ajuda: chance de chamar vendedor.
    "torcedor": {"peso": 5, "setores": {"futebol": 3, "torcida": 5}, "gosto": 2, "preco": 0.8, "ajuda": 0.35, "itens": 1.3, "paciencia": 60, "time": True},
    "boleiro": {"peso": 5, "setores": {"futebol": 8}, "gosto": 1.8, "preco": 1.0, "ajuda": 0.55, "itens": 1.6, "paciencia": 55},
    "corredor": {"peso": 4, "setores": {"corrida": 8}, "gosto": 2.3, "preco": 0.7, "ajuda": 0.7, "itens": 1.5, "paciencia": 60},
    "academia": {"peso": 4, "setores": {"academia": 8, "corrida": 1}, "gosto": 1.8, "preco": 0.9, "ajuda": 0.3, "itens": 1.8, "paciencia": 50},
    "moda": {"peso": 4, "setores": {"moda": 7, "torcida": 1, "corrida": 1}, "gosto": 2.2, "preco": 0.7, "ajuda": 0.4, "itens": 1.6, "paciencia": 45},
    "atleta": {"peso": 2, "setores": {"quadra": 4, "corrida": 2, "lutas": 2, "natacao": 2, "raquetes": 2}, "gosto": 2.8, "preco": 0.4, "ajuda": 0.6, "itens": 1.7, "paciencia": 50},
    "familia": {"peso": 4, "setores": {"futebol": 2, "natacao": 3, "raquetes": 2, "ciclismo": 2, "moda": 2, "skate": 1}, "gosto": 1.4, "preco": 1.2, "ajuda": 0.6, "itens": 2.0, "paciencia": 65},
    "ciclista": {"peso": 2, "setores": {"ciclismo": 9}, "gosto": 2.4, "preco": 0.6, "ajuda": 0.65, "itens": 1.6, "paciencia": 60},
    "aventureiro": {"peso": 2, "setores": {"aventura": 9}, "gosto": 2.3, "preco": 0.7, "ajuda": 0.5, "itens": 1.8, "paciencia": 65},
    "galera": {"peso": 3, "setores": {"skate": 6, "quadra": 4, "moda": 3}, "gosto": 1.8, "preco": 1.0, "ajuda": 0.3, "itens": 1.4, "paciencia": 40},
}

# manequim: o que veste em cima e embaixo (calça comprida, kimono e maiô não caem bem nele)
for _t in T:
    if _t.startswith(("camisa_", "regata_")) or _t in ("camiseta_treino", "jaqueta_corta_vento", "agasalho"):
        T[_t]["parte"] = "cima"
    elif _t in ("calcao", "short_corrida", "bermuda_basquete", "bermuda_ciclismo"):
        T[_t]["parte"] = "baixo"

# --- Quanto custa no atacado e em lote de quantos -----------------------------------------------------
# Artigo esportivo é caro também pra quem vende: o lojista fica com 28 a 42% da etiqueta (as marcas caras deixam menos).
# O fornecedor vende lote fechado: 5 camisas, 4 pares, 6 peças de gancho. Peça cara vem de uma em uma.
FATIAS = [(40, 0.58), (100, 0.62), (200, 0.66), (400, 0.69), (10 ** 9, 0.72)]
LOTES = {"calcado": 4, "cabide": 5, "gancho": 6, "mesa": 4, "bola": 3, "peso": 3, "vidro": 2, "raquete": 2, "grande": 2, "bike": 1}
for _p in P.values():
    _p["custo"] = round(_p["preco"] * next(f for ate, f in FATIAS if _p["preco"] < ate))
    _p["lote"] = 1 if _p["custo"] >= 250 else LOTES[T[_p["tipo"]]["onde"]]

doc = {
    "_doc": "Gerado por fontes_dados/esportes.py (mexa lá). Loja de artigos esportivos: tipos (forma, onde se expõe, tamanhos), produtos, "
            "marcas, times, setores, fornecedores e perfis de freguês. Tudo inventado. Lido por Mercadoria, Fregues e Campeonato.",
    "inicial": {"setores": ["futebol", "corrida"], "verba": 1500},
    "grades": GRADES, "marcas": {k: {"nome": v[0], "cor": v[1]} for k, v in MARCAS.items()},
    "setores": {k: {"nivel": v[0], "preco": v[1], "cor": v[2]} for k, v in SETORES.items()},
    "tipos": T, "produtos": P, "times": TIMES, "fornecedores": FORNECEDORES, "perfis": PERFIS,
    "numeros": {
        "_doc": "ritmo: segundos entre fregueses na loja aberta. converte: chance de levar o que serviu sem ninguém atender; converte_ajuda: o que um vendedor excelente soma. liquida: desconto da banca de ofertas.",
        "ritmo": 15.0, "max_clientes": 12, "demanda": 0.6, "liquida": 0.3, "estoque_base": 40, "por_estante": 90, "elasticidade": 2.2, "converte": 0.42, "converte_ajuda": 0.3, "margem_min": 0.6, "margem_max": 1.6,
        "atende_base": 7, "atende_por_nota": 0.20, "caixa_base": 16, "caixa_por_nota": 0.45, "repoe_base": 14, "repoe_por_nota": 0.5,
        "guarda_base": 20, "guarda_por_nota": 0.7},
}
assert all(p["tipo"] in T for p in P.values())
assert all(any(p["marca"] in f["marcas"] for f in FORNECEDORES.values()) for p in P.values())


def escrever(d):
    """Uma linha por item: dá pra ler e o git mostra só o que mudou."""
    s = "{\n"
    for i, (k, v) in enumerate(d.items()):
        fim = "," if i < len(d) - 1 else ""
        if isinstance(v, dict) and k not in ("inicial", "numeros"):
            s += "  %s: {\n" % json.dumps(k)
            s += ",\n".join("    %s: %s" % (json.dumps(a), json.dumps(b, ensure_ascii=False)) for a, b in v.items())
            s += "\n  }%s\n" % fim
        else:
            s += "  %s: %s%s\n" % (json.dumps(k), json.dumps(v, ensure_ascii=False), fim)
    return s + "}\n"


if __name__ == "__main__":
    with open(os.path.join(RAIZ, "data", "varejo", "esportes.json"), "w", encoding="utf-8") as f:
        f.write(escrever(niveis.loja("esportes", doc)))
    print(len(P), "produtos,", len(T), "tipos,", len(TIMES), "times,", len(FORNECEDORES), "fornecedores")
