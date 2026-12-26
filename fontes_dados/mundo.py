#!/usr/bin/env python3
"""Missões, desafios, eventos e álbum da cidade: escreve data/missoes.json e data/textos/mundo_{ptbr,en,es}.json.

Uso: python3 fontes_dados/mundo.py
Missão nova: uma linha em MISSOES com (id, categoria, ramos, nível, quem pede, objetivo, prêmio, textos).
Tipos de objetivo (src/mundo/missoes.gd): entrega, achar, foto, pontos, ajudar, atender, vender, feito, limpeza, servico.
Textos: [título, o que a pessoa pede, o que ela diz no fim], cada um (pt, en, es).
"""
import json
from pathlib import Path

DATA = Path(__file__).resolve().parent.parent / "data"

GENTE = {  # id: [nome, modelo] (fixo: usa o retrato do cliente fixo)
    "cida": ["Dona Cida", "cliente_normal_30"], "tunico": ["Seu Tunico", "cliente_normal_14"], "jorge": ["Jorge", "cliente_normal_25"],
    "lia": ["Lia", "cliente_normal_13"], "nina": ["Nina", "cliente_normal_28"], "ze": ["Capitão Zé", "cliente_normal_10"],
    "rafa": ["Rafa", "cliente_normal_26"], "dante": ["Dante", "cliente_normal_18"], "mel": ["Mel", "cliente_normal_23"],
    "teco": ["Teco", "cliente_normal_22"], "elias": ["Professor Elias", "cliente_normal_8"], "yara": ["Yara", "cliente_normal_3"],
    "bia": ["Bia", "fixo"], "enzo": ["Enzo", "fixo"], "bruno": ["Bruno", "fixo"], "gabi": ["Gabi", "fixo"],
    "cabo_nunes": ["Cabo Nunes", "fixo"], "seu_otavio": ["Seu Otávio", "fixo"],
}

L, S, T, G, R, C = ["lanchonete"], ["esportes"], ["tecnologia"], ["geek"], ["roupas"], ["todos"]


def p(dinheiro, xp, **mais):
    return dict(dinheiro=dinheiro, xp=xp, **mais)


