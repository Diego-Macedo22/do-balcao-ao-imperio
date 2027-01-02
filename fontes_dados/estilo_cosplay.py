"""Os pedidos do provador de cosplay. Personagens e obras são todos inventados pra este jogo; o cliente descreve, não entrega o nome.
C(id, dificuldade 1-3, raridade 0-3, tribo, quer, cores, marcas, pt, en, es, alt=[(quer, cores, marcas)], foge, evita, sil)
marcas: "e=capa,cachecol;cor=vermelho | onde=pes;tema=heroi" (cada uma é uma pista que alguma peça precisa cumprir).
textos: (fala, dica de quem foi perguntado, personagem, obra)."""
COSPLAY = {}


def marcas(s):
    r = []
    for m in s.split("|"):
        d = {}
        for par in m.strip().split(";"):
            k, v = par.split("=")
            d[k.strip()] = [x.strip() for x in v.split(",")]
        r.append(d)
    return r


def quer(s):
    return {x[:-1]: int(x[-1]) for x in s.split()}


def C(id, dif, rar, tribo, q, cores, ms, pt, en, es, alt=(), dica_alt=(), foge="", evita="", sil="", simples=False, gosta=None):
    assert id not in COSPLAY, id
    d = {"dif": dif, "rar": rar, "tribo": tribo, "quer": quer(q), "cores": cores.split(), "marcas": marcas(ms)}
    if alt: d["alt"] = [{"quer": quer(a[0]), "cores": a[1].split(), "marcas": marcas(a[2])} for a in alt]
    for k, v in (("foge", foge), ("evita", evita), ("sil", sil)):
        if v: d[k] = v.split()
    if simples: d["simples"] = True
    if gosta: d["gosta"] = gosta
    assert len(pt) == len(en) == len(es) == 4, id
    if dica_alt:
        assert len(alt) == 1 and len(dica_alt) == 3
        d["alt"][0]["dica"] = "dica_alt"
        pt, en, es = [v + (r,) for v, r in zip((pt, en, es), dica_alt)]
    COSPLAY[id] = (d, pt, en, es)


# ------------------------------------------------------------------ heróis
C("raio_bairro", 1, 0, "heroi", "heroi3 luta1", "verde roxo amarelo", "e=heroi;cor=verde,roxo,azul | onde=pes;tema=heroi | e=capa,luvas,testeira",
  ("Ele não corre nem voa: ele pega o ônibus. Mas quando desce no ponto, a luz do bairro inteiro volta.", "No peito tem o desenho daquilo que cai em dia de tempestade.", "Zé Relampo", "Os Protetores do Bairro"),
  ("He doesn't run and he doesn't fly: he takes the bus. But when he gets off, the whole block's power comes back.", "On his chest there's a drawing of what falls on stormy days.", "Bolt Benny", "The Block Protectors"),
  ("No corre ni vuela: toma el autobús. Pero cuando baja en la parada, vuelve la luz de todo el barrio.", "En el pecho lleva el dibujo de lo que cae en días de tormenta.", "Pepe Relámpago", "Los Protectores del Barrio"))
C("estrela_reserva", 1, 0, "heroi", "heroi3", "azul branco amarelo", "e=sinal;cor=azul | e=capa | e=tiara,testeira,mascara,visor",
  ("Ela ficou dez temporadas no banco da liga dos heróis. No dia em que entrou, entrou voando: azul, brilhando, pano nas costas.", "O símbolo dela é o que a gente faz pedido quando vê cair.", "Estrela Reserva", "Liga dos Quase Heróis"),
  ("She spent ten seasons on the hero league's bench. The day she was called in, she flew in: blue, shining, fabric at her back.", "Her symbol is the thing you wish upon when it falls.", "Backup Star", "League of Almost Heroes"),
  ("Pasó diez temporadas en el banquillo de la liga de héroes. El día que entró, entró volando: azul, brillando, con tela a la espalda.", "Su símbolo es eso a lo que pides un deseo cuando cae.", "Estrella Suplente", "Liga de los Casi Héroes"))
C("escudo_vovo", 2, 1, "heroi", "heroi3 cavaleiro1", "verde amarelo branco", "e=escudo | e=sinal,armadura | onde=pes;e=bota",
  ("Minha avó lia pra mim a história de alguém que nunca atacava primeiro: só parava o golpe e perguntava se estava tudo bem.", "O que essa pessoa carrega na mão defende, não fere. E ela gosta de verde-folha.", "Guardião Sossego", "O Herói que Não Bate"),
  ("My grandma read me the story of someone who never struck first: they just stopped the blow and asked if everyone was okay.", "What they carry in hand protects, it doesn't hurt. And they love leaf green.", "Guardian Calm", "The Hero Who Won't Punch"),
  ("Mi abuela me leía la historia de alguien que nunca atacaba primero: solo paraba el golpe y preguntaba si todo iba bien.", "Lo que lleva en la mano defiende, no hiere. Y le gusta el verde hoja.", "Guardián Sosiego", "El Héroe que No Pega"),
  alt=[("cavaleiro3 medieval2", "verde branco cinza", "e=escudo | e=armadura | onde=pes;tema=cavaleiro")])
C("labareda", 2, 1, "luta", "luta3 heroi2", "vermelho laranja roxo", "onde=cabelo;e=arrepiado;cor=vermelho,laranja,roxo | tema=luta;onde=tronco | e=munhequeira,luvas,testeira",
  ("O cabelo dele acende quando ele passa vergonha. E ele passou a temporada inteira passando vergonha.", "Luta bem, tropeça melhor ainda. E o cabelo sempre apontando pro céu.", "Kazan Brasa", "Punho Encabulado"),
  ("His hair lights up when he's embarrassed. And he spent the whole season embarrassed.", "Fights well, trips even better. And the hair always points at the sky.", "Kazan Ember", "Bashful Fist"),
  ("Su pelo se enciende cuando pasa vergüenza. Y pasó la temporada entera pasando vergüenza.", "Pelea bien, tropieza mejor. Y el pelo siempre apuntando al cielo.", "Kazan Brasa", "Puño Vergonzoso"))
C("heroina_mascarada", 2, 1, "misterio", "ladrao3 heroi1 elegante2 misterio1", "preto branco vermelho", "e=mascara | e=capa,terno | e=luvas,chapeu",
  ("De dia conserta relógio. De noite devolve joia roubada e deixa um cartão com perfume. Ninguém nunca viu o rosto inteiro.", "Anda de gala pra invadir telhado. Classe acima de tudo.", "Madame Devolução", "A Ladra ao Contrário"),
  ("By day she fixes watches. By night she returns stolen jewels and leaves a scented card. No one has ever seen her whole face.", "Dresses formal to climb rooftops. Class above all.", "Madame Return", "The Backwards Thief"),
  ("De día arregla relojes. De noche devuelve joyas robadas y deja una tarjeta perfumada. Nadie le ha visto la cara entera.", "Va de gala para subir tejados. Clase ante todo.", "Madame Devolución", "La Ladrona al Revés"),
  alt=[("misterio3 vilao1 gotico1 festa1", "preto roxo vermelho", "e=mascara | e=capa | e=chapeu,longa")])

# ------------------------------------------------------------------ ninja e samurai
C("correio_telhado", 1, 0, "ninja", "ninja3 luta1", "verde azul amarelo", "e=placa | tema=ninja;onde=tronco | tema=ninja;onde=pernas,pes",
  ("Leva carta, sopa e recado de amor sem pisar no chão uma única vez. Na vila, todo mundo deixa a janela aberta pra ela.", "Na testa vai a plaquinha de metal de quem trabalha no correio.", "Tomi Pé-de-Pipa", "Correio dos Telhados"),
  ("She delivers letters, soup and love notes without touching the ground once. Everyone in the village leaves a window open for her.", "On the forehead goes the little metal plate of the postal crew.", "Tomi Kitefoot", "Rooftop Mail"),
  ("Lleva cartas, sopa y recados de amor sin pisar el suelo ni una vez. En la villa todos le dejan la ventana abierta.", "En la frente va la plaquita de metal de quien trabaja en el correo.", "Tomi Pie de Cometa", "Correo de los Tejados"),
  alt=[("aventura3 ninja2 rua1", "verde marrom azul", "e=placa | e=mochila,bolsa | onde=pes;e=tenis,bota")],
  dica_alt=("Quando acaba o turno ela corre por esporte. A correspondência vai nas costas.", "She runs for fun after work. The mail rides on her back.", "Fuera de turno corre por gusto. Lleva el correo a la espalda."))
