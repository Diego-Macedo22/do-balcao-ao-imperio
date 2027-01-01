"""Os serviços de cabelo do salão, chamados por salao.py. Todos são um passo só, `cabelo` (src/oficina/salao/palco_cabelo.gd): o freguês
senta na cadeira e o jogador usa as ferramentas que quiser. A chave "cabelo" diz o que se sorteia (src/oficina/salao/pedido_cabelo.gd):
f, m: os "corte|textura" que freguesas e fregueses pedem. quesitos: o que entra na nota. cor: "natural" ou "fantasia"; onde: lugar da tinta.
vem: com que cabelo chega (sem isso, é o do pedido crescido e bagunçado). nos, poeira: 0 a 1. livre: sem pedido, vale a criatividade."""

CORTE = ["comprimento", "altura", "penteado", "seco"]
TUDO = ["limpo"] + CORTE


def montar(R, servico):
    def cabelo(id_, estacao, precisa, paga, xp, nome, desc, fala, **k):
        servico(id_, estacao, precisa, paga, [["cabelo", {}]], None, nome, desc, fala, xp=xp, cabelo=k)

    # --- penteadeira
    cabelo("corte_cabelo", "cadeira_corte", 0, 46, 22, ("Corte de cabelo", "Haircut", "Corte de pelo"),
           ("Desembarace e corte como na foto. Gire a cadeira pra ver tudo.", "Detangle and cut like the photo. Spin the chair to see it all.", "Desenreda y corta como en la foto. Gira la silla para verlo todo."),
           ("Trouxe uma foto! Quero igualzinho. Ou parecido.", "I brought a photo! Exactly like this. Or close.", "¡Traje una foto! Igualito. O parecido."),
           f=["chanel|liso", "curva|liso", "franjinha|liso", "joaninha|liso", "diagonal|liso", "medio|ondas"], m=["social|liso", "tigela|liso", "militar|liso", "surfista|ondas", "blackinho|crespo"],
           quesitos=CORTE, nos=.7)
    cabelo("degrade", "cadeira_corte", 2, 58, 24, ("Corte na máquina", "Clipper cut", "Corte a máquina"),
           ("Máquina nos lados e tesoura em cima. O degradê é a alma do negócio.", "Clippers on the sides, scissors on top. The fade is the soul of it.", "Máquina a los lados y tijera arriba. El degradado es el alma del asunto."),
           ("Passa a régua! Com carinho, mas passa.", "Clean me up! Gently, but clean.", "¡Pásame la máquina! Con cariño, pero pásala."),
           f=["undercut|liso", "joaninha|cachos", "topo_degrade|cachos", "black_degrade|crespo"], m=["degrade|liso", "degrade_baixo|liso", "degrade_alto|liso", "topo_degrade|cachos", "black_degrade|crespo", "militar|crespo", "undercut|liso", "degrade|ondas"],
           quesitos=CORTE, nos=.5)
    cabelo("penteado", "cadeira_corte", 2, 52, 20, ("Escova e penteado", "Blow-dry and style", "Brushing y peinado"),
           ("Desembarace, seque e modele a textura que pediram.", "Detangle, dry and style the texture they asked for.", "Desenreda, seca y modela la textura que pidieron."),
           ("Tenho uma festa e o vento ganhou de mim.", "I've got a party and the wind beat me.", "Tengo una fiesta y el viento me ganó."),
           f=["comprido|liso", "comprido|ondas", "sereia|cachos", "medio|crespo", "repicado|ondas"], m=["roqueiro|liso", "surfista|cachos", "roqueiro|ondas"], quesitos=["textura", "penteado", "seco"])
    cabelo("volume", "cadeira_corte", 3, 64, 22, ("Escova com volume", "Volume blowout", "Brushing con volumen"),
           ("Secador em Volume pra levantar a raiz, e a textura por cima.", "Dryer on Volume to lift the roots, texture on top.", "Secador en Volumen para levantar la raíz y la textura encima."),
           ("Quero passar na porta de lado.", "I want to go through doors sideways.", "Quiero pasar por la puerta de lado."),
           f=["armado|liso", "armado|ondas", "juba|ondas", "juba|cachos", "black|crespo"], m=["volumoso|liso", "volumoso|ondas", "volumoso|cachos", "blackinho|crespo"],
           quesitos=["altura", "textura", "penteado", "seco"], volume=True, nos=.6)
    cabelo("trancas", "cadeira_corte", 4, 78, 26, ("Tranças", "Braids", "Trenzas"),
           ("Desembarace bem e trance. Nagô, uma só ou duas.", "Detangle well, then braid: cornrows, one or two.", "Desenreda bien y trenza: pegadas, una o dos."),
           ("Faz uma trança que aguente o ônibus das seis?", "Can you braid it to survive the six o'clock bus?", "¿Me haces una trenza que aguante el bus de las seis?"),
           f=["tranca|liso", "duas_trancas|liso", "nago|trancado", "sereia|trancado"], m=["nago|trancado", "roqueiro|trancado"], quesitos=["textura", "preso", "penteado", "seco"])
    cabelo("babyliss", "cadeira_corte", 5, 74, 24, ("Babyliss", "Curling iron", "Rizador"),
           ("Passe o ferro mecha por mecha. Cabelo molhado não pega.", "Run the iron strand by strand. Wet hair won't hold.", "Pasa el rizador mechón por mechón. Mojado no agarra."),
           ("Quero cacho que balance quando eu disser não.", "I want curls that bounce when I say no.", "Quiero rizos que reboten cuando diga que no."),
           f=["sereia|cachos", "comprido|ondas", "chanel|ondas", "medio|cachos"], m=["surfista|cachos", "surfista|ondas"], quesitos=["textura", "penteado", "seco"], nos=.6)
    cabelo("corte_e_escova", "cadeira_corte", 6, 104, 32, ("Corte completo", "Full haircut", "Corte completo"),
           ("Lavar, cortar, secar e modelar. Serviço de respeito, sem pressa.", "Wash, cut, dry and style. Proper work, no rush.", "Lavar, cortar, secar y modelar. Trabajo serio, sin prisa."),
           ("Quero sair daqui irreconhecível. De um jeito bom!", "I want to leave unrecognizable. In a good way!", "Quiero salir irreconocible. ¡Para bien!"),
           f=["repicado|ondas", "chanel|ondas", "juba|cachos", "franjinha|liso", "bico|liso"], m=["topete|liso", "topo_degrade|cachos", "undercut|liso", "surfista|ondas"],
           quesitos=TUDO + ["textura", "preso"], poeira=.7)
    cabelo("surpreenda", "cadeira_corte", 7, 96, 32, ("Me surpreenda!", "Surprise me!", "¡Sorpréndeme!"),
           ("Sem foto e sem regra: quem manda é a sua ideia.", "No photo, no rules: it's all your idea.", "Sin foto y sin reglas: manda tu idea."),
           ("Confio em você. Não me pergunte por quê.", "I trust you. Don't ask me why.", "Confío en ti. No me preguntes por qué."),
           f=["comprido|liso", "medio|ondas", "sereia|cachos"], m=["surfista|liso", "blackinho|crespo", "roqueiro|ondas"], quesitos=["limpo", "penteado", "seco", "mudanca", "ousadia"], livre=True, poeira=.4)
    cabelo("penteado_festa", "cadeira_corte", 8, 102, 30, ("Penteado de festa", "Party updo", "Peinado de fiesta"),
           ("Modele primeiro e prenda no fim.", "Style first, tie it up last.", "Modela primero y recoge al final."),
           ("Vou ser padrinho ou madrinha, ainda não sei. Capricha!", "I'm in the wedding party. Make it good!", "Voy a la boda de mi prima. ¡Esmérate!"),
           f=["coque|cachos", "coque|liso", "rabo|ondas", "rabo|liso", "marias|cachos", "marias|crespo"], m=["topete|liso", "topete|ondas"], quesitos=["textura", "preso", "penteado", "seco"])
    cabelo("corte_ousado", "cadeira_corte", 10, 128, 36, ("Corte ousado", "Bold cut", "Corte atrevido"),
           ("Raspado, moicano, samurai: coragem dos dois lados da tesoura.", "Shaved, mohawk, man bun: courage on both ends of the scissors.", "Rapado, mohicano, samurái: valor a ambos lados de la tijera."),
           ("Minha mãe vai odiar. Capricha!", "My mom will hate it. Go all out!", "Mi mamá lo va a odiar. ¡Esmérate!"),
           f=["moicano|liso", "samurai|liso", "black|crespo", "black_degrade|crespo", "topete|liso"], m=["moicano|liso", "moicano|crespo", "samurai|liso", "topete|cachos", "black_degrade|crespo", "nago|trancado"],
           quesitos=TUDO + ["textura", "preso"], poeira=.5)
    cabelo("cabelao", "cadeira_corte", 12, 138, 36, ("Cabelo de volta", "Hair comeback", "Cabello de vuelta"),
           ("O tônico faz crescer na hora. O resto é com a tesoura.", "The tonic grows it on the spot. Scissors do the rest.", "El tónico lo hace crecer al instante. El resto, con la tijera."),
           ("Cortei em casa. Não quero falar sobre isso.", "I cut it at home. I don't want to talk about it.", "Me lo corté en casa. No quiero hablar de eso."),
           f=["comprido|liso", "sereia|liso", "medio|liso"], m=["roqueiro|liso", "surfista|liso", "blackinho|crespo"], vem=["errado|liso", "militar|liso", "tigela|liso", "careca|liso"], quesitos=TUDO + ["textura"], poeira=.3, nos=.3)
    cabelo("transformacao", "cadeira_corte", 16, 236, 56, ("Transformação total", "Total makeover", "Transformación total"),
           ("Lavar, cortar, colorir, modelar e prender: o serviço mais longo e mais caro.", "Wash, cut, color, style and finish: the longest, priciest service.", "Lavar, cortar, teñir, modelar y peinar: el servicio más largo y más caro."),
           ("Hoje eu termino, mudo de emprego e mudo de cabelo.", "Today I'm breaking up, switching jobs and switching hair.", "Hoy termino, cambio de trabajo y cambio de pelo."),
           f=["chanel|ondas", "repicado|ondas", "black|crespo", "joaninha|cachos", "moicano|liso"], m=["topete|liso", "moicano|crespo", "topo_degrade|cachos", "black_degrade|crespo", "surfista|ondas"],
           cor="fantasia", onde=["tudo", "topo", "mechas"], quesitos=TUDO + ["cor", "textura", "preso"], poeira=.8)
    # --- lavatório
    cabelo("lavar_cabelo", "lavatorio", 0, 34, 16, ("Lavar o cabelo", "Hair wash", "Lavado de pelo"),
           ("Espuma em tudo, enxágue, pente e secador.", "Foam everywhere, rinse, comb and dry.", "Espuma por todos lados, enjuague, peine y secador."),
           ("Se eu dormir na cadeira, me acorda no fim.", "If I fall asleep in the chair, wake me at the end.", "Si me duermo en la silla, despiértame al final."),
           f=["comprido|liso", "medio|ondas", "sereia|cachos", "black|crespo"], m=["surfista|ondas", "blackinho|crespo", "roqueiro|liso"], quesitos=["limpo", "penteado", "seco"], poeira=1.0)
    cabelo("hidratacao", "lavatorio", 3, 62, 24, ("Hidratação", "Deep conditioning", "Hidratación"),
           ("Lave com calma, seque e alise até o fio brilhar.", "Wash slowly, dry and smooth until it shines.", "Lava con calma, seca y alisa hasta que brille."),
           ("Meu cabelo está mais seco que piada de tio.", "My hair is drier than a dad joke.", "Mi pelo está más seco que chiste de tío."),
           f=["comprido|liso", "sereia|liso", "chanel|liso", "comprido|ondas"], m=["roqueiro|liso", "surfista|liso"], quesitos=["limpo", "textura", "penteado", "seco"], poeira=.8, nos=1.0)
    # --- secadores de capacete
    cabelo("cachos_capacete", "secador_capacete", 3, 70, 24, ("Cachos de capacete", "Hood dryer curls", "Rizos de casco"),
           ("Lave, seque bem e enrole tudo.", "Wash, dry it well and curl everything.", "Lava, seca bien y riza todo."),
           ("Quero o cabelo da minha avó na foto de 1970.", "I want my grandma's hair from that 1970 photo.", "Quiero el pelo de mi abuela en la foto de 1970."),
           f=["medio|cachos", "medio|crespo", "chanel|cachos", "sereia|cachos"], m=["surfista|cachos", "blackinho|cachos"], quesitos=["limpo", "textura", "penteado", "seco"], poeira=.5)
    # --- laboratório da cor
    cabelo("coloracao", "bancada_cor", 5, 96, 28, ("Coloração", "Hair coloring", "Coloración"),
           ("Desembarace e pinte tudo. Gire a cadeira: a nuca também conta.", "Detangle and dye it all. Spin the chair: the back counts too.", "Desenreda y tiñe todo. Gira la silla: la nuca también cuenta."),
           ("Me separei do chefe. Quero mudar a cor.", "I broke up with my boss. Time for a new color.", "Rompí con mi jefe. Quiero cambiar de color."),
           f=["comprido|liso", "chanel|liso", "medio|ondas", "franjinha|liso"], m=["surfista|ondas", "social|liso", "blackinho|crespo"], cor="natural", quesitos=["cor", "penteado", "seco"])
    cabelo("mechas_fantasia", "bancada_cor", 9, 134, 36, ("Mechas de fantasia", "Fantasy highlights", "Mechas de fantasía"),
           ("Cor viva só no lugar certo: pontas, topo ou mechas. Troque o bico do spray.", "Bright color only in the right spot: tips, top or streaks. Switch the spray nozzle.", "Color vivo solo en su lugar: puntas, arriba o mechas. Cambia la boquilla del spray."),
           ("Quero parecer uma sereia que paga boleto.", "I want to look like a mermaid who pays bills.", "Quiero parecer una sirena que paga cuentas."),
           f=["sereia|ondas", "comprido|cachos", "medio|ondas", "comprido|liso"], m=["surfista|ondas", "degrade|liso", "roqueiro|liso"], cor="fantasia", onde=["pontas", "mechas", "topo"], quesitos=["cor", "textura", "penteado", "seco"])
    textos(R)


