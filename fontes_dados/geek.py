#!/usr/bin/env python3
"""Loja geek: catálogo, móveis, plantas e textos do ramo, tudo a partir daqui. Uso: python3 fontes_dados/geek.py

Universos inventados (nenhum lembra obra que existe; cada um tem as cores dele em UNIVERSOS):
  marola     Capitã Marola: heroína das marés, capa coral e espada de peixe-espada.
  raposa     Academia Raposa-Lua: mangá da Luma, aluna espadachim com orelhas de raposa.
  quindim    Robô Quindim: robô gigante confeiteiro, amarelo e azul-marinho.
  pedravale  Reinos de Pedravale: fantasia de mesa, com o cavaleiro Dom Bolota e o dragão Fumacinha.
  zumbido    Esquadrão Zumbido: abelhas astronautas, pra criançada.
  nevoa      Vila Névoa: mistério numa cidade que some às sextas.
"""
import json
from ramo_varejo import RAIZ, Ramo, espalhar, grade

R = Ramo("geek", {"livro": 6, "gibi": 8, "figura": 3, "carta": 8, "mesa": 3, "gancho": 6, "vidro": 3, "cabide": 5, "grande": 1}, {"pintura": "tinta/pitaya"})
MAROLA, RAPOSA, QUINDIM, PEDRA, ZUMBIDO, NEVOA = "#1FA9A6/#FF6F59", "#7A55D8/#F2ECFF", "#F4B62A/#263B73", "#3F7D4E/#E2B54A", "#F28C28/#2B2A33", "#3E2E5E/#9BE04A"
CLARO, PRETO, BRANCO = "#F4EBDD", "#26252E", "#F7F5F0"

R.marcas = {  # quem fabrica ou publica
    "balao": ("Editora Balão Azul", "#2F7FD6"), "tinta_fresca": ("Tinta Fresca Mangás", "#7A55D8"), "estica": ("Estica Bonecos", "#E8443A"),
    "prateleira": ("Prateleira de Cima", "#26252E"), "dado_doido": ("Dado Doido Jogos", "#3F7D4E"), "supertrunfo": ("Cartas Faísca", "#F28C28"),
    "agulha": ("Agulha & Herói", "#E0408F"), "miudo": ("Oficina Miúda", "#8A6B4F"), "caneco": ("Caneco Pop", "#1FA9A6"),
}
R.marcas["faisca"] = R.marcas.pop("supertrunfo")

# --- setores -------------------------------------------------------------------------------------
R.setor("figuras", 4, 0, "#E8443A", ("Action figures", "Action figures", "Figuras de acción"))
R.setor("mangas", 4, 0, "#7A55D8", ("Mangás", "Manga", "Mangas"))
R.setor("quadrinhos", 4, 300, "#2F7FD6", ("Quadrinhos e livros", "Comics and books", "Cómics y libros"))
R.setor("cartas", 4, 0, "#F28C28", ("Cartas colecionáveis", "Trading cards", "Cartas coleccionables"))
R.setor("colecao", 5, 400, "#1FA9A6", ("Colecionáveis", "Collectibles", "Coleccionables"))
R.setor("tabuleiro", 6, 600, "#3F7D4E", ("Jogos de tabuleiro", "Board games", "Juegos de mesa"))
R.setor("cosplay", 7, 700, "#E0408F", ("Cosplay e camisetas", "Cosplay and tees", "Cosplay y camisetas"))
R.setor("miniaturas", 8, 800, "#8A6B4F", ("Miniaturas", "Miniatures", "Miniaturas"))

# --- tipos ---------------------------------------------------------------------------------------
t = R.tipo
t("fig_marola", "figura", "bonecos", ("Boneca articulada: Marola", "Marola action figure", "Figura articulada: Marola"),
  ("Capa ao vento e espada em punho: a dona do mar na sua estante.", "Cape in the wind, sword in hand: the queen of the sea on your shelf.", "Capa al viento y espada en mano: la dueña del mar en tu estante."), cap=4)
t("fig_raposa", "figura", "bonecos", ("Boneca articulada: Luma", "Luma action figure", "Figura articulada: Luma"),
  ("Orelhas de raposa, cachecol e uma lâmina em forma de lua.", "Fox ears, a scarf and a moon-shaped blade.", "Orejas de zorro, bufanda y una hoja con forma de luna."), cap=4)
t("fig_quindim", "figura", "bonecos", ("Robô Quindim", "Quindim the Robot", "Robot Quindim"),
  ("Salva o planeta e ainda bate o bolo. Braços que giram de verdade.", "Saves the planet and still bakes the cake. Arms really spin.", "Salva el planeta y además bate el pastel. Los brazos giran de verdad."), cap=4)
t("fig_cavaleiro", "figura", "bonecos", ("Dom Bolota", "Sir Acorn", "Don Bellota"),
  ("O cavaleiro mais baixinho e mais teimoso de Pedravale.", "The shortest and most stubborn knight in Pedravale.", "El caballero más bajito y más terco de Pedravale."), cap=4)
t("fig_abelha", "figura", "bonecos", ("Sargento Zum", "Sergeant Buzz", "Sargento Zum"),
  ("Capacete de vidro, asa dobrável e muita coragem listrada.", "Glass helmet, folding wings and plenty of striped courage.", "Casco de vidrio, alas plegables y mucho coraje a rayas."), cap=4)
t("boneco_caixa", "mesa", "bonecos", ("Boneco cabeçudo na caixa", "Big-head figure, boxed", "Muñeco cabezón en caja"),
  ("Cabeção, corpinho e janela na caixa. Tem gente que nunca abre.", "Big head, tiny body and a window box. Some people never open it.", "Cabezota, cuerpito y ventana en la caja. Hay quien nunca lo abre."), cap=6)
t("mini_dragao", "vidro", "bonecos", ("Miniatura de dragão", "Dragon miniature", "Miniatura de dragón"),
  ("Fumacinha em escala de mesa, pronto pra soltar fogo no grupo.", "Little Smoke at table scale, ready to breathe fire on the party.", "Humito a escala de mesa, listo para echar fuego al grupo."), cap=3)
t("mini_nave", "vidro", "bonecos", ("Miniatura de nave", "Spaceship miniature", "Miniatura de nave"),
  ("A nave do Esquadrão Zumbido, com ferrão a laser na frente.", "The Buzz Squad ship, with a laser stinger up front.", "La nave del Escuadrón Zumbido, con aguijón láser al frente."), cap=3)