C("sombra_telhado", 1, 0, "ninja", "ninja3 misterio2", "preto vermelho", "onde=rosto;e=mascara | e=cachecol | onde=tronco;cor=preto,azul",
  ("Você só percebe que ela passou porque o pano vermelho ainda está balançando no ar.", "Do nariz pra baixo, ninguém sabe como é.", "Shade", "Silêncio nos Telhados"),
  ("You only notice she went by because the red cloth is still waving in the air.", "From the nose down, nobody knows what she looks like.", "Shade", "Silence on the Rooftops"),
  ("Solo notas que pasó porque la tela roja sigue ondeando en el aire.", "De la nariz para abajo, nadie sabe cómo es.", "Shade", "Silencio en los Tejados"), foge="chamativo fofo")
C("lamina_dupla", 2, 1, "ninja", "ninja2 samurai2 luta2", "preto verde vermelho", "e=espada;onde=costas,maos | e=quimono,ninja | e=testeira,mascara,venda",
  ("Perdeu uma espada e ficou com duas. Explica isso melhor do que eu, mas as duas vão cruzadas nas costas.", "Treinou com mestre de quimono e com ladrão de telhado. Aprendeu com os dois.", "Duas-Luas", "O Caminho das Lâminas Gêmeas"),
  ("Lost one sword and ended up with two. They explain it better than I do, but both go crossed on the back.", "Trained with a kimono master and with a rooftop thief. Learned from both.", "Twin Moons", "Way of the Twin Blades"),
  ("Perdió una espada y acabó con dos. Lo explica mejor que yo, pero las dos van cruzadas a la espalda.", "Entrenó con un maestro de kimono y con un ladrón de tejados. Aprendió de ambos.", "Dos Lunas", "El Camino de las Hojas Gemelas"))
C("errante_cha", 1, 0, "samurai", "samurai3 oriental2", "azul branco marrom", "e=quimono | e=tamanco,sandalia | e=espada,coque,rabo",
  ("Anda de vila em vila, resolve briga com uma frase e aceita pagamento em chá.", "Faz toc, toc, toc quando caminha: é o calçado de madeira.", "Andarilho Genmai", "Três Xícaras e uma Espada"),
  ("Walks from village to village, settles fights with one sentence and takes payment in tea.", "Goes clack, clack, clack when walking: wooden footwear.", "Genmai the Wanderer", "Three Cups and a Sword"),
  ("Va de aldea en aldea, resuelve peleas con una frase y cobra en té.", "Hace toc, toc, toc al caminar: es el calzado de madera.", "Genmai el Errante", "Tres Tazas y una Espada"))
C("cacador_mare", 2, 2, "samurai", "samurai3 luta2 oriental1", "azul verde branco preto", "e=quimono;e=casaco | e=larga | e=espada | onde=rosto,cabeca",
  ("Vende guarda-chuva de dia. De noite, onde ela pisa chove, e só em cima de quem merece. O casaco tem a beira do mar desenhada.", "Calça larga de pregas, lâmina pronta e alguma coisa no rosto ou na testa.", "Nagi do Aguaceiro", "A Ronda da Neblina"),
  ("She sells umbrellas by day. At night it rains wherever she steps, and only on those who deserve it. Her coat has the seashore drawn on it.", "Wide pleated trousers, blade ready and something on the face or forehead.", "Nagi Downpour", "The Mist Patrol"),
  ("De día vende paraguas. De noche llueve donde ella pisa, y solo sobre quien se lo merece. Su abrigo lleva la orilla del mar dibujada.", "Pantalón ancho plisado, hoja lista y algo en la cara o la frente.", "Nagi del Aguacero", "La Ronda de la Niebla"), sil="longa solta")
C("raposa_festival", 2, 1, "misterio", "oriental3 animal2 misterio1 natureza1", "branco vermelho", "e=mascara,lobo,gato | e=quimono | e=sandalia,tamanco,leque,lanterna",
  ("No festival da montanha, ela te dá um doce, ri, e quando você olha de novo só tem pegada de bicho na neve.", "Ela esconde o focinho. Às vezes põe de lado, na cabeça.", "Dona Kiku do Morro", "A Raposa Que Devia Doce"),
  ("At the mountain festival she hands you a sweet, laughs, and when you look again there are only paw prints in the snow.", "She hides her snout. Sometimes wears it on the side of the head.", "Lady Kiku of the Hill", "The Fox Who Owed Candy"),
  ("En el festival de la montaña te da un dulce, se ríe, y cuando vuelves a mirar solo hay huellas de animal en la nieve.", "Esconde el hocico. A veces lo lleva de lado en la cabeza.", "Doña Kiku del Cerro", "La Zorra que Debía Dulces"))
C("dojo_falido", 1, 0, "luta", "luta3 oriental1", "branco preto vermelho laranja", "e=treino,quimono | e=testeira,munhequeira | onde=pes",
  ("O dojo tem só um aluno, o telhado pinga e o mestre dorme. Mesmo assim ele treina até o sol cair.", "Faixa na cintura, faixa na testa. Suor incluso.", "Taro do Dojo Torto", "Último Aluno"),
  ("The dojo has just one student, the roof leaks and the master naps. Still, he trains until sundown.", "Belt on the waist, band on the forehead. Sweat included.", "Taro of the Crooked Dojo", "Last Student"),
  ("El dojo tiene un solo alumno, gotea el techo y el maestro duerme. Aun así entrena hasta que cae el sol.", "Cinta en la cintura, cinta en la frente. Sudor incluido.", "Taro del Dojo Torcido", "Último Alumno"))

# ------------------------------------------------------------------ magia
C("bruxa_estagiaria", 1, 0, "magia", "bruxaria3 magia2", "roxo preto", "e=pontudo | e=tunica,vestido | e=livro,cajado,varinha,frascos",
  ("Ela ainda lê a receita do feitiço em voz alta. O caldeirão já pediu demissão duas vezes.", "O chapéu chega nos lugares antes dela.", "Morgana Rascunho", "Estágio na Torre Torta"),
  ("She still reads the spell recipe out loud. The cauldron has already quit twice.", "Her hat arrives at places before she does.", "Morgana Draft", "Internship at Crooked Tower"),
  ("Todavía lee la receta del hechizo en voz alta. El caldero ya renunció dos veces.", "Su sombrero llega a los sitios antes que ella.", "Morgana Borrador", "Prácticas en la Torre Torcida"))
C("guardia_lua", 1, 0, "magia", "magia3 escolar1 fofo2", "verde branco amarelo azul", "e=varinha | e=vestido,gola,saia,tunica | e=laco,rabo,tiara,flores",
  ("De manhã tem prova de matemática. De noite, ela conserta estrela que queimou, uma por uma, com uma escada muito comprida.", "Tem pó de estrela na manga e a ferramenta dela cabe na mão e brilha na ponta.", "Lumi Troca-Estrela", "Plantão do Céu"),
  ("In the morning she has a math test. At night she fixes burnt-out stars, one by one, with a very long ladder.", "There's stardust on her sleeve, and her tool fits in one hand and glows at the tip.", "Lumi Starchanger", "Sky Night Shift"),
  ("Por la mañana tiene examen de mates. De noche arregla estrellas fundidas, una por una, con una escalera larguísima.", "Lleva polvo de estrella en la manga y su herramienta cabe en la mano y brilla en la punta.", "Lumi Cambia-Estrellas", "Guardia del Cielo"),
  alt=[("magia3 heroi1 idol1", "rosa branco amarelo", "e=vestido | e=varinha | e=laco,tiara,marias")])
