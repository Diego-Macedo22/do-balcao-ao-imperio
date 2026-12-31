"""O Seu Bigode inteiro: números (data/bigode.json) e falas nos três idiomas (data/textos/bigode_*.json).
    python3 fontes_dados/bigode.py

Trapaça nova = uma linha em ESTRAGOS + o id em POR_RAMO (ramo sem linha usa as GERAIS) + os textos bg_e_<id>_*.
Aparição nova = uma linha em PONTAS + bg_p_<id>_1..3 e bg_p_<id>_aviso."""
import json

DADOS = {
    "_doc": "Gerado por fontes_dados/bigode.py. O Seu Bigode: agenda (AgendaBigode), aparições (PontaBigode), trapaças (Bigode), o que ele deixa pra trás (EstragoBigode) e os grandes golpes (GolpeBigode).",
    "anda": 1.35, "corre": 3.35, "tempo_agir": 6.0, "vergonha_dias": 2,
    # Quando ele vem. Hora = fração do dia. A aparição é quase diária; a trapaça cresce com os dias; o golpe é raro e avisado.
    "agenda": {
        "dia_min": 2, "ponta": 0.9, "segunda_dia": 8, "segunda": 0.3, "horas": [[0.1, 0.32], [0.62, 0.84]],
        "trapaca_dia": 3, "trapaca": 0.24, "por_dia": 0.016, "por_rancor": 0.03, "trapaca_max": 0.6, "repete": 0.55, "hora_trapaca": [0.36, 0.6],
        "tira_protecao": 0.003, "respeito_tira": 0.7,
        "golpe_dia": 9, "golpe_nivel": 4, "golpe_folga": 6, "golpe": 0.4, "hora_golpe": [0.3, 0.45], "adia": 0.82,
        "espera_longe": 0.2, "lembra": 5,
    },
    "respeito": {"max": 12, "rival": 4, "respeito": 9, "rancor_max": 5, "rancor_passa": 4},
    "planos": {
        "receita": {"peso": 3.0, "dentro": True},
        "sabotar": {"peso": 1.5, "dentro": True},
        "recrutar": {"peso": 1.5, "dentro": True},
        "boato": {"peso": 2.0, "dentro": False},
        "aprontar": {"peso": 5.0, "dentro": True},
    },
    "disfarces": ["turista", "vovo", "fiscal", "planta", "caixa"],
    "copia": {"dias": 3, "intervalo": 1.1},
    "boato": {"dura": 34, "raio": 6.0, "intervalo": 1.35, "resto": 1.08},
    "recrutar": {"leal": 55, "tira": 12},
    # onde: passa (só atravessa a frente), janela, porta, vaivem, fachada, dentro. aula: pode aparecer enquanto o jogador aprende.
    # fases: em que pé está a relação (vazio = todas menos sócio). deixa: o que fica pra trás.
    "pontas": {
        "provoca": {"onde": "porta", "dura": 13, "aula": True},
        "binoculo": {"onde": "janela", "coisa": "binoculo", "dura": 18, "aula": True},
        "cardapio": {"onde": "porta", "coisa": "prancheta", "dura": 17, "aula": True},
        "placa": {"onde": "vaivem", "coisa": "placa", "dura": 26, "aula": True, "mult": 1.05},
        "medir": {"onde": "fachada", "coisa": "trena", "dura": 16, "aula": True},
        "pipoca": {"onde": "janela", "coisa": "pipoca", "dura": 20},
        "selfie": {"onde": "porta", "coisa": "celular", "dura": 14},
        "contador": {"onde": "porta", "coisa": "prancheta", "dura": 18},
        "violao": {"onde": "vaivem", "coisa": "violao", "dura": 24},
        "freguesia": {"onde": "dentro", "dura": 20},
        "panfleto": {"onde": "porta", "coisa": "panfletos", "dura": 13, "deixa": "panfletos"},
        "saco": {"onde": "janela", "coisa": "saco", "dura": 16, "fases": ["vergonha"]},
        "costas": {"onde": "passa", "coisa": "jornal", "dura": 9, "fases": ["vergonha"]},
        "elogio": {"onde": "dentro", "dura": 18, "fases": ["rival", "respeito"]},
        "coxinha": {"onde": "porta", "coisa": "marmita", "dura": 16, "fases": ["respeito", "socio"], "agrada": 0.12},
        "socio_visita": {"onde": "dentro", "coisa": "prancheta", "dura": 20, "fases": ["socio"], "agrada": 0.1},
        "socio_placa": {"onde": "vaivem", "coisa": "placa", "dura": 26, "fases": ["socio"], "agrada": 0.06},
        "pista": {"onde": "porta", "coisa": "papel", "dura": 12, "fases": ["-"], "deixa": "papel"},
        "ensaio_toupeira": {"onde": "fachada", "coisa": "pa", "dura": 18, "fases": ["-"]},
        "ensaio_barraca": {"onde": "fachada", "coisa": "tabuas", "dura": 18, "fases": ["-"]},
        "ensaio_caixas": {"onde": "vaivem", "coisa": "presente", "dura": 20, "fases": ["-"]},
    },
    # onde: porta (calçada), chao, balcao, movel (na frente de um expositor ou mesa). mult: intervalo entre fregueses enquanto está lá.
    "estragos": {
        "panfletos": {"onde": "porta", "toques": 2, "mult": 1.05, "som": "anotar"},
        "papel": {"onde": "porta", "toques": 1, "mult": 1.0, "som": "anotar", "carta": True},
        "placa_fechado": {"onde": "porta", "toques": 2, "mult": 1.18, "som": "bola_quica"},
        "seta": {"onde": "porta", "toques": 2, "mult": 1.08, "som": "bola_quica", "atrasa": 14},
        "rato": {"onde": "chao", "toques": 1, "mult": 1.1, "som": "interruptor", "anda": 1.1},
        "sal_acucar": {"onde": "balcao", "toques": 2, "mult": 1.1, "som": "encaixe_perfeito"},
        "almofada": {"onde": "movel", "toques": 1, "mult": 1.08, "som": "puf"},
        "bolas_murchas": {"onde": "movel", "toques": 3, "mult": 1.1, "som": "bola_quica"},
        "cabos": {"onde": "movel", "toques": 3, "mult": 1.1, "som": "interruptor"},
        "parafuso": {"onde": "balcao", "toques": 2, "mult": 1.08, "som": "encaixe_perfeito"},
        "cartas": {"onde": "movel", "toques": 3, "mult": 1.1, "som": "anotar"},
        "araras": {"onde": "movel", "toques": 3, "mult": 1.1, "som": "cabide_arara"},
        "etiquetas": {"onde": "balcao", "toques": 3, "mult": 1.1, "som": "carimbo"},
        "panfletos_areia": {"onde": "chao", "toques": 3, "mult": 1.1, "som": "anotar"},
        "guarda_sol": {"onde": "porta", "toques": 2, "mult": 1.1, "som": "encaixe_perfeito"},
        "tintas": {"onde": "balcao", "toques": 2, "mult": 1.1, "som": "encaixe_perfeito"},
    },
    "estrago_regra": {"mult_max": 1.25, "raio": 5.0, "impaciencia": 0.06, "ouvem": 3},
    "por_ramo": {
        "lanchonete": ["sal_acucar", "almofada"], "esportes": ["bolas_murchas"], "tecnologia": ["cabos", "parafuso"], "geek": ["cartas"],
        "roupas": ["araras"], "correios": ["etiquetas"], "quiosque": ["panfletos_areia", "guarda_sol", "sal_acucar"], "salao": ["tintas"],
    },
    "gerais": ["placa_fechado", "seta", "rato"],
    "golpes": {
        "toupeira": {"buracos": 4, "acertos": 3, "fora": 3.4, "some": 1.1, "dura": 75, "mult": 1.12},
        "barraca": {"dura": 90, "mult": 1.3, "pancadas": 3},
        "caixas": {"quantas": 5, "dura": 90, "mult": 1.1},
    },
    "premio": {"reputacao": 0.04, "agrada": 0.15},
    "conversas": {"olheiro": 3, "inimigo": 7, "rival": 4, "respeito": 3, "socio": 3, "vergonha": 2},
    "ditados": 8,
}

T = {}


def t(k, pt, en, es):
    T[k] = (pt, en, es)


# --- Botões, avisos gerais -------------------------------------------------------------------------------
t("bg_nome", "Seu Bigode", "Mr. Bigode", "Don Bigode")
t("bg_acao_falar", "Falar com o Seu Bigode", "Talk to Mr. Bigode", "Hablar con Don Bigode")
t("bg_acao_devolver", "Devolver os panfletos dele", "Give his flyers back", "Devolverle sus volantes")
t("bg_devolveu_1", "Meus panfletos! Todos! Com juros!", "My flyers! All of them! With interest!", "¡Mis volantes! ¡Todos! ¡Con intereses!")
t("bg_devolveu_2", "Isso é papel de primeira! Eu paguei a prazo!", "That's premium paper! I'm still paying for it!", "¡Es papel de primera! ¡Lo pagué en cuotas!")
t("bg_aviso_devolveu", "Você devolveu os panfletos do Seu Bigode. Na cabeça dele.", "You gave Mr. Bigode his flyers back. On his head.", "Le devolviste los volantes a Don Bigode. En la cabeza.")
t("bg_aviso_guardou", "Você guardou os panfletos dele. Dá pra devolver quando ele aparecer.", "You kept his flyers. You can give them back when he shows up.", "Guardaste sus volantes. Puedes devolvérselos cuando aparezca.")
t("bg_aviso_prova", "A câmera filmou o Seu Bigode aprontando! Dá pra pendurar a prova no Varal.", "The camera caught Mr. Bigode red-handed! You can post the proof on the feed.", "¡La cámara filmó a Don Bigode! Puedes publicar la prueba en la red.")
t("bg_aviso_fase_rival", "O Seu Bigode anda te chamando de “concorrente à altura”. Pelas costas.", "Mr. Bigode has been calling you “worthy competition”. Behind your back.", "Don Bigode anda llamándote “competencia digna”. A tus espaldas.")
t("bg_aviso_fase_respeito", "O Seu Bigode te respeita. Ele vai negar até o fim.", "Mr. Bigode respects you. He will deny it to the end.", "Don Bigode te respeta. Lo negará hasta el final.")
t("bg_filial_1", "O Seu Bigode passou por aqui, pediu desconto pra concorrente e saiu ofendido.", "Mr. Bigode dropped by, asked for a rival's discount and left offended.", "Don Bigode pasó por aquí, pidió descuento de competidor y se fue ofendido.")
t("bg_filial_2", "O Seu Bigode mediu a porta desta loja e perguntou se ela estava à venda.", "Mr. Bigode measured this shop's door and asked if it was for sale.", "Don Bigode midió la puerta de este local y preguntó si estaba en venta.")
t("bg_filial_3", "O Seu Bigode ficou uma hora na fila só pra reclamar da fila.", "Mr. Bigode queued for an hour just to complain about the queue.", "Don Bigode hizo una hora de fila solo para quejarse de la fila.")
t("bg_filial_4", "O Seu Bigode deixou um panfleto. A equipe fez um aviãozinho.", "Mr. Bigode left a flyer. The team made a paper plane.", "Don Bigode dejó un volante. El equipo hizo un avioncito.")

