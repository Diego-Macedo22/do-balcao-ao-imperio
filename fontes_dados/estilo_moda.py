"""Os pedidos do camarim de moda e a gente que volta sempre. Textos: (fala, dica, nome da ocasião).
O gosto de cada freguês da casa entra por cima da ocasião: o mesmo casamento com a Zuleica e com o Otávio pede dois looks."""
from estilo_cosplay import marcas, quer

MODA = {}


def M(id, dif, rar, tribo, q, cores, ms, pt, en, es, alt=(), dica_alt=(), foge="", evita="", sil="", simples=False):
    assert id not in MODA, id
    d = {"dif": dif, "rar": rar, "tribo": tribo, "quer": quer(q), "cores": cores.split(), "marcas": marcas(ms)}
    if alt: d["alt"] = [{"quer": quer(a[0]), "cores": a[1].split(), "marcas": marcas(a[2])} for a in alt]
    for k, v in (("foge", foge), ("evita", evita), ("sil", sil)):
        if v: d[k] = v.split()
    if simples: d["simples"] = True
    assert len(pt) == len(en) == len(es) == 3, id
    if dica_alt:
        assert len(alt) == 1 and len(dica_alt) == 3
        d["alt"][0]["dica"] = "dica_alt"
        pt, en, es = [v + (r,) for v, r in zip((pt, en, es), dica_alt)]
    MODA[id] = (d, pt, en, es)


# Quem volta: nome, modelo, o que gosta, o que não gosta. A frase é o que a pessoa diz de si.
GENTE = {
    "zuleica": ({"modelo": "cliente_normal_4", "temas": ["chamativo", "festa"], "cores": ["vermelho", "amarelo"], "e": ["joia"], "foge": ["minimal"]}, "Zuleica",
        "Discreta eu já fui. Não gostei.", "I've tried discreet. Didn't like it.", "Discreta ya fui. No me gustó."),
    "otavio": ({"modelo": "cliente_normal_9", "temas": ["minimal", "classico"], "cores": ["preto", "branco", "cinza"], "foge": ["chamativo", "fofo"]}, "Otávio",
        "Se alguém elogiar a roupa, é porque deu errado.", "If anyone compliments the outfit, it went wrong.", "Si alguien elogia la ropa, es que salió mal."),
    "bibi": ({"modelo": "cliente_normal_23", "temas": ["fofo", "romantico"], "cores": ["rosa", "branco"], "e": ["laco"], "foge": ["punk"]}, "Bibi",
        "Tem laço? Então tem jeito.", "Is there a bow? Then there's hope.", "¿Tiene lazo? Entonces tiene arreglo."),
    "kaue": ({"modelo": "cliente_normal_22", "temas": ["rua", "musica", "jovem"], "cores": ["preto", "verde"], "e": ["bone", "tenis"], "foge": ["formal"]}, "Kauê",
        "Gravata me dá coceira só de olhar.", "Just looking at a tie makes me itch.", "La corbata me da picazón solo de verla."),
    "dalva": ({"modelo": "cliente_normal_19", "temas": ["conforto", "classico"], "cores": ["bege", "verde", "azul"], "e": ["la"], "foge": ["rua"]}, "Dona Dalva",
        "Bonito que aperta é feio, minha gente.", "Pretty that pinches is ugly, dear.", "Lo bonito que aprieta es feo, mi gente."),
    "ravi": ({"modelo": "cliente_normal_18", "temas": ["boemio", "artistico", "natureza"], "cores": ["laranja", "marrom", "bege"], "e": ["colar", "flores"], "foge": ["formal"]}, "Ravi",
        "Roupa boa tem história e um botão diferente.", "Good clothes have a story and one odd button.", "La buena ropa tiene historia y un botón distinto."),
    "helo": ({"modelo": "cliente_normal_26", "temas": ["elegante", "trabalho"], "cores": ["azul", "preto"], "e": ["blazer", "relogio", "salto"], "foge": ["praia"]}, "Helô",
        "Tenho sete minutos e uma reunião.", "I have seven minutes and a meeting.", "Tengo siete minutos y una reunión."),
    "tonho": ({"modelo": "cliente_normal_27", "temas": ["campo", "casual"], "cores": ["vermelho", "azul", "marrom"], "e": ["xadrez", "jeans", "chapeu"], "foge": ["noite"]}, "Seu Tonho",
        "Se der pra subir em árvore com ela, eu levo.", "If I can climb a tree in it, I'll take it.", "Si puedo subir a un árbol con ella, me la llevo."),
    "nanda": ({"modelo": "cliente_normal", "temas": ["esportivo", "conforto"], "cores": ["laranja", "azul"], "e": ["tenis", "treino"], "foge": ["formal"]}, "Nanda",
        "Vou correndo. Sempre. Pra tudo.", "I'm running there. Always. To everything.", "Voy corriendo. Siempre. A todo."),
    "priscila": ({"modelo": "cliente_normal_5", "temas": ["retro", "danca"], "cores": ["vermelho", "amarelo", "azul"], "e": ["bolinhas", "volumosa", "lenco"], "foge": ["esportivo"]}, "Priscila",
        "Nasci na década errada e estou corrigindo isso.", "I was born in the wrong decade and I'm fixing it.", "Nací en la década equivocada y lo estoy corrigiendo."),
    "igor": ({"modelo": "cliente_normal_15", "temas": ["gotico", "musica", "misterio"], "cores": ["preto", "roxo"], "e": ["coturno", "couro"], "foge": ["fofo", "praia"]}, "Igor",
        "Pode ser de qualquer cor, desde que seja preto.", "Any color is fine, as long as it's black.", "Puede ser de cualquier color, mientras sea negro."),
    "marilu": ({"modelo": "cliente_normal_3", "temas": ["praia", "calor", "romantico"], "cores": ["amarelo", "verde", "branco"], "e": ["flores", "sandalia"], "foge": ["frio"]}, "Marilu",
        "Aqui dentro é sempre janeiro.", "In here it's always summer.", "Aquí dentro siempre es verano."),
}

# ------------------------------------------------------------------ trabalho
M("primeiro_emprego", 1, 0, "trabalho", "trabalho3 classico2 formal1 jovem1", "azul branco cinza", "e=camisa,blusa | onde=pernas;tema=trabalho | onde=pes;e=sapato",
  ("Começo na segunda. Quero parecer que já sei onde fica o banheiro.", "É escritório, mas o chefe usa meia de abacaxi. Sério, só que sem exagero.", "Primeiro dia no emprego"),
  ("I start on Monday. I want to look like I already know where the restroom is.", "It's an office, but the boss wears pineapple socks. Serious, without overdoing it.", "First day on the job"),
  ("Empiezo el lunes. Quiero parecer que ya sé dónde está el baño.", "Es oficina, pero el jefe lleva calcetines de piña. Serio, sin exagerar.", "Primer día de trabajo"), foge="punk praia", simples=True)
M("entrevista", 2, 0, "trabalho", "trabalho2 formal2 classico1", "azul preto branco cinza", "e=blazer,terno,camisa | e=relogio,bolsa,gravata | onde=pes;e=sapato",
  ("Três entrevistas essa semana e a mesma roupa em todas. Ela precisa dizer 'contrate' por mim.", "Nada que faça barulho quando eu cruzar as pernas.", "Entrevista decisiva"),
  ("Three interviews this week and the same outfit for all. It needs to say 'hire me' on my behalf.", "Nothing that makes noise when I cross my legs.", "The decisive interview"),
  ("Tres entrevistas esta semana y la misma ropa en todas. Tiene que decir 'contrátame' por mí.", "Nada que haga ruido al cruzar las piernas.", "Entrevista decisiva"),
  alt=[("minimal3 trabalho2 elegante2", "preto cinza bege", "onde=tronco;e=vestido | e=bolsa | onde=pes;e=sapato")],
  dica_alt=("Uma peça só, bolsa pro currículo e sapato discreto também resolvem.", "A one-piece outfit, a bag for my résumé and quiet shoes work too.", "También vale una sola prenda, bolso para el currículo y zapatos discretos."), foge="rua praia chamativo")
