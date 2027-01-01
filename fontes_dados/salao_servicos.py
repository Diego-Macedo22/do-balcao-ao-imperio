"""Os serviços do salão, chamados por salao.py. Um passo = [minijogo, ajustes]; "$x" vem do sorteio.
precisa: quantos serviços já feitos no salão pra este aparecer (e a estação tem que estar montada)."""

import json
import struct
from ramo_varejo import RAIZ


def _zonas(base, largura, lista):
    """[x, z no modelo, larg, fundo, cor, altura, giro] vira zona do minijogo `pintar`: o jogo centra o modelo e estica até `largura`."""
    d = open(f"{RAIZ}/assets/modelos/oficina/{base}.glb", "rb").read()
    j = json.loads(d[20:20 + struct.unpack("<I", d[12:16])[0]])
    pos = [j["accessors"][p["attributes"]["POSITION"]] for m in j["meshes"] for p in m["primitives"]]
    a, b = [min(q["min"][k] for q in pos) for k in range(3)], [max(q["max"][k] for q in pos) for k in range(3)]
    f = largura / max(b[0] - a[0], b[2] - a[2])
    return [[round((x - (a[0] + b[0]) / 2) * f, 4), round((z - (a[2] + b[2]) / 2) * f, 4), round(w * f, 4), round(p * f, 4), c, round((h - a[1]) * f, 4), g] for x, z, w, p, c, h, g in lista]