MISSOES = [
    # --- lanchonete
    ("marmita", "entrega", L, 1, "cida", dict(tipo="entrega", para="tunico", coisa="marmita"), p(45, 20),
     ("Marmita quentinha", "Hot lunch run", "Vianda calentita"),
     ("O Seu Tunico não larga a oficina nem pra comer. Leva essa marmita pra ele antes que esfrie?", "Mr. Tunico won't leave his workshop even to eat. Can you take him this lunch before it gets cold?", "Don Tunico no deja el taller ni para comer. ¿Le llevas esta vianda antes de que se enfríe?"),
     ("Chegou soltando fumaça! Era isso que eu precisava.", "Still steaming! Just what I needed.", "¡Llegó echando humo! Justo lo que necesitaba.")),
    ("receita_vo", "achar", L, 1, "bia", dict(tipo="achar", coisa="caderno"), p(60, 25, figurinha=True),
     ("O caderno da vó", "Grandma's notebook", "El cuaderno de la abuela"),
     ("Perdi o caderno de receitas da minha vó aqui perto! Me ajuda a procurar?", "I lost my grandma's recipe notebook around here! Will you help me look?", "¡Perdí el cuaderno de recetas de mi abuela por aquí! ¿Me ayudas a buscarlo?"),
     ("Você salvou o bolo de domingo da família inteira!", "You just saved the whole family's Sunday cake!", "¡Salvaste el pastel del domingo de toda la familia!")),
    ("time_varzea", "atender", L, 1, "bruno", dict(tipo="atender", meta=5, nota=4), p(70, 30),
     ("Time com fome", "Hungry team", "Equipo con hambre"),
     ("Meu time quer comemorar num lugar bom. Se eu vir 5 clientes saindo felizes daí, levo a galera!", "My team wants a good place to celebrate. If I see 5 happy customers walk out, I'm bringing everyone!", "Mi equipo busca un buen lugar para celebrar. Si veo salir a 5 clientes felices, ¡llevo a todos!"),
     ("Já avisei no grupo: a comemoração é aí!", "I told the group chat: we're celebrating at your place!", "Ya avisé en el grupo: ¡celebramos ahí!")),
    ("prato_limpo", "ajudar", L, 1, "seu_otavio", dict(tipo="limpeza", meta=4), p(50, 20),
     ("Chão que brilha", "Spotless floor", "Piso que brilla"),
     ("No meu tempo, dava pra se ver no chão da lanchonete. Limpa 4 sujeiras hoje que eu volto a frequentar.", "Back in my day you could see your face in a diner's floor. Clean up 4 messes and I'll be a regular again.", "En mis tiempos uno se veía en el piso de la lonchería. Limpia 4 suciedades y vuelvo a ser cliente."),
     ("Agora sim! Quase escorreguei de tanto brilho.", "That's more like it! It's so shiny I nearly slipped.", "¡Ahora sí! Casi me resbalo de tanto brillo.")),
    ("lanche_perfeito", "atender", L, 2, "gabi", dict(tipo="feito", chave="perfeitos", meta=3), p(80, 35),
     ("Nota dez da Gabi", "Gabi's perfect ten", "El diez de Gabi"),
     ("Estou escrevendo sobre os melhores lanches do bairro. Capricha em 3 lanches perfeitos e eu publico!", "I'm writing about the best burgers in the neighborhood. Nail 3 perfect ones and I'll publish it!", "Escribo sobre las mejores hamburguesas del barrio. ¡Haz 3 perfectas y lo publico!"),
     ("Matéria no ar: três perfeitos de três!", "Story's live: three out of three, perfect!", "Nota publicada: ¡tres de tres, perfectas!")),
    ("panfleto_combo", "pontos", L, 1, "lia", dict(tipo="pontos", meta=4, coisa="panfleto"), p(55, 25),
     ("Combo no poste", "Combo on every corner", "Combo en cada esquina"),
     ("Fiz uns panfletos do seu combo, ficaram lindos! Espalha por 4 pontos do bairro?", "I made flyers for your combo and they look great! Can you post them at 4 spots around the block?", "¡Hice unos volantes de tu combo y quedaron lindos! ¿Los pones en 4 puntos del barrio?"),
     ("Já tem gente perguntando onde fica a loja!", "People are already asking where your place is!", "¡Ya hay gente preguntando dónde queda tu local!")),
    # --- esportes
    ("bola_perdida", "achar", S, 1, "teco", dict(tipo="achar", coisa="bola"), p(60, 25, figurinha=True),
     ("Cadê a bola?", "Where's the ball?", "¿Dónde está la pelota?"),
     ("Dei um chutão e a bola sumiu atrás das casas. O jogo parou! Acha ela pra gente?", "I kicked it too hard and the ball vanished behind the houses. Game's on hold! Can you find it?", "Le pegué muy fuerte y la pelota desapareció detrás de las casas. ¡El partido se paró! ¿La buscas?"),
     ("Achou! Pode deixar que agora eu chuto fraquinho.", "You found it! I promise I'll kick softer now.", "¡La encontraste! Ahora le pego despacito.")),
    ("uniformes", "entrega", S, 1, "bruno", dict(tipo="entrega", para="rafa", coisa="uniformes"), p(60, 25),
     ("Uniforme em cima da hora", "Last-minute jerseys", "Uniformes a última hora"),
     ("O jogo já vai começar e os uniformes ainda estão comigo! Corre até a Rafa com essa caixa?", "The match is about to start and I still have the jerseys! Can you run this box over to Rafa?", "¡El partido ya empieza y los uniformes siguen conmigo! ¿Corres con esta caja hasta Rafa?"),
     ("Deu tempo! Entra em campo com a gente na próxima.", "Just in time! Play with us next time.", "¡Llegaste a tiempo! La próxima juegas con nosotros.")),
    ("escolinha", "vender", S, 1, "jorge", dict(tipo="vender", setor="futebol", meta=3), p(80, 30),
     ("Escolinha de futebol", "Soccer school", "Escuelita de fútbol"),
     ("Abri uma escolinha e mandei os pais aí na sua loja. Vende 3 coisas de futebol pra eles?", "I opened a soccer school and sent the parents to your store. Can you sell them 3 soccer items?", "Abrí una escuelita y mandé a los padres a tu tienda. ¿Les vendes 3 cosas de fútbol?"),
     ("A criançada chegou toda equipada. Golaço seu!", "The kids showed up fully geared. What a goal!", "Los niños llegaron bien equipados. ¡Golazo tuyo!")),
    ("corrida_bairro", "vender", S, 1, "mel", dict(tipo="vender", setor="corrida", meta=3), p(80, 30),
     ("Corrida do bairro", "Neighborhood run", "Carrera del barrio"),
     ("Domingo tem corrida de rua e metade da turma ainda corre de chinelo. Vende 3 coisas de corrida?", "There's a street run on Sunday and half the group still runs in flip-flops. Can you sell 3 running items?", "El domingo hay carrera y la mitad todavía corre en chanclas. ¿Vendes 3 cosas de correr?"),
     ("Ninguém mais vai largar de chinelo!", "No more flip-flops at the starting line!", "¡Ya nadie sale en chanclas!")),
    ("treino_agil", "ajudar", S, 1, "rafa", dict(tipo="ajudar", mini="setas"), p(50, 25),
     ("Treino de agilidade", "Agility drill", "Entrenamiento de agilidad"),
     ("Aposto que você não acompanha o meu treino de agilidade. Topa seguir os passos?", "I bet you can't keep up with my agility drill. Want to follow the steps?", "Apuesto a que no sigues mi rutina de agilidad. ¿Te animas a seguir los pasos?"),
     ("Olha só, tem perna boa! Vou te chamar pro time.", "Look at those legs! I'm calling you up to the team.", "¡Mira qué piernas! Te llamo para el equipo.")),
    ("rota_corrida", "pontos", S, 2, "dante", dict(tipo="pontos", meta=4, coisa="placa"), p(60, 25),
     ("Marcar o percurso", "Mark the route", "Marcar el recorrido"),
     ("A corrida precisa de placas no percurso. Passa em 4 pontos e deixa uma em cada?", "The race needs signs along the route. Can you stop at 4 spots and leave one at each?", "La carrera necesita señales. ¿Pasas por 4 puntos y dejas una en cada uno?"),
     ("Percurso pronto. Ninguém se perde mais!", "Route's ready. Nobody's getting lost!", "Recorrido listo. ¡Ya nadie se pierde!")),
    # --- tecnologia
    ("fone_salvador", "entrega", T, 1, "enzo", dict(tipo="entrega", para="dante", coisa="fone"), p(60, 25),
     ("O fone do DJ", "The DJ's headphones", "Los audífonos del DJ"),
     ("O Dante toca hoje e esqueceu o fone comigo. Corre lá antes da festa começar?", "Dante's playing tonight and left his headphones with me. Can you run them over before the party starts?", "Dante toca hoy y dejó sus audífonos conmigo. ¿Corres antes de que empiece la fiesta?"),
     ("Você salvou a festa! A primeira música é sua.", "You saved the party! The first song is for you.", "¡Salvaste la fiesta! La primera canción es para ti.")),
    ("senhas", "achar", T, 1, "elias", dict(tipo="achar", coisa="caderno"), p(60, 25, figurinha=True),
     ("O caderno de senhas", "The password notebook", "El cuaderno de claves"),
     ("Anotei todas as minhas senhas num caderno e perdi o caderno. Não ria! Me ajuda a achar?", "I wrote all my passwords in a notebook and lost the notebook. Don't laugh! Can you help me find it?", "Anoté todas mis claves en un cuaderno y lo perdí. ¡No te rías! ¿Me ayudas a buscarlo?"),
     ("Ufa! A primeira senha nova vai ser o nome da sua loja.", "Phew! My next password will be your store's name.", "¡Uf! Mi próxima clave será el nombre de tu tienda.")),
    ("noite_games", "vender", T, 1, "teco", dict(tipo="vender", setor="games", meta=2), p(80, 30),
     ("Noite de games", "Game night", "Noche de juegos"),
     ("Vai ter noite de games aqui em casa e chamei a rua toda. Vende 2 jogos pra essa turma?", "I'm hosting game night and invited the whole street. Can you sell the crew 2 games?", "Hago noche de juegos en casa e invité a toda la calle. ¿Les vendes 2 juegos?"),
     ("Melhor noite do ano! Só faltou dormir.", "Best night of the year! All we missed was sleep.", "¡La mejor noche del año! Solo faltó dormir.")),
    ("cabos_soltos", "vender", T, 1, "yara", dict(tipo="vender", setor="cabos", meta=3), p(65, 25),
     ("Cabo nunca é demais", "You can't have too many cables", "Nunca sobran cables"),
     ("Todo mundo no meu prédio vive pedindo carregador emprestado. Vende 3 coisas de cabos e me dá paz?", "Everyone in my building keeps borrowing my charger. Sell 3 cable items and give me some peace?", "En mi edificio todos me piden el cargador. ¿Vendes 3 cosas de cables y me das paz?"),
     ("Silêncio no corredor. Obrigada!", "Silence in the hallway. Thank you!", "Silencio en el pasillo. ¡Gracias!")),
    ("sinal_torre", "foto", T, 1, "dante", dict(tipo="foto", lugar="artdeco"), p(60, 25),
     ("Caçando sinal", "Signal hunting", "Cazando señal"),
     ("Dizem que o melhor sinal da cidade é perto do prédio redondo. Vai lá e tira uma foto pra provar?", "They say the best signal in town is by the round-cornered building. Go snap a photo to prove it?", "Dicen que la mejor señal de la ciudad está junto al edificio redondo. ¿Vas y sacas una foto?"),
     ("Foto carregou na hora. O sinal é bom mesmo!", "The photo uploaded instantly. Great signal indeed!", "La foto cargó al instante. ¡Qué buena señal!")),
    ("conserto_urgente", "servico", T, 1, "gabi", dict(tipo="servico", meta=2), p(90, 35),
     ("Mãos de quem conserta", "Fixer's hands", "Manos que arreglan"),
     ("Quero saber se sua bancada é boa mesmo. Faz 2 serviços e eu conto pra todo mundo!", "I want to know if your workbench is any good. Finish 2 jobs and I'll tell everyone!", "Quiero saber si tu taller es bueno. Haz 2 servicios ¡y se lo cuento a todos!"),
     ("Aprovado! Já indiquei pra três amigos.", "Approved! I've already told three friends.", "¡Aprobado! Ya te recomendé a tres amigos.")),
    # --- geek
    ("caixa_colecao", "entrega", G, 1, "nina", dict(tipo="entrega", para="elias", coisa="colecao"), p(60, 25),
     ("Cuidado, colecionável", "Handle with care", "Cuidado, coleccionable"),
     ("Vendi minha coleção pro professor, mas morro de medo de amassar a caixa. Leva pra mim? Sem correr! Quer dizer, corre!", "I sold my collection to the professor, but I'm terrified of denting the box. Will you take it? No running! I mean, run!", "Le vendí mi colección al profesor, pero me da miedo abollar la caja. ¿La llevas? ¡Sin correr! Digo, ¡corre!"),
     ("Caixa intacta! Você trata bem as raridades.", "Box in mint condition! You know how to treat a rarity.", "¡Caja intacta! Sabes tratar las rarezas.")),
    ("ficha_mestre", "achar", G, 1, "ze", dict(tipo="achar", coisa="caderno"), p(60, 25, figurinha=True),
     ("A ficha do mestre", "The game master's notes", "La hoja del máster"),
     ("A campanha é hoje e eu perdi o caderno com a história inteira. Sem ele o dragão ganha! Procura comigo?", "The campaign is tonight and I lost the notebook with the whole story. Without it the dragon wins! Help me look?", "La partida es hoy y perdí el cuaderno con toda la historia. ¡Sin él gana el dragón! ¿Lo buscas?"),
     ("Os heróis agradecem. O dragão, nem tanto.", "The heroes thank you. The dragon, not so much.", "Los héroes agradecen. El dragón, no tanto.")),
    ("clube_leitura", "vender", G, 1, "lia", dict(tipo="vender", setor="mangas", meta=3), p(75, 30),
     ("Clube de leitura", "Reading club", "Club de lectura"),
     ("Montei um clube de mangá e a turma está sem nada pra ler. Vende 3 pra gente começar?", "I started a manga club and the crew has nothing to read. Can you sell 3 so we can begin?", "Armé un club de manga y no tenemos nada que leer. ¿Vendes 3 para empezar?"),
     ("Já terminei o meu. Quando chega o próximo?", "I've already finished mine. When's the next one coming?", "Ya terminé el mío. ¿Cuándo llega el próximo?")),
    ("ensaio_palco", "ajudar", G, 1, "bia", dict(tipo="ajudar", mini="setas"), p(50, 25),
     ("Ensaio de palco", "Stage rehearsal", "Ensayo de escenario"),
     ("Minha apresentação de cosplay tem coreografia e meu par faltou. Ensaia comigo?", "My cosplay act has choreography and my partner didn't show. Rehearse with me?", "Mi show de cosplay tiene coreografía y mi pareja faltó. ¿Ensayas conmigo?"),
     ("Arrasou! Próxima convenção a gente sobe junto.", "You nailed it! We're going on stage together next time.", "¡Increíble! En la próxima convención subimos juntos.")),
    ("cartaz_torneio", "pontos", G, 1, "teco", dict(tipo="pontos", meta=4, coisa="cartaz"), p(55, 25),
     ("Torneio no sábado", "Tournament on Saturday", "Torneo el sábado"),
     ("Sábado tem torneio na sua loja e ninguém sabe! Cola 4 cartazes pelo bairro?", "There's a tournament at your store on Saturday and nobody knows! Put up 4 posters around the block?", "¡El sábado hay torneo en tu tienda y nadie sabe! ¿Pegas 4 carteles por el barrio?"),
     ("Já tem fila de inscrição. Fila!", "There's already a line to sign up. A line!", "Ya hay fila de inscripción. ¡Fila!")),
    # --- roupas
    ("vestido_festa", "entrega", R, 1, "cida", dict(tipo="entrega", para="yara", coisa="vestido"), p(60, 25),
     ("Vestido de última hora", "Last-minute dress", "Vestido de última hora"),
     ("O vestido da Yara ficou pronto agora e a festa já é daqui a pouco! Leva correndo pra ela?", "Yara's dress is finally ready and the party's about to start! Can you rush it over?", "¡El vestido de Yara recién está listo y la fiesta ya empieza! ¿Se lo llevas corriendo?"),
     ("Serviu certinho! Vou dançar por você também.", "It fits perfectly! I'll dance for you too.", "¡Me queda perfecto! Bailaré por ti también.")),
    ("foto_catalogo", "foto", R, 1, "mel", dict(tipo="foto", lugar="fonte"), p(60, 25),
     ("Foto pro catálogo", "Catalog photo", "Foto para el catálogo"),
     ("Seu catálogo merece um fundo bonito. Tira uma foto na fonte da rotatória?", "Your catalog deserves a pretty backdrop. Can you take a photo at the roundabout fountain?", "Tu catálogo merece un fondo bonito. ¿Sacas una foto en la fuente de la rotonda?"),
     ("Que foto! Vai pra capa.", "What a shot! That's the cover.", "¡Qué foto! Va a la portada.")),
    ("guarda_roupa_novo", "vender", R, 1, "jorge", dict(tipo="vender", setor="", meta=4), p(80, 30),
     ("Guarda-roupa novo", "New wardrobe", "Guardarropa nuevo"),
     ("O pessoal do escritório só usa a mesma camisa. Vende 4 peças e muda essa história?", "Everyone at the office wears the same shirt. Sell 4 pieces and change that?", "En la oficina todos usan la misma camisa. ¿Vendes 4 prendas y cambias la historia?"),
     ("Hoje ninguém combinou com ninguém. Que alívio!", "Today nobody matched anybody. What a relief!", "Hoy nadie combinó con nadie. ¡Qué alivio!")),
    ("camisetas_familia", "vender", R, 1, "cida", dict(tipo="vender", setor="camisetas", meta=3), p(80, 30),
     ("Foto de família", "Family photo", "Foto de familia"),
     ("Domingo a família tira foto junta e cada um quer ir de um jeito. Vende 3 camisetas pra turma?", "The family photo is on Sunday and everyone wants a different look. Can you sell 3 T-shirts to the crew?", "El domingo es la foto familiar y cada uno quiere ir a su manera. ¿Vendes 3 camisetas para el grupo?"),
     ("Saiu todo mundo sorrindo na foto. Até o cachorro!", "Everyone came out smiling in the photo. Even the dog!", "Todos salieron sonriendo en la foto. ¡Hasta el perro!")),
    ("passarela", "ajudar", R, 1, "bia", dict(tipo="ajudar", mini="setas"), p(50, 25),
     ("Ensaio de passarela", "Runway rehearsal", "Ensayo de pasarela"),
     ("Vou desfilar na praça e preciso de alguém pra marcar os passos. Vem comigo?", "I'm walking the runway at the square and need someone to mark the steps. Come with me?", "Voy a desfilar en la plaza y necesito a alguien que marque los pasos. ¿Vienes?"),
     ("Que pose no final! O desfile é seu.", "What a pose at the end! The show is yours.", "¡Qué pose final! El desfile es tuyo.")),
    ("ajuste_fino", "servico", R, 1, "seu_otavio", dict(tipo="servico", meta=2), p(90, 35),
     ("Na medida certa", "A perfect fit", "A la medida"),
     ("Roupa boa é roupa ajustada. Faz 2 serviços na bancada e eu trago o meu paletó.", "Good clothes are clothes that fit. Finish 2 jobs at the bench and I'll bring in my jacket.", "La buena ropa es la bien ajustada. Haz 2 servicios y te traigo mi saco."),
     ("Serviço de alfaiate! Meu paletó está em boas mãos.", "Tailor-grade work! My jacket is in good hands.", "¡Trabajo de sastre! Mi saco está en buenas manos.")),
    # --- cidade (qualquer negócio)
    ("gato", "achar", C, 1, "nina", dict(tipo="achar", coisa="gato"), p(50, 25, movel="arranjo_flores"),
     ("Cadê o Pastel?", "Where's Dumpling?", "¿Dónde está Pastel?"),
     ("Meu gatinho fugiu! Ele é laranja e se chama Pastel. Você viu ele por aí?", "My kitty ran away! He's orange and his name is Dumpling. Have you seen him?", "¡Se escapó mi gatito! Es naranja y se llama Pastel. ¿Lo viste por ahí?"),
     ("Pastel! Seu fujão! Obrigada, obrigada, obrigada!", "Dumpling! You little runaway! Thank you, thank you, thank you!", "¡Pastel! ¡Fugitivo! ¡Gracias, gracias, gracias!")),
    ("carteira", "achar", C, 1, "seu_otavio", dict(tipo="achar", coisa="carteira"), p(70, 25),
     ("Carteira perdida", "Lost wallet", "Billetera perdida"),
     ("Saí pra caminhar e minha carteira ficou pelo caminho. Meus olhos já não ajudam. Procura pra mim?", "I went for a walk and dropped my wallet along the way. My eyes aren't what they were. Can you look for it?", "Salí a caminar y se me cayó la billetera. Mis ojos ya no ayudan. ¿La buscas?"),
     ("Gente honesta ainda existe. Toma, um agrado!", "Honest people still exist. Here, a little something!", "Todavía hay gente honrada. ¡Toma, un regalito!")),
    ("pneu_murcho", "ajudar", C, 1, "teco", dict(tipo="ajudar", mini="bomba"), p(40, 20),
     ("Pneu murcho", "Flat tire", "Llanta desinflada"),
     ("O pneu da minha bicicleta murchou e eu não acerto a força da bomba. Me dá uma mão?", "My bike tire went flat and I can't get the pump right. Give me a hand?", "Se desinfló la llanta de mi bici y no le atino a la bomba. ¿Me ayudas?"),
     ("Cheinho! Aposto corrida com você até a esquina!", "Nice and full! Race you to the corner!", "¡Bien inflada! ¡Te corro hasta la esquina!")),
    ("festa_rua", "pontos", C, 1, "lia", dict(tipo="pontos", meta=4, coisa="cartaz"), p(50, 25),
     ("Festa de rua", "Street party", "Fiesta de la calle"),
     ("Vai ter festa na praça e falta avisar todo mundo! Cola 4 cartazes por aí?", "There's a party at the square and we need to spread the word! Can you put up 4 posters?", "¡Habrá fiesta en la plaza y falta avisar a todos! ¿Pegas 4 carteles?"),
     ("A praça vai lotar. Guarda uma dança!", "The square will be packed. Save me a dance!", "La plaza se va a llenar. ¡Guárdame un baile!")),
    ("remedio", "entrega", C, 1, "elias", dict(tipo="entrega", para="cida", coisa="remedio"), p(50, 25),
     ("Remédio da Dona Cida", "Dona Cida's medicine", "El remedio de Doña Cida"),
     ("A Dona Cida está gripada e não pode sair. Leva esse pacote da farmácia pra ela?", "Dona Cida has the flu and can't go out. Can you take her this package from the pharmacy?", "Doña Cida tiene gripe y no puede salir. ¿Le llevas este paquete de la farmacia?"),
     ("Que anjo! Quando eu sarar, faço um bolo pra você.", "What an angel! I'll bake you a cake when I'm better.", "¡Qué ángel! Cuando me cure te hago un pastel.")),
    ("foto_fonte", "foto", C, 1, "gabi", dict(tipo="foto", lugar="fonte"), p(40, 20),
     ("Cartão-postal: a fonte", "Postcard: the fountain", "Postal: la fuente"),
     ("Estou montando cartões-postais do bairro. Começa pela fonte: vai lá e tira uma foto bonita!", "I'm making neighborhood postcards. Start with the fountain: go take a pretty photo!", "Estoy haciendo postales del barrio. Empieza por la fuente: ¡saca una foto bonita!"),
     ("Dá até pra ouvir a água!", "You can almost hear the water!", "¡Casi se oye el agua!")),
    ("foto_parque", "foto", C, 2, "gabi", dict(tipo="foto", lugar="parquinho"), p(70, 30),
     ("Cartão-postal: o parque", "Postcard: the park", "Postal: el parque"),
     ("Falta o parque nos meus cartões-postais. O balanço fica lindo na foto. Vai de moto que é um pulo!", "My postcards need the park. The swings look lovely in photos. Take the bike, it's a quick ride!", "Falta el parque en mis postales. Los columpios salen lindos. ¡Ve en moto, es un salto!"),
     ("Bateu saudade de ser criança.", "Now I miss being a kid.", "Me dieron ganas de ser niña otra vez.")),
    ("foto_praia", "foto", C, 2, "ze", dict(tipo="foto", lugar="quiosque"), p(80, 35, figurinha=True),
     ("Cartão-postal: a praia", "Postcard: the beach", "Postal: la playa"),
     ("Um velho lobo do mar com saudade da praia! Traz uma foto do quiosque da orla pra mim?", "An old sea dog missing the beach! Will you bring me a photo of the beach kiosk?", "¡Un viejo lobo de mar extraña la playa! ¿Me traes una foto del quiosco?"),
     ("Senti até o cheiro do sal. Obrigado, marujo!", "I can smell the salt. Thank you, sailor!", "Hasta sentí el olor a sal. ¡Gracias, marinero!")),
    ("foto_estadio", "foto", C, 3, "bruno", dict(tipo="foto", lugar="estadio"), p(110, 40),
     ("Cartão-postal: o estádio", "Postcard: the stadium", "Postal: el estadio"),
     ("Nunca entrei no estádio, mas quero ele na parede do quarto. Tira uma foto pra mim?", "I've never been inside the stadium, but I want it on my bedroom wall. Take a photo for me?", "Nunca entré al estadio, pero lo quiero en mi pared. ¿Me sacas una foto?"),
     ("Moldura já! Um dia eu jogo lá.", "Framing it right now! I'll play there one day.", "¡Al marco ya! Un día juego ahí.")),
    ("ronda", "pontos", C, 2, "cabo_nunes", dict(tipo="pontos", meta=5, coisa="ronda"), p(75, 35),
     ("Ronda do bairro", "Neighborhood patrol", "Ronda del barrio"),
     ("Meu parceiro faltou e a ronda não pode parar. Passa em 5 pontos do bairro pra ver se está tudo em paz?", "My partner's out and the patrol can't stop. Can you check 5 spots around the neighborhood?", "Mi compañero faltó y la ronda no puede parar. ¿Pasas por 5 puntos del barrio?"),
     ("Tudo em ordem. Você leva jeito pra farda!", "All clear. You'd look good in a uniform!", "Todo en orden. ¡Tienes madera de policía!")),
]

