#!/usr/bin/env python3
"""As ESTAÇÕES de serviço das lojas de prateleira: o móvel, o que ele destrava, os pedidos e os textos. Um lugar só.

    python3 fontes_dados/estacoes.py            (dados, textos)
    python3 fontes_dados/estacoes.py modelos    (também os .glb; depois: godot --headless --import)

Escreve data/estacoes.json (móveis e níveis), data/servicos/escolhas.json, data/servicos/eventos.json, data/textos/estacoes_<idioma>.json e
acrescenta os serviços em data/servicos/<ramo>.json (os que já existiam ficam como estão).

Estação nova = uma linha em E, os serviços dela em S e, se quiser, um desenho em `modelos()`. O motor é src/oficina/ (BancadaServico lê
quem é pelo móvel; Servicos.lista só oferece o que tem estação montada). O tampo de todas fica a 0,765 m: é onde o minijogo acontece.
"""
import json
import sys
from pathlib import Path

import niveis

RAIZ = Path(__file__).resolve().parent.parent
T = {}


def t(chave, pt, en, es):
    assert chave not in T, chave
    T[chave] = (pt, en, es)


# --- Os móveis: id: (ramos, nível na própria loja, preço, tamanho, charme, (nome pt, en, es), extra) ---------------------------------
E = {
    "est_diagnostico": (["tecnologia"], 2, 460, [1.7, 1.45, 0.85], 4, ("Estação de diagnóstico", "Diagnostics station", "Estación de diagnóstico"), {}),
    "est_limpeza": (["tecnologia"], 2, 380, [1.6, 1.35, 0.85], 2, ("Estação de limpeza", "Cleaning station", "Estación de limpieza"), {"restaura": True}),
    "est_montagem": (["tecnologia"], 3, 680, [1.9, 1.5, 0.85], 6, ("Bancada de montagem", "PC building bench", "Mesa de montaje"), {}),
    "est_celular": (["tecnologia"], 4, 820, [1.6, 1.4, 0.85], 4, ("Microbancada de celulares", "Phone micro-bench", "Microtaller de celulares"), {}),
    "est_testes": (["tecnologia"], 6, 980, [1.8, 1.5, 0.85], 8, ("Computador de testes", "Test computer", "Computadora de pruebas"), {}),
    "est_estampa": (["esportes", "roupas", "geek"], 2, 540, [1.6, 1.4, 0.85], 3, ("Prensa de estampas", "Heat press", "Prensa de estampados"), {}),
    "est_bike": (["esportes"], 4, 720, [1.8, 1.7, 0.85], 6, ("Oficina de bicicletas", "Bike workshop", "Taller de bicicletas"), {}),
    "est_pisada": (["esportes"], 5, 890, [1.7, 1.5, 0.85], 6, ("Laboratório da pisada", "Stride lab", "Laboratorio de pisada"), {}),
    "est_ajustes": (["esportes"], 3, 430, [1.7, 1.4, 0.85], 3, ("Bancada de ajustes", "Gear tuning bench", "Mesa de ajustes"), {}),
    "est_costura": (["roupas", "geek"], 2, 520, [1.6, 1.3, 0.85], 5, ("Máquina de costura", "Sewing machine", "Máquina de coser"), {}),
    "est_dobra": (["roupas"], 3, 360, [1.8, 1.3, 0.85], 4, ("Mesa de dobrar", "Folding table", "Mesa de doblar"), {}),
    "est_looks": (["roupas"], 4, 760, [1.7, 1.9, 0.85], 12, ("Camarim de looks", "Style dressing room", "Camerino de looks"), {}),
    "est_cosplay": (["geek"], 3, 640, [1.8, 1.95, 0.85], 13, ("Provador de cosplay", "Cosplay fitting room", "Probador de cosplay"), {}),
    "est_pintura": (["geek"], 2, 440, [1.6, 1.4, 0.85], 6, ("Mesa de pintura", "Painting table", "Mesa de pintura"), {}),
    "est_cartas": (["geek"], 3, 480, [1.7, 1.35, 0.85], 6, ("Mesa de avaliação", "Card grading table", "Mesa de evaluación"), {}),
    "est_palco": (["tecnologia", "esportes", "roupas", "geek"], 3, 390, [1.8, 1.75, 0.85], 14, ("Palco da vitrine", "Display stage", "Escenario de vitrina"), {"lugares": []}),
    "est_campeonato": (["geek"], 5, 940, [1.9, 1.6, 0.85], 14, ("Arena de campeonato", "Tournament arena", "Arena de campeonato"), {}),
}

# --- Os serviços: ramo -> id: (dados, (nome), (descrição), (fala) ou None, (item do usado) ou None) ------------------------------------
PC, CEL, NOTE = {"conjunto": "pc"}, {"conjunto": "celular", "largura": 0.2}, {"conjunto": "notebook"}
S = {r: {} for r in ("tecnologia", "esportes", "roupas", "geek")}


def sv(ramo, id_, estacao, quem, precisa, paga, passos, nome, desc, fala=None, usado=None, **k):
    d = {"estacao": estacao, "quem": quem, "precisa": precisa}
    d["vale" if quem == "usado" else "paga"] = paga
    d.update(k)
    d["passos"] = passos
    S[ramo][id_] = d
    if "sv_" + id_ in T:  # o mesmo serviço em dois ramos
        return
    t("sv_" + id_, *nome)
    t("sv_%s_desc" % id_, *desc)
    if fala:
        t("sv_%s_fala" % id_, *fala)
    if usado:
        t("sv_%s_item" % id_, *usado)


# Tecnologia
sv("tecnologia", "pc_lento", "est_diagnostico", "cliente", 1, 58, [["equilibrio", {"txt": "bench", "segundos": 9}], ["defeito", {"conjunto": "pc", "defeito": "$peca"}], ["pecas", {"conjunto": "pc", "modo": "trocar", "so": ["$peca"], "sem": ["pc_tampa"]}]],
   ("Computador lento", "Slow computer", "Computadora lenta"), ("Teste de carga, medição e troca da peça culpada.", "Stress test, measure, replace the guilty part.", "Prueba de carga, medición y cambio de la pieza culpable."),
   ("Eu clico e vou fazer um café. Dá tempo de coar.", "I click and go make coffee. There's time to grind it.", "Hago clic y me voy a hacer café. Da tiempo a molerlo."),
   item=PC, sorteia={"peca": ["pc_memoria", "pc_ssd", "pc_cooler"]})
sv("tecnologia", "sem_imagem", "est_diagnostico", "cliente", 0, 44, [["cabos", {"n": 4}], ["equilibrio", {"txt": "bench", "segundos": 7}]],
   ("Ligar tudo no lugar", "Plug it all in", "Conectar todo"), ("Cada cabo na entrada dele e um teste rápido.", "Each cable in its port, then a quick test.", "Cada cable en su entrada y una prueba rápida."),
   ("Mudei de casa e sobrou cabo. Sobrar é normal?", "I moved house and there are cables left over. Is that normal?", "Me mudé y sobraron cables. ¿Es normal?"), item=PC)
sv("tecnologia", "recuperar_fotos", "est_diagnostico", "cliente", 4, 92, [["cabos", {"n": 3}], ["memoria", {"pares": 5, "cor": "#2F6FD6"}]],
   ("Recuperar arquivos", "Recover files", "Recuperar archivos"), ("Ligue o disco e junte os pedaços iguais dos arquivos.", "Plug in the drive and match the file fragments.", "Conecta el disco y junta los pedazos iguales de los archivos."),
   ("As fotos da minha avó sumiram. Ela está calma. Eu não.", "Grandma's photos are gone. She's calm. I'm not.", "Las fotos de mi abuela desaparecieron. Ella está tranquila. Yo no."), item={"modelo": "pc_ssd", "largura": 0.2})
sv("tecnologia", "faxina_notebook", "est_limpeza", "cliente", 0, 42, [["pecas", {"conjunto": "notebook", "modo": "tirar", "so": ["notebook_teclado"]}], ["esfregar", {"conjunto": "notebook", "sem": ["notebook_teclado"], "inteiro": True, "n": 7, "ferramenta": "escova", "cor": "#8A8378"}], ["pecas", {"conjunto": "notebook", "so": ["notebook_teclado"]}]],
   ("Faxina no notebook", "Laptop deep clean", "Limpieza de notebook"), ("Abre, escova a poeira de dentro e fecha.", "Open, brush out the dust, close.", "Abre, cepilla el polvo de adentro y cierra."),
   ("Caiu biscoito no teclado. Em 2019.", "I dropped a cookie in the keyboard. In 2019.", "Se cayó una galleta en el teclado. En 2019."), item=NOTE)
sv("tecnologia", "pasta_termica", "est_limpeza", "cliente", 3, 66, [["parafusos", {"conjunto": "pc", "modo": "tirar", "n": 4}], ["pecas", {"conjunto": "pc", "modo": "tirar", "so": ["pc_cooler"], "sem": ["pc_tampa"]}], ["ponto", {"n": 1, "ferramenta": "pistola", "conjunto": "pc", "sem": ["pc_tampa", "pc_cooler"], "txt": "pasta"}], ["pecas", {"conjunto": "pc", "so": ["pc_cooler"], "sem": ["pc_tampa"]}]],
   ("Trocar pasta térmica", "Replace thermal paste", "Cambiar pasta térmica"), ("Tira o cooler, põe a gota certa e encaixa de volta.", "Remove the cooler, apply the right drop, refit.", "Quita el cooler, pon la gota justa y encájalo de nuevo."),
   ("Meu quarto não precisa de aquecedor desde que comprei esse PC.", "My room hasn't needed a heater since I bought this PC.", "Mi cuarto no necesita estufa desde que compré esta PC."), item=PC)
sv("tecnologia", "faxina_console", "est_limpeza", "encomenda", 2, 50, [["parafusos", {"conjunto": "console", "modo": "tirar", "n": 4}], ["esfregar", {"conjunto": "console", "n": 6, "ferramenta": "escova", "cor": "#8A8378"}], ["parafusos", {"conjunto": "console", "modo": "por", "n": 4}]],
   ("Limpar consoles da vitrine", "Clean the display consoles", "Limpiar consolas de la vitrina"), ("Abre, espana e fecha: usado limpo vende mais.", "Open, dust, close: clean used gear sells better.", "Abre, sacude y cierra: usado limpio vende más."))
sv("tecnologia", "pc_sob_medida", "est_montagem", "ambos", 2, 128, [["escolher", {"tema": "pc"}], ["pecas", {"conjunto": "pc"}], ["parafusos", {"conjunto": "pc", "modo": "por", "n": 4}]],
   ("PC sob medida", "Custom PC", "PC a medida"), ("Ouça o uso e a verba, escolha as peças e monte.", "Hear the use and budget, pick parts and build.", "Escucha el uso y el presupuesto, elige piezas y arma."),
   ("Quero um computador do meu jeito. O jeito eu te explico.", "I want a computer my way. I'll explain my way.", "Quiero una computadora a mi manera. Ya te explico cuál es."), item=PC, xp=26)
sv("tecnologia", "upgrade_pc", "est_montagem", "cliente", 5, 104, [["parafusos", {"conjunto": "pc", "modo": "tirar", "n": 4}], ["pecas", {"conjunto": "pc", "modo": "trocar", "so": ["$peca", "pc_fonte"], "sem": ["pc_tampa"]}], ["cabos", {"n": 3}], ["parafusos", {"conjunto": "pc", "modo": "por", "n": 4}]],
   ("Turbinar computador", "Upgrade a computer", "Mejorar computadora"), ("Peça nova, fonte nova, cabos ligados e tampa fechada.", "New part, new power supply, cables in, lid on.", "Pieza nueva, fuente nueva, cables y tapa."),
   ("Meu jogo novo pediu desculpas quando abriu nesse PC.", "My new game apologized when it opened on this PC.", "Mi juego nuevo pidió perdón al abrirse en esta PC."), item=PC, sorteia={"peca": ["pc_placa_video", "pc_memoria", "pc_ssd"]})
sv("tecnologia", "pelicula_celular", "est_celular", "cliente", 0, 32, [["esfregar", {"conjunto": "celular", "n": 5, "ferramenta": "pano", "cor": "#8A8378", "inteiro": True}], ["posicionar", {"conjunto": "celular", "largura": 0.2, "txt": "pelicula", "arte": [{"t": [0.135, 0.265], "cor": "#BFE6F5", "alfa": 0.45, "p": [0, 0]}]}]],
   ("Aplicar película", "Apply screen protector", "Aplicar protector"), ("Limpe bem e cole reto. Bolha é pra refrigerante.", "Clean well and stick it straight. Bubbles are for soda.", "Limpia bien y pégalo recto. Las burbujas son para el refresco."),
   ("Coloquei a película sozinho. Agora tenho um celular com catapora.", "I applied the protector myself. Now my phone has chickenpox.", "Puse el protector yo solo. Ahora mi celular tiene varicela."), item=CEL)
sv("tecnologia", "tela_colada", "est_celular", "cliente", 4, 112, [["ponto", {"n": 2, "ferramenta": "pistola", "conjunto": "celular", "txt": "calor"}], ["pecas", {"conjunto": "celular", "modo": "trocar", "so": ["celular_tela"]}], ["sequencia", {"rodadas": 2, "teclas": 4}]],
   ("Tela colada", "Glued screen", "Pantalla pegada"), ("Amoleça a cola no ponto, troque a tela e calibre o toque.", "Soften the glue just right, swap the screen, calibrate touch.", "Ablanda el pegamento a punto, cambia la pantalla y calibra el toque."),
   ("Só funciona a metade de cima. Estou lendo meia mensagem por dia.", "Only the top half works. I read half a message a day.", "Solo funciona la mitad de arriba. Leo medio mensaje por día."), item=CEL)
