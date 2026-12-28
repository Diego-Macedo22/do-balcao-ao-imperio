#!/usr/bin/env python3
"""Conversas com escolha no balcão (src/bairro/conversas.gd). Fonte única: escreva aqui, nos três idiomas, e rode
    python3 fontes_dados/conversas.py
Gera data/conversas.json (regras e efeitos, sem texto) e data/textos/conversas_<idioma>.json.

quem: id de um fixo; "vizinho" (qualquer conhecido); "fregues" (quem ganhou apelido); "rosto" (ainda sem nome);
"comum" (cliente que ninguém conhece); "seu_bigode" (o rival, de visita).
se: condições (Conversas._bate). repete: dias até poder voltar (sem repete = uma vez na vida). agenda: só vem marcada por outra
escolha. sem_pedido: veio só conversar. padrao: a resposta que a equipe dá se você não for até lá.
"""
import json
import pathlib

RAIZ = pathlib.Path(__file__).resolve().parent.parent
textos = {"ptbr": {}, "en": {}, "es": {}}
conversas, saudacoes, boatos = [], [], {}


def txt(chave, trio):
    assert len(trio) == 3, chave
    for idioma, t in zip(textos, trio):
        assert chave not in textos[idioma], chave
        textos[idioma][chave] = t


def c(id, quem, falas, ops, **kw):
    for i, f in enumerate(falas):
        txt(f"cv_{id}_f{i + 1}", f)
    lista = []
    for i, (t, r, ef, *resto) in enumerate(ops):
        txt(f"cv_{id}_{i + 1}", t)
        txt(f"cv_{id}_{i + 1}r", r)
        lista.append({"ef": ef, **(resto[0] if resto else {})})
    conversas.append({"id": id, "quem": quem, "falas": len(falas), "opcoes": lista, "padrao": kw.pop("padrao", 0), **kw})


def boato(k, mov, pac, dias, trio):
    boatos[k] = {"mov": mov, "pac": pac, "dias": dias}
    txt(f"bai_boato_{k}", trio)


def oi(quem, se, trio):
    txt(f"cv_oi_{len(saudacoes) + 1}", trio)
    saudacoes.append({"quem": quem, "se": se})


# --- Cliente comum: conversa curta, do dia a dia ------------------------------------------------------------------

c("recomenda", "comum",
  [("Primeira vez aqui. O que você me recomenda?", "First time here. What do you recommend?", "Es mi primera vez aquí. ¿Qué me recomiendas?"),
   ("Li o cardápio três vezes e fiquei com mais dúvida. Escolhe por mim?", "I read the menu three times and got more confused. Will you choose for me?", "Leí la carta tres veces y ahora dudo más. ¿Eliges por mí?"),
   ("Tô com fome e sem ideia. Me surpreende.", "I'm hungry and out of ideas. Surprise me.", "Tengo hambre y cero ideas. Sorpréndeme.")],
  [], especial="recomenda", repete=0, peso=5, se={"pratos": 3})
c("pressa", "comum",
  [("Meu ônibus passa daqui a pouco. Dá tempo de comer?", "My bus comes in a bit. Do I have time to eat?", "Mi bus pasa en un rato. ¿Me da tiempo a comer?"),
   ("Tô no intervalo do trabalho e o relógio não gosta de mim. Dá pra ser rápido?", "I'm on my work break and the clock hates me. Can you be quick?", "Estoy en el descanso del trabajo y el reloj me odia. ¿Puede ser rápido?")],
  [(("Dá! Vou correr com o seu", "Sure! I'll rush yours", "¡Sí! El tuyo sale volando"),
    ("Se chegar a tempo, a gorjeta é caprichada!", "If it makes it in time, there's a nice tip!", "¡Si llega a tiempo, la propina va a ser buena!"), {"pressa": 0.75, "capricho": 1.4}),
   (("Com calma sai melhor", "Good food takes its time", "Con calma sale mejor"),
    ("Tá certo. Ônibus tem outro. Fome boa assim, não.", "Fair enough. There's always another bus. Not another hunger like this.", "Tienes razón. Otro bus hay. Otra hambre así, no."), {"coracoes": 1}),
   (("Vai no próximo ônibus, ué", "Just take the next bus", "Pues toma el siguiente bus"),
    ("Hum. Prático. Meio seco, mas prático.", "Hm. Practical. A bit dry, but practical.", "Mmm. Práctico. Un poco seco, pero práctico."), {"coracoes": -1})],
  repete=0, peso=3, padrao=1)
c("dividir", "comum",
  [("Se eu pedir um, dá pra dividir em dois? É que eu tô de dieta. Uma dieta de metade.", "If I order one, can you split it in two? I'm on a diet. A half diet.", "Si pido uno, ¿lo puedes partir en dos? Estoy a dieta. Una dieta de mitad.")],
  [(("Corto no meio, sem problema", "I'll cut it in half, no problem", "Lo corto al medio, sin problema"),
    ("Metade agora, metade daqui a cinco minutos.", "Half now, half in five minutes.", "Una mitad ahora, la otra en cinco minutos."), {"coracoes": 1, "gentileza": True}),
   (("Metade da dieta pede uma fritas", "Half a diet calls for fries", "Media dieta pide unas papas"),
    ("Você é péssima influência. Põe a fritas!", "You're a terrible influence. Add the fries!", "Eres una pésima influencia. ¡Pon las papas!"), {"fritas": True}, {"precisa_fritas": True}),
   (("Aqui a gente só trabalha com inteiro", "We only do whole ones here", "Aquí solo trabajamos con enteros"),
    ("Entendi. O inteiro também tem metades.", "Got it. A whole has halves too.", "Entiendo. El entero también tiene mitades."), {})],
  repete=2, peso=2, padrao=0)
c("cheiro", "comum",
  [("Eu ia pra academia. Aí senti esse cheiro da esquina. De quem é a culpa?", "I was going to the gym. Then I smelled this from the corner. Whose fault is it?", "Yo iba al gimnasio. Y sentí este olor desde la esquina. ¿De quién es la culpa?")],
  [(("Minha. E eu faria de novo", "Mine. And I'd do it again", "Mía. Y lo haría otra vez"),
    ("Confissão aceita. Vou contar pra academia inteira.", "Confession accepted. I'll tell the whole gym.", "Confesión aceptada. Se lo voy a contar a todo el gimnasio."), {"boato": "cheiro"}),
   (("Tua. Você podia ter prendido a respiração", "Yours. You could've held your breath", "Tuya. Podías aguantar la respiración"),
    ("Eu tentei. Durou meio quarteirão.", "I tried. Lasted half a block.", "Lo intenté. Aguanté media cuadra."), {"coracoes": 1}),
   (("Amanhã você vai em dobro", "Go twice tomorrow", "Mañana vas el doble"),
    ("Amanhã eu passo aqui em dobro, isso sim.", "Tomorrow I'll come here twice, that's what.", "Mañana vengo aquí el doble, eso sí."), {"capricho": 1.1})],
  repete=3, peso=2, padrao=1)
c("troco", "comum",
  [("Só tenho nota alta. Tem troco ou eu começo a chorar agora?", "I only have a big bill. Got change, or do I start crying now?", "Solo tengo un billete grande. ¿Hay cambio o empiezo a llorar ya?")],
  [(("Tem sim, fica tranquilo por aqui", "Sure do, relax", "Claro que hay, sin estrés"),
    ("Ufa. Já tava ensaiando a lágrima.", "Phew. I was already rehearsing the tear.", "Uf. Ya estaba ensayando la lágrima."), {"coracoes": 1}),
   (("O troco pode virar gorjeta...", "The change could become a tip...", "El cambio puede volverse propina..."),
    ("Olha a cara de pau! Gostei. Mas capricha.", "The nerve! I like it. But make it good.", "¡Qué cara dura! Me gusta. Pero esmérate."), {"capricho": 1.25, "pressa": 0.9})],
  repete=3, peso=2, padrao=0)
c("mais_barato", "comum",
  [("Do outro lado da rua tá mais barato. Me dá um motivo pra ficar.", "It's cheaper across the street. Give me a reason to stay.", "Enfrente está más barato. Dame un motivo para quedarme.")],
  [(("Aqui eu sei o que vai dentro", "Here I know what goes in it", "Aquí yo sé lo que lleva dentro"),
    ("...Isso foi sobre o lanche de lá? Tô ficando.", "...Was that about their food? I'm staying.", "...¿Eso fue por la comida de allá? Me quedo."), {"capricho": 1.1}),
   (("Prova. Se não gostar, eu te levo lá", "Try it. If you don't like it, I'll walk you there", "Prueba. Si no te gusta, te llevo hasta allá"),
    ("Confiança assim eu respeito. Mas vou julgar.", "I respect that confidence. But I will judge.", "Esa confianza la respeto. Pero voy a juzgar."), {"capricho": 1.3, "pressa": 0.9}),
   (("O motivo é a companhia", "The reason is the company", "El motivo es la compañía"),
    ("Ih, me ganhou. Que raiva.", "Ugh, you got me. How annoying.", "Uy, me convenciste. Qué rabia."), {"coracoes": 2})],
  repete=2, peso=4, padrao=2, se={"rival": True})
c("primeiro_encontro", "comum",
  [("Marquei um encontro aqui e a pessoa tá atrasada. Peço agora ou espero com fome e dignidade?", "I set up a date here and they're late. Do I order now or wait with hunger and dignity?", "Quedé aquí con alguien y llega tarde. ¿Pido ya o espero con hambre y dignidad?")],
  [(("Pede. De barriga cheia a conversa rende", "Order. Talk flows better on a full stomach", "Pide. Con la panza llena se conversa mejor"),
    ("Sábias palavras. E se a pessoa não vier, eu como o dela.", "Wise words. And if they don't show, I'll eat theirs.", "Sabias palabras. Y si no viene, me como lo suyo."), {"coracoes": 1}),
   (("Eu faço bonito, pra impressionar", "I'll make it pretty, to impress", "Lo hago bonito, para impresionar"),
    ("Isso! Que pareça que eu sou chique.", "Yes! Make me look fancy.", "¡Eso! Que parezca que soy elegante."), {"capricho": 1.3, "pressa": 0.9}),
   (("Relaxa, atraso é charme", "Relax, being late is charming", "Tranquilidad, llegar tarde es encanto"),
    ("Então essa pessoa é MUITO charmosa.", "Then this person is VERY charming.", "Entonces esta persona es MUY encantadora."), {})],
  repete=4, peso=2, padrao=0)
