# Mecânicas dos jogos de cozinha: o que entra, o que analisar e o que fica de fora

Pedido do Diego (16/12): pegar o que os melhores jogos de cozinha/restaurante têm de básico e que faz diferença, e separar em três grupos:
- ✅ **Entra:** combina 100% com o nosso jogo. Pode implementar direto.
- 🔍 **Analisar:** pode ser bom, mas o Diego decide antes.
- ❌ **Recusado:** fica de fora. Se um dia quiser rever, está listado aqui.

**Jogos olhados (20):**
- Papa's Burgeria, Pizzeria e Freezeria (série Papa Louie).
- Good Pizza, Great Pizza.
- Overcooked! 1 e 2.
- PlateUp!
- Cook, Serve, Delicious! 1–3.
- Cooking Mama.
- Cooking Simulator.
- Chef Life.
- Kebab Chefs!
- Fast Food Simulator.
- Diner Dash.
- Cooking Fever.
- Burger Shop.
- Order Up!!
- Venba.
- Battle Chef Brigade.
- Restaurant Tycoon 2 (Roblox).
- The Sims 4: Dine Out.

Quando o Duet subir a pesquisa dele dos 20 jogos (`PESQUISA_20_JOGOS.md`), junto aqui o que faltar.

---

## ✅ Entra (combina com o jogo)

### Já entrou nesta rodada

| Mecânica | De onde vem | Como ficou no nosso |
|---|---|---|
| **Livro de receitas** com o prato montado e o passo a passo | Papa Louie, Good Pizza, Cooking Fever | Pausa → "Livro de receitas", ou tecla **R**. Mostra o lanche em 3D girando, os ingredientes de baixo pra cima e como fazer cada um (chapa, faquinha, forno). As receitas trancadas aparecem com cadeado e mostram o que falta liberar. |
| **Entrar na estação** com a câmera de cima e pegar as coisas com a mão | Papa Louie (estação de montagem), Cooking Simulator, Chef Life | Ao usar a bancada, a câmera sobe e olha o tampo de cima. Você clica na cuba (ou na bisnaga) pra pegar, leva até o lanche (ou até a tábua, se for de cortar) e solta. Na tábua aparece "Clique na faca!" e você vê a faca cortando. Botão direito larga. A bancada de pizza funciona igual: clica no potinho e solta na pizza. |
| **Faca mais lenta e visível** | Cooking Mama | O corte dura ~1,1 s e dá pra ver cada batida. |
| **Começo calmo** (os primeiros dias ensinam) | Papa Louie, Good Pizza, PlateUp | Dia 1: clientes 2,2× mais espaçados e no máximo 3 na loja. Dia 2: 1,6× e 4 clientes. Dia 3: 1,25× e 5 clientes. No tutorial, um cliente de cada vez. Tudo em `config.json` (`calma_primeiros_dias`, `max_clientes_primeiros_dias`). |
| **Mais folga antes de queimar** | Papa's Burgeria (barra de ponto) | A carne leva 14 s para queimar depois de pronta (antes eram 10). |
| **Pão sempre por baixo** | qualquer jogo de hambúrguer | Se a carne chega antes, o pão entra por baixo dela. |
| **Pizza montada à mão e assada no forno a lenha** | Good Pizza, Papa's Pizzeria | Massa, molho, queijo, coberturas cortadas na hora, forno com a pizza visível lá dentro, orégano, carretilha e serve. |
| **Funcionário com mania que não atrapalha demais** | Restaurant Tycoon 2, Sims Dine Out | "Dorme em pé" cochila raramente (~a cada 3 min parado), dorme 8 s e fica 2 min sem cochilar de novo. |
| **Sujeira que parece sujeira de lanchonete** | PlateUp, Overcooked | Poça de refri translúcida (cola, laranja, guaraná, limão), às vezes com o copo caído. A outra sujeira virou guardanapo amassado, migalha e pingo de ketchup. |

