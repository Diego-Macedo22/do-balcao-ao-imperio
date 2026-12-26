#!/usr/bin/env python3
"""Textos da loja de tecnologia nos três idiomas: escreve data/textos/tecnologia_{ptbr,en,es}.json. (pt, en, es)"""
import json
import os

from tecnologia import RAIZ, FORNECEDORES, PERFIS, SETORES, T

X = {}


def bloco(prefixo, texto):
    for l in texto.strip().split("\n"):
        chave, *tres = [c.strip() for c in l.split("|")]
        assert len(tres) == 3, l
        assert prefixo + chave not in X, l
        X[prefixo + chave] = tres


bloco("", """
ramo_tecnologia | Loja de tecnologia | Tech store | Tienda de tecnología
ramo_tecnologia_desc | Celular, videogame, computador e um monte de cabo. Muita vitrine acesa, jogo de disco e peça pra quem gosta de montar. O prédio já vem com a primeira leva de mercadoria. | Phones, consoles, computers and a whole lot of cables. Glowing displays, games on disc and parts for people who love to build. The building comes with its first load of stock. | Celulares, consolas, computadoras y un montón de cables. Vitrinas encendidas, juegos en disco y piezas para quien ama armar. El local viene con la primera carga de mercadería.
unidade_filial_tecnologia | Tecnologia {bairro} | Tech {bairro} | Tecnología {bairro}
letreiro_tecnologia | IMPÉRIO TECH | EMPIRE TECH | IMPERIO TECH
reforma_tecnologia | Futurista | Futuristic | Futurista
lab_ramo_tecnologia | Atender, montar, consertar e testar jogos | Serve, build, repair and test games | Atender, armar, reparar y probar juegos
porte_tec_bairro | Lojinha de bairro | Corner tech shop | Tiendita de barrio
porte_tec_avenida | Loja de avenida | Avenue tech store | Tienda de avenida
porte_tec_mega | Mega Tech | Mega Tech | Mega Tech
porte_tec_bairro_desc | Celular, acessório, jogo e um canto pra assistência técnica. Boa pra começar no ramo. | Phones, accessories, games and a corner for repairs. A good way into the trade. | Celulares, accesorios, juegos y un rincón para el servicio técnico. Buena para empezar en el rubro.
porte_tec_avenida_desc | Mais mesas com tela ligada, parede de monitores e espaço pra computador e notebook. | More demo tables, a wall of monitors and room for computers and laptops. | Más mesas con pantallas encendidas, pared de monitores y espacio para computadoras y portátiles.
porte_tec_mega_desc | Dois andares, palco de computador gamer, fliperama e caixa expresso. Precisa de equipe. | Two floors, a gaming PC stage, an arcade machine and self-checkout. It needs a team. | Dos pisos, tarima de PC gamer, máquina arcade y caja rápida. Necesita equipo.
carga_dica_tecnologia_1 | a avó não sabe o nome do jogo, mas sabe contar a história. Pergunte. | grandma doesn't know the game's name, but she can tell you the story. Ask. | la abuela no sabe el nombre del juego, pero sí sabe contarlo. Pregúntale.
carga_dica_tecnologia_2 | cartucho não funcionou? Limpe o contato antes de culpar o console. | cartridge not working? Clean the contacts before blaming the console. | ¿el cartucho no funciona? Limpia el contacto antes de culpar a la consola.
carga_dica_tecnologia_3 | quem leva o celular quase sempre esquece a capinha. Deixe uma por perto. | phone buyers almost always forget the case. Keep one close by. | quien se lleva el celular casi siempre olvida la funda. Deja una cerca.
""")

