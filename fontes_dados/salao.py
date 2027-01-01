#!/usr/bin/env python3
"""Salão de beleza e estética: catálogo, estações, serviços, plantas e textos do ramo. Uso: python3 fontes_dados/salao.py
Aqui o coração é o serviço: cada estação (cadeira, lavatório, maca...) abre os dela, em data/servicos/salao.json; a prateleira ajuda.
Tatuagem, piercing e estética são de brincadeira: desenho num braço de boneco e joia que gruda por ímã num molde. Marcas inventadas."""
import json
import salao_cabelo
import salao_higiene
import salao_unhas
import salao_servicos
from ramo_varejo import RAIZ, Ramo, espalhar, grade

R = Ramo("salao", {"frasco": 5, "esmalte": 6, "gancho": 6, "vidro": 3}, {"pintura": "tinta/creme", "detalhe": "tinta/vinho"})
R.pintura, R.piso = "pessego", "hexagono"
PESSEGO, VINHO, OURO, MENTA, CREME, ESCURO = "#F4BE98", "#7A2A3F", "#D9A441", "#A9D8C2", "#FFF3E6", "#33303A"

R.marcas = {"brisa": ("Brisa Capilar", "#6FAE95"), "cachola": ("Cachola", "#E59E74"), "vidrinho": ("Vidrinho", "#C8433B"), "ninho": ("Ninho de Calma", "#A9D8C2"),
            "sol_posto": ("Sol Posto", "#D9A441"), "traco_fino": ("Traço Fino", "#7A2A3F")}

R.setor("cabelo", 7, 0, "#E59E74", ("Cabelo", "Hair care", "Cabello"))
R.setor("unhas", 7, 0, "#C8433B", ("Unhas", "Nails", "Uñas"))
R.setor("bemestar", 8, 350, "#6FAE95", ("Bem-estar", "Wellness", "Bienestar"))
R.setor("estilo", 9, 700, "#7A2A3F", ("Estilo", "Style", "Estilo"))

t = R.tipo
t("frasco_xampu", "frasco", "beleza", ("Frasco com válvula", "Pump bottle", "Frasco con válvula"),
  ("Uma apertada resolve. Duas viram festa de espuma.", "One pump does it. Two is a foam party.", "Una presión alcanza. Dos es fiesta de espuma."), cap=5)
t("pote_creme", "frasco", "beleza", ("Pote de creme", "Cream jar", "Pote de crema"),
  ("O cabelo pede, a mão agradece.", "Your hair asks for it, your hands say thanks.", "El pelo lo pide, las manos lo agradecen."), cap=5)
t("oleo_capilar", "frasco", "beleza", ("Óleo com conta-gotas", "Dropper oil", "Aceite con gotero"),
  ("Três gotas e o espelho elogia.", "Three drops and the mirror pays a compliment.", "Tres gotas y el espejo te elogia."), cap=6)
t("caixa_tintura", "frasco", "beleza", ("Tinta de cabelo", "Hair color", "Tintura"),
  ("A cor da caixa promete, a do espelho confirma.", "The box makes a promise, the mirror keeps it.", "La caja promete, el espejo cumple."), cap=6)
t("secador_mao", "frasco", "aparelhos", ("Secador de mão", "Hair dryer", "Secador de mano"),
  ("Vento quente, morno e o de cantar fingindo microfone.", "Hot air, warm air and the karaoke setting.", "Aire caliente, tibio y modo micrófono."), cap=2, vol=2)
t("vela_aroma", "frasco", "bem_estar", ("Vela aromática", "Scented candle", "Vela aromática"),
  ("Acende e a sala fica com cheiro de folga.", "Light it and the room smells like a day off.", "La enciendes y la sala huele a día libre."), cap=5)
t("sais_banho", "frasco", "bem_estar", ("Sais de banho", "Bath salts", "Sales de baño"),
  ("Transforma chuveiro em saudade de banheira.", "Makes you wish the shower were a tub.", "Hace que extrañes la bañera."), cap=5)
t("roupao_rolo", "frasco", "bem_estar", ("Roupão enrolado", "Rolled bathrobe", "Bata enrollada"),
  ("Um abraço de algodão com bolso.", "A cotton hug with pockets.", "Un abrazo de algodón con bolsillos."), cap=2, vol=2)
t("esmalte_vidro", "esmalte", "beleza", ("Esmalte", "Nail polish", "Esmalte"),
  ("Cabe no bolso e muda o dia.", "Fits in a pocket and changes the day.", "Cabe en el bolsillo y cambia el día."), cap=8)
t("escova_cabelo", "gancho", "beleza", ("Escova de cabelo", "Hairbrush", "Cepillo de pelo"),
  ("Desfaz nó, não desfaz amizade.", "Undoes knots, not friendships.", "Deshace nudos, no amistades."), cap=6)