sv("tecnologia", "conector_carga", "est_celular", "cliente", 6, 98, [["traco", {"desenho": "solda"}], ["cabos", {"n": 4}]],
   ("Trocar conector de carga", "Replace charging port", "Cambiar conector de carga"), ("Solde na trilha e ligue os fios finos.", "Solder along the track and connect the thin wires.", "Suelda en la pista y conecta los hilos finos."),
   ("Só carrega se eu segurar o cabo assim. Estou assim desde ontem.", "It only charges if I hold the cable like this. I've been like this since yesterday.", "Solo carga si sostengo el cable así. Estoy así desde ayer."), item=CEL)
sv("tecnologia", "formatar_pc", "est_testes", "cliente", 3, 74, [["sequencia", {"rodadas": 3, "teclas": 4}], ["equilibrio", {"txt": "bench", "segundos": 8}]],
   ("Formatar e configurar", "Format and set up", "Formatear y configurar"), ("Repita os comandos na ordem e confira se ficou estável.", "Repeat the commands in order and check it's stable.", "Repite los comandos en orden y revisa que quede estable."),
   ("Meu sobrinho instalou uma barra de ferramentas. Doze.", "My nephew installed a toolbar. Twelve of them.", "Mi sobrino instaló una barra de herramientas. Doce."), item=NOTE)
sv("tecnologia", "rede_casa", "est_testes", "encomenda", 5, 82, [["cabos", {"n": 5}], ["sequencia", {"rodadas": 3, "teclas": 5}]],
   ("Configurar rede da vizinhança", "Set up the neighborhood network", "Configurar la red del barrio"), ("Cabos certos e a senha que ninguém vai lembrar.", "Right cables and a password nobody will remember.", "Cables correctos y la clave que nadie va a recordar."))
sv("tecnologia", "pc_usado", "est_testes", "usado", 4, 520, [["lupa", {"conjunto": "pc", "marcas": "$marcas"}], ["equilibrio", {"txt": "bench", "segundos": 8}]],
   ("Comprar computador usado", "Buy a used computer", "Comprar computadora usada"), ("Lupa por fora, teste por dentro e boa pechincha.", "Magnifier outside, stress test inside, then haggle.", "Lupa por fuera, prueba por dentro y a regatear."),
   ("Era só pra trabalho. O adesivo de dragão veio de fábrica.", "It was just for work. The dragon sticker came from the factory.", "Era solo para trabajar. La calcomanía de dragón vino de fábrica."), ("Computador usado", "Used computer", "Computadora usada"),
   item=PC, sorteia={"marcas": [0, 1, 2, 3, 4]})

# Esportes
sv("esportes", "nome_na_camisa", "est_estampa", "cliente", 0, 46, [["posicionar", {"roupa": "camiseta", "cores": ["#2F6FD6", "#F5F5F5"], "txt": "numero", "arte": [{"t": [0.15, 0.035], "cor": "#F5F5F5", "sinal": "CRAQUE", "letra": 26, "p": [0, -0.115]}, {"t": [0.10, 0.12], "cor": "#F5F5F5", "sinal": "$num", "letra": 120, "p": [0, -0.015]}]}], ["ponto", {"n": 2, "ferramenta": "prensa", "roupa": "camiseta", "cores": ["#2F6FD6", "#F5F5F5"]}]],
   ("Nome e número na camisa", "Name and number on the jersey", "Nombre y número en la camiseta"), ("Alinhe, prenda e solte a prensa na hora certa.", "Line up, press and release at the right time.", "Alinea, prensa y suelta a tiempo."),
   ("Quero o 10. Eu jogo no gol, mas quero o 10.", "I want number 10. I'm a goalkeeper, but I want 10.", "Quiero el 10. Juego de portero, pero quiero el 10."), item={"roupa": "camiseta"}, sorteia={"num": ["10", "7", "9", "11", "1"]})
sv("esportes", "uniforme_varzea", "est_estampa", "encomenda", 4, 96, [["posicionar", {"roupa": "camiseta", "cores": ["#1F7A4D", "#F2B33D"], "arte": [{"t": [0.09, 0.09], "cor": "#F2B33D", "sinal": "★", "p": [0, -0.05]}, {"t": [0.14, 0.035], "cor": "#F5F5F5", "sinal": "PADARIA", "letra": 24, "p": [0, 0.05]}, {"t": [0.05, 0.05], "cor": "#D9382E", "sinal": "♥", "letra": 50, "p": [0.05, 0.12]}]}], ["ponto", {"n": 3, "ferramenta": "prensa", "roupa": "camiseta", "cores": ["#1F7A4D", "#F2B33D"]}], ["dobra", {"roupas": ["camiseta", "short"]}]],
   ("Uniforme do time de várzea", "Sunday league kit", "Uniforme del equipo de barrio"), ("Escudo, patrocínio da padaria e o coração do juiz.", "Crest, bakery sponsor and the referee's heart.", "Escudo, patrocinio de la panadería y el corazón del árbitro."))
sv("esportes", "centrar_roda", "est_bike", "cliente", 0, 54, [["ritmo", {"desenho": "roda", "n": 10}]],
   ("Centrar a roda", "True the wheel", "Centrar la rueda"), ("Aperte cada raio quando o anel fechar.", "Tighten each spoke as the ring closes.", "Aprieta cada rayo cuando cierre el anillo."),
   ("Minha bicicleta anda reto. A roda é que não.", "My bike goes straight. The wheel doesn't.", "Mi bici va derecho. La rueda no."), item={"modelo": "tipo:bicicleta_urbana", "cores": ["#2F6FD6", "#F5F5F5"], "largura": 0.4})
sv("esportes", "pneu_furado", "est_bike", "cliente", 1, 42, [["lupa", {"modelo": "tipo:bicicleta_mtb@lado", "cores": ["#D9382E", "#F5F5F5"], "marcas": 1}], ["ponto", {"n": 2, "ferramenta": "prensa", "txt": "remendo", "cores": ["#2A2D33", "#2A2D33"]}], ["encher", {"n": 1, "txt": "pneu", "pneu": True}]],
   ("Remendar pneu", "Patch a tire", "Parchar llanta"), ("Ache o furo, cole o remendo e encha de novo.", "Find the hole, glue the patch, pump it up.", "Encuentra el agujero, pega el parche e infla."),
   ("Passei por cima de um prego. Ele também se machucou.", "I rode over a nail. It got hurt too.", "Pasé por encima de un clavo. Él también se lastimó."), item={"modelo": "tipo:bicicleta_mtb", "cores": ["#D9382E", "#F5F5F5"], "largura": 0.4})
sv("esportes", "revisao_bike", "est_bike", "cliente", 5, 118, [["esfregar", {"base": "tipo:bicicleta_mtb@lado", "cores": ["#1F7A4D", "#F5F5F5"], "largura": 0.42, "n": 7, "ferramenta": "escova", "cor": "#6B4A2E"}], ["ritmo", {"desenho": "roda", "n": 9}], ["sequencia", {"rodadas": 2, "teclas": 4, "txt": "marchas"}]],
   ("Revisão completa da bike", "Full bike service", "Revisión completa de la bici"), ("Barro fora, roda centrada e marchas na ordem.", "Mud off, wheel trued, gears in order.", "Barro fuera, rueda centrada y cambios en orden."),
   ("Vou descer a serra no domingo. Ela range desde quinta.", "I'm riding down the mountain Sunday. It's been squeaking since Thursday.", "El domingo bajo la sierra. Rechina desde el jueves."), item={"modelo": "tipo:bicicleta_mtb", "cores": ["#1F7A4D", "#F5F5F5"], "largura": 0.4}, xp=26)
sv("esportes", "teste_pisada", "est_pisada", "cliente", 0, 48, [["equilibrio", {"txt": "esteira", "segundos": 9}], ["escolher", {"tema": "corrida"}]],
   ("Teste de pisada", "Stride test", "Prueba de pisada"), ("Mantenha o passo na esteira e indique o kit certo.", "Keep the pace on the treadmill and suggest the right kit.", "Mantén el ritmo en la cinta y recomienda el kit correcto."),
   ("Comecei a correr. Por enquanto, atrás do ônibus.", "I've started running. For now, after the bus.", "Empecé a correr. Por ahora, detrás del autobús."), item={"modelo": "tipo:tenis_corrida", "cores": ["#D9382E", "#F5F5F5"], "largura": 0.26})
sv("esportes", "kit_modalidade", "est_pisada", "ambos", 3, 76, [["escolher", {"tema": "modalidade"}], ["traco", {"desenho": "laco", "cores": ["#2F6FD6", "#F2B33D"]}]],
   ("Kit por modalidade", "Kit by sport", "Kit por deporte"), ("Ouça o esporte, monte o kit completo e feche o laço.", "Hear the sport, build the whole kit and tie the bow.", "Escucha el deporte, arma el kit completo y cierra el moño."),
   ("Meu filho escolheu um esporte. O sexto deste ano.", "My kid picked a sport. The sixth this year.", "Mi hijo eligió un deporte. El sexto de este año."), item={"modelo": "caixa_presente", "cores": ["#2F6FD6", "#F2B33D"]})
sv("esportes", "pintar_capacete", "est_ajustes", "cliente", 1, 58, [["pintar", {"desenho": "capacete"}], ["posicionar", {"base": "tipo:capacete_bike", "cores": ["#2F6FD6", "#F5F5F5"], "largura": 0.24, "txt": "adesivo", "arte": [{"t": [0.06, 0.06], "cor": "#F2B33D", "sinal": "★", "letra": 54, "p": [0, 0]}]}]],
   ("Personalizar capacete", "Customize a helmet", "Personalizar casco"), ("Pinte as faixas e cole o adesivo no meio.", "Paint the stripes and center the sticker.", "Pinta las franjas y centra la calcomanía."),
   ("Quero um capacete que assuste o vento.", "I want a helmet that scares the wind.", "Quiero un casco que asuste al viento."), item={"modelo": "tipo:capacete_bike", "cores": ["#2F6FD6", "#F5F5F5"], "largura": 0.24})
sv("esportes", "ajustar_barraca", "est_ajustes", "cliente", 2, 52, [["cabos", {"n": 4, "txt": "varetas"}], ["ritmo", {"desenho": "linha", "roupa": "calca", "cores": ["#1F7A4D", "#F2B33D"], "n": 7, "txt": "lona"}]],
   ("Consertar barraca", "Fix a tent", "Arreglar carpa"), ("Vareta no encaixe certo e costura na lona.", "Poles in the right slots and a stitch in the canvas.", "Varillas en su lugar y costura en la lona."),
   ("Acampei com a barraca virada. Vi as estrelas. E a chuva.", "I camped with the tent inside out. Saw the stars. And the rain.", "Acampé con la carpa al revés. Vi las estrellas. Y la lluvia."), item={"modelo": "tipo:barraca", "cores": ["#1F7A4D", "#F2B33D"], "largura": 0.34})
sv("esportes", "luva_perfeita", "est_ajustes", "encomenda", 0, 38, [["memoria", {"pares": 5, "cor": "#D9382E", "txt": "luvas"}]],
   ("Achar os pares das luvas", "Match the gloves", "Encontrar los pares de guantes"), ("Caiu a caixa inteira: junte cada luva com a irmã dela.", "The whole box fell: match each glove with its twin.", "Se cayó la caja entera: junta cada guante con su par."))

# Roupas
sv("roupas", "camiseta_estampada", "est_estampa", "cliente", 0, 44, [["posicionar", {"roupa": "camiseta", "cores": ["#F5F5F5", "#D9382E"], "arte": [{"t": [0.12, 0.10], "cor": "$cor", "sinal": "$des", "p": [0, -0.04]}]}], ["ponto", {"n": 2, "ferramenta": "prensa", "roupa": "camiseta", "cores": ["#F5F5F5", "#D9382E"]}]],
   ("Estampar camiseta", "Print a T-shirt", "Estampar camiseta"), ("A arte no meio, reta, e a prensa no ponto.", "Art centered, straight, and the press just right.", "El dibujo centrado, recto, y la prensa a punto."),
   ("É pra turma toda. Se ficar torta, digo que é moda.", "It's for the whole group. If it's crooked, I'll say it's fashion.", "Es para todo el grupo. Si queda chueca, digo que es moda."), item={"roupa": "camiseta"}, sorteia={"cor": ["#F2B33D", "#4BA3A0", "#E07A9A"], "des": ["★", "♥", "♣"]})
sv("roupas", "ajuste_cintura", "est_costura", "cliente", 0, 48, [["ritmo", {"desenho": "linha", "roupa": "calca", "cores": ["#3E5C8A", "#F2B33D"], "n": 9}]],
   ("Ajustar a cintura", "Take in the waist", "Ajustar la cintura"), ("Um ponto por vez, no compasso da máquina.", "One stitch at a time, to the machine's beat.", "Una puntada a la vez, al compás de la máquina."),
   ("Emagreci dois quilos. A calça acha que foram vinte.", "I lost two kilos. My pants think it was twenty.", "Bajé dos kilos. El pantalón cree que fueron veinte."), item={"roupa": "calca"})
