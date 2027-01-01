"""Os serviços do salão, chamados por salao.py. Um passo = [minijogo, ajustes]; "$x" vem do sorteio.
precisa: quantos serviços já feitos no salão pra este aparecer (e a estação tem que estar montada)."""

import json
import math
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


def _unhas(cores):
    """As cinco unhas do boneco_mao, do mindinho ao polegar."""
    r = []
    for (x, comp, a), c in zip(((-.075, .125, 9), (-.026, .155, 3), (.026, .150, -3), (.074, .115, -10)), cores):
        g = math.radians(a)
        r.append([x - math.sin(g) * (comp - .020), -.03 - math.cos(g) * (comp - .020), .040, .054, c, .041, a])
    return _zonas("boneco_mao", .52, r + [[.150, -.002, .040, .054, cores[4], .042, -38]])


def _pe():
    r = []
    for s in (-1, 1):
        r.append([s * .095 - s * .036, -.116, .040, .044, 0 if s < 0 else 1, .055, 0])
        r += [[s * .095 - s * (.006 - k * .0225), -.116 + .004 * k * k, .023, .030, 0 if s < 0 else 1, .046 - .002 * k, 0] for k in range(4)]
    return r


def montar(R, servico):
    PELES = ["#F3C7A4", "#D9986C", "#A5694A", "#7A4A34"]
    ESMALTES = [["#C8433B", "#F2B33D", "#FFF3E6"], ["#7A2A3F", "#D9A441", "#A9D8C2"], ["#3D6E8C", "#E8896B", "#FFF3E6"], ["#4F9379", "#F2B33D", "#C8433B"], ["#8E5BA6", "#8FD3DE", "#FFF3E6"]]

    # --- mesa de manicure
    servico("manicure", "mesa_manicure", 0, 34, [["esfregar", {"base": "boneco_mao", "cores": ["$pele", "#FFF3E6"], "largura": 0.36, "n": 5, "cor": "#B9A48C", "txt": "mao"}],
            ["pintar", {"base": "boneco_mao", "largura": .52, "macio": True, "cores": ["$pele", "$pele"], "txt": "unhas", "fundo": "#F6E3D2", "paleta": "$esmalte", "zonas": _unhas([0] * 5)}]], None,
            ("Manicure", "Manicure", "Manicura"), ("Limpe a mão e pinte unha por unha.", "Clean the hand and paint nail by nail.", "Limpia la mano y pinta uña por uña."),
            ("Lavei tanta louça que a unha pediu demissão.", "I washed so many dishes my nails quit.", "Lavé tantos platos que mis uñas renunciaron."), sorteia={"pele": PELES, "esmalte": [[e[0]] for e in ESMALTES]})
    servico("unhas_decoradas", "mesa_manicure", 4, 62, [["pintar", {"base": "boneco_mao", "largura": .52, "macio": True, "cores": ["$pele", "$pele"], "txt": "unhas", "fundo": "#F6E3D2", "paleta": "$esmalte", "zonas": _unhas([0, 1, 0, 1, 2])}], ["traco", {"desenho": "$desenho", "txt": "unha", "cores": ["$cor", "#FFF3E6"], "tela": "unha"}]], None,
            ("Unhas decoradas", "Nail art", "Uñas decoradas"), ("Cada unha de uma cor e um desenho no destaque.", "Each nail its own color, plus a drawing on the star nail.", "Cada uña de un color y un dibujo en la principal."),
            ("Quero unha que chame mais atenção que eu.", "I want nails that get more attention than me.", "Quiero uñas que llamen más la atención que yo."),
            sorteia={"pele": PELES, "esmalte": ESMALTES, "desenho": ["estrela", "coracao", "folha"], "cor": ["#C8433B", "#7A2A3F", "#3D6E8C", "#4F9379"]})
    # em espera (espera=True: prontos, mas ninguém pede): falta uma mão que combine com os personagens
    MAO = ["esfregar", {"base": "boneco_mao", "cores": ["$pele", "#FFF3E6"], "largura": 0.36, "n": 4, "cor": "#B9A48C", "txt": "mao"}]
    GEIS = ["#C8433B", "#7A2A3F", "#E8896B", "#8E5BA6", "#3D6E8C", "#4F9379", "#E87FA6", "#33303A"]
    servico("francesinha", "mesa_manicure", 2, 48, [MAO, ["francesinha", {"pele": "$pele", "estilo": "$estilo", "cor": "$cor", "forma": "$forma"}]], None,
            ("Francesinha", "French tips", "Manicura francesa"), ("Um traço só em cada unha, em cima do sorriso.", "One single stroke per nail, right on the smile line.", "Un solo trazo por uña, sobre la sonrisa."),
            ("Clássica, igual ao meu café: simples e no ponto.", "Classic, like my coffee: simple and just right.", "Clásica, como mi café: simple y en su punto."),
            espera=True, sorteia={"pele": PELES, "estilo": ["classica", "fininha", "meia_lua"], "cor": ["#FFFFFF", "#FFFFFF", "#D9A441", "#C8433B", "#4FA39A"], "forma": ["quadrada", "redonda"]})
    servico("unha_gel", "mesa_manicure", 5, 70, [MAO, ["gel", {"pele": "$pele", "cor": "$cor", "forma": "$forma"}]], None,
            ("Unha de gel", "Gel nails", "Uñas de gel"), ("Cubra sem escorrer e endureça na luzinha.", "Cover without spilling, then cure under the lamp.", "Cubre sin que escurra y endurece con la lámpara."),
            ("Preciso de uma unha que sobreviva à louça do domingo.", "I need nails that survive Sunday's dishes.", "Necesito uñas que sobrevivan a los platos del domingo."),
            espera=True, sorteia={"pele": PELES, "cor": GEIS, "forma": ["redonda", "amendoada", "quadrada"]})
    servico("alongamento", "mesa_manicure", 7, 94, [["alongar", {"pele": "$pele", "cor": "$cor", "forma": "$forma"}], ["gel", {"pele": "$pele", "cor": "$cor", "forma": "$forma", "comp": 0.170}]], None,
            ("Alongamento de unha", "Nail extensions", "Extensión de uñas"), ("Ponta do tamanho certo, lixa até a linha e gel por cima.", "Right-size tip, file to the line, gel on top.", "Punta del tamaño justo, lima hasta la línea y gel encima."),
            ("Quero abrir latinha só no olhar. Com a unha, nem pensar.", "I want to open cans with a glare. Not with these nails.", "Quiero abrir latas con la mirada. Con las uñas, ni loca."),
            espera=True, sorteia={"pele": PELES, "cor": GEIS, "forma": ["quadrada", "amendoada", "bailarina", "stiletto"]})
    servico("unha_de_noiva", "mesa_manicure", 11, 138, [["alongar", {"pele": "$pele", "cor": "#F3C3B4", "forma": "$forma"}], ["gel", {"pele": "$pele", "cor": "#F3B8AC", "forma": "$forma", "comp": 0.150}], ["francesinha", {"pele": "$pele", "fundo": "#F3B8AC", "cor": "$cor", "estilo": "$estilo", "forma": "$forma"}]], None,
            ("Unha de noiva", "Bridal nails", "Uñas de novia"), ("Alongamento, gel e francesinha: a mão inteira pra foto.", "Extensions, gel and French tips: a hand ready for photos.", "Extensión, gel y francesa: la mano lista para la foto."),
            ("Vão fotografar a aliança. A unha tem que merecer.", "They'll photograph the ring. The nails must deserve it.", "Van a fotografiar el anillo. Las uñas tienen que merecerlo."),
            espera=True, sorteia={"pele": PELES, "estilo": ["classica", "fininha"], "cor": ["#FFFFFF", "#FFFFFF", "#D9A441"], "forma": ["amendoada", "bailarina", "quadrada"]})
    servico("pedicure", "trono_pedicure", 5, 58, [["esfregar", {"base": "boneco_pes", "cores": ["$pele", "#FFF3E6"], "largura": 0.34, "n": 6, "ferramenta": "escova", "cor": "#A08B73", "txt": "pe"}],
            ["pintar", {"base": "boneco_pes", "largura": .50, "macio": True, "cores": ["$pele", "$pele"], "txt": "unhas", "fundo": "#F6E3D2", "paleta": "$esmalte", "zonas": _zonas("boneco_pes", .50, _pe())}]], None,
            ("Pedicure", "Pedicure", "Pedicura"), ("Escova nos pés e uma cor em cada um.", "Scrub the feet, then one color each.", "Cepillo en los pies y un color en cada uno."),
            ("Vai com calma que eu tenho cócega.", "Easy there, I'm ticklish.", "Con calma, que tengo cosquillas."), sorteia={"pele": PELES, "esmalte": [e[:2] for e in ESMALTES]})
    servico("escalda_pes", "trono_pedicure", 7, 66, [["ponto", {"n": 3, "ferramenta": "vapor", "txt": "agua", "base": "boneco_bacia", "cores": ["#F4BE98", "#8FD3DE"], "largura": 0.40}], ["esfregar", {"base": "boneco_pes", "cores": ["$pele", "#FFF3E6"], "largura": 0.34, "n": 7, "cor": "#CFEAF2", "txt": "espuma"}]], None,
            ("Escalda-pés", "Foot soak", "Baño de pies"), ("Água no ponto certo e pés sequinhos no final.", "Water just right and dry feet at the end.", "Agua en su punto y pies secos al final."),
            ("Andei o bairro inteiro atrás de estacionamento.", "I walked the whole neighborhood looking for parking.", "Caminé todo el barrio buscando estacionamiento."), sorteia={"pele": PELES})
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
        ("francesinha", ("Fazer a francesinha", "Paint the French tips", "Hacer la francesa"), ("Comece no anel e vá até o outro lado num traço só.", "Start at the ring and cross to the other side in one stroke.", "Empieza en el anillo y cruza al otro lado en un solo trazo.")),
        ("gel", ("Aplicar o gel", "Apply the gel", "Aplicar el gel"), ("Segure em cima da unha e solte no verde.", "Hold over the nail and release in the green.", "Mantén sobre la uña y suelta en el verde.")),
        ("gel_luz", ("Endurecer na luz", "Cure the gel", "Endurecer con luz"), ("Segure a luzinha em cima de cada unha até brilhar.", "Hold the lamp over each nail until it shines.", "Mantén la lámpara sobre cada uña hasta que brille.")),
        ("alongar", ("Encaixar a ponta", "Fit the tip", "Encajar la punta"), ("Arraste a ponta da largura certa até a unha do anel.", "Drag the tip with the right width to the ringed nail.", "Arrastra la punta del ancho justo a la uña del anillo.")),
        ("alongar_lixa", ("Lixar até a linha", "File to the line", "Limar hasta la línea"), ("Lixe pra lá e pra cá e solte na linha amarela.", "File side to side and let go at the yellow line.", "Lima de lado a lado y suelta en la línea amarilla.")),
        ("joia", ("Encaixar a joia", "Snap the jewel on", "Encajar la joya"), ("Arraste a joia igual à do cartão até o ponto que brilha.", "Drag the jewel that matches the card to the glowing spot.", "Arrastra la joya igual a la tarjeta hasta el punto que brilla.")),
        ("esfregar_mao", ("Preparar a mão", "Prep the hand", "Preparar la mano"), ("Passe o pano até sumir tudo.", "Wipe until it's all gone.", "Pasa el paño hasta que no quede nada.")),
        ("esfregar_pe", ("Escovar os pés", "Scrub the feet", "Cepillar los pies"), ("Escove até ficar lisinho.", "Scrub until smooth.", "Cepilla hasta que quede suave.")),
        ("esfregar_espuma", ("Tirar a espuma", "Wipe the foam", "Quitar la espuma"), ("Passe o pano macio até secar.", "Use the soft cloth until dry.", "Pasa el paño suave hasta secar.")),
        ("esfregar_rosto", ("Limpar o rosto", "Clean the face", "Limpiar la cara"), ("Movimentos leves, no rosto todo.", "Light strokes, all over the face.", "Movimientos suaves, por toda la cara.")),
        ("pintar_unhas", ("Passar o esmalte", "Apply the polish", "Aplicar el esmalte"), ("Molhe o pincel no vidro e pinte cada unha com o número dela.", "Dip the brush and paint each nail with its number.", "Moja el pincel y pinta cada uña con su número.")),
        ("pintar_mascara", ("Passar a argila", "Apply the clay", "Aplicar la arcilla"), ("Cada parte do rosto pede uma argila.", "Each part of the face wants its own clay.", "Cada parte de la cara pide su arcilla.")),
        ("pintar_flor", ("Colorir a flor", "Color the flower", "Colorear la flor"), ("Uma cor pra cada número.", "One color per number.", "Un color para cada número.")),
        ("traco_tatuagem", ("Desenhar no braço", "Draw on the arm", "Dibujar en el brazo"), ("Comece no círculo e siga o risco sem escapar.", "Start at the circle and follow the line.", "Empieza en el círculo y sigue el trazo sin salirte.")),
        ("traco_unha", ("Desenhar na unha", "Draw on the nail", "Dibujar en la uña"), ("Siga o risco com o pincel fino.", "Follow the line with the fine brush.", "Sigue el trazo con el pincel fino.")),
        ("ponto_agua", ("Água no ponto", "Water just right", "Agua en su punto"), ("Segure pra aquecer e solte no verde.", "Hold to heat, release in the green.", "Mantén para calentar y suelta en el verde.")),
        ("ponto_pedras", ("Aquecer as pedras", "Warm the stones", "Calentar las piedras"), ("Segure e solte no verde: morna, nunca pelando.", "Hold, release in the green: warm, never scalding.", "Mantén y suelta en el verde: tibias, nunca hirviendo.")),
        ("ponto_vapor", ("Vapor no rosto", "Facial steam", "Vapor en la cara"), ("Segure e solte no verde.", "Hold, then release in the green.", "Mantén y suelta en el verde.")),
        ("ritmo_massagem", ("Massagem no ritmo", "Massage to the beat", "Masaje a ritmo"), ("Toque o ponto quando o anel fechar nele.", "Tap the spot when the ring closes on it.", "Toca el punto cuando el anillo se cierre.")),
    ]:
        R.texto("mini_of_" + k, v)
        R.texto(f"mini_of_{k}_dica", d)
    R.texto("of_no_olho", ("No olho não!", "Not the eyes!", "¡En el ojo no!"))
    R.texto("of_comece_no_anel", ("Comece no anel", "Start at the ring", "Empieza en el anillo"))
    R.texto("of_traco_parou", ("Parou no meio!", "Stopped halfway!", "¡Paró a la mitad!"))
    R.texto("of_escorreu", ("Escorreu!", "It spilled!", "¡Se escurrió!"))
    R.texto("of_esquentou", ("Esquentou demais!", "Too hot!", "¡Se calentó demasiado!"))
    R.texto("of_nao_serve", ("Não é desse tamanho!", "Wrong size!", "¡Ese tamaño no es!"))
    R.texto("of_joia_errada", ("Não é essa!", "Not that one!", "¡Esa no es!"))
    R.texto("of_quase", ("Quase!", "Almost!", "¡Casi!"))