C("curandeiro_estrada", 1, 0, "magia", "curandeiro3 magia2", "branco vermelho amarelo", "e=tunica | e=cajado,frascos | cor=branco;onde=tronco",
  ("No grupo de aventura tem sempre um que fica atrás, de branco, gritando 'bebe água!'. Quero ser essa pessoa.", "Sem ela, o resto do time não passa da primeira caverna.", "Irmã Folga", "Cinco Aventureiros e um Burro"),
  ("In every adventuring party there's one who stays in the back, in white, yelling 'drink water!'. I want to be that one.", "Without them, the rest of the team wouldn't get past the first cave.", "Sister Dayoff", "Five Adventurers and a Donkey"),
  ("En todo grupo de aventura hay uno que va detrás, de blanco, gritando '¡bebe agua!'. Quiero ser esa persona.", "Sin ella, el resto del equipo no pasa de la primera cueva.", "Hermana Descanso", "Cinco Aventureros y un Burro"),
  alt=[("cientista3 curandeiro2 aventura1", "branco azul verde", "e=jaleco;cor=branco | e=frascos | e=oculos,livro")],
  dica_alt=("Na versão de laboratório, ela anota a receita e leva os remédios consigo.", "In the lab version she writes down recipes and carries remedies.", "En la versión de laboratorio anota recetas y lleva los remedios encima."), foge="sombrio vilao")
C("mago_gelo", 2, 1, "magia", "magia3 bruxaria1", "azul branco cinza", "e=cajado,varinha;cor=branco,azul,marrom | e=longa | onde=cabelo;e=longo",
  ("Espirrou e congelou o lago. Desde então anda com o guarda-chuva da calma: frio, comprido, sem um fio de cor quente.", "Se encostar no cajado, vai sentir o inverno.", "Boreu, o Resfriado", "Crônicas do Espirro Glacial"),
  ("Sneezed and froze the lake. Since then, calm as can be: cold, flowing, not a thread of warm color.", "Touch the staff and you'll feel winter.", "Boreus the Sniffly", "Chronicles of the Glacial Sneeze"),
  ("Estornudó y congeló el lago. Desde entonces va con toda la calma: frío, largo, ni un hilo de color cálido.", "Si tocas el báculo, sentirás el invierno.", "Bóreo el Resfriado", "Crónicas del Estornudo Glacial"), evita="vermelho laranja amarelo", sil="longa")
C("fada_horta", 2, 1, "natureza", "fada3 natureza2 magia1", "verde rosa", "e=asas | e=flores | e=sandalia,laco,varinha",
  ("Ela cuida da couve da vizinha de madrugada. Se a folha brilhar, é porque ela passou.", "Tem o tamanho de uma colher, voa torto e cheira a flor.", "Salsinha", "O Jardim às Três da Manhã"),
  ("She tends the neighbor's kale before dawn. If a leaf glows, she's been there.", "She's the size of a spoon, flies crooked and smells of flowers.", "Parsley", "The Garden at 3 A.M."),
  ("Cuida la col de la vecina de madrugada. Si la hoja brilla, es que pasó por ahí.", "Es del tamaño de una cuchara, vuela torcido y huele a flores.", "Perejilita", "El Jardín a las Tres de la Mañana"),
  alt=[("natureza3 animal2 fada2", "verde amarelo branco", "e=asas | e=flores | e=orelhas,antenas")],
  dica_alt=("De dia ela se disfarça de bichinho entre as pétalas.", "By day she hides among petals disguised as a critter.", "De día se disfraza de bichito entre pétalos."), foge="sombrio punk")
C("menina_dos_doces", 2, 1, "magia", "magia2 fofo3 idol1", "rosa branco azul", "e=laco | e=vestido,saia | e=varinha,coelho,orelhas",
  ("Ela combate o mau humor com açúcar. O golpe final se chama Confeito Infinito.", "Rosa até na sombra. E tem laço onde couber laço.", "Praliné Encantada", "Confeitaria Mágica 7"),
  ("She fights bad moods with sugar. Her final move is called Infinite Sprinkles.", "Pink even in the shade. And bows wherever a bow fits.", "Enchanted Praline", "Magic Bakery 7"),
  ("Combate el mal humor con azúcar. Su golpe final se llama Confite Infinito.", "Rosa hasta en la sombra. Y lazos donde quepa un lazo.", "Praliné Encantada", "Confitería Mágica 7"), evita="preto")
C("oraculo", 3, 2, "magia", "magia2 misterio2 realeza2 angelical1", "branco amarelo azul", "e=longa | e=tiara,aureola,coroa | e=cajado,livro,lanterna | e=joia",
  ("Ela responde antes de você perguntar. Veste o que as nuvens vestem e fala como quem já viu o final.", "Metal na testa, pano até o chão e uma luz na mão.", "Dona Vírgula, a Oráculo", "O Livro que Sabia o Fim"),
  ("She answers before you ask. Dresses the way clouds do and speaks like someone who has seen the ending.", "Metal on the brow, cloth to the floor and a light in hand.", "Lady Comma, the Oracle", "The Book That Knew the End"),
  ("Responde antes de que preguntes. Viste lo que visten las nubes y habla como quien ya vio el final.", "Metal en la frente, tela hasta el suelo y una luz en la mano.", "Doña Coma, la Oráculo", "El Libro que Sabía el Final"), sil="longa")

# ------------------------------------------------------------------ medieval e aventura
C("cavaleiro_papelao", 1, 0, "medieval", "cavaleiro3 medieval2", "cinza amarelo azul branco", "e=armadura | e=elmo,escudo,espada | onde=pes;e=bota",
  ("A armadura fazia um barulhão, mas era de caixa de geladeira. O dragão riu tanto que desistiu.", "Brilha de longe. De perto, dá pra ler 'este lado para cima'.", "Sir Papelão", "A Távola de Isopor"),
  ("The armor made quite a racket, but it was a fridge box. The dragon laughed so hard it gave up.", "Shines from afar. Up close you can read 'this side up'.", "Sir Cardboard", "The Styrofoam Table"),
  ("La armadura hacía un ruidazo, pero era una caja de nevera. El dragón se rio tanto que se rindió.", "Brilla de lejos. De cerca se lee 'este lado hacia arriba'.", "Sir Cartón", "La Mesa de Poliestireno"))
C("campea_dourada", 2, 2, "medieval", "cavaleiro3 angelical2 heroi1", "amarelo branco azul", "e=armadura;cor=amarelo,branco,cinza | e=asas,capa | onde=cabeca;e=elmo,coroa,tiara | e=espada,escudo",
  ("Ela desceu do céu no último capítulo, toda de ouro, e a batalha parou só pra olhar.", "O que ela tem na cabeça, ou nas costas, também serviria a um pássaro.", "Aurélia Alvorada", "A Última Trombeta"),
  ("She came down from the sky in the last chapter, all in gold, and the battle stopped just to look.", "What she wears on her head, or back, would also suit a bird.", "Aurelia Daybreak", "The Last Trumpet"),
  ("Bajó del cielo en el último capítulo, toda de oro, y la batalla se detuvo solo para mirar.", "Lo que lleva en la cabeza, o en la espalda, también le quedaría a un pájaro.", "Aurelia Alborada", "La Última Trompeta"))
