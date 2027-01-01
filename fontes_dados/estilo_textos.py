#!/usr/bin/env python3
"""As falas e os rótulos do provador (data/textos/estilo_ui_<idioma>.json). Rodar: python3 fontes_dados/estilo_textos.py"""
import json
from pathlib import Path

T = {}


def t(k, *v):
    assert k not in T and len(v) == 3, k
    T[k] = v


t("mini_of_cosplay", "Provador de cosplay", "Cosplay fitting room", "Probador de cosplay")
t("mini_of_moda", "Consultoria de estilo", "Style consulting", "Asesoría de estilo")
t("prov_voltar", "Voltar", "Back", "Volver")
t("prov_tutorial", "Escute a descrição, escolha uma parte do corpo ali em cima e vá me vestindo. Na dúvida, pergunte ou me ponha no espelho!",
  "Listen to my description, pick a body part up there and start dressing me. If in doubt, ask me or put me in front of the mirror!",
  "Escucha la descripción, elige una parte del cuerpo ahí arriba y ve vistiéndome. Si dudas, ¡pregunta o ponme frente al espejo!")
t("prov_voltei", "{nome} de novo! Você já sabe do que eu gosto.", "{nome} again! You already know what I like.", "¡{nome} otra vez! Ya sabes lo que me gusta.")
t("prov_pede_cosplay", "Quem eu quero ser", "Who I want to be", "Quién quiero ser")
t("prov_pede_moda", "Aonde eu vou", "Where I'm going", "Adónde voy")
for i, v in enumerate((("Comum", "Common", "Común"), ("Incomum", "Uncommon", "Poco común"), ("Raro", "Rare", "Raro"), ("Lendário", "Legendary", "Legendario"))):
    t(f"prov_rar_{i}", *v)
t("prov_perguntar", "Perguntar ({n})", "Ask ({n})", "Preguntar ({n})")
t("prov_espelho", "Espelho ({n})", "Mirror ({n})", "Espejo ({n})")
t("prov_pronto", "Ficou pronto!", "All done!", "¡Quedó listo!")
t("prov_tirar", "Tirar", "Take off", "Quitar")
t("prov_escolha", "Toque numa peça pra vestir. Os tons dela aparecem aqui.", "Tap a piece to put it on. Its colors show up here.", "Toca una prenda para ponerla. Sus tonos aparecen aquí.")
t("prov_cobre", "Essa cobre a outra: uma das duas saiu.", "This one covers the other: one of them came off.", "Esta tapa la otra: una de las dos salió.")
t("prov_colecoes", "Coleções", "Collections", "Colecciones")
t("prov_colecoes_titulo", "O acervo da casa: {n} peças", "The shop's wardrobe: {n} pieces", "El acervo de la casa: {n} prendas")
t("prov_n_pecas", "{n} peças", "{n} pieces", "{n} prendas")
t("prov_falta_nivel", "Abre no nível {n} desta loja", "Opens at shop level {n}", "Se abre en el nivel {n} de esta tienda")
t("prov_falta_pratica", "Faltam {n} atendimentos", "{n} more customers to go", "Faltan {n} clientes")
t("prov_comprou", "Chegou a coleção {nome}: {n} peças novas no acervo!", "The {nome} collection is here: {n} new pieces!", "Llegó la colección {nome}: ¡{n} prendas nuevas!")
t("prov_album", "Álbum {n}/{total}", "Album {n}/{total}", "Álbum {n}/{total}")
t("prov_album_premio", "{n} páginas no álbum! Um colecionador mandou R$ {v} de presente.", "{n} album pages! A collector sent a R$ {v} gift.", "¡{n} páginas en el álbum! Un coleccionista mandó R$ {v} de regalo.")
t("prov_pagina_nova", "Página nova no álbum!", "New album page!", "¡Página nueva en el álbum!")
t("prov_da_casa", "{nome} agora é freguês da casa: paga melhor e sempre volta.", "{nome} is now a regular: pays better and always comes back.", "{nome} ya es cliente de la casa: paga mejor y siempre vuelve.")
t("prov_quase", "Quase...", "Almost...", "Casi...")
t("prov_era", "Era pra ser: {nome}", "It was meant to be: {nome}", "Tenía que ser: {nome}")
for l, v in {"cabelo": ("Cabelo", "Hair", "Pelo"), "cabeca": ("Cabeça", "Head", "Cabeza"), "rosto": ("Rosto", "Face", "Rostro"), "tronco": ("Roupa", "Outfit", "Ropa"), "pernas": ("Pernas", "Legs", "Piernas"),
             "pes": ("Pés", "Feet", "Pies"), "costas": ("Costas", "Back", "Espalda"), "detalhe": ("Detalhe", "Detail", "Detalle"), "bracos": ("Braços", "Arms", "Brazos"), "maos": ("Nas mãos", "In hand", "En las manos")}.items():
    t("prov_lugar_" + l, *v)