M("chefe_nova", 2, 1, "trabalho", "elegante3 trabalho2", "preto branco vermelho azul", "e=blazer,justa | onde=pes;e=salto,sapato | e=relogio,joia,bolsa",
  ("Fui promovida. Agora mando em gente que me ensinou a usar a impressora. Preciso entrar na sala e a sala entender.", "Uma cor firme, um corte reto. Quem manda não precisa gritar.", "A nova chefe"),
  ("I got promoted. Now I manage people who taught me to use the printer. I need to walk in and have the room get it.", "One firm color, one straight cut. Whoever's in charge doesn't need to shout.", "The new boss"),
  ("Me ascendieron. Ahora mando a gente que me enseñó a usar la impresora. Necesito entrar y que la sala lo entienda.", "Un color firme, un corte recto. Quien manda no necesita gritar.", "La nueva jefa"), foge="fofo")
M("videochamada", 1, 0, "trabalho", "trabalho2 conforto2", "azul branco cinza verde", "onde=tronco;tema=trabalho | onde=pernas,pes;tema=conforto | e=oculos,fones,cracha",
  ("Reunião por vídeo. Da cintura pra cima sou diretora. Da cintura pra baixo sou sofá.", "É isso mesmo: duas pessoas numa roupa só.", "Reunião por vídeo"),
  ("Video meeting. From the waist up I'm a director. From the waist down I'm a couch.", "That's right: two people in one outfit.", "Video meeting"),
  ("Reunión por video. De la cintura para arriba soy directora. Para abajo soy sofá.", "Así es: dos personas en una sola ropa.", "Reunión por video"))
M("professora", 1, 0, "trabalho", "trabalho2 conforto1 artistico1 classico1", "verde amarelo azul bege", "e=blusa,camisa,jardineira,macacao | e=oculos,livro,bolsa | onde=pes;tema=conforto,casual",
  ("Dou aula pra trinta crianças. A roupa precisa aguentar tinta, abraço e pergunta difícil.", "Prático, alegre e com onde guardar o giz.", "Professora de primeira série"),
  ("I teach thirty kids. The outfit must survive paint, hugs and hard questions.", "Practical, cheerful and with somewhere to keep the chalk.", "First-grade teacher"),
  ("Doy clase a treinta niños. La ropa tiene que aguantar pintura, abrazos y preguntas difíciles.", "Práctico, alegre y con dónde guardar la tiza.", "Maestra de primaria"), foge="noite")
M("jornalista", 2, 1, "trabalho", "jornalista3 trabalho2 aventura1 detetive2 casual1", "bege marrom azul branco", "e=camera,microfone | e=bolsa,mochila | e=longa,jaqueta,blazer",
  ("Vou cobrir a enchente de manhã e a inauguração à tarde, sem passar em casa.", "Tenho que ter as mãos livres pra segurar o que importa: a notícia.", "Repórter de rua"),
  ("I'm covering the flood in the morning and an opening in the afternoon, without stopping at home.", "I need my hands free to hold what matters: the story.", "Street reporter"),
  ("Cubro la inundación por la mañana y la inauguración por la tarde, sin pasar por casa.", "Necesito las manos libres para sostener lo que importa: la noticia.", "Reportera de calle"))
M("chef_visita", 2, 1, "trabalho", "classico1 elegante1 trabalho1 conforto1", "branco preto vermelho", "onde=tronco;cor=branco,preto | onde=pes;e=mocassim,sapato | e=lenco,gravata",
  ("Um crítico famoso vem ao meu restaurante e eu preciso sair da cozinha pra cumprimentar. Sem cheiro de alho no visual.", "Limpo, firme e com um toque no pescoço.", "A visita do crítico"),
  ("A famous critic is coming to my restaurant and I need to step out of the kitchen to greet them. No garlic in the look.", "Clean, steady and with a touch at the neck.", "The critic's visit"),
  ("Un crítico famoso viene a mi restaurante y tengo que salir de la cocina a saludar. Que el look no huela a ajo.", "Limpio, firme y con un toque en el cuello.", "La visita del crítico"))

# ------------------------------------------------------------------ festa e cerimônia
M("casamento_dia", 2, 0, "festa", "romantico3 festa1 classico1", "azul verde amarelo rosa", "onde=tronco;e=vestido,camisa,blazer | e=flores,laco,chapeu | onde=pes",
  ("Casamento no sítio, às dez da manhã, com vaca olhando. Sou convidada, não sou a noiva: nada de roubar a cena.", "Então branco, nem pensar. Flor pode.", "Casamento no sítio"),
  ("Wedding on a farm, ten in the morning, cows watching. I'm a guest, not the bride: no stealing the show.", "So white is out of the question. Flowers are fine.", "Farm wedding"),
  ("Boda en la finca, a las diez de la mañana, con vacas mirando. Soy invitada, no la novia: nada de robarme la escena.", "Así que blanco, ni pensarlo. Flores sí.", "Boda en la finca"),
  alt=[("campo3 romantico2 boemio2", "verde rosa amarelo", "e=blusa | e=saia | e=sandalia | e=palha,flores")],
  dica_alt=("Posso ir de saia e sandália. Só preciso de um detalhe campestre.", "A skirt and sandals work. Just add a countryside touch.", "Puedo llevar falda y sandalias. Solo falta un toque campestre."), evita="branco preto")
M("casamento_noite", 3, 1, "festa", "elegante3 festa2 noite2 formal1", "azul verde vermelho preto amarelo", "e=longa,terno | e=salto,sapato | e=joia,bolsa | e=luvas,joia,brilho",
  ("Sou madrinha, é à noite, tem escada de mármore e fotógrafo na escada. Você entendeu.", "A roupa desce a escada um segundo depois de mim.", "Madrinha de gala"),
  ("I'm in the wedding party, it's at night, there's a marble staircase and a photographer on it. You get it.", "The outfit comes down the stairs one second after me.", "Gala wedding party"),
  ("Soy madrina, es de noche, hay escalera de mármol y fotógrafo en la escalera. Ya me entendiste.", "La ropa baja la escalera un segundo después que yo.", "Madrina de gala"),
  alt=[("formal3 elegante3 classico2", "preto azul cinza", "e=smoking | e=calca;onde=pernas | e=joia | onde=pes;e=sapato")],
  dica_alt=("Se for de alfaiataria de gala, quero uma joia para pegar a luz do flash.", "With evening tailoring I want one jewel to catch the flash.", "Con traje de gala quiero una joya que atrape el flash."), foge="casual rua", evita="branco", sil="longa")