t("kit_pentes", "gancho", "beleza", ("Kit de pentes", "Comb set", "Kit de peines"),
  ("Um fino, um largo e nenhum perdido. Por enquanto.", "One fine, one wide, none lost. For now.", "Uno fino, uno ancho y ninguno perdido. Por ahora."), cap=6)
t("kit_lixas", "gancho", "beleza", ("Kit de lixas", "Nail file set", "Kit de limas"),
  ("Lixa fina, média e a que some na bolsa.", "Fine, medium and the one that vanishes in your bag.", "Lima fina, media y la que se pierde en el bolso."), cap=6)
t("unhas_postica", "gancho", "beleza", ("Unhas adesivas", "Press-on nails", "Uñas adhesivas"),
  ("Dez minutos e parece hora marcada.", "Ten minutes and it looks like an appointment.", "Diez minutos y parece turno reservado."), cap=6)
t("presilhas", "gancho", "acessorios", ("Cartela de presilhas", "Hair clip card", "Set de hebillas"),
  ("Some uma por semana. Por isso vêm três.", "One goes missing every week. That's why there are three.", "Se pierde una por semana. Por eso vienen tres."), cap=6)
t("mascara_sache", "gancho", "bem_estar", ("Máscara facial", "Face mask", "Mascarilla facial"),
  ("Quinze minutos de panda e a pele sorri.", "Fifteen minutes as a panda and your skin smiles.", "Quince minutos de panda y la piel sonríe."), cap=8)
t("tatuagem_adesiva", "gancho", "acessorios", ("Tatuagem adesiva", "Temporary tattoo", "Tatuaje adhesivo"),
  ("Coragem que sai no banho.", "Courage that washes off.", "Valentía que se va con el agua."), cap=8)
t("touca_cetim", "gancho", "acessorios", ("Touca de cetim", "Satin bonnet", "Gorro de satén"),
  ("O cacho dorme de luxo e acorda pronto.", "Curls sleep in luxury and wake up ready.", "El rizo duerme de lujo y despierta listo."), cap=5)
t("joia_argola", "vidro", "acessorios", ("Argolinha", "Little hoop", "Argollita"),
  ("Pequena, brilhante e cheia de opinião.", "Small, shiny and full of opinions.", "Pequeña, brillante y con mucha opinión."), cap=4)

# prod(id, nome, tipo, marca, setor, nivel, qual, preço, "cor/cor2 ...", tags, publico, peso)
p = R.prod
p("xampu_brisa", "Xampu Brisa", "frasco_xampu", "brisa", "cabelo", 7, 1, 28, f"{MENTA}/{CREME} {PESSEGO}/{CREME}", "limpa_leve", "todos", peso=8)
p("xampu_cachos", "Xampu Cacho Feliz", "frasco_xampu", "cachola", "cabelo", 7, 2, 39, f"#E59E74/{CREME} #8E5BA6/{CREME}", "pra_cachos cheirinho", "todos", peso=6)
p("creme_ninho", "Creme de Hidratar", "pote_creme", "brisa", "cabelo", 7, 1, 34, f"{CREME}/#6FAE95 {PESSEGO}/{VINHO}", "hidrata", "todos", peso=7)
p("creme_nuvem", "Creme Nuvem de Manteiga", "pote_creme", "cachola", "cabelo", 9, 3, 69, f"#F0D9A8/{OURO}", "hidrata pra_cachos", peso=3)
p("oleo_tres_gotas", "Óleo Três Gotas", "oleo_capilar", "sol_posto", "cabelo", 8, 2, 52, f"{OURO}/{ESCURO} #B5713C/{CREME}", "brilha hidrata", peso=5)
p("tinta_vinho", "Tinta Tom de Festa", "caixa_tintura", "sol_posto", "cabelo", 7, 1, 32, f"{VINHO}/{CREME} #8A4F2E/{CREME} {OURO}/{CREME}", "cor_viva", peso=5)
p("tinta_fantasia", "Tinta Arco-Íris", "caixa_tintura", "sol_posto", "cabelo", 9, 2, 48, f"#4FA39A/{CREME} #8E5BA6/{CREME} #5B7BD0/{CREME}", "cor_viva divertido", peso=4)
p("secador_ventania", "Secador Ventania", "secador_mao", "brisa", "cabelo", 9, 2, 189, f"{VINHO}/{ESCURO} {MENTA}/{ESCURO}", "profissional seca_rapido", peso=3)
p("escova_macia", "Escova Desfaz Nó", "escova_cabelo", "brisa", "cabelo", 7, 1, 29, f"{PESSEGO}/{ESCURO} {MENTA}/{ESCURO}", "macio pratico", "todos", peso=6)
p("pentes_dupla", "Dupla de Pentes", "kit_pentes", "cachola", "cabelo", 7, 1, 18, f"{OURO}/{VINHO}", "pratico", "todos", peso=5)
p("presilha_laco", "Presilhas de Lacinho", "presilhas", "cachola", "cabelo", 7, 1, 16, f"{VINHO}/{PESSEGO} {OURO}/{MENTA}", "divertido", "todos", peso=6)

