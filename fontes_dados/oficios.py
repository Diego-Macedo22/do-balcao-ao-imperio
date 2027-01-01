#!/usr/bin/env python3
"""Ofícios: a pechincha de compra, a costura, a joalheria e os encontros geek. Escreve data/textos/oficios_{ptbr,en,es}.json.
Os serviços entram em data/servicos/<ramo>.json e os móveis em data/estacoes.json: `juntar(E, S, T, niveis)` é chamado pelo estacoes.py,
que é quem escreve esses arquivos. Modelos: python3 fontes_dados/oficios_modelos.py.

Uso: python3 fontes_dados/oficios.py        (só os textos; os serviços: python3 fontes_dados/estacoes.py)
"""
import json
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
X = {}


def falas(prefixo, linhas):
    """Variações numeradas de uma fala: prefixo_1, prefixo_2..."""
    for i, t in enumerate(linhas, 1):
        X[f"{prefixo}_{i}"] = t


# --- Pechincha: o que o vendedor diz ----------------------------------------------------------------------------------------------
ABRE = {
    "apressado": [("R$ {v} e é seu. Tenho que ir daqui a pouco.", "R$ {v} and it's yours. I have to go soon.", "R$ {v} y es tuyo. Me tengo que ir pronto."),
                  ("Me dá R$ {v} que eu já saio daqui contente.", "Give me R$ {v} and I'll leave happy.", "Dame R$ {v} y me voy contento.")],
    "apegado": [("Foi presente da minha avó... Menos de R$ {v} eu nem queria ouvir.", "It was a gift from my grandma... I'd rather not hear less than R$ {v}.", "Fue un regalo de mi abuela... Menos de R$ {v} ni quería oírlo."),
                ("Cuidei disso a vida toda. Quero R$ {v}.", "I've looked after this my whole life. I want R$ {v}.", "Lo cuidé toda la vida. Quiero R$ {v}.")],
    "esperto": [("Olhei por aí: o justo é R$ {v}.", "I looked around: R$ {v} is the fair price.", "Miré por ahí: lo justo es R$ {v}."),
                ("Sei o que eu tenho. R$ {v}.", "I know what I've got. R$ {v}.", "Sé lo que tengo. R$ {v}.")],
    "tranquilo": [("Tava pensando em R$ {v}. O que você acha?", "I was thinking R$ {v}. What do you say?", "Pensaba en R$ {v}. ¿Qué te parece?"),
                  ("Uns R$ {v}, por aí. A gente conversa.", "Around R$ {v}. We can talk.", "Unos R$ {v}, por ahí. Lo hablamos.")],
    "desconfiado": [("R$ {v}. E não vem me enrolar, hein.", "R$ {v}. And don't try to fool me.", "R$ {v}. Y no me vengas con cuentos."),
                    ("Na outra loja quiseram me passar a perna. Aqui é R$ {v}.", "The other shop tried to cheat me. Here it's R$ {v}.", "En la otra tienda me quisieron engañar. Aquí son R$ {v}.")],
    "colecionador": [("Só me desfaço porque já tenho dois. R$ {v}.", "I'm only parting with it because I have two. R$ {v}.", "Solo lo suelto porque ya tengo dos. R$ {v}."),
                     ("Peça assim não aparece toda semana. R$ {v}.", "A piece like this doesn't turn up every week. R$ {v}.", "Una pieza así no aparece cada semana. R$ {v}.")]}
PISTA = {
    "apressado": [("Não para de olhar o relógio.", "Keeps checking the clock.", "No para de mirar el reloj."),
                  ("Está com a chave do carro na mão.", "Is holding the car keys.", "Tiene las llaves del auto en la mano.")],
    "apegado": [("Passa o dedo na peça com carinho.", "Runs a finger over it fondly.", "Acaricia la pieza con cariño."),
                ("Suspirou quando pôs em cima do balcão.", "Sighed when putting it on the counter.", "Suspiró al ponerlo en el mostrador.")],
    "esperto": [("Trouxe o preço anotado num papelzinho.", "Brought the price written on a slip of paper.", "Trajo el precio anotado en un papelito."),
                ("Comparou com a sua vitrine antes de falar.", "Compared it with your window before speaking.", "Lo comparó con tu vitrina antes de hablar.")],
    "tranquilo": [("Puxou conversa sobre o tempo.", "Made small talk about the weather.", "Sacó charla sobre el clima."),
                  ("Encostou no balcão, sem pressa nenhuma.", "Leaned on the counter, in no rush at all.", "Se apoyó en el mostrador, sin ninguna prisa.")],
    "desconfiado": [("Não tirou a mão de cima da peça.", "Hasn't taken a hand off the piece.", "No quitó la mano de la pieza."),
                    ("Olha de lado para tudo o que você anota.", "Eyes everything you write down.", "Mira de reojo todo lo que anotas.")],
    "colecionador": [("Segura a peça pelas beiradas, de luva.", "Holds it by the edges, wearing gloves.", "Sujeta la pieza por los bordes, con guantes."),
                     ("Corrigiu o nome da peça duas vezes.", "Corrected the piece's name twice.", "Corrigió el nombre de la pieza dos veces.")]}
for j, l in ABRE.items():
    falas(f"pz_abre_{j}", l)
for j, l in PISTA.items():
    falas(f"pz_pista_{j}", l)

falas("pz_ofereco", [("Posso fazer R$ {v}.", "I can do R$ {v}.", "Puedo hacer R$ {v}."),
                     ("Que tal R$ {v}?", "How about R$ {v}?", "¿Qué tal R$ {v}?"),
                     ("Te pago R$ {v} agora.", "I'll pay you R$ {v} now.", "Te pago R$ {v} ahora.")])
falas("pz_aceitou", [("Fechado! Negócio bom é assim.", "Deal! That's how good business is done.", "¡Trato hecho! Así son los buenos negocios."),
                     ("Tá bom. Me convenceu.", "All right. You convinced me.", "Está bien. Me convenciste."),
                     ("Aperta aqui! É seu.", "Shake on it! It's yours.", "¡Choca esa mano! Es tuyo.")])
falas("pz_aceitou_apressado", [("Fechou! Me dá o dinheiro que eu já vou.", "Done! Hand me the cash, I'm off.", "¡Hecho! Dame el dinero que ya me voy."),
                               ("Beleza, feito. Tô atrasado!", "Fine, done. I'm late!", "Vale, hecho. ¡Llego tarde!")])
falas("pz_aceitou_apegado", [("Tá certo. Mas cuida bem dele, viu?", "All right. But take good care of it, okay?", "De acuerdo. Pero cuídalo bien, ¿sí?"),
                             ("Fechado. Ele vai pra uma boa casa.", "Deal. It's going to a good home.", "Trato. Se va a una buena casa.")])
