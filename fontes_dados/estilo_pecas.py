#!/usr/bin/env python3
"""O acervo do provador de cosplay e do camarim de moda: data/estilo/pecas.json e data/textos/estilo_pecas_<idioma>.json.
Cada peça: lugar, feitio (src/estilo/traje_pecas.gd), ramo (c = cosplay, m = moda, cm = os dois), nível, coleção, tons de cor, temas
(com força 1 a 3), o que ela é (`e`: serve às pistas dos pedidos) e o nome nas três línguas.
Rodar: python3 fontes_dados/estilo_pecas.py"""
import json
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
PECAS, TXT = {}, {"ptbr": {}, "en": {}, "es": {}}

# matérias do Roupa (src/core/roupa.gd)
ALGODAO, JEANS, LA, MALHA, COURO, BORRACHA, METAL, LISO = range(1, 9)

# coleção: [ramo, nível da loja, preço, clientes atendidos que ela pede, nomes]. Nível 0 = já vem com a estação.
COLECOES = {
    "basico_c": ["c", 0, 0, 0, "Caixa de estreia", "Starter trunk", "Baúl de estreno"],
    "vento": ["c", 2, 520, 2, "Caminho do vento", "Path of the wind", "Camino del viento"],
    "reinos": ["c", 3, 780, 5, "Reinos distantes", "Faraway realms", "Reinos lejanos"],
    "orbita": ["c", 4, 980, 9, "Fora de órbita", "Out of orbit", "Fuera de órbita"],
    "palco": ["c", 5, 1150, 14, "Luzes do palco", "Stage lights", "Luces del escenario"],
    "meianoite": ["c", 6, 1400, 20, "Depois da meia-noite", "After midnight", "Después de medianoche"],
    "engrenagem": ["c", 7, 1650, 27, "Vapor e engrenagem", "Steam and gears", "Vapor y engranajes"],
    "basico_m": ["m", 0, 0, 0, "Arara de estreia", "Starter rack", "Perchero de estreno"],
    "trama": ["m", 2, 520, 2, "Trama Urbana", "Trama Urbana", "Trama Urbana"],
    "mare": ["m", 3, 720, 5, "Maré Mansa", "Maré Mansa", "Maré Mansa"],
    "mirante": ["m", 4, 1100, 9, "Ateliê Mirante", "Ateliê Mirante", "Ateliê Mirante"],
    "florinda": ["m", 5, 1150, 14, "Casa Florinda", "Casa Florinda", "Casa Florinda"],
    "nena": ["m", 6, 1250, 20, "Tricô da Vó Nena", "Granny Nena Knits", "Tejidos de la abuela Nena"],
    "ribalta": ["m", 7, 1900, 27, "Ribalta", "Ribalta", "Ribalta"],
}


def P(id, lugar, feitio, col, tons, temas, e, pt, en, es, pinta=None, sil=(), rar=0, inteiro=False, cobre=False, **p):
    """tons: lista de [cor, cor, cor]; temas: "ninja3 aventura1"; e: "capa longa"."""
    assert id not in PECAS, id
    t = {}
    for x in temas.split():
        t[x.rstrip("123")] = int(x[-1]) if x[-1].isdigit() else 2
    cols = col.split()
    d = {"lugar": lugar, "feitio": feitio, "ramo": "".join(sorted({COLECOES[c][0] for c in cols})), "colecao": cols,
         "tons": [x.split() if isinstance(x, str) else x for x in tons], "temas": t, "e": e.split()}
    if p: d["p"] = p
    if pinta: d["pinta"] = pinta
    if sil: d["sil"] = list(sil.split()) if isinstance(sil, str) else list(sil)
    if rar: d["rar"] = rar
    if inteiro: d["inteiro"] = True
    if cobre: d["cobre"] = True
    PECAS[id] = d
    for l, n in zip(("ptbr", "en", "es"), (pt, en, es)):
        TXT[l]["tj_" + id] = n


CAM = {"camisa": 0}
NU = {"camisa": "pele"}
CAL = {"calca": 0}
SAP = {"sapato": 0}
PERNA_NUA = {"calca": "pele"}

# ---------------------------------------------------------------- cabelo (perucas)
def H(id, estilo, col, tons, temas, e, pt, en, es, **k):
    P(id, "cabelo", "peruca", col, tons, temas, e, pt, en, es, estilo=estilo, **k)

NAT = ["#2B2730", "#5B3A29", "#A3542E", "#F0C45A"]
FAN = ["#2B2730", "#F0C45A", "#D9698A", "#5B6BD0", "#3E9A78", "#D8D5E2", "#C8322B"]
P("cab_espetado", "cabelo", "espetos", "basico_c", ["#F0C45A", "#2B2730", "#E4572E", "#5B6BD0", "#D8D5E2"], "luta3 heroi2 aventura2 jovem1 ninja2", "curto arrepiado volumoso", "Peruca de pontas", "Spiky wig", "Peluca de puntas", estilo="militar|liso", alto=0.24, sobe=0.3)
P("cab_chamas", "cabelo", "espetos", "vento", ["#E4572E", "#F2C94C", "#4FC0E0", "#F4F1EA", "#2B2730"], "luta3 heroi2 demonio2 sombrio1 magia1", "arrepiado volumoso alto", "Peruca de labareda", "Blazing spikes wig", "Peluca de llamarada", estilo="militar|liso", alto=0.36, sobe=1.6, rar=1)
H("cab_cheio", "volumoso|liso", "basico_c basico_m", ["#5B3A29", "#2B2730", "#F0C45A", "#A3542E", "#D9698A"], "jovem2 casual2 aventura2 gamer2 escolar1 detetive1", "curto volumoso", "Cabelo cheio bagunçado", "Messy full hair", "Pelo lleno despeinado")
H("cab_longo", "comprido|liso", "basico_c basico_m", FAN, "realeza1 magia2 sombrio1 romantico2 elegante1 espacial1", "longo solto", "Cabelo longo e liso", "Long straight hair", "Melena larga y lisa")
H("cab_chanel", "chanel|liso", "basico_c basico_m", FAN, "cyber2 elegante2 classico2 minimal2 gamer1 misterio1", "curto reto", "Chanel reto", "Sleek bob", "Bob recto")
H("cab_marias", "marias|liso", "basico_c", ["#F0C45A", "#D9698A", "#5B6BD0", "#3E9A78", "#2B2730"], "magia3 idol3 escolar2 fofo3 jovem2", "longo preso marias", "Duas marias-chiquinhas", "Twin tails", "Dos coletas")
H("cab_rabo", "rabo|liso", "vento basico_m", NAT + ["#C8322B", "#D8D5E2"], "samurai2 ninja2 esportivo3 aventura2 trabalho2", "longo preso rabo", "Rabo de cavalo", "Ponytail", "Cola de caballo")
H("cab_samurai", "samurai|liso", "vento", ["#2B2730", "#D8D5E2", "#5B3A29"], "samurai3 luta2 oriental3 rua1", "curto preso coque", "Coque de espadachim", "Swordsman topknot", "Moño de espadachín")
H("cab_sereia", "sereia|ondas", "reinos mare", ["#3E9A78", "#D9698A", "#5B6BD0", "#F0C45A", "#A3542E"], "natureza3 fada3 praia3 boemio2 romantico2 realeza1", "longo solto ondulado volumoso", "Ondas de sereia", "Mermaid waves", "Ondas de sirena")
H("cab_cachos", "juba|cachos", "basico_m reinos", ["#5B3A29", "#2B2730", "#A3542E", "#F0C45A", "#C8322B"], "boemio3 festa2 natureza2 aventura1 chamativo2 fada1", "longo solto volumoso cacheado", "Juba de cachos", "Big curls", "Melena de rizos")
H("cab_black", "black|crespo", "basico_m palco", ["#2B2730", "#5B3A29", "#A3542E", "#D9698A"], "retro3 musica3 chamativo2 rua2 idol1 heroi1", "volumoso redondo", "Black power", "Afro", "Afro")
H("cab_tranca", "tranca|liso", "reinos florinda", NAT + ["#D8D5E2"], "medieval3 aventura2 campo3 romantico2 natureza2 cacador2", "longo preso tranca", "Trança comprida", "Long braid", "Trenza larga")
H("cab_nago", "nago|trancado", "trama orbita", ["#2B2730", "#5B3A29", "#D9698A", "#5B6BD0"], "rua3 musica2 cyber2 luta1 esportivo2", "longo preso tranca", "Trança nagô", "Cornrows", "Trenzas pegadas")
H("cab_coque", "coque|liso", "basico_m palco", NAT + ["#D8D5E2"], "elegante3 classico3 trabalho2 oriental1 realeza1 formal2", "preso coque", "Coque alto", "High bun", "Moño alto")
H("cab_moicano", "moicano|liso", "orbita", ["#E4572E", "#3E9A78", "#D9698A", "#2B2730"], "punk3 cyber2 sobrevivente3 rua2 musica2", "curto arrepiado moicano", "Moicano", "Mohawk", "Cresta")
H("cab_roqueiro", "roqueiro|ondas", "meianoite trama", ["#2B2730", "#5B3A29", "#D8D5E2", "#C8322B"], "musica3 sombrio2 pirata2 rua2 cacador2 vilao2", "longo solto ondulado", "Cabelo de roqueiro", "Rocker hair", "Melena de rockero")
H("cab_franja", "franjinha|liso", "meianoite florinda", FAN, "gotico3 fofo2 escolar2 misterio2 retro2 romantico1", "longo solto franja", "Franjinha reta", "Blunt bangs", "Flequillo recto")
H("cab_topete", "topete|liso", "mirante engrenagem", ["#2B2730", "#5B3A29", "#F0C45A", "#D8D5E2"], "retro3 classico2 elegante2 formal2 detetive2 steampunk1", "curto topete", "Topete caprichado", "Neat quiff", "Tupé cuidado")
H("cab_social", "social|liso", "basico_m", ["#2B2730", "#5B3A29", "#F0C45A", "#C9C6CF"], "trabalho3 formal2 classico2 minimal2 casual1", "curto", "Corte social", "Classic short cut", "Corte clásico")
H("cab_surfista", "surfista|ondas", "mare", ["#F0C45A", "#A3542E", "#5B3A29", "#2B2730"], "praia3 casual2 jovem2 aventura1", "curto solto ondulado", "Cabelo de surfista", "Surfer hair", "Pelo de surfista")

# ---------------------------------------------------------------- cabeça
def C(id, feitio, col, tons, temas, e, pt, en, es, **k):
    P(id, "cabeca", feitio, col, tons, temas, e, pt, en, es, **k)