p("esmalte_dia", "Esmalte do Dia", "esmalte_vidro", "vidrinho", "unhas", 7, 1, 12, f"#C8433B/{ESCURO} #E8896B/{ESCURO} {CREME}/{ESCURO}", "cor_viva seca_rapido", "todos", peso=9)
p("esmalte_noite", "Esmalte de Vitrine", "esmalte_vidro", "vidrinho", "unhas", 7, 2, 19, f"{VINHO}/{OURO} #3D6E8C/{OURO} #4F9379/{OURO}", "cor_viva brilha", peso=7)
p("esmalte_glitter", "Esmalte Chuva de Estrela", "esmalte_vidro", "sol_posto", "unhas", 9, 3, 34, f"{OURO}/{CREME} #8E5BA6/{CREME}", "brilha divertido", peso=4)
p("lixas_trio", "Trio de Lixas", "kit_lixas", "vidrinho", "unhas", 7, 1, 14, f"{PESSEGO}/{MENTA} {OURO}/{VINHO}", "pratico", "todos", peso=6)
p("unha_pronta", "Unha Pronta", "unhas_postica", "vidrinho", "unhas", 8, 2, 36, f"#C8433B/{CREME} {MENTA}/{OURO}", "pratico divertido", peso=5)
p("creme_maos", "Creme Mão de Veludo", "pote_creme", "ninho", "unhas", 8, 2, 32, f"{PESSEGO}/{CREME}", "hidrata cheirinho", "todos", peso=5)

p("vela_folga", "Vela Dia de Folga", "vela_aroma", "ninho", "bemestar", 8, 1, 39, f"{MENTA}/{CREME} {PESSEGO}/{VINHO}", "cheirinho relaxa", peso=6)
p("sais_mare", "Sais Maré Mansa", "sais_banho", "ninho", "bemestar", 8, 1, 42, f"#8FD3DE/{CREME} {PESSEGO}/{CREME}", "relaxa cheirinho", peso=5)
p("mascara_panda", "Máscara do Panda", "mascara_sache", "ninho", "bemestar", 8, 1, 15, f"{MENTA}/{CREME} {PESSEGO}/{CREME}", "hidrata divertido", "todos", peso=7)
p("oleo_massagem", "Óleo de Massagem", "oleo_capilar", "ninho", "bemestar", 9, 2, 58, f"#E8D9A8/{MENTA}", "relaxa cheirinho", peso=4)
p("roupao_domingo", "Roupão de Domingo", "roupao_rolo", "ninho", "bemestar", 10, 2, 149, f"{CREME}/{OURO} {MENTA}/{CREME}", "macio relaxa", peso=3)

p("tattoo_folha", "Tatuagem Adesiva: jardim", "tatuagem_adesiva", "traco_fino", "estilo", 9, 1, 14, f"#4F9379/{OURO} {VINHO}/{OURO}", "divertido", "todos", peso=6)
p("touca_sono", "Touca Sono de Cacho", "touca_cetim", "cachola", "estilo", 9, 2, 44, f"{VINHO}/{OURO} #3D6E8C/{CREME}", "pra_cachos macio", peso=4)
p("argola_sol", "Argolinha Solzinho", "joia_argola", "traco_fino", "estilo", 9, 2, 89, f"{OURO}/{VINHO} #C3C9CF/{VINHO}", "brilha", peso=4)
p("argola_gema", "Argolinha Gota de Gema", "joia_argola", "traco_fino", "estilo", 11, 3, 179, f"{OURO}/{ESCURO}", "brilha edicao_limitada", peso=2)

R.fornecedor("distribuidora_brisa", "Distribuidora Brisa", 7, 1, 1.0, 0, 12, .10, "#6FAE95", "*")
R.fornecedor("beleza_ja", "Beleza Já", 7, 0, 1.16, 0, 22, .04, "#E59E74", "*")
R.fornecedor("atacado_cachos", "Atacado dos Cachos", 8, 2, .84, 400, 0, .06, "#7A2A3F", "brisa cachola vidrinho sol_posto")
R.fornecedor("atelie_ouro", "Ateliê Ouro & Calma", 9, 2, .92, 300, 18, .10, "#D9A441", "ninho traco_fino sol_posto")

R.perfil("dia_de_beleza", ("Dia de beleza", "Beauty day", "Día de belleza"),
         ("Tirou a tarde só pra isso. Quer sair com tudo novo.", "Took the whole afternoon off. Wants to leave brand new.", "Se tomó toda la tarde. Quiere salir como nueva."),
         peso=5, setores={"cabelo": 4, "unhas": 4, "bemestar": 3}, gosto=1.8, preco=.9, ajuda=.35, itens=2.2, paciencia=80)