### Segunda rodada (as 14 que o Diego aprovou, todas no jogo)

| # | Mecânica | Como ficou no nosso |
|---|---|---|
| 1 | **Ticket com desenho do lanche** | Na bancada, a comanda mostra a pilha em ícones, na ordem (pão › carne › queijo › pão). |
| 2 | **Trilho de comandinhas em cima da bancada** | Até 3 papeizinhos pendurados num trilho atrás da bancada (e da bancada de pizza), com número, nome e os ingredientes desenhados. Entram balançando quando o pedido é anotado. |
| 3 | **Nota por etapa** | Quando o cliente recebe, sobe um cartãozinho com estrelas de **Espera**, **Ponto** e **Montagem**, mais a gorjeta. |
| 4 | **Cartão "Receita nova!"** | O primeiro pedido de cada receita que você anota abre o livro de receitas já nela, com o título "Receita nova!". Só uma vez por receita. |
| 5 | **Cliente explica do jeito dele** | A partir do dia 2, às vezes o cliente pede descrevendo ("quero aquele com bacon e queijo") em vez do nome. |
| 6 | **Fim do dia com gorjeta por cliente** | O fechamento ganhou uma coluna "Quem veio hoje": cada cliente, o que pediu, as estrelas e a gorjeta. Ao lado, você de avental com o seu chapéu. |
| 7 | **Pratos sujos voltando pra pia** | A cozinha tem pia. Prato sujo da mesa vai pra mão (empilha até 4), você leva pra pia e lava um por vez (espuma, ~1 s cada). Prato que dorme sujo na pia tira um pouco de reputação. O garçom também manda a louça pra pia. |
| 8 | **Preparo antes de abrir** | Com a loja fechada, cortar tomate/cebola/etc. rende 4 porções pro dia. Depois, no lanche, elas vão direto da cuba pra pilha, sem tábua (a cuba mostra ✂ e quantas tem). O pão continua cortado na hora. |
| 9 | **Estufa de manter quente** | Peça nova no catálogo (R$ 320, nível 3): guarda até 4 carnes no ponto. Ficou mais de 90 s lá dentro, sai "morna" e perde um pouco de nota. Já vem montada na demo. |
| 10 | **Mini-pausa no tutorial** | Durante o tutorial, a paciência dos clientes para enquanto você está na bancada ou no livro. |
| 11 | **Medalhas** | 10 conquistas (primeiro perfeito, 10 perfeitos, 50 clientes, primeira pizza, pizzaiolo, dia sem queimar, louça brilhando, sempre preparado, cliente de casa, 3 metas). Cada uma dá XP. Pausa → "Conquistas e vestiário". |
| 12 | **Decoração que o cliente comenta** | Com charme de 3 estrelas ou mais, clientes na fila às vezes elogiam a loja e ganham um pouco de paciência. |
| 13 | **Chapéu como prêmio de nível** | Boné (nível 2), chapéu de chef (nível 4) e chapéu dourado (nível 7). Escolhe no vestiário; aparece no retrato do fechamento. Chapéus provisórios até chegarem os modelos do Duet. |
| 14 | **Sons de cozinha mais altos na estação** | Debruçado na bancada, o chiado da chapa e da fritadeira fica alto (som novo da Marin). Faca com "tuc" a cada batida, som novo de virar a carne, de embrulhar e sino novo na porta. |

Também no celular: botão do **livro de receitas** no canto de cima da tela de toque.