C("cb_placa", "testeira", "basico_c", ["#2F4A7A #C9CED8 #5A6272", "#23262E #C9CED8 #C8322B", "#3E7A4E #D9C48A #5E4A2A", "#8A2F3A #C9CED8 #23262E"], "ninja3 luta1", "testeira placa", "Faixa com placa lisa", "Headband with blank plate", "Cinta con placa lisa", placa=True)
C("cb_faixa", "testeira", "basico_c trama", ["#C8322B #F4F1EA #23262E", "#F4F1EA #C8322B #23262E", "#F2B33D #23262E #23262E", "#2F7FD6 #F4F1EA #23262E"], "luta3 esportivo3 ninja1 heroi1 retro1", "testeira", "Faixa na testa", "Sweatband", "Cinta deportiva")
C("cb_laco", "laco", "basico_c florinda", ["#D9698A #B8446A #FFF", "#C8322B #8E2320 #FFF", "#2B2730 #55506B #FFF", "#8EC9E8 #5A9CC4 #FFF"], "fofo3 idol2 magia2 escolar2 romantico3 gotico1", "laco", "Laçarote no cabelo", "Big hair bow", "Gran lazo en el pelo")
C("cb_gatinho", "gatinho", "basico_c", ["#2B2730 #D9698A", "#F4F1EA #D9698A", "#A3542E #F4D9B8"], "animal3 fofo3 gamer1 misterio1", "orelhas", "Orelhinhas de gato", "Cat ears", "Orejitas de gato")
C("cb_coelho", "orelhas", "palco", ["#F4F1EA #F2B6C6", "#2B2730 #D9698A", "#8EC9E8 #F4F1EA"], "animal3 fofo3 magia1 idol1", "orelhas", "Orelhas de coelho", "Bunny ears", "Orejas de conejo", tipo="coelho")
C("cb_lobo", "orelhas", "meianoite", ["#6A6E7C #C9CED8", "#8E5A34 #F0D6B0", "#2B2730 #8A2F3A"], "animal3 cacador2 natureza2 sombrio1 luta1", "orelhas", "Orelhas de lobo", "Wolf ears", "Orejas de lobo", tipo="lobo")
C("cb_mago", "mago", "basico_c", ["#4B3A8C #F2C94C", "#2B2730 #8E5AC8", "#2F6E8C #F4F1EA", "#7A2F4A #F2C94C"], "magia2 bruxaria3 sombrio1", "chapeu pontudo", "Chapéu pontudo", "Pointed hat", "Sombrero puntiagudo", cobre=True)
C("cb_elmo", "elmo", "reinos", ["#B9C0CC #D9B25A #C8322B", "#D9B25A #F4F1EA #2F4A7A", "#4A4E5C #8A2F3A #23262E"], "cavaleiro3 medieval2 heroi1", "elmo metal", "Elmo de penacho", "Plumed helm", "Yelmo con penacho", tipo="pluma", cobre=True)
C("cb_elmo_asa", "elmo", "reinos", ["#D9B25A #F4F1EA #F4F1EA", "#B9C0CC #5B8FD0 #DCEBFA"], "cavaleiro2 angelical3 heroi2 realeza1", "elmo metal asas", "Elmo alado", "Winged helm", "Yelmo alado", tipo="asa", cobre=True, rar=1)
C("cb_elmo_chifre", "elmo", "reinos", ["#8A6A48 #B9C0CC #F4EAD2", "#4A4E5C #D9B25A #F4EAD2"], "medieval2 luta2 cavaleiro1 barbaro3", "elmo chifres metal", "Elmo de chifres", "Horned helm", "Yelmo con cuernos", tipo="chifre", cobre=True)
C("cb_tiara", "tiara", "basico_c", ["#E0B14A #C8322B", "#C9CED8 #5B8FD0", "#E0B14A #3E9A78", "#E8B7C4 #D9698A"], "magia3 realeza2 heroi2 fada2", "tiara joia", "Tiara com gema", "Gem tiara", "Diadema con gema", tipo="gema")
C("cb_coroa", "tiara", "reinos", ["#E0B14A #C8322B", "#C9CED8 #5B6BD0", "#2B2730 #8E5AC8"], "realeza3 medieval1", "coroa joia", "Coroa", "Crown", "Corona", tipo="coroa")
C("cb_chifres", "tiara", "meianoite", ["#2B2730 #8A2F3A", "#4A3A5C #C9B48A", "#F4F1EA #D9B25A"], "sombrio3 vilao3 demonio3 gotico1", "chifres", "Chifres", "Horns", "Cuernos", tipo="chifre")
C("cb_antena", "tiara", "orbita", ["#F4F1EA #E4572E", "#3A3D4A #4FE0E0", "#D9698A #F4F1EA"], "espacial3 mecha3 cyber2 robo3", "antenas tecnologia", "Tiara de antenas", "Antenna headset", "Diadema de antenas", tipo="antena")
C("cb_aureola", "tiara", "palco", ["#F4F1EA #FFE27A", "#F4F1EA #BFE6FF"], "angelical3 fofo1 magia1", "aureola", "Auréola", "Halo", "Aureola", tipo="aureola")
C("cb_flores", "flores", "reinos mare", ["#F2B6C6 #F4F1EA #D9698A", "#F2B33D #F4F1EA #E4572E", "#B9A4E0 #F4F1EA #6A4BD8", "#8EC9E8 #F4F1EA #5B8FD0"], "fada3 natureza3 boemio3 romantico3 campo2 praia1", "flores", "Coroa de flores", "Flower crown", "Corona de flores")
C("cb_bandana", "bandana", "basico_c mare", ["#C8322B #8E2320 #F4F1EA", "#2B2730 #55506B #F4F1EA", "#2F6E8C #1F4A60 #F2C94C"], "pirata3 aventura2 boemio2 rua1", "bandana", "Bandana de marujo", "Sailor bandana", "Pañuelo de marinero", cobre=True)
C("cb_pirata", "pirata", "reinos", ["#2B2730 #D9B25A #C8322B", "#6E2A2E #D9B25A #F4F1EA", "#2F4A6E #C9CED8 #F4F1EA"], "pirata3 aventura2", "chapeu pena", "Chapéu de três pontas", "Three-cornered hat", "Sombrero de tres picos", cobre=True)
C("cb_capuz", "capuz", "vento", ["#3A3D4A #23262E", "#4E6B4A #2E4230", "#6E2A2E #3A1A1E", "#F4F1EA #C9B48A"], "ninja2 cacador3 misterio3 sombrio2 sobrevivente2 medieval1", "capuz", "Capuz fundo", "Deep hood", "Capucha honda", cobre=True)
C("cb_detetive", "aba_larga", "engrenagem", ["#8A6A48 #4E3A2A #C8322B", "#4A4E5C #23262E #C9CED8"], "detetive3 misterio2 retro2 elegante1 classico1", "chapeu aba", "Chapéu de investigador", "Investigator hat", "Sombrero de investigador", aba=0.50, cai=0.03, materia=LA, cobre=True)
C("cb_cartola", "cartola", "engrenagem ribalta", ["#23262E #C8322B", "#4B3A6C #D9B25A", "#F4F1EA #23262E"], "steampunk3 elegante2 circo3 gotico1 festa2 magia1", "chapeu alto", "Cartola", "Top hat", "Chistera", cobre=True)
C("cb_quepe", "quepe", "palco", ["#F4F1EA #2F4A7A", "#2F4A7A #D9B25A", "#23262E #C8322B"], "militar3 idol2 espacial2 capitao3", "chapeu quepe", "Quepe de comando", "Command cap", "Gorra de mando", cobre=True)
C("cb_fones", "fones", "basico_c trama", ["#23262E #4FE0E0", "#F4F1EA #D9698A", "#C8322B #F4F1EA"], "gamer3 cyber2 musica3 rua2 jovem2 tecnologia2", "fones tecnologia", "Fones com microfone", "Headset", "Auriculares con micro")
C("cb_bone", "bone", "basico_c basico_m", ["#C8322B #C8322B #F4F1EA", "#2F4A7A #23262E #F2B33D", "#23262E #23262E #C8322B", "#F4F1EA #3E9A78 #3E9A78"], "esportivo3 casual2 rua2 aventura2 jovem2 gamer1 treinador3", "bone", "Boné", "Cap", "Gorra", cobre=True)
C("cb_bone_tras", "bone", "trama", ["#23262E #23262E #F4F1EA", "#F2B33D #F2B33D #23262E", "#6A4BD8 #6A4BD8 #F4F1EA"], "rua3 jovem3 casual2 musica1", "bone", "Boné virado", "Backwards cap", "Gorra hacia atrás", pra_tras=True, cobre=True)
C("cb_gorro", "gorro", "nena trama", ["#8A2F3A #F4EAD2", "#2F6E8C #F4F1EA", "#D9A441 #7A5A40", "#3A3D4A #C9CED8"], "frio3 conforto3 rua2 casual2 campo1", "gorro la", "Gorro de tricô", "Knit beanie", "Gorro de punto", cobre=True)
C("cb_boina", "boina", "florinda engrenagem", ["#8A2F3A #23262E", "#23262E #23262E", "#C9B48A #7A5A40", "#4E6B4A #23262E"], "artistico3 retro2 romantico2 detetive2 classico1 frio1 steampunk1", "boina", "Boina", "Beret", "Boina", cobre=True)
C("cb_palha", "aba_larga", "mare", ["#E8CF94 #2F4A7A #D9698A", "#E8CF94 #C8322B #F4F1EA", "#F4EAD2 #3E9A78 #F2B33D"], "praia3 campo3 calor3 boemio2 aventura1 romantico1", "chapeu aba palha", "Chapéu de palha", "Straw hat", "Sombrero de paja", aba=0.62, flor=True, cobre=True)
C("cb_vaqueiro", "aba_larga", "ribalta", ["#8A5A34 #4E3A2A #D9B25A", "#F4EAD2 #8A5A34 #D9B25A"], "campo3 chamativo1 festa1 aventura2", "chapeu aba", "Chapéu de vaqueiro", "Cowhand hat", "Sombrero vaquero", aba=0.58, cai=-0.07, materia=COURO, cobre=True)
C("cb_presilha", "presilha", "basico_m palco", ["#E0B14A #FFF #C9CED8", "#D9698A #FFF #C9CED8", "#4FC0E0 #FFF #C9CED8"], "jovem3 fofo2 idol2 festa1 casual1", "presilha joia", "Presilha de estrela", "Star hair clip", "Pasador de estrella", tipo="estrela")
C("cb_flor", "presilha", "basico_m vento", ["#C8322B #F2C94C #FFF", "#F4F1EA #F2C94C #FFF", "#D9698A #F4F1EA #FFF"], "romantico3 oriental2 praia2 elegante1 natureza1 danca2", "flores presilha", "Flor no cabelo", "Flower in the hair", "Flor en el pelo", tipo="flor")
C("cb_palitos", "presilha", "vento", ["#C8322B #E0B14A #F4F1EA", "#2B2730 #3E9A78 #E0B14A"], "oriental3 elegante1 realeza1 samurai1", "presilha joia", "Palitos de coque", "Hair sticks", "Palillos de moño", tipo="palitos")

# ---------------------------------------------------------------- rosto
def R(id, feitio, col, tons, temas, e, pt, en, es, **k):
    P(id, "rosto", feitio, col, tons, temas, e, pt, en, es, **k)