c("sem_graca", "comum",
  [("Hoje foi um dia daqueles. Nem fala comigo. Tá bom, pode falar.", "Today was one of those days. Don't talk to me. Okay, fine, talk.", "Hoy fue un día de esos. Ni me hables. Bueno, sí, háblame.")],
  [(("Senta aí que eu resolvo com comida", "Have a seat, I'll fix it with food", "Siéntate, que lo arreglo con comida"),
    ("É a melhor proposta que eu ouvi hoje.", "Best offer I've heard all day.", "Es la mejor propuesta que me hicieron hoy."), {"coracoes": 2, "gentileza": True}),
   (("Quer contar o que houve?", "Want to tell me what happened?", "¿Quieres contar qué pasó?"),
    ("A impressora. Foi a impressora. Obrigado por perguntar.", "The printer. It was the printer. Thanks for asking.", "La impresora. Fue la impresora. Gracias por preguntar."), {"coracoes": 1, "gentileza": True}),
   (("...", "...", "..."),
    ("Respeito o silêncio. Um lanche, por favor.", "I respect the silence. Some food, please.", "Respeto el silencio. Algo de comer, por favor."), {})],
  repete=3, peso=2, padrao=2)

# --- Qualquer conhecido -------------------------------------------------------------------------------------------

c("cabelo", "vizinho",
  [("O Bigode anda dizendo que acharam um cabelo no lanche daqui. Quer que eu fale alguma coisa por aí?", "Bigode is telling people someone found a hair in your food. Want me to say something around town?", "El Bigode anda diciendo que encontraron un pelo en la comida de aquí. ¿Quieres que diga algo por ahí?")],
  [(("Fala que a cozinha tá aberta pra visita", "Say the kitchen is open for visits", "Di que la cocina está abierta a visitas"),
    ("Aí sim! Quem não deve, abre a porta.", "That's it! Nothing to hide, open the door.", "¡Eso! Quien nada debe, abre la puerta."), {"limpeza": True}),
   (("Fala que o cabelo era do bigode dele", "Say the hair was from his mustache", "Di que el pelo era de su bigote"),
    ("HAHAHA! Isso vai rodar a cidade antes do almoço.", "HAHAHA! That'll be all over town before lunch.", "¡JAJAJA! Eso da la vuelta a la ciudad antes del almuerzo."), {"boato": "bigode_cabelo", "honra": -1, "anula_boato": True}),
   (("Não fala nada", "Don't say anything", "No digas nada"),
    ("Silêncio elegante. Não sei se funciona, mas é bonito.", "Elegant silence. Not sure it works, but it's pretty.", "Silencio elegante. No sé si funciona, pero es bonito."), {})],
  se={"jogada": "boato"}, repete=3, peso=4, padrao=2)
c("critico_chorou", "vizinho",
  [("O crítico elogiou vocês! Já tão dizendo que ele chorou comendo. Chorou mesmo?", "The critic praised you! People are already saying he cried while eating. Did he?", "¡El crítico los elogió! Ya dicen que lloró comiendo. ¿De verdad lloró?")],
  [(("Uma lágrima discreta", "One discreet tear", "Una lágrima discreta"),
    ("Que classe. Vou contar assim mesmo.", "So classy. I'll tell it just like that.", "Qué clase. Lo voy a contar así mismo."), {"boato": "critico_lagrima"}),
   (("Chorou, soluçou e pediu a receita", "Cried, sobbed and asked for the recipe", "Lloró, sollozó y pidió la receta"),
    ("Meu Deus. Tenho que ligar pra minha irmã.", "Oh my. I have to call my sister.", "Dios mío. Tengo que llamar a mi hermana."), {"boato": "critico_prantos"}),
   (("Só fiz meu trabalho", "I just did my job", "Solo hice mi trabajo"),
    ("Humildade e chapa quente. Combinação perigosa.", "Humility and a hot grill. Dangerous combo.", "Humildad y plancha caliente. Combinación peligrosa."), {"v": 1, "gentileza": True})],
  se={"critico_bom": 2}, repete=6, peso=5)
c("indicou", "vizinho",
  [("Falei de você pra {amigo}. Falei TÃO bem que agora não dá mais pra você errar.", "I told {amigo} about you. I talked you up SO much that now you can't mess up.", "Le hablé de ti a {amigo}. Hablé TAN bien que ahora ya no puedes fallar.")],
  [(("Pode mandar vir!", "Send them over!", "¡Que venga!"),
    ("Já mandei. Capricha, que é meu nome em jogo.", "Already did. Make it good, my name's on the line.", "Ya le dije. Esmérate, que está en juego mi nombre."), {"v": 1, "traz_amigo": True}),
   (("Sem pressão, né?", "No pressure, right?", "Sin presión, ¿no?"),
    ("Pressão é na panela. Aqui é confiança.", "Pressure is for cookers. This is trust.", "La presión es para la olla. Esto es confianza."), {"v": 1, "traz_amigo": True})],
  se={"v": 5}, repete=6)
c("aniversario", "fregues",
  [("Hoje é meu aniversário e eu vim passar aqui. Pronto, falei.", "It's my birthday and I came to spend it here. There, I said it.", "Hoy es mi cumpleaños y vine a pasarlo aquí. Ya está, lo dije.")],
  [(("PARABÉNS PRA VOCÊÊÊ! (puxar o salão)", "HAPPY BIRTHDAY TO YOUUU! (get the room singing)", "¡CUMPLEAÑOS FELIIIIZ! (que cante el salón)"),
    ("O salão inteiro cantou! Teve um desafinado. Foi perfeito.", "The whole room sang! Someone was off-key. It was perfect.", "¡Cantó todo el salón! Uno desafinó. Fue perfecto."), {"v": 3, "salao": 30, "gentileza": True}),
   (("Parabéns! O lanche é presente", "Happy birthday! The meal's a gift", "¡Felicidades! La comida es un regalo"),
    ("Melhor presente. Ano passado ganhei meia.", "Best gift. Last year I got socks.", "El mejor regalo. El año pasado me dieron medias."), {"v": 2, "conta": "casa"}),
   (("Parabéns! Quantos anos?", "Happy birthday! How old?", "¡Felicidades! ¿Cuántos años?"),
    ("Pergunta perigosa. Vamos falar de comida.", "Dangerous question. Let's talk about food.", "Pregunta peligrosa. Hablemos de comida."), {"v": 1})],
  se={"v": 4}, repete=9, padrao=1)
c("fui_no_bigode", "fregues",
  [("Fui no Bigode ontem. Calma! Só pra comparar. Quer saber o que eu achei ou prefere não saber?", "I went to Bigode's yesterday. Easy! Just to compare. Want to know what I thought, or would you rather not?", "Ayer fui a lo del Bigode. ¡Calma! Solo para comparar. ¿Quieres saber qué me pareció o mejor no?")],
  [(("Conta tudo", "Tell me everything", "Cuéntamelo todo"),
    ("O pão é bom. O resto é saudade daqui.", "The bread is good. The rest made me miss this place.", "El pan es bueno. El resto es extrañar este lugar."), {"v": 1, "xp": 20}),
   (("Traição! (brincando)", "Betrayal! (joking)", "¡Traición! (en broma)"),
    ("Eu mereci. Trouxe até um guardanapo dele de troféu.", "I deserved that. I even brought one of his napkins as a trophy.", "Me lo merezco. Hasta traje una servilleta suya de trofeo."), {"v": 2}),
   (("Da próxima eu cobro o dobro", "Next time I charge double", "La próxima cobro el doble"),
    ("Hã... tá. Era brincadeira, né? Né?", "Uh... okay. That was a joke, right? Right?", "Eh... vale. Era broma, ¿no? ¿No?"), {"v": -1})],
  se={"v": 3, "rival": True}, repete=12)
c("segunda_chance", "rosto",
  [("Eu falei que nunca mais pisava aqui. Aí passei na porta e o cheiro me chamou pelo nome.", "I said I'd never set foot here again. Then I walked by and the smell called me by name.", "Dije que no volvía a pisar aquí. Pasé por la puerta y el olor me llamó por mi nombre.")],
  [(("Hoje é por nossa conta", "Today's on us", "Hoy invita la casa"),
    ("Agora eu fico sem graça de reclamar. Golpe baixo. Gostei.", "Now I feel bad complaining. Low blow. I like it.", "Ahora me da pena quejarme. Golpe bajo. Me gusta."), {"conta": "casa", "v": 2}),
   (("Senta que eu faço direito", "Have a seat, I'll do it right", "Siéntate, que esta vez sale bien"),
    ("Quero ver, hein. Tô de olho e de estômago aberto.", "We'll see. My eyes and my stomach are open.", "A ver, ¿eh? Tengo los ojos y el estómago abiertos."), {"v": 1}),
   (("Você não disse que era nunca mais?", "Didn't you say never again?", "¿No habías dicho que nunca más?"),
    ("Disse. Foi drama meu. Vamos fingir que não ouvi essa.", "I did. I was being dramatic. Let's pretend I didn't hear that.", "Lo dije. Fue drama mío. Hagamos como que no oí eso."), {"v": -1})],
  agenda=True, repete=0, padrao=1)

# --- Bruno, sempre atrasado -----------------------------------------------------------------------------------------

c("bruno_carona", "bruno",
  [("Chefia, tenho entrevista em vinte minutos e tô com molho na camisa. O que eu faço?", "Boss, I have an interview in twenty minutes and there's sauce on my shirt. What do I do?", "Jefatura, tengo una entrevista en veinte minutos y salsa en la camisa. ¿Qué hago?")],
  [(("Toma meu avental e finge que é chef", "Take my apron and pretend you're a chef", "Toma mi delantal y finge que eres chef"),
    ("Genial! Se perguntarem, eu sou o cozinheiro.", "Genius! If they ask, I'm the cook.", "¡Genial! Si preguntan, soy el cocinero."), {"v": 2, "gentileza": True, "depois": ["bruno_avental", 2, 3]}),
   (("Sal e água com gás na mancha", "Salt and sparkling water on the stain", "Sal y agua con gas en la mancha"),
    ("Funcionou! Você é tipo minha mãe, só que com chapa.", "It worked! You're like my mom, but with a grill.", "¡Funcionó! Eres como mi mamá, pero con plancha."), {"v": 1, "depois": ["bruno_emprego", 2, 4]}),
   (("Vai assim mesmo, mostra atitude", "Go like that, show some attitude", "Ve así mismo, muestra actitud"),
    ("Atitude. Sabor barbecue. Fui!", "Attitude. Barbecue flavor. I'm off!", "Actitud. Sabor barbacoa. ¡Me voy!"), {"depois": ["bruno_molho", 2, 3]})],
  se={"v": 1}, padrao=1)
c("bruno_avental", "bruno",
  [("Deu errado e deu certo! Me contrataram... como cozinheiro. Eu não sei cozinhar. Me ensina UMA coisa?", "It went wrong and it went right! They hired me... as a cook. I can't cook. Teach me ONE thing?", "¡Salió mal y salió bien! Me contrataron... de cocinero. No sé cocinar. ¿Me enseñas UNA cosa?")],
  [(("Vira só uma vez, e não aperta a carne", "Flip it only once, and don't press the meat", "Dale vuelta una sola vez y no aplastes la carne"),
    ("Só uma vez e não aperta. Vou tatuar isso.", "Only once and don't press. I'm tattooing that.", "Una sola vez y sin aplastar. Me lo tatúo."), {"v": 2, "gentileza": True, "depois": ["bruno_chefe", 3, 5]}),
   (("Conta a verdade pro seu chefe", "Tell your boss the truth", "Dile la verdad a tu jefe"),
    ("A verdade. Que ideia radical. Vou tentar.", "The truth. What a radical idea. I'll try.", "La verdad. Qué idea radical. Voy a probar."), {"v": 1, "depois": ["bruno_emprego", 2, 4]})],
  agenda=True)
