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


def escrever():
    for i, nome in enumerate(["ptbr", "en", "es"]):
        (RAIZ / "data/textos" / f"oficios_{nome}.json").write_text(
            json.dumps({k: v[i] for k, v in X.items()}, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(len(X), "textos")


if __name__ == "__main__":
    escrever()