M("formatura", 2, 0, "festa", "festa2 formal2 elegante2", "azul preto vermelho amarelo", "onde=tronco;tema=festa,formal | onde=pes;e=sapato,salto | e=joia,gravata",
  ("Oito anos pra fazer uma faculdade de quatro. Hoje eu subo naquele palco e quero ser visto da última fileira.", "Festa, sim. Mas tem diploma: respeito.", "Formatura, finalmente"),
  ("Eight years for a four-year degree. Today I walk that stage and I want to be seen from the last row.", "A party, yes. But there's a diploma: show respect.", "Graduation, at last"),
  ("Ocho años para una carrera de cuatro. Hoy subo a ese escenario y quiero que me vean desde la última fila.", "Fiesta, sí. Pero hay diploma: respeto.", "Graduación, por fin"),
  alt=[("trabalho3 elegante2 formal2", "azul branco cinza", "e=blazer | e=calca,saia | e=relogio | e=sapato")],
  dica_alt=("O primeiro dia da minha profissão merece um bom blazer. E pontualidade!", "The first day of my career deserves a good blazer. And punctuality!", "Mi primer día de profesión merece una buena americana. ¡Y puntualidad!"), foge="praia esportivo")
M("quinze_anos", 2, 1, "festa", "danca2 festa2 romantico2 fofo1", "rosa roxo branco azul", "e=volumosa;onde=tronco,pernas | e=laco;onde=pes | e=presilha,laco,flores",
  ("Festa de quinze anos com valsa ensaiada. Se eu rodar, a saia tem que rodar também.", "Cor de sobremesa. Sapato que aguente a coreografia.", "Valsa dos quinze"),
  ("Fifteenth birthday with a rehearsed waltz. If I spin, the skirt has to spin too.", "Dessert colors. Shoes that survive the choreography.", "Fifteenth birthday waltz"),
  ("Fiesta de quince con vals ensayado. Si giro, la falda tiene que girar también.", "Color de postre. Zapatos que aguanten la coreografía.", "Vals de los quince"), sil="volumosa")
M("ano_novo", 2, 0, "festa", "festa3 praia1 chamativo1", "branco amarelo", "cor=branco;onde=tronco | e=joia,brilho | onde=pes",
  ("Virada na praia. Minha tia disse que a cor da roupa decide o ano. Quero paz e um pouquinho de dinheiro.", "Paz é uma cor. Dinheiro é outra, e brilha.", "Virada do ano"),
  ("New Year's Eve at the beach. My aunt says the color you wear decides your year. I want peace and a bit of money.", "Peace is one color. Money is another, and it shines.", "New Year's Eve"),
  ("Fin de año en la playa. Mi tía dice que el color decide el año. Quiero paz y un poquito de dinero.", "La paz es un color. El dinero es otro, y brilla.", "Nochevieja"), evita="preto")
M("aniversario_crianca", 1, 0, "festa", "casual2 jovem1 conforto1 fofo1", "amarelo vermelho azul rosa", "onde=pes;e=tenis | e=camiseta,macacao,moletom | e=bone,presilha,oculos,mochila",
  ("Festa do meu sobrinho de cinco anos. Tem cama elástica, brigadeiro e um palhaço que me odeia.", "Vou sentar no chão, correr e levar bolo no cabelo.", "Festinha do sobrinho"),
  ("My five-year-old nephew's party. There's a trampoline, fudge balls and a clown who hates me.", "I'll sit on the floor, run around and get cake in my hair.", "Nephew's party"),
  ("Fiesta de mi sobrino de cinco años. Hay cama elástica, dulces y un payaso que me odia.", "Me sentaré en el suelo, correré y acabaré con tarta en el pelo.", "Fiestita del sobrino"), foge="formal noite")
M("baile_mascaras", 3, 2, "festa", "festa2 misterio3 elegante2 noite1", "preto vermelho amarelo roxo", "e=mascara | e=longa,terno | e=luvas,joia | onde=pes;e=salto,sapato",
  ("Um convite sem remetente: baile à meia-noite, rosto coberto. Eu vou, claro que eu vou.", "Quero que perguntem quem eu era, só no dia seguinte.", "Baile de máscaras"),
  ("An invitation with no sender: a ball at midnight, faces covered. I'm going, of course I'm going.", "I want them to ask who I was, but only the next day.", "Masked ball"),
  ("Una invitación sin remitente: baile a medianoche, rostro cubierto. Voy, claro que voy.", "Quiero que pregunten quién era yo, pero al día siguiente.", "Baile de máscaras"), foge="casual")
M("tapete_vermelho", 3, 3, "festa", "festa3 elegante3 chamativo2 noite1", "vermelho amarelo verde preto", "e=brilho;onde=tronco,cabeca,detalhe,pes | e=longa,terno | e=luvas,bolsa | onde=pes;e=salto,sapato | onde=cabelo",
  ("Meu curta-metragem foi indicado. O tapete tem nove metros e eu pretendo usar os nove.", "É estreia. Se as luzes não brigarem pela roupa, ela está errada.", "Tapete vermelho"),
  ("My short film got nominated. The carpet is nine meters long and I intend to use all nine.", "It's a premiere. If the lights don't fight over the outfit, it's the wrong one.", "Red carpet"),
  ("Nominaron mi cortometraje. La alfombra tiene nueve metros y pienso usar los nueve.", "Es un estreno. Si las luces no se pelean por la ropa, no es la correcta.", "Alfombra roja"),
  alt=[("formal3 classico2 elegante3", "preto branco amarelo", "e=smoking | e=calca | e=joia | onde=pes;e=sapato | onde=cabelo")],
  dica_alt=("Um smoking impecável deixa todo o brilho por conta das joias.", "A sharp tux leaves the sparkle to the jewelry.", "Con un esmoquin impecable las joyas ponen el brillo."), foge="casual campo")
M("jantar_sogros", 2, 0, "encontro", "classico3 romantico1 conforto1 elegante1", "azul bege verde branco", "e=camisa,blusa,cardiga,la,casaco | onde=pes;e=sapato | e=relogio,colar,laco",
  ("Jantar com os pais dela. O pai é militar, a mãe é dentista. Vão reparar em tudo, inclusive no meu siso.", "Pareça alguém que devolve ferramenta emprestada.", "Jantar com os sogros"),
  ("Dinner with her parents. Dad's in the military, mom's a dentist. They'll notice everything, wisdom teeth included.", "Look like someone who returns borrowed tools.", "Dinner with the in-laws"),
  ("Cena con sus padres. Él es militar, ella es dentista. Se fijarán en todo, hasta en mi muela del juicio.", "Que parezca alguien que devuelve las herramientas prestadas.", "Cena con los suegros"), foge="punk chamativo rua", simples=True)

# ------------------------------------------------------------------ encontro e romance
M("primeiro_encontro", 1, 0, "encontro", "romantico2 casual2", "vermelho rosa azul branco", "onde=tronco | e=coracao,flores,lenco,relogio | onde=pes",
  ("Primeiro encontro. Quero parecer arrumada sem parecer que passei três horas me arrumando. Passei quatro.", "Aquele capricho que finge que é acaso.", "Primeiro encontro"),
  ("First date. I want to look nice without looking like I spent three hours on it. I spent four.", "Effort that pretends to be an accident.", "First date"),
  ("Primera cita. Quiero verme bien sin que parezca que tardé tres horas. Tardé cuatro.", "Ese esmero que finge ser casualidad.", "Primera cita"), foge="formal", simples=True)
M("pedido_casamento", 2, 1, "encontro", "romantico3 elegante2", "azul branco vermelho preto", "e=blazer,vestido,terno,colete | e=flores | onde=pes;e=sapato,laco",
  ("Hoje eu me ajoelho. O restaurante sabe, o violinista sabe, só ela não sabe. A calça precisa dobrar bem.", "Leve alguma coisa nas mãos que não seja a caixinha.", "O pedido"),
  ("Tonight I get down on one knee. The restaurant knows, the violinist knows, she doesn't. The trousers must bend well.", "Bring something in hand that isn't the little box.", "The proposal"),
  ("Hoy me arrodillo. El restaurante lo sabe, el violinista lo sabe, solo ella no. El pantalón tiene que doblar bien.", "Lleva algo en las manos que no sea la cajita.", "La pedida"), foge="esportivo")