R.perfil("cacheada", ("Dona dos cachos", "Curl keeper", "Dueña de los rizos"),
         ("Conhece cada creme pelo nome e o cacho dela tem agenda.", "Knows every cream by name. Her curls have a schedule.", "Conoce cada crema por su nombre y sus rizos tienen agenda."),
         peso=4, setores={"cabelo": 8, "estilo": 2}, gosto=2.2, preco=.8, ajuda=.3, itens=2.0, paciencia=75)
R.perfil("pressa_do_almoco", ("Pressa do almoço", "Lunch break rush", "Apuro del almuerzo"),
         ("Tem quarenta minutos e meia lista. Seja rápido e certeiro.", "Forty minutes and half a list. Be quick and precise.", "Tiene cuarenta minutos y media lista. Rápido y certero."),
         peso=4, setores={"unhas": 5, "cabelo": 3}, gosto=1.2, preco=1.2, ajuda=.2, itens=1.5, paciencia=52)
R.perfil("noiva_da_semana", ("Noiva da semana", "Bride of the week", "Novia de la semana"),
         ("Sábado é o grande dia. Tudo tem que combinar.", "Saturday is the big day. Everything must match.", "El sábado es el gran día. Todo tiene que combinar."),
         peso=2, setores={"cabelo": 3, "unhas": 4, "bemestar": 3, "estilo": 3}, gosto=2.6, preco=.4, ajuda=.7, itens=2.6, paciencia=70)
R.perfil("mudou_de_vida", ("Quem quer mudar", "New look seeker", "Quien quiere un cambio"),
         ("Chegou de um jeito e vai sair de outro. Capriche na cor.", "Walks in one way, walks out another. Nail the color.", "Llega de una forma y sale de otra. Cuida el color."),
         peso=3, setores={"cabelo": 5, "estilo": 5}, gosto=2.0, preco=.9, ajuda=.45, itens=1.8, paciencia=70)
R.perfil("so_paz", ("Quem só quer paz", "Peace seeker", "Quien solo quiere paz"),
         ("Desligou o celular na porta. Fale baixinho.", "Phone off at the door. Speak softly.", "Apagó el celular en la puerta. Habla bajito."),
         peso=3, setores={"bemestar": 9, "cabelo": 1}, gosto=1.9, preco=.7, ajuda=.3, itens=1.7, paciencia=95)

for k, v in {
    "limpa_leve": ("Limpa sem ressecar", "Gentle clean", "Limpia sin resecar"), "pra_cachos": ("Bom pra cachos", "Great for curls", "Ideal para rizos"),
    "cheirinho": ("Cheirinho bom", "Smells lovely", "Huele rico"), "hidrata": ("Hidrata", "Hydrates", "Hidrata"), "brilha": ("Dá brilho", "Adds shine", "Da brillo"),
    "cor_viva": ("Cor que dura", "Lasting color", "Color que dura"), "seca_rapido": ("Seca num instante", "Dries in a flash", "Seca en un instante"), "relaxa": ("Acalma", "Soothing", "Relaja"),
}.items():
    R.texto("vtag_" + k, v)
for k, v in {"beleza": ("Beleza", "Beauty", "Belleza"), "aparelhos": ("Aparelhos", "Devices", "Aparatos"), "bem_estar": ("Bem-estar", "Wellness", "Bienestar")}.items():
    R.texto("vcat_" + k, v)


# --- estações --------------------------------------------------------------------------------------
def estacao(id_, tam, preco, nome, lugares=None, nivel=0, charme=6):
    """Peça que faz serviço. lugares: [x, z, altura do assento, giro] do freguês (sem eles, as banquetas da bancada)."""
    k = {"lugares": lugares} if lugares is not None else {}
    R.movel(id_, tam, preco, nome, nivel=nivel, script="bancada_servico", estacao=True, papel="servico", rotulo="obj_" + id_, charme=charme,
            pontos={"ponto_uso": [0, 0, round(max(.85, tam[2] / 2 + .4), 2)]}, **k)