bloco("setor_", """
celulares | Celulares | Phones | Celulares
cabos | Capas e cabos | Cases and cables | Fundas y cables
perifericos | Periféricos | Peripherals | Periféricos
games | Jogos | Games | Juegos
consoles | Consoles | Consoles | Consolas
portateis | Notebooks | Laptops | Portátiles
computadores | Computadores | Computers | Computadoras
monitores | Monitores e TV | Monitors and TV | Monitores y TV
componentes | Componentes | Components | Componentes
placas | Placas de vídeo | Graphics cards | Placas de video
""")
bloco("vcat_", """
aparelhos | Aparelhos | Devices | Aparatos
pecas_pc | Peças | Parts | Piezas
perifericos | Periféricos | Peripherals | Periféricos
games | Jogos | Games | Juegos
""")
bloco("vtag_", """
bateria | Bateria que dura | Long battery life | Batería que dura
camera | Câmera boa | Great camera | Buena cámara
rapido | Rápido | Fast | Rápido
tela_bonita | Tela bonita | Gorgeous screen | Pantalla hermosa
facil | Fácil de usar | Easy to use | Fácil de usar
sem_fio | Sem fio | Wireless | Inalámbrico
som_bom | Som bom | Great sound | Buen sonido
das_antigas | Das antigas | Old school | De los de antes
historia | História boa | Great story | Buena historia
engracado | Engraçado | Funny | Divertido
pra_galera | Bom em grupo | Fun with friends | Para jugar en grupo
dificil | Difícil de verdade | Really hard | Difícil de verdad
assustador | Dá medo | Scary | Da miedo
relaxante | Relaxante | Relaxing | Relajante
edicao_rara | Edição rara | Rare edition | Edición rara
economico | Gasta pouco | Saves energy | Gasta poco
silencioso | Silencioso | Quiet | Silencioso
""")
bloco("vtipo_", """
pc_gamer | Computador gamer | Gaming PC | PC gamer
pc_escritorio | Computador de escritório | Office PC | PC de oficina
gabinete_vazio | Gabinete | PC case | Gabinete
cadeira_gamer | Cadeira gamer | Gaming chair | Silla gamer
pc_tudo_junto | Computador tudo em um | All-in-one PC | PC todo en uno
notebook | Notebook | Laptop | Portátil
notebook_gamer | Notebook gamer | Gaming laptop | Portátil gamer
tablet | Tablet | Tablet | Tableta
tablet_infantil | Tablet infantil | Kids tablet | Tableta infantil
monitor_basico | Monitor | Monitor | Monitor
monitor_gamer | Monitor gamer | Gaming monitor | Monitor gamer
monitor_curvo | Monitor curvo | Curved monitor | Monitor curvo
tv_smart | TV esperta | Smart TV | TV inteligente
celular_basico | Celular simples | Basic phone | Celular sencillo
celular_top | Celular de ponta | High-end phone | Celular de gama alta
celular_dobravel | Celular que dobra | Folding phone | Celular plegable
celular_tijolo | Celular de botão | Button phone | Celular con teclas
relogio_smart | Relógio esperto | Smartwatch | Reloj inteligente
console_moderno | Console | Console | Consola
console_fliper | Console clássico | Classic console | Consola clásica
console_portatil | Console de bolso | Pocket console | Consola de bolsillo
mini_pc | Mini computador | Mini PC | Mini PC
roteador | Roteador | Router | Router
processador | Processador | Processor | Procesador
placa_video | Placa de vídeo | Graphics card | Placa de video
placa_video_tripla | Placa de vídeo de três ventoinhas | Triple-fan graphics card | Placa de video de tres ventiladores
placa_mae | Placa-mãe | Motherboard | Placa madre
fonte_pc | Fonte de energia | Power supply | Fuente de poder
cooler_torre | Cooler de torre | Tower cooler | Disipador de torre
placa_captura | Placa de captura | Capture card | Capturadora
water_cooler | Cooler a água | Water cooler | Refrigeración líquida
memoria_ram | Memória RAM | RAM | Memoria RAM
ssd | SSD | SSD | SSD
pasta_termica | Pasta térmica | Thermal paste | Pasta térmica
teclado_mecanico | Teclado mecânico | Mechanical keyboard | Teclado mecánico
kit_teclado_mouse | Kit teclado e mouse | Keyboard and mouse set | Kit de teclado y mouse
caixa_som | Caixinha de som | Speakers | Parlantes
luz_anel | Luz de anel | Ring light | Aro de luz
mouse_gamer | Mouse gamer | Gaming mouse | Mouse gamer
webcam | Webcam | Webcam | Cámara web
headset | Headset | Headset | Auriculares con micrófono
microfone | Microfone de mesa | Desk microphone | Micrófono de mesa
mousepad | Mousepad | Mouse pad | Alfombrilla
controle | Controle | Controller | Control
controle_fliper | Controle clássico | Classic controller | Control clásico
volante_corrida | Volante de corrida | Racing wheel | Volante de carreras
jogo_aventura | Jogo de aventura | Adventure game | Juego de aventura
jogo_corrida | Jogo de corrida | Racing game | Juego de carreras
jogo_esporte | Jogo de esporte | Sports game | Juego de deportes
jogo_terror | Jogo de terror | Horror game | Juego de terror
jogo_fofo | Jogo fofinho | Cozy game | Juego tierno
jogo_luta | Jogo de luta | Fighting game | Juego de pelea
cartucho | Cartucho | Cartridge | Cartucho
jogo_colecionador | Edição de colecionador | Collector's edition | Edición de colección
capinha | Capinha | Phone case | Funda
pelicula | Película | Screen protector | Protector de pantalla
cabo_usb | Cabo | Cable | Cable
carregador | Carregador | Charger | Cargador
fone_bluetooth | Fone sem fio | Wireless earbuds | Audífonos inalámbricos
pen_drive | Pen drive | Flash drive | Memoria USB
bateria_portatil | Bateria portátil | Power bank | Batería portátil
mochila_notebook | Mochila de notebook | Laptop backpack | Mochila para portátil
""")
bloco("vdesc_", """
pc_gamer | Roda tudo no máximo e ainda ilumina o quarto inteiro. | Runs everything on max and lights up the whole bedroom. | Corre todo al máximo y de paso ilumina todo el cuarto.
pc_escritorio | Planilha, e-mail e uma paciência escondida quando o chefe sai. | Spreadsheets, email and a sneaky card game when the boss leaves. | Planillas, correo y un solitario a escondidas cuando sale el jefe.
gabinete_vazio | Lateral de vidro: agora você vai ter que arrumar os cabos. | A glass side panel: now you really have to tidy those cables. | Lateral de vidrio: ahora sí vas a tener que ordenar los cables.
cadeira_gamer | Não melhora a pontaria, mas a coluna agradece. | It won't fix your aim, but your back will thank you. | No mejora la puntería, pero la espalda lo agradece.
pc_tudo_junto | O computador mora atrás da tela. Um cabo só e mesa limpa. | The computer lives behind the screen. One cable, tidy desk. | La computadora vive detrás de la pantalla. Un solo cable y mesa limpia.
notebook | Leva a aula, o trabalho e a série na mesma mochila. | Classes, work and your favorite show, all in one backpack. | Clases, trabajo y series en la misma mochila.
notebook_gamer | Portátil, desde que você treine as costas. | Portable, as long as you don't skip back day. | Portátil, siempre que entrenes la espalda.
tablet | Pra desenhar, ler e ver receita com a mão suja de farinha. | For drawing, reading and recipes with flour on your hands. | Para dibujar, leer y ver recetas con las manos llenas de harina.
tablet_infantil | Capa gordinha que aguenta queda, suco e irmão mais novo. | A chunky case that survives drops, juice and little brothers. | Funda gordita que aguanta caídas, jugo y hermanos menores.
monitor_basico | Uma janela a mais pra trabalhar, ou pra fingir que trabalha. | One more window for working, or for looking busy. | Una ventana más para trabajar, o para fingir que trabajas.
monitor_gamer | Imagem tão lisa que a desculpa do atraso acabou. | So smooth you can't blame the lag anymore. | Tan fluido que ya no puedes culpar al retraso.
monitor_curvo | A tela abraça você de volta depois de um dia longo. | A screen that hugs you back after a long day. | Una pantalla que te abraza después de un día largo.
tv_smart | Cinema na sala, com pausa pra ir buscar pipoca. | A living-room cinema, with a pause button for popcorn. | Cine en la sala, con pausa para ir por palomitas.
celular_basico | Liga, manda mensagem, tira foto do gato. Precisa mais? | Calls, texts, takes cat pictures. What else do you need? | Llama, manda mensajes, le saca fotos al gato. ¿Qué más quieres?
celular_top | Tanta câmera atrás que parece que está olhando pra você. | So many cameras on the back it feels like it's watching you. | Tantas cámaras atrás que parece que te está mirando.
celular_dobravel | Fecha igual marmita. Dá vontade de abrir e fechar o dia todo. | Snaps shut like a lunchbox. You'll be flipping it all day. | Se cierra como una lonchera. Dan ganas de abrirlo todo el día.
celular_tijolo | A bateria dura uma semana e o chão é que sai machucado da queda. | A week of battery, and it's the floor that gets hurt when it falls. | La batería dura una semana y, si se cae, el que sufre es el piso.
relogio_smart | Conta passo, mostra mensagem e avisa que você está sentado demais. | Counts steps, shows texts and tells you to get off the couch. | Cuenta pasos, muestra mensajes y te avisa que llevas mucho sentado.
console_moderno | O mais pedido da loja. Só mais uma partida e já vou dormir. | Our most wanted. Just one more match, then bed. | El más pedido de la tienda. Una partida más y a dormir.
console_fliper | Assopra o cartucho, encaixa e volta pra infância. | Blow on the cartridge, click it in and be a kid again. | Sopla el cartucho, encájalo y vuelve a la infancia.
console_portatil | Fila do banco, ônibus, almoço de família: tudo vira fase. | Bank lines, bus rides, family lunches: everything's a level. | Fila del banco, bus, almuerzo familiar: todo se vuelve nivel.
mini_pc | Cabe na lancheira e some atrás do monitor. | Fits in a lunchbox and hides behind the monitor. | Cabe en una lonchera y desaparece detrás del monitor.
roteador | Quanto mais antena, menos briga em casa. | The more antennas, the fewer fights at home. | Cuantas más antenas, menos peleas en casa.
processador | O cérebro da máquina. Pequeno, caro e cheio de perninha. | The brain of the machine. Tiny, pricey and full of pins. | El cerebro de la máquina. Pequeño, caro y lleno de patitas.
placa_video | Deixa a água do jogo mais bonita que a da praia. | Makes game water look better than the beach. | Hace que el agua del juego se vea mejor que la playa.
placa_video_tripla | Três ventoinhas, muito quadro por segundo. Confira se cabe. | Three fans, endless frames. Check that it actually fits. | Tres ventiladores y muchísimos cuadros. Revisa que quepa.
placa_mae | Onde todo mundo se encaixa. Mãe é mãe. | The place where everyone fits in. Moms are like that. | Donde todos encajan. Madre hay una sola.
fonte_pc | Ninguém repara nela, até o dia em que falta. | Nobody notices it until the day it's gone. | Nadie la nota hasta el día en que falla.
cooler_torre | Um prédio de alumínio pra manter a cabeça fria. | An aluminum tower for keeping a cool head. | Un edificio de aluminio para mantener la cabeza fría.
placa_captura | Grava a jogada histórica. E o tombo também. | Records your greatest play. And your worst fall. | Graba la jugada histórica. Y la caída también.
water_cooler | Água dentro do computador, só que do jeito certo. | Water inside your computer, but the right way. | Agua dentro de la computadora, pero de la manera correcta.
memoria_ram | Pra abrir mais uma aba. Só mais uma. | So you can open one more tab. Just one more. | Para abrir una pestaña más. Solo una más.
ssd | O computador liga antes de o café ficar pronto. | Your PC boots before the coffee is ready. | La computadora enciende antes de que salga el café.
pasta_termica | Um grão de arroz basta. Não é pra passar no pão. | A grain of rice is enough. Do not spread on toast. | Un grano de arroz alcanza. No es para untar en el pan.
teclado_mecanico | Clec, clec, clec. A casa inteira sabe que você está digitando. | Clack, clack, clack. The whole house knows you're typing. | Clac, clac, clac. Toda la casa sabe que estás escribiendo.
kit_teclado_mouse | A dupla do escritório, sem fio pra enroscar no café. | The office duo, with no cord to knock over your coffee. | La dupla de la oficina, sin cable que tire el café.
caixa_som | Pequena, mas o vizinho já conhece. | Small, but the neighbors already know it well. | Pequeños, pero el vecino ya los conoce.
luz_anel | Rosto iluminado e bolinha brilhante no olho, igual artista. | Glowing face and a sparkle in your eyes, like a star. | Cara iluminada y brillito en los ojos, como una estrella.
mouse_gamer | Leve que só ele. O dedo cansa antes. | Light as a feather. Your finger gives up first. | Livianito. El dedo se cansa primero.
webcam | Pra aparecer na reunião de camisa social e pijama embaixo. | For meetings in a nice shirt with pajamas below. | Para la reunión con camisa arriba y pijama abajo.
headset | Ouve o passo do inimigo e não ouve a louça chamando. | Hear every enemy step and none of the dishes calling. | Escuchas los pasos del enemigo y no los platos por lavar.
microfone | Voz de rádio, mesmo gravando dentro do armário. | A radio voice, even if you record inside a closet. | Voz de radio, aunque grabes dentro del armario.
mousepad | Tapete voador pro mouse e porta-farelo nas horas vagas. | A magic carpet for your mouse, part-time crumb catcher. | Alfombra mágica para el mouse y junta migas en sus ratos libres.
controle | O segundo controle: porque irmão também quer jogar. | The second controller, because siblings want a turn too. | El segundo control: porque los hermanos también juegan.
controle_fliper | Um direcional, dois botões e muita discussão. | One d-pad, two buttons and plenty of arguments. | Una cruceta, dos botones y muchas discusiones.
volante_corrida | Prende na mesa e transforma a sala em pista. | Clamp it to the table and turn the den into a track. | Se engancha a la mesa y convierte la sala en pista.
jogo_aventura | Era pra jogar meia hora. Já amanheceu. | It was going to be half an hour. The sun is up. | Iba a ser media hora. Ya amaneció.
jogo_corrida | Freio é opcional e atalho é obrigação. | Brakes are optional, shortcuts are a must. | El freno es opcional y el atajo, obligatorio.
jogo_esporte | Pra ser craque sem levantar do sofá. | Be a star player without leaving the couch. | Para ser crack sin levantarte del sofá.
jogo_terror | Jogue de luz acesa. Ninguém vai contar. | Play with the lights on. We won't tell. | Juega con la luz prendida. Nadie va a contarlo.
jogo_fofo | Aqui o maior problema é escolher a cor da cortina. | The biggest problem here is picking curtain colors. | Aquí el mayor problema es elegir el color de la cortina.
jogo_luta | Amizade testada em três assaltos. | Friendship, tested over three rounds. | Una amistad puesta a prueba en tres asaltos.
cartucho | Não carregou? Tira, assopra e reza. | Won't load? Take it out, blow and hope. | ¿No carga? Sácalo, sopla y cruza los dedos.
jogo_colecionador | Vem com boneco, mapa e a promessa de nunca abrir a caixa. | Comes with a figure, a map and a vow to never open the box. | Trae figura, mapa y la promesa de nunca abrir la caja.
capinha | Celular sem capinha é coragem. Com capinha é juízo. | No case is brave. A case is wise. | Sin funda es valentía. Con funda es sensatez.
pelicula | Melhor trincar ela do que a tela. | Better this cracks than your screen. | Mejor que se rompa esto y no la pantalla.
cabo_usb | Você já tem três em casa. Nenhum funciona. | You have three at home. None of them work. | Ya tienes tres en casa. Ninguno funciona.
carregador | Some de casa sozinho. Leve dois. | They vanish on their own. Take two. | Desaparece solo de la casa. Lleva dos.
fone_bluetooth | Sem fio pra enroscar, com dois pra perder. | No cord to tangle, two buds to lose. | Sin cable que se enrede, con dos para perder.
pen_drive | Guarda o trabalho da escola e o susto de não achar o arquivo. | Holds your homework and the panic of losing it. | Guarda la tarea y el susto de no encontrar el archivo.
bateria_portatil | Pra quando o celular pede socorro no meio da rua. | For when your phone cries for help in the street. | Para cuando el celular pide auxilio en plena calle.
mochila_notebook | Acolchoada por dentro, cheia de bolso por fora. | Padded on the inside, pockets everywhere else. | Acolchada por dentro y llena de bolsillos por fuera.
""")
bloco("vperfil_", """
gamer | Gamer | Gamer | Gamer
dica_gamer | Conhece cada número da caixa. Quer desempenho e paga por isso, mas não fique enrolando. | Knows every number on the box. Wants performance and pays for it, so don't stall. | Conoce cada número de la caja. Quiere rendimiento y lo paga, pero no des vueltas.
estudante | Estudante | Student | Estudiante
dica_estudante | A verba é curta e a prova é amanhã. Coisa boa e barata ganha o dia. | Tight budget and an exam tomorrow. Good and cheap wins the day. | Poco presupuesto y examen mañana. Lo bueno y barato gana.
streamer | Streamer | Streamer | Streamer
dica_streamer | Tem que ficar bonito na câmera. Leva vários itens e não chora preço. | It has to look good on camera. Buys several things and rarely haggles. | Tiene que verse bien en cámara. Lleva varias cosas y no regatea.
vovo | Avó atrás de presente | Gift-hunting grandparent | Abuela en busca de regalo
dica_vovo | “É pro meu neto, aquele do bonequinho.” Precisa de ajuda e tem toda a paciência do mundo. | “It's for my grandkid, the one with the little guy.” Needs help and has all the patience in the world. | “Es para mi nieto, el del muñequito.” Necesita ayuda y tiene toda la paciencia del mundo.
tecnico | Técnico(a) | Technician | Técnico(a)
dica_tecnico | Sabe exatamente a peça que quer, compara o preço e dispensa conversa. | Knows exactly which part they need, compares prices and skips the chat. | Sabe exactamente qué pieza quiere, compara precios y no necesita charla.
cacador_cartucho | Caçador(a) de relíquias | Relic hunter | Cazador(a) de reliquias
dica_cacador_cartucho | Procura cartucho antigo e edição rara. Quando acha, o preço vira detalhe. | Hunts for old cartridges and rare editions. When they find one, price is a detail. | Busca cartuchos viejos y ediciones raras. Cuando encuentra una, el precio es un detalle.
home_office | Trabalha em casa | Works from home | Trabaja en casa
dica_home_office | Quer uma mesa que não doa nas costas nem trave na reunião. | Wants a setup that won't hurt their back or freeze mid-meeting. | Quiere un escritorio que no duela en la espalda ni se trabe en la reunión.
tela_quebrada | Derrubou o celular | Dropped their phone | Se le cayó el celular
dica_tela_quebrada | Está com pressa e um pouco triste. Ofereça um aparelho novo e uma capinha, por favor. | In a hurry and a little sad. Offer a new phone, and a case, please. | Tiene prisa y algo de tristeza. Ofrécele uno nuevo y una funda, por favor.
""")
bloco("forn_desc_", """
tomada_central | O distribuidor de todo dia: quase todas as marcas, entrega amanhã e sem pedido mínimo. | The everyday distributor: almost every brand, next-day delivery and no minimum order. | El distribuidor de todos los días: casi todas las marcas, entrega mañana y sin pedido mínimo.
ja_chegou | Faltou agora? A moto chega hoje mesmo, só que cobra pela pressa. | Out of stock right now? The bike gets there today, for a price. | ¿Faltó ahora? La moto llega hoy mismo, pero cobra por la prisa.
bau_fliper | Console, controle e jogo, do novo ao que tem cheiro de locadora. | Consoles, controllers and games, from brand new to video-store vintage. | Consolas, controles y juegos, desde lo nuevo hasta lo que huele a videoclub.
atacadao_bits | O menor preço, frete grátis e pedido grande. Chega em dois dias. | The lowest prices, free shipping and big orders only. Takes two days. | El menor precio, envío gratis y pedidos grandes. Llega en dos días.
solda_forte | Peça de computador com quem entende. Aceita uma boa conversa. | Computer parts from people who know them. Open to a good chat. | Piezas de computadora con gente que sabe. Acepta una buena charla.
cargueiro_lunar | Aparelho caro com desconto, pra quem pode esperar três dias. | Pricey devices at a discount, if you can wait three days. | Aparatos caros con descuento, para quien puede esperar tres días.
""")
MOVEIS = """
mesa_demonstracao | Bancada de demonstração | Demo table | Mesa de demostración
parede_telas | Parede de telas | Screen wall | Pared de pantallas
mostrador_celulares | Vitrine de celulares | Phone display case | Vitrina de celulares
painel_acessorios | Painel de acessórios | Accessory wall | Panel de accesorios
estante_jogos | Estante de jogos | Game shelf | Estante de juegos
prateleira_caixas | Prateleira de caixas | Box shelf | Estante de cajas
totem_console | Totem de console | Console kiosk | Tótem de consola
balcao_tecnologia | Balcão da loja | Shop counter | Mostrador
mesa_gamer | Mesa gamer de teste | Gaming test desk | Mesa gamer de prueba
fliperama | Fliperama | Arcade machine | Máquina arcade
robo_lata | Robô de lata | Tin robot | Robot de lata
poster_jogo | Pôster de jogo | Game poster | Póster de juego
neon_raio | Neon de raio | Lightning neon sign | Neón de rayo
tapete_pixel | Tapete de pixels | Pixel rug | Alfombra de píxeles
"""
bloco("obj_", MOVEIS)
bloco("peca_", MOVEIS + "letreiro_tecnologia | Letreiro da loja | Shop sign | Letrero de la tienda")
# as peças da bancada (assets/modelos/oficina, data/servicos/pecas_tecnologia.json)
bloco("peca_", """
pc_gabinete | Gabinete | Case | Gabinete
pc_placa_mae | Placa-mãe | Motherboard | Placa madre
pc_processador | Processador | Processor | Procesador
pc_cooler | Cooler | Cooler | Disipador
pc_memoria | Memória | Memory | Memoria
pc_placa_video | Placa de vídeo | Graphics card | Placa de video
pc_ssd | SSD | SSD | SSD
pc_fonte | Fonte | Power supply | Fuente
pc_tampa | Tampa | Side panel | Tapa
console_base | Carcaça do console | Console shell | Carcasa de la consola
console_tampa | Tampa | Cover | Tapa
console_placa | Placa | Board | Placa
console_leitor | Leitor de disco | Disc drive | Lector de disco
console_ventoinha | Ventoinha | Fan | Ventilador
console_fonte | Fonte | Power supply | Fuente
celular_base | Carcaça do celular | Phone body | Carcasa del celular
celular_tela | Tela | Screen | Pantalla
celular_bateria | Bateria | Battery | Batería
celular_placa | Placa | Board | Placa
celular_camera | Câmera | Camera | Cámara
notebook_base | Carcaça do notebook | Laptop body | Carcasa del portátil
notebook_teclado | Teclado | Keyboard | Teclado
notebook_bateria | Bateria | Battery | Batería
notebook_memoria | Memória | Memory | Memoria
notebook_ventoinha | Ventoinha | Fan | Ventilador
disco_jogo | Disco | Disc | Disco
caixa_jogo_aberta | Caixa do jogo | Game case | Caja del juego
manual_jogo | Manual | Manual | Manual
tv_teste | TV de tubo | Tube TV | TV de tubo
console_retro | Fliper 64K | Fliper 64K | Fliper 64K
controle_retro | Controle do Fliper | Fliper controller | Control del Fliper
multimetro | Multímetro | Multimeter | Multímetro
chave_fenda | Chave de fenda | Screwdriver | Destornillador
""")

for pre, ids in (("vtipo_", T), ("vdesc_", T), ("setor_", SETORES), ("forn_desc_", FORNECEDORES), ("vperfil_", [p for p in PERFIS if p != "familia"])):
    for i in ids:
        assert pre + i in X, pre + i

if __name__ == "__main__":
    for n, i in enumerate(("ptbr", "en", "es")):
        with open(os.path.join(RAIZ, "data", "textos", "tecnologia_%s.json" % i), "w", encoding="utf-8") as f:
            f.write("{\n" + ",\n".join("  %s: %s" % (json.dumps(k), json.dumps(v[n], ensure_ascii=False)) for k, v in X.items()) + "\n}\n")
    print(len(X), "textos")