DESAFIOS = [  # id, ramos, contador, filtro, meta por nível [1, 5, 10], prêmio, chance
    ("atender", C, "atender", {}, [6, 12, 18], p(30, 15)),
    ("bem_feito", C, "atender", dict(nota=4), [4, 8, 14], p(40, 20)),
    ("limpar", C, "limpeza", {}, [3, 4, 5], p(25, 10)),
    ("faturar", C, "receber", {}, [150, 400, 900], p(40, 15)),
    ("missao", C, "missao", {}, [1, 1, 2], p(40, 20)),
    ("figurinha", C, "figurinha", {}, [1, 1, 1], p(35, 15)),
    ("perfeitos", L, "feito", dict(id="perfeitos"), [1, 3, 5], p(40, 20)),
    ("louca", L, "feito", dict(id="louca_lavada"), [3, 5, 8], p(30, 15)),
    ("vender", ["varejo"], "vender", {}, [5, 9, 14], p(40, 15)),
    ("setor", ["varejo"], "vender", dict(setor="*"), [2, 3, 4], p(45, 20)),
    ("servico", ["varejo"], "servico", {}, [1, 2, 3], p(45, 20)),
]
SEMANAIS = [
    ("sem_atender", C, "atender", {}, [35, 70, 110], p(200, 80)),
    ("sem_bem", C, "atender", dict(nota=4), [25, 50, 80], p(220, 90)),
    ("sem_missoes", C, "missao", {}, [4, 5, 6], p(250, 100)),
    ("sem_faturar", C, "receber", {}, [900, 2500, 6000], p(220, 80)),
]