M("ex_na_festa", 2, 1, "encontro", "noite2 chamativo1 elegante2 rua1", "preto vermelho", "cor=preto,vermelho;onde=tronco | e=salto,coturno,sapato | e=joia,escuro",
  ("Meu ex vai estar lá. Não quero vingança. Quero que ele derrube a bebida.", "Uma cor só já resolve. Você sabe qual.", "A festa em que ele vai estar"),
  ("My ex will be there. I don't want revenge. I want him to drop his drink.", "One color is enough. You know which.", "The party where he'll be"),
  ("Mi ex va a estar ahí. No quiero venganza. Quiero que se le caiga la bebida.", "Un solo color basta. Tú sabes cuál.", "La fiesta donde estará él"), foge="fofo conforto")
M("bodas_ouro", 2, 1, "encontro", "classico3 elegante2 romantico1", "amarelo branco bege", "cor=amarelo;onde=detalhe,bracos,pes,tronco,maos | e=vestido,terno,blazer,colete | e=joia,relogio,flores",
  ("Cinquenta anos casados e ele ainda ronca. Vamos renovar os votos no mesmo salão, com a mesma música.", "Cinquenta tem nome de metal. Pode pôr um pouco dele.", "Bodas de ouro"),
  ("Fifty years married and he still snores. We're renewing our vows in the same hall, with the same song.", "Fifty is named after a metal. Add a little of it.", "Golden anniversary"),
  ("Cincuenta años casados y todavía ronca. Renovamos los votos en el mismo salón, con la misma canción.", "Cincuenta tiene nombre de metal. Pon un poco.", "Bodas de oro"), foge="punk rua")
M("piquenique", 1, 0, "encontro", "campo2 romantico2 casual1 calor1", "verde amarelo vermelho branco", "e=vestido,xadrez,macacao,listras | e=palha,lenco,flores,sacola,bolsa | onde=pes",
  ("Piquenique no gramado. Eu levo o bolo, ele leva as formigas.", "Vai ter grama, sol e uma toalha quadriculada.", "Piquenique no gramado"),
  ("Picnic on the lawn. I bring the cake, he brings the ants.", "There'll be grass, sun and a checkered cloth.", "Picnic on the lawn"),
  ("Picnic en el césped. Yo llevo la tarta, él lleva las hormigas.", "Habrá césped, sol y un mantel a cuadros.", "Picnic en el césped"),
  alt=[("boemio3 calor2 romantico2", "bege verde rosa", "e=blusa | e=saia,shorts | e=sandalia | e=palha")],
  dica_alt=("Se o sol apertar, prefiro palha na cabeça e os pés frescos.", "If the sun gets fierce, give me a straw hat and cool feet.", "Si aprieta el sol, prefiero sombrero de paja y pies frescos."), foge="noite formal")

# ------------------------------------------------------------------ praia, calor, viagem
M("praia_sabado", 1, 0, "praia", "praia3 calor2 casual1", "amarelo azul laranja branco", "e=shorts,vestido,regata,listras | onde=pes;e=sandalia | e=escuro,palha,sacola,chapeu",
  ("Sábado, trinta e oito graus, ônibus lotado pra praia. Eu não desisto.", "Areia entra em tudo que é fechado.", "Sábado de praia"),
  ("Saturday, thirty-eight degrees, a packed bus to the beach. I'm not giving up.", "Sand gets into anything closed.", "Beach Saturday"),
  ("Sábado, treinta y ocho grados, autobús lleno a la playa. No me rindo.", "La arena entra en todo lo cerrado.", "Sábado de playa"), foge="frio formal")
M("cruzeiro", 2, 1, "praia", "praia2 classico1 elegante1 festa1", "azul branco vermelho", "e=listras,camisa,vestido | cor=azul,branco;onde=tronco | e=escuro,lenco,chapeu,quepe | onde=pes",
  ("Ganhei um cruzeiro num sorteio de farmácia. Quero parecer que eu sempre viajo de navio.", "Vista-me com as cores de uma boia salva-vidas.", "Cruzeiro premiado"),
  ("I won a cruise in a drugstore raffle. I want to look like I always travel by ship.", "Dress me in the colors of a life ring.", "Prize cruise"),
  ("Gané un crucero en un sorteo de farmacia. Quiero parecer que siempre viajo en barco.", "Vísteme con los colores de un salvavidas.", "Crucero premiado"))
M("luau", 1, 1, "praia", "praia3 boemio2 festa1", "laranja amarelo verde vermelho", "e=flores | onde=pes;e=sandalia | e=colar,pulseira",
  ("Luau na areia, fogueira, violão desafinado. Alguém vai cantar aquela música. Provavelmente eu.", "Flor onde der, pé quase descalço.", "Luau"),
  ("Beach party on the sand, bonfire, out-of-tune guitar. Somebody will sing that song. Probably me.", "Flowers wherever they fit, feet nearly bare.", "Bonfire on the beach"),
  ("Fiesta en la arena, fogata, guitarra desafinada. Alguien cantará esa canción. Probablemente yo.", "Flores donde se pueda, pies casi descalzos.", "Fogata en la playa"), foge="formal frio")
M("mochilao", 1, 0, "viagem", "aventura2 conforto2 casual1", "verde bege marrom azul", "e=mochila | onde=pes;e=tenis,bota | onde=pernas;e=bolsos,jeans,shorts,treino",
  ("Vinte dias, seis cidades, uma mochila. O que eu vestir hoje é o que eu tenho.", "Uma roupa que sirva pra trilha, museu e rodoviária.", "Mochilão de vinte dias"),
  ("Twenty days, six cities, one backpack. What I wear today is all I have.", "One outfit for the trail, the museum and the bus station.", "Twenty-day backpacking"),
  ("Veinte días, seis ciudades, una mochila. Lo que me ponga hoy es lo que tengo.", "Una ropa para el sendero, el museo y la terminal.", "Mochilero veinte días"), foge="formal noite")
M("aeroporto", 1, 0, "viagem", "conforto3 casual2", "cinza azul preto bege", "onde=tronco;tema=conforto | onde=pes;e=tenis,sapato,sandalia | e=bolsa,mochila,fones,escuro",
  ("Onze horas de voo, no assento do meio, entre dois homens de ombro largo.", "Quero dormir em pé na fila e ainda ficar bem na foto do passaporte.", "Voo de onze horas"),
  ("Eleven hours of flight, middle seat, between two broad-shouldered men.", "I want to sleep standing in line and still look good at passport control.", "Eleven-hour flight"),
  ("Once horas de vuelo, en el asiento del medio, entre dos hombres de hombros anchos.", "Quiero dormir de pie en la fila y aun así salir bien en migración.", "Vuelo de once horas"),
  alt=[("esportivo3 rua2 conforto2", "preto azul branco", "e=treino;onde=tronco,pernas | e=tenis | e=fones")],
  dica_alt=("Também topo roupa de treino. Se o bebê chorar, aumento o volume.", "Workout clothes work too. If the baby cries I turn up the volume.", "También me vale ropa de entrenar. Si llora el bebé, subo el volumen."), foge="formal festa")