C("rei_sem_trono", 2, 1, "medieval", "realeza3 medieval2", "vermelho amarelo roxo", "e=coroa | e=capa,longa | e=joia,espada,luvas",
  ("Vendeu o castelo pra pagar a festa da princesa. Guardou só o que cabia na cabeça e o que arrasta no chão.", "Ele ainda espera que todo mundo se curve na padaria.", "Dom Falido II", "O Rei do Aluguel"),
  ("Sold the castle to pay for the princess's party. Kept only what fits on the head and what drags on the floor.", "He still expects everyone to bow at the bakery.", "Lord Broke II", "The King of Rent"),
  ("Vendió el castillo para pagar la fiesta de la princesa. Se quedó solo con lo que cabe en la cabeza y lo que arrastra por el suelo.", "Todavía espera que todos se inclinen en la panadería.", "Don Quebrado II", "El Rey del Alquiler"),
  alt=[("sombrio3 realeza2 vilao2", "preto roxo vermelho", "e=coroa | e=capa,longa | e=mascara,venda,tapaolho")],
  dica_alt=("Depois da falência, passou a esconder o rosto dos credores.", "After going broke he hid his face from creditors.", "Al arruinarse empezó a ocultar la cara de los acreedores."), sil="longa")
C("princesa_fugitiva", 2, 1, "medieval", "realeza2 aventura2 fada1", "azul rosa amarelo branco", "e=vestido | e=bota;onde=pes | e=tiara,coroa,tranca,espada",
  ("Ela fugiu do próprio baile pela janela. De vestido, sim. De sapatinho, não: dá pra correr?", "Da barra pra cima é palácio; da barra pra baixo é estrada.", "Isolda Janela", "Adeus, Valsa"),
  ("She escaped her own ball through the window. In a gown, yes. In dainty shoes, no: how would she run?", "From the hem up it's palace; from the hem down it's road.", "Isolde Window", "Farewell, Waltz"),
  ("Se escapó de su propio baile por la ventana. De vestido, sí. De zapatito, no: ¿cómo iba a correr?", "Del dobladillo para arriba es palacio; para abajo es camino.", "Isolda Ventana", "Adiós, Vals"))
C("arqueira_bosque", 2, 1, "aventura", "cacador3 natureza2 aventura2", "verde marrom", "e=aljava | e=tranca,capuz,rabo | tema=cacador,aventura;onde=tronco | onde=pes;e=bota",
  ("Nunca errou uma flecha. Errou o caminho de casa, isso sim, faz uns doze anos.", "Veste as cores do mato pra o mato não reparar.", "Folha-de-Louro", "Doze Anos de Bosque"),
  ("Never missed an arrow. Missed the way home, though, about twelve years ago.", "Dresses in forest colors so the forest won't notice.", "Bayleaf", "Twelve Years of Forest"),
  ("Nunca falló una flecha. Falló el camino a casa, eso sí, hace unos doce años.", "Viste los colores del monte para que el monte no se entere.", "Hoja de Laurel", "Doce Años de Bosque"), evita="rosa roxo")
C("explorador_mapa", 1, 0, "aventura", "aventura3", "marrom bege verde", "e=mochila,cinto,bolsa | onde=pes;e=bota | e=chapeu,bandana,bone,testeira",
  ("Ele leu o mapa de cabeça pra baixo e descobriu uma cidade perdida. Chamam isso de talento.", "Tudo nele tem bolso. Até os bolsos.", "Doutor Norte-Sul", "O Mapa Virado"),
  ("He read the map upside down and discovered a lost city. They call it talent.", "Everything on him has pockets. Even the pockets.", "Doctor North-South", "The Upside-Down Map"),
  ("Leyó el mapa al revés y descubrió una ciudad perdida. A eso lo llaman talento.", "Todo en él tiene bolsillos. Hasta los bolsillos.", "Doctor Norte-Sur", "El Mapa al Revés"),
  alt=[("steampunk3 mecanico2 aventura2", "marrom amarelo cinza", "e=oculos | e=ferramenta,cinto | e=bolsos")],
  dica_alt=("Na cidade perdida ele conserta relógios. Guarda as molas na calça.", "He repairs clocks in the lost city. Springs go in his pockets.", "Arregla relojes en la ciudad perdida. Guarda los resortes en los bolsillos."))
C("barbara_cafe", 3, 1, "medieval", "barbaro3 luta2 medieval1", "marrom vermelho bege", "e=chifres,elmo | e=saiote,couro | e=pintura,espada | e=colar,tranca",
  ("Ela derruba porta com grito. Só não fala nada antes do café: aí é melhor ninguém falar também.", "Couro, osso e uma coisa na cabeça que nenhum boi devolve.", "Helga Antes-das-Dez", "A Horda Matinal"),
  ("She knocks down doors with a shout. Just don't speak before her coffee: better nobody does.", "Leather, bone and something on her head no ox wants back.", "Helga Before-Ten", "The Morning Horde"),
  ("Derriba puertas de un grito. Pero antes del café no habla: mejor que nadie hable.", "Cuero, hueso y algo en la cabeza que ningún buey reclama.", "Helga Antes-de-las-Diez", "La Horda Matutina"), foge="fofo idol")
C("cacadora_monstros", 3, 2, "aventura", "cacador3 sombrio2 aventura1", "preto marrom verde", "e=espada | e=longa,couro | e=venda,tapaolho,colar,frascos | onde=cabelo;e=tranca,rabo,longo",
  ("Ela não caça monstro: ela cobra o aluguel atrasado deles. Leva uma lâmina maior que a paciência e um recibo em três vias.", "Casaco pesado, cabelo comprido e uma coisa pendurada que tilinta quando o dragão mente.", "Vesna Cobradora", "Inquilinos do Abismo"),
  ("She doesn't hunt monsters: she collects their overdue rent. Carries a blade bigger than her patience and a receipt in triplicate.", "Heavy coat, long hair and something hanging that jingles when the dragon lies.", "Vesna the Collector", "Tenants of the Abyss"),
  ("No caza monstruos: les cobra el alquiler atrasado. Lleva una hoja más grande que su paciencia y un recibo por triplicado.", "Abrigo pesado, pelo largo y algo colgado que tintinea cuando el dragón miente.", "Vesna Cobradora", "Inquilinos del Abismo"), foge="fofo")

# ------------------------------------------------------------------ pirata
C("capita_sem_mar", 1, 0, "pirata", "pirata3 aventura1", "vermelho preto marrom", "e=bandana,pena | e=tapaolho,faixa | onde=pes;e=bota",
  ("O navio dela encalhou numa praça e ela nunca contou pra tripulação. Continua dando ordem pro vento.", "Se um olho descansa, o outro procura tesouro.", "Capitã Seca", "Mar de Cimento"),
  ("Her ship ran aground in a town square and she never told the crew. She still gives orders to the wind.", "While one eye rests, the other looks for treasure.", "Captain Dryland", "Sea of Concrete"),
  ("Su barco encalló en una plaza y nunca se lo contó a la tripulación. Sigue dando órdenes al viento.", "Mientras un ojo descansa, el otro busca tesoro.", "Capitana Seca", "Mar de Cemento"),
  alt=[("capitao3 militar2 pirata2", "azul branco vermelho", "e=quepe | e=tapaolho | onde=tronco;e=uniforme,casaco")],
  dica_alt=("Em dia de parada ela se veste de almirante. O olho ainda descansa.", "On parade day she dresses as an admiral. One eye still rests.", "En el desfile viste de almirante. Un ojo sigue descansando."))
C("almirante_maldito", 3, 2, "pirata", "pirata3 capitao2 sombrio1", "preto vermelho amarelo", "e=casaco;e=longa | e=pena,chapeu | e=espada,medalhao | onde=pes;e=fivela,bota",
  ("Ele afundou com o navio e subiu com o navio. Os botões dourados ainda pingam.", "Casaco comprido de gola alta. O chapéu tem três pontas, uma pra cada naufrágio.", "Almirante Maré Morta", "O Navio que Voltou"),
  ("He went down with the ship and came back up with the ship. The golden buttons still drip.", "Long high-collared coat. The hat has three points, one for each shipwreck.", "Admiral Deadtide", "The Ship That Came Back"),
  ("Se hundió con el barco y subió con el barco. Los botones dorados todavía gotean.", "Casaca larga de cuello alto. El sombrero tiene tres puntas, una por naufragio.", "Almirante Marea Muerta", "El Barco que Volvió"), sil="longa")