# --- Aparições: aviso (o que ele está fazendo) e três falas ------------------------------------------------
PONTAS = {
    "provoca": (
        ("O Seu Bigode está parado na sua porta, de braços cruzados.", "Mr. Bigode is standing at your door, arms crossed.", "Don Bigode está parado en tu puerta, de brazos cruzados."),
        ("Então é AQUI que o povo se engana.", "So THIS is where people make mistakes.", "Así que AQUÍ es donde la gente se equivoca."),
        ("Bonitinho. A minha é maior.", "Cute. Mine is bigger.", "Bonitito. El mío es más grande."),
        ("Não vim espiar. Vim... olhar parado.", "I'm not spying. I'm... looking very still.", "No vine a espiar. Vine a... mirar quieto.")),
    "binoculo": (
        ("O Seu Bigode está na janela. De binóculo. A dois metros.", "Mr. Bigode is at the window. With binoculars. Two metres away.", "Don Bigode está en la ventana. Con binoculares. A dos metros."),
        ("Estou observando passarinhos!", "I'm birdwatching!", "¡Estoy observando pajaritos!"),
        ("Interessante... muito interessante... está embaçado.", "Interesting... very interesting... it's blurry.", "Interesante... muy interesante... está empañado."),
        ("Aquele passarinho ali está atendendo rápido demais.", "That bird over there is serving people way too fast.", "Ese pajarito de ahí atiende demasiado rápido.")),
    "cardapio": (
        ("O Seu Bigode está anotando os seus preços.", "Mr. Bigode is writing down your prices.", "Don Bigode está anotando tus precios."),
        ("Hum. Aham. Sei. Copiado. Digo, lido!", "Hm. Uh-huh. I see. Copied. I mean, read!", "Hum. Ajá. Ya. Copiado. ¡Digo, leído!"),
        ("Como se escreve “barato demais”?", "How do you spell “too cheap”?", "¿Cómo se escribe “demasiado barato”?"),
        ("Isso aqui é minha lista de compras. Com os seus preços.", "This is my shopping list. With your prices.", "Esta es mi lista de compras. Con tus precios.")),
    "placa": (
        ("O Seu Bigode virou homem-placa na sua calçada.", "Mr. Bigode turned himself into a sandwich board on your sidewalk.", "Don Bigode se volvió hombre anuncio en tu acera."),
        ("Bigode, Bigode! Do outro lado é que é bom!", "Bigode, Bigode! It's better across the street!", "¡Bigode, Bigode! ¡Enfrente es mejor!"),
        ("Contratei o melhor garoto-propaganda: eu!", "I hired the best mascot there is: me!", "Contraté al mejor modelo que hay: ¡yo!"),
        ("Essa placa pesa. O sucesso também.", "This board is heavy. So is success.", "Este cartel pesa. El éxito también.")),
    "medir": (
        ("O Seu Bigode está medindo a sua fachada com uma trena.", "Mr. Bigode is measuring your storefront.", "Don Bigode está midiendo tu fachada con una cinta."),
        ("Cabe. O meu letreiro cabe direitinho.", "It fits. My sign fits perfectly.", "Cabe. Mi letrero cabe justito."),
        ("Quatro metros de inveja... digo, de parede!", "Four metres of envy... I mean, of wall!", "Cuatro metros de envidia... ¡digo, de pared!"),
        ("Quando você desistir, eu já sei onde pôr o sofá.", "When you give up, I know where my couch goes.", "Cuando te rindas, ya sé dónde va mi sofá.")),
    "pipoca": (
        ("O Seu Bigode trouxe pipoca pra assistir ao seu movimento.", "Mr. Bigode brought popcorn to watch your rush.", "Don Bigode trajo palomitas para ver tu movimiento."),
        ("Adoro um drama. Vai ter fila hoje?", "I love a good drama. Will there be a queue today?", "Me encanta el drama. ¿Habrá fila hoy?"),
        ("Isso, erra o troco! Erra! Droga, acertou.", "Yes, wrong change! Wrong! Darn, you got it right.", "¡Eso, equivócate con el cambio! ¡Eso! Rayos, acertó."),
        ("A pipoca é minha. O suor é seu. Perfeito.", "The popcorn is mine. The sweat is yours. Perfect.", "Las palomitas son mías. El sudor es tuyo. Perfecto.")),
    "selfie": (
        ("O Seu Bigode está tirando foto na sua porta.", "Mr. Bigode is taking pictures at your door.", "Don Bigode se está sacando fotos en tu puerta."),
        ("Mais bigode... mais luz... ficou lindo. Eu, não a loja.", "More moustache... more light... gorgeous. Me, not the shop.", "Más bigote... más luz... quedó lindo. Yo, no el local."),
        ("Legenda: “visitando os menos favorecidos”.", "Caption: “visiting the less fortunate”.", "Leyenda: “visitando a los menos afortunados”."),
        ("Marquei você. De nada pela fama.", "I tagged you. You're welcome for the fame.", "Te etiqueté. De nada por la fama.")),
    "contador": (
        ("O Seu Bigode está contando os seus fregueses, um por um.", "Mr. Bigode is counting your customers, one by one.", "Don Bigode está contando a tus clientes, uno por uno."),
        ("Sete... oito... parem de se mexer!", "Seven... eight... stop moving!", "Siete... ocho... ¡dejen de moverse!"),
        ("Esse aí não vale, é seu parente!", "That one doesn't count, they're family!", "¡Ese no vale, es pariente tuyo!"),
        ("Dá mais que a minha? Devo ter contado o poste.", "More than mine? I must have counted the lamppost.", "¿Más que en el mío? Habré contado el poste.")),
    "violao": (
        ("O Seu Bigode está cantando um jingle na sua calçada.", "Mr. Bigode is singing a jingle on your sidewalk.", "Don Bigode está cantando un jingle en tu acera."),
        ("♪ Quem tem fome e tem juízo, vai no Bigode e leva o guizo! ♪", "♪ If you're wise and need a bite, Bigode's place is always right! ♪", "♪ ¡Quien tiene hambre y tiene tino, va con Bigode, que es más fino! ♪"),
        ("♪ Bigodão, bigodão, rima com... promoção! ♪", "♪ Big moustache, big moustache, brings me lots and lots of cash! ♪", "♪ ¡Bigotón, bigotón, rima con... promoción! ♪"),
        ("Aceito aplauso, moeda e desistência.", "I accept applause, coins and surrender.", "Acepto aplausos, monedas y rendiciones.")),
    "freguesia": (
        ("Um freguês de bigode suspeito entrou pra reclamar.", "A customer with a suspicious moustache came in to complain.", "Un cliente de bigote sospechoso entró a quejarse."),
        ("Eu, cliente comum, exijo falar com o meu advogado!", "I, a regular customer, demand to speak to my lawyer!", "¡Yo, cliente común, exijo hablar con mi abogado!"),
        ("Tem um fio de bigode aqui! ...Ah. É meu.", "There's a moustache hair in here! ...Oh. It's mine.", "¡Aquí hay un pelo de bigote! ...Ah. Es mío."),
        ("Nota zero! Quer dizer, cabe um recheio nesse zero?", "Zero stars! Although... could I get filling in that zero?", "¡Un cero! Aunque... ¿ese cero viene relleno?")),
    "panfleto": (
        ("O Seu Bigode está largando panfletos na sua porta.", "Mr. Bigode is dumping flyers at your door.", "Don Bigode está dejando volantes en tu puerta."),
        ("Pega um! Pega dez! Forra a gaiola!", "Take one! Take ten! Line your birdcage!", "¡Lleva uno! ¡Lleva diez! ¡Forra la jaula!"),
        ("Papel brilhante. Igual ao meu futuro.", "Glossy paper. Just like my future.", "Papel brillante. Igual que mi futuro."),
        ("Cortesia da casa. Da MINHA casa.", "Compliments of the house. MY house.", "Cortesía de la casa. De MI casa.")),
    "saco": (
        ("Tem alguém na janela com um saco de pão na cabeça. De terno roxo.", "Someone is at the window with a paper bag on their head. In a purple suit.", "Hay alguien en la ventana con una bolsa de pan en la cabeza. De traje morado."),
        ("Eu não sou eu. Pode perguntar pra mim.", "I'm not me. You can ask me.", "Yo no soy yo. Puedes preguntarme."),
        ("Ontem? Que ontem? Nunca tive ontem.", "Yesterday? What yesterday? I've never had one.", "¿Ayer? ¿Qué ayer? Nunca tuve un ayer."),
        ("Aqui dentro cheira a pão. E a derrota.", "It smells like bread in here. And defeat.", "Aquí adentro huele a pan. Y a derrota.")),
    "costas": (
        ("O Seu Bigode está passando atrás de um jornal. De cabeça pra baixo.", "Mr. Bigode is walking by behind a newspaper. It's upside down.", "Don Bigode pasa detrás de un periódico. Está al revés."),
        ("Não olha, não olha, não olha...", "Don't look, don't look, don't look...", "No mires, no mires, no mires..."),
        ("Jornal interessante. Fala mal de mim.", "Interesting paper. It says bad things about me.", "Interesante el periódico. Habla mal de mí."),
        ("Estou só de passagem. Como o meu orgulho.", "Just passing through. Like my pride.", "Solo estoy de paso. Como mi orgullo.")),
    "elogio": (
        ("O Seu Bigode entrou, olhou tudo e ficou quieto. Preocupante.", "Mr. Bigode came in, looked around and said nothing. Worrying.", "Don Bigode entró, miró todo y se quedó callado. Preocupante."),
        ("Isso aqui está... está... limpo. Pronto, falei.", "This place is... it's... clean. There, I said it.", "Esto está... está... limpio. Ya, lo dije."),
        ("Quem te ensinou a atender assim? Fui eu, né? De longe.", "Who taught you to serve like that? It was me, right? From afar.", "¿Quién te enseñó a atender así? Fui yo, ¿no? De lejos."),
        ("Se contar que eu gostei, eu processo o seu cardápio.", "If you tell anyone I liked it, I'll sue your menu.", "Si cuentas que me gustó, demando a tu menú.")),
    "coxinha": (
        ("O Seu Bigode trouxe uma marmita pra sua equipe. “Sobrou”, diz ele.", "Mr. Bigode brought lunch for your team. “Leftovers”, he says.", "Don Bigode trajo una vianda para tu equipo. “Sobró”, dice."),
        ("Fiz a mais. Sem querer. Com o seu nome escrito.", "I made extra. By accident. With your name on it.", "Hice de más. Sin querer. Con tu nombre escrito."),
        ("Não é presente, é... logística.", "It's not a gift, it's... logistics.", "No es un regalo, es... logística."),
        ("Rival magro não me serve. Come.", "A skinny rival is no use to me. Eat.", "Un rival flaco no me sirve. Come.")),
    "socio_visita": (
        ("O sócio Bigode veio “inspecionar” a loja.", "Your partner Bigode came to “inspect” the shop.", "El socio Bigode vino a “inspeccionar” el local."),
        ("Bem-vindos! Metade desse sorriso é minha!", "Welcome! Half of that smile is mine!", "¡Bienvenidos! ¡La mitad de esa sonrisa es mía!"),
        ("Como sócio, aprovo. Como ex-rival, choro.", "As a partner, I approve. As an ex-rival, I weep.", "Como socio, apruebo. Como exrival, lloro."),
        ("Sabotei tanto essa porta... agora ela é família.", "I sabotaged this door so often... now it's family.", "Saboteé tanto esta puerta... ahora es familia.")),
    "socio_placa": (
        ("O sócio Bigode está fazendo propaganda das DUAS lojas.", "Your partner Bigode is advertising BOTH shops.", "El socio Bigode está anunciando LOS DOS locales."),
        ("Venham aqui! E lá! Mas aqui também!", "Come here! And there! But here too!", "¡Vengan aquí! ¡Y allá! ¡Pero aquí también!"),
        ("Bigode e companhia! A companhia trabalha mais!", "Bigode and company! The company does more work!", "¡Bigode y compañía! ¡La compañía trabaja más!"),
        ("Nunca pensei que falar bem cansasse tanto.", "I never knew saying nice things was so tiring.", "Nunca pensé que hablar bien cansara tanto.")),
    "pista": (
        ("O Seu Bigode deixou cair um papel dobrado na sua porta.", "Mr. Bigode dropped a folded paper at your door.", "A Don Bigode se le cayó un papel doblado en tu puerta."),
        ("Plano secreto, plano secreto... cadê o plano secreto?", "Secret plan, secret plan... where's the secret plan?", "Plan secreto, plan secreto... ¿dónde está el plan secreto?"),
        ("Ninguém pode saber de nada. NADA! Boa tarde.", "Nobody can know a thing. NOTHING! Good afternoon.", "Nadie puede saber nada. ¡NADA! Buenas tardes."),
        ("Em dois dias essa rua vai falar de mim!", "In two days this street will be talking about me!", "¡En dos días esta calle hablará de mí!")),
    "ensaio_toupeira": (
        ("O Seu Bigode está com uma pá, batendo o pé na sua calçada.", "Mr. Bigode has a shovel and is tapping your sidewalk with his foot.", "Don Bigode tiene una pala y golpea tu acera con el pie."),
        ("Terra macia... muito macia... digo, que dia lindo!", "Soft ground... very soft... I mean, lovely day!", "Tierra blanda... muy blanda... ¡digo, qué lindo día!"),
        ("Isso? É um garfo. Grande.", "This? It's a spoon. A big one.", "¿Esto? Es una cuchara. Grande."),
        ("Amanhã eu subo na vida. Por baixo.", "Tomorrow I rise in life. From below.", "Mañana subo en la vida. Desde abajo.")),
    "ensaio_barraca": (
        ("O Seu Bigode está medindo a calçada com umas tábuas roxas.", "Mr. Bigode is measuring the sidewalk with purple planks.", "Don Bigode está midiendo la acera con unas tablas moradas."),
        ("Aqui dá. Aqui dá certinho. Dá até sombra.", "It fits. It fits just right. There's even shade.", "Aquí va. Aquí va justito. Hasta hay sombra."),
        ("É madeira pro... aquário. Do meu cavalo.", "It's wood for the... aquarium. My horse's.", "Es madera para el... acuario. De mi caballo."),
        ("Amanhã, um passo à frente. Exatamente um.", "Tomorrow, one step ahead. Exactly one.", "Mañana, un paso adelante. Exactamente uno.")),
    "ensaio_caixas": (
        ("O Seu Bigode está carregando um embrulho do tamanho dele.", "Mr. Bigode is carrying a parcel exactly his size.", "Don Bigode carga un paquete de su tamaño."),
        ("Presente pra um amigo. Com furinhos. Pra respirar.", "A gift for a friend. With little holes. For breathing.", "Un regalo para un amigo. Con agujeritos. Para respirar."),
        ("Um, dois, três... cinco caixas. Ninguém vai saber qual.", "One, two, three... five boxes. Nobody will know which.", "Una, dos, tres... cinco cajas. Nadie sabrá cuál."),
        ("Será que eu quepo sentado?", "I wonder if I fit sitting down.", "¿Cabré sentado?")),
}
for k, v in PONTAS.items():
    t(f"bg_p_{k}_aviso", *v[0])
    for i in (1, 2, 3):
        t(f"bg_p_{k}_{i}", *v[i])