DUAS = [[-.80, .06, .50], [.80, .06, .50]]
estacao("cadeira_corte", [2.2, 1.9, .9], 520, ("Penteadeira de corte", "Styling station", "Tocador de corte"), DUAS)
estacao("lavatorio", [2.2, 1.4, 1.05], 480, ("Lavatório", "Shampoo basin", "Lavacabezas"), [[-.80, -.12, .50], [.80, -.12, .50]])
estacao("mesa_manicure", [1.5, 1.2, .8], 380, ("Mesa de manicure", "Manicure table", "Mesa de manicura"))
estacao("secador_capacete", [2.2, 1.85, .9], 560, ("Secadores de capacete", "Hood dryers", "Secadores de casco"), DUAS, nivel=8)
estacao("bancada_cor", [2.2, 1.85, .9], 690, ("Laboratório da cor", "Color lab", "Laboratorio del color"), DUAS, nivel=9)
estacao("trono_pedicure", [2.2, 1.45, 1.05], 760, ("Tronos de pedicure", "Pedicure thrones", "Tronos de pedicura"), [[-.80, -.12, .53, 180], [.80, -.12, .53, 180]], nivel=10, charme=8)
estacao("maca_massagem", [2.2, 1.45, .95], 820, ("Maca de massagem", "Massage table", "Camilla de masajes"), [[.62, .22, .765, 180]], nivel=11, charme=8)
estacao("cabine_estetica", [2.2, 1.5, .9], 900, ("Cabine de estética", "Skincare booth", "Cabina de estética"), [[.80, .06, .50]], nivel=12, charme=8)
estacao("estacao_tatuagem", [2.2, 1.9, .9], 1150, ("Estúdio de tatuagem", "Tattoo studio", "Estudio de tatuaje"), [[.80, .06, .50]], nivel=14, charme=10)
estacao("balcao_piercing", [1.5, 1.55, .8], 980, ("Balcão de piercing", "Piercing counter", "Mostrador de piercing"), nivel=15, charme=8)
estacao("ofuro_spa", [2.2, 1.45, 1.3], 1600, ("Ofurô do spa", "Spa soaking tub", "Bañera del spa"), [[.72, -.02, .28, 180]], nivel=17, charme=14)

R.expositor("prateleira_beleza", [1.6, 1.7, .42], 190, ("Prateleira de beleza", "Beauty shelf", "Estante de belleza"), ["frasco"], grade(espalhar(3, 1.5), [1.14, .66, .18], .07), "fila")
R.expositor("torre_esmaltes", [1.1, 1.6, .34], 160, ("Torre de esmaltes", "Nail polish tower", "Torre de esmaltes"), ["esmalte"], grade(espalhar(2, 1.0), [1.24, .96, .68, .40], .03), "fila")
R.movel("balcao_salao", [2.1, .7, .8], 340, ("Recepção do salão", "Salon front desk", "Recepción del salón"), papel="balcao", interagivel=False, superficie=True,
        pontos={"ponto_pedido": [0, 0, 1.1], "ponto_cliente": [0, 0, .9]})
R.enfeite("sofa_espera", [1.5, .85, .75], 230, ("Sofá de espera", "Waiting sofa", "Sofá de espera"), 14)
R.enfeite("carrinho_beleza", [.5, .9, .42], 90, ("Carrinho de beleza", "Beauty trolley", "Carrito de belleza"), 8)
R.enfeite("fonte_zen", [.7, 1.0, .7], 260, ("Fonte zen", "Zen fountain", "Fuente zen"), 16)
R.enfeite("tapete_flor", [1.9, .02, 1.9], 140, ("Tapete de flor", "Flower rug", "Alfombra de flor"), bloqueia=False, caixa="m")
R.enfeite("quadro_penteados", [1.1, .8, .06], 85, ("Quadro de penteados", "Hairstyle print", "Cuadro de peinados"), parede=1.2)
R.enfeite("neon_tesoura", [1.0, .7, .08], 180, ("Neon de tesoura", "Scissors neon", "Neón de tijera"), 14, parede=1.8)
R.letreiro("#7A2A3F", ("Letreiro do salão", "Salon sign", "Letrero del salón"))
COMPARTILHA = ["expositor_ganchos", "vitrine_vidro", "caixote_ofertas", "estante_estoque", "caixa_expresso", "placa_setor", "espelho_loja"]

# --- serviços --------------------------------------------------------------------------------------
CABELOS = ["#5B3A29", "#2B2730", "#A3542E", "#8A4F2E", "#C98F3C"]
SERVICOS = {}


def servico(id_, estacao_, precisa, paga, passos, item, nome, desc, fala, quem="cliente", **k):
    SERVICOS[id_] = {"quem": quem, "estacao": estacao_, "precisa": precisa, "paga": paga, **({"item": item} if item else {}), **k, "passos": passos}
    R.texto("sv_" + id_, nome)
    R.texto(f"sv_{id_}_desc", desc)
    R.texto(f"sv_{id_}_fala", fala)


salao_cabelo.montar(R, servico)
salao_servicos.montar(R, servico)
salao_higiene.montar(R, servico, estacao)
salao_unhas.montar(R)