M("turista_foto", 2, 1, "viagem", "aventura1 artistico1 praia1 casual2", "amarelo branco azul laranja", "e=camera | e=chapeu,bone | onde=pes;tema=conforto,casual,praia | e=bolsa,sacola,flores",
  ("Vou posar na frente de tudo: estátua, ponte, pombo. Quero ser reconhecido como turista a cem metros.", "Uma coisa no pescoço, uma na cabeça e zero vergonha.", "Turista profissional"),
  ("I'll pose in front of everything: statue, bridge, pigeon. I want to be spotted as a tourist from a hundred meters.", "Something around the neck, something on the head and zero shame.", "Professional tourist"),
  ("Voy a posar delante de todo: estatua, puente, paloma. Quiero que me reconozcan como turista a cien metros.", "Algo en el cuello, algo en la cabeza y cero vergüenza.", "Turista profesional"))

# ------------------------------------------------------------------ frio
M("serra", 1, 1, "frio", "frio3 conforto2", "vermelho bege marrom verde", "e=la | e=gorro,cachecol | onde=pes;e=bota",
  ("Vou subir a serra. Disseram que lá o café congela antes de chegar na boca.", "Quanto mais cara de novelo, melhor.", "Fim de semana na serra"),
  ("I'm heading up to the mountains. They say coffee freezes there before it reaches your mouth.", "The more it looks like a ball of yarn, the better.", "Mountain weekend"),
  ("Subo a la sierra. Dicen que allí el café se congela antes de llegar a la boca.", "Cuanta más cara de ovillo, mejor.", "Fin de semana en la sierra"), foge="praia calor")
M("inverno_chique", 2, 1, "frio", "frio2 elegante3 classico1", "bege branco cinza preto", "e=longa,casaco | e=luvas,cachecol,boina,chapeu | onde=pes;e=bota,sapato,salto",
  ("Está frio, mas eu não aceito parecer um saco de dormir. Tem como?", "Casaco comprido, poucas cores e as mãos protegidas.", "Frio com classe"),
  ("It's cold, but I refuse to look like a sleeping bag. Can it be done?", "A long coat, few colors and covered hands.", "Cold with class"),
  ("Hace frío, pero me niego a parecer un saco de dormir. ¿Se puede?", "Abrigo largo, pocos colores y las manos cubiertas.", "Frío con clase"), foge="esportivo", sil="longa")
M("cha_livraria", 1, 0, "frio", "conforto2 classico1 artistico1 romantico1", "marrom verde bege vermelho", "e=livro,oculos | e=la,camisa,blusa | onde=pes;e=sapato,bota",
  ("Tarde de chuva, livraria, chá. Quero ser a pessoa que está sempre lendo no canto.", "Aconchego com um volume debaixo do braço.", "Tarde na livraria"),
  ("Rainy afternoon, bookshop, tea. I want to be the person who's always reading in the corner.", "Coziness with a volume under the arm.", "Bookshop afternoon"),
  ("Tarde de lluvia, librería, té. Quiero ser la persona que siempre lee en el rincón.", "Calidez con un tomo bajo el brazo.", "Tarde de librería"), foge="chamativo esportivo", simples=True)
M("fogueira_junina", 2, 1, "campo", "campo3 festa1 danca1", "vermelho amarelo azul", "e=xadrez | e=palha,chapeu,tranca,lenco | onde=pes;e=bota,sandalia | onde=pernas",
  ("Arraial na praça: quadrilha às oito, quentão às oito e cinco. Meu par é o padeiro.", "Quadriculado obrigatório, chapéu quase.", "Arraial na praça"),
  ("June country fair in the square: square dance at eight, hot punch at five past. My partner is the baker.", "Plaid is mandatory, hat almost.", "Country fair in the square"),
  ("Verbena en la plaza: baile a las ocho, ponche a las ocho y cinco. Mi pareja es el panadero.", "Cuadros obligatorios, sombrero casi.", "Verbena en la plaza"), foge="formal noite")

# ------------------------------------------------------------------ rua, música, esporte
M("show_rock", 1, 0, "rua", "musica3 rua2", "preto vermelho", "cor=preto;onde=tronco,pernas,pes | e=jeans,couro,jaqueta | onde=pes;e=bota,coturno,tenis",
  ("Show da banda que eu ouço desde os treze. Vou pra grade. Sobreviver é opcional.", "Nada de branco, nada que eu chore se rasgar.", "Show na grade"),
  ("Concert of the band I've listened to since I was thirteen. Front row. Surviving is optional.", "Nothing white, nothing I'd cry over if it rips.", "Front-row concert"),
  ("Concierto de la banda que escucho desde los trece. Voy a la primera fila. Sobrevivir es opcional.", "Nada blanco, nada que me haga llorar si se rompe.", "Concierto en primera fila"),
  alt=[("gotico3 noite2 musica2", "preto roxo vermelho", "onde=tronco;cor=preto | e=saia,vestido | e=coturno | e=colar,luvas")],
  dica_alt=("Uma saia escura e sola pesada aguentam qualquer refrão.", "A dark skirt and heavy soles can handle any chorus.", "Una falda oscura y suelas gruesas aguantan cualquier estribillo."), foge="romantico formal", evita="branco rosa")
M("batalha_rima", 2, 1, "rua", "rua3 musica2 jovem1", "preto verde laranja amarelo", "e=bone,gorro,bandana | onde=pes;e=tenis | e=moletom,jaqueta,camiseta | e=joia,colar,fones,escuro",
  ("Hoje eu subo na caixa de som e rimo com o nome do adversário. Ele se chama Wellington. Já estou nervoso.", "Largo, na cabeça alguma coisa, no pé algo que bata no chão.", "Batalha de rima"),
  ("Tonight I get on the speaker and rhyme with my opponent's name. His name is Wellington. I'm already nervous.", "Loose, something on the head, something on the feet that hits the ground.", "Rap battle"),
  ("Hoy subo al altavoz y rimo con el nombre de mi rival. Se llama Wellington. Ya estoy nervioso.", "Ancho, algo en la cabeza, algo en los pies que pegue en el suelo.", "Batalla de rimas"), foge="formal romantico")
M("skatista", 1, 1, "rua", "rua2 jovem2 casual1 esportivo1", "preto vermelho azul branco", "onde=pes;e=tenis | e=jeans,rasgada,shorts | e=bone,gorro | e=munhequeira,mochila,luvas",
  ("Vou estrear na pista nova. Vou cair. Quero cair com estilo.", "Pano resistente embaixo, aba em cima.", "Estreia na pista"),
  ("I'm debuting at the new skate park. I will fall. I want to fall in style.", "Tough fabric below, a brim on top.", "Skate park debut"),
  ("Voy a estrenar la pista nueva. Me voy a caer. Quiero caerme con estilo.", "Tela resistente abajo, visera arriba.", "Estreno en la pista"), foge="formal romantico")
M("academia", 1, 0, "esporte", "esportivo3 conforto1", "azul laranja preto verde", "e=regata,treino,camiseta | onde=pernas;e=treino,shorts | onde=pes;e=tenis",
  ("Paguei o ano inteiro da academia. Hoje é doze de outubro e eu vou estrear.", "Precisa secar rápido e não cair quando eu pular.", "Estreia na academia"),
  ("I paid for the gym for the whole year. It's October 12th and today's my debut.", "It must dry fast and stay put when I jump.", "First day at the gym"),
  ("Pagué el gimnasio del año entero. Es doce de octubre y hoy me estreno.", "Tiene que secar rápido y no caerse cuando salte.", "Estreno en el gimnasio"), foge="formal elegante")
