#!/usr/bin/env python3
"""Loja de roupas: catálogo, móveis, plantas e textos do ramo, tudo a partir daqui. Uso: python3 fontes_dados/roupas.py
O setor premium (gala, terno, joia, bolsa e perfume) mora dentro da mesma loja, em móveis de latão. Marcas inventadas."""
import json
from ramo_varejo import RAIZ, Ramo, espalhar, grade

R = Ramo("roupas", {"cabide": 5, "intima": 8, "gancho": 6, "calcado": 6, "bolsa": 3, "vidro": 3, "luxo": 2}, {"pintura": "tinta/salvia"})
CRU, PRETO, BRANCO, SALVIA, ROSE, JEANS, MARINHO, VINHO, AREIA, OURO = "#EFE6D6", "#26252B", "#F7F5F0", "#8FAE94", "#D99A93", "#4A6E9E", "#2A3A5C", "#7C2F45", "#CDB28C", "#E2B54A"

R.marcas = {
    "algodao_cru": ("Algodão Cru", "#8FAE94"), "pesponto": ("Pesponto Jeans", "#3E5C8A"), "flor_de_chita": ("Flor de Chita", "#D9467A"), "nuvem": ("Nuvem Íntima", "#9CC3DE"),
    "botao": ("Botão & Cia", "#2A3A5C"), "serra_fria": ("Serra Fria", "#A8563C"), "miudinho": ("Miudinho", "#F2B33D"), "passo_manso": ("Passo Manso", "#8A6B4F"),
    "casa_veludo": ("Casa Veludo", "#7C2F45"), "aurora_joias": ("Joias Aurora", "#E2B54A"),
}

# --- setores -------------------------------------------------------------------------------------
R.setor("camisetas", 4, 0, "#8FAE94", ("Camisetas", "T-shirts", "Camisetas"))
R.setor("calcas", 4, 0, "#4A6E9E", ("Calças e shorts", "Pants and shorts", "Pantalones y shorts"))
R.setor("intima", 4, 0, "#9CC3DE", ("Moda íntima", "Underwear", "Ropa interior"))
R.setor("vestidos", 4, 300, "#D9467A", ("Vestidos e saias", "Dresses and skirts", "Vestidos y faldas"))
R.setor("passos", 5, 500, "#A8764A", ("Calçados e acessórios", "Shoes and accessories", "Calzado y accesorios"))
R.setor("infantil", 6, 500, "#F2B33D", ("Infantil", "Kids", "Infantil"))
R.setor("social", 6, 600, "#2A3A5C", ("Social", "Formal", "Formal"))
R.setor("casacos", 7, 700, "#A8563C", ("Casacos", "Coats", "Abrigos"))
R.setor("premium", 8, 1500, "#7C2F45", ("Premium", "Premium", "Premium"))

# --- tipos ---------------------------------------------------------------------------------------
t = R.tipo
CIMA = dict(tam="roupa", prova="provador", dobrado=True, parte="cima")
BAIXO = dict(tam="roupa", prova="provador", dobrado=True, parte="baixo")
SO_CIMA = dict(tam="roupa", prova="provador", parte="cima", cap=4)
INTEIRO = dict(tam="roupa", prova="provador", cap=4, parte="cima")
KIDS = dict(tam="infantil", cap=6)
PE = dict(tam="calcado", prova="banco", cap=0)
t("camiseta_basica", "cabide", "roupas", ("Camiseta básica", "Basic tee", "Camiseta básica"),
  ("A que some da gaveta de tão usada. Combina com tudo.", "The one worn so much it never sees the drawer. Goes with anything.", "La que nunca llega al cajón de tanto uso. Va con todo."), **CIMA)
t("camiseta_listrada", "cabide", "roupas", ("Camiseta listrada", "Striped tee", "Camiseta a rayas"),
  ("Listra de marinheiro sem precisar de barco.", "Sailor stripes, no boat required.", "Rayas de marinero sin necesidad de barco."), **CIMA)
t("polo", "cabide", "roupas", ("Camisa polo", "Polo shirt", "Polo"),
  ("Nem camiseta, nem camisa: o meio do caminho com gola.", "Not a tee, not a shirt: the halfway point with a collar.", "Ni camiseta ni camisa: el punto medio con cuello."), **CIMA)
t("regata_alca", "cabide", "roupas", ("Regata de alcinha", "Strappy tank", "Musculosa de tirantes"),
  ("Pra dia em que até a sombra está quente.", "For days when even the shade is hot.", "Para días en que hasta la sombra quema."), **CIMA)
t("blusa_babado", "cabide", "roupas", ("Blusa de babado", "Ruffled blouse", "Blusa con volados"),
  ("Ombro de fora e babado que dança sozinho.", "Bare shoulders and a ruffle that dances by itself.", "Hombros al aire y un volado que baila solo."), **CIMA)
t("calca_jeans", "cabide", "roupas", ("Calça jeans", "Jeans", "Pantalón de jean"),
  ("Aguenta trabalho, festa e o tombo no meio.", "Handles work, parties and the tumble in between.", "Aguanta trabajo, fiesta y la caída en el medio."), **BAIXO)
t("calca_sarja", "cabide", "roupas", ("Calça de sarja", "Chinos", "Pantalón de sarga"),
  ("Arrumada sem esforço, confortável sem desculpa.", "Neat without effort, comfy without excuses.", "Arreglado sin esfuerzo, cómodo sin excusas."), **BAIXO)
t("bermuda_jeans", "cabide", "roupas", ("Bermuda jeans", "Denim shorts", "Bermuda de jean"),
  ("Barra desfiada de propósito. Pode acreditar.", "Frayed on purpose. Trust us.", "Deshilachada a propósito. Créenos."), **BAIXO)
t("saia_rodada", "cabide", "roupas", ("Saia rodada", "Full skirt", "Falda acampanada"),
  ("Pede pra girar no provador. Todo mundo gira.", "It asks for a spin in the fitting room. Everyone spins.", "Pide un giro en el probador. Todos giran."), **BAIXO)
t("vestido_florido", "cabide", "roupas", ("Vestido florido", "Floral dress", "Vestido floreado"),
  ("Uma peça só e o visual está pronto.", "One piece and the look is done.", "Una sola prenda y el look está listo."), **INTEIRO)
t("vestido_longo", "cabide", "roupas", ("Vestido longo", "Maxi dress", "Vestido largo"),
  ("Leve até o pé, com fenda pra dar passo grande.", "Light down to the feet, with a slit for big steps.", "Ligero hasta los pies, con tajo para dar pasos largos."), **INTEIRO)