R("rt_redondo", "oculos", "basico_c basico_m", ["#2B2730", "#E0B14A", "#8A2F3A"], "escolar2 magia1 artistico2 retro2 detetive1 trabalho1 cientista2", "oculos", "Óculos redondos", "Round glasses", "Gafas redondas", forma="redondo")
R("rt_quadrado", "oculos", "basico_m engrenagem", ["#2B2730", "#7A5A40", "#C8322B"], "trabalho3 formal1 cientista3 detetive1 minimal1 classico1", "oculos", "Óculos quadrados", "Square glasses", "Gafas cuadradas", forma="quadrado")
R("rt_escuro", "oculos", "basico_m mare", ["#2B2730", "#C8322B", "#F4F1EA"], "praia2 rua2 chamativo2 misterio1 calor2 casual1 espiao3", "oculos escuro", "Óculos de sol", "Sunglasses", "Gafas de sol", forma="escuro")
R("rt_visor", "oculos", "basico_c", ["#4FE0E0", "#E4572E", "#B7F24C", "#D9698A"], "cyber3 espacial3 mecha2 gamer2 heroi1 tecnologia2 robo2", "visor tecnologia", "Visor luminoso", "Glowing visor", "Visor luminoso", forma="visor")
R("rt_boca", "mascara", "basico_c", ["#23262E", "#2F4A7A", "#F4F1EA", "#8A2F3A"], "ninja3 misterio2 rua1 cyber1 sobrevivente1", "mascara", "Máscara de pano", "Cloth mask", "Máscara de tela", tipo="boca")
R("rt_baile", "mascara", "meianoite ribalta", ["#E0B14A #C8322B #F4F1EA", "#23262E #8E5AC8 #55506B", "#F4F1EA #5B8FD0 #BFE0FF"], "misterio3 gotico2 festa3 realeza2 vilao1 elegante1 ladrao3", "mascara joia", "Máscara de baile", "Ball mask", "Máscara de baile", tipo="baile")
R("rt_raposa", "mascara", "vento", ["#F4F1EA #C8322B #23262E", "#23262E #E0B14A #F4F1EA"], "oriental3 animal2 misterio2 ninja1 natureza1", "mascara animal", "Máscara de raposa", "Fox mask", "Máscara de zorro", tipo="bicho", rar=1)
R("rt_respirador", "mascara", "orbita", ["#3A3D4A #8A8F9A", "#6E5A3A #D9B25A"], "sobrevivente3 cyber2 steampunk2 punk2", "mascara tecnologia", "Respirador", "Respirator", "Respirador", tipo="gas")
R("rt_tapaolho", "tapa_olho", "basico_c", ["#23262E #C9CED8", "#6E2A2E #E0B14A"], "pirata3 vilao2 sombrio1 militar1", "tapaolho", "Tapa-olho", "Eyepatch", "Parche")
R("rt_monoculo", "monoculo", "engrenagem", ["#E0B14A #E0B14A", "#C9CED8 #C9CED8"], "steampunk3 detetive2 ladrao2 elegante1 retro1", "oculos joia", "Monóculo", "Monocle", "Monóculo")
R("rt_guerra", "riscos", "vento", ["#C8322B #C8322B", "#2F4A7A #F4F1EA", "#23262E #23262E"], "luta2 cacador2 barbaro3 natureza1 sobrevivente2", "pintura", "Pintura de guerra", "War paint", "Pintura de guerra", tipo="guerra")
R("rt_estrelas", "riscos", "palco ribalta", ["#E0B14A #D9698A", "#4FC0E0 #F4F1EA", "#D9698A #E0B14A"], "idol3 musica2 festa2 chamativo2 magia1 jovem1", "pintura brilho", "Estrelinhas no rosto", "Star face paint", "Estrellitas en la cara", tipo="estrelas")
R("rt_bigodes", "riscos", "basico_c", ["#2B2730 #D9698A", "#F4F1EA #2B2730"], "animal3 fofo2", "pintura animal", "Bigodinhos de bicho", "Critter whiskers", "Bigotitos de animal", tipo="bigodes")
R("rt_venda", "venda", "meianoite", ["#F4F1EA #C9B48A", "#23262E #8E5AC8"], "sombrio2 magia1 samurai2 misterio2", "venda", "Faixa sobre o olho", "Wrapped eye", "Venda en el ojo")

# ---------------------------------------------------------------- tronco
def T(id, feitio, col, tons, temas, e, pt, en, es, **k):
    k.setdefault("pinta", CAM)
    P(id, "tronco", feitio, col, tons, temas, e, pt, en, es, **k)