falas("pz_pede_mais", [("Gostei da proposta, mas esperava um pouco mais. R$ {v}?", "I like the offer, but I expected a little more. R$ {v}?", "Me gustó la propuesta, pero esperaba un poco más. ¿R$ {v}?"),
                       ("Opa, agora a conversa ficou boa. Chega em R$ {v} e é seu.", "Now we're talking. Get to R$ {v} and it's yours.", "Ahora sí que hablamos. Llega a R$ {v} y es tuyo."),
                       ("Tá perto do que eu queria... Faz R$ {v}?", "That's near what I wanted... Can you do R$ {v}?", "Está cerca de lo que quería... ¿Haces R$ {v}?")])
falas("pz_quase", [("Estamos chegando a um acordo. Se melhorar um pouco, fechamos. R$ {v}.", "We're getting there. Improve it a bit and we have a deal. R$ {v}.", "Estamos llegando a un acuerdo. Si mejoras un poco, cerramos. R$ {v}."),
                   ("Falta pouquinho. Por R$ {v} eu nem penso mais.", "Just a little short. At R$ {v} I won't think twice.", "Falta poquito. Por R$ {v} ni lo pienso."),
                   ("Quase, quase. Desço até R$ {v}.", "Almost there. I'll come down to R$ {v}.", "Casi, casi. Bajo hasta R$ {v}.")])
falas("pz_baixa", [("Esse valor está abaixo do que considero justo. Posso aceitar R$ {v}.", "That's below what I consider fair. I could take R$ {v}.", "Ese valor está por debajo de lo que considero justo. Puedo aceitar R$ {v}.".replace("aceitar", "aceptar")),
                   ("Hmm, aí fica pesado pra mim. R$ {v} e a gente conversa.", "Hmm, that's hard on me. R$ {v} and we can talk.", "Mmm, así se me hace difícil. R$ {v} y hablamos."),
                   ("Tá longe ainda. Consigo fazer R$ {v}.", "Still a way off. I can do R$ {v}.", "Todavía está lejos. Puedo hacer R$ {v}.")])
falas("pz_recusou", [("Isso eu já disse que não dá. Continuo em R$ {v}.", "I already said no to that. I'm still at R$ {v}.", "Ya dije que eso no. Sigo en R$ {v}."),
                     ("Não, não. Mas pode tentar outra proposta.", "No, no. But feel free to try another offer.", "No, no. Pero puedes probar con otra propuesta."),
                     ("Por esse preço eu fico com ele. Vai, melhora aí.", "At that price I'd keep it. Come on, do better.", "A ese precio me lo quedo. Anda, mejora.")])
falas("pz_ofendido", [("Isso é piada, né? R$ {v}.", "That's a joke, right? R$ {v}.", "¿Es broma, no? R$ {v}."),
                      ("Assim você me ofende. R$ {v}, e olha lá.", "You're insulting me. R$ {v}, and that's that.", "Así me ofendes. R$ {v}, y ya es mucho."),
                      ("Por isso aí eu não vendo nem a caixa!", "I wouldn't sell you the box for that!", "¡Por eso no te vendo ni la caja!")])
falas("pz_ultima", [("Última palavra: R$ {v}. Menos que isso eu levo embora.", "Final word: R$ {v}. Any less and I take it home.", "Última palabra: R$ {v}. Por menos me lo llevo."),
                    ("Já cheguei no meu limite. R$ {v}, é pegar ou largar.", "That's my limit. R$ {v}, take it or leave it.", "Llegué a mi límite. R$ {v}, lo tomas o lo dejas."),
                    ("Olha, R$ {v} e não se fala mais nisso.", "Look, R$ {v} and that's the end of it.", "Mira, R$ {v} y no se habla más.")])
falas("pz_embora", [("Então vou guardar de lembrança.", "Then I'll keep it as a souvenir.", "Entonces lo guardo de recuerdo."),
                    ("Deixa pra lá. Vou ver em outro lugar.", "Forget it. I'll try somewhere else.", "Déjalo. Voy a ver en otro lado."),
                    ("Não vai dar. Tchau!", "It's not going to work. Bye!", "No va a poder ser. ¡Chau!")])
falas("pz_tchau", [("Sem problema. Fica pra próxima!", "No problem. Maybe next time!", "No hay problema. ¡Será la próxima!"),
                   ("Tudo bem. Se mudar de ideia, eu volto.", "That's fine. If you change your mind, I'll be back.", "Está bien. Si cambias de idea, vuelvo."),
                   ("Valeu por olhar com calma.", "Thanks for taking a careful look.", "Gracias por mirarlo con calma.")])
falas("pz_viu", [("Puxa, nem tinha visto. Então R$ {v}.", "Oh, I hadn't noticed. Then R$ {v}.", "Vaya, no lo había visto. Entonces R$ {v}."),
                 ("É... isso aí conta. Baixo pra R$ {v}.", "Yeah... that counts. Down to R$ {v}.", "Sí... eso cuenta. Bajo a R$ {v}."),
                 ("Tá, você tem olho bom. R$ {v}.", "Okay, you've got a good eye. R$ {v}.", "Vale, tienes buen ojo. R$ {v}.")])
falas("pz_viu_apegado", [("Ai, não fala assim dele... Tá, R$ {v}.", "Oh, don't talk about it like that... Fine, R$ {v}.", "Ay, no hables así de él... Está bien, R$ {v}."),
                         ("É marca de história! Mas tudo bem, R$ {v}.", "Those are marks of history! But okay, R$ {v}.", "¡Son marcas de historia! Pero bueno, R$ {v}.")])

falas("pz_digo_defeito", [("Dá uma olhada aqui, ó: tem esta marca.", "Take a look here: there's this mark.", "Mira aquí: tiene esta marca."),
                          ("Isto aqui eu vou ter que consertar.", "I'll have to fix this bit.", "Esto lo voy a tener que arreglar.")])
falas("pz_digo_pesquisa", [("Examinei com calma: um igual sai por menos que isso.", "I checked it carefully: one like this sells for less.", "Lo examiné con calma: uno igual sale por menos."),
                           ("Te mostro as contas de quanto ele vale hoje.", "Let me show you what it's worth today.", "Te muestro las cuentas de lo que vale hoy.")])
falas("pz_digo_cuidado", [("Comigo ele vai ser limpo e ficar num lugar bonito.", "I'll clean it up and give it a nice spot.", "Conmigo va a quedar limpio y en un lugar lindo."),
                          ("Vou passar pra alguém que goste tanto quanto você.", "I'll pass it on to someone who loves it like you do.", "Se lo daré a alguien que lo quiera tanto como tú.")])
falas("pz_digo_agora", [("O dinheiro sai do caixa agora mesmo.", "The cash comes out of the till right now.", "El dinero sale de la caja ahora mismo."),
                        ("Fechando agora, você já sai com a grana.", "Close now and you walk out with the money.", "Si cerramos ahora, sales con el dinero.")])
falas("pz_digo_casa", [("Pergunta por aí: aqui ninguém sai enganado.", "Ask around: nobody gets cheated here.", "Pregunta por ahí: aquí nadie sale engañado."),
                       ("O bairro inteiro conhece a loja.", "The whole neighbourhood knows this shop.", "Todo el barrio conoce la tienda.")])