t("cueca", "intima", "roupas", ("Cueca", "Boxer briefs", "Calzoncillo"),
  ("Dobradinha e discreta. Elástico que não marca.", "Neatly folded and discreet. A waistband that leaves no marks.", "Dobladito y discreto. Elástico que no marca."), tam="pmg", cap=8)
t("calcinha", "intima", "roupas", ("Calcinha", "Briefs", "Bombacha"),
  ("Algodão macio e um lacinho que ninguém vê.", "Soft cotton and a tiny bow nobody sees.", "Algodón suave y un moñito que nadie ve."), tam="pmg", cap=8)
t("sutia", "intima", "roupas", ("Sutiã na caixa", "Bra, boxed", "Corpiño en caja"),
  ("Vem na caixa, do jeito mais discreto possível.", "Comes in a box, as discreetly as possible.", "Viene en caja, de la forma más discreta posible."), tam="pmg", cap=6)
t("meia_par", "intima", "roupas", ("Par de meias", "Pair of socks", "Par de medias"),
  ("Vendida em par. O sumiço de um pé é com a sua máquina.", "Sold in pairs. The missing one is between you and your washer.", "Se vende en par. La que desaparece es culpa de tu lavadora."), tam="pmg", cap=8)
t("pijama", "cabide", "roupas", ("Pijama", "Pajamas", "Pijama"),
  ("Tão bom que dá vontade de ir trabalhar com ele.", "So good you'll want to wear it to work.", "Tan bueno que dan ganas de ir a trabajar con él."), **SO_CIMA)
t("camisa_social", "cabide", "roupas", ("Camisa social", "Dress shirt", "Camisa de vestir"),
  ("Sete botões e a confiança de quem passou ferro.", "Seven buttons and the confidence of a good ironing.", "Siete botones y la confianza de quien planchó."), **CIMA)
t("blazer", "cabide", "roupas", ("Blazer", "Blazer", "Blazer"),
  ("Joga por cima de qualquer coisa e a reunião anda.", "Throw it over anything and the meeting goes well.", "Encima de cualquier cosa y la reunión avanza."), **SO_CIMA)
t("calca_social", "cabide", "roupas", ("Calça social", "Dress pants", "Pantalón de vestir"),
  ("Vinco reto feito régua.", "A crease as straight as a ruler.", "Raya recta como una regla."), **BAIXO)
t("gravata", "gancho", "acessorios", ("Gravata", "Tie", "Corbata"),
  ("O nó a loja ensina. O resto é com você.", "We teach you the knot. The rest is up to you.", "El nudo te lo enseñamos. El resto es tuyo."), cap=8)
t("jaqueta_jeans", "cabide", "roupas", ("Jaqueta jeans", "Denim jacket", "Chaqueta de jean"),
  ("Fica melhor a cada ano, igual a dona da loja.", "Gets better every year, just like the shop owner.", "Mejora cada año, igual que la dueña de la tienda."), **SO_CIMA)
t("moletom", "cabide", "roupas", ("Moletom com capuz", "Hoodie", "Buzo con capucha"),
  ("Um abraço com bolso na frente.", "A hug with a front pocket.", "Un abrazo con bolsillo al frente."), **SO_CIMA)
t("sueter", "cabide", "roupas", ("Suéter de tricô", "Knit sweater", "Suéter tejido"),
  ("Tricô de vó, sem ter que esperar a vó terminar.", "Grandma's knitting, without waiting for grandma to finish.", "Tejido de abuela, sin esperar a que la abuela termine."), **CIMA)
t("sobretudo", "cabide", "roupas", ("Sobretudo", "Overcoat", "Sobretodo"),
  ("Pra andar na chuva com cara de detetive.", "For walking in the rain like a detective.", "Para caminar bajo la lluvia con cara de detective."), **SO_CIMA)
t("cachecol", "gancho", "acessorios", ("Cachecol", "Scarf", "Bufanda"),
  ("Três voltas no pescoço e o inverno desiste.", "Three loops around the neck and winter gives up.", "Tres vueltas al cuello y el invierno se rinde."), cap=6)
t("body_bebe", "cabide", "roupas", ("Body de bebê", "Baby onesie", "Body de bebé"),
  ("Botão de pressão, porque o tempo é curto.", "Snap buttons, because time is short.", "Botones a presión, porque el tiempo es corto."), **KIDS)
t("conjunto_infantil", "cabide", "roupas", ("Conjunto infantil", "Kids' set", "Conjunto infantil"),
  ("Camiseta e shortinho que já saem combinando.", "Tee and shorts that already match.", "Camiseta y short que ya vienen combinados."), **KIDS)
t("vestido_infantil", "cabide", "roupas", ("Vestidinho", "Little dress", "Vestidito"),
  ("Aguenta parquinho, bolo e soneca.", "Survives playgrounds, cake and naps.", "Aguanta plaza, torta y siesta."), **KIDS)
t("sapatinho", "calcado", "calcados", ("Sapatinho infantil", "Kids' shoes", "Zapatito infantil"),
  ("Fecha com velcro. Quem tem criança entende.", "Velcro strap. Parents will understand.", "Cierra con velcro. Quien tiene hijos entiende."), tam="pezinho", prova="banco", cap=0)
t("tenis_lona", "calcado", "calcados", ("Tênis de lona", "Canvas sneakers", "Zapatillas de lona"),
  ("Quanto mais surrado, mais bonito.", "The more worn, the better they look.", "Cuanto más gastadas, más lindas."), **PE)
t("sandalia", "calcado", "calcados", ("Sandália", "Sandals", "Sandalias"),
  ("Pé fresco e pronto pra calçada quente.", "Cool feet, ready for the hot sidewalk.", "Pies frescos y listos para la vereda caliente."), **PE)
t("bota_cano", "calcado", "calcados", ("Bota de cano curto", "Ankle boots", "Botín"),
  ("Faz um toc-toc bonito em piso de madeira.", "Makes a lovely tap on wooden floors.", "Hace un lindo toc-toc en piso de madera."), **PE)
t("cinto", "gancho", "acessorios", ("Cinto", "Belt", "Cinturón"),
  ("Segura a calça e fecha o visual.", "Holds the pants up and the look together.", "Sostiene el pantalón y completa el look."), tam="pmg", cap=8)
t("chapeu", "bolsa", "acessorios", ("Chapéu", "Hat", "Sombrero"),
  ("Sombra portátil com muito estilo.", "Portable shade with plenty of style.", "Sombra portátil con mucho estilo."), cap=3)
t("bolsa_pano", "bolsa", "acessorios", ("Bolsa de pano", "Tote bag", "Bolsa de tela"),
  ("Cabe a feira, o livro e a garrafinha.", "Fits the groceries, a book and a bottle.", "Caben las compras, el libro y la botellita."), cap=4)