EVENTOS = {  # segundos, meta por nível [1, 5, 10], prêmio
    "excursao": dict(tempo=100, meta=[3, 4, 5], premio=p(70, 35), icone="evento_excursao"),
    "influenciador": dict(tempo=90, meta=[100, 100, 100], premio=p(60, 40), icone="evento_influenciador"),
    "queda_luz": dict(tempo=60, meta=[1, 1, 1], premio=p(50, 30), icone="evento_queda_luz"),
    "moedas": dict(tempo=40, meta=[12, 14, 16], premio=p(25, 20), icone="evento_moedas", moeda=[2, 3, 5]),
    "cachorro": dict(tempo=60, meta=[3, 3, 3], premio=p(45, 30), icone="evento_cachorro"),
    "feira": dict(tempo=80, meta=[1, 1, 1], premio=p(0, 25), icone="evento_feira", desconto=0.5),
    "relampago": dict(tempo=75, meta=[4, 5, 6], premio=p(60, 35), icone="evento_relampago"),
    "desafio_rua": dict(tempo=75, meta=[1, 1, 1], premio=p(60, 35), icone="evento_desafio"),
}

ALBUM = [  # página: figurinhas e prêmio
    dict(id="bairro", itens=["fonte", "farmacia", "shopping", "quadra", "mercado"], premio=p(120, 40, movel="quadro_paisagem")),
    dict(id="mundo", itens=["holandesa", "arabe", "bavara", "japonesa", "indiana"], premio=p(200, 60, movel="lanterna_pendente")),
    dict(id="praia", itens=["quiosque", "salva_vidas", "volei", "torre", "artdeco"], premio=p(250, 60, movel="aquario")),
    dict(id="postal", itens=["parquinho", "igreja", "estadio", "motel", "portaria"], premio=p(300, 80, movel="fonte_salao")),
]
FIG = {  # figurinha: nome e pista
    "fonte": (("Fonte da rotatória", "Roundabout fountain", "Fuente de la rotonda"), ("No meio da rotatória, perto da água.", "In the middle of the roundabout, by the water.", "En medio de la rotonda, cerca del agua.")),
    "farmacia": (("Farmácia da esquina", "Corner pharmacy", "Farmacia de la esquina"), ("Atrás da farmácia, pertinho da sua primeira loja.", "Behind the pharmacy, right by your first store.", "Detrás de la farmacia, cerca de tu primera tienda.")),
    "shopping": (("Shopping", "Shopping mall", "Centro comercial"), ("Nos fundos do shopping.", "Out back at the mall.", "En la parte de atrás del centro comercial.")),
    "quadra": (("Quadra do bairro", "Neighborhood court", "Cancha del barrio"), ("Do lado da quadra azul, no meio do quarteirão.", "Beside the blue court, inside the block.", "Al lado de la cancha azul, dentro de la manzana.")),
    "mercado": (("Supermercado", "Supermarket", "Supermercado"), ("Do lado do supermercado.", "Beside the supermarket.", "Al lado del supermercado.")),
    "holandesa": (("Casa holandesa", "Dutch house", "Casa holandesa"), ("No quintal da casa vermelha de telhado curvo.", "In the yard of the red house with the curvy roof.", "En el patio de la casa roja de techo curvo.")),
    "arabe": (("Casa árabe", "Arabian house", "Casa árabe"), ("Perto do sobrado branco e azul.", "Near the white and blue townhouse.", "Cerca de la casa blanca y azul.")),
    "bavara": (("Casa bávara", "Bavarian house", "Casa bávara"), ("Atrás da casa com flores na sacada.", "Behind the house with flowers on the balcony.", "Detrás de la casa con flores en el balcón.")),
    "japonesa": (("Casa japonesa", "Japanese house", "Casa japonesa"), ("No bairro oriental, perto da casa de telhado azul.", "In the eastern quarter, by the blue-roofed house.", "En el barrio oriental, cerca de la casa de techo azul.")),
    "indiana": (("Casa indiana", "Indian house", "Casa india"), ("No bairro oriental, perto do casarão de varanda.", "In the eastern quarter, by the big house with a veranda.", "En el barrio oriental, cerca del caserón con balcón.")),
    "quiosque": (("Quiosque da orla", "Beach kiosk", "Quiosco de la playa"), ("No calçadão, perto do quiosque redondo.", "On the boardwalk, by the round kiosk.", "En el paseo, cerca del quiosco redondo.")),
    "salva_vidas": (("Posto de salva-vidas", "Lifeguard tower", "Puesto de salvavidas"), ("Na areia, embaixo do posto.", "On the sand, right by the tower.", "En la arena, junto al puesto.")),
    "volei": (("Quadra de vôlei", "Volleyball court", "Cancha de vóley"), ("Na areia, do lado da rede de vôlei.", "On the sand, beside the volleyball net.", "En la arena, al lado de la red.")),
    "torre": (("Torre da orla", "Seafront tower", "Torre de la costanera"), ("No pé da torre de vidro perto da praia.", "At the foot of the glass tower near the beach.", "Al pie de la torre de vidrio cerca de la playa.")),
    "artdeco": (("Prédio redondo", "Round building", "Edificio redondo"), ("Atrás do prédio branco de canto redondo.", "Behind the white building with the round corner.", "Detrás del edificio blanco de esquina redonda.")),
    "parquinho": (("Parquinho", "Playground", "Parque infantil"), ("Do lado do balanço, no parque.", "By the swings, in the park.", "Al lado de los columpios, en el parque.")),
    "igreja": (("Igreja das torres", "Twin-tower church", "Iglesia de las torres"), ("Perto da igreja de cúpulas azuis.", "Near the church with blue domes.", "Cerca de la iglesia de cúpulas azules.")),
    "estadio": (("Estádio", "Stadium", "Estadio"), ("Do lado de fora do estádio.", "Just outside the stadium.", "Afuera del estadio.")),
    "motel": (("Kitnet, doce kitnet", "Home sweet studio", "Hogar, dulce hogar"), ("Atrás do prédio onde você mora.", "Behind the building where you live.", "Detrás del edificio donde vives.")),
    "portaria": (("Portaria do condomínio", "Gated community entrance", "Entrada del condominio"), ("Perto da guarita azul do condomínio.", "Near the blue gatehouse.", "Cerca de la garita azul del condominio.")),
}