C("sereia_folga", 2, 1, "natureza", "praia1 natureza3 fada2 magia1", "verde azul rosa", "onde=cabelo;e=ondulado | e=longa,flores,vestido | e=colar,joia,pulseira,flores",
  ("Trocou a cauda por duas pernas só no feriado. Anda estranho, mas o cabelo continua se mexendo como se tivesse água.", "As cores dela são as do fundo do mar em dia claro.", "Coralina em Terra", "Feriado de Sereia"),
  ("She traded her tail for two legs just for the holiday. Walks funny, but her hair still moves as if underwater.", "Her colors are those of the seabed on a bright day.", "Coraline Ashore", "Mermaid Holiday"),
  ("Cambió la cola por dos piernas solo en el puente. Camina raro, pero el pelo se sigue moviendo como bajo el agua.", "Sus colores son los del fondo del mar en día claro.", "Coralina en Tierra", "Puente de Sirena"), evita="preto")

# ------------------------------------------------------------------ espaço, robô, cyber
C("piloto_gigante", 2, 1, "espaco", "mecha3 espacial2", "branco vermelho azul", "e=macacao | e=antenas,visor | onde=pes;tema=mecha,espacial",
  ("Ele tem medo de altura e dirige um robô de quarenta metros. A terapeuta dele pediu demissão.", "Roupa colada com painéis, e algo na cabeça que fala com a máquina.", "Téo Cabine", "Colosso 9"),
  ("He's afraid of heights and drives a forty-meter robot. His therapist quit.", "A tight paneled suit, and something on the head that talks to the machine.", "Theo Cockpit", "Colossus 9"),
  ("Le teme a las alturas y conduce un robot de cuarenta metros. Su terapeuta renunció.", "Traje ceñido con paneles y algo en la cabeza que habla con la máquina.", "Teo Cabina", "Coloso 9"))
C("robo_sentimental", 3, 2, "espaco", "robo3 mecha2 espacial1", "branco azul cinza amarelo", "e=ombreiras | e=antenas | e=luvas;tema=robo,mecha | e=asas,metal",
  ("Foi feito pra guerra e aprendeu a fazer pão. Os ombros são de tanque, o coração é de padaria.", "Ele é a própria máquina: placas, antenas, tudo que range.", "Unidade Broa", "O Robô que Sovava"),
  ("It was built for war and learned to bake bread. Tank shoulders, bakery heart.", "It IS the machine: plates, antennas, everything that creaks.", "Unit Sourdough", "The Robot Who Kneaded"),
  ("Lo hicieron para la guerra y aprendió a hacer pan. Hombros de tanque, corazón de panadería.", "Él es la máquina: placas, antenas, todo lo que cruje.", "Unidad Hogaza", "El Robot que Amasaba"), sil="volumosa")
C("entregador_orbita", 2, 1, "espaco", "espacial3 aventura1 tecnologia1", "branco laranja vermelho azul", "e=mochila | onde=pes;tema=espacial,cyber | e=visor,quepe,antenas",
  ("Entrega pizza entre luas. Se passar de trinta minutos-luz, é de graça.", "Nas costas não vai bolsa térmica: vai o motor.", "Cometa Express", "Trinta Minutos-Luz"),
  ("Delivers pizza between moons. Over thirty light-minutes, it's free.", "It isn't a thermal bag on the back: it's the engine.", "Comet Express", "Thirty Light-Minutes"),
  ("Reparte pizza entre lunas. Si pasa de treinta minutos-luz, es gratis.", "En la espalda no va bolsa térmica: va el motor.", "Cometa Express", "Treinta Minutos-Luz"),
  alt=[("cyber3 rua2 tecnologia2", "preto azul roxo", "e=mochila | onde=pernas;e=tecnologia | e=visor,fones")],
  dica_alt=("No turno da noite a calça acende. É pra não bater nos satélites.", "On night shifts his pants light up to warn satellites.", "En el turno de noche le brillan los pantalones para avisar a los satélites."))
C("hacker_neon", 2, 1, "cyber", "cyber3 tecnologia1 rua1", "preto azul", "e=visor,mascara | tema=cyber;onde=pernas,pes | e=reto,tranca,moicano",
  ("Ela invadiu a prefeitura pra consertar o semáforo. A cidade chove luz e ela usa a luz como casaco.", "Tudo escuro, e riscos que acendem.", "N3bula", "Semáforo Fantasma"),
  ("She hacked city hall to fix the traffic light. The city rains light and she wears it like a coat.", "All dark, with lines that glow.", "N3bula", "Ghost Traffic Light"),
  ("Hackeó el ayuntamiento para arreglar el semáforo. La ciudad llueve luz y ella se la pone de abrigo.", "Todo oscuro, y rayas que se encienden.", "N3bula", "Semáforo Fantasma"),
  alt=[("gamer3 cyber2 jovem1", "azul roxo preto", "e=fones | e=controle | e=tecnologia;onde=pes,pernas")],
  dica_alt=("No fliperama ninguém sabe quem ela é. Só reconhecem o brilho quando joga.", "At the arcade only the glow gives her away when she plays.", "En el salón recreativo solo la delata el brillo cuando juega."), evita="rosa marrom")
C("guerreira_sucata", 3, 1, "cyber", "sobrevivente3 punk2 aventura1", "preto marrom laranja cinza", "e=tachas,rasgada | e=mascara,pintura | e=coturno,bota | e=ferramenta,mochila,moicano",
  ("O mundo acabou numa terça. Na quarta ela já tinha moto, apelido e uma regra: água não se empresta.", "Poeira, tacha e uma coisa pra respirar.", "Ferrugem", "Depois de Terça"),
  ("The world ended on a Tuesday. By Wednesday she had a bike, a nickname and one rule: water isn't lent.", "Dust, studs and something to breathe through.", "Rust", "After Tuesday"),
  ("El mundo se acabó un martes. El miércoles ya tenía moto, apodo y una regla: el agua no se presta.", "Polvo, tachuelas y algo para respirar.", "Óxido", "Después del Martes"), foge="fofo realeza")
C("patrulheiro_luz", 2, 1, "espaco", "espacial3 samurai1 heroi1", "branco marrom azul amarelo", "e=tecnologia;onde=maos,tronco | e=quimono,longa,capa,tunica | onde=pes;e=bota",
  ("Ele acende farol em planeta escuro. Três anos de viagem, duas pilhas e uma carta da mãe no bolso.", "Manto de viagem, bota de poeira e uma luz comprida pra segurar.", "Faroleiro Lúmen", "Faróis do Fim do Céu"),
  ("He lights lighthouses on dark planets. Three years of travel, two batteries and a letter from Mom in his pocket.", "Travel cloak, dusty boots and a long light to hold.", "Keeper Lumen", "Lighthouses at Sky's End"),
  ("Enciende faros en planetas oscuros. Tres años de viaje, dos pilas y una carta de su madre en el bolsillo.", "Manto de viaje, botas de polvo y una luz larga que sostener.", "Farero Lumen", "Faros del Fin del Cielo"))