T("tr_lisa", "camisa", "basico_c basico_m", ["#F4F1EA #C9CED8", "#23262E #55506B", "#C8322B #8E2320", "#2F7FD6 #1F5AA0", "#F2B33D #B87F1E", "#3E9A78 #2A6E55"], "casual2 minimal3 conforto2 sobrevivente1 cozinha1", "camiseta", "Camiseta lisa", "Plain tee", "Camiseta lisa")
T("tr_raio", "camisa", "basico_c", ["#F2C94C #C8322B #C8322B", "#C8322B #F2C94C #F2C94C", "#2F7FD6 #F4F1EA #F4F1EA", "#3E9A78 #F2C94C #F2C94C"], "heroi3 luta1 jovem1 esportivo1", "heroi sinal", "Traje de raio", "Bolt suit", "Traje del rayo", enfeite="raio", manga="punho", materia=MALHA)
T("tr_estrela", "camisa", "basico_c", ["#5B6BD0 #F2C94C #F4F1EA", "#C8322B #F4F1EA #F4F1EA", "#23262E #4FE0E0 #F4F1EA"], "heroi3 idol1 circo1 espacial1", "heroi sinal", "Traje da estrela", "Star suit", "Traje de la estrella", enfeite="estrela", manga="longa", materia=MALHA)
T("tr_pixel", "camisa", "basico_c", ["#23262E #E4572E", "#F4F1EA #D9698A", "#5B6BD0 #B7F24C"], "gamer3 jovem3 casual2 tecnologia1 fofo1", "camiseta sinal", "Camiseta de pixel", "Pixel tee", "Camiseta de píxeles", enfeite="pixel")
T("tr_marinheiro", "marinheiro", "basico_c", ["#F4F1EA #2F4A7A #C8322B", "#F4F1EA #8A2F3A #F2C94C", "#2B2A3A #F4F1EA #D9698A", "#F4F1EA #D9698A #8EC9E8"], "escolar3 magia2 idol1 fofo2 jovem1", "gola laco uniforme", "Blusa de gola marinheira", "Sailor-collar blouse", "Blusa marinera")
T("tr_quimono", "quimono", "basico_c", ["#2F4A7A #F4F1EA #F2B33D", "#8A2F3A #F4F1EA #23262E", "#F4F1EA #C8322B #C8322B", "#3E5E4A #E8D9B0 #8A5A34", "#D9698A #F4F1EA #8E5AC8"], "oriental3 samurai2 elegante1 ninja1", "quimono", "Quimono", "Kimono top", "Kimono")
T("tr_dojo", "quimono", "vento", ["#F4F1EA #C9CED8 #23262E", "#E4772E #2F4A7A #2F4A7A", "#23262E #C8322B #C8322B"], "luta3 oriental2 esportivo1 heroi1", "quimono treino", "Quimono de treino", "Training gi", "Kimono de entrenamiento", manga="curta", no=False)
T("tr_haori", "haori", "vento", ["#3E7A6A #F4F1EA #23262E", "#E4772E #F4F1EA #23262E", "#5B8FD0 #F4F1EA #F4F1EA", "#8E3A5A #F2C94C #23262E"], "samurai3 oriental3 ninja1 luta1", "casaco quimono", "Casaco de ondas", "Wave-hem coat", "Abrigo de olas", rar=1, sil="solta")
T("tr_ninja", "camisa", "basico_c", ["#23262E #8A8F9A #C8322B", "#2F4A7A #C9CED8 #23262E", "#3E4E3A #C9B48A #23262E"], "ninja3 misterio1 luta1", "ninja justa", "Malha de rede", "Mesh-collar top", "Malla de red", enfeite="rede", manga="longa", materia=MALHA)
T("tr_ninja_laranja", "camisa", "vento", ["#E4772E #23262E #F4F1EA", "#2F6E8C #F4F1EA #F4F1EA", "#8A2F3A #F4F1EA #F4F1EA"], "ninja2 aventura2 jovem2 esportivo1", "jaqueta ziper", "Jaqueta de treino leve", "Light training jacket", "Chaqueta ligera de entreno", enfeite="ziper", manga="punho", materia=MALHA)
T("tr_armadura", "armadura", "basico_c", ["#B9C0CC #D9B25A #2F4A7A", "#D9B25A #F4F1EA #8A2F3A", "#4A4E5C #8A2F3A #23262E"], "cavaleiro3 medieval3 heroi1", "armadura metal", "Armadura de espuma", "Foam armor", "Armadura de espuma", sinal="sol")
T("tr_armadura_g", "armadura", "reinos", ["#DDE3EE #E0B14A #5B8FD0", "#3A3446 #8E5AC8 #C8322B", "#C8322B #E0B14A #23262E"], "cavaleiro3 medieval2 sombrio1 vilao1 angelical1 heroi2", "armadura metal ombreiras", "Armadura de campeão", "Champion armor", "Armadura de campeón", sinal="gema", grande=True, rar=1, sil="volumosa")
T("tr_gibao", "gibao", "reinos", ["#7A5232 #4E3424 #F4EAD2", "#4E6B4A #7A5232 #F4EAD2", "#3A3D4A #7A5232 #C9CED8"], "aventura3 medieval3 cacador3 barbaro1 pirata1 natureza1", "couro gibao", "Gibão de couro", "Leather jerkin", "Jubón de cuero")
T("tr_tunica", "tunica", "basico_c", ["#4B3A8C #F4F1EA #F2C94C", "#F4F1EA #C8322B #E0B14A", "#2F6E8C #DCEBFA #E0B14A", "#2B2730 #8E5AC8 #C9CED8"], "magia3 bruxaria2 angelical1 curandeiro3 medieval1", "tunica longa", "Túnica de mangas largas", "Wide-sleeved robe", "Túnica de mangas anchas", inteiro=True, sil="longa solta", pinta={"camisa": 0, "calca": 0})
T("tr_piloto", "piloto", "orbita", ["#F4F1EA #C8322B #4FE0E0", "#5B3E8C #B7F24C #23262E", "#C8322B #F4F1EA #F2C94C", "#2F4A7A #C9CED8 #E4772E"], "mecha3 espacial3 cyber2 heroi1", "macacao justa tecnologia", "Traje de piloto", "Pilot suit", "Traje de piloto", inteiro=True, sil="justa", pinta={"camisa": 0, "calca": 0})
T("tr_mecha", "piloto", "orbita", ["#DDE3EE #2F7FD6 #F2C94C", "#3A3D4A #C8322B #4FE0E0"], "mecha3 robo3 espacial2 heroi1", "macacao ombreiras tecnologia metal", "Traje de robô gigante", "Giant robot suit", "Traje de robot gigante", ombro=True, inteiro=True, rar=1, sil="volumosa", pinta={"camisa": 0, "calca": 0})
T("tr_idol", "colar_placas", "palco", ["#F2B6C6 #F4F1EA #E0B14A", "#8EC9E8 #F4F1EA #E0B14A", "#C8322B #23262E #E0B14A", "#F4F1EA #5B6BD0 #E0B14A"], "idol3 musica2 magia1 festa1 fofo1", "uniforme brilho", "Jaquetinha de palco", "Stage jacket", "Chaquetilla de escenario")
T("tr_comando", "casaco", "palco", ["#2F4A7A #E0B14A #F4F1EA", "#F4F1EA #E0B14A #23262E", "#8A2F3A #E0B14A #23262E", "#23262E #C9CED8 #C9CED8"], "militar3 capitao3 realeza2 espacial1 vilao1 pirata1", "casaco longa uniforme", "Casaco de comando", "Commander coat", "Casaca de mando", dragona=True, fechado=True, y0=0.16, sil="longa")
T("tr_capitao", "casaco", "reinos", ["#8A2F3A #E0B14A #F4EAD2", "#2B2730 #E0B14A #F4EAD2", "#2F4A6E #C9CED8 #F4EAD2"], "pirata3 capitao2 aventura2 realeza1", "casaco longa", "Casaco de capitão do mar", "Sea captain coat", "Casaca de capitán de mar", gola="alta", y0=0.12, sil="longa")
T("tr_noite", "casaco", "meianoite", ["#23262E #8A2F3A #55506B", "#3A2A4A #C9CED8 #23262E", "#F4F1EA #23262E #23262E"], "sombrio3 gotico3 vilao3 cacador2 misterio2 rua1", "casaco longa", "Sobretudo da noite", "Night overcoat", "Gabán de la noche", gola="alta", y0=0.07, materia=COURO, sil="longa")
T("tr_detetive", "casaco", "engrenagem", ["#C9A878 #7A5232 #F4F1EA", "#6A6E7C #23262E #F4F1EA"], "detetive3 misterio3 retro2 classico2 espiao2", "casaco longa", "Capote de investigador", "Trench coat", "Gabardina de investigador", y0=0.10, sil="longa")
T("tr_corpete", "corpete", "engrenagem reinos", ["#6E4A2E #F4EAD2 #E0B14A", "#3A2A4A #C9B8E0 #C9CED8", "#4E6B4A #F4EAD2 #E0B14A"], "steampunk3 medieval2 pirata2 aventura1 romantico1 circo1", "corpete couro", "Corpete amarrado", "Laced corset", "Corsé con cordones")
T("tr_gotico", "vestido", "meianoite", ["#23262E #8A2F3A #C9CED8", "#3A2A4A #C9B8E0 #C9CED8", "#F4F1EA #23262E #8A2F3A"], "gotico3 sombrio2 romantico1 fofo1 bruxaria1", "vestido volumosa babado", "Vestido de boneca sombria", "Dark doll dress", "Vestido de muñeca sombría", enfeite="camadas", manga="bufante", gola="alta", y0=0.15, largo=0.41, inteiro=True, sil="volumosa", pinta={"camisa": 0, "calca": "pele"})
T("tr_cafe", "vestido", "palco", ["#2B2A3A #F4F1EA #F4F1EA", "#8A4A5A #F4F1EA #F4F1EA", "#3E5E7A #F4F1EA #F4F1EA"], "cozinha3 fofo3 retro1 escolar1", "vestido avental uniforme", "Uniforme de café", "Café uniform", "Uniforme de café", enfeite="avental", manga="bufante", gola="gola", y0=0.17, largo=0.38, inteiro=True, sil="volumosa", pinta={"camisa": 0, "calca": "pele"})
T("tr_princesa", "vestido", "reinos ribalta", ["#8EC9E8 #F4F1EA #E0B14A", "#F2B6C6 #F4F1EA #E0B14A", "#F2C94C #F4F1EA #C8322B", "#B9A4E0 #F4F1EA #C9CED8"], "realeza3 fada2 festa2 romantico2 magia1", "vestido longa volumosa", "Vestido de baile", "Ball gown", "Vestido de baile", enfeite="camadas", manga="bufante", y0=0.03, largo=0.50, prega=0.05, inteiro=True, rar=1, sil="longa volumosa", pinta={"camisa": 0, "calca": "pele"})
T("tr_magica", "vestido", "palco", ["#F4F1EA #D9698A #F2C94C", "#F4F1EA #5B6BD0 #F2C94C", "#2B2A3A #8E5AC8 #C9CED8", "#F4F1EA #3E9A78 #F2C94C"], "magia3 heroi1 fofo3 idol2 escolar1", "vestido laco gola", "Vestido de guardiã", "Guardian dress", "Vestido de guardiana", enfeite="laco", gola="marinheira", manga="bufante", y0=0.19, largo=0.40, prega_cor=True, prega=0.07, inteiro=True, rar=1, sil="volumosa", pinta={"camisa": 0, "calca": "pele"})
T("tr_fada", "vestido", "reinos", ["#8CC47A #F4F1EA #F2B6C6", "#F2B6C6 #F4F1EA #D9698A", "#B9A4E0 #F4F1EA #8EC9E8"], "fada3 natureza3 romantico2 magia1 boemio1", "vestido flores", "Vestido de pétalas", "Petal dress", "Vestido de pétalos", enfeite="flores", y0=0.17, largo=0.39, prega=0.12, inteiro=True, sil="solta", pinta={"camisa": 0, "calca": "pele"})
T("tr_circo", "blazer", "engrenagem", ["#C8322B #F2C94C #E0B14A", "#5B3E8C #F2C94C #E0B14A"], "circo3 chamativo2 festa1 steampunk1 capitao1", "casaco uniforme brilho", "Casaca de picadeiro", "Ringmaster coat", "Casaca de circo", escudo=True)
T("tr_couro", "jaqueta_couro", "trama meianoite", ["#23262E #C9CED8 #F4F1EA", "#6E3A28 #E0B14A #F4F1EA", "#8A2F3A #C9CED8 #23262E"], "rua3 musica3 cacador1 punk2 retro1 noite2 vilao1", "jaqueta couro", "Jaqueta de couro", "Leather jacket", "Chaqueta de cuero")
T("tr_tachas", "jaqueta_couro", "orbita", ["#23262E #E4572E #55506B", "#3A3D4A #B7F24C #23262E"], "punk3 sobrevivente3 cyber2 musica2 rua1", "jaqueta couro tachas", "Jaqueta de tachas", "Studded jacket", "Chaqueta con tachuelas", tachas=True)
T("tr_jaqueta", "jaqueta", "basico_c basico_m", ["#C8322B #F4F1EA #23262E", "#2F4A7A #F2C94C #F4F1EA", "#3E9A78 #F4F1EA #23262E"], "escolar1 rua2 jovem3 esportivo2 casual2 treinador2 gamer1", "jaqueta uniforme", "Jaqueta de time", "Varsity jacket", "Chaqueta universitaria", manga="punho")
T("tr_jaleco", "jaleco", "engrenagem", ["#F4F1EA #2F7FD6 #8EC9E8", "#F4F1EA #3E9A78 #C9E0D0"], "cientista3 tecnologia2 trabalho1 curandeiro1", "jaleco longa uniforme", "Jaleco de laboratório", "Lab coat", "Bata de laboratorio", manga="longa")
T("tr_macacao", "macacao", "basico_c basico_m", ["#F4F1EA #4A62B8 #E0B14A", "#C8322B #3A4A78 #E0B14A", "#F2B33D #4A62B8 #E0B14A", "#8EC9E8 #7A5232 #E0B14A"], "campo2 casual2 artistico2 aventura1 trabalho1 mecanico3 gamer1", "macacao jeans", "Jardineira jeans", "Denim overalls", "Peto vaquero", pinta={"camisa": 0, "calca": 1}, inteiro=True)
# moda
T("tr_social", "social", "basico_m", ["#F4F1EA #2F4A7A #F4F1EA", "#CFE0F4 #8A2F3A #F4F1EA", "#F4F1EA #23262E #F4F1EA"], "trabalho3 formal3 classico2 elegante1 minimal1 escolar1", "camisa gravata", "Camisa social com gravata", "Dress shirt with tie", "Camisa con corbata", manga="punho")
T("tr_botoes", "camisa", "basico_m", ["#F4F1EA #8A8F9A", "#8FB7DC #F4F1EA", "#E8C4B0 #F4F1EA", "#4E6B4A #E8D9B0"], "trabalho2 casual2 minimal2 classico2 conforto1", "camisa botoes", "Camisa de botão", "Button shirt", "Camisa de botones", enfeite="botoes", manga="longa")
T("tr_polo", "polo", "basico_m", ["#2F4A7A #F4F1EA", "#F4F1EA #C8322B", "#3E9A78 #F4F1EA"], "esportivo1 casual3 classico2 trabalho1 campo1", "camisa", "Camisa polo", "Polo shirt", "Polo", )
T("tr_listras", "camisa", "basico_m mare", ["#F4F1EA #2F4A7A", "#F4F1EA #C8322B", "#F2C94C #F4F1EA"], "praia2 casual3 romantico1 retro2 artistico2 jovem1", "camiseta listras", "Camiseta listrada", "Striped tee", "Camiseta a rayas", enfeite="listras")
T("tr_xadrez", "xadrez", "basico_m", ["#C4473A #7E2A28 #F2D9B0", "#3E7A5E #23483A #F2D9B0", "#4A6FA8 #2A3F66 #F4F1EA"], "campo3 casual2 conforto2 frio1 rua1 aventura1", "camisa xadrez", "Camisa xadrez", "Plaid shirt", "Camisa a cuadros", manga="longa")
T("tr_moletom", "moletom", "basico_m basico_c", ["#8A8F9A #6A6E7C #F4F1EA", "#D9698A #B8446A #F4F1EA", "#23262E #3A3D4A #F2C94C", "#6D7FD8 #4E5DB0 #F4F1EA"], "conforto3 casual3 rua2 jovem2 frio1 gamer2", "moletom", "Moletom com capuz", "Hoodie", "Sudadera con capucha", manga="punho", sil="solta")
T("tr_agasalho", "agasalho", "basico_m trama", ["#2F4A7A #F4F1EA #C8322B", "#C8322B #F4F1EA #F4F1EA", "#23262E #B7F24C #B7F24C"], "esportivo3 rua2 conforto2 retro1 treinador2", "jaqueta ziper treino", "Agasalho esportivo", "Track jacket", "Chaqueta de chándal", manga="punho")
T("tr_time", "time", "trama", ["#1F9D5B #FFD43B #F4F1EA", "#C8322B #F4F1EA #F4F1EA", "#F4F1EA #2F4A7A #2F4A7A"], "esportivo3 casual1 jovem2 rua1", "camiseta treino", "Camisa de jogo", "Team jersey", "Camiseta de juego", numero=10)
T("tr_regata", "regata", "trama mare", ["#F4F1EA #2F7FD6", "#E4572E #F4F1EA", "#23262E #B7F24C", "#3E9A78 #F2C94C"], "esportivo3 praia2 calor3 casual1 luta1", "regata", "Regata", "Tank top", "Camiseta de tirantes", pinta=NU)
T("tr_havaiana", "havaiana", "mare", ["#E4572E #F2C94C #F4F1EA #F2B6C6", "#2F9AA8 #F4F1EA #F2C94C #F2B33D", "#F4F1EA #E4572E #3E9A78 #D9698A"], "praia3 calor3 chamativo2 festa1 boemio1", "camisa flores", "Camisa florida", "Floral shirt", "Camisa floreada")
T("tr_babado", "camisa", "florinda", ["#F4F1EA #F2B6C6", "#F2B6C6 #F4F1EA", "#E8D9B0 #C48A5A"], "romantico3 fofo1 elegante1 campo1 festa1", "blusa babado", "Blusa de babados", "Ruffled blouse", "Blusa de volantes", enfeite="babado", manga="bufante")
T("tr_laco", "camisa", "florinda", ["#F4F1EA #2B2730", "#F4EAD2 #8A2F3A", "#B9D4E8 #F4F1EA"], "romantico2 trabalho2 classico2 elegante2 retro1 escolar1", "blusa laco", "Blusa de laço", "Bow blouse", "Blusa con lazada", enfeite="laco", manga="punho")
T("tr_bordada", "camisa", "mare florinda", ["#F4F1EA #E4572E #3E9A78", "#F4EAD2 #5B6BD0 #D9698A", "#8A4A5A #F2C94C #F4F1EA"], "boemio3 campo2 artistico2 romantico2 praia1 natureza1", "blusa flores", "Bata bordada", "Embroidered tunic", "Blusón bordado", enfeite="flores", manga="larga", sil="solta")
T("tr_blazer", "blazer", "mirante", ["#2F3A56 #F4F1EA #C9CED8", "#C9B48A #F4F1EA #7A5232", "#23262E #F4F1EA #E0B14A", "#8A2F3A #F4F1EA #E0B14A"], "trabalho3 elegante3 formal2 classico2 minimal1", "blazer casaco", "Blazer", "Blazer", "Americana")
T("tr_blazer_esc", "blazer", "basico_c florinda", ["#2F4A7A #F4F1EA #E0B14A", "#4E6B4A #F4F1EA #E0B14A", "#8A2F3A #F4F1EA #E0B14A"], "escolar3 classico2 retro1 jovem1 detetive1", "blazer uniforme", "Blazer de colégio", "School blazer", "Blazer de colegio", escudo=True)
T("tr_terno", "terno", "mirante", ["#3A3D4A #8A2F3A #F4F1EA", "#2F3A56 #C9CED8 #F4F1EA", "#C9B48A #4E6B4A #F4F1EA"], "formal3 trabalho3 elegante3 classico3 espiao2 detetive1", "terno gravata", "Terno", "Suit jacket", "Traje", manga="longa")
T("tr_smoking", "smoking", "ribalta", ["#23262E #23262E #E0B14A", "#F4F1EA #23262E #E0B14A", "#6E2A3A #23262E #E0B14A"], "formal3 elegante3 festa3 noite3 ladrao2 espiao2 musica1", "terno", "Smoking", "Tuxedo", "Esmoquin", manga="longa", rar=1)
T("tr_colete", "colete", "mirante engrenagem", ["#F4F1EA #6E4A2E #8A2F3A #E0B14A", "#F4F1EA #3A3D4A #C8322B #E0B14A", "#CFE0F4 #4B3A6C #E0B14A #E0B14A"], "classico3 retro3 steampunk3 elegante2 detetive2 formal1 circo1", "colete", "Colete com corrente", "Waistcoat with chain", "Chaleco con cadena", manga="longa")
T("tr_cardiga", "cardiga", "nena", ["#C48A5A #F4F1EA #7A5232", "#8FA88A #F4F1EA #F4EAD2", "#D9698A #F4F1EA #F4F1EA", "#6A6E7C #F4F1EA #23262E"], "conforto3 frio2 casual2 romantico1 trabalho1 retro1 campo1", "casaco la", "Cardigã de botão", "Button cardigan", "Cárdigan de botones", sil="solta")
T("tr_trico", "camisa", "nena", ["#F4EAD2 #C9B48A", "#8A2F3A #F4EAD2", "#4E6B8A #F4F1EA", "#D9A441 #7A5232"], "frio3 conforto3 campo2 classico1 casual1", "la", "Suéter de tricô", "Knit sweater", "Suéter de punto", enfeite="listras", manga="punho", materia=MALHA)
T("tr_inverno", "casaco", "nena mirante", ["#C9A878 #F4EAD2 #F4F1EA", "#6E2A3A #F4EAD2 #23262E", "#4A4E5C #C9CED8 #F4F1EA", "#F4F1EA #C9B48A #C9B48A"], "frio3 elegante2 classico2 romantico1 minimal1", "casaco longa la", "Casaco de inverno", "Winter coat", "Abrigo de invierno", gola="pelo", fechado=True, y0=0.12, sil="longa")
T("tr_evento", "vestido", "ribalta", ["#8A1F3A #E0B14A #E0B14A", "#1F3A5E #C9CED8 #C9CED8", "#23262E #E0B14A #E0B14A", "#2E7A5E #E0B14A #E0B14A"], "festa3 noite3 elegante3 chamativo2 formal2 musica1 idol1", "vestido longa brilho", "Vestido longo de brilho", "Sparkling evening gown", "Vestido largo de brillo", enfeite="brilho", y0=0.04, largo=0.36, prega=0.02, materia=LISO, inteiro=True, rar=1, sil="longa", pinta={"camisa": "pele", "calca": "pele"})
T("tr_tubinho", "vestido", "mirante", ["#23262E #E0B14A", "#8A2F3A #23262E", "#2F4A7A #F4F1EA", "#F4F1EA #23262E"], "elegante3 trabalho2 minimal3 classico3 formal2 noite2", "vestido justa", "Vestido tubinho", "Shift dress", "Vestido recto", y0=0.15, largo=0.30, prega=0.0, inteiro=True, sil="justa", pinta={"camisa": "pele", "calca": "pele"})
T("tr_rodado", "vestido", "florinda", ["#C8322B #F4F1EA #F4F1EA", "#F2C94C #23262E #23262E", "#8EC9E8 #F4F1EA #F4F1EA", "#23262E #F4F1EA #C8322B"], "retro3 romantico2 festa2 danca3 fofo1 chamativo1", "vestido volumosa bolinhas", "Vestido rodado de bolinhas", "Polka dot swing dress", "Vestido de lunares con vuelo", enfeite="bolinhas", y0=0.16, largo=0.43, prega=0.05, inteiro=True, sil="volumosa", pinta={"camisa": "pele", "calca": "pele"})
T("tr_florido", "vestido", "mare florinda", ["#F4F1EA #D9698A #F2B33D", "#F2C94C #F4F1EA #E4572E", "#9CCFC0 #F4F1EA #D9698A"], "romantico3 praia2 campo3 calor2 boemio2 natureza1", "vestido flores", "Vestido florido", "Floral dress", "Vestido de flores", enfeite="flores", y0=0.14, largo=0.39, inteiro=True, sil="solta", pinta={"camisa": "pele", "calca": "pele"})
T("tr_longo_boho", "vestido", "mare", ["#F4EAD2 #C48A5A #8A4A2E", "#C4674A #F4EAD2 #F2C94C", "#4E6B4A #F4EAD2 #C48A5A"], "boemio3 praia2 artistico2 natureza2 campo1 calor1", "vestido longa", "Vestido longo de feira", "Market maxi dress", "Vestido largo de feria", enfeite="fenda", y0=0.04, largo=0.39, prega=0.05, manga="larga", inteiro=True, sil="longa solta", pinta={"camisa": 0, "calca": "pele"})
T("tr_tule", "vestido", "florinda", ["#F2B6C6 #F4F1EA #D9698A", "#F4F1EA #E8D9B0 #C9B48A", "#B9A4E0 #F4F1EA #8E5AC8"], "romantico3 festa3 fofo2 danca2 elegante1", "vestido volumosa", "Vestido de tule", "Tulle dress", "Vestido de tul", enfeite="camadas", y0=0.13, largo=0.43, prega=0.08, inteiro=True, sil="volumosa", pinta={"camisa": "pele", "calca": "pele"})