# --- O que ele diz de cada ramo, de cada fase e do que lembra ----------------------------------------------
RAMO = {
    "lanchonete": [("Pão com alguma coisa. Que novidade.", "Bread with something in it. How original.", "Pan con algo adentro. Qué novedad."), ("O meu queijo derrete de emoção. O seu, de calor.", "My cheese melts with emotion. Yours, with heat.", "Mi queso se derrite de emoción. El tuyo, de calor.")],
    "esportes": [("Eu já fui atleta. De sofá. Titular.", "I used to be an athlete. On the couch. Starting lineup.", "Yo fui atleta. De sofá. Titular."), ("Essa bola está mais cheia que a sua loja.", "That ball is fuller than your shop.", "Esa pelota está más llena que tu local.")],
    "tecnologia": [("Meu computador é a lenha e nunca travou.", "My computer runs on firewood and never crashed.", "Mi computadora es a leña y nunca se colgó."), ("Já tentou desligar a loja e não ligar de novo?", "Have you tried turning the shop off and not on again?", "¿Probaste apagar el local y no volver a encenderlo?")],
    "geek": [("Quanto custa essa boneca? Ah, é um “colecionável”.", "How much is that doll? Oh, it's a “collectible”.", "¿Cuánto cuesta esa muñeca? Ah, es un “coleccionable”."), ("Eu tenho a carta mais rara: a de demissão.", "I own the rarest card of all: a pink slip.", "Tengo la carta más rara: la de despido.")],
    "roupas": [("Roxo. Falta roxo. Sempre falta roxo.", "Purple. It needs purple. It always needs purple.", "Morado. Falta morado. Siempre falta morado."), ("Esse manequim me encarou primeiro!", "That mannequin stared at me first!", "¡Ese maniquí me miró primero!")],
    "correios": [("Mandei uma carta pra mim mesmo. Ainda não respondi.", "I mailed myself a letter. I haven't replied yet.", "Me mandé una carta a mí mismo. Aún no respondí."), ("Esse selo é pequeno demais pro meu rosto.", "That stamp is too small for my face.", "Ese sello es muy chico para mi cara.")],
    "quiosque": [("Areia no sapato e concorrência na praia. Que férias.", "Sand in my shoes and rivals on the beach. Some holiday.", "Arena en el zapato y competencia en la playa. Qué vacaciones."), ("O mar é de graça. O seu coco, não.", "The sea is free. Your coconut isn't.", "El mar es gratis. Tu coco, no.")],
    "salao": [("Nesse bigode ninguém encosta a tesoura!", "Nobody brings scissors near this moustache!", "¡A este bigote nadie le acerca una tijera!"), ("Quero só as pontinhas. Do seu lucro.", "Just a trim, please. Off your profits.", "Solo las puntitas. De tus ganancias.")],
    "geral": [("Não sei o que você vende, mas vendo mais.", "I don't know what you sell, but I sell more of it.", "No sé qué vendes, pero yo vendo más."), ("Vou abrir um desses também. Só de birra.", "I'm opening one of these too. Out of spite.", "Voy a abrir uno de estos también. Por capricho.")],
}
for r, l in RAMO.items():
    for i, v in enumerate(l):
        t(f"bg_ramo_{r}_{i + 1}", *v)

FASES = {
    "olheiro": [
        ("Só estou de passagem. Pela quinta vez.", "Just passing by. For the fifth time.", "Solo estoy de paso. Por quinta vez."),
        ("Esse ponto é bom. Bom demais pra você.", "This is a good spot. Too good for you.", "Este lugar es bueno. Demasiado bueno para ti."),
        ("Guarde este bigode. Ele vai te assombrar.", "Remember this moustache. It will haunt you.", "Recuerda este bigote. Te va a perseguir."),
        ("Quem sou eu? Você vai saber. Ainda não. Mas vai.", "Who am I? You'll find out. Not yet. But you will.", "¿Quién soy? Ya lo sabrás. Aún no. Pero lo sabrás.")],
    "inimigo": [
        ("Mês que vem isso aqui é meu estacionamento.", "Next month this will be my parking lot.", "El mes que viene esto será mi estacionamiento."),
        ("Eu não tenho inveja. Eu tenho urgência.", "I'm not envious. I'm in a hurry.", "No tengo envidia. Tengo urgencia."),
        ("Esse bigode levou trinta anos. Respeite.", "This moustache took thirty years. Show respect.", "Este bigote tardó treinta años. Respeto."),
        ("Ri agora. Quem ri por último... chegou atrasado.", "Laugh now. He who laughs last... showed up late.", "Ríe ahora. El que ríe último... llegó tarde."),
        ("Sou um gênio. Tenho diploma. Fui eu que imprimi.", "I'm a genius. I have a diploma. I printed it myself.", "Soy un genio. Tengo diploma. Lo imprimí yo.")],
    "rival": [
        ("Você é bom. Pra quem está perdendo.", "You're good. For someone who's losing.", "Eres bueno. Para alguien que va perdiendo."),
        ("Sonhei com a sua loja. Foi pesadelo. Tinha fila.", "I dreamt of your shop. It was a nightmare. There was a queue.", "Soñé con tu local. Fue una pesadilla. Había fila."),
        ("Sem você, essa rua seria... só minha. Que tédio.", "Without you this street would be... all mine. How boring.", "Sin ti, esta calle sería... solo mía. Qué aburrido."),
        ("Meu travesseiro sabe o seu nome.", "My pillow knows your name.", "Mi almohada sabe tu nombre.")],
    "respeito": [
        ("Se alguém falar mal de você, me avisa. Isso é MEU trabalho.", "If anyone bad-mouths you, tell me. That's MY job.", "Si alguien habla mal de ti, avísame. Ese es MI trabajo."),
        ("Continuo te odiando. Com carinho.", "I still hate you. Fondly.", "Te sigo odiando. Con cariño."),
        ("Hoje eu só vim ver se estava tudo bem. Digo, mal.", "I only came to see if all was well. I mean, badly.", "Hoy solo vine a ver si todo iba bien. Digo, mal."),
        ("Um rival como você não se acha na feira.", "You can't buy a rival like you at the market.", "Un rival como tú no se consigue en la feria.")],
    "socio": [
        ("Sócio! Sumiu um clipe do caixa. Fui eu.", "Partner! A paperclip is missing. It was me.", "¡Socio! Falta un clip en la caja. Fui yo."),
        ("Ser bonzinho dá uma coceira no bigode...", "Being nice makes my moustache itch...", "Ser bueno me da comezón en el bigote..."),
        ("Saudade de te sabotar. Posso? Só um pouquinho?", "I miss sabotaging you. May I? Just a little?", "Extraño sabotearte. ¿Puedo? ¿Solo un poquito?"),
        ("Bigode e Cia. Você é o Cia.", "Bigode & Co. You're the Co.", "Bigode y Cía. Tú eres la Cía.")],
    "vergonha": [
        ("Você não viu nada. Eu também não.", "You saw nothing. Neither did I.", "Tú no viste nada. Yo tampoco."),
        ("Minha mãe viu a foto. Ligou. Riu.", "My mum saw the picture. She called. She laughed.", "Mi mamá vio la foto. Llamó. Se rio."),
        ("Estou de férias da maldade. Dois dias.", "I'm on holiday from evil. Two days.", "Estoy de vacaciones de la maldad. Dos días.")],
    "venceu": [
        ("Dormiu bem? Eu dormi. Como um vilão!", "Sleep well? I did. Like a villain!", "¿Dormiste bien? Yo sí. ¡Como un villano!"),
        ("Ontem foi lindo. Mandei emoldurar.", "Yesterday was beautiful. I had it framed.", "Ayer fue hermoso. Lo mandé enmarcar."),
        ("Um a zero pro bigode!", "One nil to the moustache!", "¡Uno a cero para el bigote!")],
    "apanhou": [
        ("Longe com essa vassoura! Longe!", "Keep that broom away! Away!", "¡Lejos con esa escoba! ¡Lejos!"),
        ("O bigode ainda está torto. Culpa sua.", "The moustache is still crooked. Your fault.", "El bigote sigue torcido. Culpa tuya."),
        ("Trouxe capacete. Está embaixo do cabelo.", "I brought a helmet. It's under the hair.", "Traje casco. Está debajo del pelo.")],
}
for f, l in FASES.items():
    for i, v in enumerate(l):
        t(f"bg_fase_{f}_{i + 1}", *v)
DADOS["falas_fase"] = {f: len(l) for f, l in FASES.items()}