# ------------------------------------------------------------------ escola, treinador, gamer, cotidiano
C("treinador_bichos", 1, 0, "aventura", "treinador3 aventura2 jovem1", "verde azul branco laranja", "e=bone | e=mochila,bolsa | onde=pes;e=tenis",
  ("Saiu de casa pra fazer amizade com nuvem em formato de bicho. Já tem dezessete no caderno, e uma delas chove de propósito.", "Nas costas vai o lanche e o caderno; na cabeça, uma aba pra olhar o céu sem apertar o olho.", "Beto Nuvem", "Clube do Céu Aberto"),
  ("He left home to befriend clouds shaped like animals. He has seventeen in his notebook, and one of them rains on purpose.", "Lunch and notebook go on the back; on the head, a brim to watch the sky without squinting.", "Cloudy Bob", "Open Sky Club"),
  ("Salió de casa para hacerse amigo de nubes con forma de animal. Ya tiene diecisiete en el cuaderno, y una llueve a propósito.", "En la espalda van la merienda y el cuaderno; en la cabeza, una visera para mirar el cielo sin entrecerrar los ojos.", "Beto Nube", "Club del Cielo Abierto"))
C("presidente_gremio", 1, 0, "escola", "escolar3", "azul branco vermelho", "e=uniforme,gola,gravata | e=livro,oculos | onde=pes",
  ("Ela manda na escola toda, inclusive no diretor. A prancheta é a arma dela.", "Uniforme passado, nem um fio fora do lugar.", "Presidenta Himari", "Conselho Estudantil Supremo"),
  ("She runs the whole school, principal included. Her clipboard is her weapon.", "Pressed uniform, not a hair out of place.", "President Himari", "Supreme Student Council"),
  ("Manda en toda la escuela, director incluido. Su carpeta es su arma.", "Uniforme planchado, ni un pelo fuera de sitio.", "Presidenta Himari", "Consejo Estudiantil Supremo"), foge="punk pirata")
C("jogador_zero", 1, 0, "gamer", "gamer3 jovem1", "preto laranja azul", "e=fones | e=controle,sinal | onde=tronco;tema=gamer",
  ("Ele ficou preso dentro do jogo e pediu pra ficar mais uma fase. Faz três anos.", "Dá pra ouvir o que ele ouve: está bem nos ouvidos dele.", "Jogador Zero", "Só Mais Uma Fase"),
  ("He got trapped inside the game and asked for one more level. That was three years ago.", "You can hear what he hears: it's right on his ears.", "Player Zero", "Just One More Level"),
  ("Se quedó atrapado en el juego y pidió una fase más. De eso hace tres años.", "Se oye lo que él oye: lo lleva en las orejas.", "Jugador Cero", "Solo una Fase Más"))
C("gato_telhado", 1, 0, "animal", "animal3 misterio2 ninja1 fofo1 rua1", "preto branco laranja", "e=gato | e=animal;onde=rosto | onde=pes",
  ("Ele derruba o copo olhando nos seus olhos. Depois deita no seu teclado. Sete vidas, nenhum arrependimento.", "Bigode, orelha em pé e cara de dono da casa.", "Senhor Almofada", "O Inquilino de Quatro Patas"),
  ("He knocks over your glass while looking you in the eye. Then lies on your keyboard. Nine lives, zero regrets.", "Whiskers, perked ears and the face of a landlord.", "Mister Cushion", "The Four-Legged Tenant"),
  ("Tira el vaso mirándote a los ojos. Luego se echa en tu teclado. Siete vidas, ningún arrepentimiento.", "Bigotes, orejas en punta y cara de dueño de casa.", "Señor Cojín", "El Inquilino de Cuatro Patas"))
C("cozinheira_guerra", 2, 1, "escola", "cozinha3 fofo1 luta1", "preto branco vermelho", "e=avental | e=laco,orelhas | onde=pes;e=sapato",
  ("No café dela, quem não diz 'por favor' sai pela janela. O pudim é maravilhoso.", "Babado, avental e um olhar que trava porta.", "Chefinha Rolo", "Café do Último Aviso"),
  ("At her café, whoever doesn't say 'please' leaves through the window. The pudding is wonderful.", "Frills, apron and a stare that locks doors.", "Little Boss Rollingpin", "Last Warning Café"),
  ("En su café, quien no dice 'por favor' sale por la ventana. El pudin es una maravilla.", "Volantes, delantal y una mirada que cierra puertas.", "Jefecita Rodillo", "Café del Último Aviso"))
C("mecanica_dragao", 3, 1, "steam", "mecanico3 steampunk2 aventura1", "marrom laranja azul vermelho", "e=ferramenta,cinto | e=macacao,corpete,couro | e=luvas,mascara,bandana,oculos",
  ("O dragão dela solta fumaça preta: é filtro. Ela troca o óleo e canta pra ele dormir.", "Graxa na bochecha e a maior chave que você já viu.", "Nina Rosca", "Oficina de Dragões"),
  ("Her dragon puffs black smoke: it's the filter. She changes its oil and sings it to sleep.", "Grease on the cheek and the biggest wrench you've ever seen.", "Nina Thread", "Dragon Garage"),
  ("Su dragón echa humo negro: es el filtro. Le cambia el aceite y le canta para dormir.", "Grasa en la mejilla y la llave más grande que hayas visto.", "Nina Rosca", "Taller de Dragones"),
  alt=[("cientista3 mecanico2 tecnologia2", "branco cinza azul", "e=jaleco | e=ferramenta | e=oculos,visor | e=luvas")],
  dica_alt=("Ela mede a fumaça de jaleco. A chave continua à mão.", "She tests smoke in a lab coat, wrench at the ready.", "Analiza el humo con bata y llave en mano."))

# ------------------------------------------------------------------ palco
C("idol_galactica", 2, 1, "palco", "idol3 musica2", "rosa branco amarelo azul", "e=microfone | e=brilho;onde=tronco,rosto | e=marias,laco,presilha,orelhas | e=saia,vestido",
  ("Cinquenta mil pessoas, uma nota só e ela tropeça na primeira música. Todo show. É o charme.", "Tem brilho no rosto e o refrão na mão.", "Pipoca Solar", "Turnê do Tropeço"),
  ("Fifty thousand people, a single note and she trips on the first song. Every show. It's her charm.", "Glitter on her face and the chorus in her hand.", "Solar Popcorn", "The Stumble Tour"),
  ("Cincuenta mil personas, una sola nota y tropieza en la primera canción. En cada concierto. Es su encanto.", "Brillo en la cara y el estribillo en la mano.", "Palomita Solar", "Gira del Tropezón"),
  alt=[("punk3 musica3 idol1", "roxo preto rosa", "e=microfone | e=brilho;onde=rosto | onde=tronco;e=couro,tachas | onde=pes;e=bota")],
  dica_alt=("No bis ela troca a saia por couro e pisa forte. O glitter fica.", "For the encore she swaps her skirt for leather and stomps. The glitter stays.", "Para el bis cambia la falda por cuero y pisa fuerte. La purpurina se queda."), foge="sombrio")
C("roqueiro_vampiro", 3, 2, "palco", "gotico3 musica2 sombrio2", "preto vermelho roxo", "e=capa,longa,jaqueta | onde=cabelo;e=longo | e=coturno | e=microfone,colar,joia",
  ("Só faz show depois que o sol se põe, e não é por causa da luz do palco. Detesta alho e playback.", "Preto sobre preto, com um fio de vermelho.", "Vlad Distorção", "Turnê Sem Espelhos"),
  ("Only plays after sunset, and it isn't because of the stage lights. Hates garlic and lip-sync.", "Black on black, with a thread of red.", "Vlad Distortion", "Tour Without Mirrors"),
  ("Solo toca después de la puesta de sol, y no es por las luces. Odia el ajo y el playback.", "Negro sobre negro, con un hilo de rojo.", "Vlad Distorsión", "Gira Sin Espejos"), foge="fofo praia")
C("comandante_estelar", 2, 1, "palco", "militar2 capitao3 espacial1", "branco azul amarelo", "e=uniforme;onde=tronco | e=quepe | e=bota,luvas",
  ("Ela comanda mil naves e perde o próprio crachá todo dia. Quando entra, todo mundo fica de pé.", "Dragona nos ombros e aba na testa.", "Comandante Órion Dias", "Frota Atrasada"),
  ("She commands a thousand ships and loses her own badge daily. When she walks in, everyone stands.", "Epaulettes on the shoulders and a brim on the brow.", "Commander Orion Days", "The Late Fleet"),
  ("Comanda mil naves y pierde su credencial todos los días. Cuando entra, todos se ponen de pie.", "Charreteras en los hombros y visera en la frente.", "Comandante Orión Días", "La Flota Retrasada"))