for l, v in {"cabelo": ("Ainda não é o meu cabelo.", "That's not my hair yet.", "Ese todavía no es mi pelo."),
             "cabeca": ("Falta alguma coisa na minha cabeça.", "Something's missing on my head.", "Falta algo en mi cabeza."),
             "rosto": ("Meu rosto ainda está comum demais.", "My face is still too plain.", "Mi cara sigue demasiado común."),
             "tronco": ("A roupa de cima ainda não é essa.", "The main outfit isn't it yet.", "La prenda principal todavía no es esa."),
             "pernas": ("Da cintura pra baixo ainda não convenci.", "From the waist down I'm not convincing yet.", "De la cintura para abajo todavía no convenzo."),
             "pes": ("Olhe pros meus pés. Falta acertar ali.", "Look at my feet. That part's off.", "Mírame los pies. Ahí falta acertar."),
             "costas": ("Sinto falta de alguma coisa nas costas.", "I'm missing something on my back.", "Siento que falta algo en la espalda."),
             "detalhe": ("Falta um detalhe, perto do pescoço ou da cintura.", "A detail is missing, near the neck or waist.", "Falta un detalle, cerca del cuello o la cintura."),
             "bracos": ("Meus braços estão sem graça.", "My arms look dull.", "Mis brazos están sosos."),
             "maos": ("E nas mãos? Eu nunca ando de mãos vazias.", "And my hands? I never go empty-handed.", "¿Y en las manos? Nunca voy con las manos vacías."),
             "nada": ("Está tudo aqui. Agora é capricho de cor e acabamento.", "It's all here. Now it's just color and polish.", "Está todo. Ahora es cuestión de color y acabado.")}.items():
    t("prov_falta_" + l, *v)
t("prov_r_cores", "Quando fecho os olhos, vejo estas cores: {cores}.", "When I close my eyes I see these colors: {cores}.", "Cuando cierro los ojos veo estos colores: {cores}.")
t("prov_r_evita", "E nada de {cores}, por favor.", "And no {cores}, please.", "Y nada de {cores}, por favor.")
t("prov_esp_otimo", "Sou eu. Sou eu mesmo! Não mexe em mais nada.", "That's me. That's really me! Don't touch a thing.", "Soy yo. ¡Soy yo de verdad! No toques nada más.")
t("prov_esp_tema", "Está bonito, mas ainda não é a ideia que eu tenho na cabeça.", "It looks nice, but it isn't the idea in my head yet.", "Está bonito, pero aún no es la idea que tengo en la cabeza.")
t("prov_esp_pistas", "Falta aquilo que eu descrevi. Escute de novo o que eu contei.", "What I described is still missing. Listen again to what I told you.", "Falta eso que describí. Escucha otra vez lo que conté.")
t("prov_esp_cores", "O formato está bom. As cores é que estão brigando.", "The shapes are good. It's the colors that are fighting.", "La forma está bien. Son los colores los que se pelean.")
t("prov_esp_conjunto", "Parece que alguém parou de me vestir no meio.", "It looks like someone stopped dressing me halfway.", "Parece que alguien dejó de vestirme a la mitad.")
t("prov_esp_gosto", "Hmm... tem coisa aqui que não é a minha cara.", "Hmm... something here just isn't me.", "Mmm... hay algo aquí que no va conmigo.")
t("prov_de_provador", "Mas eu ainda estou com a roupa do provador!", "But I'm still in the fitting room clothes!", "¡Pero si todavía llevo la ropa del probador!")
t("prov_certeza", "Tem certeza que acabou?", "Are you sure we're done?", "¿Seguro que terminamos?")
for i, v in enumerate((("Isso! Era disso que eu falava!", "Yes! That's what I meant!", "¡Eso! ¡De eso hablaba!"), ("Opa, agora sim.", "Oh, now we're talking.", "Ah, ahora sí."),
                       ("Está esquentando...", "Getting warmer...", "Caliente, caliente..."), ("Adorei essa.", "Love this one.", "Me encanta esta.")), 1):
    t(f"prov_gostei_{i}", *v)
