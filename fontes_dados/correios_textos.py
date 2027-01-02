#!/usr/bin/env python3
"""Textos da empresa de correios nas três línguas -> data/textos/correios_{ptbr,en,es}.json. Cada linha: chave | pt | en | es."""
import json, os
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "data", "textos")
LINHAS = """
ramo_correios|Empresa de correios|Post office|Empresa de correo
ramo_correios_desc|Pese, embale, carimbe e despache. Tem bule da vovó, gnomo de jardim e violão pra mandar pra longe.|Weigh, pack, stamp and ship. Grandma's teapot, garden gnomes and guitars all need to travel far.|Pesa, embala, sella y despacha. Hay teteras de la abuela, gnomos y guitarras que mandar lejos.
unidade_filial_correios|Correio {bairro}|{bairro} Post|Correo {bairro}
letreiro_correios|POMBO LIGEIRO|SWIFT PIGEON|PALOMO VELOZ
reforma_correios|Agência|Depot|Agencia
lab_ramo_correios|Pesar, embalar, carimbar e entregar na cidade|Weigh, pack, stamp and deliver around town|Pesar, embalar, sellar y entregar por la ciudad
inicio_ramo_correios|Receba, embale, despache.|Receive, pack, ship.|Recibe, embala, despacha.
inicio_faz_correios|Pesar e medir;Embalar;Carimbar;Despachar a van;Entregar no bairro|Weigh and measure;Pack;Stamp;Send the van off;Deliver nearby|Pesar y medir;Embalar;Sellar;Despachar la furgo;Entregar en el barrio
carga_dica_correios_1|frágil sem plástico-bolha chega em quebra-cabeça.|fragile without bubble wrap arrives as a jigsaw.|frágil sin plástico de burbujas llega hecho un puzle.
carga_dica_correios_2|carimbo errado manda o pacote passear. Ele volta, com sol na cara e multa.|a wrong stamp sends the parcel on holiday. It comes back tanned, with a fine.|un sello equivocado manda el paquete de paseo. Vuelve bronceado y con multa.
carga_dica_correios_3|a caixa certa é a menor em que cabe: papelão também custa.|the right box is the smallest that fits: cardboard costs money too.|la caja correcta es la más pequeña en que cabe: el cartón también cuesta.
porte_cor_bairro|Agência de bairro|Neighborhood branch|Agencia de barrio
porte_cor_bairro_desc|Um balcão, uma mesa de embalar e quatro gaiolas. Todo mundo sabe o seu nome.|One counter, one packing table and four cages. Everybody knows your name.|Un mostrador, una mesa de embalar y cuatro jaulas. Todos saben tu nombre.
porte_cor_avenida|Agência da avenida|Avenue branch|Agencia de la avenida
porte_cor_avenida_desc|Fila de verdade, esteira pra mesa e parede de cartões-postais.|A proper queue, a conveyor to the table and a wall of postcards.|Cola de verdad, cinta hasta la mesa y pared de postales.
porte_cor_central|Central de encomendas|Parcel hub|Central de paquetes
porte_cor_central_desc|Área de separação enorme, dois balcões e van saindo sem parar.|A huge sorting area, two counters and vans leaving non-stop.|Una zona de clasificación enorme, dos mostradores y furgos saliendo sin parar.
funcao_separador|Separador(a)|Sorter|Clasificador(a)
funcao_carteiro|Carteiro(a)|Courier|Cartero(a)
pc_dica_separador|Embala, carimba, guarda na gaiola certa e repõe a papelaria.|Packs, stamps, puts parcels in the right cage and restocks the stationery.|Embala, sella, guarda en la jaula correcta y repone la papelería.
pc_dica_carteiro|Fecha os malotes, carrega a van e sai com ela.|Closes the mailbags, loads the van and drives off.|Cierra las sacas, carga la furgo y sale con ella.
equipe_mais_separador|Duas mesas embalando ao mesmo tempo: pacote não dorme no chão.|Two tables packing at once: no parcel sleeps on the floor.|Dos mesas embalando a la vez: ningún paquete duerme en el suelo.
equipe_mais_carteiro|Um fecha malote enquanto o outro carrega a van.|One closes mailbags while the other loads the van.|Uno cierra sacas mientras el otro carga la furgo.
vaga_abre_separador|Mais uma mesa de embalar abre vaga.|One more packing table opens a spot.|Otra mesa de embalar abre una vacante.
vaga_abre_carteiro|Mais gaiolas de destino abrem vaga.|More destination cages open a spot.|Más jaulas de destino abren vacantes.
hist_cargo_separador|mudou de cargo: separação|changed job: sorting|cambió de puesto: clasificación
hist_cargo_carteiro|mudou de cargo: entregas|changed job: deliveries|cambió de puesto: repartos
app_correio|Agência|Post desk|Agencia
app_correio_slogan|rotas, aparelhos e a van|routes, gear and the van|rutas, aparatos y la furgo
pc_aba_correio|Agência|Post desk|Agencia
setor_embalagens|Embalagens|Packaging|Embalajes
setor_papelaria|Papelaria|Stationery|Papelería
setor_cartoes|Cartões e selos|Cards and stamps|Postales y sellos
setor_presentes|Presentes|Gift wrap|Regalos
vcat_embalagem|Embalagem|Packaging|Embalaje
vcat_papel|Papel|Paper|Papel
vcat_presente|Presente|Gifts|Regalo
vtag_colecao|coleção|collectible|colección
vtag_escritorio|escritório|office|oficina
vtag_lembranca|lembrança|souvenir|recuerdo
vtag_natural|natural|natural|natural
vtag_protege|protege|protective|protege
vtipo_caixa_envio_p|Caixa P|Small box|Caja P
vdesc_caixa_envio_p|Cabe um bule, dois pares de meia ou um segredo.|Fits a teapot, two pairs of socks or a secret.|Cabe una tetera, dos pares de calcetines o un secreto.
vtipo_caixa_envio_m|Caixa M|Medium box|Caja M
vdesc_caixa_envio_m|A do meio: resolve quase tudo.|The middle one: handles nearly everything.|La del medio: resuelve casi todo.
vtipo_caixa_envio_g|Caixa G|Large box|Caja G
vdesc_caixa_envio_g|Violão entra. Gato também, sozinho.|A guitar fits. So does a cat, all by itself.|Cabe una guitarra. Un gato también, él solito.
vtipo_rolo_bolha|Plástico-bolha|Bubble wrap|Plástico de burbujas
vdesc_rolo_bolha|Protege o frágil e acalma o nervoso.|Protects the fragile and calms the nervous.|Protege lo frágil y calma al nervioso.
vtipo_rolo_fita|Fita adesiva|Packing tape|Cinta adhesiva
vdesc_rolo_fita|Gruda na caixa, na mesa e no dedo.|Sticks to the box, the table and your finger.|Se pega a la caja, a la mesa y al dedo.
vtipo_lata_barbante|Barbante|Twine|Cordel
vdesc_lata_barbante|Pra quem ainda dá laço em pacote.|For people who still tie a bow on parcels.|Para quien todavía le pone lazo al paquete.
vtipo_rolo_presente|Papel de presente|Gift wrap|Papel de regalo
vdesc_rolo_presente|Metade do presente é rasgar.|Half the gift is tearing it open.|La mitad del regalo es romperlo.
vtipo_bloco_envelopes|Envelopes|Envelopes|Sobres
vdesc_bloco_envelopes|Vinte envelopes e zero desculpas pra não escrever.|Twenty envelopes and zero excuses not to write.|Veinte sobres y cero excusas para no escribir.
vtipo_cartao_postal|Cartão-postal|Postcard|Postal
vdesc_cartao_postal|A viagem dos outros, na sua geladeira.|Somebody else's trip, on your fridge.|El viaje de otros, en tu nevera.
vtipo_cartela_selos|Cartela de selos|Stamp sheet|Plancha de sellos
vdesc_cartela_selos|Pra colar na carta ou guardar num álbum que ninguém pode tocar.|Stick them on a letter or keep them in an album nobody may touch.|Para pegar en la carta o guardar en un álbum que nadie puede tocar.
vtipo_caneta_pombo|Caneta|Pen|Bolígrafo
vdesc_caneta_pombo|Tem um pombo na ponta. Ele balança quando você mente.|There's a pigeon on top. It wobbles when you lie.|Tiene un palomo en la punta. Se mueve cuando mientes.
vperfil_remetente|Remetente de primeira viagem|First-time sender|Remitente primerizo
vperfil_dica_remetente|Nunca mandou nada na vida: leva caixa e fita se a prateleira estiver à vista.|Never mailed a thing: buys a box and tape if the shelf is in sight.|Nunca mandó nada: lleva caja y cinta si el estante está a la vista.
vperfil_vende_online|Vende pela internet|Online seller|Vende por internet
vperfil_dica_vende_online|Compra embalagem de monte e quer preço baixo.|Buys packaging by the pile and wants it cheap.|Compra embalaje a montones y lo quiere barato.
vperfil_saudade|Escreve pra longe|Writes far away|Escribe lejos
vperfil_dica_saudade|Cartão-postal, envelope e tempo pra conversar.|Postcards, envelopes and time to chat.|Postales, sobres y tiempo para charlar.
vperfil_seleiro|Colecionador de selos|Stamp collector|Coleccionista de sellos
vperfil_dica_seleiro|Paga bem por selo raro e olha com lupa.|Pays well for rare stamps and inspects them with a loupe.|Paga bien por sellos raros y los mira con lupa.
forn_desc_tatu_bola|A Tatu-Bola enrola tudo: bolha, fita e barbante.|Tatu-Bola rolls it all: bubble wrap, tape and twine.|Tatu-Bola lo enrolla todo: burbujas, cinta y cordel.
forn_desc_corre_papel|Corre, Papel! entrega rápido, mas pesa a mão no preço.|Corre, Papel! delivers fast but charges for it.|Corre, Papel! entrega rápido, pero lo cobra.
forn_desc_fabrica_dobra|Dobra & Vinca só vende muito, e barato.|Dobra & Vinca only sells plenty, and cheap.|Dobra & Vinca solo vende mucho, y barato.
obj_balcao_postal|Balcão postal|Post counter|Mostrador postal
peca_balcao_postal|Balcão postal|Post counter|Mostrador postal
obj_mesa_embalar|Mesa de embalar|Packing table|Mesa de embalar
peca_mesa_embalar|Mesa de embalar|Packing table|Mesa de embalar
obj_gaiola_postal|Gaiola de destino|Destination cage|Jaula de destino
peca_gaiola_postal|Gaiola de destino|Destination cage|Jaula de destino
obj_estante_retirada|Estante de retirada|Pickup shelf|Estante de recogida
peca_estante_retirada|Estante de retirada|Pickup shelf|Estante de recogida
pc_grupo_esteiras|Esteiras|Conveyors|Cintas
obj_esteira_postal|Esteira reta 2 m|Straight belt 2 m|Cinta recta 2 m
peca_esteira_postal|Esteira reta 2 m|Straight belt 2 m|Cinta recta 2 m
obj_esteira_reta|Esteira reta 1 m|Straight belt 1 m|Cinta recta 1 m
peca_esteira_reta|Esteira reta 1 m|Straight belt 1 m|Cinta recta 1 m
obj_esteira_entrada|Boca de entrada|Loading mouth|Boca de entrada
peca_esteira_entrada|Boca de entrada|Loading mouth|Boca de entrada
obj_esteira_curva|Curva de esteira|Belt curve|Curva de cinta
peca_esteira_curva|Curva de esteira|Belt curve|Curva de cinta
obj_esteira_saida|Boca de saída|Drop gate|Boca de salida
peca_esteira_saida|Boca de saída|Drop gate|Boca de salida
obj_esteira_juncao|Junção de esteiras|Belt junction|Unión de cintas
peca_esteira_juncao|Junção de esteiras|Belt junction|Unión de cintas
obj_esteira_desvio|Desvio com alavanca|Lever switch|Desvío con palanca
peca_esteira_desvio|Desvio com alavanca|Lever switch|Desvío con palanca
obj_esteira_passagem|Passagem por baixo|Underpass|Paso subterráneo
peca_esteira_passagem|Passagem por baixo|Underpass|Paso subterráneo
obj_esteira_serpentina|Serpentina de espera|Waiting coil|Serpentín de espera
peca_esteira_serpentina|Serpentina de espera|Waiting coil|Serpentín de espera
obj_esteira_triagem|Mesa de triagem|Sorting station|Mesa de clasificación
peca_esteira_triagem|Mesa de triagem|Sorting station|Mesa de clasificación
obj_esteira_auto|Desviador Olho-Vivo|Sharp-Eye diverter|Desviador Ojo-Vivo
peca_esteira_auto|Desviador Olho-Vivo|Sharp-Eye diverter|Desviador Ojo-Vivo
cor_acao_triar|Triar ({n} esperando)|Sort ({n} waiting)|Clasificar ({n} esperando)
cor_triagem_vazia|Nada pra triar agora|Nothing to sort right now|Nada que clasificar ahora
cor_triagem_ocupada|Tem gente triando aqui|Someone is sorting here|Alguien está clasificando aquí
cor_acao_regular|Limpar o leitor ({n}% de sujeira)|Clean the reader ({n}% dirty)|Limpiar el lector ({n}% sucio)
cor_auto_parou|O Olho-Vivo não enxerga mais nada: limpe o leitor|Sharp-Eye can't see a thing: clean the reader|El Ojo-Vivo ya no ve nada: limpia el lector
cor_limite_peca|Só cabem {n} destes por agência|Only {n} of these per office|Solo caben {n} de estos por oficina
cor_triagem_mesa|Embalar|Packing|Embalar
cor_triagem_estante|Retirada|Pickup|Recogida
cor_triagem_sem_linha|Sem linha|No belt|Sin cinta
cor_triagem_cep|CEP {n}|ZIP {n}|CP {n}
cor_triagem_conferir|Conferir|Check|Revisar
cor_triagem_era|Esse era pra {d}!|That one was for {d}!|¡Ese era para {d}!
cor_triagem_estava_certo|Esse está certo, pode mandar|That one's fine, send it on|Ese está bien, mándalo
cor_triagem_sem_vez|A saída está cheia|That exit is full|Esa salida está llena
cor_triagem_boa|Boa! O carimbo não batia|Nice! The stamp didn't match|¡Bien! El sello no coincidía
cor_triagem_resumo|{c} certos · {e} errados · sequência de {s}|{c} right · {e} wrong · streak of {s}|{c} bien · {e} mal · racha de {s}
cor_eq_triando|Triando|Sorting|Clasificando
cor_triagem_fim|Terminar|Finish|Terminar
mini_cor_triagem|Triagem|Sorting|Clasificación
mini_cor_triagem_dica|Arraste cada pacote pra saída do destino dele. Carimbo e CEP não batem? Conferir.|Drag each parcel to its destination's exit. Stamp and ZIP don't match? Check.|Arrastra cada paquete a la salida de su destino. ¿Sello y CP no coinciden? Revisar.
mini_cor_triagem_dica_teclas|Setas mandam pra cada saída; pra baixo, Conferir.|Arrow keys pick the exit; down is Check.|Las flechas eligen la salida; abajo, Revisar.
mini_cor_sensor|Limpar o leitor|Clean the reader|Limpiar el lector
mini_cor_sensor_dica|Esfregue até sumir a poeira das duas lentes.|Rub until the dust is gone from both lenses.|Frota hasta quitar el polvo de las dos lentes.
cor_rua_1|Rua do Cuco|Cuckoo Street|Calle del Cuco
cor_rua_2|Travessa da Sardinha|Sardine Alley|Callejón de la Sardina
cor_rua_3|Ladeira do Suspiro|Sigh Hill|Cuesta del Suspiro
cor_rua_4|Avenida Cata-Vento|Pinwheel Avenue|Avenida Molinete
cor_rua_5|Beco do Pastel|Dumpling Lane|Pasaje de la Empanada
cor_rua_6|Praça do Coreto|Bandstand Square|Plaza del Quiosco
cor_rua_7|Rua das Pipas|Kite Street|Calle de las Cometas
cor_rua_8|Rua Torta|Crooked Street|Calle Torcida
cor_rua_9|Vila Jabuticaba|Berry Village|Villa Zarzamora
cor_rua_10|Largo do Relógio|Clock Square|Plaza del Reloj
cor_rua_11|Estrada do Tatu|Armadillo Road|Camino del Armadillo
cor_rua_12|Rua do Farol|Lighthouse Street|Calle del Faro
mini_cor_etiqueta|Conferir a etiqueta|Check the label|Revisar la etiqueta
mini_cor_etiqueta_dica|Compare com a ficha. Linha errada? Toque nela. Tudo igual? Tudo certo.|Compare it with the form. Wrong line? Tap it. All the same? All good.|Compárala con la ficha. ¿Línea mala? Tócala. ¿Todo igual? Todo bien.
mini_cor_etiqueta_dica2|Cole em cima o adesivo que bate com a ficha.|Stick the one that matches the form on top.|Pega encima el que coincide con la ficha.
cor_etq_ficha|Ficha do freguês|Customer's form|Ficha del cliente
cor_etq_etiqueta|Etiqueta|Label|Etiqueta
cor_etq_tudo_certo|Tudo certo|All good|Todo bien
cor_etq_conferida|Conferida|Checked|Revisada
cor_etq_corrigida|Corrigida!|Fixed!|¡Corregida!
cor_etq_igual|Essa linha está igual|That line matches|Esa línea está igual
cor_etq_nao_e_esse|Não bate com a ficha|Doesn't match the form|No coincide con la ficha
cor_enc_bolha|Plástico-bolha|Bubble wrap|Burbujas
cor_enc_papel|Papel amassado|Crumpled paper|Papel arrugado
cor_enc_flocos|Flocos|Packing peanuts|Virutas
mini_cor_bolha_dica_escolher|O que protege melhor? Arraste até a coisa.|What protects it best? Drag it over.|¿Qué lo protege mejor? Arrástralo encima.
mini_cor_bolha_dica_papel|Enfie uma bola de papel em cada canto.|Stuff a paper ball in every corner.|Mete una bola de papel en cada rincón.
mini_cor_bolha_dica_flocos|Segure pra despejar e solte no trecho verde.|Hold to pour and let go in the green zone.|Mantén para verter y suelta en la zona verde.
cor_enc_estourou|Espinho 1 × 0 plástico-bolha|Spines 1, bubble wrap 0|Espinas 1, burbujas 0
cor_enc_transbordou|Transbordou!|Overflow!|¡Se desbordó!
cor_enc_mais_ou_menos|Protege mais ou menos|Protects it so-so|Protege más o menos
cor_enc_perfeito|O enchimento perfeito|The perfect filler|El relleno perfecto
mini_cor_carga|Arrumar a carga|Load the van|Ordenar la carga
mini_cor_carga_dica|Encaixe tudo. A parada 1 perto da porta; nada em cima do frágil.|Fit everything. Stop 1 near the door; nothing on top of fragile ones.|Encájalo todo. La parada 1 cerca de la puerta; nada encima de lo frágil.
cor_carga_esmaga|Tem peso em cima do frágil!|Something is on top of a fragile one!|¡Hay peso encima de lo frágil!
cor_carga_preso|Quem sai primeiro está preso lá dentro.|The first to leave is stuck inside.|El primero en salir está atrapado dentro.
cor_carga_tem_em_cima|Tem coisa em cima|Something's on top|Hay algo encima
cor_carga_porta|porta|door|puerta
cor_carga_fechar|Fechar as portas|Close the doors|Cerrar las puertas
cor_carga_perfeito|Carga de mestre!|Master loading!|¡Carga de maestro!
cor_carga_bom|Vai chegar|It'll get there|Va a llegar
cor_carga_torto|Seja o que o CEP quiser|Whatever the ZIP wills|Que sea lo que el CP quiera
cor_desp_titulo|Despacho da van|Van dispatch|Despacho de la furgo
cor_desp_linha|{n} 📦 · {kg} kg · {d}d de estrada · R$ {v}|{n} 📦 · {kg} kg · {d}d on the road · R$ {v}|{n} 📦 · {kg} kg · {d}d de viaje · R$ {v}
cor_enc_proteger|Proteger o frágil|Protect the fragile|Proteger lo frágil
cor_desp_pressa|{n} com pressa|{n} urgent|{n} con prisa
cor_desp_fica|Fica|Leave|Se queda
cor_desp_total|{n}/{c} lugares · {kg}/{k} kg · combustível R$ {v}|{n}/{c} spots · {kg}/{k} kg · fuel R$ {v}|{n}/{c} sitios · {kg}/{k} kg · combustible R$ {v}
cor_desp_arrumar|Arrumar a carga|Load it neatly|Ordenar la carga
cor_desp_ir|Despachar|Send it off|Despachar
cor_cont_caracol|Caracol de corrida|Racing snail|Caracol de carreras
cor_cont_sorvete|Balde de sorvete|Bucket of ice cream|Cubo de helado
cor_cont_tapete|Tapete gigante|Giant rug|Alfombra gigante
cor_cont_mala|Mala diplomática|Diplomatic pouch|Valija diplomática
cor_fala_vivo|Esse é o Relâmpago. Ele corre domingo em: {d}. Precisa de ar!|This is Lightning. He races on Sunday in: {d}. He needs air!|Este es Relámpago. Corre el domingo en: {d}. ¡Necesita aire!
cor_fala_gelado|Dois litros de sorvete pra: {d}. Corre que ele sua!|Two liters of ice cream for: {d}. Hurry, it's sweating!|Dos litros de helado para: {d}. ¡Corre que suda!
cor_fala_gigante|É um tapete. Pra: {d}. Não, não dobra. Já tentaram.|It's a rug. For: {d}. No, it doesn't fold. We tried.|Es una alfombra. Para: {d}. No, no se dobla. Ya lo intentaron.
cor_fala_diplomatico|Mala diplomática pra: {d}. Não abra. Não pergunte. Não escute o zumbido.|Diplomatic pouch for: {d}. Don't open it. Don't ask. Ignore the humming.|Valija diplomática para: {d}. No la abra. No pregunte. Ignore el zumbido.
cor_so_van|só na van|van only|solo en la furgo
cor_gigante_van|Não cabe na gaiola: direto pra van|Doesn't fit the cage: straight to the van|No cabe en la jaula: directo a la furgo
cor_gigante_esteira|Comprido demais pra esteira|Too long for the belt|Demasiado largo para la cinta
cor_cobrado|o dono perguntou por ele|the owner asked about it|el dueño preguntó por él
cor_nov_derreteu|{o} virou milk-shake ({d}): dinheiro de volta e multa|{o} turned into a milkshake ({d}): refund and a fine|{o} se volvió batido ({d}): reembolso y multa
cor_nov_fugiu|{o} fugiu de noite! Foi achado a 40 cm da caixa. Embale de novo.|{o} escaped overnight! Found 40 cm from the box. Pack it again.|¡{o} se escapó de noche! Lo hallamos a 40 cm de la caja. Embálalo de nuevo.
cor_nov_cobrado|O dono veio perguntar e {o} dormiu aqui de novo|The owner came asking and {o} slept here again|El dueño vino a preguntar y {o} durmió aquí otra vez
mini_cor_furos|Furos pra respirar|Air holes|Agujeros para respirar
mini_cor_furos_dica|Fure os seis pontos, mas só quando o passageiro não estiver embaixo.|Punch the six dots, but only when the passenger isn't underneath.|Perfora los seis puntos, pero solo cuando el pasajero no esté debajo.
cor_furo_ai|Ui!|Ouch!|¡Ay!
cor_furo_pronto|Ele agradece. Devagar.|He's grateful. Slowly.|Te lo agradece. Despacio.
mini_cor_gelo|Isopor e gelo|Cooler and ice|Hielera y hielo
mini_cor_gelo_dica|Encaixe as quatro barras em volta antes que esquente.|Fit the four ice packs around it before it warms up.|Encaja las cuatro barras alrededor antes de que se caliente.
cor_gelo_perfeito|Polo Norte!|North Pole!|¡Polo Norte!
cor_gelo_bom|Friozinho bom|Nice and cool|Fresquito
cor_gelo_torto|Meio sopa|Kind of soup|Medio sopa
cor_gelo_pingando|Está pingando!|It's dripping!|¡Está goteando!
mini_cor_lacre|Lacrar a mala|Seal the pouch|Lacrar la valija
mini_cor_lacre_dica|Segure pra pingar a cera e solte no trecho verde.|Hold to drip the wax and let go in the green zone.|Mantén para gotear la cera y suelta en la zona verde.
mini_cor_lacre_dica2|Toque quando o sinete passar pelo meio da cera.|Tap when the seal passes over the middle of the wax.|Toca cuando el sello pase por el centro de la cera.
cor_lacre_escorreu|Escorreu!|It ran!|¡Se corrió!
cor_lacre_perfeito|Digno de embaixada!|Worthy of an embassy!|¡Digno de embajada!
cor_lacre_bom|Oficial o bastante|Official enough|Bastante oficial
cor_lacre_torto|O Pombo saiu de perfil|The Pigeon came out sideways|La Paloma salió de perfil
cor_fala_rastrear_1|Cadê {o}? O código é {c}.|Where's {o}? The code is {c}.|¿Dónde está {o}? El código es {c}.
cor_fala_rastrear_2|Mandei {o} e não durmo desde então. {c}.|I sent {o} and haven't slept since. {c}.|Mandé {o} y no duermo desde entonces. {c}.
cor_fala_rastrear_3|Vim saber por onde anda {o}. {c}. Sem pressa. Mentira: com pressa.|I'm here to find out where {o} is. {c}. No rush. That's a lie: rush.|Vengo a saber por dónde anda {o}. {c}. Sin prisa. Mentira: con prisa.
cor_acao_rastrear|Rastrear {c}|Track {c}|Rastrear {c}
cor_rastreou|perguntou por {c}|asked about {c}|preguntó por {c}
cor_fala_rastreio_loja|Ainda aqui?! Pelo menos você foi sincero. Manda hoje!|Still here?! At least you were honest. Send it today!|¿¡Todavía aquí!? Al menos fuiste sincero. ¡Mándalo hoy!
cor_fala_rastreio_estrada|Na estrada! Já imagino ele olhando pela janela.|On the road! I can picture it looking out the window.|¡En camino! Ya lo imagino mirando por la ventana.
cor_fala_rastreio_entregue|Já chegou? E ninguém me ligou. Família, viu...|It arrived? And nobody called me. Family, huh...|¿Ya llegó? Y nadie me llamó. La familia, ya ves...
cor_fala_rastreio_mentira|Não foi isso que o meu primo me disse...|That's not what my cousin told me...|Eso no fue lo que me dijo mi primo...
cor_ras_titulo|Rastreio|Tracking|Rastreo
cor_ras_ache|Ache o código dele na lista.|Find their code in the list.|Busca su código en la lista.
cor_ras_r_loja|Ainda está aqui|It's still here|Todavía está aquí
cor_ras_r_estrada|Está na estrada|It's on the road|Está en camino
cor_ras_r_entregue|Já foi entregue|It was delivered|Ya fue entregado
cor_ras_recebido|Recebido no dia {n}|Received on day {n}|Recibido el día {n}
cor_ras_embalar|Falta embalar|Still to be packed|Falta embalar
cor_ras_embalado|Embalado e carimbado|Packed and stamped|Embalado y sellado
cor_ras_na_loja|Esperando a van|Waiting for the van|Esperando la furgo
cor_ras_saiu|Saiu pra: {d}|Left for: {d}|Salió para: {d}
cor_ras_chega|Chega no dia {n}|Arrives on day {n}|Llega el día {n}
cor_ras_chegou|Entregue no dia {n}|Delivered on day {n}|Entregado el día {n}
cor_ras_acidente|Não resistiu à viagem (dia {n})|Didn't survive the trip (day {n})|No resistió el viaje (día {n})
cor_app_rastreio|Rastreio|Tracking|Rastreo
cor_app_ras_vazio|Nada na estrada agora.|Nothing on the road right now.|Nada en camino ahora.
cor_app_ras_chega|{d} · dia {n}|{d} · day {n}|{d} · día {n}
lab_cor_rastrear|Freguês perguntando do pacote|Customer asking about a parcel|Cliente preguntando por su paquete
lab_cor_etiqueta|Pacotes com etiqueta errada (+3)|Parcels with wrong labels (+3)|Paquetes con etiqueta mala (+3)
lab_cor_especiais|Um de cada encomenda especial|One of each special parcel|Uno de cada paquete especial
lab_cor_carga|Encher a van pra arrumar a carga|Fill the van to load it neatly|Llenar la furgo para ordenar la carga
cor_acao_por_esteira|Pôr na esteira|Put on the belt|Poner en la cinta
cor_acao_virar|Virar a alavanca|Flip the lever|Girar la palanca
cor_esteira_cheia|Sem espaço na esteira aqui|No room on the belt here|No hay sitio en la cinta aquí
cor_est_sem_destino|A saída não tem gaiola, estante nem mesa na frente|No cage, shelf or table in front of the gate|La salida no tiene jaula, estante ni mesa delante
cor_est_mesa_cheia|A mesa está cheia|The table is full|La mesa está llena
obj_balanca_postal|Balança de balcão|Counter scale|Balanza de mostrador
peca_balanca_postal|Balança de balcão|Counter scale|Balanza de mostrador
obj_pombo_ligeiro|Estátua do Pombo Ligeiro|Swift Pigeon statue|Estatua del Palomo Veloz
peca_pombo_ligeiro|Estátua do Pombo Ligeiro|Swift Pigeon statue|Estatua del Palomo Veloz
obj_mapa_rotas|Mapa das rotas|Route map|Mapa de rutas
peca_mapa_rotas|Mapa das rotas|Route map|Mapa de rutas
obj_letreiro_correios|Letreiro dos correios|Post office sign|Letrero del correo
peca_letreiro_correios|Letreiro dos correios|Post office sign|Letrero del correo
cor_dest_bairro|Bairro|Local|Barrio
cor_dest_serra|Serra|Hills|Sierra
cor_dest_litoral|Litoral|Coast|Costa
cor_dest_capital|Capital|Capital|Capital
cor_dest_ilha|Ilha|Island|Isla
cor_dest_alem_mar|Além-mar|Overseas|Ultramar
cor_cont_meias|Meias da tia|Auntie's socks|Calcetines de la tía
cor_cont_livros|Pilha de livros|Stack of books|Pila de libros
cor_cont_queijo|Queijo curado|Aged cheese|Queso curado
cor_cont_bule|Bule da vovó|Grandma's teapot|Tetera de la abuela
cor_cont_gnomo|Gnomo de jardim|Garden gnome|Gnomo de jardín
cor_cont_cacto|Cacto de estimação|Pet cactus|Cactus mascota
cor_cont_trompete|Trompete|Trumpet|Trompeta
cor_cont_urso|Urso de pelúcia|Teddy bear|Oso de peluche
cor_cont_globo|Globo de vidro|Glass globe|Globo de cristal
cor_cont_violao|Violão|Guitar|Guitarra
cor_fragil|frágil|fragile|frágil
cor_expresso|expresso|express|exprés
cor_para|PARA|TO|PARA
cor_tam_p|Tamanho P|Size S|Tamaño P
cor_tam_m|Tamanho M|Size M|Tamaño M
cor_tam_g|Tamanho G|Size L|Tamaño G
cor_acao_receber|Receber: {o}|Take in: {o}|Recibir: {o}
cor_acao_codigo|Perguntar o código ({c})|Ask for the code ({c})|Preguntar el código ({c})
cor_acao_entregar|Entregar {c}|Hand over {c}|Entregar {c}
cor_acao_pegar|Pegar: {o}|Pick up: {o}|Coger: {o}
cor_acao_embalar|Embalar: {o}|Pack: {o}|Embalar: {o}
cor_acao_carimbar|Carimbar de novo: {o}|Stamp again: {o}|Sellar de nuevo: {o}
cor_acao_por|Pôr na gaiola: {d}|Put in the cage: {d}|Poner en la jaula: {d}
cor_acao_devolver|Devolver o malote|Put the mailbag back|Devolver la saca
cor_acao_bolsa|Encher a bolsa de carteiro ({n})|Fill the courier bag ({n})|Llenar la bolsa de cartero ({n})
cor_acao_esvazia_bolsa|Esvaziar a bolsa|Empty the bag|Vaciar la bolsa
cor_acao_malote|Fechar o malote ({n})|Close the mailbag ({n})|Cerrar la saca ({n})
cor_acao_trocar|Trocar o destino: {d}|Change destination: {d}|Cambiar destino: {d}
cor_acao_guardar|Guardar {c} na estante|Shelve {c}|Guardar {c} en el estante
cor_acao_carregar|Pôr na van|Load the van|Poner en la furgo
cor_acao_carregar_malote|Carregar o malote: {d}|Load the mailbag: {d}|Cargar la saca: {d}
cor_acao_despachar|Despachar {n} · combustível R$ {v}|Send off {n} · fuel R$ {v}|Despachar {n} · combustible R$ {v}
cor_nao_pronto|Ainda falta embalar|Not packed yet|Aún falta embalar
cor_ja_pronto|Este já está pronto|This one is ready|Este ya está listo
cor_e_da_estante|Este fica na estante de retirada|This one goes on the pickup shelf|Este va en el estante de recogida
cor_so_chegada|Aqui só o que alguém vem buscar|Only parcels waiting for pickup go here|Aquí solo lo que alguien viene a buscar
cor_gaiola_cheia|Gaiola cheia|Cage is full|Jaula llena
cor_estante_cheia|Estante cheia|Shelf is full|Estante lleno
cor_mesa_ocupada|Mesa em uso|Table in use|Mesa en uso
cor_van_cheia|A van está cheia|The van is full|La furgo está llena
cor_van_vazia|A van está vazia|The van is empty|La furgo está vacía
cor_recebeu|{o} · R$ {v}|{o} · R$ {v}|{o} · R$ {v}
cor_retirou|Retirou {c}|Picked up {c}|Recogió {c}
cor_van_saiu|A van saiu com {n} pacotes|The van left with {n} parcels|La furgo salió con {n} paquetes
cor_bolsa_cheia|{n} na bolsa. Siga a seta: a pé ou de moto|{n} in the bag. Follow the arrow, on foot or by moped|{n} en la bolsa. Sigue la flecha: a pie o en moto
cor_tilintou|Hmm. Isso fez um barulhinho de caco...|Hmm. That sounded like shards...|Mmm. Eso sonó a añicos...
cor_quebrou_aqui|{o} virou farelo. Devolvido R$ {v}|{o} is now crumbs. Refunded R$ {v}|{o} quedó hecho migas. Devuelto R$ {v}
cor_nao_cabe|Não coube!|Doesn't fit!|¡No cabe!
cor_sobrou_caixa|Vai sambando lá dentro|It'll rattle all the way|Irá bailando ahí dentro
cor_fita_curta|Estique até o anel branco|Stretch to the white ring|Estira hasta el anillo blanco
cor_fita_soltou|A fita soltou|The tape came loose|La cinta se soltó
cor_eq_recebendo|Recebendo um pacote|Taking in a parcel|Recibiendo un paquete
cor_fala_enviar_1|Quero mandar {o} pra {d}, por favor!|I'd like to send {o} to: {d}, please!|¡Quiero mandar {o} a: {d}, por favor!
cor_fala_enviar_2|É {o}. Vai pra {d}. Cuida bem, viu?|It's {o}. Going to: {d}. Take good care of it!|Es {o}. Va a: {d}. Cuídalo bien, ¿eh?
cor_fala_enviar_3|{d}! Destino: {d}. Conteúdo: {o}. Perguntas: nenhuma.|{d}! Destination: {d}. Contents: {o}. Questions: none.|¡{d}! Destino: {d}. Contenido: {o}. Preguntas: ninguna.
cor_fala_fragil|É frágil!|It's fragile!|¡Es frágil!
cor_fala_expresso|E é urgente!|And it's urgent!|¡Y es urgente!
cor_fala_buscar_1|Vim buscar o {c}. Já chegou?|I'm here for {c}. Has it arrived?|Vengo por el {c}. ¿Ya llegó?
cor_fala_buscar_2|Meu código é {c}. Sonhei com ele a semana toda.|My code is {c}. I've dreamed about it all week.|Mi código es {c}. Soñé con él toda la semana.
cor_fala_nao_e_meu|Isso não é meu! O meu é o {c}!|That's not mine! Mine is {c}!|¡Eso no es mío! ¡El mío es {c}!
cor_fala_sumiu|Como assim, sumiu?!|What do you mean, it's gone?!|¿Cómo que desapareció?
cor_fala_chegou_1|Chegou! {o}! Eu sabia!|It's here! {o}! I knew it!|¡Llegó! ¡{o}! ¡Lo sabía!
cor_fala_chegou_2|Em mãos? Que chique!|Hand-delivered? How fancy!|¿En mano? ¡Qué elegante!
cor_fala_chegou_3|Você veio até aqui só por mim?|You came all this way for me?|¿Viniste hasta aquí solo por mí?
cor_fala_nao_moro|Isso aí não é pra cá, não...|That's not for here...|Eso no es para aquí...
cor_fala_quebrou|Era pra vir em pedaços?|Was it supposed to come in pieces?|¿Tenía que venir en pedazos?
cor_nov_ok|{n} pacotes chegaram direitinho|{n} parcels arrived safe and sound|{n} paquetes llegaron perfectos
cor_nov_quebrou|{o} chegou quebrado ({d}): dinheiro de volta e multa|{o} arrived broken ({d}): refund and a fine|{o} llegó roto ({d}): reembolso y multa
cor_nov_voltou_carimbo|{o} foi passear ({d}) e voltou: carimbo errado, carimbe de novo|{o} went touring ({d}) and came back: wrong stamp, stamp it again|{o} se fue de paseo ({d}) y volvió: sello equivocado, séllalo de nuevo
cor_nov_voltou_rota|{o} foi parar em {d} e voltou: estava na gaiola errada|{o} ended up in {d} and came back: it was in the wrong cage|{o} acabó en {d} y volvió: estaba en la jaula equivocada
cor_nov_voltou_etiqueta|{o} rodou {d} inteiro e voltou: etiqueta errada, confira na mesa|{o} went all around {d} and came back: wrong label, check it at the table|{o} recorrió {d} entero y volvió: etiqueta mala, revísala en la mesa
cor_nov_voltou_ausente|{o} voltou de {d}: em casa só estava o gato, e ele não assina|{o} is back from {d}: only the cat was home, and it doesn't sign|{o} volvió de {d}: en casa solo estaba el gato, y no firma
cor_porque_carimbo|voltou: carimbo errado|returned: wrong stamp|devuelto: sello equivocado
cor_porque_rota|voltou: é só pôr na gaiola certa|returned: just put it in the right cage|devuelto: solo ponlo en la jaula correcta
cor_porque_etiqueta|voltou: confira a etiqueta|returned: check the label|devuelto: revisa la etiqueta
cor_porque_ausente|voltou: ninguém em casa, mande de novo|returned: nobody home, send it again|devuelto: nadie en casa, envíalo de nuevo
cor_nov_esquecido|{o} mofou aqui ({d}): dinheiro de volta|{o} went stale here ({d}): refunded|{o} se quedó olvidado ({d}): reembolso
cor_nov_atrasado|{o} está atrasado ({d})|{o} is late ({d})|{o} va con retraso ({d})
cor_nov_chegou|{n} encomendas na calçada pra guardar na estante|{n} parcels on the sidewalk to shelve|{n} paquetes en la acera para guardar en el estante
cor_app_hoje|Hoje na agência|Today at the office|Hoy en la agencia
cor_app_recebidos|Recebidos hoje|Taken in today|Recibidos hoy
cor_app_falta_embalar|Falta embalar|To be packed|Falta embalar
cor_app_prontos|Prontos pra sair|Ready to go|Listos para salir
cor_app_viajando|Viajando|Traveling|Viajando
cor_app_esperando|Esperando o dono|Waiting for pickup|Esperando al dueño
cor_app_enviados|Enviados desde o começo|Sent since day one|Enviados desde el inicio
cor_app_material|Material de embalar|Packing supplies|Material de embalar
cor_app_da_pra|dá pra {n}|enough for {n}|da para {n}
cor_app_comprar|Comprar no fornecedor|Order from supplier|Comprar al proveedor
cor_app_rotas|Rotas|Routes|Rutas
cor_app_rota_sub|frete ×{m} · {n} dia(s) · combustível R$ {v}|rate ×{m} · {n} day(s) · fuel R$ {v}|tarifa ×{m} · {n} día(s) · combustible R$ {v}
cor_app_aparelhos|Aparelhos|Gear|Aparatos
cor_app_carro|Carro da firma|Company vehicle|Vehículo de la empresa
cor_eqp_digital|Balança digital|Digital scale|Balanza digital
cor_eqp_digital_desc|O peso aparece sozinho.|The weight shows up by itself.|El peso aparece solo.
cor_eqp_leitor|Leitor de medidas|Size scanner|Lector de medidas
cor_eqp_leitor_desc|Dispensa a fita métrica.|No more tape measure.|Adiós a la cinta métrica.
cor_eqp_carimbeira|Carimbeira automática|Auto stamper|Selladora automática
cor_eqp_carimbeira_desc|Carimba sempre o destino certo.|Always stamps the right destination.|Siempre sella el destino correcto.
cor_vei_van|Van da firma|Company van|Furgoneta
cor_vei_furgao|Furgão alto|High-roof van|Furgón alto
cor_vei_sub|leva {n} pacotes por viagem|carries {n} parcels per trip|lleva {n} paquetes por viaje
mini_cor_pesar|Pesar|Weigh|Pesar
mini_cor_pesar_dica|Arraste até o prato da balança.|Drag it onto the scale.|Arrástralo hasta el plato de la balanza.
mini_cor_pesar_dica2|Corra o peso vermelho até a régua ficar deitada.|Slide the red weight until the ruler is level.|Desliza la pesa roja hasta nivelar la regla.
mini_cor_medir|Medir|Measure|Medir
mini_cor_medir_dica|Puxe a fita do anel amarelo até o branco.|Pull the tape from the yellow ring to the white one.|Tira de la cinta del anillo amarillo al blanco.
mini_cor_caixa|Escolher a caixa|Pick the box|Elegir la caja
mini_cor_caixa_dica|Ponha na menor caixa em que cabe.|Drop it in the smallest box that fits.|Ponlo en la caja más pequeña en que quepa.
mini_cor_bolha|Plástico-bolha|Bubble wrap|Plástico de burbujas
mini_cor_bolha_dica|Segure e rode em volta até cobrir tudo.|Hold and circle around until it's covered.|Mantén y gira alrededor hasta cubrirlo.
mini_cor_fita|Fechar com fita|Tape it shut|Cerrar con cinta
mini_cor_fita_dica|Puxe a fita reto, em cima da linha.|Pull the tape straight along the line.|Tira de la cinta recto, sobre la línea.
mini_cor_carimbo|Carimbar o destino|Stamp the destination|Sellar el destino
mini_cor_carimbo_dica|Leia a etiqueta e bata o carimbo certo no anel.|Read the label and press the right stamp on the ring.|Lee la etiqueta y pon el sello correcto en el anillo.
tut_c_receber_t|Receba um pacote|Take in a parcel|Recibe un paquete
tut_c_receber|No balcão, fale com quem está na frente: pese e meça a encomenda.|At the counter, talk to whoever is first: weigh and measure the parcel.|En el mostrador, habla con quien está delante: pesa y mide el paquete.
tut_c_receber_ok|O pacote fica do seu lado do balcão|The parcel stays on your side of the counter|El paquete queda de tu lado del mostrador
tut_c_embalar_t|Embale na mesa|Pack it at the table|Embala en la mesa
tut_c_embalar|Pegue o pacote e leve até a mesa de embalar.|Pick up the parcel and take it to the packing table.|Coge el paquete y llévalo a la mesa de embalar.
tut_c_embalar_ok|A caixa volta pra sua mão, fechada e carimbada|The box returns to your hand, sealed and stamped|La caja vuelve a tu mano, cerrada y sellada
tut_c_gaiola_t|Guarde na gaiola certa|Put it in the right cage|Guárdalo en la jaula correcta
tut_c_gaiola|Cada gaiola tem o nome e a cor de um destino.|Each cage has a destination's name and color.|Cada jaula tiene el nombre y el color de un destino.
tut_c_gaiola_ok|O número da gaiola aumenta|The cage's number goes up|El número de la jaula aumenta
tut_c_despachar_t|Despache|Send it off|Despacha
tut_c_despachar|Feche o malote na gaiola, leve até a van na rua e despache. O do bairro você mesmo entrega.|Close the mailbag at the cage, take it to the van outside and send it off. Local ones you deliver yourself.|Cierra la saca en la jaula, llévala a la furgo y despacha. Los del barrio los entregas tú.
tut_c_despachar_ok|A van vai embora, ou alguém recebe no portão|The van leaves, or someone gets it at the gate|La furgo se va, o alguien lo recibe en la puerta
rel_cor_sem_atendente|Sem atendente no balcão: quem veio mandar foi embora|No clerk at the counter: senders walked away|Sin nadie en el mostrador: los remitentes se fueron
rel_cor_sem_carteiro|Sem carteiro: a van não saiu|No courier: the van stayed put|Sin cartero: la furgo no salió
rel_cor_fila|Fila grande no balcão: {n} desistiram|Long queue at the counter: {n} gave up|Cola larga en el mostrador: {n} desistieron
rel_cor_despachou|A van levou {n} pacotes|The van took {n} parcels|La furgo llevó {n} paquetes
rel_cor_parados|{n} pacotes ficaram pra amanhã|{n} parcels left for tomorrow|{n} paquetes quedaron para mañana
lab_cor_mini|Trabalho de mão (pesar, embalar…)|Hands-on task (weigh, pack…)|Trabajo manual (pesar, embalar…)
lab_cor_enviar|Freguês com um pacote|Customer with a parcel|Cliente con un paquete
lab_cor_retirar|Freguês buscando encomenda|Customer picking up|Cliente recogiendo un paquete
lab_cor_chegadas|Encomendas na calçada (+3)|Parcels on the sidewalk (+3)|Paquetes en la acera (+3)
lab_cor_gaiolas|Encher as gaiolas|Fill the cages|Llenar las jaulas
lab_cor_tudo|Todas as rotas e aparelhos|All routes and gear|Todas las rutas y aparatos
lab_cor_voltar|Van de volta agora|Van back now|Furgo de vuelta ya
cor_cont_sofa|Sofá de três gerações|Three-generation sofa|Sofá de tres generaciones
cor_cont_geladeira|Geladeira retrô|Retro fridge|Nevera retro
cor_cont_mesa|Mesa de jantar|Dining table|Mesa de comedor
cor_cont_piano|Piano de parede|Upright piano|Piano de pared
cor_cont_bicicleta|Bicicleta com cestinha|Bike with a basket|Bicicleta con cesta
cor_cont_televisao|Televisão de cinema|Cinema-size TV|Televisor de cine
cor_cont_escultura|Busto do fundador|Founder's bust|Busto del fundador
cor_cont_colchao|Colchão de molas|Spring mattress|Colchón de muelles
cor_cont_cama|Cama de madeira|Wooden bed|Cama de madera
cor_cont_pebolim|Mesa de pebolim|Foosball table|Futbolín
cor_cont_fogao|Fogão vermelho|Red stove|Cocina roja
cor_cont_lavadora|Máquina de lavar|Washing machine|Lavadora
cor_cont_guarda_roupa|Guarda-roupa da bisa|Great-grandma's wardrobe|Ropero de la bisabuela
cor_cont_aquario|Aquário com castelo|Aquarium with a castle|Acuario con castillo
cor_cont_contrabaixo|Contrabaixo de orquestra|Orchestra double bass|Contrabajo de orquesta
cor_cont_carrossel|Cavalinho de carrossel|Carousel horse|Caballito de carrusel
cor_cont_poltrona|Poltrona de leitura|Reading armchair|Sillón de lectura
cor_cont_cadeira|Cadeira de jantar|Dining chair|Silla de comedor
cor_cont_escrivaninha|Escrivaninha de duas gavetas|Two-drawer desk|Escritorio de dos cajones
cor_cont_estante|Estante com armário|Bookcase with cabinet|Estantería con armario
cor_cont_freezer|Freezer horizontal|Chest freezer|Congelador horizontal
cor_cont_secadora|Secadora de roupas|Tumble dryer|Secadora de ropa
cor_cont_ar_portatil|Ar-condicionado portátil|Portable air conditioner|Aire acondicionado portátil
cor_cont_microondas|Micro-ondas retrô|Retro microwave|Microondas retro
cor_cont_aspirador|Aspirador vertical|Upright vacuum|Aspiradora vertical
cor_cont_ergometrica|Bicicleta ergométrica|Exercise bike|Bicicleta estática
cor_cont_computador|Computador completo|Desktop computer set|Ordenador de sobremesa completo
cor_cont_impressora|Impressora multifuncional|All-in-one printer|Impresora multifunción
cor_cont_cafeteira|Máquina de café da padaria|Bakery espresso machine|Cafetera de la panadería
cor_fala_volume|É grande, ficou lá na calçada. Vai pra perto, mas não cabe no meu carro!|It's big, I left it on the sidewalk. It's going nearby, but it won't fit my car!|Es grande, la dejé en la acera. Va cerca, ¡pero no cabe en mi coche!
mini_cor_avaliar|Avaliar a encomenda|Assess the item|Evaluar el envío
mini_cor_avaliar_dica|Estique a trena de uma ponta até a outra.|Stretch the tape from one end to the other.|Estira la cinta métrica de punta a punta.
mini_cor_avaliar_dica2|Procure o brilho: toque em cada lugar que não aguenta pancada.|Look for the glint: tap every spot that can't take a knock.|Busca el brillo: toca cada punto que no aguanta golpes.
mini_cor_desmontar|Desmontar|Take it apart|Desmontar
mini_cor_desmontar_dica|Rode o dedo em volta do parafuso até a parte soltar.|Circle around the bolt until the part comes loose.|Gira alrededor del tornillo hasta que la pieza se suelte.
mini_cor_montar|Montar na casa do freguês|Assemble at the customer's|Montar en casa del cliente
mini_cor_montar_dica|Cada parte volta pro lugar: rode em volta do parafuso pra apertar.|Each part goes back in place: circle the bolt to tighten it.|Cada pieza vuelve a su sitio: gira alrededor del tornillo para apretar.
mini_cor_proteger|Proteger|Protect it|Proteger
mini_cor_proteger_dica|Cantoneira na quina, espuma no que trinca, manta no que risca. A errada escorrega.|Corner guards on corners, foam on what cracks, blanket on what scratches. The wrong one slips off.|Cantonera en la esquina, espuma en lo que se quiebra, manta en lo que se raya. La equivocada resbala.
mini_cor_cinta|Passar a cinta|Strap it down|Pasar la correa
mini_cor_cinta_dica|Leve a cinta de baixo até lá em cima.|Bring the strap from the bottom up to the top.|Lleva la correa de abajo hasta arriba.
mini_cor_cinta_dica2|Segure a catraca e solte no verde. Apertar demais amassa!|Hold the ratchet and let go in the green. Too tight crushes it!|Mantén la carraca y suelta en el verde. ¡Si aprietas de más, se aplasta!
mini_cor_engradado|Montar o engradado|Build the crate|Montar el cajón
mini_cor_engradado_dica|Martele o prego quando o anel fechar nele.|Hammer the nail when the ring closes on it.|Martilla el clavo cuando el anillo se cierre.
mini_cor_escoar|Tirar a água|Drain the water|Sacar el agua
mini_cor_escoar_dica|Leve a mangueira até o balde.|Bring the hose to the bucket.|Lleva la manguera hasta el cubo.
mini_cor_escoar_dica2|Segure o registro e solte no verde, antes de o balde transbordar.|Hold the valve and let go in the green, before the bucket overflows.|Mantén la llave y suelta en el verde, antes de que el cubo se desborde.
mini_cor_travar|Travar portas e gavetas|Tape doors and drawers|Asegurar puertas y cajones
mini_cor_travar_dica|Estique a fita de um lado até o outro da abertura.|Stretch the tape from one side of the gap to the other.|Estira la cinta de un lado al otro de la abertura.
mini_cor_filme|Enrolar no filme|Wrap it in film|Envolver en film
mini_cor_filme_dica|Passe o rolo de ponta a ponta, de baixo pra cima. Com pressa, ele rasga.|Run the roll from end to end, bottom to top. Rush it and it tears.|Pasa el rollo de punta a punta, de abajo arriba. Con prisa, se rompe.
mini_cor_vacuo|Ensacar a vácuo|Vacuum-bag it|Embolsar al vacío
mini_cor_vacuo_dica|Puxe o saco até cobrir a outra ponta.|Pull the bag until it covers the other end.|Tira de la bolsa hasta cubrir la otra punta.
mini_cor_vacuo_dica2|Segure o aspirador na válvula. Anel vermelho: solte e deixe esfriar.|Hold the vacuum on the valve. Red ring: let go and let it cool.|Mantén la aspiradora en la válvula. Anillo rojo: suelta y deja enfriar.
vol_mangueira_solta|Até a boca do balde!|All the way to the bucket!|¡Hasta la boca del cubo!
vol_balde_perfeito|Balde no ponto!|Perfect bucket!|¡Cubo en su punto!
vol_balde_bom|Cabia mais um pouco|It could hold a bit more|Cabía un poco más
vol_balde_torto|Transbordou!|It overflowed!|¡Se desbordó!
vol_secou|Sequinha por dentro!|Dry as a bone!|¡Seca por dentro!
vol_trava_curta|Até o outro lado!|To the other side!|¡Hasta el otro lado!
vol_travou|Nada abre na curva!|Nothing will swing open!|¡Nada se abre en las curvas!
vol_filme_rasgou|Rasgou! Mais devagar|It tore! Slower|¡Se rompió! Más despacio
vol_filme_perfeito|Embrulho de presente!|Wrapped like a gift!|¡Envuelto como un regalo!
vol_filme_bom|Bem enrolada|Nicely wrapped|Bien envuelta
vol_filme_torto|Cheio de remendo...|Full of patches...|Llena de parches...
vol_saco_curto|Cubra até a outra ponta!|Cover it to the other end!|¡Cubre hasta la otra punta!
vol_motor_ferveu|O motor ferveu!|The motor overheated!|¡El motor se recalentó!
vol_vacuo_perfeito|Virou panqueca!|Flat as a pancake!|¡Quedó como un panqueque!
vol_vacuo_bom|Murchinho!|Nice and flat!|¡Bien desinflado!
vol_vacuo_torto|Murchou, a muito custo|Flat, eventually|Se desinfló, a duras penas
vol_fraco_canto|Quina: cantoneira|Corner: corner guard|Esquina: cantonera
vol_fraco_espuma|Trinca: espuma|Cracks: foam|Se quiebra: espuma
vol_fraco_manta|Risca: manta|Scratches: blanket|Se raya: manta
vol_mat_canto|Cantoneira|Corner guard|Cantonera
vol_mat_espuma|Espuma|Foam|Espuma
vol_mat_manta|Manta|Blanket|Manta
vol_ali_aguenta|Ali aguenta|That part's tough|Ahí aguanta
vol_trena_curta|Até a outra ponta!|All the way to the other end!|¡Hasta la otra punta!
vol_avaliado|{kg} kg. Já sei como cuidar!|{kg} kg. I know how to handle it!|{kg} kg. ¡Ya sé cómo cuidarlo!
vol_desmontou|Desmontada!|All apart!|¡Desmontada!
vol_montou|Firme como nova!|Good as new!|¡Firme como nueva!
vol_errado_canto|Escorregou: quina pede cantoneira|It slipped: corners need a guard|Resbaló: la esquina pide cantonera
vol_errado_espuma|Escorregou: isso trinca, pede espuma|It slipped: this cracks, use foam|Resbaló: esto se quiebra, pide espuma
vol_errado_manta|Escorregou: isso risca, pede manta|It slipped: this scratches, use a blanket|Resbaló: esto se raya, pide manta
vol_assim_esta_bom|Assim está bom|That'll do|Así está bien
vol_protegido_perfeito|Pode até cair!|It could survive a fall!|¡Hasta puede caerse!
vol_protegido_bom|Bem protegida|Well protected|Bien protegida
vol_protegido_torto|Cuidado nas curvas...|Careful in the turns...|Cuidado en las curvas...
vol_cinta_escapou|A cinta escapou|The strap slipped|La correa se soltó
vol_cinta_perfeito|No ponto!|Just right!|¡En su punto!
vol_cinta_bom|Firme|Firm|Firme
vol_cinta_frouxa|Frouxa: vai dançar|Loose: it'll dance around|Floja: va a bailar
vol_cinta_demais|Creck. Apertou demais|Crack. Too tight|Crac. Apretaste de más
vol_prego_torto|Entortou!|Bent it!|¡Se dobló!
vol_engradado_perfeito|Obra de marceneiro!|A carpenter's work!|¡Obra de carpintero!
vol_engradado_bom|Engradado firme|Solid crate|Cajón firme
vol_engradado_torto|Segura... por enquanto|It holds... for now|Aguanta... por ahora
vol_acao_preparar|Preparar: {o}|Prepare: {o}|Preparar: {o}
vol_acao_pegar|Pôr no carrinho: {o}|Put on the cart: {o}|Poner en el carrito: {o}
vol_acao_largar|Largar o carrinho aqui|Leave it here|Dejarlo aquí
vol_acao_carregar|Carregar no caminhão|Load the truck|Cargar en el camión
vol_nao_cabe_junto|Não cabe junto com o que já está lá dentro|It won't fit with what's already in there|No cabe con lo que ya está dentro
vol_pronta|{o}: pronta pro caminhão|{o}: ready for the truck|{o}: lista para el camión
vol_chegou_calcada|{o} na calçada: prepare antes de carregar|{o} on the sidewalk: prepare it before loading|{o} en la acera: prepárala antes de cargar
vol_acao_dirigir|Dirigir|Drive|Conducir
vol_acao_sair_cabine|Sair da cabine|Leave the cab|Salir de la cabina
vol_acao_abrir_bau|Abrir o baú|Open the back|Abrir la caja
vol_acao_fechar_bau|Fechar o baú|Close the back|Cerrar la caja
vol_acao_descarregar|Descer: {o}|Unload: {o}|Bajar: {o}
vol_acao_guardar|Pôr de volta no baú|Put it back in the truck|Devolver a la caja
vol_acao_entregar|Entregar: {o}|Deliver: {o}|Entregar: {o}
vol_dono_espera|Estacione aqui perto e abra o baú|Park nearby and open the back|Aparca cerca y abre la caja
vol_dica_dirigir|Siga a seta. Batida e freada estragam a carga!|Follow the arrow. Crashes and hard braking damage the cargo!|Sigue la flecha. ¡Los golpes y frenazos dañan la carga!
vol_sem_volume|Só o que vai pro bairro dá pra levar dirigindo|Only neighborhood deliveries can be driven|Solo lo del barrio se puede llevar conduciendo
vol_hud|{n} entrega(s) · carga {p}%|{n} delivery(ies) · cargo {p}%|{n} entrega(s) · carga {p}%
vol_estrago|A carga bateu! {p}%|The cargo took a hit! {p}%|¡La carga se golpeó! {p}%
vol_volta|Entregas feitas! Leve o caminhão de volta quando quiser|All delivered! Bring the truck back whenever you like|¡Todo entregado! Devuelve el camión cuando quieras
vol_guardou|Caminhão na vaga|Truck parked|Camión en su sitio
vol_na_rua|O caminhão está na rua|The truck is out|El camión está en la calle
vol_mot_inteiro|chegou inteira|arrived in one piece|llegó entera
vol_mot_risco|um risquinho|a little scratch|un rasguño
vol_mot_amassou|amassou na viagem|got dented on the way|se abolló en el viaje
vol_mot_bem_embalado|embalagem caprichada|great packing|embalaje esmerado
vol_mot_demorou|demorou na rua|took too long|tardó en la calle
vol_mot_montou|montou na casa|assembled on site|la montó en casa
vol_entregue|{o}: {e} · {m}|{o}: {e} · {m}|{o}: {e} · {m}
vol_fala_5|Que perfeição! Nem um risquinho!|Perfection! Not a scratch!|¡Qué perfección! ¡Ni un rasguño!
vol_fala_4|Chegou direitinho, obrigado!|It arrived just fine, thanks!|¡Llegó muy bien, gracias!
vol_fala_3|Hm, dá pra esconder atrás da cortina.|Hm, I can hide that behind the curtain.|Hm, lo escondo detrás de la cortina.
vol_fala_2|Isso aí já veio assim?|Did it already look like that?|¿Eso ya venía así?
vol_fala_1|Era isso que eu mandei?!|Is that what I sent?!|¡¿Eso es lo que envié?!
vol_fala_quebrou|Virou quebra-cabeça! Quero meu dinheiro de volta.|It's a puzzle now! I want my money back.|¡Ahora es un rompecabezas! Quiero mi dinero.
vol_fala_monta|E quem monta? Pago R$ {v}!|Who's putting it together? I'll pay R$ {v}!|¿Y quién la monta? ¡Pago R$ {v}!
vol_acao_montar|Montar pro freguês (R$ {v})|Assemble it (R$ {v})|Montarla (R$ {v})
vol_acao_sem_montar|Deixar desmontada|Leave it unassembled|Dejarla desmontada
cor_carga_peso|Pesado demais ali em cima: põe no piso.|Too heavy up there: put it on the floor.|Demasiado pesado ahí arriba: al suelo.
cor_desp_dirigir|Eu dirijo|I'll drive|Conduzco yo
cor_tut_volume|Encomenda grande na calçada: avalie, proteja, carregue e leve dirigindo.|Big item on the sidewalk: assess, protect, load and drive it there.|Envío grande en la acera: evalúa, protege, carga y llévalo conduciendo.
lab_vol_chega|Encomenda grande|Big item|Envío grande
lab_vol_pronta|Caminhão com volumes|Truck with big items|Camión con bultos
"""
saida = [{}, {}, {}]
for l in LINHAS.strip().split("\n"):
    p = l.split("|")
    assert len(p) == 4, l
    for i in range(3):
        assert p[0] not in saida[i], p[0]
        saida[i][p[0]] = p[i + 1]
for i, lingua in enumerate(["ptbr", "en", "es"]):
    with open(os.path.join(RAIZ, "correios_%s.json" % lingua), "w", encoding="utf-8") as f:
        json.dump(saida[i], f, ensure_ascii=False, indent=1)
        f.write("\n")
print(len(saida[0]), "textos")