t("mini_herois", "vidro", "bonecos", ("Trio de miniaturas", "Trio of miniatures", "Trío de miniaturas"),
  ("Guerreiro, maga e ladino pra pintar do seu jeito.", "Warrior, mage and rogue to paint your way.", "Guerrero, maga y pícaro para pintar a tu manera."), cap=4)
t("kit_montar", "mesa", "jogos", ("Kit de montar", "Model kit", "Kit para armar"),
  ("Peças na moldura, manual e uma tarde inteira de paciência.", "Parts on the frame, a manual and a whole afternoon of patience.", "Piezas en el marco, manual y una tarde entera de paciencia."), cap=5)
t("tintas_mini", "mesa", "acessorios", ("Kit de tintas pra miniatura", "Miniature paint set", "Kit de pinturas para miniaturas"),
  ("Seis potinhos e um pincel tão fino que dá medo de respirar.", "Six little pots and a brush so fine you hold your breath.", "Seis frasquitos y un pincel tan fino que da miedo respirar."), cap=6)
t("pacote_cartas", "carta", "jogos", ("Pacotinho de cartas", "Booster pack", "Sobre de cartas"),
  ("Cinco cartas e a esperança de uma brilhante.", "Five cards and the hope of a shiny one.", "Cinco cartas y la esperanza de una brillante."), cap=8)
t("baralho_pronto", "carta", "jogos", ("Baralho pronto pra jogar", "Ready-to-play deck", "Mazo listo para jugar"),
  ("Abriu, embaralhou, jogou. Ótimo pra começar.", "Open, shuffle, play. Great for starting out.", "Abrir, barajar, jugar. Ideal para empezar."), cap=6)
t("caixa_cartas", "carta", "jogos", ("Caixa com 24 pacotinhos", "Box of 24 boosters", "Caja con 24 sobres"),
  ("Pra quem não sabe comprar um só.", "For those who can't buy just one.", "Para quien no sabe comprar uno solo."), cap=3, vol=2)
t("carta_rara", "vidro", "jogos", ("Carta rara no estojo", "Rare card in a case", "Carta rara en estuche"),
  ("Brilha, tem número e ninguém pode encostar.", "It shines, it's numbered and nobody may touch it.", "Brilla, está numerada y nadie puede tocarla."), cap=2)
t("porta_baralho", "carta", "acessorios", ("Porta-baralho", "Deck box", "Porta mazo"),
  ("Fecha com clique e aguenta mochila de escola.", "Closes with a click and survives a school bag.", "Cierra con un clic y aguanta la mochila."), cap=6)
t("protetores", "gancho", "acessorios", ("Protetores de carta", "Card sleeves", "Fundas para cartas"),
  ("Cem capinhas pra carta não ganhar orelha.", "A hundred sleeves so no card gets dog-eared.", "Cien funditas para que ninguna carta se doble."), cap=8)
t("fichario", "livro", "acessorios", ("Fichário de coleção", "Card binder", "Carpeta de colección"),
  ("Nove cartas por página e muito orgulho em cada uma.", "Nine cards a page and pride in every one.", "Nueve cartas por página y mucho orgullo en cada una."), cap=5)
t("manga", "livro", "livros", ("Mangá", "Manga volume", "Manga"),
  ("Começa pelo fim e acaba rápido demais.", "Starts at the back and ends far too soon.", "Empieza por el final y termina demasiado rápido."), cap=8)
t("manga_colecao", "livro", "livros", ("Coleção de mangá na caixa", "Manga box set", "Colección de manga en caja"),
  ("A série completa numa caixa que fica linda na estante.", "The full series in a box that looks great on the shelf.", "La serie completa en una caja que luce en el estante."), cap=3, vol=2)
t("almanaque", "gibi", "livros", ("Revista de mangás", "Manga magazine", "Revista de mangas"),
  ("Grossa como lista telefônica, com oito séries dentro.", "Thick as a phone book, with eight series inside.", "Gruesa como una guía telefónica, con ocho series."), cap=6)
t("gibi", "gibi", "livros", ("Gibi", "Comic book", "Historieta"),
  ("Trinta páginas, um vilão e um final que manda pra próxima.", "Thirty pages, one villain and an ending that sells the next.", "Treinta páginas, un villano y un final que lleva a la próxima."), cap=8)
t("encadernado", "livro", "livros", ("Encadernado de capa dura", "Hardcover collection", "Tomo de tapa dura"),
  ("A saga inteira, papel bom e cheirinho de livro novo.", "The whole saga, good paper and that new book smell.", "La saga entera, buen papel y olor a libro nuevo."), cap=5)
t("romance", "livro", "livros", ("Livro de aventura", "Adventure novel", "Novela de aventuras"),
  ("Quinhentas páginas que passam voando.", "Five hundred pages that fly by.", "Quinientas páginas que se van volando."), cap=6)
t("jogo_grande", "mesa", "jogos", ("Jogo de tabuleiro", "Board game", "Juego de mesa"),
  ("Tabuleiro, peças, cartas e uma amizade em risco.", "Board, pieces, cards and a friendship at stake.", "Tablero, piezas, cartas y una amistad en riesgo."), cap=4, vol=2)
t("jogo_rapido", "mesa", "jogos", ("Jogo de festa", "Party game", "Juego de fiesta"),
  ("Explica em dois minutos, ri por uma hora.", "Two minutes to explain, an hour of laughs.", "Se explica en dos minutos, se ríe una hora."), cap=6)
t("dados_rpg", "vidro", "jogos", ("Conjunto de dados", "Dice set", "Juego de dados"),
  ("Sete dados. O de vinte lados tem vontade própria.", "Seven dice. The twenty-sided one has a mind of its own.", "Siete dados. El de veinte lados tiene voluntad propia."), cap=6)
t("livro_regras", "livro", "livros", ("Livro de regras de RPG", "RPG rulebook", "Libro de reglas de rol"),
  ("Tudo que o mestre precisa pra dizer não com página e parágrafo.", "All the game master needs to say no, page and paragraph included.", "Todo lo que el máster necesita para decir que no, con página y párrafo."), cap=5)
t("quebra_cabeca", "mesa", "jogos", ("Quebra-cabeça", "Jigsaw puzzle", "Rompecabezas"),
  ("Mil peças, e a última sempre está embaixo do sofá.", "A thousand pieces, and the last is always under the sofa.", "Mil piezas, y la última siempre está debajo del sofá."), cap=5)