C("anjo_estagio", 2, 1, "palco", "angelical3 magia1", "branco amarelo azul", "e=asas | e=aureola | cor=branco;onde=tronco,pernas,pes",
  ("Primeiro dia lá em cima: derrubou uma nuvem e entregou o milagre no endereço errado.", "Dá pra achar no escuro: tem uma luz redonda em cima dele.", "Gabo, Aprendiz Celeste", "Milagre, Segunda Via"),
  ("First day up there: knocked over a cloud and delivered the miracle to the wrong address.", "Easy to find in the dark: there's a round light above him.", "Gabe, Heavenly Trainee", "Miracle, Second Copy"),
  ("Primer día allá arriba: tiró una nube y entregó el milagro en la dirección equivocada.", "Se le encuentra a oscuras: tiene una luz redonda encima.", "Gabo, Aprendiz Celeste", "Milagro, Segunda Copia"), evita="preto")

# ------------------------------------------------------------------ noite
C("lorde_dragao", 3, 2, "noite", "demonio3 vilao2 sombrio2", "preto vermelho roxo", "e=chifres | e=asas,capa | e=longa,ombreiras | e=joia,espada,luvas",
  ("O vilão mais educado da história: avisa por carta antes de destruir o reino.", "Da testa dele saem duas coisas, e das costas mais duas.", "Lorde Azrath", "Cordialmente, o Caos"),
  ("The most polite villain in history: sends a letter before destroying the kingdom.", "Two things grow from his forehead, and two more from his back.", "Lord Azrath", "Sincerely, Chaos"),
  ("El villano más educado de la historia: avisa por carta antes de destruir el reino.", "De la frente le salen dos cosas, y de la espalda otras dos.", "Lord Azrath", "Cordialmente, el Caos"), foge="fofo")
C("boneca_relogio", 3, 2, "noite", "gotico3 fofo1 romantico1", "preto vermelho roxo branco", "e=volumosa;onde=tronco | e=franja,marias | e=sombrinha,laco | onde=pes;tema=gotico,escolar",
  ("Alguém deu corda nela em 1890 e esqueceu. Ela serve chá às cinco pra cadeiras vazias.", "Babado escuro, franja reta e um passinho de caixinha de música.", "Ofélia de Corda", "A Casa das Cinco Horas"),
  ("Someone wound her up in 1890 and forgot. She serves tea at five to empty chairs.", "Dark frills, straight bangs and a music-box step.", "Wind-up Ophelia", "The Five O'Clock House"),
  ("Alguien le dio cuerda en 1890 y se olvidó. Sirve el té a las cinco a sillas vacías.", "Volantes oscuros, flequillo recto y pasito de caja de música.", "Ofelia de Cuerda", "La Casa de las Cinco"), sil="volumosa")
C("lobo_aniversario", 2, 1, "animal", "animal2 cacador2 natureza1 rua1", "cinza marrom preto", "e=lobo | e=couro,jaqueta,gibao | onde=pes;e=bota",
  ("Uma vez por mês ele some. Volta de manhã com folha no cabelo e fome de três churrascos.", "Ele escuta o carteiro a dois quarteirões. Repare por quê.", "Lúcio Lua Cheia", "Trinta Dias por Mês"),
  ("Once a month he disappears. Comes back at dawn with leaves in his hair and hungry enough for three barbecues.", "He hears the mailman two blocks away. Notice why.", "Lucius Fullmoon", "Thirty Days a Month"),
  ("Una vez al mes desaparece. Vuelve al amanecer con hojas en el pelo y hambre de tres asados.", "Oye al cartero a dos calles. Fíjate por qué.", "Lucio Luna Llena", "Treinta Días al Mes"))
C("feiticeira_pantano", 2, 1, "noite", "bruxaria3 sombrio1 natureza1", "verde preto roxo", "e=longa | e=frascos,cajado,lanterna,livro | e=pontudo,capuz,chifres",
  ("Vende poção no pântano. Fiado só pra sapo.", "Ela chacoalha quando anda: são os vidrinhos.", "Tia Brejo", "Mercadinho do Pântano"),
  ("Sells potions in the swamp. Credit only for frogs.", "She rattles when she walks: it's the little bottles.", "Auntie Bog", "Swamp Mini-Mart"),
  ("Vende pociones en el pantano. Fiado solo a los sapos.", "Tintinea al caminar: son los frasquitos.", "Tía Ciénaga", "Tiendita del Pantano"),
  alt=[("natureza3 curandeiro2 magia2", "verde branco marrom", "e=frascos | e=flores | e=tranca,solta")],
  dica_alt=("Pra colher ervas, ela prende flores no cabelo e leva as poções.", "She gathers herbs with flowers in her hair and potions in tow.", "Recoge hierbas con flores en el pelo y pociones a mano."), foge="idol")

# ------------------------------------------------------------------ mistério e vapor
C("detetive_bolo", 2, 1, "misterio", "detetive3 retro1", "marrom bege", "e=chapeu;tema=detetive | e=longa,colete | e=oculos,livro,bolsa",
  ("Ele resolve crime comendo bolo. A migalha no paletó sempre é a pista certa.", "Casaco de chuva, chapéu de aba e uma lente pra ver miudeza.", "Inspetor Migalha", "O Caso do Último Pedaço"),
  ("He solves crimes while eating cake. The crumb on his jacket is always the right clue.", "Raincoat, brimmed hat and a lens to see tiny things.", "Inspector Crumb", "The Case of the Last Slice"),
  ("Resuelve crímenes comiendo tarta. La miga en la chaqueta siempre es la pista buena.", "Gabardina, sombrero de ala y una lente para ver menudencias.", "Inspector Miga", "El Caso del Último Trozo"))
C("inventora_vapor", 3, 2, "steam", "steampunk3 cientista1 retro1", "marrom amarelo bege", "e=corpete,colete | e=oculos;onde=rosto | e=alto,boina | e=ferramenta,cinto,medalhao,fivela",
  ("A invenção dela faz café, toca valsa e explode. Nessa ordem, quase sempre.", "Latão, couro e um relógio que anda pra trás.", "Condessa Caldeira", "Valsa a Vapor"),
  ("Her invention brews coffee, plays a waltz and explodes. In that order, mostly.", "Brass, leather and a watch that runs backwards.", "Countess Boiler", "Steam Waltz"),
  ("Su invento hace café, toca un vals y explota. Casi siempre en ese orden.", "Latón, cuero y un reloj que anda hacia atrás.", "Condesa Caldera", "Vals a Vapor"),
  alt=[("mecanico3 steampunk3 aventura1", "marrom cinza laranja", "e=macacao | e=oculos | e=ferramenta | e=luvas,cinto")],
  dica_alt=("Depois da explosão, é hora do macacão e das ferramentas.", "After the explosion come the overalls and tools.", "Tras la explosión toca ponerse el mono y sacar las herramientas."))
C("apresentador_circo", 2, 1, "steam", "circo3 chamativo1 festa1", "vermelho amarelo preto", "e=alto | e=casaco,colete | e=gravata,luvas,laco",
  ("Respeitável público! Ele engoliu uma espada, duas moscas e a própria vergonha.", "Precisa de um chapéu onde caiba um coelho.", "Mestre Gargalhão", "O Circo que Não Ia Embora"),
  ("Ladies and gentlemen! He swallowed a sword, two flies and his own shame.", "Needs a hat big enough for a rabbit.", "Master Guffaw", "The Circus That Wouldn't Leave"),
  ("¡Respetable público! Se tragó una espada, dos moscas y la propia vergüenza.", "Necesita un sombrero donde quepa un conejo.", "Maestro Carcajada", "El Circo que No se Iba"))