c("bruno_chefe", "bruno",
  [("Virei o melhor da cozinha! A primeira encomenda grande caiu no meu colo e eu disse: \"conheço quem faz melhor\". É sua.", "I'm the best in the kitchen now! The first big order landed on me and I said: \"I know someone who does it better\". It's yours.", "¡Soy el mejor de la cocina! El primer pedido grande me cayó a mí y dije: \"conozco a alguien que lo hace mejor\". Es tuyo.")],
  [(("Fechado! Conta comigo", "Deal! Count on me", "¡Hecho! Cuenta conmigo"),
    ("Sabia! O adiantamento tá aqui. E pela primeira vez, no horário.", "I knew it! Here's the advance. And for the first time ever, on time.", "¡Lo sabía! Aquí está el adelanto. Y por primera vez, a tiempo."), {"v": 2, "din": 90, "xp": 40, "lembranca": "bruno_avental"}),
   (("Fica com ela, você merece", "Keep it, you deserve it", "Quédatelo, te lo mereces"),
    ("...Você acabou de me fazer chorar em horário comercial.", "...You just made me cry during business hours.", "...Me acabas de hacer llorar en horario laboral."), {"v": 3, "gentileza": True, "rep": 0.1, "lembranca": "bruno_avental"})],
  agenda=True, sem_pedido=True)
c("bruno_emprego", "bruno",
  [("Passei na entrevista! Vim pagar uma rodada pra todo mundo que tá aqui. Bem rápido, porque tô atrasado.", "I got the job! I'm here to buy everyone a round. Real quick, because I'm late.", "¡Pasé la entrevista! Vengo a pagar una ronda para todos. Rapidito, que llego tarde.")],
  [(("Parabéns! Aceito", "Congrats! I'll take it", "¡Felicidades! Acepto"),
    ("Um brinde! De refri. Fui!", "A toast! With soda. I'm off!", "¡Un brindis! Con refresco. ¡Me voy!"), {"v": 1, "din": 45, "salao": 25, "lembranca": "bruno_cracha"}),
   (("Hoje quem paga sou eu", "Today it's on me", "Hoy pago yo"),
    ("Chefia... assim eu chego atrasado DE NOVO, de tanta emoção.", "Boss... now I'll be late AGAIN, from all the emotion.", "Jefatura... así llego tarde OTRA VEZ, de tanta emoción."), {"v": 2, "conta": "casa", "lembranca": "bruno_cracha"})],
  agenda=True)
c("bruno_molho", "bruno",
  [("Não passei. Mas o entrevistador lambeu os beiços e perguntou de onde era o molho.", "I didn't get it. But the interviewer licked his lips and asked where the sauce was from.", "No pasé. Pero el entrevistador se relamió y preguntó de dónde era la salsa.")],
  [(("Haha! Então valeu a pena?", "Haha! So it was worth it?", "¡Jaja! ¿Entonces valió la pena?"),
    ("Pra você valeu. Pra mim, foi uma quarta-feira.", "For you, yes. For me it was a Wednesday.", "Para ti sí. Para mí fue un miércoles."), {"v": 1, "boato": "molho"}),
   (("Hoje o seu é por minha conta", "Yours is on me today", "Hoy lo tuyo lo invito yo"),
    ("Você acabou de melhorar minha quarta-feira.", "You just improved my Wednesday.", "Me acabas de mejorar el miércoles."), {"v": 1, "conta": "casa"})],
  agenda=True)

# --- Gabi, exigente e justa ---------------------------------------------------------------------------------------------

c("gabi_teste", "gabi",
  [("Eu não peço fiado. Eu solicito um prazo. É possível?", "I don't ask for credit. I request a deadline. Is that possible?", "Yo no pido fiado. Solicito un plazo. ¿Es posible?")],
  [(("Prazo concedido", "Deadline granted", "Plazo concedido"),
    ("Ótimo. Pago no dia, na hora e no centavo.", "Excellent. I'll pay on the day, on the hour, to the cent.", "Excelente. Pago el día, a la hora y al centavo."), {"conta": "pendura", "v": 1}),
   (("Hoje não dá, Gabi", "Not today, Gabi", "Hoy no se puede, Gabi"),
    ("Era um teste. Você tem critério. Aqui está o cartão que eu sempre tive.", "It was a test. You have standards. Here's the card I've had all along.", "Era una prueba. Tienes criterio. Aquí está la tarjeta que siempre tuve."), {"v": 1})],
  se={"dia": 3, "deve": False}, padrao=1)
c("gabi_cardapio", "gabi",
  [("Seu cardápio tem um erro de português. Eu achei há três dias e não consigo mais dormir.", "Your menu has a spelling mistake. I found it three days ago and I can't sleep anymore.", "Tu carta tiene una falta de ortografía. La encontré hace tres días y ya no duermo.")],
  [(("Corrige pra mim, por favor?", "Fix it for me, please?", "¿Me la corriges, por favor?"),
    ("Trouxe caneta. Trouxe régua. Eu tava esperando esse convite.", "I brought a pen. I brought a ruler. I was waiting for this invitation.", "Traje lapicera. Traje regla. Esperaba esta invitación."), {"v": 2, "rep": 0.05, "depois": ["gabi_revisora", 2, 4]}),
   (("É de propósito, é charme", "It's on purpose, it's charm", "Es a propósito, es encanto"),
    ("Charme com cedilha errada. Vou respirar fundo.", "Charm with bad spelling. I'll take a deep breath.", "Encanto con mala ortografía. Voy a respirar hondo."), {"v": -1, "boato": "erro_cardapio"}),
   (("Vou arrumar amanhã", "I'll fix it tomorrow", "Lo arreglo mañana"),
    ("Amanhã. Eu vou conferir amanhã.", "Tomorrow. I will check tomorrow.", "Mañana. Lo voy a revisar mañana."), {})],
  se={"v": 3}, padrao=2)
c("gabi_revisora", "gabi",
  [("Revisei o cardápio, a placa e o bilhete do banheiro. Trouxe também um quadro. O seu, torto, me incomodava.", "I proofread the menu, the sign and the restroom note. I also brought a picture. Yours was crooked and it bothered me.", "Revisé la carta, el cartel y la nota del baño. También traje un cuadro. El tuyo, torcido, me molestaba.")],
  [(("Adorei! Vou pendurar", "Love it! I'll hang it", "¡Me encanta! Lo cuelgo"),
    ("No nível, por favor. Eu tenho um aplicativo.", "Level, please. I have an app for that.", "Nivelado, por favor. Tengo una aplicación."), {"v": 2, "presente": "quadro_menu", "lembranca": "gabi_regua"}),
   (("Quanto eu te devo?", "How much do I owe you?", "¿Cuánto te debo?"),
    ("Nada. Mas nunca mais escreva \"mussarela\" daquele jeito.", "Nothing. But never write \"mozzarella\" like that again.", "Nada. Pero nunca más escribas \"mozzarella\" así."), {"v": 1, "presente": "quadro_menu", "lembranca": "gabi_regua"})],
  agenda=True)

# --- Enzo, estudante ----------------------------------------------------------------------------------------------------

c("enzo_wifi", "enzo",
  [("Tenho prova amanhã e lá em casa a internet caiu. Posso ficar estudando aqui até fechar?", "I have an exam tomorrow and the internet's down at home. Can I study here until you close?", "Tengo examen mañana y en casa se cayó internet. ¿Puedo estudiar aquí hasta que cierres?")],
  [(("Claro. E o lanche é por minha conta", "Sure. And the food's on me", "Claro. Y la comida la invito yo"),
    ("Se eu passar, metade da nota é sua.", "If I pass, half the grade is yours.", "Si apruebo, media nota es tuya."), {"v": 2, "conta": "casa", "depois": ["enzo_passou", 2, 3]}),
   (("Pode, mas consome alguma coisa", "Sure, but order something", "Puedes, pero consume algo"),
    ("Justo. Vou consumir ansiedade e um lanche.", "Fair. I'll have some anxiety and a sandwich.", "Justo. Voy a consumir ansiedad y un sándwich."), {"v": 1, "depois": ["enzo_quase", 2, 3]}),
   (("Hoje a mesa vai fazer falta", "I'll need the table today", "Hoy necesito la mesa"),
    ("Entendi. Vou estudar no ponto de ônibus. Tem luz.", "Got it. I'll study at the bus stop. It has light.", "Entiendo. Estudio en la parada del bus. Tiene luz."), {"v": -1, "depois": ["enzo_onibus", 3, 4]})],
  se={"v": 1}, padrao=1)
c("enzo_passou", "enzo",
  [("DEZ! Eu tirei DEZ! O professor perguntou qual cursinho eu faço e eu dei o seu endereço.", "A PERFECT TEN! The teacher asked what tutoring I take and I gave him your address.", "¡DIEZ! ¡Saqué un DIEZ! El profesor preguntó a qué academia voy y le di tu dirección.")],
  [(("Põe na lousa: aqui se estuda!", "Write it on the board: people study here!", "Ponlo en la pizarra: ¡aquí se estudia!"),
    ("Amanhã isso aqui vira biblioteca. Uma biblioteca com fritas.", "Tomorrow this place becomes a library. A library with fries.", "Mañana esto se vuelve biblioteca. Una biblioteca con papas."), {"v": 2, "boato": "nota_dez", "lembranca": "enzo_prova"}),
   (("O mérito é todo seu", "The credit is all yours", "El mérito es todo tuyo"),
    ("Eu sei. Mas o lanche ajudou. Toma, é pra você.", "I know. But the food helped. Here, this is for you.", "Lo sé. Pero la comida ayudó. Toma, es para ti."), {"v": 2, "presente": "planta_mesa", "lembranca": "enzo_prova"})],
  agenda=True)
c("enzo_quase", "enzo",
  [("Tirei sete. Passei raspando! Errei a questão em que derrubei ketchup.", "I got a seven. Barely passed! I missed the question I spilled ketchup on.", "Saqué un siete. ¡Pasé raspando! Fallé la pregunta donde derramé kétchup.")],
  [(("Sete é dez com ketchup", "A seven is a ten with ketchup", "Un siete es un diez con kétchup"),
    ("Vou usar essa com a minha mãe.", "I'm using that one on my mom.", "Esa la uso con mi mamá."), {"v": 2}),
   (("Da próxima, guardanapo", "Next time, napkins", "La próxima, servilleta"),
    ("Da próxima eu venho de babador.", "Next time I'll wear a bib.", "La próxima vengo con babero."), {"v": 1})],
  agenda=True)