M("corrida_cinco", 2, 1, "esporte", "esportivo3 calor1", "laranja azul amarelo", "onde=pes;tema=esportivo | e=testeira,bone,rabo | e=regata,camiseta | e=munhequeira",
  ("Corrida de cinco quilômetros pela cidade. Treinei dois. Os outros três são fé.", "Suor escorre da testa e dos braços: pense nisso.", "Corrida da cidade"),
  ("Five-kilometer city race. I trained for two. The other three are faith.", "Sweat runs from the forehead and arms: think about that.", "City race"),
  ("Carrera de cinco kilómetros por la ciudad. Entrené dos. Los otros tres son fe.", "El sudor baja de la frente y los brazos: piensa en eso.", "Carrera de la ciudad"), foge="formal frio")
M("torcida", 1, 0, "esporte", "esportivo2 casual2 jovem1", "verde amarelo", "cor=verde,amarelo;onde=tronco | e=bone,cachecol,pintura,testeira | onde=pes;e=tenis",
  ("Final do campeonato. Meu time é verde e amarelo e minha voz já foi embora no aquecimento.", "Se o estádio apagar a luz, quero que me achem.", "Final do campeonato"),
  ("Championship final. My team is green and yellow and my voice left during warm-up.", "If the stadium lights go out, I want to be found.", "Championship final"),
  ("Final del campeonato. Mi equipo es verde y amarillo y mi voz se fue en el calentamiento.", "Si se apaga la luz del estadio, quiero que me encuentren.", "Final del campeonato"), evita="vermelho azul")

# ------------------------------------------------------------------ campo, feira, arte
M("feira_arte", 1, 0, "arte", "artistico2 boemio2 campo1", "laranja marrom verde bege", "e=flores,longa,macacao,listras | e=bolsa,colar,pulseira,lenco | onde=pes",
  ("Vou vender minhas cerâmicas na feira da praça. Preciso combinar com um vaso torto.", "Cores de terra, tecido solto e uma coisa feita à mão.", "Feira de arte"),
  ("I'm selling my ceramics at the square's fair. I need to match a crooked vase.", "Earthy colors, loose fabric and something handmade.", "Art fair"),
  ("Voy a vender mis cerámicas en la feria de la plaza. Tengo que combinar con un jarrón torcido.", "Colores de tierra, tela suelta y algo hecho a mano.", "Feria de arte"), foge="formal esportivo")
M("vernissage", 2, 1, "arte", "artistico3 minimal2 elegante1", "preto branco", "cor=preto;onde=tronco,pernas | e=oculos,boina | onde=pes;e=sapato,bota,salto",
  ("Abertura de exposição. Vou ficar quarenta minutos na frente de um quadro todo azul, dizendo 'hum'.", "Quem entende de arte se veste de sombra e põe uma coisa redonda.", "Abertura de exposição"),
  ("Gallery opening. I'll spend forty minutes in front of an all-blue painting saying 'hmm'.", "People who get art dress like a shadow and add something round.", "Gallery opening"),
  ("Inauguración de exposición. Pasaré cuarenta minutos ante un cuadro todo azul diciendo 'mmm'.", "Quien entiende de arte se viste de sombra y se pone algo redondo.", "Inauguración de arte"),
  alt=[("boemio3 artistico3 retro1", "preto bege marrom", "e=longa,solta | e=chapeu | e=bolsa | onde=tronco,pernas;cor=preto")],
  dica_alt=("Se eu parecer artista, melhor. Aba redonda e espaço pro catálogo.", "Even better if I look like an artist. A round brim and room for a catalog.", "Mejor si parezco artista. Ala redonda y sitio para el catálogo."), foge="esportivo campo", simples=True)
M("sarau", 2, 1, "arte", "boemio3 artistico2 romantico1", "marrom vermelho roxo verde", "e=longa,colete,larga | e=boina,flores,chapeu,ondulado,cacheado | e=livro,colar,pulseira",
  ("Vou ler meus poemas em público. São todos sobre a minha samambaia. Quero que levem a sério.", "Algo solto, algo na cabeça e o caderno na mão.", "Noite de poesia"),
  ("I'm reading my poems in public. They're all about my fern. I want to be taken seriously.", "Something loose, something on the head and the notebook in hand.", "Poetry night"),
  ("Voy a leer mis poemas en público. Son todos sobre mi helecho. Quiero que me tomen en serio.", "Algo suelto, algo en la cabeza y el cuaderno en la mano.", "Noche de poesía"), foge="esportivo")
M("horta", 1, 0, "campo", "campo3 conforto1 natureza1", "verde marrom azul bege", "e=macacao,xadrez,jeans | e=palha,lenco,chapeu,bandana | onde=pes;e=bota,sandalia",
  ("Comprei um sítio. Não sei distinguir alface de couve, mas a roupa eu acerto.", "Vai sujar de terra com muita dignidade.", "Mudança pro sítio"),
  ("I bought a little farm. I can't tell lettuce from kale, but the outfit I'll get right.", "It'll get dirty with great dignity.", "Moving to the farm"),
  ("Compré una finca. No distingo lechuga de col, pero con la ropa voy a acertar.", "Se va a ensuciar de tierra con mucha dignidad.", "Mudanza al campo"), foge="noite formal")
M("rodeio", 2, 2, "campo", "campo3 chamativo1 festa2", "marrom vermelho azul branco", "e=chapeu | e=xadrez,couro,jaqueta | onde=pes;e=bota | e=jeans | e=lenco,cinto,joia",
  ("Final de rodeio. Eu não monto em boi nenhum, só quero fazer sombra de quem monta.", "Comece pela aba larga e termine no salto da bota.", "Noite de rodeio"),
  ("Rodeo finals. I'm not riding any bull, I just want to cast the shadow of someone who does.", "Start with the wide brim and finish at the boot heel.", "Rodeo night"),
  ("Final de rodeo. No monto ningún toro, solo quiero hacer sombra de quien sí.", "Empieza por el ala ancha y termina en el tacón de la bota.", "Noche de rodeo"), foge="minimal")

# ------------------------------------------------------------------ retrô, dança, escola, dia a dia
M("baile_retro", 2, 1, "danca", "retro3 danca2 festa1", "vermelho preto amarelo branco", "e=bolinhas,volumosa,colete | e=lenco,laco,franja,topete | onde=pes;tema=retro,danca",
  ("Baile dos anos dourados no clube. A orquestra tem média de idade de oitenta e dois anos e não perdoa erro.", "Rodado, pintadinho, cabelo armado. Ou colete e topete.", "Baile dos anos dourados"),
  ("Golden-oldies dance at the club. The orchestra's average age is eighty-two and it forgives nothing.", "Full skirt, polka dots, big hair. Or a waistcoat and a quiff.", "Golden-oldies dance"),
  ("Baile de los años dorados en el club. La orquesta promedia ochenta y dos años y no perdona.", "Con vuelo, de lunares, pelo armado. O chaleco y tupé.", "Baile de los años dorados"),
  alt=[("classico3 danca2 retro2", "preto branco cinza", "e=colete | e=topete | e=calca | onde=pes;e=sapato")],
  dica_alt=("Quero o cabelo tão alinhado quanto os botões do colete.", "I want my hair as neat as the buttons on my vest.", "Quiero el pelo tan impecable como los botones del chaleco."), foge="esportivo")