for i, v in enumerate((("Essa não tem nada a ver...", "That has nothing to do with it...", "Esa no tiene nada que ver..."), ("Com essa eu não saio na rua.", "I'm not going outside in that.", "Con esa no salgo a la calle."),
                       ("Hmm... não.", "Hmm... no.", "Mmm... no.")), 1):
    t(f"prov_nao_gostei_{i}", *v)
for nota, vs in {"perfeito": (("Ninguém vai acreditar que sou eu!", "Nobody will believe it's me!", "¡Nadie va a creer que soy yo!"), ("Você leu a minha mente. Devolve!", "You read my mind. Give it back!", "Me leíste la mente. ¡Devuélvemela!"),
                              ("Vou dormir com esta roupa.", "I'm sleeping in this.", "Voy a dormir con esta ropa.")),
                 "bom": (("Ficou ótimo. Já posso ir assim!", "It looks great. I can go like this!", "Quedó genial. ¡Ya puedo ir así!"), ("Gostei! Dá pra reconhecer de longe.", "I like it! You can tell from afar.", "¡Me gusta! Se reconoce de lejos."),
                         ("É isso. Com o seu toque, mas é isso.", "That's it. With your own touch, but that's it.", "Eso es. Con tu toque, pero eso es.")),
                 "torto": (("Bom... é carnaval em algum lugar do mundo.", "Well... it's carnival somewhere in the world.", "Bueno... en algún lugar del mundo es carnaval."),
                           ("Vou dizer que é uma releitura.", "I'll say it's a reinterpretation.", "Diré que es una reinterpretación."), ("De costas, no escuro, convence.", "From behind, in the dark, it works.", "De espaldas y a oscuras, convence."))}.items():
    for i, v in enumerate(vs, 1):
        t(f"prov_fim_{nota}_{i}", *v)
for q, v in {"tema": ("A ideia", "The idea", "La idea"), "pistas": ("As pistas", "The clues", "Las pistas"), "cores": ("As cores", "The colors", "Los colores"), "conjunto": ("O conjunto", "The ensemble", "El conjunto"),
             "gosto": ("O gosto de quem veste", "The wearer's taste", "El gusto de quien viste"), "criatividade": ("Toque criativo", "Creative touch", "Toque creativo")}.items():
    t("prov_q_" + q, *v)
for c, v in {"preto": ("preto", "black", "negro"), "branco": ("branco", "white", "blanco"), "cinza": ("cinza", "gray", "gris"), "bege": ("bege", "beige", "beis"), "vermelho": ("vermelho", "red", "rojo"),
             "laranja": ("laranja", "orange", "naranja"), "amarelo": ("amarelo", "yellow", "amarillo"), "marrom": ("marrom", "brown", "marrón"), "verde": ("verde", "green", "verde"), "azul": ("azul", "blue", "azul"),
             "roxo": ("roxo", "purple", "morado"), "rosa": ("rosa", "pink", "rosa")}.items():
    t("cor_fam_" + c, *v)