c("enzo_onibus", "enzo",
  [("Estudei no ponto de ônibus. Tirei seis. Mas agora eu sei o horário de todas as linhas.", "I studied at the bus stop. Got a six. But now I know every line's schedule.", "Estudié en la parada del bus. Saqué un seis. Pero ahora sé el horario de todas las líneas.")],
  [(("Hoje a mesa é sua, o tempo que quiser", "Today the table's yours, as long as you want", "Hoy la mesa es tuya, el tiempo que quieras"),
    ("Obrigado. De verdade.", "Thank you. Really.", "Gracias. De verdad."), {"v": 2, "gentileza": True}),
   (("Conhecimento é conhecimento", "Knowledge is knowledge", "El conocimiento es conocimiento"),
    ("A 305 passa às dez e quinze. De nada.", "The 305 comes at ten fifteen. You're welcome.", "La 305 pasa a las diez y cuarto. De nada."), {})],
  agenda=True)

# --- Bia, cosplay e vídeos ------------------------------------------------------------------------------------------------

c("bia_foto", "bia",
  [("Vou gravar um vídeo aqui! Você prefere que eu mostre a cozinha ou o lanche?", "I'm shooting a video here! Should I show the kitchen or the food?", "¡Voy a grabar un video aquí! ¿Prefieres que muestre la cocina o la comida?")],
  [(("Mostra a cozinha!", "Show the kitchen!", "¡Muestra la cocina!"),
    ("Ao vivo e sem corte! Espero que a pia esteja em dia...", "Live and uncut! I hope the sink is clean...", "¡En vivo y sin cortes! Espero que el fregadero esté al día..."), {"v": 1, "limpeza": True}),
   (("Mostra o lanche!", "Show the food!", "¡Muestra la comida!"),
    ("Close no queijo derretendo. Confia.", "Close-up on the melting cheese. Trust me.", "Primer plano del queso derritiéndose. Confía."), {"v": 1, "boato": "video", "depois": ["bia_fas", 2, 3]}),
   (("Sem câmera hoje, Bia", "No camera today, Bia", "Hoy sin cámara, Bia"),
    ("Ah... tá bom. Guardo pra próxima.", "Oh... okay. I'll save it for next time.", "Ah... bueno. Lo guardo para la próxima."), {"v": -1})],
  se={"v": 1}, padrao=1)
c("bia_fas", "bia",
  [("O vídeo bombou! Agora vão fazer um encontro de cosplay. Pode ser aqui, amanhã? Vai lotar. E vai ter um dragão.", "The video blew up! Now there's going to be a cosplay meetup. Can it be here, tomorrow? It'll be packed. And there'll be a dragon.", "¡El video explotó! Ahora van a hacer un encuentro de cosplay. ¿Puede ser aquí, mañana? Se va a llenar. Y va a haber un dragón.")],
  [(("Bora! O dragão paga inteira?", "Let's do it! Does the dragon pay full price?", "¡Dale! ¿El dragón paga entrada completa?"),
    ("O dragão come por dois. Vai ser LINDO!", "The dragon eats for two. It'll be BEAUTIFUL!", "El dragón come por dos. ¡Va a ser HERMOSO!"), {"v": 3, "boato": "dragao", "lembranca": "bia_dragao"}),
   (("Melhor não, a loja é pequena", "Better not, the place is small", "Mejor no, el local es pequeño"),
    ("Verdade, o dragão não ia passar na porta.", "True, the dragon wouldn't fit through the door.", "Cierto, el dragón no iba a pasar por la puerta."), {})],
  agenda=True)
c("bia_bolo", "bia",
  [("Guarda esse bolo pra mim? É surpresa pro Enzo. Se ele perguntar, é um pneu.", "Can you keep this cake for me? It's a surprise for Enzo. If he asks, it's a tire.", "¿Me guardas este pastel? Es sorpresa para Enzo. Si pregunta, es una llanta.")],
  [(("Que pneu bonito", "What a lovely tire", "Qué llanta tan bonita"),
    ("Né? Confeitado. Amanhã eu volto com ele!", "Right? Frosted. I'll be back with him tomorrow!", "¿Verdad? Con glaseado. ¡Mañana vuelvo con él!"), {"v": 2, "v_de": {"enzo": 1}, "depois": ["enzo_bolo", 1, 2]}),
   (("Eu não sei mentir, Bia", "I can't lie, Bia", "No sé mentir, Bia"),
    ("Então não olha pra ele. Olha pra chapa.", "Then don't look at him. Look at the grill.", "Entonces no lo mires. Mira la plancha."), {"v": 1, "depois": ["enzo_bolo", 1, 2]})],
  se={"v": 3})
c("enzo_bolo", "enzo",
  [("Oi! Pergunta aleatória: por que tem um pneu com cobertura de morango na sua geladeira?", "Hi! Random question: why is there a tire with strawberry frosting in your fridge?", "¡Hola! Pregunta al azar: ¿por qué hay una llanta con cobertura de fresa en tu refrigerador?")],
  [(("É o estepe da moto", "It's the bike's spare", "Es la de repuesto de la moto"),
    ("...Com velinha em cima? Tá bom. Não vi nada.", "...With a candle on top? Okay. I saw nothing.", "...¿Con velita encima? Bueno. No vi nada."), {"v": 2, "v_de": {"bia": 1}, "salao": 20, "lembranca": "bolo_pneu"}),
   (("Surpresa! (entregar logo)", "Surprise! (just hand it over)", "¡Sorpresa! (entregarlo ya)"),
    ("É PRA MIM?! Ninguém nunca me deu um pneu.", "IT'S FOR ME?! No one's ever given me a tire.", "¡¿ES PARA MÍ?! Nunca nadie me regaló una llanta."), {"v": 3, "v_de": {"bia": -1}, "salao": 20, "lembranca": "bolo_pneu"})],
  agenda=True, padrao=1)

# --- Seu Otávio, do mar -----------------------------------------------------------------------------------------------------

c("otavio_quadro", "seu_otavio",
  [("Dinheiro hoje eu não tenho, mas pintei um quadro. É o mar. Ou a sua geladeira, depende da luz. Troca por um lanche?", "No money today, but I painted a picture. It's the sea. Or your fridge, depends on the light. Trade it for a meal?", "Hoy no tengo dinero, pero pinté un cuadro. Es el mar. O tu refrigerador, depende de la luz. ¿Lo cambias por algo de comer?")],
  [(("Negócio fechado", "It's a deal", "Trato hecho"),
    ("Um dia isso vai valer uma fortuna. Não sei que dia.", "Someday it'll be worth a fortune. Not sure which day.", "Un día va a valer una fortuna. No sé qué día."), {"v": 1, "conta": "casa", "presente": "quadro_paisagem", "lembranca": "otavio_mar"}),
   (("Fica com o quadro e paga depois", "Keep the painting, pay later", "Quédate el cuadro y paga después"),
    ("Também serve. Mas ele ia combinar com a parede.", "That works too. But it would've matched the wall.", "También sirve. Pero iba a combinar con la pared."), {"conta": "pendura"}),
   (("Compro o quadro por R$ 20", "I'll buy the painting for R$ 20", "Te compro el cuadro por R$ 20"),
    ("Minha primeira venda! Vou contar pro porto inteiro.", "My first sale! I'll tell the whole harbor.", "¡Mi primera venta! Se lo voy a contar a todo el puerto."), {"v": 3, "din": -20, "presente": "quadro_paisagem", "gentileza": True, "lembranca": "otavio_mar"}, {"precisa": 20})],
  se={"dia": 3, "v": 1, "deve": False}, padrao=1)
c("otavio_cadeira", "seu_otavio",
  [("Sabe por que eu sempre olho pra porta? Marinheiro fica de costas pro perigo uma vez só. Perdi o olho? Não. Perdi foi um guarda-chuva.", "Know why I always watch the door? A sailor turns his back on danger only once. Lost an eye? No. Lost an umbrella.", "¿Sabes por qué siempre miro la puerta? Un marinero le da la espalda al peligro una sola vez. ¿Perdí el ojo? No. Perdí un paraguas.")],
  [(("E o tapa-olho, então?", "What about the eye patch, then?", "¿Y el parche, entonces?"),
    ("Ah, isso? Terçol. Mas não espalha.", "Oh, this? A stye. But don't spread it around.", "Ah, ¿esto? Un orzuelo. Pero no lo cuentes."), {"v": 2, "depois": ["otavio_segredo", 3, 5]}),
   (("Conta a história do guarda-chuva", "Tell me the umbrella story", "Cuéntame lo del paraguas"),
    ("Senta que é longa. Era uma noite de vento sul...", "Sit down, it's a long one. It was a night of south wind...", "Siéntate, que es larga. Era una noche de viento sur..."), {"v": 1, "xp": 15, "salao": 20})],
  se={"v": 4})
c("otavio_segredo", "seu_otavio",
  [("O Cabo Nunes veio me perguntar do meu \"terçol\". Interessante. Só uma pessoa no mundo sabia disso.", "Cabo Nunes came asking about my \"stye\". Interesting. Only one person in the world knew.", "El Cabo Nunes vino a preguntarme por mi \"orzuelo\". Interesante. Solo una persona en el mundo lo sabía.")],
  [(("Fui eu. Desculpa!", "It was me. Sorry!", "Fui yo. ¡Perdón!"),
    ("Honestidade! Gente do mar perdoa. E o Cabo riu tanto que pagou meu café.", "Honesty! Sea folk forgive. And the Cabo laughed so hard he paid for my coffee.", "¡Honestidad! La gente de mar perdona. Y el Cabo se rio tanto que me pagó el café."), {"v": 2}),
   (("Deve ter sido a gaivota", "Must have been the seagull", "Habrá sido la gaviota"),
    ("...Eu SABIA. Nunca confiei nelas.", "...I KNEW it. Never trusted them.", "...LO SABÍA. Nunca confié en ellas."), {"v": 1, "xp": 10})],
  agenda=True, padrao=1)

# --- Cabo Nunes, em patrulha no balcão -----------------------------------------------------------------------------------------

c("cabo_silencio", "cabo_nunes",
  [("Recebemos uma denúncia: \"cheiro bom demais na rua, ninguém consegue trabalhar\". A casa confirma a autoria?", "We got a complaint: \"smells too good on the street, nobody can work\". Does the house confess?", "Recibimos una denuncia: \"huele demasiado bien en la calle, nadie puede trabajar\". ¿La casa confirma la autoría?")],
  [(("Confesso. Fui eu e a chapa", "I confess. It was me and the grill", "Confieso. Fuimos la plancha y yo"),
    ("Vou ter que apreender um lanche como prova.", "I'll have to seize a sandwich as evidence.", "Voy a tener que incautar un sándwich como prueba."), {"v": 2, "rep": 0.05}),
   (("Só falo na presença do meu ketchup", "I'll only talk with my ketchup present", "Solo hablo en presencia de mi kétchup"),
    ("Direito dele. Do ketchup, digo.", "That's his right. The ketchup's, I mean.", "Está en su derecho. El kétchup, digo."), {"v": 2}),
   (("Foi o Bigode", "It was Bigode", "Fue el Bigode"),
    ("Impossível. A denúncia falava em cheiro BOM.", "Impossible. The complaint said it smelled GOOD.", "Imposible. La denuncia hablaba de BUEN olor."), {"v": 1, "honra": -1})],
  se={"v": 1}, padrao=1)
