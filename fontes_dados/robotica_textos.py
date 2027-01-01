"""Os textos da oficina de robôs em português, inglês e espanhol (robotica.py grava data/textos/robotica_<idioma>.json)."""
T = {}


def t(chave, pt, en, es):
    assert chave not in T or T[chave] == (pt, en, es), chave
    T[chave] = (pt, en, es)


def varios(prefixo, d):
    for k, v in d.items():
        t(prefixo + k, *v)


t("obj_est_robotica", "Estação de robótica", "Robotics station", "Estación de robótica")
varios("sv_", {
    "robo_brinquedo": ("Robô de brinquedo", "Toy robot", "Robot de juguete"),
    "robo_brinquedo_desc": ("Abre o robozinho, religa os fios e ensaia os passos dele.", "Open the little robot, rewire it and rehearse its steps.", "Abre el robotito, reconecta los cables y ensaya sus pasos."),
    "robo_brinquedo_fala": ("Ele dançava a casa inteira e agora só fica olhando pra parede!", "It used to dance all over the house and now it just stares at the wall!", "¡Bailaba por toda la casa y ahora solo mira la pared!"),
    "braco_mecanico": ("Calibrar braço mecânico", "Calibrate a robotic arm", "Calibrar un brazo mecánico"),
    "braco_mecanico_desc": ("Solda a junta, religa os motores e acerta a força até parar de tremer.", "Solder the joint, rewire the motors and tune the force until it stops shaking.", "Suelda la junta, reconecta los motores y ajusta la fuerza hasta que deje de temblar."),
    "braco_mecanico_fala": ("O braço da escola técnica derruba tudo que pega.", "The tech school's arm drops everything it grabs.", "El brazo de la escuela técnica tira todo lo que agarra."),
})
varios("evo_a_", {
    "robo_pronto": ("Robô novo montado", "New robot built", "Robot nuevo armado"), "robo_vendido": ("Robô vendido", "Robot sold", "Robot vendido"),
    "robo_prova": ("Robô testado", "Robot tested", "Robot probado"), "robo_torneio": ("Vitória na liga de robôs", "Robot league win", "Victoria en la liga de robots"),
    "robo_clube": ("Rival do clube secreto vencido", "Secret club rival beaten", "Rival del club secreto vencido"), "sucata": ("Sucata vasculhada", "Scrap pile searched", "Chatarra revisada"),
})
varios("rob_tipo_", {
    "motor": ("Motor", "Motor", "Motor"), "roda": ("Roda", "Wheel", "Rueda"), "engrenagem": ("Engrenagem", "Gear", "Engranaje"), "sensor": ("Sensor", "Sensor", "Sensor"),
    "bateria": ("Bateria", "Battery", "Batería"), "placa": ("Placa", "Board", "Placa"), "cabo": ("Cabo", "Cable", "Cable"), "estrutura": ("Estrutura", "Frame", "Estructura"),
    "braco": ("Braço", "Arm", "Brazo"), "camera": ("Câmera", "Camera", "Cámara"), "controlador": ("Controlador", "Controller", "Controlador"), "atuador": ("Atuador", "Actuator", "Actuador"),
})
varios("rob_lugar_", {
    "base": ("Rodas", "Wheels", "Ruedas"), "motor": ("Motores", "Motors", "Motores"), "engrenagem": ("Engrenagens", "Gears", "Engranajes"), "bateria": ("Bateria", "Battery", "Batería"),
    "cerebro": ("Cérebro", "Brain", "Cerebro"), "cabo": ("Fiação", "Wiring", "Cableado"), "carcaca": ("Carcaça", "Shell", "Carcasa"), "sensor": ("Sensor", "Sensor", "Sensor"), "ferramenta": ("Ferramenta", "Tool", "Herramienta"),
})
varios("rob_p_", {
    "roda_pequena": ("Rodinhas de carrinho", "Toy-car wheels", "Rueditas de carrito"), "roda_grande": ("Rodas grandes", "Big wheels", "Ruedas grandes"), "roda_esteira": ("Esteiras de borracha", "Rubber tracks", "Orugas de goma"),
    "roda_omni": ("Rodas de rolete", "Roller wheels", "Ruedas de rodillos"), "roda_chiclete": ("Rodas Chiclete", "Bubblegum Wheels", "Ruedas Chicle"),
    "motor_brinquedo": ("Motorzinho de brinquedo", "Toy motor", "Motorcito de juguete"), "motor_passo": ("Motor de passo", "Stepper motor", "Motor paso a paso"), "motor_forte": ("Motor de força", "Torque motor", "Motor de fuerza"),
    "motor_corrida": ("Motor de corrida", "Racing motor", "Motor de carrera"), "motor_trovao": ("Motor Trovão", "Thunder Motor", "Motor Trueno"),
    "eng_simples": ("Engrenagem simples", "Plain gears", "Engranaje simple"), "eng_forca": ("Redução de força", "Torque gears", "Reducción de fuerza"), "eng_longa": ("Relação longa", "Long gears", "Relación larga"), "eng_cristal": ("Engrenagem de Cristal", "Crystal Gears", "Engranaje de Cristal"),
    "bat_pilhas": ("Três pilhas", "Three batteries", "Tres pilas"), "bat_litio": ("Bateria de lítio", "Lithium battery", "Batería de litio"), "bat_blocao": ("Baterião de moto", "Motorbike battery", "Batería de moto"), "bat_solar": ("Bateria Solar", "Solar Battery", "Batería Solar"),
    "placa_basica": ("Placa básica", "Basic board", "Placa básica"), "placa_dupla": ("Placa dupla", "Dual board", "Placa doble"), "ctrl_central": ("Controlador central", "Central controller", "Controlador central"), "ctrl_vagalume": ("Cérebro Vaga-lume", "Firefly Brain", "Cerebro Luciérnaga"),
    "cabo_remendo": ("Fio remendado", "Patched wire", "Cable remendado"), "cabo_flex": ("Cabo flexível", "Flexible cable", "Cable flexible"), "cabo_prata": ("Cabo de Prata", "Silver Cable", "Cable de Plata"),
    "car_papelao": ("Casca de papelão", "Cardboard shell", "Carcasa de cartón"), "car_plastico": ("Casca de plástico", "Plastic shell", "Carcasa de plástico"), "car_bolha": ("Casca bolha", "Bubble shell", "Carcasa burbuja"),
    "car_aluminio": ("Casca de alumínio", "Aluminum shell", "Carcasa de aluminio"), "car_aco": ("Blindagem de aço", "Steel armor", "Blindaje de acero"), "car_carbono": ("Casca de Carbono", "Carbon Shell", "Carcasa de Carbono"),
    "sen_toque": ("Sensor de toque", "Touch sensor", "Sensor de toque"), "sen_ultra": ("Sensor de eco", "Echo sensor", "Sensor de eco"), "sen_linha": ("Sensor de linha", "Line sensor", "Sensor de línea"),
    "cam_olhao": ("Câmera olhão", "Big-eye camera", "Cámara ojón"), "cam_coruja": ("Câmera Coruja", "Owl Camera", "Cámara Búho"),
    "braco_garra": ("Garra", "Claw", "Garra"), "braco_ima": ("Braço de ímã", "Magnet arm", "Brazo imán"), "braco_bandeja": ("Bandeja", "Tray", "Bandeja"), "braco_polvo": ("Braço Polvo", "Octopus Arm", "Brazo Pulpo"),
    "atu_pa": ("Pá de empurrar", "Pushing plow", "Pala de empujar"), "atu_mola": ("Martelo de mola", "Spring hammer", "Martillo de resorte"), "atu_aspirador": ("Boca de aspirador", "Vacuum mouth", "Boca de aspiradora"),
})
varios("rob_a_", {
    "velocidade": ("Velocidade", "Speed", "Velocidad"), "forca": ("Força", "Strength", "Fuerza"), "resistencia": ("Resistência", "Toughness", "Resistencia"),
    "autonomia": ("Autonomia", "Battery life", "Autonomía"), "precisao": ("Precisão", "Precision", "Precisión"), "estabilidade": ("Estabilidade", "Stability", "Estabilidad"),
})
varios("rob_c_", {
    "velocidade": ("veloc.", "speed", "veloc."), "forca": ("força", "strength", "fuerza"), "resistencia": ("resist.", "tough.", "resist."), "autonomia": ("auton.", "battery", "auton."), "precisao": ("precis.", "precis.", "precis."), "estabilidade": ("estab.", "stab.", "estab."),
    "bateria": ("A bateria acabou no meio. Uma bateria maior, ou um motor que gaste menos, aguenta até o fim.", "The battery died midway. A bigger battery, or a thriftier motor, would last to the end.", "La batería se acabó a la mitad. Una batería más grande, o un motor que gaste menos, aguanta hasta el final."),
    "dano": ("Apanhou demais e ficou lento. Uma carcaça mais dura aguenta a pancada, mas pesa.", "It took too many hits and slowed down. A tougher shell takes the blows, but it's heavy.", "Recibió demasiados golpes y quedó lento. Una carcasa más dura aguanta, pero pesa."),
    "toques": ("Esbarrou bastante. Cérebro e sensor melhores deixam a direção mais firme.", "Lots of bumps. A better brain and sensor make steering steadier.", "Chocó bastante. Un cerebro y un sensor mejores dan una dirección más firme."),
    "fraco": ("O rival empurra mais forte. Motor de força, engrenagem de redução e esteira mudam essa briga.", "The rival pushes harder. A torque motor, torque gears and tracks change this fight.", "El rival empuja más fuerte. Motor de fuerza, engranaje de reducción y orugas cambian esta pelea."),
    "empurrado": ("Força você tem. Tente ficar no meio e empurrar o rival de lado.", "You have the strength. Try holding the middle and pushing the rival from the side.", "Fuerza tienes. Intenta quedarte en el centro y empujar al rival de lado."),
    "lento": ("O rival é mais veloz. Rodas grandes, motor de corrida ou relação longa ajudam, e gastam bateria.", "The rival is faster. Big wheels, a racing motor or long gears help, and drain the battery.", "El rival es más veloz. Ruedas grandes, motor de carrera o relación larga ayudan, y gastan batería."),
    "pilotagem": ("O robô dá conta. Faltou caminho: menos curva aberta e menos esbarrão.", "The robot is good enough. Mind the route: tighter turns, fewer bumps.", "El robot alcanza. Faltó camino: menos curvas abiertas y menos choques."),
    "bom": ("Boa! A montagem combinou com a prova.", "Nice! The build suited the event.", "¡Bien! El armado combinó con la prueba."),
})
varios("rob_faz_", {
    "borda": ("Sente a beira: no sumô freia antes de cair.", "Feels the edge: brakes before falling in sumo.", "Siente el borde: en el sumo frena antes de caer."),
    "linha": ("Segue a linha: na corrida anda bem mais reto.", "Follows the line: drives much straighter in races.", "Sigue la línea: en la carrera va mucho más derecho."),
    "mira": ("Enxerga as caixas: pega de mais longe e de lado.", "Sees the boxes: grabs from farther and from the side.", "Ve las cajas: agarra de más lejos y de lado."),
    "tudo": ("Sente a beira, segue a linha e enxerga as caixas.", "Feels the edge, follows the line and sees the boxes.", "Siente el borde, sigue la línea y ve las cajas."),
})
varios("rob_acao_", {
    "pega": ("Pega e carrega até {n} de uma vez.", "Grabs and carries up to {n} at once.", "Agarra y carga hasta {n} a la vez."),
    "empurra": ("Dá um empurrão reforçado por um instante.", "Gives a boosted shove for a moment.", "Da un empujón reforzado por un instante."),
    "mola": ("Martelada que joga longe; na reta, dá um pulo pra frente.", "A hammer blow that sends things flying; on straights, a leap forward.", "Un martillazo que lanza lejos; en recta, da un salto adelante."),
    "aspira": ("Aspira o pó por onde passa.", "Vacuums up dust as it goes.", "Aspira el polvo por donde pasa."),
})
varios("rob_aba_", {"montar": ("Montar", "Build", "Armar"), "pecas": ("Peças", "Parts", "Piezas"), "pedidos": ("Pedidos", "Orders", "Pedidos"), "provas": ("Testes", "Tests", "Pruebas"), "liga": ("Liga", "League", "Liga"), "clube": ("Clube", "Club", "Club")})
varios("rob_", {
    "titulo": ("Oficina {marca}", "{marca} Workshop", "Taller {marca}"), "marca_padrao": ("Faísca", "Sparky", "Chispa"), "nome_padrao": ("Robô {n}", "Robot {n}", "Robot {n}"), "servicos": ("Consertos", "Repairs", "Arreglos"),
    "kit": ("Chegou um kit de peças simples: dá pra montar o primeiro robô agora.", "A starter kit of simple parts arrived: you can build your first robot now.", "Llegó un kit de piezas simples: ya puedes armar tu primer robot."),
    "novo": ("Novo robô", "New robot", "Robot nuevo"), "desmanchar": ("Desmanchar", "Take apart", "Desarmar"), "vazio": ("Falta encaixar", "Needs a part", "Falta encajar"), "vazio_livre": ("Nada (opcional)", "None (optional)", "Nada (opcional)"),
    "faltam": ("Pra ele andar ainda falta: {lista}.", "Before it can move it still needs: {lista}.", "Para que ande todavía falta: {lista}."), "incompleto": ("Este robô ainda não está completo. Termine de montar pra ele andar.", "This robot isn't complete yet. Finish building it so it can move.", "Este robot aún no está completo. Termina de armarlo para que ande."),
    "resumo": ("{kg} kg  ·  até {v} m/s  ·  {s} s de bateria", "{kg} kg  ·  up to {v} m/s  ·  {s} s of battery", "{kg} kg  ·  hasta {v} m/s  ·  {s} s de batería"),
    "escolha": ("Guardadas pra {lugar}", "In stock for {lugar}", "Guardadas para {lugar}"), "tirar": ("Tirar: {peca}", "Remove: {peca}", "Quitar: {peca}"), "igual": ("dá no mesmo", "no change", "da igual"),
    "sem_peca": ("Nenhuma outra peça guardada serve aqui.", "No other part in stock fits here.", "Ninguna otra pieza guardada sirve aquí."), "ir_pecas": ("Procurar peças", "Find parts", "Buscar piezas"),
    "estoque": ("Guardadas ({n})", "In stock ({n})", "Guardadas ({n})"), "estoque_vazio": ("Nenhuma peça solta. Sucata, consertos e usados rendem peças.", "No loose parts. Scrap, repairs and used items yield parts.", "Ninguna pieza suelta. Chatarra, arreglos y usados rinden piezas."),
    "reformar": ("Reformar\nR$ {v}", "Fix up\nR$ {v}", "Reparar\nR$ {v}"), "vender_por": ("Vender\nR$ {v}", "Sell\nR$ {v}", "Vender\nR$ {v}"), "sem_dinheiro": ("O dinheiro não dá.", "Not enough money.", "No alcanza el dinero."),
    "descarte": ("Caixa de descarte", "Discard box", "Caja de descarte"), "descarte_sub": ("O que os fregueses deixaram pra trás hoje.", "What customers left behind today.", "Lo que los clientes dejaron hoy."), "abrir": ("Abrir", "Open", "Abrir"),
    "desmontar": ("Desmontar: {nome}", "Dismantle: {nome}", "Desarmar: {nome}"), "desmontar_sub": ("Inteiro vale R$ {v}. Desmontado rende {n} peças.", "Worth R$ {v} whole. Dismantled, it yields {n} parts.", "Entero vale R$ {v}. Desarmado rinde {n} piezas."), "bt_desmontar": ("Desmontar", "Dismantle", "Desarmar"),
    "desmontou": ("Saiu dali: {lista}.", "Out of it came: {lista}.", "De ahí salió: {lista}."), "sobrou": ("Sobrou do conserto: {peca}.", "Left over from the repair: {peca}.", "Sobró del arreglo: {peca}."),
    "usadas": ("Usadas de hoje", "Used today", "Usadas de hoy"), "novas": ("Novas, do fornecedor", "New, from the supplier", "Nuevas, del proveedor"), "comprada": ("Vendida", "Sold", "Vendida"), "rara": ("Rara", "Rare", "Rara"), "conserva": ("Estado: {n}%", "Condition: {n}%", "Estado: {n}%"),
    "vasculhar": ("Vasculhar a sucata", "Search the scrap pile", "Revisar la chatarra"), "sucata_perto": ("Tem um monte de sucata por aqui. Pode sair peça boa dali!", "There's a scrap pile around here. Good parts might be in it!", "Hay un montón de chatarra por aquí. ¡Puede salir una buena pieza!"),
    "sucata_titulo": ("Sucata", "Scrap pile", "Chatarra"), "sucata_como": ("Você só tem {n} mãos: escolha as {n} peças que mais ajudam.", "You only have {n} hands: pick the {n} most useful parts.", "Solo tienes {n} manos: elige las {n} piezas que más ayudan."), "sucata_levar": ("Levar {n} de {t}", "Take {n} of {t}", "Llevar {n} de {t}"),
    "marca": ("Nome da marca", "Brand name", "Nombre de la marca"), "marca_1": ("Ninguém conhece", "Unknown", "Nadie la conoce"), "marca_2": ("Falada na rua", "Talk of the street", "Conocida en la calle"), "marca_3": ("Querida do bairro", "Neighborhood favorite", "Querida del barrio"),
    "marca_4": ("Famosa na cidade", "City famous", "Famosa en la ciudad"), "marca_5": ("Lenda da robótica", "Robotics legend", "Leyenda de la robótica"), "marca_subiu": ("A marca {marca} agora é: {nivel}!", "{marca} is now: {nivel}!", "¡La marca {marca} ahora es: {nivel}!"),
    "vendidos": ("{n} vendidos", "{n} sold", "{n} vendidos"), "encomendas": ("Encomendas", "Orders", "Encargos"), "enc_titulo": ("{quem} quer: {funcao}", "{quem} wants: {funcao}", "{quem} quiere: {funcao}"), "enc_cor": ("nesta cor paga mais", "pays extra in this color", "en este color paga más"),
    "enc_prazo": ("Faltam {n} dias", "{n} days left", "Faltan {n} días"), "enc_falta": ("Nenhum robô serve", "No robot fits yet", "Ningún robot sirve"), "entregar": ("Entregar {nome}", "Deliver {nome}", "Entregar {nome}"), "entregou": ("{quem} adorou o {nome}: R$ {v}!", "{quem} loved {nome}: R$ {v}!", "A {quem} le encantó {nome}: ¡R$ {v}!"),
    "vitrine": ("Vender com a sua marca (interessados hoje: {n})", "Sell under your brand (interested today: {n})", "Vender con tu marca (interesados hoy: {n})"), "vitrine_como": ("Robô de casa testado vira produto: negocie o preço com quem se interessou.", "A tested household robot becomes a product: haggle with whoever is interested.", "Un robot de casa probado se vuelve producto: negocia el precio con el interesado."),
    "serve_pra": ("Serve de: {lista}", "Works as: {lista}", "Sirve de: {lista}"), "nao_serve": ("Ainda não cumpre nenhuma função de casa. Veja o que as encomendas pedem e teste o robô.", "It doesn't fill any household role yet. Check what the orders ask for and test the robot.", "Todavía no cumple ninguna función de casa. Mira qué piden los encargos y prueba el robot."),
    "vender": ("Negociar · R$ {v}", "Negotiate · R$ {v}", "Negociar · R$ {v}"), "vendeu": ("{nome} vendido por R$ {v}!", "{nome} sold for R$ {v}!", "¡{nome} vendido por R$ {v}!"), "voltar": ("Voltar", "Back", "Volver"),
    "pede_acao_pega": ("Pega coisas", "Grabs things", "Agarra cosas"), "pede_acao_aspira": ("Aspira o pó", "Vacuums dust", "Aspira el polvo"), "pede_faz_mira": ("Câmera que enxerga objetos", "Camera that sees objects", "Cámara que ve objetos"), "pede_camera": ("Tem câmera", "Has a camera", "Tiene cámara"), "pede_prova": ("Teste {prova}: {n}+", "{prova} test: {n}+", "Prueba {prova}: {n}+"),
    "com_qual": ("Com qual robô?", "Which robot?", "¿Con qué robot?"), "testar": ("Testar", "Test", "Probar"), "melhor": ("Melhor nota: {n}", "Best score: {n}", "Mejor nota: {n}"), "sem_teste": ("Ainda não testado com esta montagem", "Not tested with this build yet", "Aún no probado con este armado"),
    "de_novo": ("De novo", "Again", "Otra vez"), "ajustar": ("Mexer no robô", "Tweak the robot", "Ajustar el robot"), "peca_gasta": ("Tem peça gasta no robô: reforme ou troque.", "The robot has a worn part: fix it up or replace it.", "El robot tiene una pieza gastada: repárala o cámbiala."),
    "m_topo": ("Mais rápido", "Top speed", "Más rápido"), "m_dano": ("Estrago", "Damage", "Daño"), "m_toques": ("Esbarrões", "Bumps", "Choques"), "bateria": ("Bateria", "Battery", "Batería"), "inteiro": ("Inteiro", "Health", "Entero"),
    "desafiar": ("Desafiar · ganha R$ {v}", "Challenge · win R$ {v}", "Desafiar · gana R$ {v}"), "treino": ("Treinar (sem prêmio)", "Practice (no prize)", "Entrenar (sin premio)"), "taxa": ("Inscrição: R$ {v}", "Entry fee: R$ {v}", "Inscripción: R$ {v}"), "trancado": ("Vença o anterior", "Beat the previous one", "Vence al anterior"),
    "premio": ("Prêmio", "Prize", "Premio"), "ganhou_peca": ("Peça ganha", "Part won", "Pieza ganada"), "fama": ("Fama no clube", "Club fame", "Fama en el club"), "dica_perdeu": ("{quem} levou essa. Mexa no robô e tente de novo.", "{quem} took this one. Tweak the robot and try again.", "{quem} ganó esta. Ajusta el robot e inténtalo otra vez."),
    "ja": ("JÁ!", "GO!", "¡YA!"), "venceu": ("Vitória!", "Victory!", "¡Victoria!"), "perdeu": ("Não foi dessa vez", "Not this time", "No fue esta vez"), "fim_teste": ("Nota {n}", "Score {n}", "Nota {n}"),
    "bt_pega": ("PEGAR", "GRAB", "AGARRAR"), "bt_solta": ("SOLTAR", "DROP", "SOLTAR"), "bt_empurra": ("EMPURRAR", "SHOVE", "EMPUJAR"), "bt_mola": ("MARTELO", "HAMMER", "MARTILLO"),
    "dica_toque": ("Arraste o dedo em qualquer lugar pra dirigir.", "Drag your finger anywhere to steer.", "Arrastra el dedo en cualquier lugar para manejar."), "dica_teclas": ("WASD ou setas dirigem; ou segure o mouse pra onde ele deve ir.", "WASD or arrows steer; or hold the mouse where it should go.", "WASD o flechas manejan; o mantén el ratón hacia donde debe ir."),
    "dica_acao_pega": ("E / Espaço: pegar e soltar.", "E / Space: grab and drop.", "E / Espacio: agarrar y soltar."), "dica_acao_empurra": ("E / Espaço: empurrão.", "E / Space: shove.", "E / Espacio: empujón."), "dica_acao_mola": ("E / Espaço: martelo.", "E / Space: hammer.", "E / Espacio: martillo."),
    "dica_pista": ("Corra na reta, costure os cones e leve o caixote até o círculo.", "Race down the straight, weave the cones and take the crate to the circle.", "Corre en la recta, zigzaguea los conos y lleva el cajón al círculo."), "dica_casa": ("Limpe o pó sem esbarrar nos móveis.", "Clean up the dust without bumping the furniture.", "Limpia el polvo sin chocar con los muebles."),
    "dica_vigia": ("Ronda: passe por todos os pontos amarelos sem esbarrar.", "Patrol: reach every yellow spot without bumping.", "Ronda: pasa por todos los puntos amarillos sin chocar."), "dica_entrega": ("Leve as caixas pro círculo azul. A dourada vale 3, a pesada vale 2.", "Take the boxes to the blue circle. Gold is worth 3, heavy is worth 2.", "Lleva las cajas al círculo azul. La dorada vale 3, la pesada vale 2."),
    "dica_corrida": ("Duas voltas. Fora da pista ele anda devagar; na poça, escorrega.", "Two laps. Off the track it crawls; on a puddle, it slides.", "Dos vueltas. Fuera de la pista va lento; en el charco, resbala."), "dica_sumo": ("Empurre o rival pra fora do ringue. Melhor de três.", "Push the rival out of the ring. Best of three.", "Empuja al rival fuera del ring. Al mejor de tres."),
    "placar_sumo": ("{a} x {b}  ·  {n}ª luta", "{a} x {b}  ·  Round {n}", "{a} x {b}  ·  Ronda {n}"), "placar_corrida": ("Volta {n}/{t}  ·  {p}º lugar", "Lap {n}/{t}  ·  Position {p}", "Vuelta {n}/{t}  ·  {p}.º lugar"), "placar_volta": ("Volta {n}/{t}", "Lap {n}/{t}", "Vuelta {n}/{t}"),
    "placar_entrega": ("Você {a}  x  {b} Rival", "You {a}  x  {b} Rival", "Tú {a}  x  {b} Rival"), "placar_caixas": ("Caixas {n}/{t}", "Boxes {n}/{t}", "Cajas {n}/{t}"), "placar_casa": ("Pó {n}/{t}", "Dust {n}/{t}", "Polvo {n}/{t}"), "placar_ronda": ("Ronda {n}/{t}", "Patrol {n}/{t}", "Ronda {n}/{t}"), "placar_pista": ("Pista de testes", "Test track", "Pista de pruebas"),
    "tarefa_reta": ("Velocidade na reta", "Speed on the straight", "Velocidad en la recta"), "tarefa_cones": ("Costurar os cones", "Weave the cones", "Zigzag en los conos"), "tarefa_caixa": ("Caixote no círculo", "Crate in the circle", "Cajón en el círculo"), "tarefa_bateria": ("Sobra de bateria", "Battery left", "Batería restante"),
    "convite_chegou": ("Um bilhete por baixo da porta... Veja na estação de robótica.", "A note under the door... Check the robotics station.", "Una nota bajo la puerta... Mira en la estación de robótica."), "convite_titulo": ("Você foi convidado", "You are invited", "Estás invitado"),
    "convite": ("“Vimos seus robôs. Tem um lugar onde os melhores se enfrentam longe da plateia de sempre. Procure a porta de aço com um raio amarelo. Traga peças boas.”", "“We've seen your robots. There's a place where the best face off far from the usual crowd. Look for the steel door with a yellow bolt. Bring good parts.”", "“Vimos tus robots. Hay un lugar donde los mejores se enfrentan lejos del público de siempre. Busca la puerta de acero con un rayo amarillo. Trae buenas piezas.”"),
    "pista": ("Pista: a porta fica a uns {n} m daqui: {lugar}.", "Clue: the door is about {n} m from here: {lugar}.", "Pista: la puerta está a unos {n} m de aquí: {lugar}."), "porta_perto": ("Uma porta de aço com um raio amarelo... é aqui!", "A steel door with a yellow bolt... this is it!", "Una puerta de acero con un rayo amarillo... ¡es aquí!"),
    "porta_entrar": ("Bater na porta do raio", "Knock on the bolt door", "Tocar la puerta del rayo"), "porta_fechada": ("!Trancada por dentro", "!Locked from the inside", "!Cerrada por dentro"), "clube_achou": ("Você achou o Clube do Curto-Circuito!", "You found the Short-Circuit Club!", "¡Encontraste el Club del Cortocircuito!"),
    "clube_nome": ("Clube do Curto-Circuito", "Short-Circuit Club", "Club del Cortocircuito"), "clube_fama": ("Fama: {n}. Aqui vale a montagem e o braço: cada um desafia quem vem depois.", "Fame: {n}. Here it's all build and driving: beat one to face the next.", "Fama: {n}. Aquí cuentan el armado y el manejo: vence a uno para enfrentar al siguiente."),
    "clube_escuro": ("Alguém observa você do escuro.", "Someone watches you from the dark.", "Alguien te observa desde la oscuridad."), "clube_desafiar": ("Aceitar o desafio", "Accept the challenge", "Aceptar el desafío"), "clube_amanha": ("Revanche só amanhã", "Rematch tomorrow", "Revancha mañana"),
    "clube_placar": ("Está {a} a {b}. A próxima prova é: {prova}.", "It's {a} to {b}. Next event: {prova}.", "Va {a} a {b}. La próxima prueba es: {prova}."), "proxima": ("Próxima prova", "Next event", "Próxima prueba"),
    "clube_solda": ("Meu robô cozinha os novatos em fogo alto.", "My robot cooks rookies on high heat.", "Mi robot cocina novatos a fuego alto."), "clube_bobina": ("Se piscar, perdeu a largada, o meio e o fim.", "Blink and you miss the start, the middle and the end.", "Si parpadeas, te pierdes la salida, el medio y el final."),
    "clube_nina": ("Uma caixa de cada vez, e todas pra mim.", "One box at a time, and all of them mine.", "Una caja a la vez, y todas para mí."), "clube_valvula": ("Devagar se vai ao longe. E se empurra o adversário mais longe ainda.", "Slow and steady goes far. And pushes the opponent even farther.", "Despacio se llega lejos. Y se empuja al rival más lejos todavía."),
    "clube_faiscas": ("Uma corre, a outra derruba. Adivinhe quem é quem.", "One races, the other topples. Guess who is who.", "Una corre, la otra derriba. Adivina quién es quién."), "clube_mascarada": ("Construí este clube esperando alguém como você. Mostre tudo.", "I built this club waiting for someone like you. Show me everything.", "Construí este club esperando a alguien como tú. Muéstralo todo."),
    "posto_1": ("Novato", "Rookie", "Principiante"), "posto_2": ("Aprendiz de faísca", "Spark apprentice", "Aprendiz de chispa"), "posto_3": ("Mão de solda", "Solder hand", "Mano de soldadura"), "posto_4": ("Mestre do curto", "Short-circuit master", "Maestro del corto"), "posto_5": ("Lenda do porão", "Basement legend", "Leyenda del sótano"),
})
varios("rob_prova_", {
    "pista": ("Pista de testes", "Test track", "Pista de pruebas"), "pista_d": ("Reta, cones e um caixote pesado: mede velocidade, precisão, força e bateria.", "A straight, cones and a heavy crate: measures speed, precision, strength and battery.", "Recta, conos y un cajón pesado: mide velocidad, precisión, fuerza y batería."),
    "casa": ("Casa", "House", "Casa"), "casa_d": ("Uma sala com móveis. Com aspirador ele limpa o pó; sem, faz a ronda.", "A furnished living room. With a vacuum it cleans; without one, it patrols.", "Una sala con muebles. Con aspiradora limpia; sin ella, hace la ronda."),
    "entrega": ("Entrega", "Delivery", "Entrega"), "entrega_d": ("Leve as caixas até o círculo antes do tempo acabar.", "Take the boxes to the circle before time runs out.", "Lleva las cajas al círculo antes de que acabe el tiempo."),
    "corrida": ("Corrida", "Race", "Carrera"), "corrida_d": ("Duas voltas com cones, poças e curva fechada.", "Two laps with cones, puddles and tight turns.", "Dos vueltas con conos, charcos y curvas cerradas."), "sumo": ("Sumô", "Sumo", "Sumo"),
})
varios("rob_f_", {
    "aspirador": ("Robô aspirador", "Vacuum robot", "Robot aspirador"), "aspirador_fala": ("Meu gato solta pelo por três gatos.", "My cat sheds like three cats.", "Mi gato suelta pelo por tres gatos."),
    "auxiliar": ("Robô auxiliar", "Helper robot", "Robot auxiliar"), "auxiliar_fala": ("Quero um que ache meus óculos e traga até mim.", "I want one that finds my glasses and brings them over.", "Quiero uno que encuentre mis lentes y me los traiga."),
    "organizador": ("Robô organizador", "Tidying robot", "Robot organizador"), "organizador_fala": ("Três crianças, mil brinquedos no chão. Socorro.", "Three kids, a thousand toys on the floor. Help.", "Tres niños, mil juguetes en el suelo. Socorro."),
    "transporte": ("Robô de transporte", "Carrier robot", "Robot de transporte"), "transporte_fala": ("Minhas costas não aguentam mais saco de ração.", "My back can't take another bag of pet food.", "Mi espalda no aguanta más bolsas de alimento."),
    "vigia": ("Robô vigia", "Watch robot", "Robot vigía"), "vigia_fala": ("Alguém come meu bolo de madrugada. Preciso saber quem.", "Someone eats my cake at night. I need to know who.", "Alguien se come mi pastel de madrugada. Necesito saber quién."),
})
varios("lab_", {
    "robotica": ("Oficina de robôs: abrir em…", "Robot workshop: open at…", "Taller de robots: abrir en…"), "robo_prova": ("Testar um robô agora…", "Test a robot now…", "Probar un robot ahora…"), "robo_rival": ("Disputar com qualquer rival…", "Face any rival…", "Competir con cualquier rival…"),
    "robo_pecas": ("Ganhar peças de robô…", "Get robot parts…", "Ganar piezas de robot…"), "robo_todas": ("Uma de cada", "One of each", "Una de cada"), "robo_raras": ("Só as raras", "Rare ones only", "Solo las raras"), "robo_marca": ("Subir a marca de robôs", "Raise the robot brand", "Subir la marca de robots"),
    "robo_convite": ("Receber o convite do clube", "Get the club invitation", "Recibir la invitación del club"), "robo_porta": ("Ir até a porta do clube", "Go to the club door", "Ir a la puerta del club"), "robo_sucata": ("Ir até um monte de sucata", "Go to a scrap pile", "Ir a un montón de chatarra"),
})