sv("roupas", "remendo_estiloso", "est_costura", "cliente", 2, 62, [["posicionar", {"roupa": "calca", "cores": ["#3E5C8A", "#F2B33D"], "txt": "remendo", "arte": [{"t": [0.06, 0.06], "cor": "#D9382E", "sinal": "♥", "letra": 54, "p": [-0.06, 0.05]}, {"t": [0.055, 0.055], "cor": "#F2B33D", "sinal": "★", "letra": 50, "p": [0.06, 0.13]}]}], ["ritmo", {"desenho": "linha", "roupa": "calca", "cores": ["#3E5C8A", "#F2B33D"], "n": 8}]],
   ("Remendo com estilo", "Stylish patches", "Parches con estilo"), ("Escolha o lugar, vire o remendo e costure.", "Place, turn the patch and sew.", "Ubica, gira el parche y cose."),
   ("Rasguei no joelho. Dos dois lados. Na mesma escada.", "I ripped the knee. Both. On the same stairs.", "Me rompí la rodilla. Las dos. En la misma escalera."), item={"roupa": "calca"})
sv("roupas", "jaqueta_personal", "est_costura", "encomenda", 5, 94, [["pintar", {"desenho": "mechas", "paleta": ["#8C4FB0", "#4BE0C4", "#F2B33D"], "fundo": "#2A2D33", "txt": "tecido"}], ["posicionar", {"roupa": "casaco", "cores": ["#2A2D33", "#F2B33D"], "arte": [{"t": [0.09, 0.09], "cor": "#D9382E", "sinal": "★", "p": [0.09, -0.02]}, {"t": [0.07, 0.07], "cor": "#4BA3A0", "sinal": "♠", "letra": 64, "p": [-0.09, 0.08]}]}], ["ritmo", {"desenho": "linha", "roupa": "casaco", "cores": ["#2A2D33", "#F2B33D"], "n": 8}]],
   ("Jaqueta personalizada", "Custom jacket", "Chaqueta personalizada"), ("Tinta no tecido, aplique e costura.", "Fabric paint, patches and stitching.", "Pintura en tela, apliques y costura."))
sv("roupas", "pares_meia", "est_dobra", "encomenda", 0, 36, [["memoria", {"pares": 6, "cor": "#5FA08A", "txt": "meias"}]],
   ("Juntar os pares de meia", "Match the socks", "Juntar los pares de medias"), ("O mistério da meia perdida, resolvido por você.", "The mystery of the lost sock, solved by you.", "El misterio de la media perdida, resuelto por ti."))
sv("roupas", "mesa_da_vitrine", "est_dobra", "encomenda", 2, 58, [["separar", {"modelo": "roupa", "n": 7, "caixas": [["p", "#4BA3E0", "P"], ["m", "#F2B33D", "M"], ["g", "#D9382E", "G"]]}], ["dobra", {"roupas": ["camisa_social", "camiseta", "calca"]}]],
   ("Arrumar a mesa de dobrados", "Arrange the folded table", "Arreglar la mesa de doblados"), ("Separe por tamanho e dobre a frente da vitrine.", "Sort by size and fold the window display.", "Separa por talla y dobla la vitrina."))
sv("roupas", "mala_viagem", "est_dobra", "cliente", 4, 72, [["escolher", {"tema": "viagem"}], ["dobra", {"roupas": ["casaco", "calca", "vestido"]}]],
   ("Mala de viagem", "Travel suitcase", "Maleta de viaje"), ("Monte a mala pro destino e dobre sem amassar.", "Pack for the destination and fold with no creases.", "Arma la maleta para el destino y dobla sin arrugar."),
   ("Viajo amanhã. A mala está pronta: aberta e vazia.", "I'm traveling tomorrow. The suitcase is ready: open and empty.", "Viajo mañana. La maleta está lista: abierta y vacía."), item={"modelo": "tipo:bolsa_couro", "cores": ["#8F6038", "#E2AC3C"]})
sv("roupas", "montar_look", "est_looks", "ambos", 0, 64, [["moda", {}]],
   ("Consultoria de estilo", "Style consulting", "Asesoría de estilo"), ("Ouça a ocasião, entenda a pessoa e vista da cabeça aos pés.", "Hear the occasion, read the person and dress them head to toe.", "Escucha la ocasión, entiende a la persona y vístela de pies a cabeza."),
   ("Tenho o que vestir. Não tenho é o que combinar.", "I have clothes. What I don't have is an outfit.", "Tengo qué ponerme. Lo que no tengo es con qué combinarlo."), item={"roupa": "vestido"}, xp=26)
sv("roupas", "look_festa", "est_looks", "cliente", 4, 104, [["moda", {"passar": True}], ["esfregar", {"peca_roupa": "vestido", "cores": ["#B0305C", "#F3C6E0"], "n": 6, "ferramenta": "ferro", "txt": "ferro", "cor": "#8A3050"}], ["traco", {"desenho": "laco", "cores": ["#B0305C", "#E2AC3C"]}]],
   ("Look completo, passado e embrulhado", "Full outfit, ironed and wrapped", "Look completo, planchado y envuelto"), ("Consultoria, ferro e um laço pra levar.", "Consulting, ironing and a bow to go.", "Asesoría, plancha y un moño para llevar."),
   ("É pra hoje. São cinco e quarenta.", "It's for today. It's five forty.", "Es para hoy. Son las cinco y cuarenta."), item={"roupa": "vestido"}, xp=32)

# Geek
sv("geek", "montar_cosplay", "est_cosplay", "ambos", 0, 68, [["cosplay", {}]],
   ("Montar um cosplay", "Put together a cosplay", "Armar un cosplay"), ("O cliente descreve. Você descobre quem é e veste.", "The customer describes. You figure out who it is and dress them.", "El cliente describe. Tú descubres quién es y lo vistes."),
   ("Quero ser alguém, mas esqueci o nome. Posso descrever?", "I want to be someone, but I forgot the name. Can I describe them?", "Quiero ser alguien, pero olvidé el nombre. ¿Te lo describo?"), item={"roupa": "vestido"}, xp=28)
sv("geek", "cosplay_palco", "est_cosplay", "cliente", 5, 126, [["cosplay", {"min_rar": 1}], ["pintar", {"desenho": "capacete", "paleta": ["#8C4FB0", "#4BE0C4", "#F2B33D"]}]],
   ("Cosplay de palco", "Stage cosplay", "Cosplay de escenario"), ("Personagem difícil, com o adereço pintado à mão.", "A tricky character, with a hand-painted prop.", "Personaje difícil, con el accesorio pintado a mano."),
   ("Subo no palco hoje. O júri conhece cada costura.", "I'm on stage tonight. The judges know every seam.", "Hoy subo al escenario. El jurado conoce cada costura."), item={"roupa": "vestido"}, xp=36)
sv("geek", "pintar_miniatura", "est_pintura", "ambos", 0, 46, [["pintar", {"desenho": "miniatura"}]],
   ("Pintar miniatura", "Paint a miniature", "Pintar miniatura"), ("Cada parte tem o número da tinta dela.", "Each part has its paint number.", "Cada parte tiene el número de su pintura."),
   ("Pintei os olhos dele. Agora ele olha pra dois lados.", "I painted his eyes. Now he looks both ways.", "Le pinté los ojos. Ahora mira para dos lados."), item={"conjunto": "figura", "largura": 0.2})
sv("geek", "diorama", "est_pintura", "encomenda", 4, 92, [["pecas", {"conjunto": "figura2"}], ["pintar", {"desenho": "miniatura", "paleta": ["#4BA3A0", "#8C4FB0", "#2A2D33", "#F2B33D"]}], ["posicionar", {"txt": "base", "cores": ["#5B7A3A", "#5B7A3A"], "arte": [{"t": [0.10, 0.10], "cor": "#8E8577", "sinal": "★", "p": [-0.05, -0.03]}]}]],
   ("Diorama da vitrine", "Window diorama", "Diorama de la vitrina"), ("Monte o herói, pinte e ponha no cenário.", "Build the hero, paint it, set the scene.", "Arma al héroe, píntalo y ponlo en escena."))
sv("geek", "avaliar_carta", "est_cartas", "cliente", 0, 40, [["lupa", {"modelo": "carta_frente", "cores": ["#8C4FB0", "#F2B33D"], "marcas": "$marcas"}], ["posicionar", {"base": "carta_frente", "cores": ["#8C4FB0", "#F2B33D"], "largura": 0.2, "txt": "capa", "arte": [{"t": [0.15, 0.20], "cor": "#BFE6F5", "alfa": 0.4, "p": [0, 0]}]}]],
   ("Avaliar e encapsular carta", "Grade and case a card", "Evaluar y encapsular carta"), ("Ache os defeitos com a lupa e feche a capa retinha.", "Spot flaws with the magnifier and seal the case straight.", "Encuentra defectos con la lupa y cierra la funda recta."),
   ("Guardei no bolso por segurança. O bolso foi pra máquina.", "I kept it in my pocket for safety. The pocket went in the wash.", "La guardé en el bolsillo por seguridad. El bolsillo fue a la lavadora."), item={"modelo": "carta_frente", "cores": ["#8C4FB0", "#F2B33D"], "largura": 0.16}, sorteia={"marcas": [1, 2, 3, 4]})
sv("geek", "figurinha_repetida", "est_cartas", "encomenda", 0, 36, [["memoria", {"pares": 6, "cor": "#B8328C", "txt": "figurinhas"}]],
   ("Achar as repetidas", "Find the doubles", "Encontrar las repetidas"), ("O álbum da vizinhança depende disso.", "The neighborhood album depends on it.", "El álbum del barrio depende de esto."))
sv("geek", "montar_baralho", "est_cartas", "cliente", 3, 68, [["escolher", {"tema": "baralho"}], ["separar", {"modelo": "carta_frente", "n": 7}]],
   ("Montar baralho", "Build a deck", "Armar mazo"), ("Escolha as cartas pro estilo de jogo e separe por raridade.", "Pick cards for the play style and sort by rarity.", "Elige cartas para el estilo de juego y separa por rareza."),
   ("Meu baralho tem uma estratégia: torcer.", "My deck has a strategy: hope.", "Mi mazo tiene una estrategia: rezar."), item={"modelo": "pacote_cartas", "largura": 0.2})
sv("geek", "campeonato_cartas", "est_campeonato", "ambos", 2, 104, [["escolher", {"tema": "baralho"}], ["memoria", {"pares": 5, "cor": "#2A2D33"}], ["sequencia", {"rodadas": 3, "teclas": 4, "txt": "combo"}]],
   ("Partida do campeonato", "Tournament match", "Partida del campeonato"), ("Baralho, memória e o combo final contra um freguês.", "Deck, memory and the final combo against a customer.", "Mazo, memoria y el combo final contra un cliente."),
   ("Desafio a casa. Se eu perder, foi o baralho.", "I challenge the house. If I lose, blame the deck.", "Desafío a la casa. Si pierdo, fue el mazo."), item={"modelo": "pacote_cartas", "largura": 0.2}, xp=26)
sv("geek", "narrar_mesa", "est_campeonato", "encomenda", 5, 88, [["conferir", {"cena": "tabuleiro"}], ["sequencia", {"rodadas": 3, "teclas": 5, "txt": "feitico"}], ["ritmo", {"desenho": "tambor", "n": 8, "txt": "tambor"}]],
   ("Narrar uma aventura", "Run an adventure", "Narrar una aventura"), ("Confira as peças, repita o feitiço e bata o tambor.", "Check the pieces, repeat the spell, beat the drum.", "Revisa las piezas, repite el hechizo y toca el tambor."))
sv("geek", "capacete_heroi", "est_pintura", "cliente", 5, 96, [["pintar", {"desenho": "capacete", "paleta": ["#8C4FB0", "#4BE0C4", "#F2B33D"]}], ["ponto", {"n": 2, "ferramenta": "pistola", "txt": "calor", "cores": ["#8C4FB0", "#2A2D33"]}]],
   ("Capacete de herói", "Hero helmet", "Casco de héroe"), ("Pinte as placas e molde a espuma no calor certo.", "Paint the plates and shape the foam with the right heat.", "Pinta las placas y moldea la espuma con el calor justo."),
   ("A convenção é sábado. Minha fantasia é uma caixa.", "The convention is Saturday. My costume is a box.", "La convención es el sábado. Mi disfraz es una caja."), item={"modelo": "tipo:mascara", "cores": ["#8C4FB0", "#4BE0C4"], "largura": 0.22})
sv("geek", "barra_da_capa", "est_costura", "cliente", 1, 50, [["ritmo", {"desenho": "linha", "roupa": "vestido", "cores": ["#8C4FB0", "#F2B33D"], "n": 9}]],
   ("Costurar capa de cosplay", "Sew a cosplay cape", "Coser capa de cosplay"), ("Ponto a ponto, no compasso da máquina.", "Stitch by stitch, to the machine's beat.", "Puntada a puntada, al compás de la máquina."),
   ("Uma capa de verdade não arrasta. A minha varre.", "A real cape doesn't drag. Mine sweeps.", "Una capa de verdad no arrastra. La mía barre."), item={"roupa": "vestido"})
sv("geek", "camiseta_fa", "est_estampa", "cliente", 0, 44, [["posicionar", {"roupa": "camiseta", "cores": ["#2A2D33", "#8C4FB0"], "arte": [{"t": [0.12, 0.10], "cor": "$cor", "sinal": "$des", "p": [0, -0.04]}]}], ["ponto", {"n": 2, "ferramenta": "prensa", "roupa": "camiseta", "cores": ["#2A2D33", "#8C4FB0"]}]],
   ("Camiseta de fã", "Fan T-shirt", "Camiseta de fan"), ("Símbolo no meio, reto, e a prensa no ponto.", "Symbol centered, straight, and the press just right.", "Símbolo centrado, recto, y la prensa a punto."),
   ("Fundei um fã-clube. Por enquanto sou eu e o gato.", "I started a fan club. So far it's me and the cat.", "Fundé un club de fans. Por ahora somos el gato y yo."), item={"roupa": "camiseta"}, sorteia={"cor": ["#F2B33D", "#4BE0C4", "#D9382E"], "des": ["★", "◆", "♠"]})