c("cabo_fiscal", "cabo_nunes",
  [("Não vi nada, não ouvi nada. Mas se EU fosse a vigilância, eu vinha amanhã. Fica a dica.", "I saw nothing, I heard nothing. But if I were the health inspector, I'd come tomorrow. Just a tip.", "No vi nada, no oí nada. Pero si YO fuera la inspección, vendría mañana. Ahí queda.")],
  [(("Valeu, Cabo!", "Thanks, Cabo!", "¡Gracias, Cabo!"),
    ("Valeu por quê? Eu não disse nada.", "Thanks for what? I didn't say anything.", "¿Gracias por qué? Yo no dije nada."), {"v": 1, "fiscal_amanha": True}),
   (("Aqui tá sempre limpo", "It's always clean here", "Aquí siempre está limpio"),
    ("Gosto de gente confiante. Meu relatório também.", "I like confident people. So does my report.", "Me gusta la gente segura. A mi informe también."), {"v": 1, "fiscal_amanha": True})],
  se={"v": 4, "dia": 4}, repete=7)

# --- O rival, de visita: pão emprestado -------------------------------------------------------------------------------------------

c("bigode_pao", "seu_bigode",
  [("Hipoteticamente... se a MAIOR lanchonete da cidade ficasse sem pão no dia da promoção, você teria uns pães hipotéticos?", "Hypothetically... if the BIGGEST diner in town ran out of bread on sale day, would you have some hypothetical buns?", "Hipotéticamente... si la cafetería MÁS GRANDE de la ciudad se quedara sin pan el día de la promoción, ¿tendrías unos panes hipotéticos?")],
  [(("Emprestar uma caixa de pão", "Lend him a box of buns", "Prestarle una caja de pan"),
    ("Não conta pra ninguém. Principalmente pra mim.", "Don't tell anyone. Especially me.", "No se lo cuentes a nadie. Sobre todo a mí."), {"honra": 2, "estoque": {"pao": -1}, "gentileza": True, "depois": ["bigode_devolve", 2, 4]}, {"precisa_estoque": {"pao": 1}}),
   (("Vender pelo dobro", "Sell it at double price", "Venderla al doble"),
    ("Extorsão! ...Embrulha.", "Extortion! ...Wrap it up.", "¡Extorsión! ...Envuélvelo."), {"honra": -1, "estoque": {"pao": -1}, "din": 40, "boato": "vinganca"}, {"precisa_estoque": {"pao": 1}}),
   (("Ih, aqui também acabou", "Oh, we ran out too", "Uy, aquí también se acabó"),
    ("Sei. E aquilo ali na prateleira é decoração?", "Right. And that on the shelf is decoration?", "Claro. ¿Y eso de la estantería es decoración?"), {"honra": -1})],
  agenda=True, sem_pedido=True, padrao=2, repete=5)
c("bigode_devolve", "seu_bigode",
  [("Vim devolver o pão. Trouxe duas caixas, porque eu não fico devendo pra concorrente.", "I'm returning the bread. I brought two boxes, because I don't owe the competition.", "Vengo a devolver el pan. Traje dos cajas, porque no le debo nada a la competencia.")],
  [(("Valeu, Bigode", "Thanks, Bigode", "Gracias, Bigode"),
    ("SEU Bigode. E isso não muda nada entre nós.", "MISTER Bigode. And this changes nothing between us.", "DON Bigode. Y esto no cambia nada entre nosotros."), {"honra": 1, "estoque": {"pao": 2}, "tregua": 3, "lembranca": "bigode_pao"}),
   (("No fundo você é gente boa", "Deep down you're a good guy", "En el fondo eres buena gente"),
    ("Retire isso. Tem gente ouvindo.", "Take that back. People can hear you.", "Retira eso. Hay gente escuchando."), {"honra": 1, "estoque": {"pao": 2}, "tregua": 3, "lembranca": "bigode_pao"})],
  agenda=True, sem_pedido=True, repete=5)

# --- O que a rua repete ----------------------------------------------------------------------------------------------------------------

boato("cheiro", 0.06, 0.0, 1, ("Tem gente mudando de calçada só pra passar na frente da sua chapa.", "People are switching sidewalks just to walk past your grill.", "Hay gente que cambia de acera solo para pasar frente a tu plancha."))
boato("bigode_cabelo", 0.12, 0.0, 2, ("A rua ri: o cabelo era do bigode do Bigode.", "The street is laughing: the hair came from Bigode's mustache.", "La calle se ríe: el pelo era del bigote del Bigode."))
boato("critico_lagrima", 0.12, 0.0, 3, ("Dizem que o crítico deixou cair uma lágrima no lanche.", "They say the critic shed a tear over the food.", "Dicen que al crítico se le cayó una lágrima en la comida."))
boato("critico_prantos", 0.2, -0.1, 2, ("Dizem que o crítico saiu daqui carregado, aos prantos.", "They say the critic had to be carried out, sobbing.", "Dicen que al crítico se lo llevaron en brazos, llorando."))
boato("molho", 0.1, 0.0, 2, ("Um entrevistador anda recomendando o molho da casa.", "A job interviewer is recommending the house sauce.", "Un entrevistador anda recomendando la salsa de la casa."))
boato("erro_cardapio", 0.1, 0.0, 2, ("Tem gente vindo só pra procurar o erro do cardápio.", "People are coming just to find the typo on the menu.", "Hay gente que viene solo a buscar la falta de la carta."))
boato("nota_dez", 0.15, 0.0, 3, ("Dizem que quem estuda nessa lanchonete tira dez.", "They say whoever studies at this diner gets top marks.", "Dicen que quien estudia en esta cafetería saca un diez."))
boato("video", 0.12, 0.0, 2, ("Um vídeo do seu lanche tá rodando por aí.", "A video of your food is going around.", "Un video de tu comida anda circulando."))
boato("dragao", 0.2, 0.0, 1, ("Encontro de cosplay aqui hoje! Tem gente fantasiada, um dragão e muita fome.", "Cosplay meetup here today! Costumes, a dragon and lots of hunger.", "¡Encuentro de cosplay aquí hoy! Disfraces, un dragón y mucha hambre."))
boato("vinganca", -0.08, -0.05, 1, ("O Seu Bigode anda dizendo que o seu pão é dele. De novo.", "Seu Bigode is telling people your bread is his. Again.", "Don Bigode anda diciendo que tu pan es suyo. Otra vez."))
boato("limpeza_boa", 0.12, 0.05, 2, ("Dizem que dá pra comer no chão da sua loja. Ninguém recomenda, mas dá.", "They say you could eat off your floor. Nobody recommends it, but you could.", "Dicen que se puede comer en el piso de tu local. Nadie lo recomienda, pero se puede."))
boato("limpeza_ruim", -0.1, 0.0, 1, ("Dizem que o seu chão tem mais molho que o lanche.", "They say your floor has more sauce than the food.", "Dicen que tu piso tiene más salsa que la comida."))
boato("indicacao", 0.1, 0.0, 2, ("{nome} anda falando bem daqui pra todo mundo.", "{nome} is praising this place to everyone.", "{nome} anda hablando bien de aquí a todo el mundo."))
boato("turma", 0.05, 0.0, 1, ("Uma turma gostou tanto que chamou mais gente.", "A group liked it so much they invited more people.", "A un grupo le gustó tanto que invitó a más gente."))

# --- O que cada um diz ao chegar, pelo que aconteceu ------------------------------------------------------------------------------------

for quem, trio in {
    "bruno": ("Voltei porque hoje eu acordei otimista. Não estraga.", "I came back because I woke up optimistic. Don't ruin it.", "Volví porque hoy amanecí optimista. No lo arruines."),
    "gabi": ("Da última vez eu saí com decepção. Hoje eu vim te dar uma chance.", "Last time I left disappointed. Today I'm giving you a chance.", "La última vez salí con decepción. Hoy vengo a darte una oportunidad."),
    "bia": ("Eu ia postar sobre a última vez... mas preferi vir conversar.", "I was going to post about last time... but I'd rather come talk.", "Iba a publicar sobre la última vez... pero preferí venir a hablar."),
    "enzo": ("Da última vez foi um 4 de 10. Todo mundo merece recuperação.", "Last time was a 4 out of 10. Everyone deserves a makeup exam.", "La última vez fue un 4 de 10. Todos merecen recuperación."),
    "cabo_nunes": ("Relatório da última visita: ocorrência grave no lanche. Arquivei.", "Last visit's report: serious incident in the food. I filed it away.", "Informe de la última visita: incidente grave en la comida. Lo archivé."),
    "seu_otavio": ("Já comi pior. Em alto-mar. No escuro.", "I've had worse. On the high seas. In the dark.", "He comido peor. En alta mar. A oscuras.")}.items():
    oi(quem, {"nota_max": 2.5}, trio)
for quem, trio in {
    "bruno": ("Sumi, né? O relógio parou e eu achei que tava adiantado.", "Been a while, huh? My watch stopped and I thought I was early.", "Desaparecí, ¿no? Se paró el reloj y creí que iba adelantado."),
    "gabi": ("Tentei outro lugar esses dias. Não vou comentar.", "I tried another place these days. No comment.", "Probé otro lugar estos días. Sin comentarios."),
    "bia": ("Faz dias que eu não venho! Minha câmera tava com saudade.", "I haven't been here in days! My camera missed you.", "¡Hace días que no vengo! Mi cámara te extrañaba."),
    "enzo": ("Semana de prova. Sobrevivi. Acho.", "Exam week. I survived. I think.", "Semana de exámenes. Sobreviví. Creo."),
    "cabo_nunes": ("Tava de plantão no outro bairro. Lá o café é uma ocorrência.", "I was on duty across town. The coffee there is an incident.", "Estaba de guardia en otro barrio. Allá el café es un incidente."),
    "seu_otavio": ("Naveguei uns dias. Quer dizer, fiquei no sofá. Mas olhando pro mar.", "I sailed for a few days. I mean, I stayed on the couch. But facing the sea.", "Navegué unos días. Bueno, estuve en el sofá. Pero mirando al mar.")}.items():
    oi(quem, {"sumiu": 4}, trio)