ARG = {
    "pesquisa": [("Hmm, as contas batem. Faço R$ {v}.", "Hmm, the numbers add up. I'll do R$ {v}.", "Mmm, las cuentas cuadran. Hago R$ {v}."),
                 ("Pode ser, mas o meu é o meu.", "Maybe, but mine is mine.", "Puede ser, pero el mío es el mío."),
                 ("Veio me dar aula agora?", "Are you lecturing me now?", "¿Ahora me das clases?")],
    "cuidado": [("Que bom ouvir isso. Pra você eu faço R$ {v}.", "That's good to hear. For you, R$ {v}.", "Qué bueno oír eso. Para ti, R$ {v}."),
                ("Legal. Mas e o preço?", "Nice. But what about the price?", "Qué bien. ¿Y el precio?"),
                ("Tá, tá, sem historinha. Quanto?", "Yeah, yeah, skip the story. How much?", "Ya, ya, sin cuentos. ¿Cuánto?")],
    "agora": [("Dinheiro na mão? Aí R$ {v} já resolve.", "Cash in hand? Then R$ {v} will do.", "¿Dinero en mano? Entonces R$ {v} me sirve."),
              ("Não tenho tanta pressa assim.", "I'm not in that much of a hurry.", "No tengo tanta prisa."),
              ("Não me apressa, que eu desisto.", "Don't rush me or I'll back out.", "No me apures, que me arrepiento.")],
    "casa": [("É, falaram bem daqui. R$ {v}, então.", "True, I've heard good things. R$ {v}, then.", "Es cierto, hablaron bien de aquí. R$ {v}, entonces."),
             ("Ouvi falar. E daí?", "I've heard. So what?", "Algo oí. ¿Y qué?"),
             ("Fama não compra peça rara.", "Fame doesn't buy rare pieces.", "La fama no compra piezas raras.")]}
for a, (cola, nada, azeda) in ARG.items():
    X[f"pz_{a}_cola"], X[f"pz_{a}_nada"], X[f"pz_{a}_azeda"] = cola, nada, azeda
X.update({
    "pz_arg_defeito": ("Mostrar defeito ({n})", "Show flaw ({n})", "Mostrar defecto ({n})"),
    "pz_arg_pesquisa": ("Falar do preço de mercado", "Mention market price", "Hablar del precio de mercado"),
    "pz_arg_cuidado": ("Prometer cuidar bem", "Promise to take care of it", "Prometer cuidarlo bien"),
    "pz_arg_agora": ("Pagar na hora", "Pay on the spot", "Pagar en el acto"),
    "pz_arg_casa": ("Lembrar a fama da loja", "Mention the shop's good name", "Recordar la fama de la tienda"),
    "pz_contar": ("Contar que é peça rara", "Tell them it's a rare piece", "Contarle que es una pieza rara"),
    "pz_digo_raro": ("Preciso te dizer: esta aqui é rara. Vale mais do que você pediu.", "I have to tell you: this one is rare. It's worth more than you asked.", "Tengo que decirte: esta es rara. Vale más de lo que pediste."),
    "pz_raro_obrigado": ("Sério? Obrigado por falar a verdade! R$ {v}, e vou contar pra todo mundo daqui.", "Really? Thanks for being honest! R$ {v}, and I'll tell everyone about this place.", "¿En serio? ¡Gracias por decir la verdad! R$ {v}, y le contaré a todos de aquí."),
    "pz_desisto": ("Desta vez eu passo.", "I'll pass this time.", "Esta vez paso."),
    "pz_pagar": ("Pagar R$ {v}", "Pay R$ {v}", "Pagar R$ {v}"),
    "pz_pegar_largar": ("É pegar ou largar!", "Take it or leave it!", "¡Tómalo o déjalo!"),
    "pz_clima_azedo": ("A conversa azedou", "The talk has soured", "La charla se agrió"),
    "pz_clima_frio": ("Conversa fria", "Cool conversation", "Charla fría"),
    "pz_clima_bom": ("Conversa boa", "Good conversation", "Buena charla"),
    "pz_clima_otimo": ("Já são amigos!", "You're friends already!", "¡Ya son amigos!"),
})