C("cientista_ontem", 2, 1, "steam", "cientista3 tecnologia1", "branco azul verde", "e=jaleco | e=oculos | e=frascos,livro,cracha,arrepiado,gravata",
  ("Ela inventou a máquina do tempo ontem. Ou vai inventar. A agenda dela é um desastre.", "Jaleco com mancha de três séculos diferentes.", "Doutora Anteontem", "Cheguei Antes de Mim"),
  ("She invented the time machine yesterday. Or she will. Her calendar is a disaster.", "A lab coat with stains from three different centuries.", "Doctor Yesteryear", "I Got Here Before Me"),
  ("Inventó la máquina del tiempo ayer. O la inventará. Su agenda es un desastre.", "Bata con manchas de tres siglos distintos.", "Doctora Anteayer", "Llegué Antes que Yo"))

# ------------------------------------------------------------------ lendários (pra fã de verdade)
C("heroi_dois_mundos", 3, 3, "lendario", "heroi2 cavaleiro2 espacial2", "branco azul amarelo", "e=armadura,ombreiras | e=espada | e=capa,asas | onde=cabeca | onde=pes;tema=cavaleiro,espacial",
  ("É a capa da edição número um: metade castelo, metade nave. Esperei vinte anos pra pedir isto a alguém.", "Serve espada ou luz, elmo ou antena. Só não pode parecer pequeno.", "Áster, o Duplo", "Reino-Órbita nº 1"),
  ("It's the cover of issue number one: half castle, half spaceship. I waited twenty years to ask someone for this.", "Sword or light, helm or antenna, it all works. It just can't look small.", "Aster the Twofold", "Realm-Orbit No. 1"),
  ("Es la portada del número uno: mitad castillo, mitad nave. Esperé veinte años para pedírselo a alguien.", "Vale espada o luz, yelmo o antena. Lo único que no puede es parecer pequeño.", "Áster, el Doble", "Reino-Órbita n.º 1"),
  alt=[("cavaleiro3 angelical2 heroi1", "branco azul amarelo", "e=armadura | e=espada,escudo | e=capa,asas | onde=cabeca;e=elmo,coroa | onde=pes;e=bota"),
       ("mecha3 espacial2 heroi1", "branco azul amarelo", "e=ombreiras,macacao | e=espada | e=asas,mochila | e=antenas,visor | onde=pes;tema=mecha,espacial")])
C("rainha_duas_cartas", 3, 3, "lendario", "realeza3 misterio1 magia2 elegante1", "vermelho preto amarelo", "e=coroa | e=longa | e=leque,cajado,varinha | e=luvas,joia | e=capa",
  ("Só saiu em duas cartas no mundo. Numa ela sorri, na outra não. Quero a que não sorri.", "Coroa, cauda comprida e alguma coisa na mão que decide o destino.", "Rainha do Último Naipe", "Baralho de Vidro"),
  ("She was printed on only two cards in the world. In one she smiles, in the other she doesn't. I want the one who doesn't.", "Crown, long train and something in hand that decides fate.", "Queen of the Last Suit", "Glass Deck"),
  ("Solo salió en dos cartas en el mundo. En una sonríe, en la otra no. Quiero la que no sonríe.", "Corona, cola larga y algo en la mano que decide el destino.", "Reina del Último Palo", "Baraja de Cristal"), sil="longa")
C("espirito_cerejeira", 3, 3, "lendario", "oriental3 natureza2 fada1 elegante1", "rosa branco", "e=quimono | e=flores,palitos,joia;onde=cabeca | e=leque,sombrinha | e=larga,longa | e=sandalia,tamanco",
  ("Aparece uma semana por ano, quando a árvore decide. Quem a vê esquece o que ia dizer.", "Ela tem a cor das pétalas e o cuidado de quem pode voar com um sopro.", "Hanami", "Sete Dias de Pétala"),
  ("She appears one week a year, when the tree decides. Whoever sees her forgets what they were about to say.", "She has the color of petals and the care of someone a breath could carry away.", "Hanami", "Seven Days of Petals"),
  ("Aparece una semana al año, cuando el árbol decide. Quien la ve olvida lo que iba a decir.", "Tiene el color de los pétalos y el cuidado de quien podría volar con un soplo.", "Hanami", "Siete Días de Pétalos"), foge="punk", evita="preto")

C("faroleira", 2, 1, "aventura", "aventura3 misterio2 pirata1", "azul amarelo marrom", "e=lanterna | e=casaco,colete | e=bota,coturno | e=capuz,chapeu",
  ("Na ilha onde nasci, a maré leva as lembranças. De noite eu guio os barcos de quem quer voltar a sonhar.", "Seguro a luz numa mão e me cubro da chuva de sal.", "Luma dos Recifes", "Maré de Vidro"),
  ("The tide takes memories on my island. At night I guide boats full of people who want to dream again.", "I hold the light in one hand and shelter from the salt rain.", "Luma of the Reefs", "Glass Tide"),
  ("En mi isla la marea se lleva los recuerdos. De noche guío las barcas de quienes quieren volver a soñar.", "Llevo la luz en una mano y me cubro de la lluvia de sal.", "Luma de los Arrecifes", "Marea de Vidrio"),
  alt=[("magia3 misterio2", "roxo azul branco", "e=cajado,varinha | e=capa | e=capuz,pontudo")],
  dica_alt=("Quando o óleo acaba, conjuro um facho com a ponta do cajado.", "When the oil runs out, I cast light from my staff.", "Si se acaba el aceite, invoco la luz con mi bastón."))
C("arquivo", 3, 2, "cyber", "cyber3 tecnologia2 detetive1", "preto azul roxo", "e=visor | e=livro | e=tecnologia;onde=tronco | e=luvas",
  ("A cidade apagou os nomes de todo mundo. Sobrou um único registro de papel e só eu consigo ler as letras invisíveis.", "Preciso filtrar a luz e não deixar digitais no arquivo.", "Íris Cifra", "Rua Sem Nome"),
  ("The city erased every name. One paper record remains and only I can read its invisible letters.", "I filter light and leave no fingerprints on the archive.", "Iris Cipher", "Nameless Street"),
  ("La ciudad borró todos los nombres. Solo queda un registro en papel y solo yo leo sus letras invisibles.", "Filtro la luz y no dejo huellas en el archivo.", "Iris Cifra", "Calle sin Nombre"),
  alt=[("detetive3 misterio2", "marrom preto", "e=oculos | e=livro | e=casaco | e=luvas")],
  dica_alt=("Na parte antiga da cidade uso lentes comuns e sobretudo.", "In the old town I wear ordinary glasses and an overcoat.", "En el casco antiguo llevo gafas normales y abrigo."))
C("radio_copa", 1, 0, "gamer", "gamer3 musica1 jovem2", "vermelho azul branco", "e=fones | e=microfone | e=tenis",
  ("Passo a final inteira falando sem respirar. Quando o placar vira no último segundo, até quem está em casa levanta do sofá.", "Escuto a produção no ouvido e narro de pé.", "Jota Replay", "Copa Pixel de Rua"),
  ("I talk nonstop through the final. A last-second comeback gets everyone at home off the couch.", "I hear the producer in my ear and call the game standing up.", "Jay Replay", "Street Pixel Cup"),
  ("Narro la final sin respirar. Si cambia el marcador en el último segundo, todo el mundo se levanta del sofá.", "Escucho a producción por los auriculares y narro de pie.", "Jota Replay", "Copa Píxel Callejera"),
  alt=[("gamer3 rua2", "preto verde", "e=controle | e=fones | e=moletom,camiseta")],
  dica_alt=("Às vezes demonstro a jogada com o controle na mão.", "Sometimes I demonstrate the play with a controller.", "A veces demuestro la jugada con el mando."))