oi("seu_otavio", {"evento": "chuva"}, ("Chuvinha boba. Em 78 chovia de baixo pra cima.", "Silly little rain. In '78 it rained upwards.", "Lluviecita tonta. En el 78 llovía de abajo hacia arriba."))
oi("bia", {"evento": "chuva"}, ("Meu cabelo e a chuva não combinam. Salva meu dia!", "My hair and rain don't mix. Save my day!", "Mi pelo y la lluvia no combinan. ¡Sálvame el día!"))
oi("vizinho", {"jogada": "promocao"}, ("O Bigode tá na promoção. Eu vim aqui. Anota isso.", "Bigode has a sale on. I came here. Write that down.", "El Bigode está de promoción. Yo vine aquí. Anota eso."))
oi("cabo_nunes", {"jogada": "boato"}, ("Ouvi um boato aí. Investiguei. Improcedente.", "Heard a rumor. Investigated. Unfounded.", "Oí un rumor. Lo investigué. Sin fundamento."))
oi("gabi", {"jogada": "boato"}, ("Disseram que tem cabelo no lanche. Eu disse: cadê a prova?", "They said there's hair in the food. I said: where's the proof?", "Dijeron que hay un pelo en la comida. Yo dije: ¿y la prueba?"))
oi("vizinho", {"jogada": "fechado"}, ("O Bigode fechou hoje. Que pena. Que pena mesmo. Haha.", "Bigode is closed today. What a shame. Such a shame. Haha.", "El Bigode cerró hoy. Qué pena. Qué pena de verdad. Jaja."))
oi("vizinho", {"critico_bom": 3}, ("Olha só, lanchonete famosa! Ainda atende gente comum?", "Look at that, a famous diner! Do you still serve regular people?", "¡Mira, cafetería famosa! ¿Todavía atiendes a gente común?"))
oi("vizinho", {"preco_min": 1.25}, ("Tá carinho isso aqui, hein? Meu bolso até suspirou.", "Pretty pricey here, huh? My wallet just sighed.", "Está carito esto, ¿eh? Mi bolsillo hasta suspiró."))
oi("vizinho", {"preco_max": 0.85}, ("Com esse preço eu trago a família toda!", "At this price I'll bring the whole family!", "¡Con este precio traigo a toda la familia!"))
for quem, trio in {
    "bruno": ("Cheguei cedo! Tá, no horário. Tá, dez minutos atrasado.", "I'm early! Okay, on time. Okay, ten minutes late.", "¡Llegué temprano! Bueno, a tiempo. Bueno, diez minutos tarde."),
    "gabi": ("Não conta pra ninguém, mas aqui é o meu lugar favorito.", "Don't tell anyone, but this is my favorite place.", "No se lo digas a nadie, pero este es mi lugar favorito."),
    "enzo": ("Meus amigos perguntam onde eu estudo. Eu digo o nome da lanchonete.", "My friends ask where I study. I give them the diner's name.", "Mis amigos preguntan dónde estudio. Les digo el nombre de la cafetería."),
    "bia": ("Se eu fizer um cosplay de você, você deixa?", "If I cosplayed as you, would you let me?", "Si hago un cosplay de ti, ¿me dejas?"),
    "cabo_nunes": ("Se perguntarem, tô em patrulha. No balcão.", "If anyone asks, I'm on patrol. At the counter.", "Si preguntan, estoy patrullando. En el mostrador."),
    "seu_otavio": ("Todo marinheiro tem um porto. O meu tem chapa quente.", "Every sailor has a harbor. Mine has a hot grill.", "Todo marinero tiene un puerto. El mío tiene plancha caliente.")}.items():
    oi(quem, {"v": 7}, trio)
for quem, de, trio in [
    ("enzo", "bia", ("A Bia me contou o que você fez por ela. Legal da sua parte.", "Bia told me what you did for her. That was nice.", "Bia me contó lo que hiciste por ella. Muy amable.")),
    ("bia", "enzo", ("O Enzo falou de você ontem. Falou bem! Juro.", "Enzo talked about you yesterday. Good things! I swear.", "Enzo habló de ti ayer. ¡Habló bien! Lo juro.")),
    ("seu_otavio", "cabo_nunes", ("O Cabo não elogia ninguém. Ontem ele elogiou você.", "The Cabo never praises anyone. Yesterday he praised you.", "El Cabo no elogia a nadie. Ayer te elogió a ti.")),
    ("cabo_nunes", "seu_otavio", ("O Otávio disse que aqui se faz amizade. Anotei no relatório.", "Otávio said people make friends here. I put it in the report.", "Otávio dijo que aquí se hacen amistades. Lo anoté en el informe.")),
    ("gabi", "bruno", ("Você ajudou o Bruno. Ele chegou no horário uma vez. Muito bem.", "You helped Bruno. He was on time once. Well done.", "Ayudaste a Bruno. Llegó a tiempo una vez. Muy bien.")),
    ("bruno", "gabi", ("A Gabi SORRIU falando daqui. Eu tenho testemunha.", "Gabi SMILED talking about this place. I have a witness.", "Gabi SONRIÓ hablando de aquí. Tengo un testigo."))]:
    oi(quem, {"ajudou": [de, 6]}, trio)
for eixo, trio in {
    "coracao": ("Na rua dizem que aqui ninguém sai com fome. Confirmo.", "On the street they say nobody leaves here hungry. Confirmed.", "En la calle dicen que aquí nadie sale con hambre. Lo confirmo."),
    "rapida": ("Disseram que aqui sai voando. Vim cronometrar.", "They said it's lightning fast here. I came to time it.", "Dijeron que aquí sale volando. Vine a cronometrar."),
    "caprichada": ("Falaram tanto do capricho que eu vim de roupa boa.", "They talked so much about the care you take that I dressed up.", "Hablaron tanto del esmero que vine con ropa buena.")}.items():
    oi("fregues", {"fama": eixo}, trio)

# --- Presentes, lembranças, cafezinho, turma, lousa e avisos ------------------------------------------------------------------------------

PRESENTES = {
    "bia": ("planta_flor", ("Trouxe uma florzinha pro balcão. Pra você lembrar de mim quando a fama chegar.", "I brought a little flower for the counter. So you remember me when I'm famous.", "Traje una florcita para el mostrador. Para que me recuerdes cuando llegue la fama.")),
    "enzo": ("planta_mesa", ("É uma plantinha. Ela também gosta de silêncio e café. Cuida bem.", "It's a little plant. It also likes silence and coffee. Take care of it.", "Es una plantita. También le gustan el silencio y el café. Cuídala.")),
    "bruno": ("quadro_fritas", ("Presente! Comprei correndo, mas é de coração.", "A gift! I bought it in a rush, but it's from the heart.", "¡Un regalo! Lo compré corriendo, pero es de corazón.")),
    "gabi": ("quadro_refri", ("Escolhi o único quadro da loja que estava alinhado. É seu.", "I picked the only straight picture in the store. It's yours.", "Elegí el único cuadro de la tienda que estaba derecho. Es tuyo.")),
    "cabo_nunes": ("quadro_hamburguer", ("Apreendido em operação. Motivo: bonito demais pra ficar na delegacia.", "Seized in an operation. Reason: too pretty for the station.", "Incautado en un operativo. Motivo: demasiado bonito para la comisaría.")),
    "seu_otavio": ("planta_vaso", ("Veio de uma ilha que não está no mapa. Ou da feira. Um dos dois.", "It came from an island that's not on the map. Or the market. One of the two.", "Vino de una isla que no está en el mapa. O del mercado. Una de las dos.")),
    "fregues": ("planta_mesa", ("Trouxe um presente pra loja. Já que eu moro aqui, né?", "I brought a gift for the place. Since I live here, right?", "Traje un regalo para el local. Ya que vivo aquí, ¿no?"))}
for k, (_, trio) in PRESENTES.items():
    txt(f"cv_presente_{k}", trio)

for k, trio in {
    "bruno_avental": ("O avental que o Bruno usou na entrevista. Tem molho até hoje.", "The apron Bruno wore to the interview. Still has sauce on it.", "El delantal que Bruno usó en la entrevista. Todavía tiene salsa."),
    "bruno_cracha": ("O primeiro crachá do Bruno. Na foto, ele tá correndo.", "Bruno's first badge. In the photo, he's running.", "La primera credencial de Bruno. En la foto sale corriendo."),
    "gabi_regua": ("A régua da Gabi. Ela disse que vem buscar. Não vem.", "Gabi's ruler. She said she'd come get it. She won't.", "La regla de Gabi. Dijo que venía a buscarla. No viene."),
    "enzo_prova": ("A prova nota dez do Enzo, com uma mancha de café.", "Enzo's perfect exam, with a coffee stain.", "El examen de diez de Enzo, con una mancha de café."),
    "bia_dragao": ("Foto do encontro de cosplay. O dragão piscou.", "Photo from the cosplay meetup. The dragon blinked.", "Foto del encuentro de cosplay. El dragón parpadeó."),
    "otavio_mar": ("O mar do Seu Otávio. Ou a geladeira. Depende da luz.", "Seu Otávio's sea. Or the fridge. Depends on the light.", "El mar de Don Otávio. O el refrigerador. Depende de la luz."),
    "bolo_pneu": ("Uma velinha do pneu de morango.", "A candle from the strawberry tire.", "Una velita de la llanta de fresa."),
    "bigode_pao": ("Guardanapo do Bigode, escrito: \"não fico devendo\".", "A napkin from Bigode that says: \"I don't owe anyone\".", "Una servilleta del Bigode que dice: \"no quedo debiendo\".")}.items():
    txt(f"cv_lembranca_{k}", trio)

for i, trio in enumerate([
    ("Por conta da casa? Agora não tem jeito, eu gosto daqui.", "On the house? That settles it, I like it here.", "¿Invita la casa? Ya no hay remedio, me gusta este lugar."),
    ("Olha o tratamento! Vou contar pra todo mundo.", "What service! I'm telling everyone.", "¡Mira qué trato! Se lo cuento a todo el mundo."),
    ("Cafezinho sem pedir? Isso é amor ou é o preço subindo?", "Coffee without asking? Is this love or are prices going up?", "¿Cafecito sin pedir? ¿Es amor o está subiendo el precio?"),
    ("Opa! Agora eu espero até o ano que vem.", "Whoa! Now I can wait until next year.", "¡Epa! Ahora espero hasta el año que viene."),
    ("Hum... passado na hora. Cê me ganhou.", "Mmm... freshly brewed. You won me over.", "Mmm... recién hecho. Me ganaste.")]):
    txt(f"cv_cafezinho_{i + 1}", trio)

TURMAS = [("Turma da obra", "The construction crew", "La cuadrilla de la obra"), ("Pessoal da firma", "The office gang", "La gente de la oficina"),
          ("Time da pelada", "The pickup soccer team", "El equipo de la pichanga"), ("Ensaio do coral", "The choir rehearsal", "El ensayo del coro"),
          ("Clube do dominó", "The domino club", "El club del dominó"), ("Turma da escola", "The school group", "El grupo de la escuela"),
          ("Comissão da festa junina", "The June festival committee", "La comisión de la fiesta de junio"), ("Família da rua de trás", "The family from the next street", "La familia de la calle de atrás")]