t("camiseta_geek", "cabide", "roupas", ("Camiseta de personagem", "Character tee", "Camiseta de personaje"),
  ("Estampa que puxa assunto em qualquer fila.", "A print that starts a chat in any queue.", "Un estampado que saca charla en cualquier fila."), tam="roupa", prova="provador", dobrado=True, parte="cima")
t("capa_cosplay", "cabide", "roupas", ("Capa de cosplay", "Cosplay cape", "Capa de cosplay"),
  ("Balança bonito até sem vento.", "Sways nicely even with no wind.", "Se mueve lindo hasta sin viento."), prova="provador", cap=4, parte="cima")
t("jaqueta_piloto", "cabide", "roupas", ("Jaqueta de piloto espacial", "Space pilot jacket", "Chaqueta de piloto espacial"),
  ("A do Esquadrão Zumbido, com gola alta e remendo no peito.", "The Buzz Squad one, with a high collar and a chest patch.", "La del Escuadrón Zumbido, con cuello alto y parche en el pecho."), tam="pmg", prova="provador", cap=4, parte="cima")
t("mascara", "gancho", "acessorios", ("Máscara de raposa", "Fox mask", "Máscara de zorro"),
  ("Igual à do festival da lua. O elástico não puxa cabelo.", "Just like the moon festival one. The strap won't pull hair.", "Igual a la del festival de la luna. El elástico no tira del pelo."), cap=6)
t("espada_espuma", "gancho", "acessorios", ("Espada de espuma", "Foam sword", "Espada de espuma"),
  ("Faz barulho nenhum e estrago nenhum. Só pose.", "No noise, no damage. Just the pose.", "Sin ruido y sin daño. Solo pose."), cap=6)
t("caneca", "mesa", "acessorios", ("Caneca", "Mug", "Taza"),
  ("Cabe café, chá ou lápis de desenhista.", "Fits coffee, tea or an artist's pencils.", "Cabe café, té o lápices de dibujante."), cap=6)
t("pelucia", "mesa", "bonecos", ("Pelúcia", "Plush toy", "Peluche"),
  ("Fumacinha versão fofa: só solta fogo de carinho.", "Little Smoke, the cuddly version: breathes only hugs.", "Humito en versión tierna: solo echa cariño."), cap=4)
t("chaveiro", "gancho", "acessorios", ("Chaveiro", "Keychain", "Llavero"),
  ("Pequeno, barato e some da prateleira.", "Small, cheap and gone from the shelf in no time.", "Pequeño, barato y desaparece del estante."), cap=8)
t("bottons", "gancho", "acessorios", ("Cartela de bottons", "Pin badge set", "Set de chapitas"),
  ("Quatro pra mochila, zero desculpas.", "Four for the backpack, zero excuses.", "Cuatro para la mochila, cero excusas."), cap=8)
t("globo_neve", "vidro", "acessorios", ("Globo de Vila Névoa", "Mistvale snow globe", "Globo de Villa Niebla"),
  ("Balança e a cidade some. Depois volta. Quase toda.", "Shake it and the town vanishes. Then it's back. Mostly.", "Lo agitas y el pueblo desaparece. Luego vuelve. Casi todo."), cap=3)
t("luminaria_lua", "mesa", "acessorios", ("Luminária de lua", "Moon lamp", "Lámpara de luna"),
  ("Luz de leitura pra terminar só mais um capítulo.", "Reading light for just one more chapter.", "Luz de lectura para un capítulo más."), cap=4)
t("estatua", "grande", "bonecos", ("Estátua de colecionador", "Collector's statue", "Estatua de coleccionista"),
  ("Resina pintada à mão, base numerada e olhar de quem manda na sala.", "Hand-painted resin, numbered base and a look that owns the room.", "Resina pintada a mano, base numerada y mirada que manda en la sala."), cap=1, vol=4)

# --- produtos ------------------------------------------------------------------------------------
# prod(id, nome, tipo, marca, setor, nivel, qual, preço, "cor/cor2 cor/cor2", tags, publico, peso)
p = R.prod
p("fig_marola_basica", "Capitã Marola", "fig_marola", "estica", "figuras", 4, 1, 119, MAROLA + " #2E5FB8/#F2C04A", "articulado", peso=5)
p("fig_marola_tempestade", "Marola: Tempestade", "fig_marola", "prateleira", "figuras", 6, 3, 259, "#24304F/#4BE0C4 #F7F5F0/#1FA9A6", "articulado edicao_limitada", peso=2)
p("fig_luma", "Luma da Raposa-Lua", "fig_raposa", "estica", "figuras", 4, 1, 129, RAPOSA + " #D9467A/#FFF1E8", "articulado", peso=5)
p("fig_luma_eclipse", "Luma: Eclipse", "fig_raposa", "prateleira", "figuras", 7, 3, 289, "#26252E/#E8443A", "articulado edicao_limitada", peso=2)
p("fig_quindim_classico", "Robô Quindim", "fig_quindim", "estica", "figuras", 4, 2, 169, QUINDIM + " #E8443A/#F7F5F0", "articulado resistente", peso=4)
p("fig_dom_bolota", "Dom Bolota", "fig_cavaleiro", "estica", "figuras", 5, 1, 99, "#9AA3AE/#3F7D4E #C9A24A/#7C2F3A", "articulado", peso=3)
p("fig_sargento_zum", "Sargento Zum", "fig_abelha", "estica", "figuras", 4, 1, 89, ZUMBIDO + " #F4D03F/#2B2A33", "articulado resistente", "infantil", peso=4)
p("cabecudo_marola", "Cabeçudo Marola", "boneco_caixa", "caneco", "figuras", 4, 1, 69, MAROLA, "colecionavel", peso=5)
p("cabecudo_luma", "Cabeçudo Luma", "boneco_caixa", "caneco", "figuras", 4, 1, 69, RAPOSA, "colecionavel", peso=5)
p("cabecudo_nevoa", "Cabeçudo Prefeito Sumido", "boneco_caixa", "caneco", "figuras", 6, 2, 79, NEVOA, "colecionavel brilha_escuro", peso=3)