# ---------------------------------------------------------------- pernas
def G(id, feitio, col, tons, temas, e, pt, en, es, **k):
    k.setdefault("pinta", CAL)
    P(id, "pernas", feitio, col, tons, temas, e, pt, en, es, **k)

G("pn_jeans", "calca", "basico_c basico_m", ["#3F5C96 #C9CED8", "#23304E #C9CED8", "#8FA9CC #F4F1EA", "#3A3D4A #8A8F9A"], "casual3 rua2 campo1 jovem1 aventura1 musica1", "calca jeans", "Calça jeans", "Jeans", "Vaqueros", materia=JEANS, enfeite="barra")
G("pn_rasgada", "calca", "trama orbita", ["#4A6FA8 #C9CED8 #EEB993", "#23262E #C9CED8 #EEB993"], "rua3 punk3 musica2 jovem2 sobrevivente2", "calca jeans rasgada", "Jeans rasgado", "Ripped jeans", "Vaqueros rotos", materia=JEANS, enfeite="rasgo")
G("pn_social", "calca", "basico_m", ["#3A3D4A", "#C9B48A", "#2F3A56", "#F4F1EA"], "trabalho3 formal3 classico3 elegante2 minimal2 detetive1 espiao1", "calca", "Calça de vinco", "Pressed trousers", "Pantalón de pinzas", materia=LA, enfeite="vinco")
G("pn_cargo", "calca", "basico_c trama", ["#6B6A4A #3E3E2A", "#3A3D4A #E4572E", "#C9B48A #7A5232"], "aventura3 militar2 sobrevivente3 rua2 cacador1 treinador1 ninja1", "calca bolsos", "Calça cargo", "Cargo pants", "Pantalón cargo", enfeite="bolsos", folga=0.022)
G("pn_ninja", "calca", "basico_c", ["#23262E #55506B", "#2F4A7A #F4F1EA", "#3E4E3A #C9B48A", "#E4772E #23262E"], "ninja3 luta2 misterio1 oriental1", "calca", "Calça de treino ninja", "Ninja trousers", "Pantalón ninja", enfeite="barra", folga=0.02)
G("pn_hakama", "hakama", "vento", ["#2F3A56 #F4F1EA", "#8A2F3A #F4F1EA", "#3A3D4A #C9CED8", "#F4F1EA #23262E"], "samurai3 oriental3 luta1 elegante1", "calca larga longa", "Calça larga de pregas", "Wide pleated trousers", "Pantalón ancho plisado", sil="longa solta")
G("pn_malha", "calca", "basico_c", ["#23262E #4FE0E0", "#C8322B #F4F1EA", "#2F7FD6 #F4F1EA", "#F4F1EA #C9CED8"], "heroi3 cyber1 luta1 espacial1 danca1", "calca justa", "Calça de malha justa", "Tight leggings", "Mallas ajustadas", materia=MALHA, folga=0.006, sil="justa")
G("pn_luz", "calca", "orbita", ["#23262E #4FE0E0", "#3A3D4A #E4572E", "#F4F1EA #B7F24C"], "cyber3 espacial2 mecha2 gamer1 tecnologia2 robo1", "calca tecnologia justa", "Calça de neon", "Neon trousers", "Pantalón de neón", materia=MALHA, enfeite="luz")
G("pn_couraca", "tanga", "reinos", ["#7A5232 #4E3424 #C9B48A", "#3A3D4A #23262E #6A6E7C", "#8A2F3A #E0B14A #23262E"], "medieval3 cavaleiro2 barbaro3 luta1 cacador2", "saiote couro", "Saiote de couro", "Leather tassets", "Faldar de cuero", pinta={"calca": 2})
G("pn_moletom", "calca", "basico_m trama", ["#8A8F9A #F4F1EA", "#23262E #F4F1EA", "#2F4A7A #C8322B"], "esportivo3 conforto3 casual2 rua1 treinador1", "calca treino", "Calça de moletom", "Sweatpants", "Pantalón de chándal", materia=MALHA, enfeite="listra", n=2, folga=0.02)
G("pn_shorts", "calca", "basico_m mare", ["#C9B48A #7A5232", "#4A6FA8 #F4F1EA", "#E4572E #F4F1EA", "#F4F1EA #C9CED8"], "praia3 calor3 casual2 esportivo1 aventura1 jovem1", "shorts", "Bermuda", "Shorts", "Bermudas", y0=0.20, abre=0.02, enfeite="barra", pinta=PERNA_NUA)
G("pn_pregas", "saia", "basico_c florinda", ["#2F4A7A #F4F1EA #F4F1EA", "#8A2F3A #F2C94C #23262E", "#23262E #D9698A #D9698A", "#D9698A #F4F1EA #F4F1EA"], "escolar3 magia2 idol2 fofo2 jovem2 retro1", "saia pregas", "Saia de pregas", "Pleated skirt", "Falda plisada", pregas=True, prega=0.07, y0=0.19, largo=0.37, pinta=PERNA_NUA)
G("pn_xadrez", "saia", "florinda meianoite", ["#8A2F3A #23262E #23262E", "#4E6B4A #F2C94C #23262E", "#3A3D4A #F4F1EA #C8322B"], "escolar2 retro2 rua1 gotico1 punk2 classico1 detetive1 frio1", "saia xadrez", "Saia xadrez", "Plaid skirt", "Falda escocesa", enfeite="xadrez", prega=0.05, y0=0.18, largo=0.36, materia=LA, pinta=PERNA_NUA)
G("pn_rodada", "saia", "florinda ribalta", ["#F4F1EA #E8D9B0 #E0B14A", "#C8322B #F4F1EA #23262E", "#8EC9E8 #F4F1EA #F4F1EA"], "romantico3 danca3 retro2 festa2 fofo1", "saia volumosa", "Saia rodada de tule", "Tulle swing skirt", "Falda de tul con vuelo", enfeite="tule", y0=0.15, largo=0.44, sil="volumosa", pinta=PERNA_NUA)
G("pn_longa", "saia", "mare reinos", ["#C4674A #F2C94C #7A5232", "#4E6B4A #F4EAD2 #7A5232", "#6E4A7A #E0B14A #E0B14A", "#F4EAD2 #C48A5A #7A5232"], "boemio3 campo2 medieval2 natureza2 bruxaria2 praia1 danca2 artistico1", "saia longa", "Saia longa de barrado", "Long bordered skirt", "Falda larga con cenefa", enfeite="barra", y0=0.05, largo=0.37, prega=0.05, sil="longa solta", pinta=PERNA_NUA)
G("pn_lapis", "saia", "mirante", ["#23262E #23262E #E0B14A", "#3A4A6E #3A4A6E #C9CED8", "#8A6A5A #8A6A5A #23262E"], "trabalho3 elegante3 classico3 formal3 minimal2 espiao1", "saia justa", "Saia lápis", "Pencil skirt", "Falda lápiz", prega=0.0, y0=0.15, largo=0.306, materia=LA, sil="justa", pinta=PERNA_NUA)
G("pn_pantalona", "calca", "mirante ribalta", ["#F4F1EA #C9B48A", "#23262E #23262E", "#2E7A5E #2E7A5E", "#8A1F3A #8A1F3A"], "elegante3 noite2 festa2 minimal2 boemio1 retro2 formal1", "calca larga", "Pantalona", "Palazzo trousers", "Pantalón palazzo", abre=0.05, y0=0.03, sil="longa solta")