def textos(R):
    def t(prefixo, d):
        for k, v in d.items():
            R.texto(prefixo + k, v)

    t("cab_estilo_", {
        "chanel": ("Chanel", "Bob", "Bob"), "comprido": ("Comprido", "Long", "Largo"), "curva": ("Comprido em U", "Long U-cut", "Largo en U"), "bico": ("Curto em bico", "Short V-cut", "Corto en pico"),
        "diagonal": ("Assimétrico", "Asymmetric", "Asimétrico"), "repicado": ("Repicado", "Layered", "En capas"), "medio": ("Médio", "Medium", "Medio"), "sereia": ("Cabelão", "Extra long", "Melena"),
        "franjinha": ("Franjinha", "Bangs", "Flequillo"), "joaninha": ("Joãozinho", "Pixie", "Pixie"), "black": ("Black power", "Afro", "Afro"), "coque": ("Coque", "Bun", "Moño"), "rabo": ("Rabo de cavalo", "Ponytail", "Cola"),
        "marias": ("Maria-chiquinha", "Pigtails", "Coletas"), "tranca": ("Trança", "Braid", "Trenza"), "duas_trancas": ("Duas tranças", "Two braids", "Dos trenzas"), "nago": ("Nagô", "Cornrows", "Trenzas pegadas"),
        "militar": ("Militar", "Buzz cut", "Militar"), "social": ("Social", "Classic", "Clásico"), "degrade": ("Degradê", "Fade", "Degradado"), "degrade_baixo": ("Degradê baixo", "Low fade", "Degradado bajo"), "degrade_alto": ("Degradê alto", "High fade", "Degradado alto"),
        "armado": ("Chanel armado", "Big bob", "Bob con volumen"), "juba": ("Juba", "Mane", "Melena de león"), "volumoso": ("Volumoso", "Big hair", "Con volumen"), "undercut": ("Undercut", "Undercut", "Undercut"), "topete": ("Topete", "Quiff", "Tupé"),
        "moicano": ("Moicano", "Mohawk", "Mohicano"), "blackinho": ("Black curto", "Short afro", "Afro corto"), "black_degrade": ("Black com degradê", "Afro fade", "Afro con degradado"),
        "topo_degrade": ("Topo cheio e degradê", "Full top fade", "Volumen y degradado"), "surfista": ("Surfista", "Surfer", "Surfista"), "roqueiro": ("Roqueiro", "Rocker", "Rockero"), "samurai": ("Samurai", "Man bun", "Samurái"),
        "tigela": ("Tigelinha", "Bowl cut", "Tazón"), "careca": ("Careca", "Bald", "Calvo"), "errado": ("Feito em casa", "Homemade", "Hecho en casa")})
    t("cab_tex_", {"liso": ("Liso", "Straight", "Liso"), "ondas": ("Ondas", "Waves", "Ondas"), "cachos": ("Cachos", "Curls", "Rizos"), "crespo": ("Crespo", "Coily", "Afro"), "trancado": ("Trancinhas", "Box braids", "Trencitas")})
    t("cab_cor_", {"preto": ("Preto", "Black", "Negro"), "castanho": ("Castanho", "Brown", "Castaño"), "chocolate": ("Chocolate", "Chocolate", "Chocolate"), "cobre": ("Cobre", "Copper", "Cobre"), "ruivo": ("Ruivo", "Red", "Pelirrojo"),
                   "mel": ("Mel", "Honey", "Miel"), "loiro": ("Loiro", "Blonde", "Rubio"), "platinado": ("Platinado", "Platinum", "Platino"), "vinho": ("Vinho", "Wine", "Vino"), "rosa": ("Rosa", "Pink", "Rosa"), "roxo": ("Roxo", "Purple", "Morado"),
                   "azul": ("Azul", "Blue", "Azul"), "turquesa": ("Turquesa", "Turquoise", "Turquesa"), "verde": ("Verde", "Green", "Verde")})
    t("cab_onde_", {"pontas": ("pontas", "tips", "puntas"), "topo": ("só em cima", "top only", "solo arriba"), "mechas": ("mechas", "streaks", "mechas")})
    t("cab_preso_", {"": ("Soltar", "Let down", "Soltar"), "coque": ("Coque", "Bun", "Moño"), "rabo": ("Rabo", "Ponytail", "Cola"), "marias": ("Maria-chiquinha", "Pigtails", "Coletas"), "tranca": ("Trança", "Braid", "Trenza"),
                     "duas_trancas": ("Duas tranças", "Two braids", "Dos trenzas"), "nago": ("Nagô", "Cornrows", "Pegadas"), "topete": ("Topete", "Quiff", "Tupé"), "moicano": ("Moicano", "Mohawk", "Mohicano")})
    t("cab_q_", {"volume": ("Volume", "Volume", "Volumen"), "limpo": ("Limpo", "Clean", "Limpio"), "seco": ("Seco", "Dry", "Seco"), "penteado": ("Bem penteado", "Neatly combed", "Bien peinado"), "comprimento": ("Corte", "Cut", "Corte"), "altura": ("Corte", "Cut", "Corte"),
                 "textura": ("Textura", "Texture", "Textura"), "cor": ("Cor", "Color", "Color"), "preso": ("Finalização", "Finish", "Acabado"), "mudanca": ("Mudou de verdade", "A real change", "Un cambio de verdad"), "ousadia": ("Ousadia", "Boldness", "Audacia")})
    t("cab_f_", {"pente": ("Pente", "Comb", "Peine"), "xampu": ("Xampu", "Shampoo", "Champú"), "ducha": ("Ducha", "Shower", "Ducha"), "secador": ("Secador", "Dryer", "Secador"), "tesoura": ("Tesoura", "Scissors", "Tijera"),
                 "maquina": ("Máquina", "Clippers", "Máquina"), "tonico": ("Tônico: faz crescer", "Tonic: grows hair", "Tónico: hace crecer"), "spray": ("Tinta", "Dye", "Tinte"), "modelador": ("Modelador", "Styler", "Modelador"),
                 "elastico": ("Prender", "Tie up", "Recoger"), "pomada": ("Pomada", "Pomade", "Pomada")})
    t("cab_op_", {"desembaraca": ("Desembaraçar", "Detangle", "Desenredar"), "tras": ("Pra trás", "Back", "Hacia atrás"), "lado": ("De lado", "To the side", "De lado"), "natural": ("Natural", "Natural", "Natural"),
                  "secar": ("Secar", "Dry", "Secar"), "volume": ("Volume", "Volume", "Volumen"), "reta": ("Reta", "Straight", "Recta"), "repicar": ("Repicar", "Layer", "En capas"),
                  "pente0": ("Pente 0", "Guard 0", "Peine 0"), **{f"pente{k}": (str(k),) * 3 for k in range(1, 5)}, "pezinho": ("Pezinho", "Line-up", "Contorno"),
                  "degrade_baixo": ("Degradê baixo", "Low fade", "Degradado bajo"), "degrade_medio": ("Médio", "Mid fade", "Medio"), "degrade_alto": ("Alto", "High fade", "Alto"),
                  "fino": ("Bico fino", "Fine nozzle", "Boquilla fina"), "grosso": ("Bico largo", "Wide nozzle", "Boquilla ancha")})
    t("cab_passo_", {
        "xampu": ("Passe o xampu até fazer espuma em tudo.", "Rub the shampoo until it's foam all over.", "Pasa el champú hasta hacer espuma en todo."),
        "ducha": ("Agora a ducha: tire toda a espuma.", "Now the shower: rinse all the foam.", "Ahora la ducha: quita toda la espuma."),
        "pentear": ("Passe o pente pra desfazer os nós.", "Run the comb through to undo the knots.", "Pasa el peine para deshacer los nudos."),
        "pentear_1": ("Pente na opção Pra trás: passe no alto da cabeça.", "Comb set to Back: run it over the top.", "Peine en Hacia atrás: pásalo por arriba."),
        "pentear_2": ("Pente na opção De lado: passe no alto da cabeça.", "Comb set to Side: run it over the top.", "Peine en De lado: pásalo por arriba."),
        "crescer": ("Ficou curto pro pedido: o tônico faz crescer.", "Too short for the request: the tonic makes it grow.", "Quedó corto: el tónico lo hace crecer."),
        "cortar": ("Corte em cima da linha pontilhada e gire a cadeira.", "Cut along the dotted line and spin the chair.", "Corta sobre la línea punteada y gira la silla."),
        "aparar": ("Tesoura no alto da cabeça: vá abaixando aos poucos.", "Scissors on top: bring it down little by little.", "Tijera arriba: ve bajando poco a poco."),
        "maquina": ("Máquina nos lados, no pente que está piscando.", "Clippers on the sides, with the blinking guard.", "Máquina a los lados, con el peine que parpadea."),
        "degrade": ("Máquina no degradê que está piscando, em toda a volta.", "Clippers on the blinking fade, all the way around.", "Máquina en el degradado que parpadea, todo alrededor."),
        "volume": ("Secador em Volume: levante o cabelo todo.", "Dryer on Volume: lift it all up.", "Secador en Volumen: levanta todo el pelo."),
        "secar": ("Secador! Molhado não pega tinta nem cacho.", "Dryer time! Wet hair won't take dye or curls.", "¡Secador! Mojado no agarra tinte ni rizos."),
        "pintar": ("Tinta {cor} no cabelo todo.", "{cor} dye all over.", "Tinte {cor} en todo el pelo."),
        "pintar_pontas": ("Tinta {cor} só nas pontas.", "{cor} dye on the tips only.", "Tinte {cor} solo en las puntas."),
        "pintar_topo": ("Tinta {cor} só no alto da cabeça.", "{cor} dye on the top only.", "Tinte {cor} solo arriba."),
        "pintar_mechas": ("Tinta {cor} nas mechas que piscam. O bico fino ajuda.", "{cor} dye on the blinking streaks. The fine nozzle helps.", "Tinte {cor} en las mechas que parpadean. La boquilla fina ayuda."),
        "modelar": ("Modelador em {textura}: passe devagar em tudo.", "Styler on {textura}: go slowly all over.", "Modelador en {textura}: pásalo despacio por todo."),
        "prender": ("Pra fechar: {preso}!", "To finish: {preso}!", "Para terminar: ¡{preso}!")})
    for k, v in {
        "cab_pedido": ("Quero assim!", "I want this!", "¡Lo quiero así!"), "cab_pedido_livre": ("Me surpreenda!", "Surprise me!", "¡Sorpréndeme!"),
        "cab_pronto": ("Pronto!", "Done!", "¡Listo!"), "cab_dica": ("O que falta?", "What's missing?", "¿Qué falta?"),
        "cab_tudo_certo": ("Está lindo! Toque em Pronto ou invente mais um pouco.", "Looks great! Tap Done, or keep playing.", "¡Quedó precioso! Toca Listo o inventa un poco más."),
        "cab_a_vontade": ("Do seu jeito. A lâmpada mostra o que falta.", "Your way. The bulb shows what's missing.", "A tu manera. La bombilla muestra lo que falta."),
        "cab_livre_dica": ("Você manda: corte, pinte, modele. Quanto mais mudar, melhor.", "You're in charge: cut, dye, style. The bigger the change, the better.", "Tú mandas: corta, tiñe, modela. Cuanto más cambie, mejor."),
        "cab_molhado": ("Está molhado! Seca primeiro?", "It's wet! Dry it first?", "¡Está mojado! ¿Lo secas primero?"),
        "cab_curto": ("Ei! Menos, menos! O tônico resolve?", "Hey! Less, less! Can the tonic fix it?", "¡Eh! ¡Menos, menos! ¿El tónico lo arregla?"),
        "cab_curto_pra_prender": ("Não dá pra prender: está curto. O tônico faz crescer.", "Too short to tie. The tonic makes it grow.", "No se puede recoger: está corto. El tónico lo hace crecer."),
        "cab_ja_acabou": ("Já acabou? Ainda falta: {falta}.", "Done already? Still missing: {falta}.", "¿Ya está? Aún falta: {falta}."),
        "cab_gostou_1": ("Olha só... tá ficando bom!", "Oh... this is getting good!", "Mira... ¡va quedando bien!"), "cab_gostou_2": ("Era isso mesmo!", "That's exactly it!", "¡Eso mismo!"),
        "cab_gostou_3": ("Ai, que capricho!", "Wow, so neat!", "¡Ay, qué esmero!"), "cab_gostou_4": ("Já quero tirar foto!", "I want a photo already!", "¡Ya quiero una foto!"),
        "cab_fim_perfeito": ("Amei! Quem é essa pessoa no espelho?!", "I love it! Who's that in the mirror?!", "¡Me encanta! ¿Quién es en el espejo?"),
        "cab_fim_bom": ("Gostei! Ficou a minha cara.", "I like it! It's so me.", "¡Me gusta! Es muy yo."), "cab_fim_torto": ("Hmm. Cabelo cresce, né?", "Hmm. Hair grows back, right?", "Hmm. El pelo crece, ¿no?"),
        "cab_antes": ("Antes", "Before", "Antes"), "cab_depois": ("Depois", "After", "Después"), "cab_satisfacao": ("Gostou", "Liked it", "Le gustó"), "cab_tempo": ("uns {n} min", "about {n} min", "unos {n} min"),
        "mini_of_cabelo": ("Cabelo", "Hair", "Cabello"), "mini_of_cabelo_dica": ("Use as ferramentas no cabelo e gire a cadeira.", "Use the tools on the hair and spin the chair.", "Usa las herramientas en el pelo y gira la silla."),
    }.items():
        R.texto(k, v)