M("aula_danca", 1, 0, "danca", "danca3 conforto1 romantico1", "vermelho preto rosa", "onde=pes;tema=danca | e=saia,vestido,calca | e=pulseira,faixa,flores",
  ("Primeira aula de dança de salão. Tenho dois pés esquerdos e um vizinho que se inscreveu junto.", "Barra que gira e sapato que escorrega um pouquinho.", "Aula de dança de salão"),
  ("First ballroom class. I have two left feet and a neighbor who signed up too.", "A hem that twirls and shoes that slide a little.", "Ballroom class"),
  ("Primera clase de baile de salón. Tengo dos pies izquierdos y un vecino que también se apuntó.", "Un bajo que gire y zapatos que resbalen un poquito.", "Clase de baile de salón"), foge="frio")
M("discoteca", 3, 2, "danca", "retro2 noite2 chamativo3 musica1 festa1", "amarelo roxo rosa branco", "e=volumoso;onde=cabelo | e=brilho,larga | e=escuro,joia | onde=pes",
  ("Noite da discoteca. Tem globo de espelho, pista que acende e meu tio com uma calça que ele nunca devolveu.", "Cabelo maior que a porta. Calça mais larga que a razão.", "Noite da discoteca"),
  ("Disco night. There's a mirror ball, a light-up floor and my uncle in trousers he never returned.", "Hair bigger than the door. Trousers wider than reason.", "Disco night"),
  ("Noche de discoteca. Hay bola de espejos, pista que se enciende y mi tío con un pantalón que nunca devolvió.", "Pelo más grande que la puerta. Pantalón más ancho que la razón.", "Noche de discoteca"), foge="minimal campo")
M("volta_aulas", 1, 0, "escola", "escolar2 jovem2 casual2", "azul vermelho branco amarelo", "e=mochila | onde=pes;e=tenis,sapato | e=jaqueta,uniforme,camiseta,moletom,saia",
  ("Voltei a estudar aos trinta e sete. Quero sentar no fundão com dignidade.", "Nas costas, os livros. No pé, algo que corra quando o sinal tocar.", "Volta às aulas"),
  ("I went back to school at thirty-seven. I want to sit in the back row with dignity.", "Books on the back. On the feet, something that runs when the bell rings.", "Back to school"),
  ("Volví a estudiar a los treinta y siete. Quiero sentarme al fondo con dignidad.", "En la espalda, los libros. En los pies, algo que corra cuando suene el timbre.", "Vuelta a clases"), foge="noite formal")
M("colegio_antigo", 2, 1, "escola", "escolar2 classico2 retro2", "azul verde vermelho bege", "e=blazer,uniforme | e=gravata,xadrez,cachecol | onde=pes;e=sapato | e=oculos,livro",
  ("Encontro de vinte anos da turma do colégio. Quero ir de mim mesmo, só que melhor passado.", "Um escudo no peito, alguma coisa listrada ou quadriculada.", "Encontro da turma"),
  ("Twenty-year high school reunion. I want to go as myself, only better ironed.", "A crest on the chest, something striped or plaid.", "Class reunion"),
  ("Reencuentro de veinte años de la clase. Quiero ir de mí mismo, pero mejor planchado.", "Un escudo en el pecho, algo a rayas o a cuadros.", "Reencuentro de la clase"), foge="praia esportivo")
M("domingo_preguica", 1, 0, "dia", "conforto3 casual2", "cinza azul rosa bege", "e=moletom,la,camiseta | onde=pernas;tema=conforto | onde=pes;tema=conforto,casual",
  ("Domingo. Meu único compromisso é a padaria e talvez nem isso.", "Se der pra cochilar com ela, está aprovada.", "Domingo de preguiça"),
  ("Sunday. My only appointment is the bakery, and maybe not even that.", "If I can nap in it, it's approved.", "Lazy Sunday"),
  ("Domingo. Mi único compromiso es la panadería, y quizá ni eso.", "Si puedo echarme la siesta con ella, aprobada.", "Domingo de pereza"), foge="formal noite festa", simples=True)
M("mercado_vizinha", 1, 0, "dia", "casual3 minimal1", "azul branco verde bege", "e=jeans | onde=pes;e=tenis,sapato,sandalia | e=sacola,bolsa",
  ("Vou só ao mercado. Mas a dona Cida fica na janela e ela repara.", "O básico do básico, do jeito certo, com lugar pras laranjas.", "Ida ao mercado"),
  ("I'm just going to the market. But Mrs. Cida sits at the window and she notices.", "The basics of basics, done right, with room for the oranges.", "Market run"),
  ("Solo voy al mercado. Pero doña Cida está en la ventana y se fija.", "Lo básico de lo básico, bien hecho, con sitio para las naranjas.", "Ida al mercado"), foge="formal noite chamativo", simples=True)
M("mudanca_casa", 1, 0, "dia", "casual1 conforto2 campo1 trabalho1", "azul cinza laranja branco", "e=macacao,moletom,camiseta,xadrez | onde=pes;e=tenis,bota | e=bandana,bone,luvas,testeira",
  ("Dia de mudança: quatro lances de escada e um piano que minha irmã jura que é leve.", "Cabelo preso ou coberto, mão protegida.", "Dia de mudança"),
  ("Moving day: four flights of stairs and a piano my sister swears is light.", "Hair tied or covered, hands protected.", "Moving day"),
  ("Día de mudanza: cuatro tramos de escalera y un piano que mi hermana jura que es ligero.", "Pelo recogido o cubierto, manos protegidas.", "Día de mudanza"), foge="formal noite")
M("passeio_cachorro", 1, 0, "dia", "casual2 esportivo1 conforto2", "verde laranja azul", "onde=pes;e=tenis | e=jaqueta,moletom,treino,xadrez | e=bone,gorro,bolsa,escuro",
  ("Meu cachorro tem trinta quilos e opinião. Eu só seguro a ponta da guia.", "Confortável, mas vai que encontro alguém com outro cachorro.", "Passeio com o cachorro"),
  ("My dog weighs thirty kilos and has opinions. I just hold the other end of the leash.", "Comfortable, but what if I meet someone with another dog.", "Dog walk"),
  ("Mi perro pesa treinta kilos y tiene opiniones. Yo solo sostengo la otra punta de la correa.", "Cómodo, pero por si me encuentro a alguien con otro perro.", "Paseo con el perro"), foge="formal noite", simples=True)

# ------------------------------------------------------------------ figuras
M("magico_festa", 2, 2, "palco", "festa2 elegante1 circo1 magia1", "preto vermelho roxo branco", "e=alto | e=smoking,terno,colete | e=gravata,luvas,laco | onde=pes;e=sapato",
  ("Sou mágico de festa infantil e meu coelho está de licença. Preciso impressionar sozinho.", "A cabeça precisa esconder uma pomba.", "Mágico substituto"),
  ("I'm a party magician and my rabbit's on leave. I need to impress on my own.", "My head must be able to hide a dove.", "Substitute magician"),
  ("Soy mago de fiestas y mi conejo está de baja. Tengo que impresionar solo.", "La cabeza tiene que esconder una paloma.", "Mago suplente"))
M("cantora_bar", 2, 1, "palco", "musica3 noite2 elegante1", "vermelho preto amarelo", "e=microfone,brilho,joia | e=vestido,couro,jaqueta | onde=pes;e=salto,bota,coturno | onde=cabelo",
  ("Canto no bar às sextas. Doze pessoas, três estão dormindo. Eu me visto pras outras nove.", "Quando o holofote bater, alguma coisa em mim tem que responder.", "Sexta no bar"),
  ("I sing at the bar on Fridays. Twelve people, three are asleep. I dress for the other nine.", "When the spotlight hits, something on me has to answer.", "Friday at the bar"),
  ("Canto en el bar los viernes. Doce personas, tres dormidas. Me visto para las otras nueve.", "Cuando me dé el foco, algo en mí tiene que responder.", "Viernes en el bar"),
  alt=[("festa3 musica2 chamativo2", "roxo amarelo vermelho", "e=brilho,joia | e=larga;onde=pernas | e=salto | e=microfone,luvas")],
  dica_alt=("Pantalona por cima do salto e um ponto de luz, que tal?", "Wide pants over heels and a little sparkle, maybe?", "¿Pantalones anchos sobre tacones y un punto de luz?"), foge="campo")