p("manga_raposa_1", "Raposa-Lua, volume 1", "manga", "tinta_fresca", "mangas", 4, 1, 32, "#7A55D8/#F2ECFF", "serie", "todos", peso=9)
p("manga_raposa_2", "Raposa-Lua, volume 2", "manga", "tinta_fresca", "mangas", 4, 1, 32, "#D9467A/#F2ECFF", "serie", "todos", peso=7)
p("manga_raposa_3", "Raposa-Lua, volume 3", "manga", "tinta_fresca", "mangas", 5, 1, 32, "#2F9FD0/#F2ECFF", "serie", "todos", peso=6)
p("manga_quindim_1", "Quindim, volume 1", "manga", "tinta_fresca", "mangas", 4, 1, 34, "#F4B62A/#263B73", "serie", "todos", peso=6)
p("manga_quindim_2", "Quindim, volume 2", "manga", "tinta_fresca", "mangas", 5, 1, 34, "#E8443A/#263B73", "serie", "todos", peso=5)
p("manga_nevoa_1", "Sexta em Vila Névoa, volume 1", "manga", "tinta_fresca", "mangas", 6, 2, 39, NEVOA, "serie suspense", peso=5)
p("manga_cozinha", "Panela de Pressão, volume 1", "manga", "balao", "mangas", 5, 1, 30, "#FF7F50/#FFF1D6", "serie", "todos", peso=4)
p("colecao_raposa", "Raposa-Lua: coleção completa", "manga_colecao", "tinta_fresca", "mangas", 6, 3, 249, RAPOSA, "serie edicao_limitada", peso=3)
p("colecao_quindim", "Quindim: coleção completa", "manga_colecao", "tinta_fresca", "mangas", 7, 2, 219, QUINDIM, "serie", peso=3)
p("almanaque_tinta", "Almanaque Tinta Fresca", "almanaque", "tinta_fresca", "mangas", 4, 1, 26, "#E0408F/#FFE14D #2F9FD0/#FFF1D6", "novidade", "todos", peso=6)

p("gibi_marola", "Capitã Marola nº 48", "gibi", "balao", "quadrinhos", 4, 1, 16, "#1FA9A6/#FFE14D #2E5FB8/#FF6F59", "novidade", "todos", peso=8)
p("gibi_zumbido", "Esquadrão Zumbido nº 12", "gibi", "balao", "quadrinhos", 4, 1, 12, "#F28C28/#FFF1D6", "novidade", "infantil", peso=7)
p("gibi_nevoa", "Arquivos de Vila Névoa nº 7", "gibi", "balao", "quadrinhos", 5, 1, 18, "#3E2E5E/#9BE04A", "suspense", peso=5)
p("marola_origem", "Marola: A Origem", "encadernado", "balao", "quadrinhos", 4, 2, 89, "#17807E/#FF6F59", "capa_dura", peso=5)
p("marola_abismo", "Marola: O Abismo", "encadernado", "prateleira", "quadrinhos", 6, 3, 149, "#24304F/#4BE0C4", "capa_dura edicao_limitada", peso=3)
p("pedravale_1", "Reinos de Pedravale", "romance", "balao", "quadrinhos", 4, 1, 59, PEDRA, "aventura_boa", peso=5)
p("pedravale_2", "Pedravale: O Rei Dorminhoco", "romance", "balao", "quadrinhos", 5, 1, 59, "#7C2F3A/#E2B54A", "aventura_boa", peso=4)
p("nevoa_livro", "O Relógio de Vila Névoa", "romance", "balao", "quadrinhos", 5, 2, 64, "#3E2E5E/#C9C2DC", "suspense", peso=4)

p("pacote_mares", "Faísca: Marés Vivas", "pacote_cartas", "faisca", "cartas", 4, 1, 18, "#1FA9A6/#FFE14D", "sorte", "todos", peso=10)
p("pacote_lua", "Faísca: Lua Cheia", "pacote_cartas", "faisca", "cartas", 4, 1, 18, "#7A55D8/#FFE14D", "sorte", "todos", peso=9)
p("pacote_dragoes", "Faísca: Dragões", "pacote_cartas", "faisca", "cartas", 7, 2, 24, "#C0392B/#FFB02E", "sorte brilhante", "todos", peso=7)
p("baralho_zumbido", "Baralho Zumbido", "baralho_pronto", "faisca", "cartas", 4, 1, 59, ZUMBIDO, "pra_comecar", "todos", peso=5)
p("baralho_mestre", "Baralho do Campeão", "baralho_pronto", "faisca", "cartas", 7, 3, 119, "#26252E/#F2C04A", "brilhante", peso=3)
p("caixa_faisca", "Caixa Faísca, 24 pacotes", "caixa_cartas", "faisca", "cartas", 6, 2, 369, "#1FA9A6/#FFE14D #7A55D8/#FFE14D", "sorte", peso=3)
p("carta_dragao", "Fumacinha Dourado", "carta_rara", "faisca", "cartas", 7, 3, 420, "#F2C04A/#C0392B", "brilhante edicao_limitada", peso=2)
p("carta_luma", "Luma Prateada", "carta_rara", "faisca", "cartas", 6, 3, 280, "#C9CEDB/#7A55D8", "brilhante", peso=2)
p("porta_baralho_clique", "Porta-baralho Clique", "porta_baralho", "caneco", "cartas", 4, 1, 29, "#E8443A/#26252E #2F7FD6/#26252E #3F7D4E/#26252E", "resistente", "todos", peso=5)
p("protetores_foscos", "Protetores foscos", "protetores", "faisca", "cartas", 4, 1, 24, "#26252E/#F2C04A #7A55D8/#F7F5F0", "protecao", "todos", peso=6)
p("fichario_faisca", "Fichário Faísca", "fichario", "faisca", "cartas", 4, 2, 79, "#26252E/#F28C28 #2E5FB8/#F2C04A", "protecao", peso=4)