for i, trio in enumerate(TURMAS):
    txt(f"cv_turma_nome_{i + 1}", trio)
for i, trio in enumerate([
    ("Todo mundo com prato na mesa? Isso é um milagre. Brinde!", "Everyone has a plate? It's a miracle. Cheers!", "¿Todos con plato en la mesa? Es un milagro. ¡Brindis!"),
    ("Chegou tudo junto! Ninguém precisou roubar batata de ninguém.", "It all came together! Nobody had to steal anyone's fries.", "¡Llegó todo junto! Nadie tuvo que robarle papas a nadie."),
    ("Um brinde à cozinha! E a quem vai pagar, que não sou eu.", "A toast to the kitchen! And to whoever's paying, which isn't me.", "¡Un brindis por la cocina! Y por quien paga, que no soy yo.")]):
    txt(f"cv_turma_brinde_{i + 1}", trio)
for i, trio in enumerate([
    ("O primeiro já terminou e agora tá olhando pro meu.", "The first one's done and now they're staring at mine.", "El primero ya terminó y ahora mira el mío."),
    ("A gente veio junto, mas comeu em capítulos.", "We came together, but we ate in chapters.", "Vinimos juntos, pero comimos por capítulos."),
    ("Tudo bem, eu dividi o dele.", "It's fine, I shared theirs.", "No pasa nada, compartí el suyo.")]):
    txt(f"cv_turma_separado_{i + 1}", trio)

for i, trio in enumerate([
    ("Gostoso. Mas esse preço vem com o prato junto?", "Tasty. But does that price include the plate?", "Rico. Pero ¿ese precio incluye el plato?"),
    ("Tá salgado. E não é a batata.", "That's steep. And I don't mean the fries.", "Está salado. Y no hablo de las papas."),
    ("Bom, viu? Agora é voltar a pé pra economizar.", "Good stuff. Now I'll walk home to save money.", "Bueno, ¿eh? Ahora vuelvo a pie para ahorrar."),
    ("Meu bolso mandou lembranças. De longe.", "My wallet says hi. From far away.", "Mi bolsillo manda saludos. Desde lejos.")]):
    txt(f"cv_caro_{i + 1}", trio)

for i, trio in enumerate([
    ("Chefia, uma palavrinha?", "Boss, got a second?", "Jefatura, ¿una palabrita?"),
    ("Ô, chefia... chega mais.", "Hey, boss... come here.", "Oye, jefatura... acércate."),
    ("Tem um minutinho?", "Got a minute?", "¿Tienes un minutito?"),
    ("Rapidinho, chefia: um assunto.", "Real quick, boss: something.", "Rapidito, jefatura: un asunto.")]):
    txt(f"cv_chamado_{i + 1}", trio)
for i, trio in enumerate([
    ("Hmm... deixa eu pensar...", "Hmm... let me think...", "Mmm... déjame pensar..."),
    ("Oi! Posso fazer uma pergunta?", "Hi! Can I ask something?", "¡Hola! ¿Puedo preguntar algo?"),
    ("Ó, antes de pedir...", "So, before I order...", "Oye, antes de pedir...")]):
    txt(f"cv_chamado_comum_{i + 1}", trio)

CARTAS = {
    "prato": (("Prato do dia: {receita}", "Dish of the day: {receita}", "Plato del día: {receita}"),
              ("Muita gente vai pedir, e a gorjeta dele é 50% maior.", "Lots of people will order it, and its tip is 50% bigger.", "Mucha gente lo va a pedir, y su propina es 50% mayor."),
              ("Se faltar ingrediente, vai faltar pra todo mundo.", "If an ingredient runs out, it runs out for everyone.", "Si falta un ingrediente, va a faltar para todos.")),
    "rush": (("Almoço pra firma", "Office lunch", "Almuerzo de oficina"),
             ("Gorjeta 20% maior na correria.", "Tips are 20% bigger during the rush.", "Propina 20% mayor en la hora pico."),
             ("No meio do dia chega gente em dobro.", "Twice as many people show up at midday.", "A mitad del día llega el doble de gente.")),
    "papo": (("Dia de prosa", "Chatty day", "Día de charla"),
             ("Os conhecidos aparecem mais, com mais assunto, e a amizade vale em dobro.", "Regulars show up more, with more to say, and friendship counts double.", "Los conocidos aparecen más, con más tema, y la amistad vale doble."),
             ("Vem menos gente.", "Fewer people come.", "Viene menos gente.")),
    "amigo": (("Preço de amigo", "Friend price", "Precio de amigo"),
              ("A loja enche, e o povo leva mais fritas e bebida.", "The place fills up, and people order more fries and drinks.", "El local se llena, y la gente lleva más papas y bebida."),
              ("Tudo sai 10% mais barato.", "Everything is 10% cheaper.", "Todo sale 10% más barato.")),
    "capricho": (("Só no capricho", "Top quality only", "Solo con esmero"),
                 ("Gorjeta 15% maior em prato com nota 4,5 pra cima.", "Tips 15% bigger on dishes rated 4.5 and up.", "Propina 15% mayor en platos con nota 4,5 o más."),
                 ("Vem mais gente exigente.", "More picky people show up.", "Viene más gente exigente.")),
    "normal": (("Dia comum", "Regular day", "Día común"),
               ("Sem surpresa da nossa parte.", "No surprises from our side.", "Sin sorpresas de nuestra parte."),
               ("Também não tem brilho extra.", "No extra sparkle either.", "Tampoco hay brillo extra."))}
for k, trios in CARTAS.items():
    for sufixo, trio in zip(("titulo", "bom", "ruim"), trios):
        txt(f"cv_carta_{k}_{sufixo}", trio)