# ---------------------------------------------------------------- pés
def S(id, feitio, col, tons, temas, e, pt, en, es, **k):
    k.setdefault("pinta", SAP)
    P(id, "pes", feitio, col, tons, temas, e, pt, en, es, **k)

S("pe_tenis", "tenis", "basico_c basico_m", ["#F4F1EA #C9CED8 #F4F1EA", "#C8322B #F4F1EA #F4F1EA", "#23262E #F4F1EA #F4F1EA", "#2F7FD6 #F4F1EA #F4F1EA"], "casual3 jovem2 esportivo2 conforto2 rua1 gamer1 treinador1 escolar1", "tenis", "Tênis de lona", "Canvas sneakers", "Zapatillas de lona", bico=True)
S("pe_corrida", "tenis", "basico_m trama", ["#E4572E #F4F1EA #23262E", "#23262E #B7F24C #B7F24C", "#F4F1EA #2F7FD6 #2F7FD6"], "esportivo3 rua2 conforto2 danca1", "tenis treino", "Tênis de corrida", "Running shoes", "Zapatillas de correr", sola=0.05, materia=MALHA)
S("pe_luz", "tenis", "orbita trama", ["#23262E #4FE0E0 #3A3D4A", "#F4F1EA #D9698A #F4F1EA"], "cyber3 gamer3 rua2 chamativo2 espacial1 tecnologia1", "tenis tecnologia", "Tênis de sola acesa", "Light-up sneakers", "Zapatillas con luz", luz=True, sola=0.05)
S("pe_bota", "bota", "basico_c basico_m", ["#6E4A2E #4E3424 #2E2018", "#23262E #55506B #23262E", "#F4F1EA #C9CED8 #C9CED8", "#8A2F3A #E0B14A #23262E"], "aventura3 medieval2 heroi2 pirata2 campo2 cacador2 militar1 frio2 musica1", "bota", "Bota de cano", "Tall boots", "Botas altas", enfeite="dobra")
S("pe_heroi", "bota", "basico_c", ["#C8322B #F2C94C #23262E", "#2F7FD6 #F4F1EA #23262E", "#F2C94C #C8322B #23262E", "#F4F1EA #D9698A #D9698A"], "heroi3 magia2 idol1 luta1 circo1", "bota", "Bota de herói", "Hero boots", "Botas de héroe", materia=LISO)
S("pe_coturno", "bota", "trama meianoite", ["#23262E #F4F1EA #23262E", "#6E3A28 #F2C94C #23262E", "#8A2F3A #23262E #23262E"], "punk3 gotico3 rua2 musica2 sobrevivente3 militar3 cacador2", "bota coturno", "Coturno", "Combat boots", "Botas militares", enfeite="cadarco", sola=0.055, alto=0.18)
S("pe_fivela", "bota", "engrenagem reinos", ["#4E3424 #7A5232 #2E2018", "#23262E #6E2A2E #23262E"], "pirata3 steampunk3 medieval2 capitao2 cacador1 cavaleiro1", "bota fivela", "Bota de fivelas", "Buckled boots", "Botas de hebillas", enfeite="fivela", alto=0.23)
S("pe_greva", "bota", "basico_c reinos", ["#4A4E5C #B9C0CC #D9B25A", "#8A6A3A #D9B25A #C8322B", "#3A3446 #6A5A8C #C8322B"], "cavaleiro3 medieval2 heroi1 mecha1", "bota metal", "Grevas de espuma", "Foam greaves", "Grebas de espuma", enfeite="placa", alto=0.22)
S("pe_espaco", "bota", "orbita", ["#F4F1EA #4FE0E0 #8A8F9A", "#3A3D4A #E4572E #23262E"], "espacial3 mecha3 cyber2 robo3", "bota tecnologia", "Bota espacial", "Space boots", "Botas espaciales", enfeite="luz", alto=0.22, sola=0.055, materia=LISO)
S("pe_asa", "bota", "palco", ["#F4F1EA #8EC9E8 #E0B14A", "#E0B14A #F4F1EA #E0B14A"], "angelical3 magia2 heroi1 idol1 fada1", "bota asas", "Bota alada", "Winged boots", "Botas aladas", enfeite="asa", rar=1)
S("pe_tamanco", "sandalia", "basico_c", ["#8A5A34 #C8322B #F4F1EA", "#4E3424 #23262E #F4F1EA", "#C9A878 #2F4A7A #F4F1EA"], "oriental3 samurai3 ninja2", "sandalia tamanco", "Tamanco com meia", "Wooden clogs with socks", "Zuecos con calcetín", dente=True, meia=True, pinta={"sapato": 2})
S("pe_ninja", "sandalia", "vento", ["#23262E #2F4A7A #F4F1EA", "#3A3D4A #23262E #C9CED8"], "ninja3 luta2 oriental1 aventura1", "sandalia", "Sandália de treino", "Training sandals", "Sandalias de entreno", cano=True, pinta={"sapato": "pele"})
S("pe_rasteira", "sandalia", "basico_m mare", ["#C48A5A #8A5A34 #F4EAD2", "#F4F1EA #E0B14A #F4EAD2", "#23262E #23262E #F4EAD2"], "praia3 calor3 boemio3 campo1 natureza2 fada1 casual1", "sandalia", "Rasteirinha", "Flat sandals", "Sandalias planas", pinta={"sapato": "pele"})
S("pe_social", "sapato", "basico_m", ["#23262E #55506B #23262E", "#6E4A2E #4E3424 #2E2018", "#C9A878 #7A5232 #4E3424"], "trabalho3 formal3 classico3 elegante2 detetive2 espiao2 ladrao1", "sapato", "Sapato social", "Dress shoes", "Zapatos de vestir", enfeite="cadarco")
S("pe_boneca", "sapato", "basico_c florinda", ["#23262E #C9CED8 #23262E", "#8A2F3A #E0B14A #23262E", "#F4F1EA #D9698A #F4F1EA"], "escolar3 gotico2 fofo3 retro2 romantico2 cozinha2 danca2 idol1", "sapato", "Sapato boneca", "Mary Janes", "Merceditas", enfeite="tira")
S("pe_salto", "sapato", "mirante ribalta", ["#23262E #E0B14A #23262E", "#8A1F3A #E0B14A #23262E", "#E8C4B0 #E0B14A #C48A5A", "#E0B14A #F4F1EA #E0B14A"], "elegante3 festa3 noite3 formal2 realeza2 trabalho1", "sapato salto", "Sapato de salto", "Heels", "Zapatos de tacón", salto=True, enfeite="brilho")
S("pe_laco", "sapato", "florinda reinos", ["#F2B6C6 #D9698A #F4F1EA", "#F4F1EA #E0B14A #F4F1EA", "#8EC9E8 #F4F1EA #F4F1EA"], "romantico3 realeza3 fada2 fofo2 danca3 festa1", "sapato laco", "Sapatilha de laço", "Bow flats", "Bailarinas con lazo", enfeite="laco", materia=ALGODAO)
S("pe_mocassim", "sapato", "mirante nena", ["#6E4A2E #E0B14A #2E2018", "#2F3A56 #C9CED8 #23262E", "#C9B48A #8A5A34 #4E3424"], "classico2 casual2 trabalho2 conforto2 campo1 retro1 minimal1", "sapato", "Mocassim", "Loafers", "Mocasines", enfeite="fivela")