p("caneca_quindim", "Caneca Quindim", "caneca", "caneco", "colecao", 5, 1, 45, "#F4B62A/#263B73", "presente", "todos", peso=6)
p("caneca_marola", "Caneca Marola", "caneca", "caneco", "colecao", 5, 1, 45, "#1FA9A6/#F7F5F0 #FF6F59/#F7F5F0", "presente", "todos", peso=6)
p("caneca_nevoa", "Caneca que some", "caneca", "caneco", "colecao", 6, 2, 59, "#3E2E5E/#9BE04A", "presente brilha_escuro", peso=4)
p("pelucia_fumacinha", "Fumacinha de pelúcia", "pelucia", "caneco", "colecao", 5, 1, 89, "#5FA85A/#F6D98A #D9467A/#FFE3CF", "macio presente", "infantil", peso=6)
p("chaveiro_mascotes", "Chaveiro Mascotes", "chaveiro", "caneco", "colecao", 5, 1, 19, "#F28C28/#2B2A33 #7A55D8/#F2ECFF #1FA9A6/#FF6F59", "presente", "todos", peso=8)
p("bottons_marola", "Bottons Marola", "bottons", "caneco", "colecao", 5, 1, 22, MAROLA, "presente", "todos", peso=6)
p("bottons_raposa", "Bottons Raposa-Lua", "bottons", "caneco", "colecao", 5, 1, 22, RAPOSA, "presente", "todos", peso=6)
p("globo_vila_nevoa", "Globo de Vila Névoa", "globo_neve", "prateleira", "colecao", 6, 2, 129, "#3E2E5E/#9BE04A", "presente suspense", peso=3)
p("luminaria_raposa", "Luminária Raposa-Lua", "luminaria_lua", "caneco", "colecao", 6, 2, 139, "#FFE9A8/#7A55D8", "presente recarregavel", "todos", peso=4)
p("estatua_marola", "Marola na Onda, 1:4", "estatua", "prateleira", "colecao", 7, 3, 890, "#1FA9A6/#FF6F59", "edicao_limitada pintado_mao", peso=2)
p("estatua_dourada", "Marola Dourada, 1:4", "estatua", "prateleira", "colecao", 10, 3, 1490, "#E2B54A/#26252E", "edicao_limitada pintado_mao", peso=1)

p("ilha_dos_bodes", "Ilha dos Bodes", "jogo_grande", "dado_doido", "tabuleiro", 6, 2, 179, "#3F7D4E/#F2C04A", "estrategia", "todos", peso=6)
p("trem_da_serra", "Trem da Serra", "jogo_grande", "dado_doido", "tabuleiro", 6, 2, 219, "#C0392B/#F4EBDD", "estrategia", "todos", peso=5)
p("masmorra_do_sono", "Masmorra do Rei Dorminhoco", "jogo_grande", "dado_doido", "tabuleiro", 8, 3, 349, "#3E2E5E/#E2B54A", "estrategia cooperativo", peso=3)
p("mimica_maluca", "Mímica Maluca", "jogo_rapido", "dado_doido", "tabuleiro", 6, 1, 69, "#E0408F/#FFE14D", "festa", "todos", peso=6)
p("quem_comeu", "Quem Comeu o Pudim?", "jogo_rapido", "dado_doido", "tabuleiro", 6, 1, 59, "#F28C28/#FFF1D6", "festa", "todos", peso=6)
p("dados_estelares", "Dados Estelares", "dados_rpg", "dado_doido", "tabuleiro", 6, 1, 49, "#3B4FB8/#F2C04A #C0392B/#F7F5F0 #2E9E74/#F7F5F0", "sorte", peso=5)
p("regras_pedravale", "Pedravale RPG: Livro do Mestre", "livro_regras", "dado_doido", "tabuleiro", 7, 2, 159, "#7C2F3A/#E2B54A", "capa_dura cooperativo", peso=4)
p("quebra_mares", "Quebra-cabeça Marés, 1000 peças", "quebra_cabeca", "dado_doido", "tabuleiro", 6, 1, 89, "#1FA9A6/#FF6F59", "pra_familia", "todos", peso=4)

p("camiseta_marola", "Camiseta Marola", "camiseta_geek", "agulha", "cosplay", 7, 1, 79, "#1FA9A6/#FFE14D #26252E/#FF6F59", "algodao", peso=6)
p("camiseta_quindim", "Camiseta Quindim", "camiseta_geek", "agulha", "cosplay", 7, 1, 79, "#F4B62A/#263B73 #F7F5F0/#E8443A", "algodao", peso=6)
p("camiseta_raposa", "Camiseta Raposa-Lua", "camiseta_geek", "agulha", "cosplay", 7, 2, 95, "#7A55D8/#F2ECFF #26252E/#7A55D8", "algodao estiloso", peso=5)
p("capa_marola", "Capa da Capitã", "capa_cosplay", "agulha", "cosplay", 7, 2, 169, "#FF6F59/#1FA9A6 #3E2E5E/#9BE04A", "estiloso", peso=4)
p("jaqueta_zumbido", "Jaqueta do Esquadrão", "jaqueta_piloto", "agulha", "cosplay", 8, 3, 349, ZUMBIDO, "estiloso", peso=3)
p("mascara_raposa", "Máscara do Festival", "mascara", "agulha", "cosplay", 7, 1, 59, "#F7F5F0/#D9467A #26252E/#F2C04A", "leve", "todos", peso=5)
p("espada_marola", "Espada da Marola", "espada_espuma", "agulha", "cosplay", 7, 1, 69, "#A9DDE8/#FF6F59 #C9CEDB/#7A55D8", "leve seguro", "todos", peso=5)

p("mini_fumacinha", "Fumacinha, 28 mm", "mini_dragao", "miudo", "miniaturas", 8, 2, 149, "#5FA85A/#F6D98A #C0392B/#FFB02E", "pintado_mao", peso=4)
p("mini_zumbinave", "Zumbinave", "mini_nave", "miudo", "miniaturas", 8, 2, 129, ZUMBIDO, "pintado_mao", peso=4)
p("trio_aventureiro", "Trio de Pedravale", "mini_herois", "miudo", "miniaturas", 8, 1, 79, "#B9BEC8/#8A6B4F", "pra_pintar", peso=6)
p("kit_quindim", "Kit Quindim, 112 peças", "kit_montar", "miudo", "miniaturas", 8, 2, 189, QUINDIM, "desmontavel", peso=5)
p("kit_zumbinave", "Kit Zumbinave, 64 peças", "kit_montar", "miudo", "miniaturas", 8, 1, 119, ZUMBIDO, "desmontavel pra_comecar", "todos", peso=5)
p("tintas_miudas", "Tintas Miúdas, 6 cores", "tintas_mini", "miudo", "miniaturas", 8, 1, 64, "#E8443A/#F2C04A", "pra_pintar", peso=5)

