# 09 · Inovação: "nesse jogo aconteceu isso comigo"

**Marcas:** [V] vi na busca da web, com link (só o resultado da busca: Steam e itch.io estão bloqueados aqui, não abri as páginas) · [O] li no código · [H] hipótese minha, incluindo TODOS os números das regras (ponto de partida pra calibrar, nada foi simulado).

## O que decide
1. **O jogo ainda não lembra de nada.** Dos clientes fixos guarda visitas, último dia e última nota (`src/core/jogo.gd:286`) [O]; o cliente comum some pra sempre. Sem memória não existe história. É a peça que falta, e quase tudo abaixo nasce dela.
2. **Alma nº 1: Todo mundo tem apelido + Caderninho do fiado** (o Mutirão é o pagamento). **Alma nº 2: Gambiarra + Rádio Esquina.**
3. **Se só couberem 3:** Caderninho, Apelido, Rádio Esquina. **Baratas pra encaixar junto:** Bigode pede pão, Carro do ovo.
4. **O caminho está meio aberto:** `falas_calote` ("Esqueci a carteira... tchau!") existe em `data/clientes.json:65` e nenhum código usa [O]. É o gancho pronto do fiado.
5. **Concorrência brasileira existe, mas achei outra proposta:** Meu Restaurante Brazuca é inspirado em Overcooked, com previsão de out/2026 [V](https://store.steampowered.com/app/4084600); Brazilian Street Food Simulator é vendedor de rua [V](https://store.steampowered.com/app/2125110); O Bar da Esquina é montar um barzinho [V](https://indiezao.itch.io/o-bar-da-esquina). Nenhum resultado citava fiado, apelido ou gambiarra. Isso não prova que não têm.

## Base comum (fazer antes)
- **Memória do bairro** (`Jogo.bairro`, vai no save): `pessoas` {id: apelido, modelo, vínculo 0–10, palavra 0–100, deve, desde} e `fatos` [{dia, tipo, quem, detalhe}] (os últimos 40). As 10 ideias só leem e escrevem aqui, então nenhuma fica isolada.
- **Cartão de conversa:** retrato + 1 fala + 2 ou 3 botões grandes. Hoje o `TelaEvento` só tem um botão, "Bora!", e abrir uma tela não para o tempo (só pausa, livro e conquistas param) [O]. Este precisa parar. **Teto: 2 por dia**, porque o dia tem 4 minutos; o resto vira balão comum.
- **Folhinha do salário:** a cada 5 dias "caiu o salário" (mais combo, gorjeta ×1,15); na véspera o povo pede barato e pede fiado. Dá ritmo de semana sem calendário novo.

## As 10

**1. Caderninho do fiado** · Esforço M
- *História:* "Pendurei três X-Tudo pra um cara que jurou que pagava. Dez dias depois entrou água na loja e quem apareceu de rodo na mão foi ele."
- *Regra:* do dia 3 em diante, fixo ou apelidado pode pedir "pendura?" na hora de pagar (até 1 por dia, 2 na véspera do salário; teto de R$ 60 por pessoa). **Pendurar:** o valor não entra no caixa, vai pra página dele, vínculo +2. **Por conta da casa:** zera, vínculo +2 e quem está no salão ganha +1. **Fiado só amanhã:** paga agora, vínculo −1. No dia do salário cada um paga com chance = palavra dele (+10 se a última nota foi 4 ou mais). Palavra é escondida: você descobre convivendo. Falhou 2 salários: passa do outro lado da calçada com vergonha, até você cobrar, perdoar ou acenar. 1 em 5 paga **em coisa** (planta, quadro, caixa de tomate), e o móvel fica com a etiqueta "pago pelo Fulano".
- *Conversa com:* caixa e balanço, fixos, reputação, decoração/charme, estoque, extrato do Banco Ameixa.
- *Original:* não achei fiado como relação de confiança em jogo de comida; o mais perto na busca foi Last Call: Bar Simulator, em que se "fecha a conta" da mesa. *Risco:* quebrar quem está começando. Trava: só oferece se o caixa cobre as contas do dia. Não é o banco adiado: aqui quem empresta é você.

**2. Todo mundo tem apelido** · M
- *História:* "Meu melhor freguês chama Carvão, porque no primeiro dia servi carne queimada pra ele e ele voltou."
- *Regra:* cliente comum que sai com nota 4+ tem 25% de chance de ficar na memória, com o que aconteceu. Na 3ª visita boa, cartão com 3 apelidos tirados de **fatos dele**: pedido ("Sem-Cebola"), clima ("Chuvisco"), acidente ("Carvão"), hora ("Primeiro da Fila"), ou você digita. Vira fixo: pedido de sempre, vínculo, palavra, lugar preferido. Máximo 12. Duas notas abaixo de 2,5 seguidas e ele atravessa pro Bigode; dá pra reconquistar no dia em que o Bigode fecha.
- *Conversa com:* pedidos, notas, eventos do dia, mesas, rival, fiado. Usa os 30 modelos `cliente_normal*` que já existem [O].
- *Original:* em geral o freguês fixo vem escrito pelo autor, como no Cat Cafe Manager [V](https://progameguides.com/cat-cafe-manager/how-to-improve-relationships-and-call-regulars-in-cat-cafe-manager/); Ghost Receipt anunciou cliente que volta com história [V](https://www.moddb.com/news/devlog-58). Aqui o elenco nasce do que você fez. *Risco:* apelido maldoso: **só pedido e acontecimento, nunca corpo, cor, sotaque ou idade**. Não criar hierarquia de promoção entre eles: o sistema Nemesis é patenteado até 2036 [V](https://www.engadget.com/gaming/shadow-of-mordors-innovative-nemesis-system-is-locked-behind-a-patent-until-2036-195437208.html).
- *Conserto necessário:* hoje TODO cliente apressado tem a cara do Bruno e todo exigente (crítico incluso) tem a cara da Gabi, porque só existe um modelo de cada tipo; o comum ainda pode sair igual ao Cabo Nunes ou ao Seu Otávio (`src/cliente/cliente.gd:654`) [O]. Modelo de quem tem nome precisa ficar reservado, e apressado/exigente devem sortear entre os `cliente_normal*`.

**3. Mutirão** · M
- *História:* "Entrou água na loja no pior dia. Assobiei pra rua e veio a Gabi, o Cabo Nunes e o Sem-Cebola, cada um com um rodo."
- *Regra:* do dia 8 em diante, no máximo 1 aperto a cada 10 dias (água da chuva, funcionário que faltou, encomenda de última hora). Botão **Assobiar pra rua**: vêm até 3 pessoas com vínculo 6+ e ajudam 60 s, cada uma do seu jeito: Cabo Nunes organiza a fila (paciência para), Bia serve mesa, apelidado varre ou lava louça. Ninguém tem vínculo? Dona Neide vem sozinha, reclamando. Depois: **lanche pra todos** (gasta estoque, vínculo +2) ou "valeu, gente" (−1). Foto com os nomes vai pra parede.
- *Conversa com:* chuva, equipe, sujeira, pia, vínculo, fiado, decoração.
- *Original:* não achei nada parecido em jogo de restaurante. *Risco:* parecer cozinha caótica (recusada). Trava: raro, avisado e sem perda se você não fizer nada. Usar as rotinas do `ajudante.gd` com corpo de cliente é [H]: as ferramentas dele prendem em osso dos modelos de funcionário.

**4. Gambiarra** · M
- *História:* "Consertei a chapa com um calço e agora o lado esquerdo frita mais rápido e queima mais rápido. Não troco por nada."
- *Regra:* do dia 6 em diante, um equipamento falha a cada ~6 dias (nunca dois). **Técnico:** 15% do preço, 40 s parado. **Gambiarra:** grátis, 3 toques (fita, calço, elástico), volta na hora e ganha **uma mania permanente** sorteada, sempre com lado bom e ruim: *chapa* metade 25% mais rápida nos dois sentidos; *geladeira* só abre no segundo tapa, mas bebida dá +10% de gorjeta; *fritadeira* assobia 3 s antes do ponto, e gasta mais luz; *máquina de refri* 1 em 10 sai com sabor trocado; *TV* não sai mais do futebol. Técnico desfaz quando quiser. Fiscal conta como 1 problema. Durou 10 dias: vira **patrimônio** (charme, e colecionador paga mais).
- *Conversa com:* chapa/geladeira/fritadeira, fiscal, charme, venda com negociação, Rádio.
- *Original:* fita como remendo provisório é comum; não achei remendo que vira personalidade da máquina. *Risco:* irritar quem quer só jogar. **Nada de gambiarra com fio ou gás.** Visual: fita e calço feitos de caixinhas simples.

**5. Rádio Esquina** · M
- *História:* "Queimei UMA carne. No dia seguinte a rua dizia que vieram três caminhões de bombeiro, e lotou de curioso."
- *Regra:* de noite o jogo escolhe o fato mais saboroso do dia e exagera um degrau (1 carne → "a chapa pegou fogo" → "três caminhões"). De manhã, no "Hoje na cidade": **Desmentir** (acaba), **Deixar rolar** (dura 1 dia, ±10% de movimento) ou **Aumentar** (dobra e dura 3 dias, mas quem vier e não achar o que foi ver tira meia estrela). Boato bom traz gente pedindo pra ver; ruim corta paciência. O "boato do cabelo" do Bigode, que hoje você só sofre, passa a ter resposta.
- *Conversa com:* tudo que grava fato, rival, movimento, TV no jornal e "Notícias da cidade" da Janelinha (botão vazio hoje [O]).
- *Original:* existe até um plugin de Godot em que NPC presencia, fofoca e distorce [V](https://forum.godotengine.org/t/hearsay-npcs-who-witness-gossip-distort-and-forget-rumour-system-for-4-7/148486), mas não achei em jogo de restaurante com o dono decidindo se aumenta. *Risco:* repetir frase. Precisa de umas 4 versões por tipo de fato. Não é a rede social adiada: é boca a boca.

**6. "Não mexe que tá dando certo!"** · M
- *História:* "Saiu gol quando eu segurava a vassoura. Tive que passar o jogo inteiro de vassoura na mão com quatro carnes na chapa."
- *Regra:* no "dia de jogo no estádio" (já existe como rush [O]), com TV no futebol, a partida do time do bairro dura 90 s. Em cada gol o jogo **fotografa um detalhe real seu**: item na mão, chapéu, quem sentou onde, quantas carnes na chapa. Vira crendice na lousa: "Só ganha com o Seu Otávio na mesa da janela" (até 3). Nos próximos jogos, crendice respeitada = torcida não perde paciência e gorjeta ×1,1; quebrou = "Nããão!" e −1 coração no salão. Vitória: 50% + 8% por crendice. Duas derrotas seguidas apagam a crendice.
- *Conversa com:* TV, rush, mão ocupada, chapéu, mesas, chapa, gorjeta.
- *Original:* não achei jogo que transforme o estado do jogador em superstição. *Risco:* exige TV (R$ 480, nível 3); sem ela, usar o radinho do Seu Otávio só em texto. Time inventado, **sem aposta**.

**7. Carro do ovo** · P
- *História:* "Larguei a chapa cheia e saí correndo atrás do carro do ovo. Voltei com três caixas e quatro carvões."
- *Regra:* 1 a cada 4 dias, no meio do expediente: buzina e alto-falante, 25 s até ir embora. Encosta na **nossa** calçada (ninguém atravessa rua). Até 3 caixas (a pilha de 3 que já existe) a 40% do preço, de algo que você já liberou: ovo, tomate, batata, pão. Comprou 3? O bairro sabe e pede mais daquilo hoje. Variação: **ferro-velho** paga 65% num móvel (a venda rápida paga 50%) ou vende um usado já com mania.
- *Conversa com:* estoque, pilha de caixas, chapa ligada, venda de móveis, Gambiarra. Reusa caminhão, buzina e resmungo.
- *Original:* só achei um jogo de dirigir com esse nome [V](https://frvr.com/pt-BR/play/eggycar/). *Risco:* baixo; perder não custa nada.

**8. "Guarda aí pra mim?"** · P/M
- *História:* "Deixaram um bolo e uma chave comigo. Troquei os dois. Alguém tentou abrir a porta com um bolo."
- *Regra:* a cada ~2 dias alguém deixa algo pra outra pessoa pegar. O objeto **ocupa lugar de verdade** (balcão, prateleira; bolo tira 1 caixa da geladeira). Quem busca dá uma pista, não o nome ("é da moça do coque"). Entregou certo: vínculo +2 com os dois e gorjeta. Errado: voltam os dois amanhã, rindo ou não. Botão **Espiar**: rende um fato pra Rádio, com 30% de alguém ver (vínculo −2). Cinco dias sem dono: é seu.
- *Conversa com:* superfícies, geladeira, fixos, Rádio, decoração. Usa as caixas de entrega como modelo.
- *Original:* o balcão de confiança da rua; não achei igual. *Risco:* bagunçar o balcão no celular. Máximo 2 objetos.

**9. Mesa que junta gente** · M/G
- *História:* "A Gabi e o Cabo Nunes só se conheceram porque eu mudei a mesa de lugar. Fiz os salgados do casamento."
- *Regra:* dois conhecidos na mesma mesa por 10 s: afinidade +1 por dia (+2 no cantinho completo). O tipo de cada par é sorteado no seu jogo: amizade, paquera, sócios ou implicância. 3: chegam juntos, gorjeta ×1,2. 6: amizade ocupa a mesa com dominó e avisa do fiscal 60 s antes; implicância briga pra pagar a conta. 10: paquera casa e encomenda um **cento de salgado** (preparo de manhã, R$ 300). Com o bloquinho você escolhe a mesa: "senta ali!".
- *Conversa com:* planta da loja, decoração local, preparo, fiscal, apelidos.
- *Original:* há jogos em que formar casal é o objetivo, como Valentines Cafe [V](https://www.mobygames.com/game/152928/valentines-cafe/); não achei em que isso nasça da posição do móvel. *Risco:* raro ter dois conhecidos juntos. Só depois dos apelidos.

**10. "Vizinho, tem um pão aí?"** · P
- *História:* "O Bigode fez 2 por 1, ficou sem pão e veio pedir pra mim. Emprestei. Foi ele que me avisou do fiscal."
- *Regra:* em dia de promoção do Bigode, 35% de chance de ele entrar sem graça no meio do dia. **Emprestar 1 caixa:** honra +1. **Vender pelo dobro:** dinheiro agora, honra −1, boato garantido amanhã. **"Aqui também acabou":** se a prateleira estiver cheia ele vê, honra −2. Com honra 2+: avisa do fiscal, para de espalhar boato por 5 dias, e você pode bater na porta dele quando faltar algo.
- *Conversa com:* rival, estoque, fiscal, Rádio. Modelo e visita ao balcão já existem (`_bigode_visita`) [O].
- *Original:* rival de restaurante sabota; não achei um que peça açúcar emprestado. *Risco:* amansar o vilão. Ele nunca agradece, só devolve.

## As 2 combinações que viram a ALMA
**A. "O bairro lembra" = Apelido + Caderninho (e o Mutirão paga).** O apelido dá rosto à dívida: não é "cliente #14 deve R$ 13", é o Carvão, que você queimou no dia 2. O fiado dá peso ao apelido: agora confiar nele custa dinheiro. Cada dívida honrada ou perdoada vira vínculo, e vínculo é quem aparece no dia ruim. O ciclo: *atendo bem → ganha nome → pede confiança → arrisco → ele falha ou aparece*. Cada jogador termina com um bairro diferente, e o jogo passa a fazer uma pergunta que tycoon não faz: **em quem você confia?**

**B. "A rua aumenta" = Gambiarra + Rádio Esquina.** A gambiarra fabrica coisas estranhas e verdadeiras na SUA loja; a rádio transforma isso em fama. Fama traz curioso, curioso quer ver a geladeira do tapa, e aí trocar a geladeira por uma nova dói. O ciclo: *quebrou → remendei → ganhou mania → virou boato → virou ponto turístico → não posso mais consertar*. O defeito vira identidade, e o progresso deixa de ser só comprar o mais caro.

**Elas se encontram:** quem conta o boato é alguém com apelido, quem conserta pela metade do preço é alguém que te deve, e a crendice do futebol é mais um fato pra rua exagerar.
**Ordem:** Memória + Cartão → Apelido → Caderninho → Rádio → Bigode e Carro do ovo → Gambiarra → Mutirão → Futebol → Guarda → Mesa.

## 25 situações prontas
Formato: quem, fala, **[escolha]** o que acontece depois. "V" = vínculo.

*Caderninho*
1. **Bruno:** "Chefia, a carteira ficou na outra calça. Pendura? Tô atrasado até pra me atrasar." **[Pendurar]** "Anota com letra bonita!" Deve; paga no salário com gorjeta. **[Por conta da casa]** "Hoje eu até ando devagar." V+2. **[Fiado só amanhã]** "Então até amanhã!" Paga, V−1.
2. **Apelidado de palavra baixa:** "Semana que vem eu acerto. Qual semana? Aí já é detalhe." **[Pendurar]** 40% de chance de pagar. **[Metade agora, metade depois]** entra metade, palavra +5. **[Hoje não]** "Justo." Paga rindo.
3. **Seu Otávio:** "Dinheiro não tenho, mas pintei um quadro. É o mar. Ou a sua geladeira, depende da luz." **[Aceitar]** quadro na decoração, "pago por Seu Otávio". **[Anotar]** vai pro caderninho. **[Pagar R$ 20 pelo quadro]** V+3 e ele conta pra rua.
4. **Gabi:** "Eu não peço fiado. Eu solicito um prazo." **[Conceder]** paga no dia, na hora e no centavo. **[Recusar]** puxa o cartão que sempre teve: "Era um teste." Sem mudança.
5. **Apelidado, dia do salário:** "Caiu o salário! Vim pagar antes que ele acabe, o que dá uns quinze minutos." **[Receber]** valor + gorjeta. **[Perdoar metade]** V+3; a notícia corre e amanhã vem outro pedir fiado.
6. **Devedor na calçada:** *(muito interessado num poste)* **[Chamar pra um café]** volta e paga metade. **[Cobrar daqui mesmo]** 60% paga tudo; V−3 e a rua ouviu. **[Deixar passar]** tenta de novo no próximo salário.

*Apelido*
7. **Cliente na 3ª visita:** "Terceira vez que eu venho e ninguém me chama por nada. Já sou de casa ou não sou?" **[Sem-Cebola] [Chuvisco] [Escrever]** vira freguês com esse nome e entra na loja se anunciando com ele.
8. **Sem-Cebola:** "Hoje me vê COM cebola. E baixinho, que eu tenho um nome a zelar." **[Guardar segredo]** V+2. **[Anunciar no salão]** todo mundo ri, gorjeta +10% no salão, V−1, e o apelido vira "Ex-Sem-Cebola".

*Mutirão*
9. **Dona Neide:** "A água entrando e você aí olhando! Assobia, que alguém vem." **[Assobiar]** vêm até 3 com V 6+. **[Eu me viro]** 5 poças pra você, +30 XP e um "teimosia também limpa".
10. **Quem ajudou:** "Rodo na mão dá uma fome... só comentando." **[Lanche pra todos]** gasta estoque, V+2, foto na parede. **[Valeu, gente!]** "De nada. Mas comentei." V−1.

*Gambiarra*
11. **Dona Neide, com a geladeira parada:** "Técnico resolve. Mas eu tenho um calço, um elástico e muita fé." **[Técnico]** paga e espera 40 s. **[Gambiarra]** 3 toques, volta com mania. **[Chamar freguês que entende]** metade do preço, com V 6+.
12. **Fiscal:** "Essa colher de pau segurando a porta... consta no manual?" **[É modelo novo]** 50%: ele anota "modelo novo"; senão, multa. **[Prometo trocar]** 3 dias sem multa, e ele volta pra conferir. **[É gambiarra, mas é limpa]** meia multa: "Gostei da sinceridade."
13. **Curioso:** "É aqui a geladeira que só abre no tapa? Peguei dois ônibus." **[Dá um tapa aí]** gorjeta, e 10% de a mania mudar. **[Só olhando]** compra uma bebida e tira foto.

*Rádio Esquina*
14. **Chuvisco:** "Tão dizendo que pegou fogo aqui e vieram três caminhões." *(você queimou 1 carne)* **[Foi UMA carne]** o boato morre. **[Foram quatro]** lota de curioso por 3 dias, exigente chega desconfiado. **[Quem te contou?]** revela a fonte; o próximo boato dela não pega.
15. **Bia:** "Falei pra todo mundo que teu café cura prova. O Enzo passou e o crédito é meu." **[Põe na lousa: Café da Prova]** café sai o dobro por 2 dias; faltou café, meia estrela a menos. **[Quem passou foi ele]** V+2 com o Enzo.
16. **Cabo Nunes:** "Correu um boato de cabelo no lanche. Eu disse que aqui todo mundo usa boné." **[Cozinha aberta, pode olhar]** chão e pia limpos: vira elogio; sujos: piora. **[Conversar com o Bigode]** honra 1+: ele "não sabe de nada" e para.

*Futebol*
17. **Seu Otávio:** "Saiu o gol e você tava com a vassoura na mão. Agora não larga. É ciência." **[Segurar]** torcida calma, mas você fica com a mão ocupada. **[Largar, tem carne na chapa]** "Nããão!" −1 coração no salão, carne salva.
18. **Enzo, pra Gabi:** "Estatisticamente não muda nada. Mas não sai dessa cadeira." **[Pedir pra ela ficar]** mesa ocupada até o apito, ela pede mais um. **[Liberar a mesa]** mesa livre, crendice perdida.

*Rua*
19. **Alto-falante:** "Olha o ovo, freguesia! Ovo fresquinho, de galinha com carteira assinada!" **[Correr]** 25 s, até 3 caixas a 40%. **[Mandar o garçom]** traz 1, se estiver livre. **[Deixar passar]** "Perdeu, freguesia!" e nada de ruim.
20. **Ferro-velho:** "Compro cadeira velha, fogão velho, cadeira que range. O rangido eu pago à parte." **[Vender um móvel]** 65% do preço. **[O que tem aí?]** um usado pela metade, já com mania. **[Hoje não]** segue viagem.

*Guarda pra mim*
21. **Bia:** "Guarda esse bolo pra Gabi? É surpresa. Se ela perguntar, é um pneu." **[Na geladeira]** ocupa 1 lugar até amanhã. **[Espiar]** tem o nome escrito errado: fato pra Rádio. **[Tô sem espaço]** sem mágoa.
22. **Desconhecido:** "Vim buscar a chave que deixaram pra mim. É de metal, se ajudar." **[A do chaveiro de peixe] [A da fita vermelha]** certa: V+2 com os dois. Errada: volta em 1 minuto: "Abri a casa do vizinho. Ele fez café."

*Mesa*
23. **Cabo Nunes e Gabi:** "Reparou que a gente sempre cai na mesma mesa? Deve ser o vento." **[Deve ser]** afinidade +1. **[Pôr uma flor na mesa]** precisa de vaso, +2. **[Separar os dois]** cada um olha pro outro lado do salão a tarde toda.
24. **Dois amigos:** "Eu pago!" "Nem pensar, eu pago!" **[Aceitar do primeiro]** o outro volta amanhã só pra pagar. **[Aceitar dos dois]** dinheiro em dobro, V−1 com ambos. **[Rachar]** decepção geral, conta certa.

*Bigode*
25. **Seu Bigode:** "Hipoteticamente... se a MAIOR lanchonete da cidade ficasse sem pão, você teria uns pães hipotéticos?" **[Emprestar uma caixa]** "Não conta pra ninguém." Honra +1. **[Vender pelo dobro]** paga bufando, boato amanhã. **[Aqui também acabou]** olha a prateleira cheia: "Sei." Honra −2.

## O que joguei fora (e por quê)
Boas, mas só enfeite, sem decisão: festa junina, amigo oculto, aniversário surpresa, senha do wi-fi, faixa na fachada ("Parabéns, Bia!"), troco em bala, placa do dia. Servem de tempero depois. Fora por tom ou risco: jogo do bicho e bolão (aposta), eleição (política), simpatia e promessa (religião), agiota (dívida pesada), tudo com bebida. Já coberto: crítico, chuva, festival. Pesado demais agora: marmita do ônibus, pagode na calçada, telemensagem. Fundidos: dominó (na 9), cadeira cativa (na 2), escambo (na 1), dia do salário (base).

## Não verifiquei
Páginas dos jogos (só o resultado da busca); se algum concorrente tem fiado; o efeito dos números na economia (casar com o agente de economia); se cliente consegue usar a rotina do ajudante; quantas conversas por dia cansam (2 é palpite: testar com o Diego no celular).