M("espia_hotel", 3, 2, "palco", "espiao3 elegante2 formal1 misterio1", "preto branco cinza azul", "e=terno,longa,justa | e=escuro | e=bolsa,relogio | onde=pes;e=sapato,salto",
  ("Não posso dizer pra que é. Vai ter um hotel, um piano e uma mala igual à de outra pessoa.", "Se alguém perguntar, você nunca me vestiu.", "Assunto confidencial"),
  ("I can't say what it's for. There'll be a hotel, a piano and a case identical to someone else's.", "If anyone asks, you never dressed me.", "Confidential matter"),
  ("No puedo decir para qué es. Habrá un hotel, un piano y un maletín idéntico al de otra persona.", "Si alguien pregunta, nunca me vestiste.", "Asunto confidencial"), foge="chamativo fofo praia")
M("influencer", 3, 2, "palco", "chamativo3 jovem2 rua2", "rosa amarelo roxo azul", "e=escuro,pintura | e=tecnologia,brilho,joia | onde=cabelo;cor=rosa,azul,roxo,amarelo,vermelho,verde | onde=pes | e=bone,presilha,fones,gorro",
  ("Cada foto minha precisa parar o dedo de alguém. Semana passada perdi pra um vídeo de gato.", "Um cabelo que não existe na natureza já ajuda.", "Foto que para o dedo"),
  ("Every photo of mine has to stop someone's thumb. Last week I lost to a cat video.", "Hair that doesn't exist in nature would help.", "Thumb-stopping photo"),
  ("Cada foto mía tiene que detener un pulgar. La semana pasada perdí contra un video de gatos.", "Un pelo que no exista en la naturaleza ayudaría.", "Foto que detiene el pulgar"), foge="minimal classico")
M("desfile_estreia", 3, 3, "palco", "elegante3 artistico2 chamativo2", "preto branco vermelho", "e=longa,larga,volumosa | onde=cabelo | e=joia,luvas | onde=pes;e=salto,bota | onde=cabeca",
  ("Uma marca pequena me chamou pra abrir o desfile. Trinta passos, sem sorrir. Me faça parecer uma ideia.", "Silhueta primeiro. Uma cor manda, as outras obedecem.", "Abertura do desfile"),
  ("A small label asked me to open their show. Thirty steps, no smiling. Make me look like an idea.", "Silhouette first. One color rules, the others obey.", "Opening the show"),
  ("Una marca pequeña me llamó para abrir el desfile. Treinta pasos, sin sonreír. Hazme parecer una idea.", "Silueta primero. Un color manda, los demás obedecen.", "Apertura del desfile"),
  alt=[("minimal3 artistico3 formal2", "preto branco cinza", "e=blazer | e=calca,saia;onde=pernas | e=oculos | e=sapato | onde=cabelo")],
  dica_alt=("Podemos brincar com linhas retas, armações e alfaiataria.", "We can play with clean lines, frames and tailoring.", "Podemos jugar con líneas rectas, monturas y sastrería."), foge="casual conforto")
M("foto_familia", 2, 1, "dia", "classico2 conforto1 casual1 romantico1", "bege branco azul", "onde=tronco;cor=branco,azul,bege | onde=pes;e=sapato | e=vestido,camisa,la,blusa",
  ("Foto de família com vinte e três pessoas e uma paleta que minha prima mandou em planilha.", "Tons clarinhos. Se eu for de vermelho, ela me corta.", "Foto de família"),
  ("Family photo with twenty-three people and a color palette my cousin sent in a spreadsheet.", "Soft light tones. If I wear red, she'll crop me out.", "Family photo"),
  ("Foto familiar con veintitrés personas y una paleta que mi prima envió en una planilla.", "Tonos claritos. Si voy de rojo, me recorta.", "Foto familiar"), evita="vermelho preto", simples=True)

M("remo_amanhecer", 2, 1, "esporte", "esportivo3 praia2 conforto1", "azul branco verde", "e=remo | e=regata,treino;onde=tronco | e=shorts | e=bone",
  ("Minha primeira regata é às seis. O sol vai bater de frente na água e preciso girar os ombros sem prender nada.", "Quero os braços livres e uma aba sobre os olhos.", "Estreia no remo"),
  ("My first regatta starts at six. The sun will bounce off the water and my shoulders need room to turn.", "Bare arms and a brim over my eyes, please.", "First regatta"),
  ("Mi primera regata empieza a las seis. El sol se reflejará en el agua y necesito poder girar los hombros.", "Brazos libres y una visera sobre los ojos.", "Estreno en remo"),
  alt=[("praia3 esportivo2", "azul amarelo", "e=remo | e=oculos | e=bandana | e=shorts")],
  dica_alt=("Também levo óculos e amarro o cabelo com um lenço.", "I can also wear shades and tie my hair with a scarf.", "También llevo gafas y me ato el pelo con un pañuelo."))
M("turno_neve", 2, 1, "frio", "frio3 trabalho2 conforto1", "cinza azul preto", "e=casaco | e=gorro | e=camera | e=bota",
  ("Vou fotografar uma chuva de meteoros para o jornal. São cinco horas parada no alto de um morro gelado.", "A câmera vai no pescoço. Quero a cabeça e os pés aquecidos.", "Plantão de meteoros"),
  ("I'm photographing a meteor shower for the paper. Five hours standing still on a freezing hill.", "The camera hangs around my neck. Keep my head and feet warm.", "Meteor watch"),
  ("Voy a fotografiar una lluvia de meteoros para el diario. Cinco horas de pie en una colina helada.", "Cámara al cuello, cabeza y pies bien abrigados.", "Guardia de meteoros"),
  alt=[("frio3 aventura1", "marrom branco", "e=casaco | e=cachecol | e=mochila | e=coturno,bota")],
  dica_alt=("Se guardar a câmera na mochila, sobra espaço para o cachecol.", "A backpack for the camera leaves room for a scarf.", "Con la cámara en la mochila me cabe una bufanda."))
M("traducao_palco", 3, 2, "palco", "trabalho3 minimal2 elegante1", "preto azul cinza", "e=blazer,terno | e=calca | e=cracha | e=sapato,mocassim",
  ("Vou interpretar em língua de sinais ao lado da orquestra. Minhas mãos precisam aparecer bem contra a roupa, mesmo na última fila.", "Uma base lisa e escura. Deixo meu passe preso na lapela.", "Concerto acessível"),
  ("I'm signing beside the orchestra. Even the back row needs to see my hands clearly against my outfit.", "A plain dark base. My pass clips to my lapel.", "Accessible concert"),
  ("Interpretaré en lengua de signos junto a la orquesta. Hasta la última fila debe distinguir mis manos sobre la ropa.", "Un fondo liso y oscuro. Llevo el pase en la solapa.", "Concierto accesible"),
  alt=[("elegante3 minimal2", "preto azul", "e=vestido | e=cracha | e=sapato,mocassim")],
  dica_alt=("Um vestido discreto funciona se eu puder prender a identificação.", "A simple dress works if I can clip on my pass.", "Un vestido sobrio sirve si puedo sujetar mi identificación."), evita="branco", foge="chamativo", simples=True)