for k, trio in {
    "cv_alguem": ("Cliente", "Customer", "Cliente"),
    "cv_todo_mundo": ("todo mundo", "everyone", "todo el mundo"),
    "cv_nome_rival": ("Seu Bigode", "Seu Bigode", "Don Bigode"),
    "cv_acao_conversar": ("Conversar com {nome}", "Talk to {nome}", "Hablar con {nome}"),
    "cv_acao_ouvir": ("Ouvir o cliente", "Hear them out", "Escuchar al cliente"),
    "cv_acao_cafezinho": ("Oferecer um cafezinho", "Offer a coffee", "Ofrecer un cafecito"),
    "cv_acao_turma": ("Anotar o pedido da turma ({n})", "Take the group's order ({n})", "Anotar el pedido del grupo ({n})"),
    "cv_acao_satisfacao": ("Falar com o cliente {n}", "Talk to customer {n}", "Hablar con el cliente {n}"),
    "cv_sem_dono": ("Você não foi, a equipe respondeu {nome}: \"{opcao}\"", "You didn't show up, so the team told {nome}: \"{opcao}\"", "No fuiste, el equipo le respondió a {nome}: \"{opcao}\""),
    "cv_boa_pedida": ("Boa! Confio em você.", "Great! I trust you.", "¡Bien! Confío en ti."),
    "cv_cade_o_cafe": ("Ué... e o meu cafezinho? Tô brincando. Mais ou menos.", "Wait... where's my coffee? Just kidding. Sort of.", "Eh... ¿y mi cafecito? Es broma. Más o menos."),
    "cv_cortesia": ("Vim cobrar aquele lanche que você prometeu, hein!", "I'm here for that meal you promised!", "¡Vengo por esa comida que prometiste!"),
    "cv_indicado": ("{nome} falou tão bem daqui que eu vim ver.", "{nome} spoke so highly of this place that I came to see.", "{nome} habló tan bien de aquí que vine a ver."),
    "cv_falta_dinheiro": ("precisa de R$ {valor}", "needs R$ {valor}", "necesitas R$ {valor}"),
    "cv_falta_estoque": ("falta {ing} no estoque", "no {ing} in stock", "falta {ing} en el stock"),
    "cv_nota_casa": ("você não cobra", "you don't charge", "no le cobras"),
    "cv_nota_pendura": ("vai pro caderninho", "goes in the notebook", "va a la libreta"),
    "cv_ef_gostou": ("{nome} gostou", "{nome} liked that", "A {nome} le gustó"),
    "cv_ef_sentiu": ("{nome} sentiu", "{nome} felt that", "A {nome} le dolió"),
    "cv_ef_lembra": ("{nome} vai lembrar disso", "{nome} will remember that", "{nome} se va a acordar de esto"),
    "cv_ef_salao": ("O salão ficou mais calmo", "The room calmed down", "El salón se calmó"),
    "cv_ef_estoque": ("{n} {ing} no estoque", "{n} {ing} in stock", "{n} {ing} en el stock"),
    "cv_ef_presente": ("Chegou uma caixa na calçada", "A box arrived on the sidewalk", "Llegó una caja a la acera"),
    "cv_ef_lembranca": ("Virou lembrança no caderninho", "It's now a memory in the notebook", "Quedó de recuerdo en la libreta"),
    "cv_ef_boato": ("Isso vai rodar o bairro", "This will spread around the neighborhood", "Esto va a dar la vuelta al barrio"),
    "cv_ef_limpeza_boa": ("Chão brilhando: a rua vai saber", "Spotless floor: the street will know", "Piso brillante: la calle lo va a saber"),
    "cv_ef_limpeza_ruim": ("Tinha sujeira: a rua também vai saber", "It was dirty: the street will know too", "Había suciedad: la calle también lo va a saber"),
    "cv_ef_tregua": ("Seu Bigode dá uma trégua de {n} dias", "Seu Bigode calls a {n}-day truce", "Don Bigode da una tregua de {n} días"),
    "cv_ef_fiscal": ("Amanhã deve vir a fiscalização", "The inspector should come tomorrow", "Mañana debería venir la inspección"),
    "cv_satisfacao_f1": ("E o meu pedido, chefia ({pedido})? Já fiz amizade com a mesa.", "What about my order, boss ({pedido})? I've befriended the table.", "¿Y mi pedido, jefatura ({pedido})? Ya me hice amigo de la mesa."),
    "cv_satisfacao_f2": ("Meu pedido foi pescar? Era {pedido}.", "Did my order go fishing? It was {pedido}.", "¿Mi pedido se fue a pescar? Era {pedido}."),
    "cv_satisfacao_f3": ("Oi! Só pra saber: meu pedido ({pedido}) tá vindo a pé?", "Hi! Just checking: is my order ({pedido}) coming on foot?", "¡Hola! Solo para saber: ¿mi pedido ({pedido}) viene a pie?"),
    "cv_satisfacao_1": ("Já tá saindo, prometo!", "Almost ready, I promise!", "¡Ya sale, te lo prometo!"),
    "cv_satisfacao_1r": ("Tá bom. Eu espero mais um pouquinho.", "Okay. I'll wait a little longer.", "Bueno. Espero un poquito más."),
    "cv_satisfacao_2": ("Hoje não vai dar, desculpa", "It's not happening today, sorry", "Hoy no va a poder ser, perdón"),
    "cv_satisfacao_2r": ("Poxa... Valeu por avisar. Fica pra próxima.", "Aw... Thanks for telling me. Next time, then.", "Vaya... Gracias por avisar. Será la próxima."),
    "cv_satisfacao_3": ("Volta amanhã, por minha conta", "Come back tomorrow, on me", "Vuelve mañana, invito yo"),
    "cv_satisfacao_3r": ("Aí sim! Amanhã eu venho com o dobro da fome.", "Now we're talking! Tomorrow I'll come twice as hungry.", "¡Eso sí! Mañana vengo con el doble de hambre."),
    "cv_fato_conversa": ("Puxou assunto: \"{t}\"", "Struck up a chat: \"{t}\"", "Sacó tema: \"{t}\""),
    "cv_fato_mimado": ("Três cafezinhos seguidos: já virou costume.", "Three coffees in a row: it's a habit now.", "Tres cafecitos seguidos: ya es costumbre."),
    "cv_fato_presente": ("Trouxe um presente pra loja.", "Brought a gift for the place.", "Trajo un regalo para el local."),
    "cv_lembrancas": ("Lembranças da casa", "House keepsakes", "Recuerdos de la casa"),
    "cv_turma_fala": ("{nome}, mesa pra {n}! {pedidos} e {ultimo}.", "{nome}, table for {n}! {pedidos} and {ultimo}.", "{nome}, ¡mesa para {n}! {pedidos} y {ultimo}."),
    "cv_turma_chegou": ("{nome} chegou! Serve todo mundo junto que tem brinde.", "{nome} is here! Serve everyone together and there's a toast.", "¡Llegó {nome}! Sirve a todos juntos y hay brindis."),
    "cv_turma_brinde": ("Brinde! {nome} comeu junto: + R$ {valor} de gorjeta.", "Cheers! {nome} ate together: + R$ {valor} in tips.", "¡Brindis! {nome} comió junto: + R$ {valor} de propina."),
    "cv_lousa_titulo": ("Amanhã, dia {dia}", "Tomorrow, day {dia}", "Mañana, día {dia}"),
    "cv_lousa_vem_ai": ("O que vem por aí", "What's coming", "Lo que se viene"),
    "cv_lousa_escolha": ("Que dia vai ser?", "What kind of day will it be?", "¿Qué día va a ser?"),
    "cv_lousa_abrir": ("Escrever na lousa", "Write it on the board", "Escribir en la pizarra"),
    "cv_lousa_hoje": ("Na lousa de hoje: {titulo}. {bom}", "On today's board: {titulo}. {bom}", "En la pizarra de hoy: {titulo}. {bom}"),
    "cv_previsao_sol": ("Tempo bom, movimento normal.", "Nice weather, normal traffic.", "Buen tiempo, movimiento normal."),
    "cv_previsao_chuva": ("Vai chover: menos gente no balcão, mais delivery.", "It's going to rain: fewer walk-ins, more delivery.", "Va a llover: menos gente en el mostrador, más delivery."),
    "cv_previsao_critico": ("Dizem que um crítico anda pelo bairro. Pode ser amanhã.", "They say a critic is in the neighborhood. Could be tomorrow.", "Dicen que un crítico anda por el barrio. Puede ser mañana."),
    "cv_previsao_fiscal": ("O Cabo Nunes avisou: amanhã passa a fiscalização.", "Cabo Nunes gave a heads-up: the inspector comes tomorrow.", "El Cabo Nunes avisó: mañana pasa la inspección."),
    "cv_previsao_rival": ("Tem mudança chegando do outro lado da rua. Um bigodão tá medindo o ponto.", "Someone's moving in across the street. A big mustache is measuring the place.", "Hay mudanza enfrente. Un bigotón está midiendo el local."),
    "cv_previsao_conta": ("{nome} ficou de acertar R$ {valor}.", "{nome} promised to pay R$ {valor}.", "{nome} quedó en pagar R$ {valor}."),
    "cv_previsao_visita": ("{nome} ficou de voltar.", "{nome} said they'd be back.", "{nome} quedó en volver."),
    "cv_previsao_assunto": ("{nome} quer falar com você.", "{nome} wants to talk to you.", "{nome} quiere hablar contigo."),
    "cv_preco_justo": ("Sua reputação sustenta até {pct}%", "Your reputation supports up to {pct}%", "Tu reputación sostiene hasta {pct}%"),
    "cv_preco_caro": ("Acima dos {pct}% que a sua reputação sustenta: cai nota e gorjeta", "Above the {pct}% your reputation supports: ratings and tips drop", "Por encima del {pct}% que sostiene tu reputación: bajan nota y propina"),
    "cv_por_que": ("Por que a reputação mexeu", "Why your reputation moved", "Por qué cambió tu reputación"),
    "cv_mot_otimo": ("Saíram encantados: {n}", "Left delighted: {n}", "Salieron encantados: {n}"),
    "cv_mot_trocado": ("Pedido errado: {n}", "Wrong order: {n}", "Pedido equivocado: {n}"),
    "cv_mot_espera": ("Esperaram demais: {n}", "Waited too long: {n}", "Esperaron demasiado: {n}"),
    "cv_mot_ponto": ("Ponto da carne ou da massa: {n}", "Over or undercooked: {n}", "Punto de cocción: {n}"),
    "cv_mot_caro": ("Acharam caro: {n}", "Found it expensive: {n}", "Les pareció caro: {n}"),
    "cv_mot_perdido": ("Foram embora sem comer: {n}", "Left without eating: {n}", "Se fueron sin comer: {n}"),
    "cv_rival_poucos": ("Pouca gente hoje: o Bigode disse que nem valeu a disputa.", "Few people today: Bigode said it wasn't even a contest.", "Poca gente hoy: el Bigode dijo que ni valió la disputa."),
    "cv_rival_empate": ("Empate com o Bigode: nota {sua} pros dois. Ele pediu recontagem.", "Tie with Bigode: {sua} each. He asked for a recount.", "Empate con el Bigode: nota {sua} para los dos. Pidió recuento."),
    "cv_novo_confirma": ("Você tem um jogo salvo no dia {dia}. Começar outro apaga esse. Tem certeza?", "You have a saved game on day {dia}. Starting a new one erases it. Are you sure?", "Tienes una partida guardada en el día {dia}. Empezar otra la borra. ¿Seguro?"),
    "cv_pausa_caderninho": ("Caderninho do balcão (B)", "Counter notebook (B)", "Cuaderno del mostrador (B)"),
    "cv_novo_sim": ("Apagar e começar de novo", "Erase and start over", "Borrar y empezar de nuevo"),
    "cv_save_copia": ("O arquivo do jogo estava com defeito. Voltei a cópia de segurança.", "The save file was damaged. I restored the backup copy.", "El archivo de la partida estaba dañado. Restauré la copia de seguridad."),
    "cv_lab_conversa": ("Conversa com escolha", "Chat with choices", "Charla con opciones"),
    "cv_lab_turma": ("Chega uma turma", "A group arrives", "Llega un grupo"),
    "cv_lab_lousa": ("Lousa de amanhã", "Tomorrow's board", "Pizarra de mañana"),
}.items():
    txt(k, trio)

REGRAS = {
    "_doc": "Gerado por fontes_dados/conversas.py: mude lá. historias/comuns: teto por dia. espera_dono: segundos que o cliente espera você antes de a equipe responder. chance: por cliente que chega.",
    "dia": 2, "historias_por_dia": 3, "comuns_por_dia": 3, "aprendendo_por_dia": 2, "chance_historia": 0.6, "chance_comum": 0.3, "intervalo": 25.0, "espera_dono": 22.0, "sai_sozinho": 45.0,
    "ritmo_paciencia": 0.3, "recomenda_boa": 1.2, "chance_segunda_chance": 0.4, "presente_degrau": 3, "visita_bigode": 0.4, "visita_bigode_dias": 6,
    "cafezinho_coracoes": 2, "cafezinho_mima": 3,
    "preco": {"base": 0.95, "por_estrela": 0.05, "nota": 4.0, "gorjeta": 2.0},
    "turma": {"dia": 4, "por_dia": 2, "maximo": 3, "chance": 0.12, "chance_correria": 0.35, "janela": 40.0, "janela_equipe": 45.0, "nota": 3.5, "gorjeta": 2.0, "paciencia": 1.4},
    "lousa": {"dia": 3, "cartas": {
        "prato": {"peso": 3}, "rush": {"peso": 2},
        "papo": {"peso": 2, "intervalo": 1.2, "paciencia": 1.2, "vizinhos": 2.0, "conversas": 2, "vinculo": 2.0, "eixo": "coracao"},
        "amigo": {"peso": 2, "intervalo": 0.8, "preco": 0.9, "leva": 1.6, "eixo": "barata"},
        "capricho": {"peso": 2, "gorjeta_boa": 1.15, "pesos": {"exigente": 3.0}, "eixo": "caprichada"},
        "normal": {"peso": 0}}},
    "fama_pesos": {"rapida": {"apressado": 1.9}, "caprichada": {"exigente": 2.0}, "coracao": {}, "barata": {"normal": 1.3}},
}

if __name__ == "__main__":
    ids = {x["id"] for x in conversas}
    for x in conversas:
        for o in x["opcoes"]:
            assert o["ef"].get("depois", [x["id"]])[0] in ids, x["id"]
            assert o["ef"].get("boato", "turma") in boatos, x["id"]
        assert not x["opcoes"] or not set(x["opcoes"][x["padrao"]]) - {"ef"}, x["id"]  # a resposta da equipe nunca pode estar travada
        assert 0 <= x["padrao"] < max(len(x["opcoes"]), 1), x["id"]
    d = {"regras": REGRAS, "presentes": {k: v[0] for k, v in PRESENTES.items()}, "boatos": boatos, "saudacoes": saudacoes, "conversas": conversas}
    linhas = ["{"]
    for i, (k, v) in enumerate(d.items()):
        fim = "," if i < len(d) - 1 else ""
        if isinstance(v, list):
            linhas.append(f' "{k}": [\n' + ",\n".join("  " + json.dumps(x, ensure_ascii=False) for x in v) + "\n ]" + fim)
        else:
            linhas.append(f' "{k}": {{\n' + ",\n".join(f'  {json.dumps(a)}: {json.dumps(b, ensure_ascii=False)}' for a, b in v.items()) + "\n }" + fim)
    linhas.append("}")
    (RAIZ / "data/conversas.json").write_text("\n".join(linhas) + "\n", encoding="utf-8")
    for idioma, t in textos.items():
        (RAIZ / f"data/textos/conversas_{idioma}.json").write_text(json.dumps(t, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(len(conversas), "conversas,", len(saudacoes), "saudações,", len(textos["ptbr"]), "textos por idioma")