# --- Costura: as decisões e os passos ---------------------------------------------------------------------------------------------
X.update({
    "cst_decida": ("O que você usa?", "What will you use?", "¿Qué vas a usar?"),
    "cst_boa": ("Boa escolha!", "Good choice!", "¡Buena elección!"),
    "cst_ruim": ("Não era o melhor... mas dá pra seguir", "Not the best one... but it'll do", "No era lo mejor... pero se puede seguir"),
    "cst_saiu_risco": ("Saiu do risco!", "Off the line!", "¡Te saliste de la línea!"),
    "cst_fora_marca": ("Longe da marca!", "Too far from the mark!", "¡Lejos de la marca!"),
    "cst_igual": ("igual a este", "just like this", "igual a este"),
    "cst_firme": ("Firme!", "Nice and firm!", "¡Firme!"),
    "cst_curva": ("Curva! Alivie o pedal.", "Curve! Ease off the pedal.", "¡Curva! Afloja el pedal."),
    # perguntas: o que o freguês contou é a pista
    "cst_p_verao": ("“É pra usar no calor, tem que ser bem leve.”", "“It's for hot days, it has to be really light.”", "“Es para el calor, tiene que ser bien liviano.”"),
    "cst_p_esticar": ("“Ela precisa esticar: eu danço com essa blusa.”", "“It has to stretch: I dance in this top.”", "“Tiene que estirar: yo bailo con esta blusa.”"),
    "cst_p_jeans": ("Barra de jeans: que linha aguenta?", "Jeans hem: which thread can take it?", "Dobladillo de jeans: ¿qué hilo aguanta?"),
    "cst_p_malha": ("A blusa é de malha e estica. Qual ponto não arrebenta?", "The top is knit and stretches. Which stitch won't snap?", "La blusa es de punto y estira. ¿Qué puntada no se rompe?"),
    "cst_p_social": ("Camisa social clarinha: a linha não pode aparecer.", "Light dress shirt: the thread must not show.", "Camisa de vestir clarita: el hilo no debe notarse."),
    "cst_p_joelho": ("Joelho de calça de trabalho: qual retalho aguenta?", "Work trousers' knee: which patch will last?", "Rodilla de pantalón de trabajo: ¿qué parche aguanta?"),
    "cst_p_casaco_ziper": ("Casaco de inverno, do pescoço à cintura: qual zíper?", "Winter coat, neck to waist: which zipper?", "Abrigo de invierno, del cuello a la cintura: ¿qué cierre?"),
    "cst_p_vestido_ziper": ("Nas costas do vestido, sem aparecer: qual zíper?", "Down the back of the dress, out of sight: which zipper?", "En la espalda del vestido, sin que se note: ¿qué cierre?"),
    "cst_o_pano_leve": ("Linho fino", "Thin linen", "Lino fino"), "cst_o_pano_la": ("Lã grossa", "Thick wool", "Lana gruesa"),
    "cst_o_pano_lona": ("Brim firme", "Sturdy twill", "Brin firme"), "cst_o_pano_malha": ("Malha que estica", "Stretch knit", "Punto que estira"),
    "cst_o_linha_grossa": ("Linha grossa", "Thick thread", "Hilo grueso"), "cst_o_linha_fina": ("Linha fina", "Thin thread", "Hilo fino"),
    "cst_o_linha_igual": ("Fina, da cor da camisa", "Thin, shirt-coloured", "Fino, del color de la camisa"), "cst_o_linha_viva": ("Grossa e vermelha", "Thick and red", "Grueso y rojo"),
    "cst_o_ponto_zigue": ("Zigue-zague", "Zigzag", "Zigzag"), "cst_o_ponto_reto": ("Ponto reto", "Straight stitch", "Puntada recta"), "cst_o_ponto_solto": ("Alinhavo largo", "Loose basting", "Hilván largo"),
    "cst_o_ziper_grosso": ("Longo e reforçado", "Long and heavy-duty", "Largo y reforzado"), "cst_o_ziper_curto": ("Curtinho", "Short one", "Cortito"), "cst_o_ziper_fino": ("Longo e fino", "Long and thin", "Largo y fino"),
    # passos
    "mini_of_corte": ("Cortar no molde", "Cut along the pattern", "Cortar por el molde"),
    "mini_of_corte_dica": ("Segure e leve a tesoura pelo risco. O pano está dobrado: depois ele abre.", "Hold and guide the scissors along the line. The fabric is folded: it opens up after.", "Mantén y lleva la tijera por la línea. La tela está doblada: después se abre."),
    "mini_of_maquina": ("Máquina de costura", "Sewing machine", "Máquina de coser"),
    "mini_of_maquina_dica": ("Segure: é o pedal. Arraste de lado pra manter o risco embaixo da agulha.", "Hold: that's the pedal. Drag sideways to keep the line under the needle.", "Mantén: es el pedal. Arrastra de lado para dejar la línea bajo la aguja."),
    "mini_of_maquina_dica_teclas": ("Segure Espaço: é o pedal. ◀ ▶ guiam o pano embaixo da agulha.", "Hold Space: that's the pedal. ◀ ▶ guide the fabric under the needle.", "Mantén Espacio: es el pedal. ◀ ▶ guían la tela bajo la aguja."),
    "mini_of_botao": ("Pregar o botão", "Sew on the button", "Coser el botón"), "mini_of_botao_dica": ("Igual aos outros da roupa.", "Just like the others.", "Igual a los otros."),
    "cst_bt_por": ("Botão no lugar", "Button in place", "Botón en su lugar"), "cst_bt_por_dica": ("Leve o botão até a marca.", "Take the button to the mark.", "Lleva el botón a la marca."),
    "cst_bt_furos": ("Linha pelos furos", "Thread through the holes", "Hilo por los agujeros"), "cst_bt_furos_dica": ("Arraste de um furo ao outro, no desenho do botão vizinho. Duas voltas.", "Drag from hole to hole, matching the button next to it. Go twice.", "Arrastra de agujero a agujero, como el botón vecino. Dos vueltas."),
    "cst_bt_enrolar": ("Enrolar embaixo", "Wrap underneath", "Enrollar por debajo"), "cst_bt_enrolar_dica": ("Rode em volta do botão três vezes, pra ele ficar firme.", "Circle the button three times to make it firm.", "Gira alrededor del botón tres veces para que quede firme."),
    "cst_bt_errado": ("Não é esse desenho!", "Not that pattern!", "¡Ese no es el dibujo!"), "cst_bt_chega": ("Aqui já tem linha", "This one's done", "Aquí ya hay hilo"),
    "mini_of_ziper": ("Trocar o zíper", "Replace the zipper", "Cambiar el cierre"), "mini_of_ziper_dica": ("Sai o velho, entra o novo.", "Out with the old, in with the new.", "Sale el viejo, entra el nuevo."),
    "cst_zp_desmanchar": ("Desmanchar a costura", "Undo the stitches", "Descoser"), "cst_zp_desmanchar_dica": ("Toque em cada ponto claro, sem furar o pano.", "Tap each light stitch without piercing the fabric.", "Toca cada puntada clara sin agujerear la tela."),
    "cst_zp_tirar": ("Tirar o quebrado", "Remove the broken one", "Sacar el roto"), "cst_zp_tirar_dica": ("Puxe o zíper velho pra fora.", "Pull the old zipper out.", "Saca el cierre viejo."),
    "cst_zp_por": ("Pôr o novo", "Fit the new one", "Poner el nuevo"), "cst_zp_por_dica": ("Encaixe o zíper novo no vão.", "Fit the new zipper in the gap.", "Encaja el cierre nuevo en el hueco."),
    "cst_zp_testar": ("Testar", "Test it", "Probar"), "cst_zp_testar_dica": ("Puxe o cursor até em cima, sem tranco.", "Pull the slider all the way up, nice and easy.", "Sube el cursor hasta arriba, sin tirones."),
    "cst_zp_furou": ("Cuidado com o pano!", "Mind the fabric!", "¡Cuidado con la tela!"), "cst_zp_engasgou": ("Engasgou! Mais devagar", "It jammed! Slower", "¡Se trabó! Más despacio"), "cst_zp_correu": ("Correu lisinho!", "Smooth!", "¡Corrió suave!"),
    "mini_of_rasgo": ("Fechar o rasgo", "Close the tear", "Cerrar el rasgón"), "mini_of_rasgo_dica": ("Retalho por cima e linha em volta.", "Patch on top, thread around.", "Parche encima e hilo alrededor."),
    "cst_rm_por": ("Cobrir o rasgo", "Cover the tear", "Cubrir el rasgón"), "cst_rm_por_dica": ("Leve o retalho até cobrir o buraco inteiro.", "Move the patch until the whole hole is covered.", "Lleva el parche hasta cubrir todo el agujero."),
    "cst_rm_costurar": ("Costurar em volta", "Stitch around", "Coser alrededor"), "cst_rm_costurar_dica": ("Segure e passe de ponto em ponto: um no pano, um no retalho.", "Hold and go dot to dot: one on the fabric, one on the patch.", "Mantén y pasa de punto en punto: uno en la tela, uno en el parche."),
    "cst_rm_descoberto": ("Ainda dá pra ver o buraco!", "The hole still shows!", "¡Todavía se ve el agujero!"), "cst_rm_pulou": ("Pulou um ponto!", "Skipped a stitch!", "¡Te saltaste un punto!"),
    "mini_of_ajuste": ("Ajustar a medida", "Adjust the fit", "Ajustar la medida"), "mini_of_ajuste_dica": ("Fita, conta e alfinete.", "Tape, sums and pins.", "Cinta, cuenta y alfileres."),
    "cst_aj_medir": ("Tirar a folga", "Take it in", "Quitar lo que sobra"), "cst_aj_medir_dica": ("Aperte os dois lados por igual.", "Take in both sides equally.", "Ajusta los dos lados por igual."),
    "cst_aj_prender": ("Prender", "Pin it", "Prender"), "cst_aj_prender_dica": ("Um alfinete em cada marca.", "One pin on each mark.", "Un alfiler en cada marca."),
    "cst_aj_pedido_0": ("“Tenho {m} cm e quero bem justo.”", "“I'm {m} cm and I want it snug.”", "“Tengo {m} cm y lo quiero bien justo.”"),
    "cst_aj_pedido_2": ("“Tenho {m} cm. Deixa 2 cm pra respirar.”", "“I'm {m} cm. Leave 2 cm to breathe.”", "“Tengo {m} cm. Deja 2 cm para respirar.”"),
    "cst_aj_pedido_4": ("“Tenho {m} cm e gosto de 4 cm de folga.”", "“I'm {m} cm and I like 4 cm of ease.”", "“Tengo {m} cm y me gustan 4 cm de holgura.”"),
    "cst_aj_agora": ("Roupa: {n} cm", "Garment: {n} cm", "Prenda: {n} cm"), "cst_aj_pronto": ("Medida certa", "That's the fit", "Medida lista"),
    "cst_aj_apertou": ("Ficou apertado!", "Too tight!", "¡Quedó apretado!"), "cst_aj_largo": ("Ainda está largo!", "Still loose!", "¡Todavía está ancho!"),
    "cst_aj_manco": ("Um lado puxou mais", "One side pulls more", "Un lado quedó más corrido"), "cst_aj_certo": ("Na medida!", "Perfect fit!", "¡A medida!"), "cst_aj_furo": ("Aí não, é na marca!", "Not there, on the mark!", "¡Ahí no, en la marca!"),
})