## 🔍 Analisar (o Diego decide)
- **Minigame de precisão em cada etapa** (Papa Louie: barra pra parar no ponto certo do molho; Cooking Mama: traçar o corte). Deixa mais "jogo", mas pode cansar no 50º lanche.
- **Cozinha cooperativa local (2 jogadores)** (Overcooked, PlateUp). Muito pedido pelo público, mas é muito trabalho em primeira pessoa e no celular.
- **Layout da cozinha como estratégia** (PlateUp): onde você põe a chapa muda o tempo de cada pedido. A gente já tem o "mover móvel"; falta o jogo recompensar o layout.
- **Pedido por teclado / atalhos de receita** (Cook Serve Delicious). Ótimo no PC, ruim no celular.
- **Críticos e eventos com regra especial** (Good Pizza: o crítico; Kebab Chefs: rush hour). Bom pra variedade a partir do dia 5.
- **Histórias de clientes em capítulos** (Good Pizza, Venba). Dá alma, mas pede texto e arte.
- **Especial da casa criado pelo jogador** (Good Pizza, Papa Louie "Special Recipes"). Combina, mas mexe no sistema de pedidos.
- **Delivery com mapa da cidade** (Cooking Fever, Restaurant Tycoon 2). É o caminho pro modo franquia; depende do mapa do Duet.
- **Higiene e fiscal da vigilância sanitária** (Chef Life, Cooking Simulator). Realista; pode ficar engraçado se for cômico.

## ❌ Recusado
- **Cozinha caótica de propósito** (Overcooked: fogo espalhando, cozinha que se mexe). É o oposto do que o Diego pediu ("um pouco mais calmo").
- **Física realista de ingrediente** (Cooking Simulator: tudo cai, quebra, rola). Bonito no vídeo e frustrante no celular.
- **Energia / vidas e espera paga** (Cooking Fever, Cooking Craze). Padrão de mobile predatório; não combina com jogo cozy.
- **Moedas premium para acelerar** (Cooking Fever). Mesma razão.
- **Combate entre chefs** (Battle Chef Brigade). Fora do estilo.
- **Roguelike que reseta o restaurante todo dia** (PlateUp). Brigaria com o modo império/franquia.

---

## As 10 da pesquisa do Duet (`PESQUISA_20_JOGOS.md`), já separadas

| # | Mecânica (jogos) | Grupo | Por quê |
|---|---|---|---|
| 1 | Pedido que vira conversa, clientes fixos com história (Good Pizza, My Cafe) | ✅ Entra | Já temos os clientes fixos da Marin e falas; falta o pedido "do jeito deles". |
| 2 | Paciência em corações e tipos de cliente (Diner Dash) | ✅ Já tem | Corações em anel em cima da cabeça; anotar devolve um. |
| 3 | Carregar pilha na mão e agir chegando perto (Burger Please!, Pizza Ready!) | 🔍 Analisar | Bom no celular, mas brigaria com a bancada "de verdade" que o Diego acabou de pedir. Pode valer só pra caixas de estoque. |
| 4 | Funcionário que sobe de nível e tem felicidade (Restaurant Tycoon 2, My Cafe) | ✅ Entra | Já sorteamos nome e mania; nível e felicidade são o passo seguinte. |
| 5 | Decoração com efeito de verdade (Cafe Master Story, My Cafe) | ✅ Entra | O charme já existe; falta enfeite perto da estação valer gorjeta/preço. |
| 6 | Delivery com prazo e gorjeta que cai (Supermarket Simulator, Bakery Simulator) | 🔍 Analisar | Depende do mapa da cidade; é a porta pro modo franquia. |
| 7 | Cada tipo de restaurante como capítulo (Eatventure, Idle Restaurant Tycoon) | 🔍 Analisar | Encaixa no "império"; o Diego decide se o jogo vira só restaurante por enquanto. |
| 8 | Restaurante de evento por tempo limitado (Idle Restaurant Tycoon) | 🔍 Analisar | Divertido (barraca de festa junina), mas é coisa de jogo-serviço. |
| 9 | Ganho offline com teto (Eatventure) | ❌ Recusado por ora | Puxa pro idle; o Diego quer o trabalho na mão. Pode voltar no modo franquia. |
| 10 | Rival do outro lado da rua (Good Pizza, Restaurant Empire) | 🔍 Analisar | Já previsto no DESIGN.md; sabotagem tem que ser rara e engraçada. |