# --- Ditados: ele diz errado; quem sabe completa (o duelo da barraca usa as três respostas, a 1 é a certa) -------------
DITADOS = [
    (("Água mole em pedra dura... molha a pedra!", "tanto bate até que fura", "molha o pé de quem segura", "acaba a água, fica a dura"),
     ("The early bird... needs a nap!", "catches the worm", "gets the good parking", "wakes up the whole street"),
     ("Agua que no has de beber... ¡véndela!", "déjala correr", "ponle limón", "guárdala en la nevera")),
    (("Quem com ferro fere... é ferreiro!", "com ferro será ferido", "com alicate conserta", "passa roupa melhor"),
     ("Don't count your chickens... count mine!", "before they hatch", "in front of the fox", "with a calculator")
     , ("Quien a hierro mata... ¡es herrero!", "a hierro muere", "a martillo arregla", "plancha mejor")),
    (("Mais vale um pássaro na mão... do que na cabeça!", "do que dois voando", "do que três no cardápio", "do que um avião no pé")
     , ("A bird in the hand... needs a towel!", "is worth two in the bush", "is worth three on the menu", "is worth a plane ticket")
     , ("Más vale pájaro en mano... ¡que en la cabeza!", "que cien volando", "que tres en el menú", "que avión en el pie")),
    (("De grão em grão... a galinha pede sal!", "a galinha enche o papo", "o galo perde a hora", "a pipoca fica pronta")
     , ("Slow and steady... arrives after closing!", "wins the race", "misses the bus", "burns the toast")
     , ("Grano a grano... ¡la gallina pide sal!", "llena la gallina el buche", "pierde el gallo la hora", "se hacen las palomitas")),
    (("Deus ajuda... quem tem bigode!", "quem cedo madruga", "quem tarde almoça", "quem paga à vista")
     , ("Too many cooks... and none of them mine!", "spoil the broth", "open a restaurant", "eat all the pie")
     , ("A quien madruga... ¡le da sueño!", "Dios lo ayuda", "el gallo le cobra", "el pan se le quema")),
    (("Em boca fechada... não cabe coxinha!", "não entra mosca", "não entra pedido", "não sai troco")
     , ("When life gives you lemons... raise the price!", "make lemonade", "make a lemon hat", "ask for the receipt")
     , ("En boca cerrada... ¡no cabe empanada!", "no entran moscas", "no entran pedidos", "no sale cambio")),
    (("Quem ri por último... não entendeu a piada!", "ri melhor", "ri sozinho", "apaga a luz")
     , ("He who laughs last... didn't get the joke!", "laughs best", "laughs alone", "turns off the lights")
     , ("El que ríe último... ¡no entendió el chiste!", "ríe mejor", "ríe solo", "apaga la luz")),
    (("Cavalo dado... tem que dar troco!", "não se olha os dentes", "não se paga o frete", "não se dá banho")
     , ("Don't put all your eggs... in my hat!", "in one basket", "in one omelette", "on the scooter")
     , ("A caballo regalado... ¡pídele factura!", "no se le mira el diente", "no se le paga el flete", "no se le da un baño")),
]
for i, d in enumerate(DITADOS):
    t(f"bg_dit_{i + 1}", *[x[0] for x in d])
    for k in (1, 2, 3):
        t(f"bg_dit_{i + 1}_r{k}", *[x[k] for x in d])
DADOS["ditados"] = len(DITADOS)