t("oculos_sol", "vidro", "acessorios", ("Óculos de sol", "Sunglasses", "Anteojos de sol"),
  ("Esconde o sol e a noite mal dormida.", "Hides the sun and the sleepless night.", "Tapa el sol y la mala noche."), cap=4)
t("vestido_gala", "luxo", "roupas", ("Vestido de gala", "Evening gown", "Vestido de gala"),
  ("Entra na festa dois segundos antes de quem veste.", "Enters the party two seconds before whoever's wearing it.", "Entra a la fiesta dos segundos antes que quien lo lleva."), tam="pmg", prova="provador", cap=3, parte="cima")
t("terno", "luxo", "roupas", ("Terno completo", "Full suit", "Traje completo"),
  ("Paletó, colete e gravata no mesmo cabide.", "Jacket, waistcoat and tie on one hanger.", "Saco, chaleco y corbata en la misma percha."), tam="pmg", prova="provador", cap=3, parte="cima")
t("salto_festa", "calcado", "calcados", ("Sapato de salto", "High heels", "Zapato de tacón"),
  ("Oito centímetros a mais de opinião.", "Three extra inches of opinion.", "Ocho centímetros más de opinión."), **PE)
t("sapato_couro", "calcado", "calcados", ("Sapato social de couro", "Leather dress shoes", "Zapato de cuero"),
  ("Couro engraxado que reflete o teto da loja.", "Polished leather that mirrors the shop ceiling.", "Cuero lustrado que refleja el techo de la tienda."), **PE)
t("bolsa_couro", "bolsa", "acessorios", ("Bolsa de couro", "Leather handbag", "Cartera de cuero"),
  ("Costura à mão e um fecho dourado que faz clique.", "Hand stitched, with a golden clasp that clicks.", "Costura a mano y un broche dorado que hace clic."), cap=2, vol=2)
t("colar", "vidro", "acessorios", ("Colar", "Necklace", "Collar"),
  ("Descansa no busto de veludo até alguém se apaixonar.", "Rests on a velvet bust until someone falls in love.", "Descansa en su busto de terciopelo hasta que alguien se enamora."), cap=2)
t("anel", "vidro", "acessorios", ("Anel na caixinha", "Ring in a box", "Anillo en cajita"),
  ("Abre a caixinha e a conversa muda de assunto.", "Open the little box and the conversation changes.", "Se abre la cajita y la charla cambia de tema."), cap=3)
t("perfume", "vidro", "acessorios", ("Perfume", "Perfume", "Perfume"),
  ("Duas borrifadas bastam. A terceira é exagero.", "Two sprays are enough. The third is showing off.", "Dos toques bastan. El tercero es exagerar."), cap=5)

# --- produtos ------------------------------------------------------------------------------------
# prod(id, nome, tipo, marca, setor, nivel, qual, preço, "cor/cor2 cor/cor2", tags, publico, peso)
p = R.prod
p("tee_todo_dia", "Camiseta Todo Dia", "camiseta_basica", "algodao_cru", "camisetas", 4, 1, 39, f"{BRANCO}/{SALVIA} {PRETO}/{CRU} {SALVIA}/{CRU} {ROSE}/{CRU}", "algodao combina_tudo", "todos", peso=9)
p("tee_boa", "Camiseta Algodão Grosso", "camiseta_basica", "algodao_cru", "camisetas", 5, 2, 69, f"{CRU}/{AREIA} {MARINHO}/{CRU} {VINHO}/{CRU}", "algodao resistente", "todos", peso=5)
p("listra_mare", "Listrada Maré", "camiseta_listrada", "algodao_cru", "camisetas", 4, 1, 49, f"{BRANCO}/{MARINHO} {BRANCO}/#D9382E {CRU}/{SALVIA}", "algodao combina_tudo", "todos", peso=6)
p("polo_domingo", "Polo Domingo", "polo", "botao", "camisetas", 4, 2, 79, f"{MARINHO}/{BRANCO} {SALVIA}/{CRU} {VINHO}/{CRU}", "confortavel", peso=5)
p("alcinha_brisa", "Regata Brisa", "regata_alca", "flor_de_chita", "camisetas", 4, 1, 35, f"{ROSE}/{CRU} {BRANCO}/{ROSE} #F2B33D/{CRU}", "leve pra_calor", peso=6)
p("babado_verao", "Blusa Varanda", "blusa_babado", "flor_de_chita", "camisetas", 5, 2, 75, f"{BRANCO}/{ROSE} #E57A4F/{CRU}", "leve pra_calor", peso=4)
p("tee_linho", "Camiseta de Linho", "camiseta_basica", "casa_veludo", "camisetas", 7, 3, 129, f"{CRU}/{AREIA} {SALVIA}/{CRU}", "leve tecido_nobre", peso=3)

p("jeans_reto", "Jeans Reto", "calca_jeans", "pesponto", "calcas", 4, 1, 119, f"{JEANS}/{OURO} #26324A/{OURO}", "resistente combina_tudo", peso=8)
p("jeans_macio", "Jeans Abraço", "calca_jeans", "pesponto", "calcas", 5, 2, 169, f"#6E93BF/{CRU} {PRETO}/{OURO}", "elastico confortavel", peso=6)
p("sarja_passeio", "Sarja Passeio", "calca_sarja", "algodao_cru", "calcas", 4, 1, 99, f"{AREIA}/#8A6B4F {SALVIA}/{CRU} {MARINHO}/{CRU}", "confortavel", peso=5)
p("bermuda_feira", "Bermuda de Feira", "bermuda_jeans", "pesponto", "calcas", 4, 1, 79, f"#6E93BF/{OURO} {JEANS}/{CRU}", "resistente pra_calor", peso=6)
p("bermuda_sarja", "Bermuda Rede e Suco", "bermuda_jeans", "algodao_cru", "calcas", 5, 1, 69, f"{AREIA}/{CRU} {VINHO}/{CRU}", "confortavel pra_calor", peso=4)
p("jeans_oficio", "Jeans Ofício", "calca_jeans", "serra_fria", "calcas", 7, 3, 249, f"#1E2A44/#B8763A", "resistente feito_mao", peso=3)