# --- Temas de "monte o que o freguês pediu" --------------------------------------------------------------------------------------------
ESC, _NOMES = {}, {}


def item(id_, nome, tags, preco, modelo=None, cores=None, roupa=None):
    if id_ not in _NOMES:
        _NOMES[id_] = nome
        t("esi_" + id_, *nome)
    d = {"id": id_, "tags": tags.split(), "preco": preco}
    if roupa:
        d["roupa"] = roupa
    else:
        d["modelo"] = modelo
    if cores:
        d["cores"] = cores.split("/")
    return d


def tema(id_, colunas, pedidos):
    ps = []
    for pid, quer, evita, verba, fala in pedidos:
        t("esc_%s_%s" % (id_, pid), *fala)
        ps.append({"id": pid, "quer": quer.split(), "evita": evita.split(), "verba": verba})
        for nome, itens in colunas:  # todo pedido tem solução, e cabe na verba
            serve = [i for i in itens if set(i["tags"]) & set(quer.split()) and not set(i["tags"]) & set(evita.split())]
            assert serve, (id_, pid, nome)
        if verba:
            assert sum(min(i["preco"] for i in itens if set(i["tags"]) & set(quer.split()) and not set(i["tags"]) & set(evita.split())) for _, itens in colunas) <= verba, (id_, pid, "verba")
    ESC[id_] = {"colunas": [{"id": n, "itens": i} for n, i in colunas], "pedidos": ps}


tema("pc", [
    ("processador", [item("cpu_basico", ("Básico", "Basic", "Básico"), "estudo escritorio", 300, "pc_processador"), item("cpu_oito", ("8 núcleos", "8 cores", "8 núcleos"), "jogo video", 900, "pc_processador", "#F2B33D/#3A3D45"), item("cpu_meio", ("Mediano", "Mid-range", "Medio"), "estudo jogo_leve", 520, "pc_processador", "#4BA3E0/#3A3D45")]),
    ("video", [item("gpu_nenhuma", ("Só o básico", "Integrated", "Integrada"), "estudo escritorio", 0, "pc_placa_mae"), item("gpu_forte", ("Placa forte", "Strong GPU", "Placa potente"), "jogo video", 1600, "pc_placa_video", "#D9382E/#2A2D33"), item("gpu_leve", ("Placa leve", "Light GPU", "Placa ligera"), "jogo_leve", 650, "pc_placa_video", "#4BA3E0/#2A2D33")]),
    ("memoria", [item("ram_8", ("8 GB", "8 GB", "8 GB"), "estudo escritorio jogo_leve", 180, "pc_memoria"), item("ram_32", ("32 GB", "32 GB", "32 GB"), "jogo video", 620, "pc_memoria", "#D9382E/#F2B33D"), item("ram_4", ("4 GB velha", "Old 4 GB", "4 GB vieja"), "sucata", 60, "pc_memoria", "#8A8378/#50565F")]),
    ("disco", [item("ssd_p", ("SSD 500", "500 SSD", "SSD 500"), "estudo escritorio jogo_leve", 220, "pc_ssd"), item("ssd_g", ("SSD 2 TB", "2 TB SSD", "SSD 2 TB"), "jogo video", 700, "pc_ssd", "#2F6FD6/#F5F5F5"), item("hd_velho", ("HD barulhento", "Noisy HDD", "HD ruidoso"), "sucata", 90, "pc_fonte")]),
], [("estudo", "estudo escritorio", "jogo sucata", 1100, ("É pra estudar. Leve, silencioso e barato, nessa ordem.", "It's for studying. Light, quiet and cheap, in that order.", "Es para estudiar. Ligera, silenciosa y barata, en ese orden.")),
    ("jogo", "jogo", "sucata", 0, ("Quero rodar tudo no máximo. Tudo. No máximo.", "I want to run everything on max. Everything. Max.", "Quiero correr todo al máximo. Todo. Al máximo.")),
    ("leve", "jogo_leve", "sucata jogo", 1700, ("Uns joguinhos com os amigos, sem vender o fogão.", "Some games with friends, without selling the stove.", "Unos jueguitos con amigos, sin vender la cocina.")),
    ("video", "video", "sucata", 4000, ("Edito vídeo de casamento. A noiva tem pressa.", "I edit wedding videos. The bride is in a hurry.", "Edito videos de bodas. La novia tiene prisa."))])

tema("corrida", [
    ("tenis", [item("tn_macio", ("Macio", "Cushioned", "Acolchado"), "rua longa", 260, "tipo:tenis_corrida", "#2F6FD6/#F5F5F5"), item("tn_trilha", ("De trilha", "Trail", "De sendero"), "trilha", 320, "tipo:bota_trilha", "#6B4A2E/#1F7A4D"), item("tn_leve", ("Leve de prova", "Race flat", "Ligero de carrera"), "rapida", 420, "tipo:tenis_treino", "#D9382E/#F2B33D")]),
    ("roupa", [item("rp_regata", ("Regata", "Singlet", "Musculosa"), "rua rapida", 80, "tipo:regata_corrida", "#F2B33D/#2A2D33"), item("rp_vento", ("Corta-vento", "Windbreaker", "Cortaviento"), "trilha longa", 190, "tipo:jaqueta_corta_vento", "#1F7A4D/#F5F5F5"), item("rp_blazer", ("Agasalho pesado", "Heavy tracksuit", "Buzo pesado"), "frio", 230, "tipo:agasalho", "#2A2D33/#F5F5F5")]),
    ("extra", [item("ex_agua", ("Garrafa", "Bottle", "Botella"), "rua longa trilha", 35, "tipo:garrafa", "#4BA3E0/#F5F5F5"), item("ex_relogio", ("Relógio", "Watch", "Reloj"), "rapida longa", 280, "tipo:relogio", "#2A2D33/#D9382E"), item("ex_peteca", ("Peteca", "Shuttlecock", "Indiaca"), "praia", 20, "tipo:peteca", "#F2B33D/#D9382E")]),
], [("rua", "rua", "", 420, ("Corro no bairro, devagar, cumprimentando todo mundo.", "I jog around the block, slowly, greeting everyone.", "Corro por el barrio, despacio, saludando a todos.")),
    ("trilha", "trilha", "", 0, ("Corro no mato. Vento, barro e carrapicho.", "I run in the woods. Wind, mud and burrs.", "Corro en el monte. Viento, barro y abrojos.")),
    ("rapida", "rapida", "", 0, ("Tenho prova domingo. Quero baixar meu tempo.", "I have a race Sunday. I want a better time.", "Tengo carrera el domingo. Quiero bajar mi tiempo.")),
    ("longa", "longa", "", 0, ("Vou pra maratona. Conforto, abrigo e hora certa.", "I'm running a marathon. Comfort, shelter and good timing.", "Voy al maratón. Comodidad, abrigo y buen ritmo."))])

tema("modalidade", [
    ("principal", [item("md_bola", ("Bola de futebol", "Football", "Balón de fútbol"), "futebol", 120, "tipo:bola_campo", "#F5F5F5/#2A2D33"), item("md_basquete", ("Bola de basquete", "Basketball", "Balón de básquet"), "basquete", 130, "tipo:bola_basquete", "#E07A2F/#2A2D33"), item("md_raquete", ("Raquete", "Racket", "Raqueta"), "tenis", 380, "tipo:raquete_tenis", "#D9382E/#F5F5F5"), item("md_luva", ("Luva de boxe", "Boxing gloves", "Guantes de boxeo"), "luta", 180, "tipo:luva_boxe", "#D9382E/#F5F5F5"), item("md_barraca", ("Barraca", "Tent", "Carpa"), "acampar", 420, "tipo:barraca", "#1F7A4D/#F2B33D"), item("md_prancha", ("Prancha de nado", "Kickboard", "Tabla de natación"), "natacao", 70, "tipo:prancha_natacao", "#4BA3E0/#F2B33D")]),
    ("vestir", [item("md_chuteira", ("Chuteira", "Cleats", "Botines"), "futebol", 260, "tipo:chuteira_campo", "#2F6FD6/#F2B33D"), item("md_regata", ("Regata", "Jersey", "Musculosa"), "basquete", 90, "tipo:regata_basquete", "#E07A2F/#F5F5F5"), item("md_tenisq", ("Tênis de quadra", "Court shoes", "Zapatillas de cancha"), "tenis basquete", 240, "tipo:tenis_quadra", "#F5F5F5/#1F7A4D"), item("md_kimono", ("Quimono", "Gi", "Kimono"), "luta", 220, "tipo:kimono", "#F5F5F5/#2A2D33"), item("md_bota", ("Bota de trilha", "Hiking boots", "Botas de montaña"), "acampar", 310, "tipo:bota_trilha", "#6B4A2E/#F2B33D"), item("md_maio", ("Maiô", "Swimsuit", "Traje de baño"), "natacao", 130, "tipo:maio", "#2F6FD6/#F5F5F5")]),
    ("acessorio", [item("md_caneleira", ("Caneleira", "Shin guards", "Canilleras"), "futebol", 50, "tipo:caneleira", "#F5F5F5/#2F6FD6"), item("md_munhequeira", ("Munhequeira", "Wristband", "Muñequera"), "tenis basquete", 25, "tipo:munhequeira", "#D9382E/#F5F5F5"), item("md_bandagem", ("Bandagem", "Hand wraps", "Vendas"), "luta", 30, "tipo:bandagem", "#D9382E/#F5F5F5"), item("md_lanterna", ("Lanterna", "Lantern", "Linterna"), "acampar", 85, "tipo:lanterna_camping", "#F2B33D/#2A2D33"), item("md_oculos", ("Óculos de natação", "Goggles", "Gafas de nadar"), "natacao", 60, "tipo:oculos_natacao", "#4BA3E0/#2A2D33")]),
], [("futebol", "futebol", "", 0, ("É pra escolinha de futebol. Canela frágil, chute forte.", "It's for football school. Fragile shins, strong kick.", "Es para la escuelita de fútbol. Canillas frágiles, patada fuerte.")),
    ("basquete", "basquete", "", 0, ("Ela cresceu doze centímetros e quer usar todos na quadra.", "She grew twelve centimeters and wants to use them all on the court.", "Creció doce centímetros y quiere usarlos todos en la cancha.")),
    ("tenis", "tenis", "", 0, ("Vou jogar tênis com o chefe. Preciso perder com estilo.", "I'm playing tennis with my boss. I need to lose with style.", "Voy a jugar tenis con mi jefe. Necesito perder con estilo.")),
    ("luta", "luta", "", 0, ("Aula de luta. É pra cair direito, principalmente.", "Fight class. Mostly to learn how to fall.", "Clase de lucha. Más que nada para caer bien.")),
    ("acampar", "acampar", "", 0, ("Fim de semana no mato, com escuro e pedra.", "A weekend in the wild, with darkness and rocks.", "Fin de semana en el monte, con oscuridad y piedras.")),
    ("natacao", "natacao", "", 0, ("Primeira aula de natação. Já sei molhar.", "First swimming class. I already know how to get wet.", "Primera clase de natación. Ya sé mojarme."))])

tema("look", [
    ("cima", [item("lk_camisa", ("Camisa social", "Dress shirt", "Camisa"), "trabalho festa", 140, roupa="camisa_social", cores="#DCE9F7/#F6F1E7"), item("lk_camiseta", ("Camiseta", "T-shirt", "Camiseta"), "passeio praia", 50, roupa="camiseta", cores="#F2B33D/#F5F5F5"), item("lk_casaco", ("Casaco", "Coat", "Abrigo"), "frio", 260, roupa="casaco", cores="#6B4A2E/#E2AC3C")]),
    ("baixo", [item("lk_calca", ("Calça social", "Dress pants", "Pantalón de vestir"), "trabalho festa", 150, "tipo:calca_social", "#2A2D33/#2A2D33"), item("lk_jeans", ("Jeans", "Jeans", "Vaqueros"), "passeio frio", 120, roupa="calca", cores="#3E5C8A/#F2B33D"), item("lk_short", ("Bermuda", "Shorts", "Bermuda"), "praia passeio", 70, roupa="short", cores="#4BA3A0/#F5F5F5")]),
    ("pes", [item("lk_sapato", ("Sapato", "Leather shoes", "Zapatos"), "trabalho festa", 220, "tipo:sapato_couro", "#5A2E1C/#2A2D33"), item("lk_lona", ("Tênis de lona", "Canvas shoes", "Zapatillas de lona"), "passeio", 110, "tipo:tenis_lona", "#D9382E/#F5F5F5"), item("lk_bota", ("Bota", "Boots", "Botas"), "frio", 240, "tipo:bota_cano", "#6B4A2E/#2A2D33"), item("lk_sandalia", ("Sandália", "Sandals", "Sandalias"), "praia", 60, "tipo:sandalia", "#E0A03A/#6B4A2E")]),
    ("detalhe", [item("lk_colar", ("Colar", "Necklace", "Collar"), "festa", 180, "tipo:colar", "#E2AC3C/#F5F5F5"), item("lk_cinto", ("Cinto", "Belt", "Cinturón"), "trabalho passeio", 60, "tipo:cinto", "#5A2E1C/#E2AC3C"), item("lk_cachecol", ("Cachecol", "Scarf", "Bufanda"), "frio", 55, "tipo:cachecol", "#D9382E/#F5F5F5"), item("lk_oculos", ("Óculos de sol", "Sunglasses", "Gafas de sol"), "praia passeio", 80, "tipo:oculos_sol", "#2A2D33/#F2B33D")]),
], [("casamento", "festa", "praia", 0, ("É um casamento. Quero brilhar menos que a noiva. Só um pouco menos.", "It's a wedding. I want to shine less than the bride. Just a little less.", "Es una boda. Quiero brillar menos que la novia. Solo un poquito menos.")),
    ("entrevista", "trabalho", "praia", 0, ("Tenho entrevista de emprego. Preciso parecer pontual.", "I have a job interview. I need to look punctual.", "Tengo una entrevista de trabajo. Necesito parecer puntual.")),
    ("parque", "passeio", "", 420, ("Primeiro encontro, no parque. Bonito, mas dá pra correr do pato.", "First date, at the park. Nice, but able to outrun the duck.", "Primera cita, en el parque. Lindo, pero que sirva para huir del pato.")),
    ("praia", "praia", "", 300, ("Vou pra praia ver o mar. E o quiosque.", "I'm going to the beach to see the sea. And the kiosk.", "Voy a la playa a ver el mar. Y el quiosco.")),
    ("inverno", "frio", "", 0, ("Sinto frio em janeiro. Imagina em julho.", "I'm cold in January. Imagine July.", "Tengo frío en enero. Imagínate en julio."))])