# --- Conversas: o que ele diz; amigável / piada / firme; e a resposta dele a cada uma -------------------------------
CONVERSAS = {
    "olheiro": [
        (("Bela lojinha. Quem é o dono de verdade?", "Nice little shop. Who's the real owner?", "Lindo localcito. ¿Quién es el dueño de verdad?"),
         (("Sou eu. Quer conhecer?", "That's me. Want a tour?", "Soy yo. ¿Quieres conocerlo?"), ("Educado... isso é um truque?", "Polite... is this a trick?", "Educado... ¿es un truco?")),
         (("O dono é o gato. Eu obedeço.", "The cat owns it. I just work here.", "El dueño es el gato. Yo obedezco."), ("Quero falar com esse gato!", "Let me speak to that cat!", "¡Quiero hablar con ese gato!")),
         (("Compra algo ou libera a porta.", "Buy something or clear the door.", "Compra algo o despeja la puerta."), ("Já vou! Esse nervosismo me agrada.", "I'm going! I like that temper.", "¡Ya me voy! Me gusta ese carácter."))),
        (("Você tem cara de quem fecha em um mês.", "You look like you'll close in a month.", "Tienes cara de cerrar en un mes."),
         (("Volta em um mês e toma um café.", "Come back in a month for a coffee.", "Vuelve en un mes y toma un café."), ("Com açúcar? ...Digo, veremos!", "With sugar? ...I mean, we'll see!", "¿Con azúcar? ...¡Digo, ya veremos!")),
         (("E você de quem compra terno de cortina.", "And you look like you buy suits made of curtains.", "Y tú de comprar trajes de cortina."), ("É veludo! Cortina de VELUDO!", "It's velvet! VELVET curtain!", "¡Es terciopelo! ¡Cortina de TERCIOPELO!")),
         (("Tchau.", "Goodbye.", "Chau."), ("Curto e grosso. Anotado.", "Short and rude. Noted.", "Corto y seco. Anotado."))),
        (("Um dia você vai ouvir falar de mim.", "One day you'll hear about me.", "Un día oirás hablar de mí."),
         (("Tomara que coisa boa!", "I hope it's good things!", "¡Ojalá cosas buenas!"), ("Ninguém nunca me desejou isso...", "Nobody ever wished me that...", "Nadie me había deseado eso...")),
         (("Já ouvi. Foi o vizinho reclamando.", "I have. The neighbour was complaining.", "Ya oí. Era el vecino quejándose."), ("O vizinho tem inveja do meu portão!", "The neighbour envies my gate!", "¡El vecino envidia mi portón!")),
         (("Não na minha calçada.", "Not on my sidewalk.", "No en mi acera."), ("A calçada é pública! Eu, nem tanto.", "The sidewalk is public! I'm not.", "¡La acera es pública! Yo, no tanto."))),
    ],
    "inimigo": [
        (("Quanto quer pela loja? Pago em pastel.", "How much for the shop? I pay in pastries.", "¿Cuánto por el local? Pago en empanadas."),
         (("Fico com a loja e aceito o pastel.", "I'll keep the shop and take the pastry.", "Me quedo el local y acepto la empanada."), ("Era pra ser uma ofensa, não um lanche!", "It was an insult, not a snack!", "¡Era una ofensa, no una merienda!")),
         (("Em pastel de quê? De vento?", "What filling? Hot air?", "¿De qué son? ¿De aire?"), ("O vento é importado!", "The hot air is imported!", "¡El aire es importado!")),
         (("Não está à venda. Próximo!", "Not for sale. Next!", "No está en venta. ¡Siguiente!"), ("Próximo? Eu ainda nem fui atendido!", "Next? I haven't even been served!", "¿Siguiente? ¡Si ni me atendieron!"))),
        (("Seus fregueses estão rindo de quê?", "What are your customers laughing at?", "¿De qué se ríen tus clientes?"),
         (("Entra, que eu te conto.", "Come in and I'll tell you.", "Entra y te cuento."), ("Um convite? Isso não estava no plano.", "An invitation? That wasn't in the plan.", "¿Una invitación? Eso no estaba en el plan.")),
         (("Tem um papel nas suas costas.", "There's a note on your back.", "Tienes un papel en la espalda."), ("Tira! O que está escrito? TIRA!", "Get it off! What does it say? GET IT OFF!", "¡Quítalo! ¿Qué dice? ¡QUÍTALO!")),
         (("De você. Circulando!", "At you. Move along!", "De ti. ¡Circulando!"), ("Eu circulo com elegância!", "I move along with elegance!", "¡Yo circulo con elegancia!"))),
        (("O meu bigode tem mais seguidores que você.", "My moustache has more followers than you.", "Mi bigote tiene más seguidores que tú."),
         (("Ele é bonito mesmo. Você penteia?", "It is handsome. Do you comb it?", "Es lindo de verdad. ¿Lo peinas?"), ("Duas vezes ao dia... obrigado por perguntar.", "Twice a day... thank you for asking.", "Dos veces al día... gracias por preguntar.")),
         (("Ele que devia tocar a loja, então.", "Then it should run the shop.", "Entonces debería llevar él el local."), ("Ele já assina os cheques!", "It already signs the cheques!", "¡Él ya firma los cheques!")),
         (("Leva ele pra passear longe daqui.", "Take it for a walk. Far away.", "Llévalo a pasear lejos de aquí."), ("Vamos, bigode. Aqui não nos merecem.", "Come, moustache. They don't deserve us.", "Vamos, bigote. Aquí no nos merecen."))),
        (("Ouvi dizer que você está quase falindo.", "I heard you're nearly bankrupt.", "Oí que estás casi en quiebra."),
         (("Estou bem. E você, está comendo direito?", "I'm fine. Are you eating well?", "Estoy bien. Y tú, ¿estás comiendo bien?"), ("Eu... hoje só tomei café. Não me olhe assim.", "I... only had coffee today. Don't look at me like that.", "Yo... hoy solo tomé café. No me mires así.")),
         (("Ouviu de quem? Do espelho?", "Who told you? Your mirror?", "¿De quién? ¿Del espejo?"), ("O espelho e eu não nos falamos!", "The mirror and I aren't speaking!", "¡El espejo y yo no nos hablamos!")),
         (("Boato tem dono, e está na minha porta.", "Rumours have an owner, and he's at my door.", "El rumor tiene dueño, y está en mi puerta."), ("Que porta? Ah, essa. Já saí!", "What door? Oh, this one. I'm gone!", "¿Qué puerta? Ah, esta. ¡Ya me fui!"))),
        (("Sabe o que falta aqui? Classe. E um retrato meu.", "Know what's missing here? Class. And my portrait.", "¿Sabes qué falta aquí? Clase. Y un retrato mío."),
         (("Traz o retrato. Eu acho um canto.", "Bring the portrait. I'll find a corner.", "Trae el retrato. Le busco un rincón."), ("Você... penduraria? Preciso sentar.", "You... would hang it? I need to sit down.", "¿Tú... lo colgarías? Necesito sentarme.")),
         (("Tenho um lugar: a porta do banheiro.", "I have a spot: the restroom door.", "Tengo un lugar: la puerta del baño."), ("É a porta mais visitada da casa! Aceito!", "It's the busiest door in the house! Deal!", "¡Es la puerta más visitada! ¡Acepto!")),
         (("Falta é espaço na calçada. Você ocupa.", "What's missing is sidewalk. You're on it.", "Lo que falta es acera. La ocupas tú."), ("Sou um homem de presença!", "I'm a man of great presence!", "¡Soy un hombre de presencia!"))),
        (("Contratei um consultor. Ele mandou eu te vigiar.", "I hired a consultant. He told me to watch you.", "Contraté un consultor. Me mandó a vigilarte."),
         (("Pergunta pra mim que eu conto.", "Just ask me, I'll tell you.", "Pregúntame a mí y te cuento."), ("Assim, de graça? Cadê a emoção?", "Just like that, for free? Where's the thrill?", "¿Así, gratis? ¿Y la emoción?")),
         (("O consultor é seu primo, né?", "The consultant is your cousin, right?", "El consultor es tu primo, ¿no?"), ("Cunhado! É completamente diferente!", "Brother-in-law! Totally different!", "¡Cuñado! ¡Es completamente distinto!")),
         (("Vigia de lá. Bem de lá.", "Watch from over there. Way over there.", "Vigila desde allá. Bien allá."), ("De lá eu não enxergo! Perdi os óculos!", "I can't see from there! I lost my glasses!", "¡Desde allá no veo! ¡Perdí los lentes!"))),
        (("Essa rua é pequena demais pro meu bigode.", "This street is too small for my moustache.", "Esta calle es muy chica para mi bigote."),
         (("Cabe todo mundo, se você der um passinho.", "There's room for all if you step aside.", "Cabemos todos, si das un pasito."), ("Um passinho. Só um. Sem precedente legal.", "One small step. Just one. No legal precedent.", "Un pasito. Solo uno. Sin precedente legal.")),
         (("Dobra as pontas. Do bigode.", "Fold the tips. Of the moustache.", "Dobla las puntas. Del bigote."), ("DOBRAR? Ele é artesanal!", "FOLD it? It's handcrafted!", "¿DOBLARLO? ¡Es artesanal!")),
         (("Então muda de rua.", "Then change streets.", "Entonces cambia de calle."), ("Mudo quando eu quiser! ...Quero agora.", "I'll leave when I want! ...I want to now.", "¡Me voy cuando quiera! ...Quiero ahora."))),
    ],
    "rival": [
        (("Admito: a sua fila é bonita. A minha é exclusiva.", "I admit it: your queue is pretty. Mine is exclusive.", "Lo admito: tu fila es bonita. La mía es exclusiva."),
         (("A sua loja tem um charme, viu?", "Your place has charm, you know?", "Tu local tiene encanto, ¿eh?"), ("Tem? Tem! Repete, que o gravador falhou.", "It does? It does! Say it again, my recorder failed.", "¿Sí? ¡Sí! Repítelo, que falló la grabadora.")),
         (("Exclusiva? Só tinha um gato nela.", "Exclusive? There was only a cat in it.", "¿Exclusiva? Solo había un gato."), ("Cliente fiel! Vem todo dia!", "A loyal customer! Comes every day!", "¡Cliente fiel! ¡Viene todos los días!")),
         (("Vim trabalhar. Você devia tentar.", "I'm here to work. You should try it.", "Vine a trabajar. Deberías probarlo."), ("Boa. Essa eu vou usar no espelho.", "Good one. I'll use it on my mirror.", "Buena. Esa la voy a usar en el espejo."))),
        (("Qual é o seu segredo? Pergunto pra um amigo.", "What's your secret? Asking for a friend.", "¿Cuál es tu secreto? Pregunto por un amigo."),
         (("Tratar bem quem entra.", "Being kind to whoever walks in.", "Tratar bien a quien entra."), ("Só isso? Que golpe baixo.", "That's it? What a low blow.", "¿Solo eso? Qué golpe bajo.")),
         (("Bigode moído. O seu.", "Ground moustache. Yours.", "Bigote molido. El tuyo."), ("Por isso ele anda ralo!", "So that's why it's thinning!", "¡Por eso está ralo!")),
         (("O segredo é não contar pra você.", "The secret is not telling you.", "El secreto es no contártelo."), ("Então é bom mesmo. Voltarei com lupa.", "So it's really good. I'll be back with a magnifier.", "Entonces es bueno. Volveré con lupa."))),
        (("Se eu parasse de te atrapalhar, você sentiria falta?", "If I stopped bothering you, would you miss me?", "Si dejara de molestarte, ¿me extrañarías?"),
         (("Um pouquinho. Não conta pra ninguém.", "A little. Don't tell anyone.", "Un poquito. No se lo digas a nadie."), ("Entrou um cisco. No bigode.", "I've got something in my eye. My moustache.", "Me entró una basurita. En el bigote.")),
         (("Sentiria falta do espetáculo.", "I'd miss the show.", "Extrañaría el espectáculo."), ("Temporada nova toda semana!", "New season every week!", "¡Temporada nueva cada semana!")),
         (("Testa uns dez anos e me fala.", "Try it for ten years and let me know.", "Pruébalo unos diez años y me dices."), ("Dez anos? Não aguento dez minutos!", "Ten years? I can't last ten minutes!", "¿Diez años? ¡No aguanto ni diez minutos!"))),
        (("Trouxe um termo de rendição. Assina embaixo.", "I brought a surrender form. Sign here.", "Traje un acta de rendición. Firma abajo."),
         (("Assino, se você assinar o meu também.", "I'll sign if you sign mine too.", "Firmo si tú firmas el mío también."), ("Então ninguém ganha? ...Justo.", "So nobody wins? ...Fair.", "¿Entonces nadie gana? ...Justo.")),
         (("Tá escrito “lista de compras”.", "This says “shopping list”.", "Aquí dice “lista de compras”."), ("Peguei o papel errado! Devolve! Tem ovo aí!", "Wrong paper! Give it back! I need those eggs!", "¡Papel equivocado! ¡Devuélvelo! ¡Ahí están los huevos!")),
         (("A lixeira é ali.", "The bin is over there.", "La basura está ahí."), ("Reciclável. Pelo menos isso.", "At least it's recyclable.", "Reciclable. Al menos eso."))),
    ],
    "respeito": [
        (("Vim dizer que... que... a sua calçada é reta.", "I came to say... that... your sidewalk is straight.", "Vine a decir que... que... tu acera es recta."),
         (("Obrigado, Seu Bigode. De coração.", "Thank you, Mr. Bigode. Truly.", "Gracias, Don Bigode. De corazón."), ("Não agradeça! Estraga a minha fama!", "Don't thank me! You'll ruin my reputation!", "¡No agradezcas! ¡Arruinas mi fama!")),
         (("Era um elogio? Doeu?", "Was that a compliment? Did it hurt?", "¿Era un elogio? ¿Dolió?"), ("Doeu aqui, ó. Do lado do bigode.", "Right here. Next to the moustache.", "Dolió aquí. Al lado del bigote.")),
         (("Tô ocupado. Mas valeu.", "I'm busy. But thanks.", "Estoy ocupado. Pero gracias."), ("Ocupado... é assim que se fala. Aprendi.", "Busy... that's how you say it. Noted.", "Ocupado... así se dice. Aprendí."))),
        (("Fui jantar num concorrente. Senti falta da sua cara feia.", "I dined at a competitor. I missed your ugly face.", "Cené en otro competidor. Extrañé tu cara fea."),
         (("Tem mesa pra você quando quiser.", "There's a table for you anytime.", "Hay mesa para ti cuando quieras."), ("Mesa? Com o meu nome? Pequenininho?", "A table? With my name? In tiny letters?", "¿Mesa? ¿Con mi nombre? ¿Chiquitito?")),
         (("A sua também decora qualquer lugar.", "Yours brightens up any room too.", "La tuya también decora cualquier lugar."), ("Estou em três bolos de aniversário!", "I'm on three birthday cakes!", "¡Estoy en tres pasteles de cumpleaños!")),
         (("Paga a conta de lá e vem.", "Pay their bill and come over.", "Paga la cuenta de allá y ven."), ("Paguei com um panfleto. Aceitaram.", "I paid with a flyer. They took it.", "Pagué con un volante. Lo aceptaron."))),
        (("Se um dia eu me aposentar, você cuida da rua?", "If I ever retire, will you look after the street?", "Si un día me jubilo, ¿cuidas la calle?"),
         (("Cuido. E guardo o seu lugar.", "I will. And I'll save your spot.", "La cuido. Y te guardo el lugar."), ("Droga. Agora eu não me aposento mais.", "Darn. Now I'm never retiring.", "Rayos. Ahora ya no me jubilo.")),
         (("Só se o bigode ficar.", "Only if the moustache stays.", "Solo si el bigote se queda."), ("Ele fica no testamento.", "It's in my will.", "Está en mi testamento.")),
         (("Você não se aposenta nem amarrado.", "You wouldn't retire if I tied you up.", "Tú no te jubilas ni con cuerda."), ("Me conhece bem demais. Que perigo.", "You know me too well. How dangerous.", "Me conoces demasiado. Qué peligro."))),
    ],
    "socio": [
        (("Sócio! Posso pintar tudo de roxo?", "Partner! Can I paint everything purple?", "¡Socio! ¿Puedo pintar todo de morado?"),
         (("Uma parede. Pequena. Atrás da porta.", "One wall. Small. Behind the door.", "Una pared. Chica. Detrás de la puerta."), ("Vou assinar embaixo! Da parede!", "I'll sign it! The wall!", "¡La voy a firmar! ¡La pared!")),
         (("Só se você pintar o bigode de verde.", "Only if you dye the moustache green.", "Solo si te pintas el bigote de verde."), ("...Me dá uma semana.", "...Give me a week.", "...Dame una semana.")),
         (("Não.", "No.", "No."), ("Era assim que eu falava. Que orgulho.", "That's how I used to talk. I'm so proud.", "Así hablaba yo. Qué orgullo."))),
        (("Fiz uma reunião comigo. Aprovamos tudo.", "I held a meeting with myself. We approved everything.", "Tuve una reunión conmigo. Aprobamos todo."),
         (("Boa! Me passa a ata depois.", "Great! Send me the minutes.", "¡Bien! Pásame el acta después."), ("Tem ata! Tem até cafezinho na ata!", "There are minutes! There's coffee stains on them!", "¡Hay acta! ¡Hasta tiene café!")),
         (("E o seu lado mau votou?", "Did your evil side vote?", "¿Y tu lado malo votó?"), ("Votou contra. Está de castigo.", "It voted no. It's grounded.", "Votó en contra. Está castigado.")),
         (("Volta pra sua loja, sócio.", "Go back to your shop, partner.", "Vuelve a tu local, socio."), ("Nossa loja! Ai, que bonito falar isso.", "OUR shop! Oh, that's nice to say.", "¡Nuestro local! Ay, qué lindo decirlo."))),
        (("Sonhei que éramos rivais de novo. Foi tão bom...", "I dreamt we were rivals again. It was so good...", "Soñé que éramos rivales otra vez. Fue tan bueno..."),
         (("A gente pode disputar no dominó.", "We can battle it out at dominoes.", "Podemos competir al dominó."), ("Domingo! E eu roubo! Já aviso!", "Sunday! And I cheat! You've been warned!", "¡El domingo! ¡Y hago trampa! ¡Aviso!")),
         (("Quer que eu te expulse, pra lembrar?", "Want me to kick you out, for old times' sake?", "¿Quieres que te eche, para recordar?"), ("Quero! Com vassoura e tudo!", "Yes! With the broom and all!", "¡Sí! ¡Con escoba y todo!")),
         (("Bigode, tem fila. Depois a gente chora.", "Bigode, there's a queue. We'll cry later.", "Bigode, hay fila. Después lloramos."), ("Profissional. Por isso perdi pra você.", "So professional. That's why I lost to you.", "Profesional. Por eso perdí contra ti."))),
    ],
    "vergonha": [
        (("Eu nunca estive aqui. Nem ontem. Nem agora.", "I was never here. Not yesterday. Not now.", "Nunca estuve aquí. Ni ayer. Ni ahora."),
         (("Tudo bem. Acontece com todo gênio.", "It's fine. It happens to every genius.", "Tranquilo. Le pasa a todo genio."), ("Você disse gênio. Ouvi. Está gravado.", "You said genius. I heard it. It's on tape.", "Dijiste genio. Lo oí. Quedó grabado.")),
         (("Então quem deixou esse bigode no chão?", "Then who dropped this moustache?", "¿Entonces quién dejó este bigote en el piso?"), ("Onde?! ...Muito engraçado.", "Where?! ...Very funny.", "¿Dónde? ...Muy gracioso.")),
         (("Some antes que eu ache a vassoura.", "Leave before I find the broom.", "Vete antes de que encuentre la escoba."), ("Sumindo! Sou ótimo em sumir!", "Leaving! I'm great at leaving!", "¡Me esfumo! ¡Soy buenísimo en eso!"))),
        (("Se perguntarem, foi o meu irmão gêmeo.", "If anyone asks, it was my twin brother.", "Si preguntan, fue mi hermano gemelo."),
         (("Manda um abraço pra ele.", "Give him a hug from me.", "Mándale un abrazo."), ("Ele... agradece. Ele é tímido.", "He... says thanks. He's shy.", "Él... agradece. Es tímido.")),
         (("Ele tem o bigode mais bonito.", "He has the nicer moustache.", "Él tiene el bigote más lindo."), ("NÃO TEM! Digo... quem?", "HE DOES NOT! I mean... who?", "¡NO ES CIERTO! Digo... ¿quién?")),
         (("Então expulso os dois.", "Then I'm kicking you both out.", "Entonces los echo a los dos."), ("Vamos, eu. Vamos embora, eu.", "Come on, me. Let's go, me.", "Vamos, yo. Vámonos, yo."))),
    ],
}
for f, l in CONVERSAS.items():
    for i, (fala, *ops) in enumerate(l):
        t(f"bg_c_{f}_{i + 1}", *fala)
        for k, (op, resp) in zip("abc", ops):
            t(f"bg_c_{f}_{i + 1}_{k}", *op)
            t(f"bg_c_{f}_{i + 1}_{k}r", *resp)