# --- Joalheria --------------------------------------------------------------------------------------------------------------------
X.update({
    "mini_of_avaliar": ("Avaliar a joia", "Appraise the piece", "Tasar la joya"),
    "mini_of_avaliar_dica": ("Arraste um instrumento até a peça, ou a peça até a balança e a pedra.", "Drag a tool to the piece, or the piece to the scale and the stone.", "Arrastra un instrumento a la pieza, o la pieza a la balanza y la piedra."),
    "mini_of_esfregar_polir": ("Polir a joia", "Polish the piece", "Pulir la joya"), "mini_of_esfregar_polir_dica": ("Esfregue as manchas até o metal brilhar.", "Rub the stains until the metal shines.", "Frota las manchas hasta que el metal brille."),
    "jo_lupa": ("Lupa", "Loupe", "Lupa"), "jo_luz": ("Lanterna", "Light", "Linterna"), "jo_ima": ("Ímã", "Magnet", "Imán"), "jo_medidor": ("Medidor de pedra", "Stone tester", "Medidor de piedra"),
    "jo_balanca": ("Balança", "Scale", "Balanza"), "jo_toque": ("Pedra de toque", "Touchstone", "Piedra de toque"),
    "jo_tipo_anel": ("Anel", "Ring", "Anillo"), "jo_tipo_alianca": ("Aliança", "Wedding band", "Alianza"), "jo_tipo_colar": ("Colar", "Necklace", "Collar"), "jo_tipo_brincos": ("Brincos", "Earrings", "Aretes"), "jo_tipo_relogio": ("Relógio", "Watch", "Reloj"),
    "jo_item_anel": ("Anel da joalheria", "Jewelry ring", "Anillo de la joyería"), "jo_item_alianca": ("Aliança da joalheria", "Jewelry band", "Alianza de la joyería"), "jo_item_colar": ("Colar da joalheria", "Jewelry necklace", "Collar de la joyería"),
    "jo_item_brincos": ("Brincos da joalheria", "Jewelry earrings", "Aretes de la joyería"), "jo_item_relogio": ("Relógio da joalheria", "Jewelry watch", "Reloj de la joyería"),
    "jo_m_ouro": ("ouro 18", "18k gold", "oro 18"), "jo_m_prata": ("prata 925", "925 silver", "plata 925"), "jo_m_banhado": ("latão banhado", "gold-plated brass", "latón bañado"), "jo_m_aco": ("aço pintado", "coated steel", "acero pintado"), "jo_m_": ("?", "?", "?"),
    "jo_p_diamante": ("diamante", "diamond", "diamante"), "jo_p_zirconia": ("zircônia", "cubic zirconia", "circonita"), "jo_p_vidro": ("vidro", "glass", "vidrio"), "jo_p_rubi": ("rubi", "ruby", "rubí"), "jo_p_vidro_vermelho": ("vidro vermelho", "red glass", "vidrio rojo"),
    "jo_p_esmeralda": ("esmeralda", "emerald", "esmeralda"), "jo_p_vidro_verde": ("vidro verde", "green glass", "vidrio verde"), "jo_p_mecanico": ("máquina mecânica", "mechanical movement", "máquina mecánica"), "jo_p_quartzo": ("máquina a pilha", "battery movement", "máquina a pila"),
    "jo_diz": ("{o_que}. Garanto!", "{o_que}. Guaranteed!", "{o_que}. ¡Garantizado!"),
    "jo_leve": ("Traga a peça até aqui", "Bring the piece here", "Trae la pieza aquí"), "jo_chega": ("Hora do laudo!", "Time for the verdict!", "¡Hora del dictamen!"),
    "jo_impaciente": ("O dono já olhou o relógio duas vezes. Dê o laudo com o que você viu.", "The owner has checked the time twice. Give your verdict with what you've seen.", "El dueño ya miró la hora dos veces. Da el dictamen con lo que viste."),
    "jo_sem_pedra": ("Não tem pedra aqui pra testar.", "There's no stone here to test.", "Aquí no hay piedra para probar."),
    "jo_dar_laudo": ("Dar o laudo", "Give verdict", "Dar dictamen"), "jo_assinado": ("Laudo assinado!", "Verdict signed!", "¡Dictamen firmado!"),
    "jo_laudo_material": ("De que é feita?", "What is it made of?", "¿De qué está hecha?"), "jo_laudo_pedra": ("E isto aqui, o que é?", "And what's this?", "¿Y esto qué es?"), "jo_laudo_valor": ("Quanto vale?", "What's it worth?", "¿Cuánto vale?"), "jo_laudo_fim": ("Laudo", "Verdict", "Dictamen"),
    "jo_laudo_dica": ("Confira o que cada instrumento anotou.", "Check what each tool noted down.", "Revisa lo que anotó cada instrumento."),
    "jo_tabela": ("{p} g a R$ {g} o grama, mais R$ {feitio} de feitio.", "{p} g at R$ {g} a gram, plus R$ {feitio} for the craft.", "{p} g a R$ {g} el gramo, más R$ {feitio} de hechura."),
    "jo_tabela_sem": ("Sem ter pesado, é no olho: R$ {g} o grama, mais R$ {feitio} de feitio.", "You didn't weigh it, so it's a guess: R$ {g} a gram, plus R$ {feitio} for the craft.", "Sin pesarla, es a ojo: R$ {g} el gramo, más R$ {feitio} de hechura."),
    "jo_tabela_risco": ("Com risco, tire um décimo.", "Scratched: take a tenth off.", "Con rayas, quita un décimo."),
    "jo_tabela_pedra": ("Mais R$ {v}: {o_que}.", "Plus R$ {v}: {o_que}.", "Más R$ {v}: {o_que}."),
    "jo_pesos": ("Deste tamanho: ouro {ouro} g, prata {prata} g, imitação {falso} g.", "This size: gold {ouro} g, silver {prata} g, imitation {falso} g.", "De este tamaño: oro {ouro} g, plata {prata} g, imitación {falso} g."),
    "jo_ele_diz": ("O dono diz", "Owner says", "El dueño dice"), "jo_seu_laudo": ("Seu laudo", "Your verdict", "Tu dictamen"), "jo_era": ("A peça era", "It really was", "La pieza era"),
    "jo_caderno": ("Caderno da joalheira ({n} lições)", "Jeweler's notebook ({n} lessons)", "Cuaderno de joyería ({n} lecciones)"),
    "jo_caderno_vazio": ("Cada exame ensina uma coisa. O que você aprender fica anotado aqui.", "Each test teaches something. What you learn is written here.", "Cada examen enseña algo. Lo que aprendas queda anotado aquí."),
    "jo_revela_bom": ("Na limpeza a peça confirmou: vale R$ {v}.", "Cleaning confirmed it: worth R$ {v}.", "La limpieza lo confirmó: vale R$ {v}."),
    "jo_revela_ruim": ("Na limpeza apareceu a verdade: {o_que}. Vale só R$ {v}.", "Cleaning revealed the truth: {o_que}. Worth only R$ {v}.", "La limpieza reveló la verdad: {o_que}. Vale solo R$ {v}."),
    # resultados curtos (embaixo do instrumento)
    "jo_r_balanca_peso": ("{g} g", "{g} g", "{g} g"), "jo_r_toque_ouro": ("risco dourado", "golden streak", "trazo dorado"), "jo_r_toque_prata": ("risco claro", "pale streak", "trazo claro"), "jo_r_toque_verde": ("risco ficou verde", "streak went green", "trazo quedó verde"), "jo_r_toque_nada": ("risco sumiu", "streak vanished", "trazo desapareció"),
    "jo_r_ima_gruda": ("grudou!", "it stuck!", "¡se pegó!"), "jo_r_ima_nada": ("não puxou", "no pull", "no atrajo"),
    "jo_r_luz_branca": ("brilho branco", "white sparkle", "brillo blanco"), "jo_r_luz_arcoiris": ("brilho colorido", "rainbow sparkle", "brillo de colores"), "jo_r_luz_fosca": ("quase sem brilho", "hardly any sparkle", "casi sin brillo"), "jo_r_luz_acende": ("acende por dentro", "glows inside", "se enciende por dentro"),
    "jo_r_medidor_alto": ("5 luzes", "5 lights", "5 luces"), "jo_r_medidor_baixo": ("2 luzes", "2 lights", "2 luces"), "jo_r_medidor_nada": ("nenhuma luz", "no lights", "ninguna luz"),
    "jo_r_lupa_bom": ("carimbo nítido", "crisp stamp", "sello nítido"), "jo_r_lupa_tremido": ("carimbo tremido", "shaky stamp", "sello movido"), "jo_r_lupa_sem": ("sem carimbo", "no stamp", "sin sello"),
    "jo_r_lupa_gasto": ("beirada descascada", "worn edge", "borde descascarado"), "jo_r_lupa_risco": ("riscos fundos", "deep scratches", "rayas hondas"), "jo_r_lupa_lisa": ("beirada perfeita", "perfect edge", "borde perfecto"),
    "jo_r_lupa_limpa": ("pedra limpa", "clean stone", "piedra limpia"), "jo_r_lupa_bolhas": ("bolhinhas na pedra", "tiny bubbles", "burbujitas"), "jo_r_lupa_fiapos": ("fiapos na pedra", "fine needles", "hilitos en la piedra"),
    "jo_r_lupa_desliza": ("ponteiro desliza", "hand glides", "aguja se desliza"), "jo_r_lupa_pula": ("ponteiro pula", "hand ticks", "aguja salta"),
    # lições (explicam na tela as primeiras vezes e ficam no caderno)
    "jo_licao_balanca_peso": ("Ouro é pesado: no mesmo tamanho, imitação pesa quase a metade.", "Gold is heavy: same size, an imitation weighs about half.", "El oro pesa: del mismo tamaño, una imitación pesa casi la mitad."),
    "jo_licao_toque_ouro": ("O ácido não mexe no risco de ouro: ele continua dourado.", "Acid doesn't touch a gold streak: it stays golden.", "El ácido no toca el trazo de oro: sigue dorado."),
    "jo_licao_toque_prata": ("Risco claro que não some: prata de verdade.", "A pale streak that stays: real silver.", "Trazo claro que no desaparece: plata de verdad."),
    "jo_licao_toque_verde": ("Risco que fica verde é latão com uma pele de ouro.", "A streak that turns green is brass with a gold skin.", "Un trazo que se pone verde es latón con una piel de oro."),
    "jo_licao_toque_nada": ("Se o risco some no ácido, era só tinta em cima de aço.", "If the streak vanishes in acid, it was only coating on steel.", "Si el trazo desaparece con el ácido, era solo pintura sobre acero."),
    "jo_licao_ima_gruda": ("Ouro, prata e latão não grudam em ímã. Grudou, é aço.", "Gold, silver and brass don't stick to magnets. If it sticks, it's steel.", "El oro, la plata y el latón no se pegan al imán. Si se pega, es acero."),
    "jo_licao_ima_nada": ("Não puxou: não é aço. Mas pode ser latão, que também não gruda.", "No pull: not steel. It could still be brass, which doesn't stick either.", "No atrajo: no es acero. Pero puede ser latón, que tampoco se pega."),
    "jo_licao_luz_branca": ("Diamante devolve faísca branca e forte.", "Diamond throws back strong white sparks.", "El diamante devuelve chispas blancas y fuertes."),
    "jo_licao_luz_arcoiris": ("Arco-íris demais é zircônia: bonita, mas barata.", "Too much rainbow means cubic zirconia: pretty but cheap.", "Demasiado arcoíris es circonita: linda pero barata."),
    "jo_licao_luz_fosca": ("Luz que morre dentro da pedra: vidro.", "Light that dies inside the stone: glass.", "Luz que muere dentro de la piedra: vidrio."),
    "jo_licao_luz_acende": ("Rubi e esmeralda acendem por dentro, como brasa.", "Rubies and emeralds glow inside, like embers.", "El rubí y la esmeralda se encienden por dentro, como brasa."),
    "jo_licao_medidor_alto": ("Cinco luzes: só o diamante gela a ponta desse jeito.", "Five lights: only diamond cools the tip like that.", "Cinco luces: solo el diamante enfría así la punta."),
    "jo_licao_medidor_baixo": ("Duas luzes: pedra natural colorida, rubi ou esmeralda.", "Two lights: natural coloured stone, ruby or emerald.", "Dos luces: piedra natural de color, rubí o esmeralda."),
    "jo_licao_medidor_nada": ("Nenhuma luz: vidro ou zircônia.", "No lights: glass or cubic zirconia.", "Ninguna luz: vidrio o circonita."),
    "jo_licao_lupa_bom": ("Carimbo nítido e reto costuma ser de oficina séria.", "A crisp, straight stamp usually means a serious workshop.", "Un sello nítido y recto suele ser de taller serio."),
    "jo_licao_lupa_tremido": ("Carimbo tremido é o truque mais velho: qualquer um bate um 750.", "A shaky stamp is the oldest trick: anyone can punch a 750.", "Un sello movido es el truco más viejo: cualquiera marca un 750."),
    "jo_licao_lupa_sem": ("Sem carimbo não prova nada, mas pede outro exame.", "No stamp proves nothing, but calls for another test.", "Sin sello no prueba nada, pero pide otro examen."),
    "jo_licao_lupa_gasto": ("Beirada descascada mostra o metal de baixo: é banho.", "A worn edge shows the metal underneath: it's plated.", "El borde descascarado muestra el metal de abajo: es baño."),
    "jo_licao_lupa_risco": ("Risco fundo derruba o preço: dá pra usar na conversa.", "Deep scratches lower the price: use them when haggling.", "Las rayas hondas bajan el precio: sirve para regatear."),
    "jo_licao_lupa_lisa": ("Beirada perfeita: ou é maciça, ou é nova demais.", "A perfect edge: either solid, or too new.", "Borde perfecto: o es maciza, o es demasiado nueva."),
    "jo_licao_lupa_limpa": ("Pedra limpa pode ser diamante ou zircônia. A luz e o medidor separam.", "A clean stone may be diamond or zirconia. Light and tester tell them apart.", "Una piedra limpia puede ser diamante o circonita. La luz y el medidor las separan."),
    "jo_licao_lupa_bolhas": ("Bolhinha redonda só existe em vidro.", "Round bubbles only exist in glass.", "Las burbujas redondas solo existen en el vidrio."),
    "jo_licao_lupa_fiapos": ("Fiapos por dentro são a impressão digital da pedra natural.", "Needles inside are a natural stone's fingerprint.", "Los hilitos por dentro son la huella de la piedra natural."),
    "jo_licao_lupa_desliza": ("Ponteiro que desliza é máquina mecânica: vale muito mais.", "A gliding hand means a mechanical movement: worth far more.", "La aguja que se desliza es máquina mecánica: vale mucho más."),
    "jo_licao_lupa_pula": ("Ponteiro que pula de segundo em segundo é de pilha.", "A hand that ticks second by second runs on a battery.", "La aguja que salta segundo a segundo es de pila."),
    # na pechincha
    "pz_arg_falso": ("Dizer que é imitação", "Say it's an imitation", "Decir que es imitación"),
    "pz_falso_cola": ("Não pode ser! Comprei como se fosse de verdade... R$ {v}, então.", "It can't be! I bought it as the real thing... R$ {v}, then.", "¡No puede ser! La compré como si fuera de verdad... R$ {v}, entonces."),
    "pz_falso_nada": ("Ih... preciso ir. Me devolve a peça.", "Uh... I have to go. Give me the piece back.", "Uy... me tengo que ir. Devuélveme la pieza."),
    "pz_falso_azeda": ("Imitação?! Isso é da minha família! Você examinou direito?", "An imitation?! That's a family piece! Did you even look?", "¡¿Imitación?! ¡Eso es de mi familia! ¿La miraste bien?"),
})
falas("pz_digo_falso", [("Sinto dizer, mas não é o que te venderam.", "Sorry to say, but it's not what they sold you.", "Siento decirlo, pero no es lo que te vendieron."),
                        ("Olha o risco, o peso... isto aqui é imitação.", "Look at the streak, the weight... this is an imitation.", "Mira el trazo, el peso... esto es imitación.")])