p("cueca_conforto", "Cueca Conforto", "cueca", "nuvem", "intima", 4, 1, 25, f"{PRETO}/{BRANCO} {MARINHO}/{SALVIA} {BRANCO}/{MARINHO}", "algodao confortavel", peso=7)
p("cueca_sem_costura", "Cueca Sem Costura", "cueca", "nuvem", "intima", 6, 2, 45, f"#5B6470/{SALVIA} {VINHO}/{CRU}", "elastico leve", peso=4)
p("calcinha_algodao", "Calcinha de Algodão", "calcinha", "nuvem", "intima", 4, 1, 19, f"{ROSE}/{BRANCO} {BRANCO}/{ROSE} {SALVIA}/{BRANCO}", "algodao confortavel", peso=7)
p("calcinha_renda", "Calcinha de Renda", "calcinha", "nuvem", "intima", 6, 2, 39, f"{VINHO}/{ROSE} {PRETO}/{ROSE}", "tecido_nobre", peso=4)
p("sutia_dia", "Sutiã Dia Inteiro", "sutia", "nuvem", "intima", 4, 1, 65, f"{ROSE}/{BRANCO} {BRANCO}/{SALVIA}", "sustentacao confortavel", peso=5)
p("sutia_renda", "Sutiã Renda Fina", "sutia", "nuvem", "intima", 6, 2, 119, f"{VINHO}/{ROSE} {PRETO}/{ROSE}", "sustentacao tecido_nobre", peso=3)
p("meia_listra", "Meia Listradinha", "meia_par", "nuvem", "intima", 4, 1, 15, f"{BRANCO}/#D9382E {MARINHO}/{SALVIA} #F2B33D/{MARINHO}", "algodao divertido", "todos", peso=8)
p("meia_la", "Meia de Lã", "meia_par", "serra_fria", "intima", 5, 2, 29, f"{CRU}/#A8563C {VINHO}/{CRU}", "quentinho", "todos", peso=4)
p("pijama_preguica", "Pijama Preguiça", "pijama", "nuvem", "intima", 5, 1, 99, f"#9CC3DE/{BRANCO} {ROSE}/{BRANCO}", "macio confortavel", peso=5)
p("pijama_cetim", "Pijama de Cetim", "pijama", "casa_veludo", "intima", 7, 3, 219, f"{VINHO}/{OURO} {MARINHO}/{CRU}", "tecido_nobre presente", peso=3)

p("saia_giro", "Saia Giro", "saia_rodada", "flor_de_chita", "vestidos", 4, 1, 89, f"{SALVIA}/{CRU} {VINHO}/{ROSE} #F2B33D/{BRANCO}", "leve", peso=5)
p("saia_prega", "Saia Preguinha", "saia_rodada", "botao", "vestidos", 6, 2, 139, f"{MARINHO}/{CRU} {PRETO}/{ROSE}", "nao_amassa", peso=4)
p("vestido_quintal", "Vestido Quintal", "vestido_florido", "flor_de_chita", "vestidos", 4, 1, 129, f"#D9467A/{BRANCO} {SALVIA}/{CRU} {MARINHO}/#F2B33D", "leve pra_calor", peso=7)
p("vestido_feirinha", "Vestido Feirinha", "vestido_florido", "algodao_cru", "vestidos", 6, 2, 179, f"#F2B33D/{BRANCO} #5E9FB8/{CRU}", "algodao leve", peso=4)
p("longo_poente", "Longo Poente", "vestido_longo", "flor_de_chita", "vestidos", 5, 2, 199, f"#E57A4F/{OURO} {SALVIA}/{CRU}", "leve pra_festa", peso=5)
p("longo_noite", "Longo Lua Cheia", "vestido_longo", "casa_veludo", "vestidos", 7, 3, 349, f"{MARINHO}/{CRU} {PRETO}/{ROSE}", "tecido_nobre pra_festa", peso=3)

p("lona_bairro", "Lona de Bairro", "tenis_lona", "passo_manso", "passos", 5, 1, 99, f"#D9382E/{BRANCO} {PRETO}/{BRANCO} {BRANCO}/{SALVIA}", "leve combina_tudo", "todos", peso=7)
p("sandalia_areia", "Sandália Areia", "sandalia", "passo_manso", "passos", 5, 1, 79, f"#A8764A/{OURO} {CRU}/{ROSE}", "leve pra_calor", peso=5)
p("bota_garoa", "Bota Garoa", "bota_cano", "passo_manso", "passos", 6, 2, 219, f"#8A4F2E/{PRETO} {PRETO}/{OURO}", "couro_bom impermeavel", peso=4)
p("cinto_fivela", "Cinto Fivela Larga", "cinto", "pesponto", "passos", 5, 1, 49, f"#8A4F2E/{OURO} {PRETO}/#C9CED6", "couro_bom combina_tudo", peso=6)
p("chapeu_palha", "Chapéu de Palha Fina", "chapeu", "flor_de_chita", "passos", 5, 1, 59, f"#E3C88F/{PRETO} #E3C88F/{ROSE}", "leve pra_calor", peso=4)
p("chapeu_feltro", "Chapéu de Feltro", "chapeu", "serra_fria", "passos", 6, 2, 119, f"#8A6B4F/{PRETO} {VINHO}/{PRETO}", "quentinho", peso=3)
p("sacola_feira", "Bolsa de Pano Feira Boa", "bolsa_pano", "algodao_cru", "passos", 5, 1, 45, f"{CRU}/{SALVIA} {ROSE}/{BRANCO}", "espacoso algodao", "todos", peso=5)
p("oculos_quadra", "Óculos Meio-Dia", "oculos_sol", "pesponto", "passos", 5, 1, 89, f"{PRETO}/{OURO} #8A4F2E/{CRU} {ROSE}/{BRANCO}", "protecao pra_calor", "todos", peso=5)
p("oculos_estrela", "Óculos Estrela de Rua", "oculos_sol", "aurora_joias", "passos", 7, 3, 249, f"{OURO}/{VINHO}", "protecao presente", peso=3)

p("body_sono", "Body Soninho", "body_bebe", "miudinho", "infantil", 6, 1, 39, f"{BRANCO}/#F2B33D #9CC3DE/{BRANCO} {ROSE}/{BRANCO}", "algodao macio", "infantil", peso=6)
p("conjunto_parque", "Conjunto Parquinho", "conjunto_infantil", "miudinho", "infantil", 6, 1, 69, f"#F2B33D/{MARINHO} #5E9FB8/#D9382E {SALVIA}/#E57A4F", "resistente divertido", "infantil", peso=7)
p("conjunto_dino", "Conjunto Dino", "conjunto_infantil", "miudinho", "infantil", 7, 2, 99, f"#5FA85A/#F2B33D #8A6EEA/{SALVIA}", "divertido algodao", "infantil", peso=5)
p("vestidinho_bolo", "Vestidinho de Bolo", "vestido_infantil", "miudinho", "infantil", 6, 1, 79, f"{ROSE}/{BRANCO} #F2B33D/{BRANCO}", "macio presente", "infantil", peso=5)
p("vestidinho_joaninha", "Vestidinho Joaninha", "vestido_infantil", "miudinho", "infantil", 7, 2, 109, f"#D9382E/{PRETO}", "divertido presente", "infantil", peso=4)
p("passinho", "Sapatinho Passinho", "sapatinho", "miudinho", "infantil", 6, 1, 69, f"#5E9FB8/{BRANCO} {ROSE}/{BRANCO}", "leve", "infantil", peso=5)