# ---------------------------------------------------------------- costas
def B(id, feitio, col, tons, temas, e, pt, en, es, **k):
    P(id, "costas", feitio, col, tons, temas, e, pt, en, es, **k)

B("ct_capa", "capa", "basico_c", ["#C8322B #8E2320 #F2C94C", "#23262E #8A2F3A #C9CED8", "#2F7FD6 #1F5AA0 #F2C94C", "#F4F1EA #C9CED8 #E0B14A"], "heroi3 realeza1 cavaleiro1 magia1", "capa longa", "Capa esvoaçante", "Flowing cape", "Capa al viento")
B("ct_manto", "capa", "reinos", ["#8A2F3A #F4EAD2 #E0B14A", "#4B3A8C #C9B8E0 #E0B14A", "#3E5E4A #C9B48A #E0B14A"], "realeza3 medieval3 cavaleiro2 magia2", "capa longa", "Manto com barra dourada", "Gold-trimmed mantle", "Manto con cenefa dorada", barra=True, y0=0.04, materia=LA)
B("ct_noite", "capa", "meianoite", ["#23262E #8A2F3A #C9CED8", "#2A2440 #8E5AC8 #C9CED8"], "sombrio3 gotico3 vilao3 misterio2 bruxaria2 ladrao2", "capa longa", "Capa da meia-noite", "Midnight cape", "Capa de medianoche", barra=True, y0=0.03)
B("ct_capinha", "capa", "vento florinda", ["#6B6A4A #4E4A34 #8A5A34", "#8A2F3A #6E2A2E #E0B14A", "#C9A878 #8A5A34 #7A5232"], "aventura3 cacador3 medieval1 natureza1 frio1 romantico1", "capa curta", "Capinha de viagem", "Travel capelet", "Capita de viaje", y0=0.30, materia=LA)
B("ct_fada", "asas", "reinos", ["#8FD3F5 #C9A2F0 #F4F1EA", "#F5A3C4 #FFDB7A #F4F1EA", "#A6E38A #8FD3F5 #F4F1EA"], "fada3 natureza2 magia2", "asas", "Asas de fada", "Fairy wings", "Alas de hada", tipo="fada")
B("ct_anjo", "asas", "palco", ["#F4F1EA #DCE6F4", "#2B2730 #55506B", "#FBE6B0 #F4F1EA"], "angelical3 magia1 idol1 heroi1", "asas", "Asas de penas", "Feathered wings", "Alas de plumas", tipo="anjo", rar=1)
B("ct_morcego", "asas", "meianoite", ["#3A2A4A #8A2F3A", "#23262E #55506B", "#6E2A2E #23262E"], "sombrio3 demonio3 gotico2 vilao2 dragao3", "asas", "Asas de morcego", "Bat wings", "Alas de murciélago", tipo="morcego")
B("ct_mecha", "asas", "orbita", ["#DDE3EE #4FE0E0", "#C8322B #F2C94C"], "mecha3 robo2 espacial2 cyber2", "asas metal tecnologia", "Asas mecânicas", "Mechanical wings", "Alas mecánicas", tipo="mecha", rar=1)
B("ct_foguete", "mochila", "orbita", ["#DDE3EE #C8322B #F2B33D", "#3A3D4A #E4772E #4FE0E0"], "espacial3 aventura1 mecha2 robo1 steampunk1", "mochila tecnologia metal", "Mochila a jato", "Jetpack", "Mochila propulsora", tipo="foguete")
B("ct_escola", "mochila", "basico_c basico_m", ["#C8322B #7A2A28", "#2F4A7A #23262E", "#F2B33D #7A5232", "#3E9A78 #23262E"], "escolar2 jovem2 casual2 aventura1 treinador2 rua1", "mochila", "Mochila", "Backpack", "Mochila", tipo="escola")
B("ct_viagem", "mochila", "basico_c mare", ["#7A6A42 #C48A5A #8A8F9A", "#3E6A5A #C8322B #C9B48A"], "aventura3 sobrevivente3 campo2 natureza1 treinador1", "mochila", "Mochilão de expedição", "Expedition pack", "Mochila de expedición", tipo="viagem")
B("ct_aljava", "mochila", "reinos", ["#7A5232 #4E3424 #C8322B", "#3E4E3A #7A5232 #F4F1EA"], "cacador3 natureza2 medieval2 aventura2", "aljava arma", "Aljava de flechas", "Quiver", "Carcaj", tipo="aljava")
B("ct_espada", "mochila", "basico_c", ["#C9CED8 #4E3424 #E0B14A", "#23262E #8A2F3A #C9CED8", "#DDE3EE #2F4A7A #E0B14A"], "aventura2 cavaleiro2 heroi1 medieval2 cacador2 luta1 samurai1", "espada arma", "Espadão de espuma nas costas", "Foam greatsword on the back", "Espadón de espuma a la espalda", tipo="espada")
B("ct_espadas", "mochila", "vento", ["#3A3D4A #23262E #E0B14A", "#8A2F3A #23262E #C9CED8"], "ninja3 samurai3 luta2 cacador1", "espada arma", "Duas lâminas de espuma", "Twin foam blades", "Dos hojas de espuma", tipo="espadas")
B("ct_violao", "mala", "trama", ["#8A5A34 #23262E #E0B14A"], "musica2 rua1 casual1 trabalho1 jovem1", "bolsa", "Bolsa carteiro", "Messenger bag", "Bandolera")
B("ct_tiracolo", "mala", "basico_m engrenagem", ["#8A5A34 #4E3424 #E0B14A", "#23262E #55506B #C9CED8", "#D9698A #B8446A #E0B14A"], "casual2 aventura1 boemio1 detetive2 steampunk1 trabalho1 campo1", "bolsa couro", "Bolsa de lado", "Crossbody bag", "Bolso cruzado")

# ---------------------------------------------------------------- detalhe (pescoço e cintura)
def D(id, feitio, col, tons, temas, e, pt, en, es, **k):
    P(id, "detalhe", feitio, col, tons, temas, e, pt, en, es, **k)

D("dt_cachecol", "cachecol", "nena basico_c", ["#C8322B #F4F1EA", "#2F4A7A #C9CED8", "#D9A441 #7A5232", "#8FA88A #F4EAD2"], "frio3 conforto2 escolar2 casual1 romantico1 campo1 detetive1", "cachecol la", "Cachecol", "Scarf", "Bufanda")
D("dt_vento", "cachecol", "vento", ["#C8322B #F2C94C", "#23262E #C8322B", "#2F7FD6 #F4F1EA", "#F4F1EA #C8322B"], "ninja3 heroi3 aventura1 luta1 misterio1", "cachecol capa", "Cachecol ao vento", "Windblown scarf", "Bufanda al viento", ao_vento=True)
D("dt_gema", "colar", "basico_c", ["#E0B14A #C8322B", "#C9CED8 #4FC0E0", "#E0B14A #3E9A78", "#C9CED8 #8E5AC8"], "magia3 fada2 realeza2 bruxaria2 curandeiro1", "colar joia", "Colar de gema", "Gem necklace", "Collar de gema", pingente="gema")
D("dt_medalhao", "colar", "engrenagem reinos", ["#E0B14A #C48A5A #4E3424", "#C9CED8 #8A8F9A #23262E"], "aventura2 steampunk2 pirata2 cacador1 medieval1 misterio1", "colar joia", "Medalhão antigo", "Old medallion", "Medallón antiguo", pingente="medalhao", fundo=0.10)
D("dt_presa", "colar", "vento mare", ["#8A5A34 #F4EAD2", "#23262E #F4EAD2"], "natureza3 barbaro3 cacador2 praia2 boemio2 animal2", "colar", "Colar de presas", "Fang necklace", "Collar de colmillos", pingente="presa")
D("dt_perolas", "colar", "mirante", ["#F7F1E8", "#3A3D4A", "#F2D0D8"], "elegante3 classico3 formal2 festa2 retro2 realeza1", "colar joia", "Colar de pérolas", "Pearl necklace", "Collar de perlas", perolas=True, fundo=0.06)
D("dt_coracao", "colar", "basico_m palco", ["#E0B14A #D9698A", "#C9CED8 #C8322B"], "romantico3 fofo2 jovem2 casual1 idol1 noite1", "colar joia", "Colar de coração", "Heart necklace", "Collar de corazón", pingente="coracao")
D("dt_estrela", "colar", "ribalta palco", ["#E0B14A #E0B14A", "#C9CED8 #4FC0E0"], "festa3 idol2 musica2 chamativo2 noite2 magia1", "colar joia brilho", "Colar de estrela", "Star necklace", "Collar de estrella", pingente="estrela")
D("dt_gravata", "gravata", "mirante basico_c", ["#8A2F3A #E0B14A", "#2F4A7A #C9CED8", "#3E9A78 #F4F1EA", "#23262E #55506B"], "formal2 trabalho3 escolar3 classico1 espiao1", "gravata", "Gravata", "Necktie", "Corbata")
D("dt_borboleta", "gravata", "ribalta engrenagem", ["#23262E #55506B", "#C8322B #8E2320", "#F2C94C #B87F1E"], "formal2 festa2 circo3 retro2 cozinha1 detetive1 elegante1 cientista1", "gravata laco", "Gravata-borboleta", "Bow tie", "Pajarita", borboleta=True)
D("dt_lenco", "lenco", "basico_m reinos", ["#C8322B #F4F1EA", "#2F4A7A #F4F1EA", "#F2B33D #7A5232", "#F2B6C6 #D9698A"], "campo3 retro2 aventura2 elegante1 pirata1 treinador1 casual1 boemio1", "lenco", "Lenço no pescoço", "Neckerchief", "Pañuelo al cuello")
D("dt_bolsas", "cinto", "basico_c engrenagem", ["#4E3424 #E0B14A #8A5A34", "#23262E #C9CED8 #55506B"], "aventura3 ninja1 steampunk2 cacador2 mecanico3 sobrevivente2 pirata1", "cinto couro", "Cinto de bolsinhas", "Pouch belt", "Cinturón con bolsitas", tipo="bolsas")
D("dt_faixa", "cinto", "vento mare", ["#4E3424 #E0B14A #C8322B", "#23262E #C9CED8 #5B6BD0", "#7A5232 #E0B14A #F2B33D"], "pirata3 boemio2 oriental2 danca2 luta1 samurai1", "cinto faixa", "Faixa na cintura", "Waist sash", "Fajín", tipo="faixa")
D("dt_frascos", "cinto", "engrenagem meianoite", ["#4E3424 #C8322B #4FC0E0", "#23262E #B7F24C #8E5AC8"], "bruxaria3 steampunk2 cientista3 curandeiro3 cacador1 misterio1", "cinto frascos", "Cinto de poções", "Potion belt", "Cinturón de pociones", tipo="frascos")
D("dt_cracha", "cracha", "basico_c basico_m", ["#2F7FD6 #F4F1EA #C9CED8", "#C8322B #F4F1EA #C9CED8"], "trabalho2 tecnologia3 cientista1 gamer1", "cracha", "Crachá", "Badge", "Credencial")
D("dt_camera", "camera", "mare", ["#3A3D4A #C9CED8 #8A5A34", "#8A5A34 #C9CED8 #23262E"], "aventura1 praia2 artistico3 casual1 detetive1 jornalista3 campo1", "camera", "Câmera no pescoço", "Camera on a strap", "Cámara al cuello")