DADOS["conversas"] = {f: len(l) for f, l in CONVERSAS.items()}
t("bg_op_a", "na boa", "kindly", "por las buenas")
t("bg_op_b", "faz a fila rir", "makes the queue laugh", "hace reír a la fila")
t("bg_op_c", "bota pra correr", "sends him running", "lo echa")
t("bg_riu_1", "Hahaha! Essa foi boa!", "Hahaha! Good one!", "¡Jajaja! ¡Esa estuvo buena!")
t("bg_riu_2", "Toma, bigode!", "Take that, moustache!", "¡Toma, bigote!")
t("bg_riu_3", "Eu volto só por causa disso.", "I'll be back just for this.", "Vuelvo solo por esto.")

# --- Pancada (a vassourada) e o bigode torto ------------------------------------------------------------------
for i, v in enumerate([
    ("Meu bigode! Ele está torto!", "My moustache! It's crooked!", "¡Mi bigote! ¡Está torcido!"),
    ("Vassoura não! Eu tenho alergia a derrota!", "Not the broom! I'm allergic to defeat!", "¡La escoba no! ¡Soy alérgico a la derrota!"),
    ("Isso é um terno alugado! ALUGADO!", "This suit is rented! RENTED!", "¡Este traje es alquilado! ¡ALQUILADO!"),
    ("Vi estrelas! Todas com a sua cara!", "I saw stars! They all had your face!", "¡Vi estrellas! ¡Todas con tu cara!"),
    ("De novo?! Tem fila pra me bater?", "Again?! Is there a queue to hit me?", "¿Otra vez? ¿Hay fila para pegarme?"),
    ("Chega! O bigode pediu água!", "Enough! The moustache surrenders!", "¡Basta! ¡El bigote se rinde!")]):
    t(f"bg_ai_{i + 1}", *v)
for i, v in enumerate([
    ("Isso não fica assim! Fica pior, pro meu lado!", "This isn't over! It's getting worse, for me!", "¡Esto no queda así! ¡Queda peor, para mí!"),
    ("Retirada estratégica! ESTRATÉGICA!", "Strategic retreat! STRATEGIC!", "¡Retirada estratégica! ¡ESTRATÉGICA!"),
    ("Minha mãe vai saber disso!", "My mother will hear about this!", "¡Mi madre se va a enterar!")]):
    t(f"bg_foge_{i + 1}", *v)

# --- Trapaças que ficam no lugar ---------------------------------------------------------------------------
# (nome do botão, como a loja descobre, dois fregueses, o que ele diz aprontando, quando está resolvido)
ESTRAGOS = {
    "panfletos": (("Recolher os panfletos", "Pick up the flyers", "Recoger los volantes"),
        ("Panfletos da Bigode Lanches na sua porta.", "Bigode Burgers flyers all over your door.", "Volantes de Bigode Lanches en tu puerta."),
        ("Dois por um na loja da frente?", "Two for one across the street?", "¿Dos por uno enfrente?"), ("Esse panfleto grudou no meu pé.", "This flyer is stuck to my shoe.", "Este volante se me pegó al zapato."),
        ("Mais um montinho aqui...", "One more little pile here...", "Otro montoncito aquí..."), ("Panfletos recolhidos.", "Flyers picked up.", "Volantes recogidos.")),
    "papel": (("Pegar o papel dobrado", "Pick up the folded paper", "Recoger el papel doblado"),
        ("Tem um papel dobrado na sua porta. Letra de quem se acha.", "There's a folded paper at your door. Very smug handwriting.", "Hay un papel doblado en tu puerta. Letra de creído."),
        ("Caiu um papel ali.", "Someone dropped a paper.", "Se cayó un papel ahí."), ("Isso é um mapa?", "Is that a map?", "¿Eso es un mapa?"),
        ("...", "...", "..."), ("Você achou o plano do Seu Bigode!", "You found Mr. Bigode's plan!", "¡Encontraste el plan de Don Bigode!")),
    "placa_fechado": (("Tirar a placa falsa", "Remove the fake sign", "Quitar el cartel falso"),
        ("Alguém pôs uma placa de “fechado” na sua porta. Com bigode.", "Someone put a “closed” sign at your door. It has a moustache.", "Alguien puso un cartel de “cerrado” en tu puerta. Con bigote."),
        ("Ué, está fechado?", "Wait, is it closed?", "¿Está cerrado?"), ("Fechado pra reforma do bigode?", "Closed for moustache repairs?", "¿Cerrado por reforma del bigote?"),
        ("Fechado... pra sempre... hehehe.", "Closed... forever... hehehe.", "Cerrado... para siempre... jejeje."), ("Placa falsa fora. Aberto, sim senhor!", "Fake sign gone. We're open!", "Cartel falso fuera. ¡Abierto, sí señor!")),
    "seta": (("Virar a seta de volta", "Turn the arrow back", "Girar la flecha"),
        ("Uma seta de “entregas” aponta pra loja do Bigode. O caminhão vai se perder!", "A “deliveries” arrow points to Bigode's place. The truck will get lost!", "Una flecha de “entregas” apunta al local de Bigode. ¡El camión se va a perder!"),
        ("Segui a seta e dei numa parede.", "I followed the arrow into a wall.", "Seguí la flecha y di con una pared."), ("A entrada mudou de lugar?", "Did the entrance move?", "¿Cambió la entrada?"),
        ("Entregas... pra lá. Pra mim.", "Deliveries... that way. To me.", "Entregas... para allá. Para mí."), ("Seta no lugar. O caminhão agradece.", "Arrow fixed. The truck says thanks.", "Flecha en su lugar. El camión agradece.")),
    "rato": (("Pegar o rato de corda", "Grab the wind-up mouse", "Atrapar el ratón de cuerda"),
        ("Um rato no salão! ...De corda. E de bigode.", "A mouse in the shop! ...A wind-up one. With a moustache.", "¡Un ratón en el salón! ...De cuerda. Y con bigote."),
        ("AAAH! Um... brinquedo?", "AAAH! A... toy?", "¡AAAH! ¿Un... juguete?"), ("Ele tem mais bigode que eu.", "It has more moustache than me.", "Tiene más bigote que yo."),
        ("Vai, Bigodinho! Vai com tudo!", "Go, Little Bigode! Go get them!", "¡Ve, Bigotito! ¡Con todo!"), ("Rato de corda preso. Ele parecia aliviado.", "Wind-up mouse caught. It looked relieved.", "Ratón de cuerda atrapado. Parecía aliviado.")),
    "sal_acucar": (("Destrocar o sal e o açúcar", "Swap the salt and sugar back", "Volver a cambiar sal y azúcar"),
        ("Trocaram o sal pelo açúcar no balcão. Cheira a bigode.", "Someone swapped the salt and the sugar. It smells like moustache.", "Cambiaron la sal por el azúcar en el mostrador. Huele a bigote."),
        ("Meu suco está... temperado?", "My juice is... seasoned?", "¿Mi jugo está... sazonado?"), ("Batata doce! Não, é batata COM doce.", "Sweet potato! No, just a sweetened potato.", "¡Papa dulce! No, es papa CON dulce."),
        ("Sal vira açúcar, açúcar vira caos...", "Salt becomes sugar, sugar becomes chaos...", "La sal es azúcar, el azúcar es caos..."), ("Sal é sal e açúcar é açúcar de novo.", "Salt is salt and sugar is sugar again.", "La sal es sal y el azúcar es azúcar otra vez.")),
    "almofada": (("Tirar a almofada de pum", "Remove the whoopee cushion", "Quitar el cojín de pedos"),
        ("Tem uma almofada de pum no salão. Obra de um gênio do crime.", "There's a whoopee cushion in the shop. The work of a criminal genius.", "Hay un cojín de pedos en el salón. Obra de un genio del crimen."),
        ("Não fui eu! Foi a cadeira!", "It wasn't me! It was the chair!", "¡No fui yo! ¡Fue la silla!"), ("Que vergonha... a minha avó está aqui!", "How embarrassing... my gran is here!", "Qué vergüenza... ¡mi abuela está aquí!"),
        ("Um clássico. Meu avô já usava.", "A classic. My grandfather swore by it.", "Un clásico. Mi abuelo ya lo usaba."), ("Almofada recolhida. A dignidade voltou.", "Cushion removed. Dignity restored.", "Cojín recogido. Volvió la dignidad.")),
    "bolas_murchas": (("Encher uma bola", "Pump up a ball", "Inflar una pelota"),
        ("Murcharam as bolas da vitrine! Tem um fio de bigode na bomba.", "Someone let the air out of the balls! There's a moustache hair on the pump.", "¡Desinflaron las pelotas! Hay un pelo de bigote en el inflador."),
        ("Essa bola está com sono.", "This ball looks sleepy.", "Esta pelota tiene sueño."), ("É pra jogar ou pra vestir?", "Do I play with it or wear it?", "¿Es para jugar o para ponérsela?"),
        ("Psssss... que som maravilhoso.", "Pssssss... what a lovely sound.", "Psssss... qué sonido maravilloso."), ("Bolas cheias. A sua também.", "All pumped up. So are you.", "Pelotas infladas. Y tu ánimo también.")),
    "cabos": (("Desenrolar os cabos", "Untangle the cables", "Desenredar los cables"),
        ("Trocaram todos os cabos de lugar. O nó tem formato de bigode.", "Someone swapped all the cables. The knot is moustache-shaped.", "Cambiaron todos los cables. El nudo tiene forma de bigote."),
        ("Liguei a TV e tocou a campainha.", "I turned on the TV and the doorbell rang.", "Prendí la tele y sonó el timbre."), ("Isso é um cabo ou um macarrão?", "Is that a cable or spaghetti?", "¿Eso es un cable o un fideo?"),
        ("O azul no vermelho, o vermelho no meu bolso...", "Blue into red, red into my pocket...", "El azul en el rojo, el rojo en mi bolsillo..."), ("Cada cabo no seu lugar.", "Every cable where it belongs.", "Cada cable en su lugar.")),
    "parafuso": (("Apertar o parafuso", "Tighten the screw", "Apretar el tornillo"),
        ("Afrouxaram um parafuso no balcão. Está tudo bambo.", "Someone loosened a screw on the counter. It's all wobbly.", "Aflojaron un tornillo del mostrador. Todo se tambalea."),
        ("O balcão me deu tchau.", "The counter just waved at me.", "El mostrador me saludó."), ("Está balançando ou sou eu?", "Is it wobbling or is it me?", "¿Se mueve o soy yo?"),
        ("Um parafuso a menos... como eu!", "One screw loose... just like me!", "Un tornillo menos... ¡como yo!"), ("Parafuso apertado. Firme como você.", "Screw tightened. Solid as you are.", "Tornillo apretado. Firme como tú.")),
    "cartas": (("Juntar as cartas", "Gather the cards", "Juntar las cartas"),
        ("Embaralharam as cartas raras com as do truco!", "Someone shuffled the rare cards with a poker deck!", "¡Mezclaron las cartas raras con las de póker!"),
        ("Meu dragão virou um sete de copas!", "My dragon turned into a seven of hearts!", "¡Mi dragón es un siete de corazones!"), ("Essa carta tem bigode desenhado.", "Someone drew a moustache on this card.", "Esta carta tiene un bigote dibujado."),
        ("Embaralha, embaralha... coringa sou eu!", "Shuffle, shuffle... I'm the joker!", "Baraja, baraja... ¡el comodín soy yo!"), ("Baralho em ordem. As raras, no plástico.", "Deck sorted. Rare ones back in sleeves.", "Mazo en orden. Las raras, en su funda.")),
    "araras": (("Dobrar e pendurar", "Fold and hang", "Doblar y colgar"),
        ("Reviraram as araras. O P está no G e o G está no chão.", "The racks are a mess. The S is in the L and the L is on the floor.", "Desordenaron los percheros. La S está en la L y la L está en el piso."),
        ("Pedi P e veio uma barraca.", "I asked for a small and got a tent.", "Pedí una S y me dieron una carpa."), ("Tem uma manga no lugar da perna.", "There's a sleeve where the leg goes.", "Hay una manga donde va la pierna."),
        ("P no G, G no P, e viva a moda!", "Small in large, large in small, that's fashion!", "S en la L, L en la S, ¡viva la moda!"), ("Araras arrumadas, tamanho por tamanho.", "Racks tidy, size by size.", "Percheros ordenados, talla por talla.")),
    "etiquetas": (("Trocar as etiquetas de volta", "Put the labels right", "Corregir las etiquetas"),
        ("Tem etiquetas trocadas no balcão, todas com o endereço do Bigode.", "There are fake labels on the counter, all with Bigode's address.", "Hay etiquetas cambiadas en el mostrador, todas con la dirección de Bigode."),
        ("Meu pacote vai pra Rua do Bigode, 1?", "My parcel is going to 1 Moustache Street?", "¿Mi paquete va a la calle Bigote 1?"), ("Eu não me chamo “Freguês do Bigode”.", "My name isn't “Bigode's Customer”.", "No me llamo “Cliente de Bigode”."),
        ("Destinatário: eu. Remetente: também eu.", "Recipient: me. Sender: also me.", "Destinatario: yo. Remitente: también yo."), ("Etiquetas certas. Nenhum pacote saiu errado.", "Labels fixed. No parcel went astray.", "Etiquetas correctas. Ningún paquete salió mal.")),
    "panfletos_areia": (("Catar os panfletos da areia", "Pick flyers out of the sand", "Sacar los volantes de la arena"),
        ("Fincaram panfletos na areia. Parece um cemitério de promoção.", "Flyers are planted all over the sand. It looks like a graveyard of deals.", "Clavaron volantes en la arena. Parece un cementerio de promociones."),
        ("Achei uma concha! Não, é um cupom.", "I found a shell! No, it's a coupon.", "¡Encontré una concha! No, es un cupón."), ("A onda trouxe propaganda.", "The tide brought in ads.", "La ola trajo publicidad."),
        ("Planto papel, colho clientes!", "I plant paper, I harvest customers!", "¡Siembro papel, cosecho clientes!"), ("Areia limpa. O mar aplaudiu.", "Clean sand. The sea applauded.", "Arena limpia. El mar aplaudió.")),
    "guarda_sol": (("Firmar o guarda-sol", "Fix the parasol", "Afirmar la sombrilla"),
        ("Afrouxaram um guarda-sol. Ele está dançando sozinho.", "Someone loosened a parasol. It's dancing on its own.", "Aflojaron una sombrilla. Está bailando sola."),
        ("O guarda-sol me fez um cafuné.", "The parasol just patted my head.", "La sombrilla me acarició la cabeza."), ("Ele se inclinou... foi uma reverência?", "It leaned over... was that a bow?", "Se inclinó... ¿fue una reverencia?"),
        ("Meia volta no parafuso e sombra pra ninguém!", "Half a turn and no shade for anyone!", "Media vuelta al tornillo ¡y sombra para nadie!"), ("Guarda-sol firme. Sombra pra todos.", "Parasol fixed. Shade for everyone.", "Sombrilla firme. Sombra para todos.")),
    "tintas": (("Destrocar os frascos de tinta", "Sort the dye bottles", "Ordenar los frascos de tinte"),
        ("Trocaram os rótulos das tintas. Hoje loiro é roxo.", "Someone swapped the dye labels. Blonde is purple today.", "Cambiaron las etiquetas de los tintes. Hoy rubio es morado."),
        ("Pedi castanho e veio uva.", "I asked for brown and got grape.", "Pedí castaño y vino uva."), ("Esse roxo me lembra alguém...", "That purple reminds me of someone...", "Ese morado me recuerda a alguien..."),
        ("Todo mundo de roxo! Todo mundo eu!", "Everyone in purple! Everyone me!", "¡Todos de morado! ¡Todos yo!"), ("Tintas no lugar. Loiro voltou a ser loiro.", "Dyes sorted. Blonde is blonde again.", "Tintes en su lugar. El rubio volvió a ser rubio.")),
}
for k, v in ESTRAGOS.items():
    for nome, x in zip(("acao", "aviso", "cli_1", "cli_2", "faz", "fim"), v):
        t(f"bg_e_{k}_{nome}", *x)