p("camisa_reuniao", "Camisa Reunião", "camisa_social", "botao", "social", 6, 1, 109, f"{BRANCO}/#DCE9F7 #BFD6EA/{BRANCO} {ROSE}/{BRANCO}", "pra_trabalho", peso=7)
p("camisa_passada", "Camisa Já Passada", "camisa_social", "botao", "social", 7, 2, 179, f"{BRANCO}/{MARINHO} {MARINHO}/{BRANCO}", "pra_trabalho nao_amassa", peso=5)
p("blazer_segunda", "Blazer Segunda-Feira", "blazer", "botao", "social", 6, 2, 289, f"{MARINHO}/{OURO} {AREIA}/#8A4F2E {ROSE}/{CRU}", "pra_trabalho", peso=5)
p("calca_vinco", "Calça Vinco", "calca_social", "botao", "social", 6, 1, 139, f"{PRETO}/{CRU} {MARINHO}/{CRU} #6B6F78/{PRETO}", "pra_trabalho nao_amassa", peso=6)
p("gravata_risca", "Gravata Risca", "gravata", "botao", "social", 6, 1, 45, f"{VINHO}/{CRU} {MARINHO}/{ROSE} {SALVIA}/{MARINHO}", "pra_trabalho presente", peso=5)

p("jaqueta_estrada", "Jaqueta Estrada", "jaqueta_jeans", "pesponto", "casacos", 7, 2, 239, f"{JEANS}/{OURO} {PRETO}/{OURO}", "resistente combina_tudo", peso=5)
p("moletom_sofa", "Moletom Sofá", "moletom", "algodao_cru", "casacos", 7, 1, 139, f"#8C93A3/{BRANCO} {SALVIA}/{CRU} {VINHO}/{CRU}", "quentinho macio", "todos", peso=7)
p("sueter_vo", "Suéter da Vó", "sueter", "serra_fria", "casacos", 7, 2, 189, f"#A8563C/{CRU} {MARINHO}/{BRANCO} {SALVIA}/{CRU}", "quentinho feito_mao", peso=5)
p("sobretudo_garoa", "Sobretudo Garoa", "sobretudo", "serra_fria", "casacos", 7, 2, 389, f"{AREIA}/#8A4F2E {PRETO}/{OURO}", "impermeavel quentinho", peso=4)
p("sobretudo_la", "Sobretudo de Lã Pura", "sobretudo", "casa_veludo", "casacos", 9, 3, 690, f"{VINHO}/{OURO} {CRU}/#8A4F2E", "quentinho tecido_nobre", peso=2)
p("cachecol_serra", "Cachecol da Serra", "cachecol", "serra_fria", "casacos", 7, 1, 59, f"#A8563C/{CRU} {SALVIA}/{VINHO} {MARINHO}/{ROSE}", "quentinho presente", "todos", peso=5)

p("gala_rubi", "Gala Rubi", "vestido_gala", "casa_veludo", "premium", 8, 2, 890, f"#A3203F/{OURO} #1F6B5A/{OURO}", "pra_festa tecido_nobre", peso=4)
p("gala_estrela", "Gala Mil Estrelas", "vestido_gala", "casa_veludo", "premium", 10, 3, 1690, f"#232447/{OURO} {PRETO}/#C9CED6", "pra_festa edicao_limitada", peso=2)
p("terno_medida", "Terno Sob Medida", "terno", "casa_veludo", "premium", 8, 2, 990, f"{MARINHO}/{VINHO} #3A3D45/{SALVIA}", "pra_festa tecido_nobre", peso=4)
p("terno_noivo", "Terno Dia do Sim", "terno", "casa_veludo", "premium", 9, 3, 1490, f"{CRU}/{ROSE} {PRETO}/{OURO}", "pra_festa edicao_limitada", peso=2)
p("salto_baile", "Salto Baile", "salto_festa", "passo_manso", "premium", 8, 2, 379, f"#A3203F/{OURO} {PRETO}/{OURO} #D9C2A0/{OURO}", "pra_festa", peso=4)
p("sapato_espelho", "Sapato Espelho", "sapato_couro", "passo_manso", "premium", 8, 2, 429, f"#5A2E1C/{PRETO} {PRETO}/{PRETO}", "couro_bom feito_mao", peso=4)
p("bolsa_clique", "Bolsa Clique", "bolsa_couro", "casa_veludo", "premium", 8, 2, 690, f"#A3203F/{OURO} {PRETO}/{OURO} #B8763A/{OURO}", "couro_bom feito_mao", peso=4)
p("bolsa_herdeira", "Bolsa Herdeira", "bolsa_couro", "casa_veludo", "premium", 10, 3, 1890, f"{CRU}/{OURO} #1F6B5A/{OURO}", "couro_bom edicao_limitada", peso=2)
p("colar_gota", "Colar Gota", "colar", "aurora_joias", "premium", 8, 2, 590, f"{OURO}/#2FA98C {OURO}/#A3203F", "brilha_muito presente", peso=3)
p("colar_perola", "Colar de Pérolas", "colar", "aurora_joias", "premium", 9, 3, 980, f"{BRANCO}/{OURO}", "brilha_muito presente", peso=2)
p("anel_promessa", "Anel Promessa", "anel", "aurora_joias", "premium", 8, 3, 1290, f"{OURO}/#BFE6EE {OURO}/#A3203F", "brilha_muito presente", peso=3)
p("perfume_jardim", "Perfume Jardim de Vó", "perfume", "aurora_joias", "premium", 8, 1, 189, f"{ROSE}/{OURO} {SALVIA}/{OURO}", "perfumado presente", "todos", peso=5)
p("perfume_meia_noite", "Perfume Meia-Noite e Pouco", "perfume", "casa_veludo", "premium", 9, 3, 420, f"#3B2A6B/{OURO}", "perfumado presente", peso=3)