T_ = {  # o resto dos textos: chave -> (pt, en, es)
    "titulo": ("Missões", "Missions", "Misiones"), "aba_missoes": ("Missões", "Missions", "Misiones"), "aba_hoje": ("Hoje", "Today", "Hoy"), "aba_album": ("Álbum", "Album", "Álbum"),
    "tecla": ("[J] Missões", "[J] Missions", "[J] Misiones"),
    "aceitar": ("Aceitar", "Accept", "Aceptar"), "agora_nao": ("Agora não", "Not now", "Ahora no"), "beleza": ("Valeu!", "Thanks!", "¡Gracias!"),
    "conversar": ("Conversar com {nome}", "Talk to {nome}", "Hablar con {nome}"), "entregar_pra": ("Entregar pra {nome}", "Deliver to {nome}", "Entregar a {nome}"),
    "devolver_pra": ("Devolver pra {nome}", "Return to {nome}", "Devolver a {nome}"), "pegar": ("Pegar {coisa}", "Pick up {coisa}", "Recoger {coisa}"), "tirar_foto": ("Tirar foto", "Take photo", "Sacar foto"),
    "desca_moto": ("!Desça da moto pra conversar", "!Get off the bike to talk", "!Bájate de la moto para hablar"),
    "cheio": ("Você já está com 3 missões. Termine uma primeiro!", "You already have 3 missions. Finish one first!", "Ya tienes 3 misiones. ¡Termina una primero!"),
    "ativas": ("Suas missões", "Your missions", "Tus misiones"), "disponiveis": ("Alguém precisa de você", "Someone needs you", "Alguien te necesita"),
    "nenhuma_ativa": ("Nenhuma missão com você agora. Procure quem está com o pino em cima da cabeça!", "No missions right now. Look for someone with a pin over their head!", "Ninguna misión ahora. ¡Busca a quien tenga un pin sobre la cabeza!"),
    "nenhuma_disp": ("Ninguém precisa de ajuda por aqui agora. Amanhã tem mais!", "Nobody needs help around here right now. More tomorrow!", "Nadie necesita ayuda por aquí ahora. ¡Mañana hay más!"),
    "sem_rua": ("Primeiro termine o tutorial. Depois a cidade é sua!", "Finish the tutorial first. Then the city is yours!", "Primero termina el tutorial. ¡Luego la ciudad es tuya!"),
    "seguir": ("Seguir", "Track", "Seguir"), "seguindo": ("Seguindo", "Tracking", "Siguiendo"), "desistir": ("Desistir", "Give up", "Abandonar"), "ir_ate": ("Mostrar o caminho", "Show the way", "Mostrar el camino"),
    "a_metros": ("a {m} m", "{m} m away", "a {m} m"), "na_loja": ("Na sua loja", "At your store", "En tu tienda"), "em_unidade": ("Em outra loja sua", "At another store of yours", "En otra tienda tuya"),
    "nova": ("Missão aceita: {nome}", "Mission accepted: {nome}", "Misión aceptada: {nome}"), "feita": ("Missão cumprida: {nome}! {premio}", "Mission complete: {nome}! {premio}", "¡Misión cumplida: {nome}! {premio}"),
    "vinheta": ("Missão cumprida!", "Mission complete!", "¡Misión cumplida!"),
    "tempo_acabou": ("Não deu tempo, mas tudo bem! Quem pediu volta outro dia.", "Out of time, but that's okay! They'll be back another day.", "No alcanzó el tiempo, ¡pero no pasa nada! Volverá otro día."),
    "tempo": ("Você tem {s} segundos", "You have {s} seconds", "Tienes {s} segundos"),
    "premio_dinheiro": ("R$ {v}", "R$ {v}", "R$ {v}"), "premio_xp": ("{v} XP", "{v} XP", "{v} XP"), "premio_figurinha": ("1 figurinha", "1 sticker", "1 figurita"),
    "primeira": ("Tem gente na rua precisando de você! Procure o pino colorido.", "People outside need you! Look for the colored pin.", "¡Hay gente en la calle que te necesita! Busca el pin de color."),
    "obj_entrega": ("Leve {coisa} até {nome}", "Take {coisa} to {nome}", "Lleva {coisa} a {nome}"), "obj_achar": ("Procure {coisa} por aqui", "Look for {coisa} around here", "Busca {coisa} por aquí"),
    "obj_voltar": ("Leve {coisa} de volta pra {nome}", "Bring {coisa} back to {nome}", "Lleva {coisa} de vuelta a {nome}"), "obj_foto": ("Tire uma foto: {lugar}", "Take a photo: {lugar}", "Saca una foto: {lugar}"),
    "obj_atender": ("Clientes atendidos com nota {nota} ou mais: {n}/{m}", "Customers served with a {nota}+ rating: {n}/{m}", "Clientes atendidos con nota {nota} o más: {n}/{m}"),
    "obj_vender": ("Venda {setor}: {n}/{m}", "Sell {setor}: {n}/{m}", "Vende {setor}: {n}/{m}"), "obj_vender_tudo": ("Venda produtos: {n}/{m}", "Sell products: {n}/{m}", "Vende productos: {n}/{m}"),
    "obj_feito_perfeitos": ("Lanches perfeitos: {n}/{m}", "Perfect burgers: {n}/{m}", "Hamburguesas perfectas: {n}/{m}"), "obj_limpeza": ("Limpe sujeiras: {n}/{m}", "Clean up messes: {n}/{m}", "Limpia suciedades: {n}/{m}"),
    "obj_servico": ("Serviços na bancada: {n}/{m}", "Workbench jobs: {n}/{m}", "Servicios en el taller: {n}/{m}"), "obj_ajudar": ("Fale com {nome}", "Talk to {nome}", "Habla con {nome}"),
    "obj_pontos_panfleto": ("Deixe panfletos: {n}/{m}", "Drop off flyers: {n}/{m}", "Deja volantes: {n}/{m}"), "obj_pontos_placa": ("Deixe placas: {n}/{m}", "Place signs: {n}/{m}", "Deja señales: {n}/{m}"),
    "obj_pontos_cartaz": ("Cole cartazes: {n}/{m}", "Put up posters: {n}/{m}", "Pega carteles: {n}/{m}"), "obj_pontos_ronda": ("Passe nos pontos: {n}/{m}", "Check the spots: {n}/{m}", "Pasa por los puntos: {n}/{m}"),
    "coisa_marmita": ("a marmita", "the lunch box", "la vianda"), "coisa_uniformes": ("os uniformes", "the jerseys", "los uniformes"), "coisa_fone": ("o fone", "the headphones", "los audífonos"),
    "coisa_colecao": ("a coleção", "the collection", "la colección"), "coisa_vestido": ("o vestido", "the dress", "el vestido"), "coisa_remedio": ("o remédio", "the medicine", "el remedio"),
    "coisa_caderno": ("o caderno", "the notebook", "el cuaderno"), "coisa_bola": ("a bola", "the ball", "la pelota"), "coisa_gato": ("o gatinho", "the kitty", "el gatito"), "coisa_carteira": ("a carteira", "the wallet", "la billetera"),
    "achou": ("Achou! Agora leve de volta.", "Found it! Now take it back.", "¡Lo encontraste! Ahora llévalo de vuelta."), "ponto_ok": ("Mais um! {n}/{m}", "One more! {n}/{m}", "¡Uno más! {n}/{m}"),
    "foto_legenda": ("Ficou linda!", "Beautiful shot!", "¡Quedó linda!"),
    "hoje_diarios": ("Desafios de hoje", "Today's challenges", "Desafíos de hoy"), "hoje_semanal": ("Desafio da semana", "Weekly challenge", "Desafío de la semana"),
    "hoje_faltam": ("Vale por mais {n} dias", "{n} days left", "Quedan {n} días"), "hoje_ultimo": ("Último dia!", "Last day!", "¡Último día!"), "hoje_evento": ("Acontecendo agora", "Happening now", "Pasando ahora"),
    "desafio_feito": ("Desafio cumprido: {nome}! {premio}", "Challenge complete: {nome}! {premio}", "¡Desafío cumplido: {nome}! {premio}"),
    "des_atender": ("Atenda {m} clientes", "Serve {m} customers", "Atiende a {m} clientes"), "des_bem_feito": ("{m} clientes com nota 4 ou mais", "{m} customers with a 4+ rating", "{m} clientes con nota 4 o más"),
    "des_limpar": ("Limpe {m} sujeiras", "Clean up {m} messes", "Limpia {m} suciedades"), "des_faturar": ("Fature R$ {m} em vendas", "Make R$ {m} in sales", "Factura R$ {m} en ventas"),
    "des_missao": ("Cumpra {m} missão da cidade", "Complete {m} city mission", "Cumple {m} misión de la ciudad"), "des_missao_n": ("Cumpra {m} missões da cidade", "Complete {m} city missions", "Cumple {m} misiones de la ciudad"),
    "des_figurinha": ("Ache uma figurinha da cidade", "Find a city sticker", "Encuentra una figurita de la ciudad"), "des_perfeitos": ("Lanches perfeitos: {m}", "Perfect burgers: {m}", "Hamburguesas perfectas: {m}"),
    "des_louca": ("Lave a louça {m} vezes", "Wash {m} dishes", "Lava {m} platos"), "des_vender": ("Venda {m} produtos", "Sell {m} products", "Vende {m} productos"),
    "des_setor": ("Venda {m} de {setor}", "Sell {m} from {setor}", "Vende {m} de {setor}"), "des_servico": ("Serviços na bancada: {m}", "Workbench jobs: {m}", "Servicios en el taller: {m}"),
    "des_sem_atender": ("Atenda {m} clientes", "Serve {m} customers", "Atiende a {m} clientes"), "des_sem_bem": ("{m} clientes com nota 4 ou mais", "{m} customers with a 4+ rating", "{m} clientes con nota 4 o más"),
    "des_sem_missoes": ("Cumpra {m} missões da cidade", "Complete {m} city missions", "Cumple {m} misiones de la ciudad"), "des_sem_faturar": ("Fature R$ {m} em vendas", "Make R$ {m} in sales", "Factura R$ {m} en ventas"),
    "album_conta": ("{n} de {m} figurinhas", "{n} of {m} stickers", "{n} de {m} figuritas"), "album_dica": ("Toque numa figurinha que falta pra ver a pista.", "Tap a missing sticker to see its hint.", "Toca una figurita que falta para ver la pista."),
    "album_ganhou": ("Figurinha nova: {nome}!", "New sticker: {nome}!", "¡Figurita nueva: {nome}!"), "album_pagina_ok": ("Página completa: {nome}! {premio}", "Page complete: {nome}! {premio}", "¡Página completa: {nome}! {premio}"),
    "album_premio": ("Prêmio: {premio}", "Prize: {premio}", "Premio: {premio}"), "album_completa": ("Completa!", "Complete!", "¡Completa!"), "album_perto": ("Tem uma figurinha escondida por aqui!", "There's a sticker hidden around here!", "¡Hay una figurita escondida por aquí!"),
    "pag_bairro": ("Nosso bairro", "Our neighborhood", "Nuestro barrio"), "pag_mundo": ("Casas do mundo", "Houses of the world", "Casas del mundo"), "pag_praia": ("Vista pro mar", "Sea view", "Vista al mar"), "pag_postal": ("Cartões-postais", "Postcards", "Postales"),
    # minigames
    "mini_setas": ("Repita os passos na ordem!", "Repeat the steps in order!", "¡Repite los pasos en orden!"), "mini_setas_dica": ("Setas do teclado ou toque nos botões", "Arrow keys or tap the buttons", "Flechas del teclado o toca los botones"),
    "mini_bomba": ("Segure pra encher e solte na faixa verde!", "Hold to pump and release in the green band!", "¡Mantén para inflar y suelta en la franja verde!"), "mini_bomba_botao": ("Segure", "Hold", "Mantén"),
    "mini_chaves": ("Ligue as chaves na ordem que piscou!", "Flip the switches in the order they blinked!", "¡Enciende las llaves en el orden que parpadearon!"),
    "mini_rodada": ("Rodada {n} de {m}", "Round {n} of {m}", "Ronda {n} de {m}"), "mini_boa": ("Isso!", "Yes!", "¡Eso!"), "mini_quase": ("Quase! De novo.", "Almost! Again.", "¡Casi! Otra vez."), "mini_olhe": ("Olhe bem...", "Watch closely...", "Mira bien..."),
    "mini_venceu": ("Mandou bem!", "Nicely done!", "¡Muy bien!"), "mini_perdeu": ("Não foi dessa vez. Quer tentar de novo?", "Not this time. Want to try again?", "No fue esta vez. ¿Otra vez?"), "mini_de_novo": ("Tentar de novo", "Try again", "Intentar de nuevo"), "mini_sair": ("Deixar pra depois", "Maybe later", "Dejarlo para después"),
    # eventos
    "ev_venceu": ("{nome}: deu certo! {premio}", "{nome}: you did it! {premio}", "{nome}: ¡lo lograste! {premio}"), "ev_fim": ("{nome}: acabou por hoje.", "{nome}: that's it for today.", "{nome}: terminó por hoy."),
    "ev_excursao": ("Excursão da escola", "School trip", "Excursión escolar"), "ev_excursao_chega": ("Chegou uma excursão! Atenda a turma antes que o ônibus vá embora.", "A school trip is here! Serve the group before the bus leaves.", "¡Llegó una excursión! Atiende al grupo antes de que se vaya el autobús."), "ev_excursao_obj": ("Atenda a turma: {n}/{m}", "Serve the group: {n}/{m}", "Atiende al grupo: {n}/{m}"),
    "ev_influenciador": ("Câmera ligada", "Camera rolling", "Cámara encendida"), "ev_influenciador_chega": ("Tem alguém gravando na sua loja! Atenda bem, deixe tudo limpo e faça uma pose.", "Someone's filming at your store! Serve well, keep it clean and strike a pose.", "¡Alguien graba en tu tienda! Atiende bien, mantén todo limpio y haz una pose."), "ev_influenciador_obj": ("Curtidas: {n}/{m}", "Likes: {n}/{m}", "Me gusta: {n}/{m}"),
    "ev_influenciador_pose": ("Fazer uma pose", "Strike a pose", "Hacer una pose"), "ev_influenciador_calma": ("!Gravando...", "!Recording...", "!Grabando..."),
    "ev_queda_luz": ("Caiu a luz", "Power's out", "Se fue la luz"), "ev_queda_luz_chega": ("Caiu a luz! Corra até a caixa de disjuntores.", "The power's out! Run to the breaker box.", "¡Se fue la luz! Corre a la caja de interruptores."), "ev_queda_luz_obj": ("Religue a luz na caixa", "Reset the breaker box", "Restablece la luz en la caja"),
    "ev_queda_luz_acao": ("Abrir a caixa de luz", "Open the breaker box", "Abrir la caja de luz"), "ev_queda_luz_volta": ("A luz voltou sozinha.", "The power came back on its own.", "La luz volvió sola."),
    "ev_moedas": ("Chuva de moedas", "Coin shower", "Lluvia de monedas"), "ev_moedas_chega": ("O cofrinho estourou! Passe por cima das moedas pra pegar.", "The piggy bank burst! Walk over the coins to grab them.", "¡Se rompió la alcancía! Pasa sobre las monedas para tomarlas."), "ev_moedas_obj": ("Pegue as moedas: {n}/{m}", "Grab the coins: {n}/{m}", "Toma las monedas: {n}/{m}"),
    "ev_cachorro": ("Visita de quatro patas", "Four-legged visitor", "Visita de cuatro patas"), "ev_cachorro_chega": ("Um cachorro entrou na loja! Alcance ele pra fazer carinho.", "A dog ran into the store! Catch up and pet him.", "¡Entró un perro a la tienda! Alcánzalo para acariciarlo."), "ev_cachorro_obj": ("Faça carinho: {n}/{m}", "Pet the dog: {n}/{m}", "Acarícialo: {n}/{m}"), "ev_cachorro_acao": ("Fazer carinho", "Pet the dog", "Acariciar"),
    "ev_feira": ("Feira na calçada", "Sidewalk market", "Feria en la acera"), "ev_feira_chega": ("Montaram uma feira na sua calçada! Tudo pela metade do preço, por pouco tempo.", "There's a market on your sidewalk! Everything half price, for a short time.", "¡Hay una feria en tu acera! Todo a mitad de precio, por poco tiempo."), "ev_feira_obj": ("Aproveite uma oferta na calçada", "Grab a deal on the sidewalk", "Aprovecha una oferta en la acera"),
    "ev_feira_acao": ("Ver as ofertas", "See the deals", "Ver las ofertas"), "ev_feira_comprar": ("Comprar por R$ {v}", "Buy for R$ {v}", "Comprar por R$ {v}"), "ev_feira_levou": ("Já é seu", "Yours", "Ya es tuyo"), "ev_feira_un": ("{n} unidades", "{n} units", "{n} unidades"), "ev_feira_antes": ("Antes: R$ {v}", "Was: R$ {v}", "Antes: R$ {v}"),
    "ev_relampago": ("Promoção relâmpago", "Flash sale", "Oferta relámpago"), "ev_relampago_chega": ("Promoção relâmpago! A rua inteira ficou sabendo: atenda o máximo que der.", "Flash sale! The whole street heard about it: serve as many as you can.", "¡Oferta relámpago! Se enteró toda la calle: atiende a todos los que puedas."), "ev_relampago_obj": ("Atenda antes do fim: {n}/{m}", "Serve before time's up: {n}/{m}", "Atiende antes del final: {n}/{m}"),
    "ev_desafio_rua": ("Desafio na porta", "Doorstep challenge", "Reto en la puerta"), "ev_desafio_rua_chega": ("Tem gente na porta querendo te desafiar! Vai lá.", "Someone at the door wants to challenge you! Go for it.", "¡Alguien en la puerta quiere retarte! Ve."), "ev_desafio_rua_obj": ("Aceite o desafio na porta", "Take the challenge at the door", "Acepta el reto en la puerta"), "ev_desafio_rua_acao": ("Aceitar o desafio", "Take the challenge", "Aceptar el reto"),
    # Mod Menu
    "lab_missao": ("Começar missão", "Start mission", "Empezar misión"), "lab_completar": ("Completar a missão atual", "Complete current mission", "Completar la misión actual"), "lab_evento": ("Disparar evento", "Trigger event", "Disparar evento"),
    "lab_marcador": ("Ir até o marcador", "Go to marker", "Ir al marcador"), "lab_figurinha": ("Ganhar figurinha", "Get a sticker", "Ganar figurita"), "lab_ir_figurinha": ("Ir até uma figurinha", "Go to a sticker", "Ir a una figurita"), "lab_desafios": ("Cumprir os desafios de hoje", "Complete today's challenges", "Cumplir los desafíos de hoy"), "lab_novas": ("Trocar quem está na rua", "Refresh street missions", "Cambiar quién está en la calle"),
    "lab_sem_missao": ("Nenhuma missão ativa.", "No active mission.", "Ninguna misión activa."),
}