# --- fornecedores (id, nome, nível, prazo, mult, mínimo, frete, pechincha, cor, marcas) -------------
R.fornecedor("banca_central", "Banca Central", 4, 1, 1.0, 0, 15, .10, "#2F7FD6", "balao tinta_fresca estica caneco faisca")
R.fornecedor("moto_nerd", "Moto Nerd Express", 4, 0, 1.16, 0, 25, .04, "#E8443A", "*")
R.fornecedor("boneco_cia", "Boneco & Cia Atacado", 5, 2, .84, 600, 0, .06, "#8A4FD0", "estica caneco faisca agulha dado_doido")
R.fornecedor("grafica_balao", "Gráfica do Balão", 5, 1, .92, 250, 15, .08, "#1FA9A6", "balao tinta_fresca")
R.fornecedor("mesa_cheia", "Mesa Cheia Distribuidora", 6, 1, .97, 150, 15, .09, "#3F7D4E", "dado_doido miudo faisca")
R.fornecedor("vitrine_import", "Vitrine Importados", 6, 3, 1.0, 500, 40, .12, "#26252E", "prateleira miudo agulha")

# --- fregueses -----------------------------------------------------------------------------------
R.perfil("colecionador", ("Colecionador(a)", "Collector", "Coleccionista"),
         ("Quer a peça rara e a caixa perfeita. Preço ele resolve depois.", "Wants the rare piece and a perfect box. Price comes later.", "Quiere la pieza rara y la caja perfecta. El precio lo ve después."),
         peso=4, setores={"figuras": 5, "colecao": 4, "miniaturas": 3, "cartas": 1}, gosto=2.7, preco=.4, ajuda=.3, itens=1.4, paciencia=60)
R.perfil("mesada", ("Criança com mesada", "Kid with an allowance", "Niño con mesada"),
         ("Contou as moedas três vezes. Mostre o que cabe no bolso.", "Counted the coins three times. Show what fits the budget.", "Contó las monedas tres veces. Muestra lo que alcanza."),
         peso=5, setores={"cartas": 5, "quadrinhos": 4, "mangas": 2, "colecao": 2, "figuras": 1}, gosto=1.1, preco=1.8, ajuda=.5, itens=1.8, paciencia=45)
R.perfil("cosplayer", ("Cosplayer", "Cosplayer", "Cosplayer"),
         ("Tem evento no sábado. Precisa provar e precisa ficar igual.", "There's an event on Saturday. It has to be tried on and it has to match.", "Hay evento el sábado. Tiene que probarse y quedar igual."),
         peso=3, setores={"cosplay": 9, "mangas": 1}, gosto=2.2, preco=.7, ajuda=.65, itens=1.9, paciencia=60)
R.perfil("leitor", ("Leitor(a) de mangá", "Manga reader", "Lector(a) de manga"),
         ("Procura o próximo volume. Se faltar, pergunta na semana que vem.", "Looking for the next volume. If it's missing, back next week.", "Busca el próximo tomo. Si falta, vuelve la semana que viene."),
         peso=6, setores={"mangas": 8, "quadrinhos": 2, "figuras": 1}, gosto=1.6, preco=1.0, ajuda=.25, itens=2.6, paciencia=60)
R.perfil("mestre_rpg", ("Mestre de RPG", "Game master", "Máster de rol"),
         ("Leva dados, livro e miniatura, e ainda conta a campanha inteira.", "Takes dice, a book and minis, and tells you the whole campaign.", "Lleva dados, libro y miniaturas, y te cuenta toda la campaña."),
         peso=3, setores={"tabuleiro": 7, "miniaturas": 5, "quadrinhos": 1}, gosto=2.1, preco=.8, ajuda=.4, itens=2.2, paciencia=70)
R.perfil("nostalgico", ("Tio nostálgico", "Nostalgic uncle", "Tío nostálgico"),
         ("Teve um igual em criança. Conversa boa, carteira aberta.", "Had one just like it as a kid. Good chat, open wallet.", "Tuvo uno igual de niño. Buena charla, billetera abierta."),
         peso=3, setores={"figuras": 4, "quadrinhos": 4, "colecao": 2}, gosto=2.0, preco=.6, ajuda=.7, itens=1.6, paciencia=75)
R.perfil("presenteador", ("Quem veio comprar presente", "Gift shopper", "Quien busca un regalo"),
         ("Não conhece nada daqui. Pergunte a idade e indique um.", "Knows nothing about any of this. Ask the age and suggest one.", "No conoce nada de esto. Pregunta la edad y recomienda uno."),
         peso=4, setores={"colecao": 5, "figuras": 3, "tabuleiro": 3, "cosplay": 1}, gosto=1.6, preco=.9, ajuda=.9, itens=1.3, paciencia=55)
R.perfil("turma_jogos", ("Turma da jogatina", "Game night crew", "Grupo de juegos"),
         ("Quer jogo pra hoje à noite. Quanto mais fácil de explicar, melhor.", "Wants a game for tonight. The easier to explain, the better.", "Quieren un juego para esta noche. Cuanto más fácil, mejor."),
         peso=3, setores={"tabuleiro": 6, "cartas": 4}, gosto=1.6, preco=1.1, ajuda=.4, itens=1.7, paciencia=45)

for k, v in {
    "articulado": ("Articulado", "Poseable", "Articulado"), "edicao_limitada": ("Edição limitada", "Limited edition", "Edición limitada"),
    "colecionavel": ("Pra coleção", "For collectors", "De colección"), "brilha_escuro": ("Brilha no escuro", "Glows in the dark", "Brilla en la oscuridad"),
    "serie": ("Faz parte de série", "Part of a series", "Parte de una serie"), "suspense": ("Mistério", "Mystery", "Misterio"), "novidade": ("Acabou de sair", "Just out", "Recién salido"),
    "capa_dura": ("Capa dura", "Hardcover", "Tapa dura"), "aventura_boa": ("Aventura", "Adventure", "Aventura"), "sorte": ("Conta com a sorte", "Luck of the draw", "Cuestión de suerte"),
    "brilhante": ("Tem carta brilhante", "Has shiny cards", "Con carta brillante"), "pra_comecar": ("Bom pra começar", "Beginner friendly", "Para empezar"),
    "presente": ("Ótimo presente", "Great gift", "Gran regalo"), "pintado_mao": ("Pintado à mão", "Hand painted", "Pintado a mano"), "estrategia": ("Estratégia", "Strategy", "Estrategia"),
    "cooperativo": ("Todo mundo no mesmo time", "Everyone on one team", "Todos en el mismo equipo"), "festa": ("Pra animar a festa", "Party starter", "Para animar la fiesta"),
    "pra_familia": ("Pra família toda", "For the whole family", "Para toda la familia"), "algodao": ("Algodão", "Cotton", "Algodón"), "pra_pintar": ("Pra pintar em casa", "Paint it at home", "Para pintar en casa"),
}.items():
    R.texto("vtag_" + k, v)