def montar(R, servico):
    PELES = ["#F3C7A4", "#D9986C", "#A5694A", "#7A4A34"]
    # --- mesa de manicure e trono de pedicure: um passo só, `unhas` (src/oficina/salao/palco_unhas.gd), câmera em uma unha por vez.
    # A chave "unhas" diz o que se sorteia (src/oficina/salao/pedido_unhas.gd). cores: uma paleta por pedido (na mão, alterna de unha em unha;
    # nos pés, uma cor pra cada pé). enfeites: um por unha, da esquerda pra direita. po, secas: manchas na pele. cuticulas: em quantas unhas. curtas: todas precisam alongar.
    def unhas(id_, estacao, precisa, paga, xp, nome, desc, fala, **k):
        servico(id_, estacao, precisa, paga, [["unhas", {}]], None, nome, desc, fala, xp=xp, unhas=k)

    LISAS = [["vermelho"], ["vinho"], ["coral"], ["rosa"], ["lilas"], ["turquesa"], ["azul"], ["dourado"], ["verde"], ["nude"]]
    unhas("manicure", "mesa_manicure", 0, 34, 18, ("Manicure", "Manicure", "Manicura"),
          ("Limpe, cuide da cutícula, lixe e pinte, unha por unha.", "Clean, tidy the cuticles, file and paint, nail by nail.", "Limpia, cuida la cutícula, lima y pinta, uña por uña."),
          ("Lavei tanta louça que a unha pediu demissão.", "I washed so many dishes my nails quit.", "Lavé tantos platos que mis uñas renunciaron."),
          parte="mao", quesitos=["limpo", "cuticula", "formato", "cor"], formas=["redonda", "quadrada"], cores=LISAS, cuticulas=3, po=3)
    unhas("francesinha", "mesa_manicure", 2, 48, 22, ("Francesinha", "French tips", "Manicura francesa"),
          ("Base clarinha na unha toda e a pontinha por cima.", "A soft base all over, then the tip on top.", "Una base clarita en toda la uña y la puntita encima."),
          ("Clássica, igual ao meu café: simples e no ponto.", "Classic, like my coffee: simple and just right.", "Clásica, como mi café: simple y en su punto."),
          parte="mao", quesitos=["cuticula", "formato", "cor", "ponta"], formas=["quadrada", "redonda", "amendoada"], cores=[["rosinha"], ["rosinha"], ["nude"]], pontas=["branco", "branco", "dourado", "vermelho", "turquesa"], cuticulas=2, po=0)
    unhas("unhas_decoradas", "mesa_manicure", 4, 62, 26, ("Unhas decoradas", "Nail art", "Uñas decoradas"),
          ("Mais de uma cor na mão e enfeite nas unhas de destaque.", "More than one color, with charms on the star nails.", "Más de un color en la mano y adornos en las uñas principales."),
          ("Quero unha que chame mais atenção que eu.", "I want nails that get more attention than me.", "Quiero uñas que llamen más la atención que yo."),
          parte="mao", quesitos=["formato", "cor", "enfeite"], formas=["redonda", "amendoada", "quadrada"],
          cores=[["vermelho", "dourado"], ["lilas", "turquesa"], ["rosa", "branco"], ["azul", "coral"], ["verde", "dourado", "vinho"], ["preto", "dourado"]],
          enfeites=[["", "coracao", "", "coracao", ""], ["", "estrela", "", "estrela", ""], ["", "florzinha", "", "florzinha", ""], ["", "", "laco", "", ""], ["bolinhas", "", "coracao", "", "bolinhas"], ["", "bolinhas", "pedrinha", "bolinhas", ""]], po=0)
    unhas("unha_gel", "mesa_manicure", 5, 70, 28, ("Unha de gel", "Gel nails", "Uñas de gel"),
          ("Pinte, cubra com gel e endureça tudo na luz da cabine.", "Paint, cover with gel and cure it all under the lamp.", "Pinta, cubre con gel y endurece todo en la lámpara."),
          ("Preciso de uma unha que sobreviva à louça do domingo.", "I need nails that survive Sunday's dishes.", "Necesito uñas que sobrevivan a los platos del domingo."),
          parte="mao", quesitos=["cuticula", "formato", "cor", "gel"], formas=["redonda", "amendoada", "quadrada"], cores=LISAS + [["preto"], ["roxo"]], cuticulas=2, po=0)
    unhas("alongamento", "mesa_manicure", 7, 94, 34, ("Alongamento de unha", "Nail extensions", "Extensión de uñas"),
          ("Puxe a ponta até crescer, lixe no formato e termine no gel.", "Pull the tip longer, file the shape and finish with gel.", "Estira la punta, lima la forma y termina con gel."),
          ("Quero abrir latinha só no olhar. Com a unha, nem pensar.", "I want to open cans with a glare. Not with these nails.", "Quiero abrir latas con la mirada. Con las uñas, ni loca."),
          parte="mao", quesitos=["formato", "cor", "gel"], formas=["bailarina", "stiletto", "amendoada"], cores=LISAS + [["preto"], ["roxo"], ["vermelho"]], curtas=True, po=0)
    unhas("unha_de_noiva", "mesa_manicure", 11, 138, 44, ("Unha de noiva", "Bridal nails", "Uñas de novia"),
          ("Alongamento, francesinha, pedrinha e gel: a mão pronta pra foto.", "Extensions, French tips, a gem and gel: a hand ready for photos.", "Extensión, francesa, piedrita y gel: la mano lista para la foto."),
          ("Vão fotografar a aliança. A unha tem que merecer.", "They'll photograph the ring. The nails must deserve it.", "Van a fotografiar el anillo. Las uñas tienen que merecerlo."),
          parte="mao", quesitos=["cuticula", "formato", "cor", "ponta", "enfeite", "gel"], formas=["amendoada", "bailarina"], cores=[["rosinha"]], pontas=["branco", "branco", "dourado"],
          enfeites=[["", "pedrinha", "", "", ""], ["", "laco", "", "", ""], ["", "pedrinha", "", "pedrinha", ""]], curtas=True, cuticulas=2, po=0)
    unhas("pedicure", "trono_pedicure", 5, 58, 26, ("Pedicure", "Pedicure", "Pedicura"),
          ("Limpe, lixe a pele seca e pinte as dez unhas.", "Clean, buff the dry skin and paint all ten nails.", "Limpia, lima la piel seca y pinta las diez uñas."),
          ("Vai com calma que eu tenho cócega.", "Easy there, I'm ticklish.", "Con calma, que tengo cosquillas."),
          parte="pes", quesitos=["limpo", "pele", "cuticula", "cor"], cores=LISAS + [["vermelho", "dourado"], ["rosa", "turquesa"], ["lilas", "azul"]], cuticulas=3, po=3, secas=3)
    unhas("escalda_pes", "trono_pedicure", 7, 66, 28, ("Escalda-pés", "Foot soak", "Baño de pies"),
          ("Esponja com água morna, lixa na pele seca e cutícula em ordem.", "A warm sponge, a file for dry skin and tidy cuticles.", "Esponja con agua tibia, lima en la piel seca y cutículas en orden."),
          ("Andei o bairro inteiro atrás de estacionamento.", "I walked the whole neighborhood looking for parking.", "Caminé todo el barrio buscando estacionamiento."),
          parte="pes", quesitos=["limpo", "pele", "cuticula"], cuticulas=4, po=7, secas=5)
    # --- maca de massagem
    servico("massagem", "maca_massagem", 6, 78, [["ritmo", {"desenho": "costas", "n": 12, "txt": "massagem", "som": "pegar"}]], None,
            ("Massagem relaxante", "Relaxing massage", "Masaje relajante"), ("Aperte cada ponto quando o anel fechar.", "Press each spot as the ring closes.", "Presiona cada punto cuando se cierre el anillo."),
            ("Meu ombro virou um nó de marinheiro.", "My shoulder turned into a sailor's knot.", "Mi hombro es un nudo de marinero."))
    servico("pedras_quentes", "maca_massagem", 10, 112, [["ponto", {"n": 3, "ferramenta": "vapor", "txt": "pedras", "base": "boneco_pedras", "cores": ["#5B5660", "#A9D8C2"], "largura": 0.34}], ["ritmo", {"desenho": "costas", "n": 14, "txt": "massagem", "som": "pegar"}]], None,
            ("Pedras quentes", "Hot stones", "Piedras calientes"), ("Aqueça as pedras no ponto e siga o ritmo.", "Warm the stones just right and follow the beat.", "Calienta las piedras en su punto y sigue el ritmo."),
            ("Dizem que pedra quente resolve até boleto.", "They say hot stones fix even bills.", "Dicen que las piedras calientes arreglan hasta las cuentas."))
    # --- cabine de estética
    servico("limpeza_pele", "cabine_estetica", 8, 92, [["ponto", {"n": 2, "ferramenta": "vapor", "txt": "vapor", "base": "boneco_rosto", "cores": ["$pele", "#A9D8C2"], "largura": 0.36}], ["esfregar", {"base": "boneco_rosto", "cores": ["$pele", "#A9D8C2"], "largura": 0.36, "n": 7, "cor": "#A9927A", "txt": "rosto"}]], None,
            ("Limpeza de pele", "Facial cleansing", "Limpieza facial"), ("Vapor morninho e pano macio no rosto todo.", "Warm steam and a soft cloth all over the face.", "Vapor tibio y paño suave en toda la cara."),
            ("Quero uma pele de quem dorme oito horas.", "I want the skin of someone who sleeps eight hours.", "Quiero la piel de quien duerme ocho horas."), sorteia={"pele": PELES})
    servico("mascara_argila", "cabine_estetica", 12, 108, [["pintar", {"txt": "mascara", "base": "boneco_rosto", "cores": ["$pele", "#A9D8C2"], "largura": .46, "fundo": "$pele", "paleta": ["#8FC7AE", "#E8B08A"],
            "macio": True, "zonas": _zonas("boneco_rosto", .46, [[0, -.040, .135, .034, 0, .056, 0], [-.064, .044, .056, .060, 1, .050, 0], [.064, .044, .056, .060, 1, .050, 0], [0, .106, .084, .036, 0, .047, 0], [0, .030, .030, .044, 1, .064, 0]])}],
            ["esfregar", {"base": "boneco_rosto", "cores": ["$pele", "#A9D8C2"], "largura": 0.36, "n": 6, "cor": "#8FC7AE", "txt": "rosto"}]], None,
            ("Máscara de argila", "Clay mask", "Mascarilla de arcilla"), ("Uma argila pra cada parte do rosto, depois tire tudo.", "One clay for each part of the face, then wipe it off.", "Una arcilla para cada parte de la cara y luego a retirarla."),
            ("Pode me deixar com cara de pepino.", "Go ahead, make me look like a cucumber.", "Puedes dejarme con cara de pepino."), sorteia={"pele": PELES})
    # --- estúdio de tatuagem (de mentirinha: desenho por cima do risco, num braço de boneco)
    servico("tatuagem", "estacao_tatuagem", 10, 140, [["traco", {"desenho": "$desenho", "txt": "tatuagem", "cores": ["$pele", "#3A2A3F"], "cheio": "$cor", "tela": "braco"}]], None,
            ("Tatuagem", "Tattoo", "Tatuaje"), ("Siga o risco no braço com mão firme.", "Follow the line on the arm with a steady hand.", "Sigue el trazo en el brazo con pulso firme."),
            ("É pra minha mãe. Ela ainda não sabe.", "It's for my mom. She doesn't know yet.", "Es para mi mamá. Todavía no lo sabe."),
            sorteia={"pele": PELES, "desenho": ["estrela", "ancora", "coracao", "folha"], "cor": ["#D9A441", "#C8433B", "#4F9379", "#3D6E8C"]})
    servico("tatuagem_flor", "estacao_tatuagem", 15, 196, [["traco", {"desenho": "flor", "txt": "tatuagem", "cores": ["$pele", "#3A2A3F"], "tela": "braco"}], ["pintar", {"txt": "flor", "base": "boneco_braco", "cores": ["$pele", "#7A2A3F"], "largura": .74, "fundo": "$pele", "paleta": "$tinta",
            "macio": True, "zonas": [[0, -.074, .070, .070, 0, .080], [.074, 0, .070, .070, 0, .080], [0, .074, .070, .070, 0, .080], [-.074, 0, .070, .070, 0, .080], [0, 0, .056, .056, 1, .082], [.170, .050, .090, .042, 2, .080, 20]]}]], None,
            ("Tatuagem colorida", "Color tattoo", "Tatuaje a color"), ("Contorno da flor e depois cor por cor.", "Outline the flower, then color it in.", "Contorno de la flor y luego color por color."),
            ("Quero um jardim que não precise regar.", "I want a garden I don't have to water.", "Quiero un jardín que no haya que regar."), sorteia={"pele": PELES, "tinta": [["#C8433B", "#F2B33D", "#4F9379"], ["#8E5BA6", "#F2B33D", "#4FA39A"], ["#3D6E8C", "#E8896B", "#4F9379"]]})
    # --- balcão de piercing (a joia gruda por ímã num molde)
    servico("piercing", "balcao_piercing", 12, 128, [["joia", {"n": 2}]], None,
            ("Piercing", "Piercing", "Piercing"), ("Ache a joia do cartão e encaixe no ponto que brilha.", "Find the jewel on the card and snap it on the glowing spot.", "Busca la joya de la tarjeta y encájala en el punto que brilla."),
            ("Quero uma argolinha que diga: pago as minhas contas.", "I want a hoop that says: I pay my own bills.", "Quiero una argollita que diga: pago mis cuentas."))
    # --- ofurô
    servico("banho_spa", "ofuro_spa", 14, 230, [["ponto", {"n": 3, "ferramenta": "vapor", "txt": "agua", "base": "boneco_bacia", "cores": ["#C98F63", "#8FD3DE"], "largura": 0.40}], ["esfregar", {"base": "boneco_costas", "cores": ["$pele", "#A9D8C2"], "largura": 0.42, "n": 7, "cor": "#DDF3F6", "txt": "espuma"}],
            ["ritmo", {"desenho": "costas", "n": 10, "txt": "massagem", "som": "pegar"}]], None,
            ("Dia de spa", "Spa day", "Día de spa"), ("Água no ponto, espuma e massagem. O serviço mais caro da casa.", "Water just right, foam and a massage. The priciest service in the house.", "Agua en su punto, espuma y masaje. El servicio más caro de la casa."),
            ("Se perguntarem por mim, eu viajei.", "If anyone asks, I'm out of town.", "Si preguntan por mí, me fui de viaje."), sorteia={"pele": PELES})

    # textos dos passos: mini_of_<passo>[_<txt>] e _dica
    for k, v, d in [
        ("unhas", ("Cuidar das unhas", "Do the nails", "Arreglar las uñas"), ("Uma unha por vez, como no pedido.", "One nail at a time, like the request.", "Una uña a la vez, como en el pedido.")),
        ("joia", ("Encaixar a joia", "Snap the jewel on", "Encajar la joya"), ("Arraste a joia igual à do cartão até o ponto que brilha.", "Drag the jewel that matches the card to the glowing spot.", "Arrastra la joya igual a la tarjeta hasta el punto que brilla.")),
        ("esfregar_espuma", ("Tirar a espuma", "Wipe the foam", "Quitar la espuma"), ("Passe o pano macio até secar.", "Use the soft cloth until dry.", "Pasa el paño suave hasta secar.")),
        ("esfregar_rosto", ("Limpar o rosto", "Clean the face", "Limpiar la cara"), ("Movimentos leves, no rosto todo.", "Light strokes, all over the face.", "Movimientos suaves, por toda la cara.")),
        ("pintar_mascara", ("Passar a argila", "Apply the clay", "Aplicar la arcilla"), ("Cada parte do rosto pede uma argila.", "Each part of the face wants its own clay.", "Cada parte de la cara pide su arcilla.")),
        ("pintar_flor", ("Colorir a flor", "Color the flower", "Colorear la flor"), ("Uma cor pra cada número.", "One color per number.", "Un color para cada número.")),
        ("traco_tatuagem", ("Desenhar no braço", "Draw on the arm", "Dibujar en el brazo"), ("Comece no círculo e siga o risco sem escapar.", "Start at the circle and follow the line.", "Empieza en el círculo y sigue el trazo sin salirte.")),
        ("ponto_agua", ("Água no ponto", "Water just right", "Agua en su punto"), ("Segure pra aquecer e solte no verde.", "Hold to heat, release in the green.", "Mantén para calentar y suelta en el verde.")),
        ("ponto_pedras", ("Aquecer as pedras", "Warm the stones", "Calentar las piedras"), ("Segure e solte no verde: morna, nunca pelando.", "Hold, release in the green: warm, never scalding.", "Mantén y suelta en el verde: tibias, nunca hirviendo.")),
        ("ponto_vapor", ("Vapor no rosto", "Facial steam", "Vapor en la cara"), ("Segure e solte no verde.", "Hold, then release in the green.", "Mantén y suelta en el verde.")),
        ("ritmo_massagem", ("Massagem no ritmo", "Massage to the beat", "Masaje a ritmo"), ("Toque o ponto quando o anel fechar nele.", "Tap the spot when the ring closes on it.", "Toca el punto cuando el anillo se cierre.")),
    ]:
        R.texto("mini_of_" + k, v)
        R.texto(f"mini_of_{k}_dica", d)
    R.texto("of_no_olho", ("No olho não!", "Not the eyes!", "¡En el ojo no!"))
    R.texto("of_traco_parou", ("Parou no meio!", "Stopped halfway!", "¡Paró a la mitad!"))
    R.texto("of_joia_errada", ("Não é essa!", "Not that one!", "¡Esa no es!"))
    R.texto("of_quase", ("Quase!", "Almost!", "¡Casi!"))
    _textos_das_unhas(R)