def main():
    ids = [m[0] for m in MISSOES]
    assert len(ids) == len(set(ids))
    dados = {
        "_doc": "Gerado por fontes_dados/mundo.py (mude lá). Ver src/mundo/missoes.gd.",
        "numeros": {"ativas_max": 3, "ofertas_max": 4, "ofertas_cidade": 2, "repete_dias": 3, "perto": [14, 45, 70], "entrega": [45, 110], "achar": [18, 60], "pontos": [16, 80],
                    "folga_entrega": 1.9, "evento_dia": 2, "evento_chance": 0.7, "evento_janela": [0.12, 0.62]},
        "gente": {k: {"nome": v[0], "modelo": v[1]} for k, v in GENTE.items()},
        "missoes": {i: {"cat": c, "ramos": r, "nivel": n, "quem": q, "obj": o, "premio": pr} for i, c, r, n, q, o, pr, *_ in MISSOES},
        "desafios": {i: {"ramos": r, "conta": c, "filtro": f, "meta": m, "premio": pr} for i, r, c, f, m, pr in DESAFIOS},
        "semanais": {i: {"ramos": r, "conta": c, "filtro": f, "meta": m, "premio": pr} for i, r, c, f, m, pr in SEMANAIS},
        "eventos": EVENTOS, "album": ALBUM,
    }
    (DATA / "missoes.json").write_text(json.dumps(dados, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    for k, lingua in enumerate(("ptbr", "en", "es")):
        t = {}
        for i, *_, titulo, pede, fim in MISSOES:
            t[f"mv_{i}"], t[f"mv_{i}_pede"], t[f"mv_{i}_fim"] = titulo[k], pede[k], fim[k]
        for i, (nome, pista) in FIG.items():
            t[f"mv_fig_{i}"], t[f"mv_fig_{i}_pista"] = nome[k], pista[k]
        for i, v in T_.items():
            t["mv_" + i] = v[k]
        (DATA / f"textos/mundo_{lingua}.json").write_text(json.dumps(t, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(len(MISSOES), "missões;", {r: sum(m[2] == [r] for m in MISSOES) for r in ("lanchonete", "esportes", "tecnologia", "geek", "roupas", "todos")}, len(t), "textos")


if __name__ == "__main__":
    main()