R.texto("vcat_bonecos", ("Bonecos", "Figures", "Muñecos"))
R.texto("vcat_jogos", ("Jogos", "Games", "Juegos"))
R.texto("vcat_livros", ("Livros", "Books", "Libros"))

# --- móveis --------------------------------------------------------------------------------------
R.expositor("estante_mangas", [1.6, 1.75, .36], 180, ("Estante de mangás", "Manga shelf", "Estante de mangas"), ["livro"], grade(espalhar(3, 1.5), [1.42, 1.09, .76, .43, .10], .06), "fila")
R.expositor("nicho_figuras", [1.6, 1.75, .4], 260, ("Estante iluminada", "Lit display shelf", "Estante iluminado"), ["figura"], grade(espalhar(3, 1.5), [1.28, .88, .48, .08], .08), "fila")
R.expositor("cesta_gibis", [1.3, .95, .75], 150, ("Banca de gibis", "Comic rack", "Exhibidor de historietas"), ["gibi"], grade(espalhar(4, 1.2), [.60, .28], [-.13, .16]), "fundo")
R.expositor("expositor_cartas", [1.2, 1.3, .5], 190, ("Expositor de cartas", "Card display", "Exhibidor de cartas"), ["carta"], grade(espalhar(3, 1.1), [.98, .72, .46], [-.10, .02, .14]), "fila")
R.expositor("estante_tabuleiro", [1.6, 1.6, .42], 190, ("Estante de jogos", "Game shelf", "Estante de juegos"), ["mesa"], grade(espalhar(3, 1.5), [1.14, .62, .10], .08), "fila")
R.expositor("pedestal_heroi", [1.0, .45, 1.0], 320, ("Pedestal de estátua", "Statue pedestal", "Pedestal de estatua"), ["grande"], [[0, .45, 0, 0]], "um", amostra=True, charme=12, nivel=7)
R.movel("balcao_geek", [2.1, .7, .8], 340, ("Balcão da loja geek", "Geek store counter", "Mostrador geek"), papel="balcao", interagivel=False, superficie=True,
        pontos={"ponto_pedido": [0, 0, 1.1], "ponto_cliente": [0, 0, .9]})
R.enfeite("mesa_rpg", [1.6, .82, 1.1], 380, ("Mesa de jogatina", "Game table", "Mesa de juegos"), 16)
R.enfeite("maquina_brindes", [.5, 1.25, .5], 220, ("Máquina de cápsulas", "Capsule machine", "Máquina de cápsulas"), 12)
R.enfeite("totem_quindim", [1.18, 1.7, .74], 520, ("Robô Quindim gigante", "Giant Quindim Robot", "Robot Quindim gigante"), 22, nivel=6)
R.enfeite("puff_leitura", [.9, .6, .9], 90, ("Pufe de leitura", "Reading beanbag", "Puf de lectura"), 8, caixa="m")
R.enfeite("poster_marola", [.9, 1.2, .06], 70, ("Pôster da Capitã Marola", "Captain Marola poster", "Póster de Capitana Marola"), parede=1.1)
R.enfeite("neon_balao", [1.3, .6, .08], 180, ("Neon de balão de fala", "Speech bubble neon", "Neón de globo de diálogo"), 14, parede=1.85)
R.enfeite("tapete_hex", [2.2, .02, 1.6], 130, ("Tapete hexagonal", "Hexagon rug", "Alfombra hexagonal"), bloqueia=False, caixa="m")
R.letreiro("#B8328C", ("Letreiro da loja geek", "Geek store sign", "Letrero de la tienda geek"))
COMPARTILHA = ["gondola", "arara", "painel_camisas", "expositor_ganchos", "vitrine_vidro", "manequim", "mesa_dobrados", "caixote_ofertas", "estante_estoque", "caixa_expresso", "provador",
               "espelho_loja", "placa_setor"]

# --- plantas -------------------------------------------------------------------------------------
# A bancada de serviço (1,8 × 0,8, giro 0) encosta na parede do depósito, do lado da porta dele. A frente (+Z) fica livre pro jogador e pro cliente.
P0 = (3.0, [
    ("balcao_geek", 3.3, 2.7, -90), ("caixa_registradora", 3.3, 3.1, -90),
    ("estante_mangas", -3.6, -1.5), ("estante_mangas", -1.9, -1.5), ("neon_balao", .9, -1.68), ("bancada_servico", .9, -1.25),
    ("nicho_figuras", -4.28, 1.4, 90), ("nicho_figuras", -4.28, 3.1, 90), ("expositor_ganchos", -4.33, 4.8, 90),
    ("cesta_gibis", -1.7, 1.4), ("gondola", -1.7, 3.4), ("expositor_cartas", 4.23, .5, -90),
    ("mesa_rpg", 2.9, 5.7), ("tapete_hex", 2.9, 5.7), ("maquina_brindes", -2.1, 6.4), ("puff_leitura", -3.7, 6.35, 150), ("poster_marola", 4.45, 2.7, -90),
    ("estante_estoque", -3.6, -3.7), ("estante_estoque", -1.9, -3.7), ("estante_estoque", -.2, -3.7), ("mesa_computador", 1.7, -3.65), ("suporte_vassoura", 4.2, -2.15)])
P1 = (4.0, [
    ("balcao_geek", 4.3, 2.9, -90), ("caixa_registradora", 4.3, 3.3, -90),
    ("estante_mangas", -4.6, -1.5), ("estante_mangas", -2.9, -1.5), ("estante_mangas", -1.2, -1.5), ("neon_balao", 1.9, -1.68), ("bancada_servico", 1.9, -1.25),
    ("nicho_figuras", -5.28, 1.0, 90), ("nicho_figuras", -5.28, 2.7, 90), ("estante_tabuleiro", -5.27, 4.4, 90), ("expositor_ganchos", -5.33, 6.0, 90),
    ("cesta_gibis", -2.8, 1.3), ("gondola", -.9, 1.3), ("vitrine_vidro", -2.8, 3.1), ("arara", -.9, 3.1), ("expositor_cartas", 5.23, .5, -90),
    ("pedestal_heroi", -2.4, 6.1), ("mesa_rpg", 2.3, 5.8), ("tapete_hex", 2.3, 5.8), ("provador", 4.9, 6.35, -90), ("espelho_loja", 5.35, 5.3, -90), ("manequim", -2.8, 4.7), ("maquina_brindes", -3.8, 6.5),
    ("poster_marola", 5.45, 2.9, -90),
    ("estante_estoque", -4.6, -4.7), ("estante_estoque", -2.9, -4.7), ("estante_estoque", -1.2, -4.7), ("estante_estoque", .5, -4.7), ("mesa_computador", 2.4, -4.65), ("suporte_vassoura", 5.2, -2.15)])