t("bg_e_pego", "Você viu a tempo: nem deu pra aprontar.", "You saw it in time: the prank never happened.", "Lo viste a tiempo: no llegó a hacer nada.")
t("bg_e_limpou", "A equipe arrumou a bagunça do Bigode no fim do dia.", "The team cleaned up Bigode's mess at closing.", "El equipo ordenó el desastre de Bigode al cerrar.")
t("bg_socio_ajuda", "O sócio tentou “ajudar”. Deu trabalho.", "Your partner tried to “help”. It made more work.", "El socio intentó “ayudar”. Dio más trabajo.")

# --- Grandes golpes: nome, carta (a pista), aviso no dia, falas, vitória e fuga --------------------------------------
GOLPES = {
    "toupeira": (("Operação Toupeira", "Operation Mole", "Operación Topo"),
        ("PLANO INFALÍVEL Nº 47\n\n1. Cavar um túnel.\n2. Sair no meio da loja dele.\n3. Rir bem alto.\n4. (Lembrar de levar lanterna.)\n\nAss.: um gênio anônimo de bigode",
         "FOOLPROOF PLAN No. 47\n\n1. Dig a tunnel.\n2. Pop up in the middle of their shop.\n3. Laugh very loudly.\n4. (Remember to bring a torch.)\n\nSigned: an anonymous genius with a moustache",
         "PLAN INFALIBLE N.º 47\n\n1. Cavar un túnel.\n2. Salir en medio de su local.\n3. Reír muy fuerte.\n4. (Acordarse de llevar linterna.)\n\nFirma: un genio anónimo con bigote"),
        ("O chão está se mexendo! O Seu Bigode cavou um túnel até a sua loja!", "The floor is moving! Mr. Bigode dug a tunnel into your shop!", "¡El piso se mueve! ¡Don Bigode cavó un túnel hasta tu local!"),
        ("Surpresa! Subsolo Bigode!", "Surprise! Bigode Underground!", "¡Sorpresa! ¡Subsuelo Bigode!"), ("Errou! Errou! Estou em toda parte!", "Missed! Missed! I'm everywhere!", "¡Fallaste! ¡Fallaste! ¡Estoy en todas partes!"),
        ("Aqui embaixo o aluguel é ótimo!", "The rent down here is great!", "¡Aquí abajo el alquiler es barato!"), ("AI! Minha lanterna!", "OW! My torch!", "¡AY! ¡Mi linterna!"),
        ("Você tampou o túnel! O Seu Bigode saiu do buraco coberto de terra.", "You plugged the tunnel! Mr. Bigode crawled out covered in dirt.", "¡Tapaste el túnel! Don Bigode salió del hoyo cubierto de tierra."),
        ("Ele se cansou de cavar e foi embora. Deixou terra no salão.", "He got tired of digging and left. There's dirt on the floor.", "Se cansó de cavar y se fue. Dejó tierra en el salón."),
        ("Pegar o Seu Bigode!", "Grab Mr. Bigode!", "¡Atrapar a Don Bigode!")),
    "barraca": (("Operação Barraca", "Operation Stand", "Operación Puesto"),
        ("PLANO INFALÍVEL Nº 52\n\n1. Montar uma barraca NA PORTA dele.\n2. Gritar ditados (eu sei todos).\n3. Se ele souber os ditados melhor que eu, fugir com dignidade.\n\nAss.: B. (de Bonito)",
         "FOOLPROOF PLAN No. 52\n\n1. Set up a stand RIGHT AT THEIR DOOR.\n2. Shout proverbs (I know them all).\n3. If they know proverbs better than me, flee with dignity.\n\nSigned: B. (for Beautiful)",
         "PLAN INFALIBLE N.º 52\n\n1. Montar un puesto EN SU PUERTA.\n2. Gritar refranes (me los sé todos).\n3. Si se sabe los refranes mejor que yo, huir con dignidad.\n\nFirma: B. (de Bonito)"),
        ("O Seu Bigode montou uma barraca bem na sua porta! Dispute no ditado ou use a vassoura.", "Mr. Bigode set up a stand right at your door! Beat him at proverbs or use the broom.", "¡Don Bigode montó un puesto en tu puerta! Gánale con refranes o usa la escoba."),
        ("Bigode Express! Rápido, roxo e quase bom!", "Bigode Express! Fast, purple and almost good!", "¡Bigode Express! ¡Rápido, morado y casi bueno!"), ("Pra que entrar ali, se eu estou aqui?", "Why go in there when I'm out here?", "¿Para qué entrar ahí si yo estoy aquí?"),
        ("Leve dois e finja que gostou!", "Take two and pretend you like them!", "¡Lleva dos y finge que te gustaron!"), ("A minha barraca! Ela tinha alvará! Desenhado!", "My stand! It had a permit! I drew it!", "¡Mi puesto! ¡Tenía permiso! ¡Dibujado!"),
        ("A barraca do Bigode foi embora, com a fila rindo.", "Bigode's stand is gone, and the queue is laughing.", "El puesto de Bigode se fue, y la fila se ríe."),
        ("Ele vendeu tudo (três coisas) e desmontou a barraca.", "He sold out (three items) and packed up.", "Vendió todo (tres cosas) y desmontó el puesto."),
        ("Disputar no ditado", "Challenge him at proverbs", "Retarlo a refranes")),
    "caixas": (("Operação Presente", "Operation Gift", "Operación Regalo"),
        ("PLANO INFALÍVEL Nº 61\n\n1. Cinco presentes na loja dele.\n2. Eu dentro de um. (O que respira.)\n3. De noite, copiar tudo!\n4. Não espirrar.\n\nAss.: definitivamente não o Bigode",
         "FOOLPROOF PLAN No. 61\n\n1. Five gifts in their shop.\n2. Me inside one. (The one that breathes.)\n3. At night, copy everything!\n4. Do not sneeze.\n\nSigned: definitely not Bigode",
         "PLAN INFALIBLE N.º 61\n\n1. Cinco regalos en su local.\n2. Yo dentro de uno. (El que respira.)\n3. De noche, ¡copiar todo!\n4. No estornudar.\n\nFirma: definitivamente no Bigode"),
        ("Chegaram cinco presentes sem remetente. Um deles está espirrando.", "Five gifts arrived with no sender. One of them is sneezing.", "Llegaron cinco regalos sin remitente. Uno está estornudando."),
        ("Atchim! ...Digo, silêncio de caixa.", "Achoo! ...I mean, box noises.", "¡Achís! ...Digo, silencio de caja."), ("Aqui não tem ninguém. Nem eu.", "Nobody in here. Not even me.", "Aquí no hay nadie. Ni yo."),
        ("Que calor... digo, que papelão!", "So hot... I mean, so cardboard!", "Qué calor... ¡digo, qué cartón!"), ("Como você achou?! Foi o espirro?!", "How did you find me?! Was it the sneeze?!", "¡¿Cómo me encontraste?! ¡¿Fue el estornudo?!"),
        ("Achou o Seu Bigode dentro do presente! Devolvido ao remetente.", "You found Mr. Bigode inside the gift! Returned to sender.", "¡Encontraste a Don Bigode dentro del regalo! Devuelto al remitente."),
        ("O presente que espirrava criou pernas e foi embora.", "The sneezing gift grew legs and left.", "Al regalo que estornudaba le salieron patas y se fue."),
        ("Abrir o presente", "Open the gift", "Abrir el regalo")),
}
for k, v in GOLPES.items():
    for nome, x in zip(("nome", "carta", "aviso", "f1", "f2", "f3", "ai", "venceu", "fugiu", "acao"), v):
        t(f"bg_g_{k}_{nome}", *x)