# --- fornecedores (id, nome, nível, prazo, mult, mínimo, frete, pechincha, cor, marcas) -------------
R.fornecedor("polo_da_linha", "Polo da Linha", 4, 1, 1.0, 0, 15, .10, "#5FA08A", "algodao_cru pesponto flor_de_chita nuvem botao miudinho passo_manso")
R.fornecedor("costura_ja", "Costura Já", 4, 0, 1.16, 0, 25, .04, "#D9467A", "*")
R.fornecedor("fardo_bom", "Fardo Bom Atacado", 5, 2, .84, 600, 0, .06, "#3E5C8A", "algodao_cru pesponto nuvem miudinho")
R.fornecedor("pe_no_chao", "Pé no Chão Calçados", 5, 1, .93, 250, 15, .08, "#8A6B4F", "passo_manso miudinho pesponto")
R.fornecedor("la_e_cia", "Lã & Companhia", 6, 2, .94, 300, 15, .09, "#A8563C", "serra_fria botao nuvem")
R.fornecedor("alto_padrao", "Alto Padrão Importação", 7, 3, 1.0, 900, 40, .12, "#7C2F45", "casa_veludo aurora_joias serra_fria")

# --- fregueses -----------------------------------------------------------------------------------
R.perfil("familia_toda", ("Quem veste a família toda", "Shopping for the family", "Quien viste a la familia"),
         ("Lista na mão, três tamanhos diferentes e hora pra buscar na escola.", "List in hand, three sizes to match and a school run to make.", "Lista en mano, tres tallas distintas y hora de buscar en la escuela."),
         peso=6, setores={"camisetas": 4, "intima": 4, "infantil": 5, "calcas": 2}, gosto=1.2, preco=1.4, ajuda=.4, itens=2.8, paciencia=55)
R.perfil("primeiro_emprego", ("Primeiro emprego", "First job", "Primer empleo"),
         ("Começa segunda. Precisa parecer que já trabalha há anos.", "Starts Monday. Needs to look like a seasoned pro.", "Empieza el lunes. Tiene que parecer que trabaja hace años."),
         peso=4, setores={"social": 8, "calcas": 2, "passos": 2}, gosto=1.6, preco=1.1, ajuda=.75, itens=2.2, paciencia=60)
R.perfil("ama_moda", ("Quem ama moda", "Fashion lover", "Amante de la moda"),
         ("Combina antes de escolher. Capriche na arrumação das araras.", "Matches before choosing. Keep the racks looking sharp.", "Combina antes de elegir. Cuida el orden de los percheros."),
         peso=4, setores={"vestidos": 5, "passos": 4, "camisetas": 2, "casacos": 2}, gosto=2.6, preco=.7, ajuda=.35, itens=2.3, paciencia=70)
R.perfil("convite_casamento", ("Convite de casamento", "Wedding guest", "Invitación de boda"),
         ("A festa é sábado e o armário não ajudou.", "The party is Saturday and the closet was no help.", "La fiesta es el sábado y el ropero no ayudó."),
         peso=3, setores={"premium": 5, "vestidos": 4, "social": 4}, gosto=2.2, preco=.6, ajuda=.85, itens=1.7, paciencia=70)
R.perfil("cliente_vip", ("Cliente premium", "Premium customer", "Cliente premium"),
         ("Entra devagar, olha a vitrine e quer ser bem atendido.", "Walks in slowly, studies the window and expects great service.", "Entra despacio, mira la vidriera y espera buena atención."),
         peso=2, setores={"premium": 9, "casacos": 1}, gosto=2.8, preco=.3, ajuda=.9, itens=1.5, paciencia=75)
R.perfil("garimpo", ("Garimpo de promoção", "Bargain hunter", "Buscador de ofertas"),
         ("Vai direto na banca de ofertas e sai sorrindo.", "Heads straight for the sale bin and leaves smiling.", "Va directo a las ofertas y sale sonriendo."),
         peso=5, setores={"camisetas": 4, "calcas": 3, "intima": 2, "infantil": 1}, gosto=.8, preco=2.0, ajuda=.2, itens=2.0, paciencia=60)
R.perfil("friorento", ("Friorento(a)", "Always cold", "Friolento(a)"),
         ("Está de casaco e quer outro casaco.", "Wearing a coat, looking for another coat.", "Lleva abrigo y quiere otro abrigo."),
         peso=3, setores={"casacos": 7, "intima": 3, "camisetas": 1}, gosto=1.7, preco=.9, ajuda=.4, itens=1.8, paciencia=60)
R.perfil("pe_direito", ("Quem veio pelo sapato", "Here for the shoes", "Quien vino por el zapato"),
         ("Quer provar três pares. Leva um, com sorte dois.", "Wants to try three pairs. Buys one, two if you're lucky.", "Quiere probar tres pares. Lleva uno, con suerte dos."),
         peso=3, setores={"passos": 8, "premium": 1}, gosto=1.7, preco=1.0, ajuda=.6, itens=1.5, paciencia=60)

for k, v in {
    "combina_tudo": ("Combina com tudo", "Goes with anything", "Va con todo"), "pra_calor": ("Bom pro calor", "Great for hot days", "Ideal para el calor"),
    "tecido_nobre": ("Tecido nobre", "Fine fabric", "Tela fina"), "feito_mao": ("Feito à mão", "Handmade", "Hecho a mano"), "quentinho": ("Quentinho", "Nice and warm", "Calentito"),
    "divertido": ("Divertido", "Fun", "Divertido"), "nao_amassa": ("Não amassa", "Wrinkle free", "No se arruga"), "pra_festa": ("Pra festa", "Party ready", "Para fiesta"),
    "pra_trabalho": ("Pro trabalho", "For work", "Para el trabajo"), "couro_bom": ("Couro de verdade", "Real leather", "Cuero de verdad"),
    "brilha_muito": ("Brilha de longe", "Sparkles from afar", "Brilla de lejos"), "perfumado": ("Cheiro que fica", "Long lasting scent", "Aroma que perdura"),
}.items():
    R.texto("vtag_" + k, v)