# ---------------------------------------------------------------- braços
def A(id, feitio, col, tons, temas, e, pt, en, es, **k):
    P(id, "bracos", feitio, col, tons, temas, e, pt, en, es, **k)

A("br_luva", "luvas", "basico_c nena", ["#F4F1EA #C9CED8", "#23262E #55506B", "#C8322B #F2C94C", "#7A5232 #4E3424"], "heroi2 frio3 elegante1 magia1 ladrao2 mecanico1 conforto1 circo1", "luvas", "Luvas", "Gloves", "Guantes", materia=ALGODAO)
A("br_luva_longa", "luvas", "ribalta palco", ["#F4F1EA #E0B14A", "#23262E #C9CED8", "#8A1F3A #E0B14A"], "elegante3 festa3 realeza2 idol2 noite3 magia2 gotico1", "luvas longa", "Luvas compridas", "Long gloves", "Guantes largos", longa=True, materia=LISO)
A("br_manopla", "luvas", "reinos", ["#4A4E5C #B9C0CC #D9B25A", "#8A6A3A #D9B25A #C8322B"], "cavaleiro3 medieval2 mecha1 barbaro1", "luvas metal", "Manoplas de espuma", "Foam gauntlets", "Guanteletes de espuma", placa=True, longa=True)
A("br_meio_dedo", "luvas", "basico_c trama", ["#23262E #55506B", "#7A5232 #E0B14A", "#8A2F3A #23262E"], "rua2 punk3 gamer2 luta2 cacador2 ninja1 musica1 sobrevivente2 treinador2", "luvas", "Luvas sem dedo", "Fingerless gloves", "Mitones", sem_dedo=True)
A("br_neon", "luvas", "orbita", ["#3A3D4A #23262E #4FE0E0", "#F4F1EA #C9CED8 #E4572E"], "cyber3 espacial3 mecha3 robo2 tecnologia2", "luvas tecnologia", "Luvas de circuito", "Circuit gloves", "Guantes de circuito", luz=True, placa=True)
A("br_munhequeira", "pulseira", "basico_c basico_m", ["#F4F1EA #C8322B", "#23262E #F4F1EA", "#C8322B #F4F1EA"], "esportivo3 luta3 jovem1 musica1 rua1", "munhequeira", "Munhequeiras", "Wristbands", "Muñequeras")
A("br_argolas", "pulseira", "mare ribalta", ["#E0B14A #C48A5A", "#C9CED8 #8EC9E8"], "boemio3 festa2 danca3 realeza1 praia1 chamativo2 pirata1", "pulseira joia", "Pulseiras de argola", "Bangles", "Pulseras de aro", tipo="argolas")
A("br_relogio", "pulseira", "basico_m mirante", ["#6E4A2E #E0B14A", "#23262E #C9CED8"], "trabalho3 classico3 elegante2 formal2 casual1 espiao2 minimal1 detetive1", "relogio", "Relógio de pulso", "Wristwatch", "Reloj de pulsera", tipo="relogio")

# ---------------------------------------------------------------- mãos
def M(id, tipo, col, tons, temas, e, pt, en, es, **k):
    P(id, "maos", "segura", col, tons, temas, e, pt, en, es, tipo=tipo, **k)

M("mo_cajado", "cajado", "basico_c", ["#7A5232 #4FC0E0 #E0B14A", "#3A2A4A #C8322B #C9CED8", "#F4F1EA #F2C94C #E0B14A"], "magia3 bruxaria2 curandeiro3 medieval1", "cajado magico", "Cajado com orbe", "Orb staff", "Báculo con orbe")
M("mo_varinha", "varinha", "basico_c", ["#F4F1EA #F2C94C #D9698A", "#D9698A #F4F1EA #F2C94C", "#5B6BD0 #C9CED8 #4FC0E0"], "magia3 fada3 fofo2 idol1", "varinha magico", "Varinha de estrela", "Star wand", "Varita de estrella")
M("mo_espada", "espada", "basico_c", ["#DDE3EE #4E3424 #E0B14A", "#3A3D4A #8A2F3A #C9CED8", "#8EC9E8 #F4F1EA #E0B14A"], "cavaleiro3 aventura2 samurai2 heroi1 medieval2 pirata2 luta1", "espada arma", "Espada de espuma", "Foam sword", "Espada de espuma")
M("mo_luz", "luz", "orbita", ["#4FE0E0 #8A8F9A", "#E4572E #3A3D4A", "#B7F24C #C9CED8"], "espacial3 cyber3 mecha2 heroi1", "espada arma tecnologia", "Bastão de luz", "Light baton", "Bastón de luz")
M("mo_escudo", "escudo", "reinos", ["#2F7FD6 #C9CED8 #F2C94C", "#8A2F3A #E0B14A #F4F1EA", "#F4F1EA #C8322B #2F7FD6"], "cavaleiro3 heroi3 medieval2", "escudo metal", "Escudo de espuma", "Foam shield", "Escudo de espuma")
M("mo_leque", "leque", "vento", ["#C8322B #F4F1EA #23262E", "#F4F1EA #8EC9E8 #E0B14A", "#23262E #E0B14A #C8322B"], "oriental3 elegante1 danca2 misterio1 realeza1", "leque", "Leque", "Folding fan", "Abanico")
M("mo_lanterna", "lanterna", "vento meianoite", ["#23262E #FFD98A #8A5A34", "#8A2F3A #FFD98A #23262E"], "misterio3 oriental1 sombrio2 aventura2 gotico1 cacador1", "lanterna", "Lanterna", "Lantern", "Farol")
M("mo_livro", "livro", "basico_c basico_m", ["#8A2F3A #E0B14A", "#2F4A7A #C9CED8", "#4E6B4A #E0B14A"], "escolar3 bruxaria2 magia1 detetive2 artistico1 cientista2 trabalho1 classico1", "livro", "Livro grosso", "Thick book", "Libro gordo")
M("mo_microfone", "microfone", "palco", ["#F4F1EA #D9698A", "#23262E #C9CED8", "#E0B14A #C9CED8"], "idol3 musica3 festa1 jornalista3", "microfone musica", "Microfone", "Microphone", "Micrófono")
M("mo_controle", "controle", "basico_c", ["#23262E #E4572E #4FE0E0", "#F4F1EA #D9698A #8EC9E8"], "gamer3 tecnologia1 jovem1", "controle tecnologia", "Controle gigante", "Giant controller", "Mando gigante")
M("mo_chave", "ferramenta", "engrenagem", ["#C9CED8 #E4572E", "#E0B14A #8A5A34"], "mecanico3 steampunk3 sobrevivente2 mecha1 cientista1", "ferramenta metal", "Chave inglesa gigante", "Giant wrench", "Llave inglesa gigante")
M("mo_remo", "remo", "mare", ["#8A5A34 #E4572E", "#F4EAD2 #2F7FD6"], "praia2 aventura2 esportivo1 pirata1", "remo", "Remo", "Paddle", "Remo")
M("mo_buque", "buque", "florinda", ["#D9698A #F4F1EA #F2B6C6", "#F2B33D #F4F1EA #E4572E", "#8E5AC8 #F4F1EA #B9A4E0"], "romantico3 festa2 natureza1 elegante1 fada1 campo1", "flores", "Buquê", "Bouquet", "Ramo")
M("mo_guardasol", "guarda_sol", "vento florinda", ["#C8322B #F4F1EA #4E3424", "#F2B6C6 #F4F1EA #F4F1EA", "#23262E #8A2F3A #23262E"], "oriental2 romantico2 gotico3 retro1 elegante1", "sombrinha", "Sombrinha", "Parasol", "Sombrilla", rar=1)
M("mo_carteira", "bolsinha", "ribalta mirante", ["#E0B14A #F4F1EA #23262E", "#23262E #E0B14A #E0B14A", "#8A1F3A #E0B14A #E0B14A"], "festa3 elegante3 noite3 formal2 classico1", "bolsa", "Carteira de mão", "Clutch", "Bolso de mano")
P("mo_pasta", "maos", "mala", "basico_m engrenagem", ["#6E4A2E #E0B14A #4E3424", "#23262E #C9CED8 #23262E"], "trabalho3 formal2 detetive2 espiao2 classico1", "bolsa couro", "Pasta de trabalho", "Briefcase", "Maletín", na_mao=True)
P("mo_sacola", "maos", "mala", "basico_m mare", ["#F4EAD2 #C48A5A #C48A5A", "#3E9A78 #F4F1EA #F4F1EA", "#F2B33D #F4F1EA #E4572E"], "praia2 casual3 campo2 boemio1 conforto1", "bolsa", "Sacola de pano", "Canvas tote", "Bolsa de tela", na_mao=True, alto=0.26, largo=0.30, materia=ALGODAO)
P("mo_ginastica", "maos", "mala", "trama", ["#C8322B #F4F1EA #23262E", "#23262E #B7F24C #B7F24C"], "esportivo3 rua1 treinador2 jovem1", "bolsa treino", "Bolsa de treino", "Gym bag", "Bolsa de deporte", na_mao=True, alto=0.17, largo=0.36, materia=MALHA)

if __name__ == "__main__":
    (RAIZ / "data/estilo").mkdir(exist_ok=True)
    for id, (ramo, nivel, preco, pratica, pt, en, es) in COLECOES.items():
        for l, n in zip(("ptbr", "en", "es"), (pt, en, es)):
            TXT[l]["tj_col_" + id] = n
    cols = {k: {"ramo": v[0], "nivel": v[1], "preco": v[2], "pratica": v[3]} for k, v in COLECOES.items()}
    (RAIZ / "data/estilo/pecas.json").write_text('{\n"_doc": "Gerado por fontes_dados/estilo_pecas.py",\n"colecoes": ' + json.dumps(cols, ensure_ascii=False)
        + ',\n"pecas": {\n' + ",\n".join(f"{json.dumps(k)}: {json.dumps(v, ensure_ascii=False)}" for k, v in PECAS.items()) + "\n}}\n")
    for l, t in TXT.items():
        (RAIZ / f"data/textos/estilo_pecas_{l}.json").write_text(json.dumps(t, ensure_ascii=False, indent=0) + "\n")
    from collections import Counter
    print(len(PECAS), "peças", Counter(p["lugar"] for p in PECAS.values()), "cosplay", sum("c" in p["ramo"] for p in PECAS.values()), "moda", sum("m" in p["ramo"] for p in PECAS.values()),
          "combinações de tom", sum(len(p["tons"]) for p in PECAS.values()))
    print(Counter(t for p in PECAS.values() for t in p["temas"]))