tema("viagem", [
    ("roupa", [item("vg_maio", ("Vestido leve", "Light dress", "Vestido ligero"), "praia", 120, roupa="vestido", cores="#F2B33D/#F5F5F5"), item("vg_casaco", ("Casacão", "Big coat", "Abrigo grueso"), "neve", 300, roupa="casaco", cores="#2F6FD6/#F5F5F5"), item("vg_social", ("Camisa passada", "Pressed shirt", "Camisa planchada"), "negocios", 140, roupa="camisa_social", cores="#F5F5F5/#DCE9F7")]),
    ("pes", [item("vg_sandalia", ("Sandália", "Sandals", "Sandalias"), "praia", 60, "tipo:sandalia", "#E0A03A/#6B4A2E"), item("vg_bota", ("Bota", "Boots", "Botas"), "neve", 240, "tipo:bota_cano", "#6B4A2E/#2A2D33"), item("vg_sapato", ("Sapato", "Leather shoes", "Zapatos"), "negocios", 220, "tipo:sapato_couro", "#2A2D33/#2A2D33")]),
    ("mimo", [item("vg_chapeu", ("Chapéu", "Hat", "Sombrero"), "praia", 70, "tipo:chapeu", "#E3C197/#D9382E"), item("vg_cachecol", ("Cachecol", "Scarf", "Bufanda"), "neve", 55, "tipo:cachecol", "#D9382E/#F5F5F5"), item("vg_gravata", ("Gravata", "Tie", "Corbata"), "negocios", 75, "tipo:gravata", "#B0305C/#2A2D33")]),
], [("praia", "praia", "", 0, ("Vou pro litoral. Só volto quando acabar a água de coco.", "I'm off to the coast. Back when the coconut water runs out.", "Me voy a la costa. Vuelvo cuando se acabe el agua de coco.")),
    ("neve", "neve", "", 0, ("Vou ver neve. Dizem que é gelada.", "I'm going to see snow. I hear it's cold.", "Voy a ver nieve. Dicen que es fría.")),
    ("negocios", "negocios", "", 0, ("Viagem de negócios. Três reuniões e um café ruim.", "Business trip. Three meetings and one bad coffee.", "Viaje de negocios. Tres reuniones y un café malo."))])

tema("baralho", [
    ("criatura", [item("bl_dragao", ("Dragão lento", "Slow dragon", "Dragón lento"), "forca", 40, "carta_frente", "#D9382E/#F2B33D"), item("bl_coelho", ("Coelhos em bando", "Bunny swarm", "Conejos en banda"), "velocidade", 15, "carta_frente", "#F2B33D/#F5F5F5"), item("bl_muro", ("Muro teimoso", "Stubborn wall", "Muro terco"), "defesa", 20, "carta_frente", "#8E949C/#2A2D33")]),
    ("magia", [item("bl_meteoro", ("Meteoro", "Meteor", "Meteoro"), "forca", 35, "carta_frente", "#E07A2F/#2A2D33"), item("bl_raio", ("Raio duplo", "Twin bolt", "Rayo doble"), "velocidade", 18, "carta_frente", "#4BA3E0/#F2B33D"), item("bl_escudo", ("Escudo de sopa", "Soup shield", "Escudo de sopa"), "defesa", 22, "carta_frente", "#1F7A4D/#F5F5F5")]),
    ("truque", [item("bl_dobro", ("Dobrar a força", "Double power", "Doblar fuerza"), "forca", 30, "tab_carta", "#D9382E/#F5F5F5"), item("bl_compra", ("Comprar três", "Draw three", "Robar tres"), "velocidade defesa", 25, "tab_carta", "#2F6FD6/#F5F5F5"), item("bl_soneca", ("Soneca geral", "Group nap", "Siesta general"), "defesa", 12, "tab_carta", "#8C4FB0/#F5F5F5")]),
], [("bruto", "forca", "", 0, ("Quero ganhar numa pancada só. Pode demorar.", "I want to win with a single blow. It can take a while.", "Quiero ganar de un solo golpe. Puede tardar.")),
    ("rapido", "velocidade", "", 70, ("Quero acabar antes de o outro embaralhar.", "I want to finish before they shuffle.", "Quiero terminar antes de que el otro baraje.")),
    ("tartaruga", "defesa", "", 0, ("Meu plano é o adversário desistir de cansaço.", "My plan is for the opponent to give up from exhaustion.", "Mi plan es que el rival se rinda de cansancio."))])

# --- Dias especiais: (ramo, id, estação, setor que vende mais, vezes no pagamento, nome, recado) --------------------------------------------------------------
EV = {}


def evento(ramo, id_, estacao, setor, mult, nome, recado):
    EV.setdefault(ramo, []).append({"id": id_, "estacao": estacao, "setor": setor, "mult": mult})
    t("ev_" + id_, *nome)
    t("ev_%s_recado" % id_, *recado)


evento("tecnologia", "mutirao", "est_limpeza", "componentes", 1.35, ("Mutirão da poeira", "Dust-busting day", "Día antipolvo"), ("Hoje todo mundo lembrou de limpar o computador.", "Today everyone remembered to clean their PC.", "Hoy todos se acordaron de limpiar la computadora."))
evento("tecnologia", "lan", "est_testes", "games", 1.4, ("Noite de lan house", "LAN party night", "Noche de LAN"), ("Vai ter partida na vizinhança: chovem ajustes.", "There's a neighborhood match: tune-ups galore.", "Hay partida en el barrio: llueven los ajustes."))
evento("tecnologia", "volta_aulas", "est_montagem", "portateis", 1.35, ("Volta às aulas", "Back to school", "Vuelta a clases"), ("Todo estudante quer um PC pra ontem.", "Every student wants a PC yesterday.", "Todo estudiante quiere una PC para ayer."))
evento("esportes", "pedalada", "est_bike", "ciclismo", 1.4, ("Pedalada da cidade", "City bike ride", "Pedaleada de la ciudad"), ("Domingo tem pedalada: revisão pra todo lado.", "There's a city ride: tune-ups everywhere.", "Hay pedaleada: revisiones por todos lados."))
evento("esportes", "corrida_rua", "est_pisada", "corrida", 1.4, ("Corrida de rua", "Street race", "Carrera callejera"), ("A cidade vai correr. Alguns, pela primeira vez.", "The city is going to run. Some for the first time.", "La ciudad va a correr. Algunos, por primera vez."))
evento("esportes", "varzea", "est_estampa", "futebol", 1.45, ("Final da várzea", "Sunday league final", "Final del barrio"), ("Os dois times querem uniforme novo. Hoje.", "Both teams want new kits. Today.", "Los dos equipos quieren uniforme nuevo. Hoy."))
evento("roupas", "casamentos", "est_looks", "vestidos", 1.45, ("Temporada de casamentos", "Wedding season", "Temporada de bodas"), ("Três casamentos no mesmo sábado.", "Three weddings on the same Saturday.", "Tres bodas el mismo sábado."))
evento("roupas", "remendos", "est_costura", "calcas", 1.35, ("Dia do remendo", "Patch day", "Día del parche"), ("Roupa velha, história nova: a máquina não para.", "Old clothes, new story: the machine won't stop.", "Ropa vieja, historia nueva: la máquina no para."))
evento("geek", "torneio", "est_campeonato", "cartas", 1.5, ("Campeonato de cartas", "Card tournament", "Campeonato de cartas"), ("Baralhos afiados. Amizades nem tanto.", "Decks are sharp. Friendships, less so.", "Mazos afilados. Amistades, no tanto."))
evento("geek", "exposicao", "est_pintura", "miniaturas", 1.4, ("Exposição de miniaturas", "Miniature show", "Exposición de miniaturas"), ("Hoje se pinta bigode de um milímetro.", "Today we paint one-millimeter mustaches.", "Hoy se pintan bigotes de un milímetro."))
evento("salao", "noivas", "cadeira_corte", "cabelo", 1.4, ("Sábado das noivas", "Brides' Saturday", "Sábado de novias"), ("Três noivas, uma sogra e nenhum fio fora do lugar.", "Three brides, one mother-in-law and not a hair out of place.", "Tres novias, una suegra y ni un pelo fuera de lugar."))
evento("salao", "esmaltes", "mesa_manicure", "unhas", 1.4, ("Dia do esmalte novo", "New polish day", "Día del esmalte nuevo"), ("Saiu a cor da novela. Todo mundo quer.", "The color from the soap opera is out. Everyone wants it.", "Salió el color de la novela. Todos lo quieren."))
evento("salao", "descanso", "maca_massagem", "bemestar", 1.45, ("Dia do não me liga", "Do-not-call day", "Día de no me llames"), ("Celular no silencioso e ombro na maca.", "Phones on silent, shoulders on the table.", "Celular en silencio y hombros en la camilla."))
evento("salao", "desenho_pequeno", "estacao_tatuagem", "estilo", 1.5, ("Tarde do desenho pequeno", "Tiny tattoo afternoon", "Tarde del dibujito"), ("Hoje a fila é por uma estrelinha no braço.", "Today's line is for a little star on the arm.", "Hoy la fila es por una estrellita en el brazo."))
evento("geek", "cosplay", "est_costura", "cosplay", 1.4, ("Encontro de cosplay", "Cosplay meetup", "Encuentro de cosplay"), ("Capas, espadas de espuma e muita fita dupla face.", "Capes, foam swords and lots of double-sided tape.", "Capas, espadas de espuma y mucha cinta doble faz."))
evento("geek", "premiere", "est_cosplay", "cosplay", 1.45, ("Noite de estreia", "Premiere night", "Noche de estreno"), ("O cinema da esquina estreia à meia-noite. Ninguém vai de roupa comum.", "The corner theater premieres at midnight. Nobody's going in plain clothes.", "El cine de la esquina estrena a medianoche. Nadie va con ropa normal."))
evento("geek", "colecionadores", "est_cartas", "colecao", 1.4, ("Encontro de colecionadores", "Collectors' meetup", "Encuentro de coleccionistas"), ("Ninguém toca em nada sem luva.", "Nobody touches anything without gloves.", "Nadie toca nada sin guantes."))