# --- móveis --------------------------------------------------------------------------------------
R.expositor("arara_parede", [1.6, 1.8, .45], 210, ("Armário aberto", "Open wardrobe", "Armario abierto"), ["cabide"], [[x, 1.36, .02, 0] for x in espalhar(4, 1.46)], "arara")
R.expositor("arara_redonda", [1.3, 1.25, 1.3], 190, ("Arara redonda", "Round rack", "Perchero redondo"), ["cabide"], [[0, 1.12, .36, 0], [.36, 1.12, 0, 90], [0, 1.12, -.36, 180], [-.36, 1.12, 0, 270]], "arara")
R.expositor("gaveteiro_intima", [1.4, .95, .6], 180, ("Gaveteiro de moda íntima", "Underwear dresser", "Cajonera de ropa interior"), ["intima"], grade(espalhar(4, 1.3), [.80, .56], [-.12, .14]), "fundo")
R.expositor("nicho_bolsas", [1.6, 1.75, .4], 240, ("Nichos de bolsas e chapéus", "Bag and hat niches", "Nichos de carteras y sombreros"), ["bolsa"], grade(espalhar(3, 1.5), [1.22, .66, .10], .04), "fila", nivel=5)
R.expositor("arara_luxo", [1.5, 1.6, .5], 420, ("Arara de latão", "Brass rack", "Perchero de latón"), ["luxo"], [[x, 1.36, 0, 0] for x in espalhar(3, 1.2)], "arara", charme=10, nivel=7)
R.expositor("manequim_luxo", [.55, 1.6, .55], 340, ("Busto de ateliê", "Atelier dress form", "Busto de atelier"), ["luxo"], [[0, 1.32, 0, 0]], "um", amostra=True, charme=10, nivel=7)
R.expositor("vitrine_joias", [1.2, 1.0, .5], 460, ("Vitrine de joias", "Jewelry case", "Vitrina de joyas"), ["vidro"], grade(espalhar(4, 1.06), [.74], .02), "fila", charme=8, nivel=6)
R.movel("balcao_roupas", [2.1, .7, .8], 340, ("Balcão da loja de roupas", "Clothing store counter", "Mostrador de la tienda de ropa"), papel="balcao", interagivel=False, superficie=True,
        pontos={"ponto_pedido": [0, 0, 1.1], "ponto_cliente": [0, 0, .9]})
R.enfeite("espelho_triplo", [1.5, 1.85, .55], 340, ("Espelho de três folhas", "Three-way mirror", "Espejo de tres hojas"), 16, papel="espelho", nivel=5)
R.enfeite("poltrona_prova", [.85, .85, .8], 190, ("Poltrona de veludo", "Velvet armchair", "Sillón de terciopelo"), 14)
R.enfeite("tapete_oval", [2.4, .02, 1.6], 140, ("Tapete oval", "Oval rug", "Alfombra ovalada"), bloqueia=False, caixa="m")
R.enfeite("vaso_costela", [.7, 1.35, .7], 90, ("Vaso de costela-de-adão", "Monstera plant", "Maceta de costilla de Adán"), 10)
R.enfeite("quadro_moda", [.9, 1.2, .06], 80, ("Quadro de croqui", "Fashion sketch print", "Cuadro de boceto"), parede=1.1)
R.enfeite("neon_cabide", [1.2, .7, .08], 180, ("Neon de cabide", "Hanger neon", "Neón de percha"), 14, parede=1.8)
R.letreiro("#7FA287", ("Letreiro da loja de roupas", "Clothing store sign", "Letrero de la tienda de ropa"))
COMPARTILHA = ["painel_camisas", "arara", "mesa_dobrados", "manequim", "parede_calcados", "expositor_ganchos", "vitrine_vidro", "caixote_ofertas", "provador", "espelho_loja",
               "banco_prova", "estante_estoque", "caixa_expresso", "placa_setor"]

# --- plantas -------------------------------------------------------------------------------------
# A bancada de serviço fica encostada na parede do depósito, ao lado da porta dele, com a frente (+Z) livre.
P0 = (3.0, [
    ("balcao_roupas", 3.3, 2.7, -90), ("caixa_registradora", 3.3, 3.1, -90),
    ("painel_camisas", -3.4, -1.5), ("arara_parede", -1.5, -1.46), ("bancada_servico", .9, -1.25), ("neon_cabide", .9, -1.68),
    ("arara_parede", -4.26, 1.3, 90), ("arara_parede", -4.26, 3.1, 90), ("expositor_ganchos", -4.33, 4.8, 90),
    ("gaveteiro_intima", -1.7, 1.3), ("mesa_dobrados", -1.7, 2.9), ("arara_redonda", -1.7, 4.7), ("nicho_bolsas", 4.28, .3, -90),
    ("provador", 3.9, 6.35, -90), ("espelho_loja", 4.35, 5.3, -90), ("tapete_oval", 2.2, 5.2), ("poltrona_prova", 2.0, 4.8, 20), ("quadro_moda", 4.45, 2.7, -90),
    ("manequim", 2.1, 6.4), ("manequim", -2.1, 6.4), ("vaso_costela", -4.05, 6.4),
    ("estante_estoque", -3.6, -3.7), ("estante_estoque", -1.9, -3.7), ("estante_estoque", -.2, -3.7), ("mesa_computador", 1.7, -3.65), ("suporte_vassoura", 4.2, -2.15)])
P1 = (4.0, [
    ("balcao_roupas", 4.3, 2.9, -90), ("caixa_registradora", 4.3, 3.3, -90),
    ("parede_calcados", -4.4, -1.5), ("painel_camisas", -2.3, -1.5), ("arara_parede", -.4, -1.46), ("bancada_servico", 1.9, -1.25), ("neon_cabide", 1.9, -1.68),
    ("banco_prova", -4.3, .5, 180), ("arara_parede", -5.26, 2.0, 90), ("arara_parede", -5.26, 3.8, 90), ("expositor_ganchos", -5.33, 5.5, 90), ("vaso_costela", -5.0, 6.55),
    ("gaveteiro_intima", -1.0, 1.5), ("mesa_dobrados", -3.0, 2.3), ("arara_redonda", -3.0, 4.3), ("arara_redonda", -.9, 3.6), ("nicho_bolsas", 5.28, .3, -90),
    ("provador", 4.9, 6.35, -90), ("provador", 4.9, 5.1, -90), ("tapete_oval", 2.4, 4.9), ("poltrona_prova", 2.0, 4.6, 25), ("espelho_loja", 3.5, 6.8, 180), ("quadro_moda", 5.45, 2.9, -90),
    ("manequim", 2.0, 6.4), ("manequim", -2.1, 6.4), ("manequim", -3.0, 6.4),
    ("estante_estoque", -4.6, -4.7), ("estante_estoque", -2.9, -4.7), ("estante_estoque", -1.2, -4.7), ("estante_estoque", .5, -4.7), ("mesa_computador", 2.4, -4.65), ("suporte_vassoura", 5.2, -2.15)])