CINZA, JEANS, LINHO, VINHO = "#5B6570", "#3E5C8A", "#EAD9B8", "#8E2F4A"


def juntar(E, sv):
    """Chamado por estacoes.py: os serviços da costura, da joalheria e dos encontros."""
    R, C = "roupas", "est_costura"
    jeans = {"id": "jeans", "ops": [["linha_grossa", "linha", "#F2B33D"], ["linha_fina", "linha_fina", "#F2B33D"], ["linha_viva", "linha", "#D9382E"]]}
    sv(R, "pregar_botao", C, "cliente", 0, 34, [["botao", {"desenho": "$des", "cores": ["#DCE9F7", "$cor"], "linha": "#3A4A66"}]],
       ("Botão que caiu", "Lost button", "Botón caído"), ("Linha pelos furos, igual aos outros, e bem firme.", "Thread through the holes, matching the rest, nice and firm.", "Hilo por los agujeros, igual a los otros y bien firme."),
       ("O botão pulou no meio da reunião. Achei ele no café.", "The button popped off mid-meeting. I found it in my coffee.", "El botón saltó en plena reunión. Lo encontré en el café."),
       item={"roupa": "camisa_social"}, sorteia={"des": ["x", "paralelo", "quadrado"], "cor": ["#F7F2E6", "#8F6038", "#2F4F8F"]})
    sv(R, "fechar_rasgo", C, "cliente", 1, 52, [["rasgo", {"cores": [JEANS, "#2C4468"], "linha": "#F2B33D", "pergunta": {"id": "joelho", "ops": [["pano_lona", "pano_firme", "#35507C"], ["pano_leve", "pano_fino", "#CFE0F2"], ["pano_la", "pano_grosso", "#C9B79C"]]}}]],
       ("Rasgo no joelho", "Torn knee", "Rasgón en la rodilla"), ("Escolher o retalho que aguenta e costurar em volta.", "Pick a patch that lasts and stitch around it.", "Elegir un parche que aguante y coser alrededor."),
       ("Fui amarrar o sapato e ouvi um barulho triste.", "I bent down to tie my shoe and heard a sad noise.", "Me agaché a atarme el zapato y oí un ruido triste."), item={"roupa": "calca", "cores": [JEANS, "#F2B33D"]})
    sv(R, "bainha_maquina", C, "ambos", 1, 58, [["maquina", {"caminho": "barra", "comp": 1.0, "roupa": "calca", "cores": [JEANS, "#F2B33D"], "pergunta": jeans}]],
       ("Bainha de jeans", "Jeans hem", "Dobladillo de jeans"), ("A linha certa e o pé leve no pedal.", "The right thread and a light foot on the pedal.", "El hilo correcto y el pie suave en el pedal."),
       ("Comprei no tamanho certo. Eu é que não cresci.", "I bought the right size. It's me that didn't grow.", "Compré la talla correcta. El que no creció fui yo."), item={"roupa": "calca", "cores": [JEANS, "#F2B33D"]})
    sv(R, "ajuste_medida", C, "cliente", 2, 76, [["ajuste", {"roupa": "vestido", "cores": [VINHO, "#F3C6E0"]}], ["maquina", {"caminho": "curva", "comp": 1.0, "roupa": "vestido", "cores": [VINHO, "#F3C6E0"], "linha": "#F3C6E0"}]],
       ("Vestido na medida", "Made-to-fit dress", "Vestido a medida"), ("Fazer a conta da folga, alfinetar e costurar a curva da cintura.", "Work out the ease, pin it and sew the waist curve.", "Calcular la holgura, prender con alfileres y coser la curva de la cintura."),
       ("Era da minha irmã. Ela é dois dedos mais larga, mas não conta pra ela.", "It was my sister's. She's two fingers wider, but don't tell her.", "Era de mi hermana. Ella es dos dedos más ancha, pero no se lo digas."), item={"roupa": "vestido", "cores": [VINHO, "#F3C6E0"]})
    sv(R, "trocar_ziper", C, "cliente", 3, 84, [["ziper", {"cores": ["#3F6B57", "#2A2D33"], "pergunta": {"id": "casaco_ziper", "ops": [["ziper_grosso", "ziper_grosso", "#2A2D33"], ["ziper_curto", "ziper_curto", "#2A2D33"], ["ziper_fino", "ziper_longo", "#E8B7C8"]]}}],
                                                       ["maquina", {"caminho": "reta", "comp": 0.9, "roupa": "casaco", "cores": ["#3F6B57", "#2A2D33"], "linha": "#DCE9DD"}]],
       ("Zíper quebrado", "Broken zipper", "Cierre roto"), ("Desmanchar, trocar, testar e costurar o zíper novo.", "Unpick, swap, test and sew the new zipper.", "Descoser, cambiar, probar y coser el cierre nuevo."),
       ("Fiquei preso dentro dele ontem. Jantei de casaco.", "I got stuck inside it yesterday. I had dinner in my coat.", "Ayer me quedé atrapado adentro. Cené con el abrigo."), item={"roupa": "casaco", "cores": ["#3F6B57", "#2A2D33"]})
    sv(R, "blusa_danca", C, "encomenda", 4, 104, [["corte", {"roupa": "camiseta", "cores": ["#4BA3A0", "#F6F1E7"], "pergunta": {"id": "esticar", "ops": [["pano_malha", "pano_malha", "#4BA3A0"], ["pano_lona", "pano_firme", "#B58A4A"], ["pano_leve", "pano_fino", LINHO]]}}],
                                                         ["maquina", {"caminho": "curva", "comp": 1.1, "roupa": "camiseta", "cores": ["#4BA3A0", "#F6F1E7"], "linha": "#F6F1E7", "pergunta": {"id": "malha", "ops": [["ponto_zigue", "ponto_zigue", "#F6F1E7"], ["ponto_reto", "ponto_reto", "#F6F1E7"], ["ponto_solto", "ponto_solto", "#F6F1E7"]]}}]],
       ("Blusa de dança", "Dance top", "Blusa de baile"), ("Cortar na malha e costurar com um ponto que estica.", "Cut from knit and sew with a stretchy stitch.", "Cortar en punto y coser con una puntada que estira."), xp=24)
    E["est_joias"] = ([R], 9, 1480, [1.7, 1.45, 0.85], 14, ("Balcão da joalheria", "Jewelry counter", "Mostrador de joyería"), {"restaura": False})
    J = "est_joias"
    sv(R, "avaliar_joia", J, "cliente", 0, 78, [["avaliar", {}]],
       ("Avaliar uma joia", "Appraise a piece", "Tasar una joya"), ("O dono só quer saber a verdade: metal, pedra e valor.", "The owner just wants the truth: metal, stone and value.", "El dueño solo quiere la verdad: metal, piedra y valor."),
       ("Minha tia jura que é de verdade. Minha tia também jura que viu um disco voador.", "My aunt swears it's real. My aunt also swears she saw a flying saucer.", "Mi tía jura que es de verdad. Mi tía también jura que vio un platillo volador."), xp=24)
    sv(R, "joia_usada", J, "usado", 1, 400, [["avaliar", {}]],
       ("Joia à venda", "Jewelry for sale", "Joya en venta"), ("Examinar, descobrir se é de verdade e negociar o preço.", "Examine it, find out if it's real and negotiate.", "Examinar, descubrir si es de verdad y negociar."),
       ("Ganhei de um ex. Quero transformar em viagem.", "It's from my ex. I want to turn it into a trip.", "Me la regaló un ex. Quiero convertirla en un viaje."),
       ("Joia usada", "Used jewelry", "Joya usada"), xp=26)
    sv(R, "polir_aliancas", J, "encomenda", 0, 62, [["esfregar", {"base": "joia_alianca", "cores": ["#F2B632", "#EAF6FF"], "largura": 0.34, "n": 6, "ferramenta": "pano", "txt": "polir", "cor": "#6A5A48"}],
                                                          ["esfregar", {"base": "joia_anel", "cores": ["#DCE2EA", "#D0103A"], "largura": 0.34, "n": 7, "ferramenta": "escova", "txt": "polir", "cor": "#5E6670"}]],
       ("Polir pro casamento", "Polish for the wedding", "Pulir para la boda"), ("Tirar o encardido da aliança e do anel.", "Clean the grime off the band and the ring.", "Quitar la suciedad de la alianza y del anillo."))
    sv(R, "vestido_verao", C, "encomenda", 8, 158, [["corte", {"roupa": "vestido", "cores": [LINHO, "#D98C4A"], "pergunta": {"id": "verao", "ops": [["pano_leve", "pano_fino", LINHO], ["pano_la", "pano_grosso", "#8C5A4A"], ["pano_lona", "pano_firme", CINZA]]}}],
                                                           ["maquina", {"caminho": "onda", "comp": 1.1, "roupa": "vestido", "cores": [LINHO, "#D98C4A"], "linha": "#D98C4A"}],
                                                           ["ziper", {"cores": [LINHO, LINHO], "pergunta": {"id": "vestido_ziper", "ops": [["ziper_fino", "ziper_longo", "#DCC79E"], ["ziper_grosso", "ziper_grosso", "#2A2D33"], ["ziper_curto", "ziper_curto", "#DCC79E"]]}}]],
       ("Vestido do zero", "Dress from scratch", "Vestido desde cero"), ("Do tecido ao zíper: o serviço completo de quem costura de verdade.", "From fabric to zipper: the full job for a real tailor.", "De la tela al cierre: el trabajo completo de quien cose de verdad."), xp=34)


def escrever():
    for i, nome in enumerate(["ptbr", "en", "es"]):
        (RAIZ / "data/textos" / f"oficios_{nome}.json").write_text(
            json.dumps({k: v[i] for k, v in X.items()}, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(len(X), "textos")


if __name__ == "__main__":
    escrever()