# --- Textos do motor e dos minijogos ----------------------------------------------------------------------------------------------------
for k, v in {
    "of_acao_estacao": ("Usar: {nome}", "Use: {nome}", "Usar: {nome}"),
    "of_falta_pratica": ("Libera com mais {n} serviços feitos.", "Unlocks after {n} more services.", "Se libera con {n} servicios más."),
    "of_molhe": ("Molhe o pincel num pote", "Dip the brush in a pot", "Moja el pincel en un pote"), "of_cor_errada": ("Cor errada!", "Wrong color!", "¡Color equivocado!"),
    "of_nao_entra": ("Não é aí!", "Not that one!", "¡Ahí no va!"), "of_seq_olhe": ("olhe", "watch", "mira"), "of_seq_repita": ("sua vez", "your turn", "tu turno"),
    "of_seq_errou": ("Fora de ordem!", "Out of order!", "¡Fuera de orden!"), "of_colar": ("Colar aqui", "Stick here", "Pegar aquí"), "of_entregar": ("Entregar", "Deliver", "Entregar"),
    "of_passou_verba": ("Passou da verba!", "Over budget!", "¡Se pasó del presupuesto!"),
    "dica_v_estacao": ("Já dá pra ter uma estação de serviço nova: ela traz clientes e trabalhos diferentes. No computador: Móveis.", "You can get a new service station: it brings new customers and jobs. On the computer: Furniture.", "Ya puedes tener una estación de servicio nueva: trae clientes y trabajos distintos. En la computadora: Muebles."),
    "of_destrava": ("Destrava: {lista}", "Unlocks: {lista}", "Desbloquea: {lista}"),
    "of_moda": ("Em alta: {setor}. Vende mais por {n} dia(s).", "Trending: {setor}. Sells more for {n} day(s).", "De moda: {setor}. Vende más por {n} día(s)."),
    "of_moda_titulo": ("Modalidade da vez", "Sport of the moment", "Deporte del momento"),
    "of_moda_agora": ("Agora: {setor} (mais {n} dia(s))", "Now: {setor} ({n} more day(s))", "Ahora: {setor} ({n} día(s) más)"),
    "of_moda_depois": ("Depois: {setor}. Dá tempo de encomendar!", "Next: {setor}. Time to stock up!", "Después: {setor}. ¡Hay tiempo de encargar!"),
    "of_evento_hoje": ("Hoje: {nome}! {recado}", "Today: {nome}! {recado}", "¡Hoy: {nome}! {recado}"),
    "of_evento_paga": ("{nome}: paga {p}% a mais hoje", "{nome}: pays {p}% more today", "{nome}: hoy paga {p}% más"),
    "of_evento_sem": ("Hoje tem {nome}, mas falta {movel} na loja.", "It's {nome} today, but the shop has no {movel}.", "Hoy hay {nome}, pero falta {movel} en la tienda."),
    "mini_of_pintar": ("Pintura", "Painting", "Pintura"), "mini_of_pintar_dica": ("Molhe no pote do número e passe na parte com o mesmo número.", "Dip in the numbered pot, then paint the part with the same number.", "Moja en el pote del número y pinta la parte con el mismo número."),
    "mini_of_escolher": ("Escolha", "Selection", "Selección"), "mini_of_escolher_dica": ("Uma opção de cada fileira.", "One option from each row.", "Una opción de cada fila."),
    "mini_of_ponto": ("No ponto", "Just right", "A punto"), "mini_of_ponto_dica": ("Segure e solte no verde.", "Hold and release in the green.", "Mantén y suelta en el verde."),
    "mini_of_ponto_pasta": ("Pasta térmica", "Thermal paste", "Pasta térmica"), "mini_of_ponto_pasta_dica": ("Segure pra sair a pasta e solte no verde.", "Hold to squeeze the paste and release in the green.", "Mantén para que salga la pasta y suelta en el verde."),
    "mini_of_ponto_calor": ("Pistola de calor", "Heat gun", "Pistola de calor"), "mini_of_ponto_calor_dica": ("Esquente até o verde. Passou, derrete.", "Heat to the green. Too much and it melts.", "Calienta hasta el verde. Si te pasas, se derrite."),
    "mini_of_ponto_remendo": ("Remendo", "Patch", "Parche"), "mini_of_ponto_remendo_dica": ("Aperte o remendo e solte no verde.", "Press the patch and release in the green.", "Presiona el parche y suelta en el verde."),
    "mini_of_ritmo": ("No compasso", "On the beat", "Al compás"), "mini_of_ritmo_dica": ("Toque o ponto quando o anel fechar nele.", "Tap the spot when the ring closes on it.", "Toca el punto cuando el anillo se cierre."),
    "mini_of_ritmo_lona": ("Costura da lona", "Canvas stitching", "Costura de la lona"), "mini_of_ritmo_lona_dica": ("Toque o ponto quando o anel fechar nele.", "Tap the spot when the ring closes on it.", "Toca el punto cuando el anillo se cierre."),
    "mini_of_ritmo_tambor": ("Tambor da batalha", "Battle drum", "Tambor de batalla"), "mini_of_ritmo_tambor_dica": ("Bata quando o anel fechar.", "Hit when the ring closes.", "Golpea cuando se cierre el anillo."),
    "mini_of_cabos": ("Cabos", "Cables", "Cables"), "mini_of_cabos_dica": ("Arraste cada plugue pra entrada com o mesmo desenho.", "Drag each plug to the port with the same symbol.", "Arrastra cada enchufe a la entrada con el mismo dibujo."),
    "mini_of_cabos_varetas": ("Varetas", "Tent poles", "Varillas"), "mini_of_cabos_varetas_dica": ("Arraste cada vareta pro encaixe com o mesmo desenho.", "Drag each pole to the slot with the same symbol.", "Arrastra cada varilla al encaje con el mismo dibujo."),
    "mini_of_memoria": ("Pares", "Pairs", "Pares"), "mini_of_memoria_dica": ("Vire duas de cada vez e junte os pares.", "Flip two at a time and match the pairs.", "Voltea dos a la vez y junta los pares."),
    "mini_of_equilibrio": ("Equilíbrio", "Balance", "Equilibrio"), "mini_of_equilibrio_dica": ("Segure pra baixar, solte pra subir. Fique no verde.", "Hold to lower, release to raise. Stay in the green.", "Mantén para bajar, suelta para subir. Quédate en el verde."),
    "mini_of_equilibrio_bench": ("Teste de carga", "Stress test", "Prueba de carga"), "mini_of_equilibrio_bench_dica": ("Segure pra ligar a ventoinha. Temperatura no verde.", "Hold to run the fan. Keep the temperature in the green.", "Mantén para encender el ventilador. Temperatura en el verde."),
    "mini_of_equilibrio_esteira": ("Ritmo da esteira", "Treadmill pace", "Ritmo de la cinta"), "mini_of_equilibrio_esteira_dica": ("Segure pra frear, solte pra acelerar. Passo no verde.", "Hold to brake, release to speed up. Pace in the green.", "Mantén para frenar, suelta para acelerar. Paso en el verde."),
    "mini_of_encher_pneu": ("Encher o pneu", "Pump the tire", "Inflar la llanta"), "mini_of_encher_pneu_dica": ("Puxe e empurre o cabo. Tire a bomba no verde.", "Pull and push the handle. Remove the pump in the green.", "Tira y empuja la manija. Quita la bomba en el verde."),
    "mini_of_sequencia": ("Sequência", "Sequence", "Secuencia"), "mini_of_sequencia_dica": ("Olhe a ordem das luzes e repita.", "Watch the order of the lights and repeat.", "Mira el orden de las luces y repite."),
    "mini_of_sequencia_marchas": ("Marchas", "Gears", "Cambios"), "mini_of_sequencia_marchas_dica": ("Troque as marchas na ordem que piscar.", "Shift gears in the order they flash.", "Cambia las marchas en el orden que parpadeen."),
    "mini_of_sequencia_combo": ("Combo final", "Final combo", "Combo final"), "mini_of_sequencia_combo_dica": ("Jogue as cartas na ordem que piscar.", "Play the cards in the order they flash.", "Juega las cartas en el orden que parpadeen."),
    "mini_of_sequencia_feitico": ("Feitiço", "Spell", "Hechizo"), "mini_of_sequencia_feitico_dica": ("Repita as runas na ordem.", "Repeat the runes in order.", "Repite las runas en orden."),
    "mini_of_posicionar": ("Alinhar a arte", "Align the art", "Alinear el dibujo"), "mini_of_posicionar_dica": ("Arraste até a marca, deixe reto e cole.", "Drag to the mark, straighten and stick.", "Arrastra a la marca, endereza y pega."),
    "mini_of_posicionar_pelicula": ("Película", "Protector", "Protector"), "mini_of_posicionar_pelicula_dica": ("Arraste até a tela, deixe reta e cole.", "Drag onto the screen, straighten and stick.", "Arrastra a la pantalla, endereza y pega."),
}.items():
    t(k, *v)

# A vitrine da semana: a mesma em todos os ramos; quem paga é o fornecedor, pra aparecer. As regras estão em src/oficina/vitrine_tema.gd.
for _r in S:
    sv(_r, "montar_vitrine", "est_palco", "vitrine", 0, 45, [["vitrine", {}]], ("Vitrine da semana", "Window of the week", "Vitrina de la semana"),
       ("Escolha um setor e arrume cinco produtos dele. O fornecedor paga pra aparecer, e a rua vem ver.", "Pick a section and arrange five of its products. The supplier pays to be seen, and the street comes to look.", "Elige un sector y acomoda cinco productos. El proveedor paga por aparecer y la calle viene a mirar."))
for k, v in {
    "mini_of_vitrine": ("Montar a vitrine", "Dress the window", "Montar la vitrina"), "mini_of_vitrine_dica": ("Os maiores atrás e o mais caro na luz.", "Bigger ones at the back, the priciest in the light.", "Los más grandes atrás y el más caro en la luz."),
    "vit_qual": ("Qual setor vai pra vitrine? O da estrela está em alta.", "Which section goes on display? The starred one is trending.", "¿Qué sector va a la vitrina? El de la estrella está de moda."),
    "vit_abrir": ("Acender as luzes", "Lights on", "Encender las luces"),
    "vit_vazia": ("O palco está vazio. Uma vitrine bem montada chama gente pro setor dela por alguns dias.", "The stage is empty. A well-dressed window draws people to its section for a few days.", "El escenario está vacío. Una vitrina bien montada atrae gente a su sector por unos días."),
    "vit_em_cartaz": ("Em cartaz: {setor}. Procura +{p}%, ainda por {n} dia(s).", "On display: {setor}. Demand +{p}%, {n} day(s) left.", "En cartelera: {setor}. Demanda +{p}%, quedan {n} día(s)."),
    "vit_pronta": ("Vitrine no ar! {setor} vai chamar mais gente por {n} dia(s).", "Window is up! {setor} will draw more people for {n} day(s).", "¡Vitrina lista! {setor} atraerá más gente por {n} día(s)."),
}.items():
    t(k, *v)

# A costura, a joalheria e os encontros geek moram em oficios.py (serviços e estações; os textos deles saem de lá).
import oficios  # noqa: E402

oficios.juntar(E, sv)

# --- Escrever --------------------------------------------------------------------------------------------------------------------------


