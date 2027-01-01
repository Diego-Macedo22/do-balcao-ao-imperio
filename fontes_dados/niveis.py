"""Em que nível cada coisa das lojas abre. Um lugar só, usado pelos geradores de cada ramo.

Aqui o número é o nível DA PRÓPRIA LOJA (1 a 25). O jogo compara com Jogo.nivel_aqui(), que começa em BASE (o nível em que a empresa
pode abrir o ramo), então o que vai pro .json é próprio + BASE - 1.

O nível escrito em cada produto nos geradores só diz a ordem dentro do setor: quantos níveis depois da abertura do setor ele aparecia
na primeira versão. `DEPOIS` espalha isso pelos níveis de agora."""

BASE = {"esportes": 5, "tecnologia": 6, "geek": 6, "roupas": 7, "correios": 7, "salao": 7}
DEPOIS = [0, 1, 3, 5, 7, 9]

SETORES = {
    "esportes": {"futebol": 1, "corrida": 1, "academia": 1, "torcida": 2, "moda": 3, "quadra": 4, "raquetes": 6, "natacao": 8, "lutas": 10, "ciclismo": 12,
                 "aventura": 14, "skate": 16},
    "tecnologia": {"celulares": 1, "cabos": 1, "perifericos": 1, "games": 1, "consoles": 1, "portateis": 3, "monitores": 6, "computadores": 9, "componentes": 12,
                   "placas": 15},
    "geek": {"figuras": 1, "mangas": 1, "cartas": 1, "quadrinhos": 2, "colecao": 4, "tabuleiro": 7, "cosplay": 10, "miniaturas": 14},
    "roupas": {"camisetas": 1, "calcas": 1, "intima": 1, "vestidos": 2, "passos": 4, "infantil": 6, "social": 9, "casacos": 12, "premium": 16},
    "correios": {"embalagens": 1, "papelaria": 1, "cartoes": 1, "presentes": 2},
    "salao": {"cabelo": 1, "unhas": 1, "bemestar": 2, "estilo": 6},
}
FORNECEDORES = {  # cada um chega junto do primeiro setor que é a especialidade dele
    "esportes": {"meio_campo": 1, "rota_express": 1, "ferro_forte": 1, "atacadao": 2, "rua_nova": 3, "orbita_import": 5, "pedal_serra": 12},
    "tecnologia": {"tomada_central": 1, "ja_chegou": 1, "bau_fliper": 1, "atacadao_bits": 2, "cargueiro_lunar": 5, "solda_forte": 9},
    "geek": {"banca_central": 1, "moto_nerd": 1, "boneco_cia": 2, "grafica_balao": 3, "vitrine_import": 4, "mesa_cheia": 6},
    "roupas": {"polo_da_linha": 1, "costura_ja": 1, "fardo_bom": 2, "pe_no_chao": 4, "la_e_cia": 5, "alto_padrao": 7},
    "correios": {"tatu_bola": 1, "corre_papel": 1, "fabrica_dobra": 2},
    "salao": {"beleza_ja": 1, "distribuidora_brisa": 1, "atacado_cachos": 3, "atelie_ouro": 6},
}
MOVEIS = {  # os móveis do ramo chegam com o setor que eles expõem
    "esportes": {"vitrine_vidro": 2, "caixa_expresso": 2, "mini_gol": 3, "suporte_raquetes": 6, "esteira_teste": 7, "tabela_basquete": 9, "suporte_bike": 12},
    "tecnologia": {"parede_telas": 6, "fliperama": 7, "mesa_gamer": 9},
    "geek": {"pedestal_heroi": 4, "totem_quindim": 8},
    "roupas": {"nicho_bolsas": 4, "espelho_triplo": 8, "manequim_luxo": 11, "vitrine_joias": 14, "arara_luxo": 16},
    "correios": {"esteira_entrada": 2, "esteira_reta": 2, "esteira_postal": 2, "esteira_curva": 2, "esteira_saida": 2,
                 "esteira_juncao": 3, "esteira_desvio": 3, "esteira_passagem": 3, "esteira_triagem": 3, "esteira_serpentina": 4, "esteira_auto": 7},
    "salao": {"est_esterilizacao": 2, "carrinho_lixadeira": 6, "coletor_coluna": 7, "secador_capacete": 2, "bancada_cor": 3, "trono_pedicure": 4, "maca_massagem": 5, "cabine_estetica": 6, "estacao_tatuagem": 8, "balcao_piercing": 9,
              "ofuro_spa": 11},
}
CORREIO = {"ilha": 6, "alem_mar": 10, "digital": 1, "leitor": 2, "carimbeira": 5, "furgao": 4,  # rotas, máquinas e veículo
           "etiqueta": 2, "protecao": 2, "rastrear": 2, "carga": 3,  # trabalhos novos: conferir etiqueta, escolher o enchimento...
           "vivo": 3, "gelado": 4, "gigante": 5, "diplomatico": 7,
           "volume": 2, "volume_fragil": 3, "volume_pesado": 4}  # encomendas especiais
AMPLIACOES = {"esportes": [2, 4], "tecnologia": [3, 5], "geek": [2, 4], "roupas": [2, 4], "correios": [3, 5], "salao": [2, 4]}


def pedido(ramo, proprio):
    return proprio + BASE[ramo] - 1


def loja(ramo, doc):
    """Troca os níveis de setores, produtos, times e fornecedores de um catálogo pronto."""
    antes = {k: v["nivel"] for k, v in doc["setores"].items()}
    assert set(antes) == set(SETORES[ramo]) and set(doc["fornecedores"]) == set(FORNECEDORES[ramo]), ramo
    for k, v in doc["setores"].items():
        v["nivel"] = pedido(ramo, SETORES[ramo][k])
    for v in doc["produtos"].values():
        v["nivel"] = doc["setores"][v["setor"]]["nivel"] + DEPOIS[max(v["nivel"] - antes[v["setor"]], 0)]
        if v.get("time"):  # o time entra no campeonato quando a camisa dele chega
            doc["times"][v["time"]]["nivel"] = v["nivel"]
    for k, v in doc["fornecedores"].items():
        v["nivel"] = pedido(ramo, FORNECEDORES[ramo][k])
    return doc


def moveis(ramo, niveis):
    assert set(niveis) == set(MOVEIS[ramo]), (ramo, set(niveis) ^ set(MOVEIS[ramo]))
    return {k: pedido(ramo, MOVEIS[ramo][k]) for k in niveis}


def ampliacoes(ramo, lista):
    return [{**a, "nivel": pedido(ramo, n)} if n else a for a, n in zip(lista, [0] + AMPLIACOES[ramo])]