def _textos_das_unhas(R):
    def grupo(prefixo, d):
        for k, v in d.items():
            R.texto(prefixo + k, v)

    grupo("un_forma_", {"redonda": ("Redonda", "Round", "Redonda"), "quadrada": ("Quadrada", "Square", "Cuadrada"), "amendoada": ("Amendoada", "Almond", "Almendrada"),
                        "bailarina": ("Bailarina", "Ballerina", "Bailarina"), "stiletto": ("Stiletto", "Stiletto", "Stiletto")})
    grupo("un_cor_", {"vermelho": ("vermelho", "red", "rojo"), "vinho": ("vinho", "wine", "vino"), "coral": ("coral", "coral", "coral"), "rosa": ("rosa", "pink", "rosa"), "rosinha": ("rosinha", "blush", "rosita"),
                      "nude": ("nude", "nude", "nude"), "dourado": ("dourado", "gold", "dorado"), "verde": ("verde", "green", "verde"), "turquesa": ("turquesa", "turquoise", "turquesa"), "azul": ("azul", "blue", "azul"),
                      "lilas": ("lilás", "lilac", "lila"), "roxo": ("roxo", "purple", "morado"), "branco": ("branco", "white", "blanco"), "preto": ("preto", "black", "negro")})
    grupo("un_enf_", {"coracao": ("coração", "heart", "corazón"), "estrela": ("estrela", "star", "estrella"), "florzinha": ("florzinha", "flower", "florcita"), "laco": ("lacinho", "bow", "moñito"),
                      "pedrinha": ("pedrinha", "gem", "piedrita"), "bolinhas": ("bolinhas", "dots", "puntitos"), "": ("Tirar o enfeite", "Remove charm", "Quitar el adorno")})
    grupo("un_f_", {"esponja": ("Esponja", "Sponge", "Esponja"), "cuticula": ("Cutícula", "Cuticles", "Cutícula"), "lixa": ("Lixa", "Nail file", "Lima"), "alongar": ("Alongar", "Extend", "Alargar"),
                    "esmalte": ("Esmalte", "Polish", "Esmalte"), "francesa": ("Francesinha", "French tip", "Francesa"), "enfeite": ("Enfeites", "Charms", "Adornos"), "gel": ("Gel", "Gel", "Gel"),
                    "cabine": ("Cabine de luz", "Curing lamp", "Lámpara"), "algodao": ("Removedor", "Remover", "Quitaesmalte"), "lixa_pe": ("Lixa de pé", "Foot file", "Lima de pies")})
    grupo("un_op_", {"palito": ("Palito", "Stick", "Palito"), "alicate": ("Alicate", "Nipper", "Alicate")})
    grupo("un_q_", {"limpo": ("Bem limpinha", "Nice and clean", "Bien limpia"), "pele": ("Pele macia", "Soft skin", "Piel suave"), "cuticula": ("Cutícula feita", "Tidy cuticles", "Cutícula lista"), "formato": ("Formato", "Shape", "Forma"),
                    "cor": ("Cor", "Color", "Color"), "ponta": ("Pontinha", "Tip", "Puntita"), "enfeite": ("Enfeites da foto", "Charms as shown", "Adornos de la foto"), "gel": ("Gel na luz", "Cured gel", "Gel en la luz")})
    grupo("un_passo_", {
        "limpar": ("Esfregue a esponja até a unha ficar limpa.", "Rub the sponge until the nail is clean.", "Frota la esponja hasta que la uña quede limpia."),
        "limpar_pele": ("Esfregue a esponja nas manchas da pele.", "Rub the sponge on the spots on the skin.", "Frota la esponja en las manchas de la piel."),
        "lixa_pe": ("Lixe a pele seca, pra lá e pra cá.", "File the dry skin, back and forth.", "Lima la piel seca, de un lado a otro."),
        "pele_solta": ("Alicate na pelinha solta: um toque basta.", "Nipper on the loose skin: one tap will do.", "Alicate en la pielcita suelta: basta un toque."),
        "cuticula": ("Empurre a cutícula com o palito, de um lado ao outro.", "Push the cuticle back with the stick, side to side.", "Empuja la cutícula con el palito, de lado a lado."),
        "alongar": ("Segure a ponta e puxe até a linha.", "Hold the tip and pull it to the line.", "Sujeta la punta y estira hasta la línea."),
        "lixar": ("Lixe a ponta até a linha. Formato: {forma}.", "File the tip down to the line. Shape: {forma}.", "Lima la punta hasta la línea. Forma: {forma}."),
        "apagar": ("A cor está trocada: passe o removedor.", "Wrong color: use the remover.", "El color no es ese: usa el quitaesmalte."),
        "pintar": ("Pinte a unha toda de {cor}.", "Paint the whole nail {cor}.", "Pinta toda la uña de {cor}."),
        "francesinha": ("Pinte só a pontinha de {cor}.", "Paint just the tip {cor}.", "Pinta solo la puntita de {cor}."),
        "enfeite": ("Toque na unha pra colar: {enfeite}.", "Tap the nail to stick it on: {enfeite}.", "Toca la uña para pegarlo: {enfeite}."),
        "sem_enfeite": ("Essa unha é sem enfeite.", "No charm on this nail.", "Esta uña va sin adorno."),
        "gel": ("Cubra a unha toda com gel.", "Cover the whole nail with gel.", "Cubre toda la uña con gel."),
        "cabine": ("Hora da cabine: a luz endurece o gel.", "Lamp time: the light cures the gel.", "Hora de la lámpara: la luz endurece el gel."),
        "chegar": ("Chegue perto: uma unha por vez.", "Get closer: one nail at a time.", "Acércate: una uña a la vez."),
        "proxima": ("Essa ficou pronta! Vá pra outra unha.", "This one's done! Go to another nail.", "¡Esta quedó lista! Ve a otra uña."),
        "inteira": ("Agora a pele: veja tudo de longe.", "Now the skin: look from afar.", "Ahora la piel: mira todo de lejos.")})
    grupo("un_gostou_", {"1": ("Olha essa unha!", "Look at that nail!", "¡Mira esa uña!"), "2": ("Ficou uma joia.", "It's a little jewel.", "Quedó una joya."), "3": ("Já quero apontar pra tudo.", "Now I want to point at everything.", "Ya quiero señalar todo."),
                         "4": ("Nem parece a minha!", "Doesn't even look like mine!", "¡Ni parece mía!")})
    grupo("un_fim_", {"perfeito": ("Amei! Vou mostrar pra rua inteira.", "Love it! I'm showing the whole street.", "¡Me encanta! Se lo muestro a toda la calle."), "bom": ("Ficou bonito, obrigado!", "Looks nice, thank you!", "Quedó lindo, ¡gracias!"),
                      "torto": ("Hum... vou pôr uma luva.", "Hmm... I'll wear gloves.", "Mmm... me pondré guantes.")})
    R.texto("un_cores", ("{n} cores", "{n} colors", "{n} colores"))
    R.texto("un_ponta", ("Pontinha", "Tip", "Puntita"))
    R.texto("un_sem_gel", ("Passe o gel primeiro!", "Put the gel on first!", "¡Primero pon el gel!"))
    R.texto("un_ver_tudo", ("Ver tudo", "See it all", "Ver todo"))
    R.texto("un_anterior", ("Unha anterior", "Previous nail", "Uña anterior"))
    R.texto("un_proxima", ("Próxima unha", "Next nail", "Uña siguiente"))