def dados():
    pecas, niv = {}, {}
    for id_, (ramos, nivel, preco, tam, charme, nome, extra) in E.items():
        pecas[id_] = {"categoria": "loja", "ramos": ramos, "grupo": "varejo", "movel": True, "bloqueia": True, "tamanho": tam, "preco": preco, "caixa": "g", "script": "bancada_servico",
                      "estacao": True, "rotulo": "obj_" + id_, "papel": "servico", "pontos": {"ponto_uso": [0, 0, 0.9]}, "charme": charme, **extra}
        niv[id_] = min(niveis.pedido(r, nivel) for r in ramos)
        t("obj_" + id_, *nome)
        t("peca_" + id_, *nome)
        assert any(s["estacao"] == id_ for r in S.values() for s in r.values()), id_ + " não destrava nada"
        for r in ramos:
            assert any(s["estacao"] == id_ for s in S[r].values()), (id_, r, "não destrava nada neste ramo")
    grava("data/estacoes.json", {"_doc": "Gerado por fontes_dados/estacoes.py: as estações de serviço (móvel que destrava serviços).", "pecas": pecas, "niveis": niv})
    grava("data/servicos/escolhas.json", {"_doc": "Gerado por fontes_dados/estacoes.py: temas do minijogo de montar o que o freguês pediu.", **ESC})
    grava("data/servicos/eventos.json", {"_doc": "Gerado por fontes_dados/estacoes.py: dias especiais de cada ramo.", **EV})
    for ramo, novos in S.items():
        arq = RAIZ / "data/servicos" / (ramo + ".json")
        d = {k: v for k, v in json.loads(arq.read_text(encoding="utf-8")).items() if "estacao" not in v or v.get("de")}  # "de": serviço de outro gerador (robotica.py)
        d.update(novos)
        arq.write_text("{\n" + ",\n".join("  %s: %s" % (json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in d.items()) + "\n}\n", encoding="utf-8")
    for i, l in enumerate(("ptbr", "en", "es")):
        grava("data/textos/estacoes_%s.json" % l, {k: v[i] for k, v in T.items()})
    print("%d estações, %d serviços, %d temas, %d dias especiais, %d textos" % (len(E), sum(map(len, S.values())), len(ESC), sum(map(len, EV.values())), len(T)))


def grava(cam, d):
    (RAIZ / cam).write_text("{\n" + ",\n".join("  %s: %s" % (json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in d.items()) + "\n}\n", encoding="utf-8")


def modelos():
    from correios_modelos import Malha, METAL, ESCURO, BRANCO, AMARELO, PAPELAO
    MAD, MAD_E = "#C08A55", "#8F6038"
    CORES = {"est_diagnostico": "#6A4BD8", "est_limpeza": "#3FA7C9", "est_montagem": "#4B57C9", "est_celular": "#8A5BD0", "est_testes": "#5A3FC0", "est_estampa": "#D9563A", "est_bike": "#2F7FD6",
             "est_pisada": "#2E9E6B", "est_ajustes": "#3D78B8", "est_costura": "#C9607F", "est_dobra": "#5FA08A", "est_looks": "#9C4668", "est_pintura": "#B8328C", "est_cosplay": "#5A3E9C", "est_cartas": "#7A3FB0", "est_campeonato": "#A02E7E", "est_palco": "#C2413B"}

    def base(id_, painel=0.62):
        m = Malha(id_)
        l, _, f = E[id_][3]
        cor = CORES[id_]
        m.caixa((l, 0.05, 0.76), (0, 0.735, 0.0), "tampo:" + MAD, 0.018)
        for s in (-1, 1):  # gaveteiros dos lados, vão no meio pra cadeira de quem trabalha
            m.caixa((0.34, 0.62, 0.62), (s * (l / 2 - 0.20), 0.38, -0.02), "pintura:" + cor, 0.025)
            for y in (0.22, 0.42, 0.60):
                m.caixa((0.27, 0.15, 0.02), (s * (l / 2 - 0.20), y, 0.30), "detalhe:" + BRANCO, 0.012)
                m.caixa((0.10, 0.018, 0.022), (s * (l / 2 - 0.20), y + 0.03, 0.315), "metal:" + METAL, 0.007)
            m.caixa((0.36, 0.06, 0.58), (s * (l / 2 - 0.20), 0.035, -0.02), ESCURO, 0.012)
        if painel:
            m.caixa((l, painel, 0.045), (0, 0.76 + painel / 2, -0.355), "pintura:" + cor, 0.02)
            m.caixa((l - 0.10, painel - 0.10, 0.02), (0, 0.76 + painel / 2, -0.332), "detalhe:" + BRANCO, 0.015)
        return m, l

    def tela(m, x, y, z, w, h, cor="#16324A", giro=0):
        m.caixa((w, h, 0.035), (x, y, z), ESCURO, 0.012, (-6, giro, 0))
        m.caixa((w - 0.035, h - 0.035, 0.008), (x, y + 0.002, z + 0.019), cor, 0.004, (-6, giro, 0))

    def pe(m, x, z, y=0.76, h=0.12):
        m.caixa((0.16, 0.014, 0.12), (x, y + 0.007, z), ESCURO, 0.006)
        m.caixa((0.035, h, 0.03), (x, y + h / 2, z - 0.01), ESCURO, 0.008)

    def gancho(m, x, y, cores, passo=0.085):
        for i, c in enumerate(cores):
            m.tubo(0.012, 0.05, (x + i * passo, y, -0.30), METAL, (90, 0, 0), lados=8)
            m.caixa((0.028, 0.15, 0.02), (x + i * passo, y - 0.08, -0.30), c, 0.008)
            m.caixa((0.012, 0.07, 0.012), (x + i * passo, y - 0.185, -0.30), METAL, 0.004)

    m, l = base("est_diagnostico", 0.66)
    tela(m, -0.42, 1.10, -0.29, 0.52, 0.34); pe(m, -0.42, -0.27)
    for i, h in enumerate((0.05, 0.12, 0.08, 0.17, 0.10, 0.14)):  # o gráfico da tela
        m.caixa((0.04, h, 0.006), (-0.60 + i * 0.07, 0.985 + h / 2, -0.262), ("#4BE0C4", AMARELO)[i % 2], 0.002)
    m.caixa((0.34, 0.20, 0.16), (0.12, 0.865, -0.24), AMARELO, 0.02); m.tubo(0.06, 0.02, (0.07, 0.88, -0.155), BRANCO, (90, 0, 0)); m.caixa((0.008, 0.05, 0.008), (0.07, 0.895, -0.142), "#D9382E", 0.002, (0, 0, 35))
    for i, c in enumerate(("#D9382E", "#2F6FD6", "#1F7A4D")):
        m.tubo(0.014, 0.02, (0.17 + i * 0.045, 0.84, -0.155), c, (90, 0, 0), lados=10)
    gancho(m, 0.40, 1.28, ("#D9382E", "#2F6FD6", AMARELO, "#1F7A4D"))
    m.salvar("loja/tecnologia")

    m, l = base("est_limpeza", 0.54)
    m.caixa((0.42, 0.30, 0.20), (-0.48, 0.91, -0.24), BRANCO, 0.03); m.tubo(0.085, 0.03, (-0.48, 0.92, -0.135), "#3FA7C9", (90, 0, 0)); m.tubo(0.03, 0.04, (-0.48, 0.92, -0.13), ESCURO, (90, 0, 0), lados=10)
    m.tubo(0.028, 0.34, (-0.22, 0.95, -0.22), "#50565F", (0, 0, 24), lados=10); m.tubo(0.045, 0.05, (-0.30, 1.13, -0.22), "#50565F", (0, 0, 24), 0.02, 10)  # aspirador
    for i, c in enumerate(("#4BA3E0", "#F2B33D", "#1F9D5C")):  # borrifadores
        x = 0.06 + i * 0.12
        m.tubo(0.038, 0.13, (x, 0.825, -0.25), c, r2=0.030); m.tubo(0.012, 0.05, (x, 0.91, -0.25), BRANCO, lados=8); m.caixa((0.05, 0.025, 0.02), (x, 0.94, -0.235), "#D9382E", 0.006)
    gancho(m, 0.46, 1.20, ("#F6F1E7", "#4BA3E0", "#E3C197"))
    m.salvar("loja/tecnologia")

    m, l = base("est_montagem", 0.70)
    m.caixa((0.24, 0.44, 0.24), (-0.74, 0.98, -0.20), ESCURO, 0.02); m.caixa((0.012, 0.38, 0.19), (-0.613, 0.98, -0.20), "vidro:#8CC8E8", 0.004)
    for i in range(2):
        m.tubo(0.055, 0.02, (-0.74, 0.90 + i * 0.15, -0.075), "#4BE0C4", (90, 0, 0)); m.tubo(0.02, 0.026, (-0.74, 0.90 + i * 0.15, -0.075), "#8C4FB0", (90, 0, 0), lados=10)
    for lin in range(2):  # caixinhas de peças na parede
        for col in range(5):
            m.caixa((0.15, 0.10, 0.10), (-0.36 + col * 0.18, 1.13 + lin * 0.17, -0.28), (AMARELO, "#4BA3E0", "#D9382E", "#1F9D5C", "#F2F2F2")[(col + lin * 2) % 5], 0.014)
    m.tubo(0.012, 0.42, (0.76, 0.98, -0.26), METAL, lados=8); m.tubo(0.075, 0.09, (0.70, 1.20, -0.20), AMARELO, (30, 0, 20), 0.03)
    m.caixa((0.20, 0.05, 0.11), (0.70, 0.785, -0.10), "#D9382E", 0.012); m.tubo(0.02, 0.20, (0.70, 0.83, -0.10), ESCURO, (0, 0, 90), lados=10)
    m.salvar("loja/tecnologia")

    m, l = base("est_celular", 0.58)
    m.caixa((0.22, 0.03, 0.22), (-0.46, 0.775, -0.22), ESCURO, 0.01); m.tubo(0.018, 0.40, (-0.46, 0.97, -0.29), METAL, lados=10)  # microscópio
    m.caixa((0.10, 0.12, 0.16), (-0.46, 1.12, -0.22), BRANCO, 0.02); m.tubo(0.032, 0.12, (-0.46, 1.02, -0.17), ESCURO, r2=0.045); m.tubo(0.022, 0.10, (-0.485, 1.20, -0.20), ESCURO, (35, 0, 0), lados=10); m.tubo(0.022, 0.10, (-0.435, 1.20, -0.20), ESCURO, (35, 0, 0), lados=10)
    m.caixa((0.26, 0.16, 0.16), (0.02, 0.845, -0.25), "#50565F", 0.018); m.caixa((0.12, 0.05, 0.01), (0.02, 0.875, -0.168), "#D9382E", 0.004); m.tubo(0.016, 0.02, (0.10, 0.80, -0.165), AMARELO, (90, 0, 0), lados=10)
    for i in range(6):  # celulares na parede
        m.caixa((0.075, 0.14, 0.016), (0.24 + (i % 3) * 0.13, 1.21 - (i // 3) * 0.20, -0.315), ("#D9382E", "#2A2D33", "#4BA3E0", AMARELO, "#1F9D5C", "#8C4FB0")[i], 0.008); m.caixa((0.06, 0.115, 0.006), (0.24 + (i % 3) * 0.13, 1.21 - (i // 3) * 0.20, -0.306), "#BFE6F5", 0.004)
    m.salvar("loja/tecnologia")

    m = Malha("est_palco")  # um palquinho de teatro: saia de pano, degrau, disco da luz, cortina e lâmpadas
    COR = CORES["est_palco"]
    m.caixa((1.8, 0.05, 0.80), (0, 0.735, 0), "tampo:" + MAD, 0.018); m.caixa((1.70, 0.68, 0.70), (0, 0.37, 0), "pintura:" + COR, 0.03)
    for i in range(12):
        m.tubo(0.045, 0.62, (-0.77 + i * 0.14, 0.36, 0.345), "pintura:" + COR, lados=10)
    m.caixa((1.74, 0.07, 0.74), (0, 0.035, 0), ESCURO, 0.012); m.caixa((1.72, 0.035, 0.03), (0, 0.70, 0.385), AMARELO, 0.01)
    m.caixa((1.0, 0.075, 0.24), (0, 0.80, -0.17), "detalhe:" + BRANCO, 0.015); m.tubo(0.11, 0.035, (0, 0.7825, 0.01), AMARELO, lados=28)
    m.caixa((1.72, 0.92, 0.03), (0, 1.22, -0.37), "#3A2B52", 0.01)
    for s in (-1, 1):
        for i in range(4):  # a cortina presa dos lados
            m.tubo(0.05 - i * 0.004, 0.90, (s * (0.82 - i * 0.07), 1.21, -0.325), "pintura:" + COR, (0, 0, -s * (2 + i * 4)), lados=10)
        m.caixa((0.06, 0.98, 0.10), (s * 0.87, 1.24, -0.32), AMARELO, 0.015)
    m.caixa((1.82, 0.13, 0.14), (0, 1.68, -0.30), AMARELO, 0.025); m.caixa((1.70, 0.07, 0.02), (0, 1.68, -0.225), "pintura:" + COR, 0.01)
    for i in range(9):
        m.bola(0.022, (-0.76 + i * 0.19, 1.68, -0.21), "#FFF3C4", lados=10, aneis=6)
    m.salvar("loja/comum")

    m, l = base("est_testes", 0.0)
    m.caixa((l, 0.10, 0.045), (0, 0.80, -0.355), "pintura:" + CORES["est_testes"], 0.015)
    for x, w, g in ((-0.50, 0.50, 16), (0.04, 0.56, 0), (0.56, 0.44, -16)):
        tela(m, x, 1.13, -0.27 + abs(x) * 0.03, w, 0.33, ("#16324A", "#123A2C", "#3A1B4A")[int(g == 0) + 2 * int(g < 0)], g); pe(m, x, -0.27, h=0.24)
    for i in range(4):
        m.caixa((0.30 - i * 0.05, 0.016, 0.006), (0.0 - i * 0.02, 1.22 - i * 0.05, -0.245), ("#4BE0C4", BRANCO, AMARELO, "#4BE0C4")[i], 0.002)
    m.caixa((0.20, 0.34, 0.20), (0.76, 0.93, -0.12), ESCURO, 0.018); m.caixa((0.015, 0.28, 0.015), (0.655, 0.93, -0.03), "#4BE0C4", 0.004)
    m.salvar("loja/tecnologia")

    m, l = base("est_estampa", 0.0)
    m.caixa((0.10, 0.44, 0.10), (-0.55, 0.98, -0.28), ESCURO, 0.018); m.caixa((0.36, 0.05, 0.10), (-0.42, 1.18, -0.26), ESCURO, 0.018)  # a prensa aberta atrás
    m.caixa((0.42, 0.07, 0.30), (-0.42, 1.10, -0.22), "pintura:" + CORES["est_estampa"], 0.025, (-24, 0, 0)); m.caixa((0.38, 0.02, 0.27), (-0.42, 1.062, -0.205), METAL, 0.01, (-24, 0, 0)); m.tubo(0.022, 0.30, (-0.42, 1.21, -0.10), ESCURO, (0, 0, 90), lados=10)
    m.caixa((0.95, 0.60, 0.04), (0.28, 1.08, -0.35), "pintura:" + CORES["est_estampa"], 0.02)
    for i, c in enumerate(("#2F6FD6", "#F2B33D", "#1F9D5C")):  # camisetas de mostra
        x = 0.0 + i * 0.29
        m.caixa((0.15, 0.22, 0.03), (x, 1.08, -0.315), c, 0.012); m.caixa((0.24, 0.07, 0.028), (x, 1.155, -0.315), c, 0.012); m.bola(0.035, (x, 1.09, -0.30), BRANCO, (1, 1, 0.3), lados=10, aneis=6)
    for i, c in enumerate((AMARELO, "#D9382E", "#2A2D33")):
        m.tubo(0.030, 0.26, (0.52, 0.795 + 0.002 * i, -0.24 + i * 0.066), c, (0, 0, 90), lados=12)
    m.salvar("loja/comum")

    m, l = base("est_bike", 0.0)
    for s in (-1, 1):
        m.tubo(0.022, 0.90, (s * 0.78, 1.20, -0.33), METAL, lados=10)
    m.tubo(0.022, 1.58, (0, 1.64, -0.33), METAL, (0, 0, 90), lados=10)
    for x in (-0.36, 0.36):  # a bicicleta pendurada
        for k in range(16):
            import math
            a = math.tau * k / 16
            m.caixa((0.095, 0.028, 0.03), (x + math.cos(a) * 0.215, 1.18 + math.sin(a) * 0.215, -0.30), ESCURO, 0.008, (0, 0, math.degrees(a) + 90))
        for k in range(4):
            m.caixa((0.40, 0.006, 0.006), (x, 1.18, -0.30), METAL, 0.002, (0, 0, 45 * k))
        m.tubo(0.03, 0.05, (x, 1.18, -0.30), METAL, (90, 0, 0), lados=10)
    for p, tam, g in (((-0.18, 1.29, -0.30), 0.42, 36), ((0.05, 1.41, -0.30), 0.44, 4), ((0.20, 1.30, -0.30), 0.40, -48), ((-0.03, 1.27, -0.30), 0.30, -66)):
        m.caixa((tam, 0.032, 0.032), p, "pintura:" + CORES["est_bike"], 0.012, (0, 0, g))
    m.caixa((0.16, 0.03, 0.05), (-0.16, 1.47, -0.30), ESCURO, 0.012); m.caixa((0.03, 0.03, 0.26), (0.27, 1.47, -0.26), ESCURO, 0.01)
    m.tubo(0.03, 0.24, (0.72, 0.88, -0.22), "#D9382E", lados=12); m.caixa((0.14, 0.022, 0.03), (0.72, 1.03, -0.22), ESCURO, 0.008)
    m.caixa((0.30, 0.13, 0.15), (-0.66, 0.825, -0.24), "#D9382E", 0.018); m.caixa((0.16, 0.02, 0.02), (-0.66, 0.91, -0.24), METAL, 0.006)
    m.salvar("loja/esportes")

    m, l = base("est_pisada", 0.0)
    m.caixa((0.62, 0.05, 0.17), (-0.44, 0.79, -0.28), ESCURO, 0.016); m.caixa((0.54, 0.012, 0.13), (-0.44, 0.82, -0.28), "#50565F", 0.004)  # miniesteira
    m.tubo(0.016, 0.42, (-0.72, 1.0, -0.33), METAL, lados=8); m.tubo(0.016, 0.42, (-0.16, 1.0, -0.33), METAL, lados=8); m.caixa((0.60, 0.08, 0.05), (-0.44, 1.22, -0.33), "pintura:" + CORES["est_pisada"], 0.02)
    tela(m, 0.34, 1.16, -0.29, 0.62, 0.42, "#123A2C"); pe(m, 0.34, -0.27, h=0.26)
    for x in (0.24, 0.44):  # as pegadas na tela
        m.bola(0.05, (x, 1.21, -0.262), "#4BE0C4", (0.85, 1.25, 0.12), lados=12, aneis=6); m.bola(0.034, (x, 1.085, -0.252), AMARELO, (0.9, 1.0, 0.12), lados=10, aneis=6)
    m.salvar("loja/esportes")

    m, l = base("est_ajustes", 0.60)
    gancho(m, -0.72, 1.28, ("#D9382E", AMARELO, "#2F6FD6", "#1F9D5C", "#2A2D33"))
    m.bola(0.12, (0.06, 1.13, -0.27), "#D9382E", (1.15, 0.85, 0.7)); m.caixa((0.05, 0.10, 0.12), (0.06, 1.16, -0.24), BRANCO, 0.02)
    m.bola(0.085, (0.33, 1.12, -0.26), "#E07A2F", (1, 1, 0.8)); m.bola(0.085, (0.54, 1.12, -0.26), "#F5F5F5", (1, 1, 0.8)); m.caixa((0.52, 0.025, 0.14), (0.43, 1.02, -0.27), "tampo:" + MAD, 0.008)
    m.caixa((0.14, 0.10, 0.16), (0.68, 0.81, -0.22), "#50565F", 0.014); m.caixa((0.14, 0.045, 0.05), (0.68, 0.88, -0.17), METAL, 0.008); m.tubo(0.010, 0.16, (0.68, 0.84, -0.12), METAL, (0, 0, 90), lados=8)
    m.salvar("loja/esportes")

    m, l = base("est_costura", 0.0)
    m.caixa((0.46, 0.045, 0.20), (-0.36, 0.785, -0.24), BRANCO, 0.016); m.caixa((0.11, 0.26, 0.15), (-0.18, 0.92, -0.24), "pintura:" + CORES["est_costura"], 0.035); m.caixa((0.42, 0.11, 0.14), (-0.35, 1.05, -0.24), "pintura:" + CORES["est_costura"], 0.04)
    m.caixa((0.09, 0.15, 0.12), (-0.53, 0.97, -0.24), "pintura:" + CORES["est_costura"], 0.03); m.tubo(0.006, 0.10, (-0.53, 0.86, -0.24), METAL, lados=8); m.tubo(0.055, 0.03, (-0.10, 0.99, -0.24), AMARELO, (0, 0, 90)); m.tubo(0.022, 0.06, (-0.32, 1.13, -0.24), "#D9382E", lados=10)
    m.caixa((0.72, 0.42, 0.035), (0.38, 1.05, -0.34), "tampo:" + MAD_E, 0.014)
    for i in range(12):  # carretéis
        m.tubo(0.030, 0.07, (0.12 + (i % 6) * 0.105, 1.13 - (i // 6) * 0.17, -0.295), ("#D9382E", AMARELO, "#1F9D5C", "#2F6FD6", "#8C4FB0", "#E07A9A")[(i * 5 + i // 6) % 6], lados=10)
    m.salvar("loja/comum")

    m, l = base("est_dobra", 0.0)
    m.caixa((1.72, 0.03, 0.24), (0, 1.02, -0.25), "tampo:" + MAD, 0.012)
    for s in (-1, 0, 1):
        m.caixa((0.035, 0.27, 0.22), (s * 0.84, 0.89, -0.25), "pintura:" + CORES["est_dobra"], 0.01)
    for i in range(6):  # pilhas de dobrados
        x = -0.68 + i * 0.27
        for k in range(2 + i % 3):
            m.caixa((0.20, 0.036, 0.18), (x, 1.055 + k * 0.038, -0.25), ("#D9382E", "#F5F5F5", "#3E5C8A", AMARELO, "#5FA08A", "#E3C197")[(i + k * 2) % 6], 0.014)
    for i in range(4):
        m.caixa((0.19, 0.034, 0.17), (-0.62 + i * 0.41, 0.785, -0.26), ("#8C4FB0", "#E07A9A", "#2A2D33", "#4BA3A0")[i], 0.012); m.caixa((0.18, 0.034, 0.16), (-0.62 + i * 0.41, 0.82, -0.26), ("#F2B33D", "#F5F5F5", "#D9382E", "#E3C197")[i], 0.012)
    m.salvar("loja/roupas")

    m, l = base("est_looks", 0.0)
    m.caixa((0.86, 1.06, 0.05), (0, 1.33, -0.34), "pintura:" + CORES["est_looks"], 0.03); m.caixa((0.72, 0.92, 0.012), (0, 1.33, -0.312), "#CFE3EC", 0.006)  # espelho de camarim
    for s in (-1, 1):
        for k in range(4):
            m.bola(0.030, (s * 0.395, 1.00 + k * 0.22, -0.30), "#FFE9A8", lados=10, aneis=6)
    for k in range(3):
        m.bola(0.030, (-0.22 + k * 0.22, 1.825, -0.30), "#FFE9A8", lados=10, aneis=6)
    for s in (-1, 1):
        m.tubo(0.014, 0.80, (s * 0.74, 1.16, -0.32), METAL, lados=8)
        m.tubo(0.012, 0.28, (s * 0.62, 1.54, -0.32), METAL, (0, 0, 90), lados=8)
        for i, c in enumerate(("#B0305C", "#2F6FD6", AMARELO)):
            m.caixa((0.05, 0.34 + 0.05 * i, 0.16), (s * (0.54 + i * 0.075), 1.33 - 0.025 * i, -0.30), c if s > 0 else ("#5FA08A", "#F5F5F5", "#2A2D33")[i], 0.018)
    m.salvar("loja/roupas")

    m, l = base("est_cosplay", 0.0)  # o provador: cortina aberta, espelho de lâmpadas e os adereços pendurados
    for s in (-1, 1):
        m.tubo(0.022, 1.16, (s * 0.86, 1.34, -0.33), METAL, lados=10)
        for k in range(5):
            m.caixa((0.055, 1.02, 0.05 + 0.02 * (k % 2)), (s * (0.83 - k * 0.052), 1.34, -0.32), ("pintura:" + CORES["est_cosplay"]) if k % 2 else "#6F50B8", 0.02)
    m.tubo(0.024, 1.76, (0, 1.90, -0.33), METAL, (0, 0, 90), lados=10)
    m.caixa((0.80, 1.04, 0.05), (0, 1.30, -0.355), "detalhe:" + AMARELO, 0.03); m.caixa((0.68, 0.92, 0.012), (0, 1.30, -0.326), "#CFE3EC", 0.006)
    for s in (-1, 1):
        for k in range(4):
            m.bola(0.028, (s * 0.37, 0.95 + k * 0.23, -0.315), "#FFE9A8", lados=10, aneis=6)
    m.caixa((0.20, 0.30, 0.035), (-0.60, 0.94, -0.06), "#3E6FD6", 0.03, (-14, 0, 0)); m.bola(0.055, (-0.60, 0.95, -0.030), AMARELO, lados=12, aneis=8)  # escudo
    m.caixa((0.040, 0.44, 0.014), (-0.36, 1.02, -0.10), "#DCE3EA", 0.006, (-12, 0, 8)); m.caixa((0.13, 0.022, 0.03), (-0.345, 0.82, -0.055), AMARELO, 0.008, (-12, 0, 8))  # espada de espuma
    m.tubo(0.125, 0.02, (0.56, 0.775, 0.02), "#2E2456", lados=20); m.tubo(0.085, 0.26, (0.56, 0.91, 0.02), "#2E2456", r2=0.004, lados=18)  # chapéu de mago
    m.tubo(0.088, 0.03, (0.56, 0.80, 0.02), AMARELO, lados=18)
    m.salvar("loja/geek")

    m, l = base("est_pintura", 0.50)
    for i in range(12):  # potes de tinta em degrau
        x, y, z = -0.62 + (i % 6) * 0.105, 0.80 + (i // 6) * 0.07, -0.18 - (i // 6) * 0.09
        m.tubo(0.034, 0.075, (x, y, z), ("#D9382E", AMARELO, "#1F9D5C", "#2F6FD6", "#8C4FB0", "#E07A2F")[(i * 5) % 6], lados=12); m.tubo(0.026, 0.02, (x, y + 0.045, z), BRANCO, lados=10)
    m.caixa((0.64, 0.07, 0.09), (-0.36, 0.795, -0.27), "tampo:" + MAD_E, 0.01)
    m.tubo(0.05, 0.12, (0.16, 0.82, -0.24), "#4BA3E0", lados=14)
    for i in range(4):
        m.tubo(0.007, 0.22, (0.14 + i * 0.014, 0.95, -0.25 + 0.01 * (i % 2)), MAD_E, (0, 0, -9 + i * 6), lados=6)
    for i, c in enumerate(("#D9382E", "#2F6FD6", "#1F9D5C")):  # miniaturas prontas
        x = 0.36 + i * 0.15
        m.tubo(0.05, 0.02, (x, 1.10, -0.28), ESCURO, lados=12); m.caixa((0.055, 0.09, 0.04), (x, 1.155, -0.28), c, 0.014); m.bola(0.032, (x, 1.225, -0.28), "#F2C9A0", lados=10, aneis=6); m.caixa((0.010, 0.13, 0.010), (x + 0.045, 1.18, -0.27), METAL, 0.003)
    m.caixa((0.52, 0.025, 0.13), (0.51, 1.08, -0.28), "tampo:" + MAD, 0.008)
    m.salvar("loja/geek")

    m, l = base("est_cartas", 0.54)
    for i in range(8):  # cartas emolduradas
        x, y = -0.58 + (i % 4) * 0.155, 1.20 - (i // 4) * 0.21
        m.caixa((0.125, 0.18, 0.018), (x, y, -0.315), ("#8C4FB0", AMARELO, "#2F6FD6", "#D9382E")[(i + i // 4) % 4], 0.010); m.caixa((0.095, 0.085, 0.008), (x, y + 0.025, -0.304), "#FFF8EE", 0.004)
    m.tubo(0.014, 0.30, (0.30, 0.91, -0.27), METAL, lados=8); m.tubo(0.012, 0.22, (0.30, 1.06, -0.23), METAL, (70, 0, 0), lados=8); m.tubo(0.075, 0.022, (0.30, 1.085, -0.20), ESCURO, (15, 0, 0)); m.tubo(0.060, 0.026, (0.30, 1.085, -0.20), "vidro:#BFE6F5", (15, 0, 0))
    m.caixa((0.22, 0.30, 0.16), (0.62, 0.91, -0.24), "#2A2D33", 0.014)
    for i in range(3):
        m.caixa((0.18, 0.07, 0.02), (0.62, 0.82 + i * 0.09, -0.155), AMARELO, 0.008)
    m.salvar("loja/geek")

    m, l = base("est_campeonato", 0.72)
    m.caixa((1.2, 0.16, 0.03), (0, 1.36, -0.31), "#2A2D33", 0.012)
    for i in range(9):
        m.bola(0.022, (-0.52 + i * 0.13, 1.36, -0.29), (AMARELO, "#4BE0C4")[i % 2], lados=8, aneis=5)
    m.tubo(0.075, 0.04, (0, 0.98, -0.27), "#8F6038"); m.tubo(0.02, 0.08, (0, 1.03, -0.27), AMARELO, lados=10); m.bola(0.085, (0, 1.14, -0.27), AMARELO, (1, 0.95, 1)); m.tubo(0.085, 0.03, (0, 1.19, -0.27), "#FFE08A")  # taça
    m.caixa((0.24, 0.20, 0.20), (0, 0.86, -0.27), "tampo:" + MAD, 0.014)
    for s, c in ((-1, "#D9382E"), (1, "#2F6FD6")):  # os dois lados da mesa
        m.caixa((0.42, 0.40, 0.02), (s * 0.60, 1.08, -0.315), c, 0.016); m.bola(0.075, (s * 0.60, 1.09, -0.30), BRANCO, (1, 1, 0.25), lados=12, aneis=6)
        for k in range(3):
            m.caixa((0.075, 0.012, 0.11), (s * (0.50 + k * 0.10), 0.768 + k * 0.004, -0.22), "#8C4FB0", 0.004, (0, s * (-12 + k * 10), 0))
    m.salvar("loja/geek")


if __name__ == "__main__":
    dados()
    if "modelos" in sys.argv:
        modelos()