P2 = (6.0, [
    ("balcao_geek", 6.2, 2.4, -90), ("caixa_registradora", 6.2, 2.8, -90), ("caixa_expresso", 6.2, 4.6, -90),
    ("estante_mangas", -6.6, -1.5), ("estante_mangas", -4.9, -1.5), ("estante_mangas", -3.2, -1.5), ("estante_tabuleiro", -1.5, -1.47), ("estante_tabuleiro", .2, -1.47), ("neon_balao", 3.8, -1.68), ("bancada_servico", 3.8, -1.25),
    ("nicho_figuras", -7.28, 1.0, 90), ("nicho_figuras", -7.28, 2.7, 90), ("nicho_figuras", -7.28, 4.4, 90), ("expositor_ganchos", -7.33, 6.0, 90),
    ("cesta_gibis", -4.8, 1.2), ("cesta_gibis", -3.0, 1.2), ("gondola", -4.9, 3.0), ("gondola", -2.9, 3.0), ("vitrine_vidro", -4.9, 4.7), ("vitrine_vidro", -2.9, 4.7),
    ("expositor_cartas", 7.23, .1, -90), ("mesa_rpg", 1.7, 1.6), ("tapete_hex", 1.7, 1.6), ("arara", 2.2, 3.7), ("mesa_dobrados", 3.9, 3.7),
    ("pedestal_heroi", -2.4, 6.2), ("pedestal_heroi", 2.6, 6.1), ("totem_quindim", -5.2, 6.5), ("manequim", 3.8, 6.3), ("espelho_loja", 4.7, 6.8, 180), ("provador", 5.7, 6.35, 180), ("provador", 6.9, 6.35, -90),
    ("maquina_brindes", -6.2, 6.6), ("poster_marola", 7.45, 2.4, -90),
    ("estante_estoque", -6.6, -5.7), ("estante_estoque", -4.9, -5.7), ("estante_estoque", -3.2, -5.7), ("estante_estoque", -1.5, -5.7), ("estante_estoque", .2, -5.7), ("estante_estoque", 1.9, -5.7),
    ("mesa_computador", 4.0, -5.65), ("suporte_vassoura", 7.2, -2.15)])

# --- textos do ramo ------------------------------------------------------------------------------
for k, v in {
    "ramo_geek": ("Loja geek", "Geek store", "Tienda geek"),
    "ramo_geek_desc": ("Bonecos, mangás, cartas, jogos e fantasias. Produto pequeno, prateleira cheia e freguês que volta pelo próximo volume.",
                       "Figures, manga, cards, games and costumes. Small products, full shelves and customers who return for the next volume.",
                       "Muñecos, mangas, cartas, juegos y disfraces. Producto pequeño, estante lleno y clientes que vuelven por el próximo tomo."),
    "unidade_filial_geek": ("Geek {bairro}", "Geek {bairro}", "Geek {bairro}"),
    "letreiro_geek": ("IMPÉRIO GEEK", "GEEK EMPIRE", "IMPERIO GEEK"),
    "porte_geek_bairro": ("Loja geek de bairro", "Neighborhood geek store", "Tienda geek de barrio"),
    "porte_geek_bairro_desc": ("Cantinho geek: mangás, bonecos e uma mesa pra jogar. Boa pra aprender o ramo.", "A geek corner: manga, figures and a table to play at. Good for learning the trade.", "Rincón geek: mangas, muñecos y una mesa para jugar. Bueno para aprender el rubro."),
    "porte_geek_avenida": ("Loja geek de avenida", "Main street geek store", "Tienda geek de avenida"),
    "porte_geek_avenida_desc": ("Mais estantes, provador pra cosplay e um pedestal de estátua na vitrine.", "More shelves, a cosplay fitting room and a statue pedestal in the window.", "Más estantes, probador para cosplay y un pedestal de estatua en la vidriera."),
    "porte_geek_mega": ("Megaloja geek", "Geek megastore", "Megatienda geek"),
    "porte_geek_mega_desc": ("Corredores cheios, robô gigante na entrada e todos os setores. Precisa de equipe.", "Packed aisles, a giant robot at the door and every section. Needs a team.", "Pasillos llenos, robot gigante en la entrada y todos los sectores. Necesita equipo."),
    "reforma_geek": ("Geek", "Geek", "Geek"),
    "carga_dica_geek_1": ("quem levou o volume 1 volta pelo 2: nunca deixe faltar o próximo mangá.", "whoever took volume 1 comes back for 2: never run out of the next manga.", "quien llevó el tomo 1 vuelve por el 2: que nunca falte el próximo manga."),
    "carga_dica_geek_2": ("pacotinho de carta perto do caixa vende sozinho.", "card packs near the register sell themselves.", "los sobres de cartas cerca de la caja se venden solos."),
    "carga_dica_geek_3": ("estátua no pedestal custa caro, mas chama gente da rua inteira.", "a statue on the pedestal is pricey, but it draws people from the whole street.", "la estatua en el pedestal es cara, pero atrae a toda la calle."),
    "lab_ramo_geek": ("Montar figuras, separar cartas e restaurar", "Build figures, sort cards and restore", "Montar figuras, separar cartas y restaurar"),
}.items():
    R.texto(k, v)

if __name__ == "__main__":
    numeros = json.load(open(RAIZ + "/data/varejo/esportes.json", encoding="utf-8"))["numeros"]
    numeros.update(ritmo=13.0, demanda=.44)
    R.gravar("Loja geek (fontes_dados/geek.py): mesma forma de data/varejo/esportes.json. Universos e marcas inventados.",
             {"setores": ["figuras", "mangas", "cartas"], "verba": 1700},
             {"unico": {"U": 1}, "pmg": {"P": 3, "M": 4, "G": 3}, "roupa": {"P": 2, "M": 4, "G": 3, "GG": 2}},
             numeros, COMPARTILHA, [R.planta(i, *pl) for i, pl in enumerate((P0, P1, P2))], ({}, {"preco": 2200, "nivel": 5}, {"preco": 4800, "nivel": 7}))