P2 = (6.0, [
    ("balcao_roupas", 6.2, 2.4, -90), ("caixa_registradora", 6.2, 2.8, -90), ("caixa_expresso", 6.2, 4.6, -90),
    ("parede_calcados", -6.4, -1.5), ("parede_calcados", -4.3, -1.5), ("painel_camisas", -2.2, -1.5), ("painel_camisas", -.1, -1.5), ("arara_parede", 1.8, -1.46), ("bancada_servico", 3.8, -1.25), ("neon_cabide", 3.8, -1.68),
    ("banco_prova", -6.3, .6, 180), ("banco_prova", -4.4, .6, 180), ("arara_parede", -7.26, 2.2, 90), ("arara_parede", -7.26, 4.0, 90), ("nicho_bolsas", -7.28, 5.8, 90),
    ("gaveteiro_intima", -5.0, 2.5), ("gaveteiro_intima", -3.1, 2.5), ("mesa_dobrados", -5.0, 4.3), ("mesa_dobrados", -3.1, 4.3), ("arara_redonda", -1.0, 2.3), ("arara_redonda", -1.0, 4.3), ("expositor_ganchos", 7.33, .1, -90),
    ("tapete_oval", 3.0, 2.6), ("arara_luxo", 2.0, 1.0), ("arara_luxo", 4.0, 1.0), ("vitrine_joias", 2.2, 3.0), ("vitrine_joias", 3.8, 3.0), ("nicho_bolsas", 3.0, 3.6, 180),
    ("manequim_luxo", 2.1, 6.3), ("manequim_luxo", 3.0, 6.3), ("poltrona_prova", 2.4, 4.9, 160), ("espelho_triplo", 4.3, 6.6, 180), ("provador", 5.7, 6.35, 180), ("provador", 6.9, 6.35, -90),
    ("manequim", -2.1, 6.4), ("manequim", -3.0, 6.4), ("manequim", -3.9, 6.4), ("vaso_costela", -5.6, 6.5), ("quadro_moda", 7.45, 2.4, -90),
    ("estante_estoque", -6.6, -5.7), ("estante_estoque", -4.9, -5.7), ("estante_estoque", -3.2, -5.7), ("estante_estoque", -1.5, -5.7), ("estante_estoque", .2, -5.7), ("estante_estoque", 1.9, -5.7),
    ("mesa_computador", 4.0, -5.65), ("suporte_vassoura", 7.2, -2.15)])

# --- textos do ramo ------------------------------------------------------------------------------
for k, v in {
    "ramo_roupas": ("Loja de roupas", "Clothing store", "Tienda de ropa"),
    "ramo_roupas_desc": ("Da camiseta básica ao vestido de gala. Tamanho certo, provador livre e um setor premium que paga o mês.",
                         "From basic tees to evening gowns. The right size, a free fitting room and a premium section that pays the bills.",
                         "De la camiseta básica al vestido de gala. Talla justa, probador libre y un sector premium que paga el mes."),
    "unidade_filial_roupas": ("Moda {bairro}", "{bairro} Fashion", "Moda {bairro}"),
    "letreiro_roupas": ("IMPÉRIO DA MODA", "FASHION EMPIRE", "IMPERIO DE LA MODA"),
    "porte_roupa_bairro": ("Loja de roupas de bairro", "Neighborhood clothing store", "Tienda de ropa de barrio"),
    "porte_roupa_bairro_desc": ("Araras cheias, um provador e muita conversa boa. Ótima pra aprender o ramo.", "Full racks, one fitting room and plenty of good chat. Great for learning the trade.", "Percheros llenos, un probador y mucha charla. Ideal para aprender el rubro."),
    "porte_roupa_avenida": ("Loja de roupas de avenida", "Main street clothing store", "Tienda de ropa de avenida"),
    "porte_roupa_avenida_desc": ("Parede de calçados, dois provadores e manequins na vitrine.", "A shoe wall, two fitting rooms and mannequins in the window.", "Pared de calzado, dos probadores y maniquíes en la vidriera."),
    "porte_roupa_mega": ("Casa de moda", "Fashion house", "Casa de moda"),
    "porte_roupa_mega_desc": ("Todos os setores e um salão premium de latão e veludo. Precisa de equipe.", "Every section plus a premium lounge in brass and velvet. Needs a team.", "Todos los sectores y un salón premium de latón y terciopelo. Necesita equipo."),
    "reforma_roupas": ("Ateliê", "Atelier", "Atelier"),
    "carga_dica_roupas_1": ("tamanho M acaba primeiro: olhe a grade antes de fechar o pedido.", "size M runs out first: check the size run before ordering.", "la talla M se acaba primero: mira las tallas antes de pedir."),
    "carga_dica_roupas_2": ("provador ocupado demais espanta freguês. Dois já mudam o dia.", "a busy fitting room scares customers off. A second one changes the day.", "un probador siempre ocupado espanta clientes. Con dos cambia el día."),
    "carga_dica_roupas_3": ("manequim vestido vende a roupa que está nele.", "a dressed mannequin sells what it's wearing.", "un maniquí vestido vende lo que lleva puesto."),
    "mini_of_esfregar_ferro": ("Passar roupa", "Ironing", "Planchar"),
    "mini_of_esfregar_ferro_dica": ("Passe o ferro nos amassados até a roupa ficar lisinha.", "Run the iron over the creases until it's smooth.", "Pasa la plancha por las arrugas hasta que quede lisa."),
    "mini_of_esfregar_graxa": ("Engraxar", "Shoe shine", "Lustrar"),
    "mini_of_esfregar_graxa_dica": ("Escove o couro até brilhar.", "Brush the leather until it shines.", "Cepilla el cuero hasta que brille."),
    "lab_ramo_roupas": ("Dobrar, passar, ajustar e o setor de luxo", "Fold, iron, alter and the luxury section", "Doblar, planchar, ajustar y el sector de lujo"),
}.items():
    R.texto(k, v)

if __name__ == "__main__":
    numeros = json.load(open(RAIZ + "/data/varejo/esportes.json", encoding="utf-8"))["numeros"]
    numeros.update(ritmo=13.0, demanda=.61)
    R.gravar("Loja de roupas (fontes_dados/roupas.py): mesma forma de data/varejo/esportes.json. Marcas inventadas.",
             {"setores": ["camisetas", "calcas", "intima"], "verba": 1900, "vitrine": ["gala_rubi", "terno_medida", "anel_promessa", "bolsa_clique", "terno_noivo", "gala_estrela"]},
             {"unico": {"U": 1}, "pmg": {"P": 3, "M": 4, "G": 3}, "roupa": {"P": 2, "M": 4, "G": 3, "GG": 2}, "calcado": {"34": 1, "36": 2, "38": 3, "40": 4, "42": 3, "44": 1},
              "infantil": {"2": 2, "4": 3, "6": 3, "8": 2}, "pezinho": {"24": 2, "26": 3, "28": 3, "30": 2}},
             numeros, COMPARTILHA, [R.planta(i, *pl) for i, pl in enumerate((P0, P1, P2))], ({}, {"preco": 2300, "nivel": 5}, {"preco": 5000, "nivel": 7}))