# --- plantas ---------------------------------------------------------------------------------------
P0 = (3.0, [
    ("balcao_salao", 3.3, 2.7, -90), ("caixa_registradora", 3.3, 3.1, -90),
    ("cadeira_corte", -3.2, -1.2), ("lavatorio", -.7, -1.15), ("neon_tesoura", 1.6, -1.68), ("quadro_penteados", -4.43, 5.6, 90),
    ("mesa_manicure", -4.05, 1.9, 90), ("prateleira_beleza", -4.25, 4.3, 90), ("torre_esmaltes", 4.3, .3, -90), ("expositor_ganchos", 1.9, 1.0),
    ("tapete_flor", -1.2, 3.9), ("sofa_espera", 3.95, 5.6, -90), ("fonte_zen", -4.0, 6.5), ("carrinho_beleza", 1.0, -1.45), ("espelho_loja", 4.35, 4.4, -90),
    ("estante_estoque", -3.6, -3.7), ("estante_estoque", -1.9, -3.7), ("mesa_computador", 1.7, -3.65), ("suporte_vassoura", 4.2, -2.15)])
P1 = (4.0, [
    ("balcao_salao", 4.3, 2.9, -90), ("caixa_registradora", 4.3, 3.3, -90),
    ("cadeira_corte", -4.2, -1.2), ("lavatorio", -1.8, -1.15), ("secador_capacete", .6, -1.2), ("carrinho_beleza", 2.1, -1.4), ("neon_tesoura", 2.6, -1.68),
    ("mesa_manicure", -5.05, 1.6, 90), ("mesa_manicure", -5.05, 3.5, 90), ("bancada_cor", -5.0, 5.7, 90), ("quadro_penteados", -5.43, 1.6, 90),
    ("prateleira_beleza", -1.3, 1.9), ("prateleira_beleza", -1.3, 2.4, 180), ("torre_esmaltes", 5.3, .5, -90), ("expositor_ganchos", 1.4, 1.9), ("vitrine_vidro", 1.4, 3.6),
    ("tapete_flor", -1.4, 4.6), ("sofa_espera", 4.95, 5.9, -90), ("sofa_espera", 2.6, 6.5, 180), ("fonte_zen", -2.4, 6.5), ("espelho_loja", 5.35, 4.7, -90),
    ("estante_estoque", -4.6, -4.7), ("estante_estoque", -2.9, -4.7), ("estante_estoque", -1.2, -4.7), ("mesa_computador", 2.4, -4.65), ("suporte_vassoura", 5.2, -2.15)])
P2 = (6.0, [
    ("balcao_salao", 6.2, 2.4, -90), ("caixa_registradora", 6.2, 2.8, -90), ("caixa_expresso", 6.2, 4.6, -90),
    ("cadeira_corte", -6.2, -1.2), ("cadeira_corte", -3.8, -1.2), ("lavatorio", -1.4, -1.15), ("secador_capacete", 1.0, -1.2), ("bancada_cor", 3.4, -1.2), ("neon_tesoura", 3.4, -1.68),
    ("mesa_manicure", -7.05, 1.4, 90), ("mesa_manicure", -7.05, 3.2, 90), ("trono_pedicure", -6.9, 5.6, 90), ("quadro_penteados", -7.43, 2.3, 90),
    ("maca_massagem", -3.4, 5.0, 180), ("cabine_estetica", -3.4, 3.8),
    ("prateleira_beleza", -3.4, 1.5), ("prateleira_beleza", -.6, 1.5), ("prateleira_beleza", -.6, 2.0, 180), ("torre_esmaltes", 7.3, .4, -90), ("torre_esmaltes", 2.0, 1.5),
    ("expositor_ganchos", 3.8, 1.5), ("expositor_ganchos", -.6, 3.9), ("vitrine_vidro", 2.0, 3.3), ("vitrine_vidro", 3.8, 3.3), ("caixote_ofertas", 2.9, 5.0),
    ("tapete_flor", .2, 5.4), ("sofa_espera", 6.95, 6.2, -90), ("sofa_espera", 4.8, 6.5, 180), ("fonte_zen", 2.6, 6.5), ("fonte_zen", -1.7, 6.5), ("espelho_loja", 7.35, 3.6, -90),
    ("est_esterilizacao", 5.6, -1.2), ("carrinho_lixadeira", -5.6, 6.7, 180), ("coletor_coluna", -7.1, .12, 90),
    ("estante_estoque", -6.6, -5.7), ("estante_estoque", -4.9, -5.7), ("estante_estoque", -3.2, -5.7), ("estante_estoque", -1.5, -5.7), ("mesa_computador", 4.0, -5.65), ("suporte_vassoura", 7.2, -2.15)])

