# 02 · Diagnóstico de design: o jogo como ele é no código

Marcas: [C] lido no código · [T] rodei no Godot 4.8 headless (cópia isolada) · [H] conta ou simulação minha, com suposições.
Provas: `equipe/design_sim/design_check.gd` (robô dono no jogo real) e `equipe/design_sim/sim.py` (contas com os data/*.json).

## O que importa primeiro
1. **O trabalho na mão está ótimo; o que falta é dono.** Num dia normal o jogador executa bem dezenas de gestos e toma de 1 a 4 decisões de verdade. **Sobre pessoas, a conta é zero em qualquer dia**: ninguém pede nada além de comida.
2. **O jogo quase não tem ontem.** Sobre cada cliente fixo ele usa 1 bit: "a última nota foi 4 ou mais?". A reputação esquece um crítico em 15 clientes, menos de um dia.
3. **A única alavanca estratégica diária (o preço) é puxada às cegas**: o evento de amanhã é sorteado *depois* da tela do preço.
4. **26 das 33 receitas chegam até o nível 5** (dias 4 a 6 [H]). Do nível 6 ao 9 são 7 receitas; o nível 10 não libera nada.
5. O jogo já tem elenco, retratos, rival, cidade, 24 endereços e PC. **Falta ligação, não falta sistema.**

## 1. Os três loops e o que se decide

**Minuto a minuto** (chegar → anotar → montar → entregar → caixa/limpeza). É ritmo e capricho, com escolhas táticas: quem servir antes, quantas carnes pôr, limpar agora ou depois. A troca é fraca, porque **o cliente nunca vai embora** (decisão de design em `clientes.json` `_doc`; `cliente_desistiu`, loja.gd:1683, só é chamado nos testes). Deixei um cliente 900 s sem atender: continuou no balcão, "perdidos" = 0 [T]. Atrasar custa no máximo 25% da nota (pedido.gd:233) e parte da gorjeta.

**O dia** (preparar → abrir → fechar → balanço). Modificadores: evento (60% dos dias a partir do 5), jogada do rival, fiscal (10%). **Nenhum deles faz uma pergunta**; todos mudam um multiplicador (dia_especial.gd:64-100).

**Vários dias** (nível → liberar → comprar → contratar → ampliar). É o melhor loop hoje, porque o dinheiro é curto e obriga a priorizar. Acaba quando o catálogo útil acaba.

### Decisões reais por dia (há troca e consequência além daquele cliente) [C, contagem minha]
| | Dia 1 (nível 1) | Dia 6 (nível 4 a 6) | Dia 15 (nível 8 a 10) |
|---|---|---|---|
| Clientes / receitas [T] | 10 / 3 | 19 / 10 (sem pizza) | 24 / 23 (sem pizza) |
| Reais | **1**: preço | **3 a 4**: o que liberar; máquina × móvel × ampliação; quem contratar ou dar aumento; preço | **1 a 2**: a compra que sobrou; preço (já convergiu, ninguém mexe) |
| Falsas | pré-cortar (sempre vale), comprar caixa (nada estraga) | "outro candidato" (grátis e infinito: tela_computador.gd:692,747) | habilidade da equipe (são 3 vagas pra 3 habilidades: só muda a ordem) |
| Sobre pessoas, eventos, rival, delivery | 0 | 0 | 0 |

**O preço é uma boa alavanca mal colocada.** Troca real: mais lucro por lanche × menos gente e menos XP (jogo.gd:315, loja.gd:1422). Mas é um número só pro cardápio inteiro, só no balanço (tela_balanco.gd:60), e `DiaEspecial.sortear` roda depois, em `fechar_dia` (jogo.gd:672). Quem atende até 16 clientes por dia ganha mais com 145% a 160% [H]: descobre uma vez e larga.

## 2. O que o jogo lembra
| Memória | O que guarda | O que faz com ela |
|---|---|---|
| Cliente fixo | `{visitas, dia, ultima_nota}` (jogo.gd:286) | `visitas` **nunca é lida**. Nota ≥ 4 → peso 2,5 no sorteio e a fala "voltou" (clientes_fixos.gd:40,85) |
| Cliente comum, endereço de delivery | nada | some |
| Reputação | média móvel, 12% por cliente (jogo.gd:307) | após 20 clientes sobram 8% do que havia |
| Crítico | ±0,3 / −0,2 na reputação | 4,50 → 4,80 → **4,54** após 15 clientes; se detestou, 4,30 → **4,47** [T]. "Vai sair no jornal": não existe jornal |
| Rival | sequência de vitórias (0 a 3) | +0,05 de reputação e um dia fechado |
| Equipe | nível, felicidade, salário | **a melhor memória do jogo**, mas ninguém reage, pede nem sai |

**Os fixos não têm história nem relação entre si.** São 6 pessoas com 5 falas cada: 30 falas no jogo todo.
- **Mal atendido, volta como se nada.** Bruno com nota 1 na última visita: "Fala, chefe! Combo rápido que tô atrasado!" [T].
- "Voltou" sempre diz "Ontem…", mesmo que tenha sido há 6 dias.
- **A personalidade fica trancada atrás do cardápio.** Se a loja não faz o favorito, ele usa a fala genérica (clientes_fixos.gd:80). Nível mínimo: Enzo 2, Bia 3, Seu Otávio 4, Gabi 5, **Cabo Nunes 9**. No dia 6 do robô (sem máquinas de bebida), 3 dos 4 fixos falaram como cliente comum: "Gabi: Me vê um X-Burger, por favor!" [T].
- Colisão de nomes: a equipe pode se chamar "Bia" ou "Dona Neide" (`nomes_f`), iguais à cliente e à mestre de obras.

## 3. Onde fica repetitivo
- **Dias 1 a 5: bom.** Quase todo dia traz receita, máquina ou pessoa nova.
- **Dias 6 a 9: primeira queda** [H]. A novidade vira "mais um lanche igual com outro ingrediente". Os textos de fixos, rival e transição já se repetem (4 frases em rodízio: transicao_dia.gd:150).
- **Dia 9:** na mediana, já viu as 4 jogadas do rival. **Dia 16:** já viu os 4 eventos [H, 20 mil simulações].
- **Equipe chega ao teto cedo:** 198 tarefas até o nível 10, uns 8 a 10 dias de trabalho [H].
- **Nível 10 é o teto** (jogo.gd:388; último marco 15.000 XP): dia ~14 com equipe afiada, ~21 num ritmo bom, ~34 tranquilo [H]. O robô perfeito fez 1.000 a 1.340 XP por dia [T].
- **O que sobra depois:** decorar (189 peças, R$ 35.805) e 5 missões da Dona Neide. Decorar é ótimo, mas não gera situação nova. O XP segue subindo sem dar nada, e a meta para em 24.

## 4. Sistemas rasos ou desconectados (do mais desperdiçado pro menos) e a menor mudança
1. **Clientes fixos.** Retrato, modelo, som e fala prontos pra 1 bit de memória. → 3 fatos lembrados por pessoa e fala escolhida pelo fato mais forte; personalidade desde a 1ª visita ("ainda não tem café? Me vê o que tiver").
2. **Rival.** Prédio, letreiro, vilão e popup pra um multiplicador de 0,85 a 1,2. A jogada é aleatória (dia_especial.gd:43), não reage a você; com nota 4,6 ele passa ~38% dos dias fechado, o que é um presente [H]. → a jogada responde ao que você fez; fixo magoado aparece na porta dele.
3. **Cardápio.** Tudo que é liberado passa a ser pedido, **sem jeito de tirar** (jogo.gd:581). Liberar asinhas (margem de R$ 3) piora um cardápio com pizza (margem de R$ 21 a 27). → ligar/desligar prato.
4. **Especial da casa: é uma armadilha.** Pão+carne+queijo+bacon sai R$ 14; o X-Bacon igual sai R$ 19 [T]. O doc diz que "paga um pouco mais". Ninguém comenta a receita. → preço pela soma dos ingredientes, mais uma nota do bairro.
5. **Eventos.** Avisam, não perguntam, e são anunciados tarde. → sortear antes do balanço e mostrar "amanhã".
6. **Reputação.** Não distingue humor do dia de fama. → duas camadas: "hoje" (a atual) e "fama" (média dos dias, lenta), com crítico e fiscal mexendo na fama.
7. **Delivery.** 24 endereços com nome e nenhum morador; o resultado é dado puro (delivery.gd:311); não dá pra recusar. → 6 endereços viram casas de fixos; o endereço lembra a última entrega.
8. **Equipe.** 4 manias, 3 habilidades que todos acabam tendo, candidato infinito. → 2 candidatos por dia e 6 habilidades pra 3 vagas.
9. **Decoração viva.** A TV tem canal de futebol (decoracao_viva.gd:7) e o rush é "dia de jogo no estádio", mas os dois não se falam. → TV no futebol em dia de jogo segura a torcida.
10. **Negociação** (negociacao.gd). Um sistema bom de teto escondido e paciência, usado só pra vender móvel. → reusar em salário.
11. **Fiscal.** 1 a cada 10 dias, efeito evapora, e a **multa não aparece no balanço** (fiscal.gd:124 grava `multas`; ninguém lê). → selo na porta por 5 dias e a linha no balanço.
12. **Conquistas.** 10; as de contagem curta caem logo. `delivery`, `fiscal_aprovou` e `mira_perfeita` são contados sem conquista ligada.

**Buracos pequenos que quebram a confiança (consertar junto):**
- Salsicha e frango entram nos pedidos **sem ter fogão** [T] (receitas_possiveis, loja.gd:2019, só filtra pizza) e nenhum aviso diz que falta.
- Móvel comprado aparece como "Estoque comprado hoje" (entregas.gd:103); melhorias e multa ficam fora do "Resultado do dia".
- "Perdidos: 0" é fixo no balanço. Documentos dizem rival no dia 4; `config.json` diz 2.

## 5. O fim do dia dá vontade de jogar o próximo?
**Não. É um extrato bancário bonito.** Mostra contas, estrelas, meta, XP e lista de clientes (tela_balanco.gd). Olhando pra frente, só há "Nível N · xp/próximo" e o controle do preço. Não há previsão, promessa, pergunta aberta nem alguém esperando. O placar do Bigode, que daria emoção, só aparece na manhã seguinte (loja.gd:1193). A folhinha é charmosa, mas só tem novidade quando sobe de nível; depois do 10, nunca.
Falta o básico do gancho: **uma coisa que eu sei de amanhã + uma coisa que eu deixei pendente com alguém.**

---
## As 5 propostas

**Etapa 0, fundação (obrigatória, pequena).** Sortear amanhã antes do balanço; `Jogo.bairro` no save (fatos por pessoa, pendências com dia marcado); fama em duas camadas; consertar o especial e os buracos acima. Sem isso, as outras perdem força.

### 1. Caderno do balcão: a freguesia que lembra
- **Regra:** cada fixo guarda até 3 fatos com data (caprichou, demorou, faltou o meu prato, ganhou cortesia, preço subiu) e tem 4 degraus: conhecido → freguês → de casa → magoado. A fala sai do fato mais forte. "De casa" pede "o de sempre" e **você** lembra (o caderno ajuda).
- **Conversa com:** fixos, pedido, delivery (endereço dele), decoração (mesa preferida), fama, conquistas.
- **Decisão:** dois fixos na fila e um lanche pronto: quem espera? Pra quem vai a cortesia do dia (só 1)? Mantenho no cardápio um prato fraco porque é o do Cabo Nunes?
- **Dias depois:** quem é de casa **traz um conhecido** (fixo novo; há 6 retratos sem uso: dona_cida, rafa, luna, seu_jorge, priscila, theo). Magoado passa 3 dias comendo no Bigode, visível do outro lado da rua, até você reconquistar.
- **Risco:** texto repetido. Fazer por fato × personalidade, com umas 90 falas curtas e sem repetir a última. Isto não são os "capítulos" que o Diego adiou: nada é roteirizado.

### 2. Fiado
- **Regra:** às vezes alguém come e diz "esqueci a carteira". Botões: *anota aí* / *hoje é por conta* / *só pagando*. A dívida vai pro caderno; ele volta em 2 a 5 dias, e pagar depende da pessoa e do que você já fez por ela. Teto de 3 abertas.
- **Conversa com:** `falas_calote` (já escrita em clientes.json e sem uso), extrato do banco, caderno, rival.
- **Decisão:** confiar com o caixa curto. O preço é pequeno, visível e de gente.
- **Dias depois:** paga, paga em dobro, paga com o que tem (caixa de tomate, conserta a chapa, quadro pra parede) ou some e você o vê no Bigode. Quem levou um "não" lembra.
- **Risco:** virar pegadinha ou renda garantida. Pista honesta na fala e valor máximo de um lanche.

### 3. A lousa de amanhã (cardápio e aposta)
- **Regra:** depois das contas, a lousa mostra uma previsão com certeza variável (tempo, jogo, boato do Bigode, fixo que prometeu vir). Você liga de 4 a 8 pratos, marca o **prato do dia** e o preço. Botão "igual a ontem".
- **Conversa com:** receitas, pré-corte, estoque, eventos, preço, especial, fixos, `lousa_cardapio` (a peça mostra a escolha).
- **Decisão:** cardápio curto sai rápido e fresco, mas deixa favorito de fora; longo atrai mais e atrapalha; prato do dia é aposta na previsão.
- **Dias depois:** prato do dia bem servido vira **fama da casa** ("a esquina do pastel") e muda quem aparece; repetido 4 dias seguidos, enjoa. É assim que dois jogadores acabam com lanchonetes diferentes.
- **Risco:** mais uma tela no celular. Tem que caber em uma tela e ser decidida em 15 s.

### 4. A rua dividida: Bigode que reage
- **Regra:** o bairro são ~24 rostos com casa preferida (você, Bigode, em cima do muro). O dia mexe 0 a 3 deles. O Bigode escolhe a jogada **olhando você**: copia seu prato do dia, faz promoção quando você sobe o preço, chama seu funcionário triste. Você dá 1 resposta por dia: cobrir, prova grátis na calçada ou ignorar.
- **Conversa com:** rival.gd, preço, lousa, caderno, equipe, delivery, crítico.
- **Decisão:** gastar pra disputar ou deixar passar e cuidar de quem é seu.
- **Dias depois:** a cópia do seu prato chega em 3 dias; o placar "18 de 24 são da casa" é o objetivo **depois do nível 10**.
- **Risco:** pressão demais pro clima calmo. Ele nunca leva mais de 1/3; ninguém sai no meio do dia (respeita a decisão do Diego), a escolha aparece no dia seguinte.

### 5. Gente da equipe com vontade própria
- **Regra:** a cada 3 ou 4 dias, no máximo um pedido por vez, nascido da mania e da felicidade: folga na sexta, primo pra vaga, oferta de R$ 8 a mais do Bigode. Sim, não ou negociar (reusa `Negociacao`).
- **Conversa com:** carreira, salário, rival, caderno (garçom × fixo preferido), 2 candidatos por dia.
- **Decisão:** abrir amanhã sem cozinheiro ou quebrar a palavra.
- **Dias depois:** quem foi ajudado cobre o dia do rush; quem foi negado 2 vezes avisa que sai e pode aparecer do outro lado da rua.
- **Risco:** punição surpresa. Sempre 2 dias de aviso e um jeito de reverter.

## Ordem
**0 → 1 → 2 → 3 → 4 → 5.** O caderno e o fiado usam os mesmos dados, e o fiado é a menor mecânica que cria a primeira decisão sobre gente. A lousa vem em seguida: é a única que dá **uma decisão forte todo dia, pra sempre**, e resolve o fim do dia. Rival e equipe só rendem quando há freguesia e cardápio pra disputar. Se couberem só três coisas: **0, 1+2 e 3.**

**O que eu não faria agora:** níveis 11 a 20, mais receitas ou mais tipos de evento. Só empurram o teto alguns dias.

## O que não verifiquei
- Jogo com mãos humanas: o robô acerta tudo, sem andar nem cozinhar. As datas do nível 10 dependem do ritmo que supus (10, 16 ou todos os clientes por dia).
- Se o jogador percebe a repetição nos dias que apontei: precisa de teste com o Diego.
- Margens usam o preço das caixas, sem desperdício; o robô rodou sem pizza e sem máquinas de bebida.