t("bg_g_prevenido", "Agora você sabe o que vem por aí. Vai ser mais fácil.", "Now you know what's coming. It will be easier.", "Ahora sabes lo que viene. Será más fácil.")
t("bg_g_caixa_nada_1", "Só confete. E um bilhete: “quase!”", "Just confetti. And a note: “close!”", "Solo confeti. Y una nota: “¡casi!”")
t("bg_g_caixa_nada_2", "Uma foto autografada do Bigode. Que susto.", "A signed photo of Bigode. Yikes.", "Una foto autografiada de Bigode. Qué susto.")
t("bg_g_caixa_nada_3", "Três panfletos e uma meia roxa.", "Three flyers and a purple sock.", "Tres volantes y una media morada.")
t("bg_g_barraca_acao", "Disputar no ditado", "Challenge him at proverbs", "Retarlo a refranes")
t("bg_g_barraca_bater", "Desmontar a barraca", "Take the stand down", "Desmontar el puesto")
t("bg_duelo_titulo", "Duelo de ditados: {n} de 3", "Proverb duel: {n} of 3", "Duelo de refranes: {n} de 3")
t("bg_duelo_pede", "Como termina de verdade?", "How does it really end?", "¿Cómo termina de verdad?")
t("bg_duelo_certo_1", "É isso?! O meu fazia mais sentido!", "That's it?! Mine made more sense!", "¿Es eso? ¡El mío tenía más sentido!")
t("bg_duelo_certo_2", "Quem te contou?!", "Who told you?!", "¿Quién te lo contó?")
t("bg_duelo_errado_1", "HA! Nem você sabe!", "HA! Even you don't know!", "¡JA! ¡Ni tú lo sabes!")
t("bg_duelo_errado_2", "Viu? A sabedoria popular é minha!", "See? Folk wisdom is mine!", "¿Viste? ¡La sabiduría popular es mía!")
t("bg_duelo_perdeu", "Ganhei! Alguém filma! ...Ninguém?", "I won! Someone film this! ...Anyone?", "¡Gané! ¡Que alguien filme! ...¿Nadie?")
t("bg_trofeu_aviso", "Chegou uma caixa: o Bigode de Ouro, por três golpes frustrados. Pendure com orgulho.", "A box arrived: the Golden Moustache, for foiling three schemes. Hang it with pride.", "Llegó una caja: el Bigote de Oro, por frustrar tres golpes. Cuélgalo con orgullo.")
t("peca_bigode_ouro", "Bigode de Ouro", "Golden Moustache", "Bigote de Oro")
t("cv_lembranca_bigode_toupeira", "O dia em que tampei o túnel do Seu Bigode.", "The day I plugged Mr. Bigode's tunnel.", "El día en que tapé el túnel de Don Bigode.")
t("cv_lembranca_bigode_barraca", "O dia em que ganhei do Seu Bigode no ditado.", "The day I beat Mr. Bigode at his own proverbs.", "El día en que le gané a Don Bigode con refranes.")
t("cv_lembranca_bigode_caixas", "O dia em que o presente espirrou.", "The day the gift sneezed.", "El día en que el regalo estornudó.")
t("cv_lembranca_bigode_respeito", "O dia em que o Seu Bigode me chamou de rival à altura.", "The day Mr. Bigode called me a worthy rival.", "El día en que Don Bigode me llamó rival digno.")

# --- Evolução e Mod Menu ----------------------------------------------------------------------------------
t("evo_a_bigode_reagiu", "Resposta ao Seu Bigode", "Handling Mr. Bigode", "Respuesta a Don Bigode")
t("evo_a_bigode_desfez", "Trapaça desfeita", "Prank undone", "Trampa deshecha")
t("evo_a_bigode_golpe", "Golpe do Bigode frustrado", "Bigode's scheme foiled", "Golpe de Bigode frustrado")
t("lab_seg_plano_aprontar", "Aprontar (do ramo)", "Prank (by trade)", "Travesura (del ramo)")
t("lab_bg_ponta", "Bigode: aparição", "Bigode: appearance", "Bigode: aparición")
t("lab_bg_estrago", "Bigode: trapaça no lugar", "Bigode: prank in place", "Bigode: travesura en el lugar")
t("lab_bg_golpe", "Bigode: grande golpe", "Bigode: big scheme", "Bigode: gran golpe")
t("lab_bg_fase", "Bigode: relação", "Bigode: relationship", "Bigode: relación")
for f, v in {"inimigo": ("Inimigo", "Enemy", "Enemigo"), "rival": ("Rival", "Rival", "Rival"), "respeito": ("Respeito", "Respect", "Respeto")}.items():
    t(f"lab_bg_fase_{f}", *v)

# --- Varal ------------------------------------------------------------------------------------------------
t("soc_p_bigode_ponta_1", "O Bigode está de plantão na calçada da loja de novo. Alguém dá um emprego pra esse homem.", "Bigode is on sidewalk duty at that shop again. Someone give that man a job.", "Bigode está de guardia en la acera del local otra vez. Que alguien le dé trabajo a ese hombre.")
t("soc_p_bigode_ponta_2", "Passei e o Seu Bigode fingiu que era um poste. De terno roxo.", "I walked by and Mr. Bigode pretended to be a lamppost. In a purple suit.", "Pasé y Don Bigode fingió ser un poste. De traje morado.")
t("soc_p_bigode_selfie_1", "Eu, um cliente qualquer, na frente de uma loja qualquer. Prefiram a do Bigode.", "Me, a random customer, in front of a random shop. Choose Bigode's.", "Yo, un cliente cualquiera, frente a un local cualquiera. Prefieran el de Bigode.")
t("soc_p_bigode_selfie_2", "Foto conceitual: o sucesso (eu) e o fundo (a loja dos outros).", "Concept photo: success (me) and the background (someone else's shop).", "Foto conceptual: el éxito (yo) y el fondo (el local ajeno).")
t("soc_p_bigode_trapaca_1", "Aprontaram na loja hoje e tinha cheiro de brilhantina. Não vou citar bigodes.", "Someone pulled a prank at the shop and it smelled of hair wax. I won't name any moustaches.", "Hicieron una travesura en el local y olía a gomina. No nombraré bigotes.")
t("soc_p_bigode_trapaca_2", "Coisa esquisita na loja hoje. O culpado foi embora de fininho e de roxo.", "Something odd at the shop today. The culprit tiptoed out, in purple.", "Algo raro en el local hoy. El culpable se fue de puntitas y de morado.")
t("soc_p_bigode_desfeito_1", "Trapaça do Bigode durou dois minutos. A loja nem piscou.", "Bigode's prank lasted two minutes. The shop didn't even blink.", "La travesura de Bigode duró dos minutos. El local ni parpadeó.")
t("soc_p_bigode_desfeito_2", "Vi o pessoal da loja arrumando a arte do Bigode. Melhor que novela.", "Watched the shop fix Bigode's handiwork. Better than TV.", "Vi al local arreglando la obra de Bigode. Mejor que una telenovela.")
t("soc_p_bigode_vassourada_1", "O Seu Bigode levou uma vassourada e saiu com o bigode torto. Dia lindo.", "Mr. Bigode got the broom and left with a crooked moustache. Lovely day.", "Don Bigode se llevó un escobazo y salió con el bigote torcido. Lindo día.")
t("soc_p_bigode_vassourada_2", "Hoje eu vi um bigode voar. O dono foi atrás.", "Today I saw a moustache fly. Its owner ran after it.", "Hoy vi volar un bigote. El dueño corrió detrás.")
t("soc_p_bigode_golpe_1", "O BIGODE CAVOU UM TÚNEL, UMA BARRACA, SEI LÁ! A rua inteira está olhando!", "BIGODE IS UP TO SOMETHING HUGE! The whole street is watching!", "¡BIGODE TRAMA ALGO ENORME! ¡Toda la calle está mirando!")
t("soc_p_bigode_golpe_2", "Tem confusão roxa na loja. Levei a cadeira pra calçada.", "There's purple trouble at the shop. I brought a chair to the sidewalk.", "Hay lío morado en el local. Saqué la silla a la acera.")
t("soc_p_bigode_frustrado_1", "Plano infalível do Bigode: falhou. Placar da rua: loja {m}, bigode 0.", "Bigode's foolproof plan: failed. Street score: shop {m}, moustache 0.", "Plan infalible de Bigode: falló. Marcador: local {m}, bigote 0.")
t("soc_p_bigode_frustrado_2", "O Seu Bigode perdeu de novo e pediu revanche pro poste.", "Mr. Bigode lost again and demanded a rematch from the lamppost.", "Don Bigode perdió otra vez y le pidió revancha al poste.")
t("soc_pub_prova", "Prova contra o Bigode", "Proof against Bigode", "Prueba contra Bigode")
t("soc_nao_prova", "Só com filmagem da câmera.", "Needs camera footage.", "Solo con grabación de la cámara.")
t("soc_m_prova_1", "Imagens da nossa câmera: o “cliente comum” de roxo aprontando. Boato encerrado!", "Footage from our camera: the “regular customer” in purple, up to no good. Rumour closed!", "Imágenes de nuestra cámara: el “cliente común” de morado haciendo de las suyas. ¡Rumor cerrado!")
t("soc_m_prova_2", "Em câmera lenta o bigode balança. Tirem as suas conclusões.", "In slow motion, the moustache wobbles. Draw your own conclusions.", "En cámara lenta el bigote se mueve. Saquen sus conclusiones.")

if __name__ == "__main__":
    with open("data/bigode.json", "w") as f:
        f.write(json.dumps(DADOS, ensure_ascii=False, indent=1) + "\n")
    for i, idioma in enumerate(("ptbr", "en", "es")):
        with open(f"data/textos/bigode_{idioma}.json", "w") as f:
            f.write(json.dumps({k: v[i] for k, v in T.items()}, ensure_ascii=False, indent=1) + "\n")
    print(len(T), "textos")