# --- textos do ramo --------------------------------------------------------------------------------
for k, v in {
    "evo_m_servicos": ("Fazer serviços", "Complete services", "Hacer servicios"),
    "agenda_titulo": ("Agenda de hoje · {n} da casa", "Today's bookings · {n} regulars", "Agenda de hoy · {n} de la casa"),
    "agenda_como": ("Marque só o que der conta: no horário paga 35% a mais; quem fica na mão dá nota ruim.", "Book only what you can handle: on time pays 35% more; anyone let down leaves a bad review.", "Agenda solo lo que puedas atender: a tiempo paga 35% más; quien quede plantado deja mala nota."),
    "agenda_marcar": ("Marcar", "Book", "Agendar"),
    "agenda_marcado": ("Marcado ✔", "Booked ✔", "Agendado ✔"),
    "agenda_avisado": ("A caminho", "On the way", "En camino"),
    "agenda_chegou": ("Aqui", "Here", "Aquí"),
    "agenda_feito": ("Atendido ✔", "Done ✔", "Atendido ✔"),
    "agenda_furou": ("{nome}, das {hora}, ficou sem atendimento. A nota veio ruim.", "{nome}, booked for {hora}, was never seen. Bad review.", "{nome}, de las {hora}, quedó sin atención. Dejó mala nota."),
    "agenda_furado": ("Furou", "Missed", "Falló"),
    "agenda_passou": ("Passou", "Gone", "Pasó"),
    "agenda_manha": ("{n} pessoas querem horário hoje. Marque em qualquer estação do salão.", "{n} people want an appointment today. Book them at any salon station.", "{n} personas quieren turno hoy. Agéndalas en cualquier estación del salón."),
    "agenda_chegando": ("{nome} chega às {hora}: {servico}.", "{nome} arrives at {hora}: {servico}.", "{nome} llega a las {hora}: {servico}."),
    "agenda_cheguei": ("Oi! {nome}, das {hora}.", "Hi! {nome}, booked for {hora}.", "¡Hola! {nome}, de las {hora}."),
    "agenda_cresceu": ("O salão já tem {n} fregueses da casa: mais um pedido de horário por dia.", "The salon has {n} regulars now: one more booking request a day.", "El salón ya tiene {n} clientes de la casa: un pedido de turno más por día."),
    "ramo_salao": ("Salão de beleza", "Beauty salon", "Salón de belleza"),
    "ramo_salao_desc": ("Corte, cor, unhas, massagem e estúdio de tatuagem. Cada estação que você monta abre serviços novos.",
                        "Haircuts, color, nails, massage and a tattoo studio. Every station you set up unlocks new services.",
                        "Corte, color, uñas, masajes y estudio de tatuaje. Cada estación que montas abre servicios nuevos."),
    "unidade_filial_salao": ("Salão {bairro}", "{bairro} Salon", "Salón {bairro}"),
    "letreiro_salao": ("IMPÉRIO DA BELEZA", "BEAUTY EMPIRE", "IMPERIO DE LA BELLEZA"),
    "porte_sal_bairro": ("Salão de bairro", "Neighborhood salon", "Salón de barrio"),
    "porte_sal_bairro_desc": ("Corte, lavatório e manicure. Cabe direitinho pra começar a clientela.", "Haircuts, a basin and a manicure table. Just right to build a clientele.", "Corte, lavacabezas y manicura. Justo para empezar la clientela."),
    "porte_sal_avenida": ("Salão de avenida", "Main street salon", "Salón de avenida"),
    "porte_sal_avenida_desc": ("Já vem com os secadores de capacete e o laboratório da cor.", "Comes with hood dryers and the color lab.", "Ya viene con secadores de casco y laboratorio del color."),
    "porte_sal_spa": ("Casa de beleza e spa", "Beauty house and spa", "Casa de belleza y spa"),
    "porte_sal_spa_desc": ("Do corte à massagem no mesmo endereço. Precisa de equipe.", "From haircuts to massages at one address. Needs a team.", "Del corte al masaje en la misma dirección. Necesita equipo."),
    "reforma_salao": ("Salão", "Salon", "Salón"),
    "carga_dica_salao_1": ("cada estação montada abre serviços novos. A cadeira de corte é só o começo.", "every station you build unlocks new services. The styling chair is just the start.", "cada estación montada abre servicios nuevos. La silla de corte es solo el comienzo."),
    "carga_dica_salao_2": ("corte curto demais não volta. Pare na linha.", "hair cut too short won't come back. Stop at the line.", "el pelo cortado de más no vuelve. Para en la línea."),
    "carga_dica_salao_3": ("freguês relaxado paga melhor. Massagem no ritmo rende gorjeta.", "a relaxed customer tips better. Keep the massage on the beat.", "un cliente relajado paga mejor. El masaje a ritmo deja propina."),
    "lab_ramo_salao": ("Corte, cor, unhas, spa, tatuagem e piercing", "Cuts, color, nails, spa, tattoos and piercing", "Corte, color, uñas, spa, tatuaje y piercing"),
    "inicio_ramo_salao": ("Corte, pinte, massageie, transforme.", "Cut, color, massage, transform.", "Corta, tiñe, masajea, transforma."),
    "inicio_faz_salao": ("Cortar;Lavar;Colorir;Fazer unhas;Massagear", "Cut;Wash;Color;Do nails;Massage", "Cortar;Lavar;Teñir;Hacer uñas;Masajear"),
    "mentor_salao": ("Dona Ivete, cabeleireira", "Ivete, hairdresser", "Doña Ivete, peluquera"),
    "tut_salao_v_ver_t": ("Conheça o salão", "Meet the salon", "Conoce el salón"),
    "tut_salao_v_moveis_t": ("Monte as estações", "Set up the stations", "Monta las estaciones"),
    "tut_salao_v_moveis": ("Salão vive de serviço! Cada estação abre os dela. E um cantinho de produtos, que ninguém sai só com o cabelo.",
                           "A salon lives on services! Each station unlocks its own. Plus a little product corner: nobody leaves with just a haircut.",
                           "¡Un salón vive del servicio! Cada estación abre los suyos. Y un rincón de productos: nadie sale solo con el peinado."),
    "tut_salao_v_comprar_t": ("Encha as prateleiras", "Stock the shelves", "Llena los estantes"),
    "tut_salao_v_comprar": ("Xampu, creme e esmalte. É o que a freguesia leva pra casa depois do serviço.", "Shampoo, cream and nail polish. That's what customers take home after a service.", "Champú, crema y esmalte. Es lo que la clientela se lleva después del servicio."),
    "tut_salao_v_atender": ("Chegou gente! Descubra o que ela procura e mostre o produto certo.", "Someone's here! Find out what they need and show the right product.", "¡Llegó gente! Descubre qué busca y muestra el producto justo."),
    "tut_salao_v_bancada_t": ("Mão na tesoura", "Scissors in hand", "Manos a la tijera"),
    "tut_salao_v_bancada": ("Agora sim: a estação é onde a mágica acontece. Escolha um serviço e capriche.", "Here we go: the station is where the magic happens. Pick a service and do your best.", "Ahora sí: en la estación ocurre la magia. Elige un servicio y esmérate."),
    "tut_salao_fim_t": ("O salão é seu!", "The salon is yours!", "¡El salón es tuyo!"),
    "tut_salao_fim": ("Mão firme e bom papo: você nasceu pra isso. O que vem agora:", "Steady hands and good chat: you were born for this. What's next:", "Mano firme y buena charla: naciste para esto. Lo que sigue:"),
    "tut_movel_corte": ("Penteadeira de corte", "Styling station", "Tocador de corte"),
    "tut_movel_manicure": ("Mesa de manicure", "Manicure table", "Mesa de manicura"),
    "tut_movel_frascos": ("Prateleira de beleza", "Beauty shelf", "Estante de belleza"),
    "tut_movel_esmaltes": ("Torre de esmaltes", "Nail polish tower", "Torre de esmaltes"),
    "tut_ver_cadeira_corte": ("A penteadeira. Tesoura, pente e espelho: aqui nascem o corte e o penteado.", "The styling station. Scissors, comb and mirror: cuts and hairdos are born here.", "El tocador. Tijera, peine y espejo: aquí nacen el corte y el peinado."),
    "tut_ver_lavatorio": ("O lavatório. Espuma, enxágue e aquele carinho na cabeça que traz a freguesia de volta.", "The basin. Foam, rinse and the head rub that brings people back.", "El lavacabezas. Espuma, enjuague y ese mimo que hace volver a la clientela."),
    "tut_ver_mesa_manicure": ("A mesa de manicure. Unha pronta é o serviço mais rápido e o mais comentado.", "The manicure table. Nails are the quickest service and the most talked about.", "La mesa de manicura. Las uñas son el servicio más rápido y el más comentado."),
}.items():
    R.texto(k, v)

if __name__ == "__main__":
    numeros = json.load(open(RAIZ + "/data/varejo/esportes.json", encoding="utf-8"))["numeros"]
    numeros.update(ritmo=13.0, demanda=.75, converte=.52)
    R.gravar("Salão de beleza (fontes_dados/salao.py): mesma forma de data/varejo/esportes.json. Marcas inventadas.",
             {"setores": ["cabelo", "unhas"], "verba": 1100, "vitrine": ["secador_ventania", "argola_gema", "roupao_domingo"]},
             {"unico": {"U": 1}}, numeros, COMPARTILHA, [R.planta(i, *pl) for i, pl in enumerate((P0, P1, P2))], ({}, {"preco": 2300}, {"preco": 5000}))
    estacoes = {i for i, m in R.M.items() if m.get("estacao")}
    assert {s["estacao"] for s in SERVICOS.values()} == estacoes, estacoes - {s["estacao"] for s in SERVICOS.values()}
    R._escreve("servicos/salao.json", "{\n" + ",\n".join("  %s: %s" % (json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in SERVICOS.items()) + "\n}\n")
    print(len(SERVICOS), "serviços em", len(estacoes), "estações")