for f, v in {
    "herois": ("Febre da semana: heróis e lutadores.", "This week's craze: heroes and fighters.", "Fiebre de la semana: héroes y luchadores."),
    "magia": ("Febre da semana: magia e natureza.", "This week's craze: magic and nature.", "Fiebre de la semana: magia y naturaleza."),
    "estrelas": ("Febre da semana: espaço e neon.", "This week's craze: space and neon.", "Fiebre de la semana: espacio y neón."),
    "lendas": ("Febre da semana: reinos, mapas e piratas.", "This week's craze: realms, maps and pirates.", "Fiebre de la semana: reinos, mapas y piratas."),
    "telhados": ("Febre da semana: ninjas, samurais e mistério.", "This week's craze: ninjas, samurai and mystery.", "Fiebre de la semana: ninjas, samuráis y misterio."),
    "palcos": ("Febre da semana: palco, escola e bichos.", "This week's craze: stage, school and critters.", "Fiebre de la semana: escenario, escuela y bichos."),
    "noites": ("Febre da semana: noite sombria e vapor.", "This week's craze: dark nights and steam.", "Fiebre de la semana: noche sombría y vapor."),
    "sol": ("Estação do sol: praia e viagem pagam melhor.", "Sun season: beach and travel pay better.", "Temporada de sol: playa y viaje pagan mejor."),
    "festas": ("Estação das festas: convites por todo lado.", "Party season: invitations everywhere.", "Temporada de fiestas: invitaciones por todas partes."),
    "frio": ("Estação do frio: lã, chá e exposição de arte.", "Cold season: wool, tea and art shows.", "Temporada de frío: lana, té y exposiciones."),
    "rotina": ("Estação da rotina: trabalho, escola e dia a dia.", "Routine season: work, school and everyday life.", "Temporada de rutina: trabajo, escuela y día a día."),
    "arraial": ("Estação do arraial: campo e dança.", "Country fair season: farm and dance.", "Temporada de verbena: campo y baile."),
    "asfalto": ("Estação do asfalto: rua, esporte e palco.", "Asphalt season: street, sports and stage.", "Temporada de asfalto: calle, deporte y escenario.")}.items():
    t("prov_febre_" + f, *v)
for c, v in {
    "basico_c": ("O que toda loja geek tem no fundo do baú.", "What every geek shop keeps at the bottom of the trunk.", "Lo que toda tienda geek guarda en el fondo del baúl."),
    "vento": ("Aldeias, telhados, quimonos e cabelo ao vento.", "Villages, rooftops, kimonos and windswept hair.", "Aldeas, tejados, kimonos y pelo al viento."),
    "reinos": ("Coroas, elmos, aljavas e capas que arrastam.", "Crowns, helms, quivers and trailing capes.", "Coronas, yelmos, aljabas y capas que arrastran."),
    "orbita": ("Trajes de piloto, antenas e luz em tudo.", "Pilot suits, antennas and lights on everything.", "Trajes de piloto, antenas y luz en todo."),
    "palco": ("Brilho, babado, quepe e microfone.", "Glitter, frills, caps and microphones.", "Brillo, volantes, quepis y micrófono."),
    "meianoite": ("Chifres, asas escuras e renda da meia-noite.", "Horns, dark wings and midnight lace.", "Cuernos, alas oscuras y encaje de medianoche."),
    "engrenagem": ("Latão, couro, cartola e uma chave enorme.", "Brass, leather, a top hat and a huge wrench.", "Latón, cuero, chistera y una llave enorme."),
    "basico_m": ("O guarda-roupa de qualquer pessoa, bem passado.", "Anyone's wardrobe, well ironed.", "El armario de cualquiera, bien planchado."),
    "trama": ("Rua, esporte e música no último volume.", "Street, sports and music at full volume.", "Calle, deporte y música a todo volumen."),
    "mare": ("Linho, palha e sal no cabelo.", "Linen, straw and salt in your hair.", "Lino, paja y sal en el pelo."),
    "mirante": ("Corte reto, poucas cores e muita presença.", "Straight cuts, few colors, lots of presence.", "Corte recto, pocos colores y mucha presencia."),
    "florinda": ("Rodados, flores, bolinhas e chapéu de aba.", "Full skirts, flowers, polka dots and wide brims.", "Vuelos, flores, lunares y sombrero de ala."),
    "nena": ("Tricô de verdade, feito por uma avó de mentira.", "Real knits from a make-believe grandma.", "Tejidos de verdad, hechos por una abuela de mentira."),
    "ribalta": ("Gala, smoking e joia pra descer escada.", "Gala, tuxedos and jewels for grand staircases.", "Gala, esmoquin y joyas para bajar escaleras.")}.items():
    t(f"tj_col_{c}_desc", *v)
t("lab_prov_pedido", "Escolher pedido do provador", "Pick a fitting room request", "Elegir pedido del probador")
t("lab_prov_acervo", "Acervo completo do provador", "Full fitting room wardrobe", "Acervo completo del probador")
t("lab_prov_limpar", "Zerar o provador", "Reset the fitting room", "Reiniciar el probador")

for i, l in enumerate(("ptbr", "en", "es")):
    Path(__file__).resolve().parent.parent.joinpath(f"data/textos/estilo_ui_{l}.json").write_text(json.dumps({k: v[i] for k, v in T.items()}, ensure_ascii=False, indent=0) + "\n")
print(len(T), "textos")
