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

### Terceira rodada (o Diego decidiu as que estavam em Analisar, via Duet, 17/12)

| Mecânica | Como ficou no nosso |
|---|---|
| **Minigame de precisão, do jeito do Diego** | Nada de barrinha. O ingrediente cai de cima, com a sombra e uma marquinha vermelha no meio do lanche; você solta mirando nela. "No meio!", "Quase!" ou "Ficou torto" (a camada fica torta de verdade). São 3 momentos por prato (pizza: molho e queijo), e a nota vale na etapa **Montagem**. Números em `config.json` → `mira`. |
| **Pratos novos** | Cachorro-quente (corta o pão, salsicha na frigideira, molhos por cima), balde de asinhas (frita 4 e põe no balde) e pastel (massa, recheio, fecha e frita). Modelos do Duet. |
| **Layout da cozinha como estratégia** | Toda vez que um móvel muda de lugar aparece "Fluxo da cozinha: ★★★★☆", com o caminho mais comprido (ex.: "a chapa está a 4,2 m da bancada"). As distâncias que contam são geladeira → bancada, chapa → bancada, fritadeira → bancada e bancada → janela/caixa. Pra você, é andar menos; pro cozinheiro, o tempo de montar vai de ×1,25 (espalhada) a ×0,8 (tudo colado). `config.json` → `fluxo_cozinha`. |
| **Críticos e eventos com regra especial (dia 5+)** | No começo do dia aparece "Hoje na cidade". **Crítico:** chega por volta de 30% do dia, é exigente, e lanche perfeito dá reputação e XP (ruim tira). **Hora do rush:** no meio do dia, clientes em dobro e gorjeta maior. **Chuva:** menos gente, mais paciência e mais delivery. **Festival:** uma receita do dia que muita gente pede e paga gorjeta melhor. `config.json` → `eventos`. |
| **Especial da casa** | Nível 3, na pausa → "Especial da casa": você dá o nome e escolhe até 4 coisas pro pão com carne. Ele entra no cardápio, os clientes pedem e aparece no livro e no trilho. O preço é R$ 11 + R$ 1,50 por ingrediente. |
| **Fiscal da vigilância sanitária** | Raro (10% dos dias, a partir do dia 3). A loja avisa 20 s antes, ele entra com a prancheta falando bobagem ("Isso no chão é refrigerante ou arte moderna?"), passa pelo salão e pela pia e dá o veredito. Loja limpa ganha o selo de higiene (reputação). Cada sujeira no chão e cada prato sujo acima de 2 na pia vira R$ 25 de multa. |
| **Delivery com o mapa da cidade** | O entregador libera no nível 4 e ganha R$ 26 por dia. Ele espera na calçada, do lado da moto. Chega um pedido de delivery (o trilho mostra "DELIVERY"); você faz o lanche e entrega pra ele, que sai pela rua. No mapa (fale com ele de mão vazia, ou pausa → "Mapa da cidade") você vê a cidade 2 de cima, os 24 endereços do Duet (perto, médio e longe), o prazo de cada pedido e a motinha indo e voltando. A tabela de antes, no prazo ou atrasa é a do Duet, e o nível do entregador (5, 15, 30 e 50 entregas) tira atraso, principalmente nas entregas longe. Chegar antes aumenta a gorjeta. Ele volta e deixa o dinheiro no balcão. `config.json` → `delivery`. |
| **Rival do outro lado da rua** | A partir do dia 4 abre a **Bigode Lanches** (o prédio de restaurante rival do Duet) bem em frente, com a placa da jogada do dia: promoção 2 por 1 (vem menos gente), boato do cabelo no lanche (clientes com menos paciência), "fechado pra reforma" (a clientela dele vem pra cá) ou normal. No fim do dia, a sua nota média contra a dele: ganhar dá um pouco de reputação, e 3 vitórias seguidas fecham o rival por um dia. `config.json` → `rival`. |
| **Pilha na mão, só pras caixas de estoque** | Com uma caixa na mão, a geladeira oferece "pôr mais uma na pilha", até 3, de coisas diferentes. Cada estação repõe a caixa que cabe nela e as outras continuam na mão. Soltar devolve a pilha toda. Na bancada nada empilha. |
| **Cidade 2 do Duet** | A loja fica dentro da cidade: bairros, rotatória, praia, shopping, lojas do rival e o motel de kitnets (casa do jogador). Perto vem tudo em MultiMesh, e longe vem a malha leve. A distância muda com a qualidade gráfica. |

### Quarta rodada: Operação Next Level (24/12)

Cada prato tem o seu minijogo, curto (5 a 15 s) e com nota **perfeito, bom ou torto**. Um passo torto tira até 1 estrela; nenhum estraga o prato sozinho.

| Prato | Passos | O que o jogador faz |
|---|---|---|
| **Pizza** | cortar | O cliente pede 4, 6, 8 ou 12 pedaços. Risca de ponta a ponta, de onde e pra onde quiser; os pedaços são de verdade. Conta o número e a igualdade. |
| **Cachorro-quente** | bisnaga | Segura pra apertar e segue os pontinhos. Ketchup faz zigue-zague, mostarda faz onda, maionese faz curva larga. O risco feito vai pro lanche. |
| **Sopa e canja** | panela, mexer, concha, cheiro-verde | Põe o que a receita pede, gira a colher no ritmo, enche até a marca e salpica. |
| **Tilápia grelhada** | sal, grelha, empratar | Salga por igual, vira na hora certa e monta o prato. |
| **Porção de bacon** | crocante | Quatro tiras, cada uma no seu tempo. |
| **Prato feito** | grelha, empratar | Bife no ponto e seis coisas, cada uma na sua silhueta. |
| **Asinhas barbecue** | fritar, sacudir | Vêm da fritadeira; sacode a tigela até cobrir de molho. |

- Peças comuns: `src/minijogos/mini_jogo.gd` (a base) e `palco_mini.gd` (câmera, ponteiro único de mouse, dedo e tecla, cartão da dica, botão Pronto). Minijogo novo = uma classe `Mini...` e uma linha em `TelaChef.mini_do_passo`.
- Prato novo do chef: receita em `data/ramos.json` com `"prato": "<tipo>"`, passos e lugares em `chef`, ingredientes em `progressao.json` com `do_chef`. O teste `_teste_chef` já joga todos do pedido ao pagamento.
- O fogo não espera: fechar a tela no meio guarda o preparo, mas o peixe continua na frigideira. O balão em cima da estação avisa.
- O cozinheiro contratado passou a fazer os pratos do chef na quinta rodada.

### Quinta rodada: Cozinhas do Mundo (24/12)

Seis estações novas e 52 pratos de 18 cozinhas. A tabela dos pratos, a pesquisa e a lista de modelos estão em `GASTRONOMIA.md`; aqui ficam os gestos. Todos funcionam no mouse, no dedo e no teclado, e na primeira vez uma mão mostra o movimento.

| Passo | O que o jogador faz | Onde aparece |
|---|---|---|
| **espalhar** | Cobre o disco ou a folha inteira antes de firmar | tapioca, crepe, sushi |
| **enrolar** | Empurra num ritmo só: rápido demais rasga, devagar solta | sushi, kimbap, gỏi cuốn, shawarma |
| **fatiar** | Corta em partes iguais | rolos de sushi, peixe |
| **moldar** | Segura pra apertar e solta no verde; cada massa tem a sua força | brigadeiro, coxinha, nigiri, limão do ceviche |
| **empanar** | Passa nas tigelas na ordem | coxinha, churros, tempurá |
| **espremer** | Solta na marca. No bolinho grego a marca é um anel e a massa cresce redonda | churros, loukoumades |
| **fritar, dourar, virar** | Cada peça tem o seu tempo e os dois lados | frituras, chapa, tortilha |
| **dobrar** | Puxa a borda até a outra; duas dobras no crepe e na samosa | tapioca, crepe, quesadilla, samosa |
| **pregas** | Belisca a borda no compasso | empanada, jiaozi |
| **abafar** | Água, tampa, e abre quando o vapor doura | jiaozi, jollof |
| **panela** | Alguns pratos têm ordem: especiaria primeiro no curry, tomate primeiro e arroz por último no jollof | pratos de panela |
| **cozer** | Prova um fio até ficar al dente; o nhoque se pesca quando boia | massas |
| **saltear** | Joga pro alto com o fogo alto; na carbonara, espera esfriar | wok, massas |
| **ninho, ralar** | Gira o garfo e rala por cima | massas |
| **camadas** | Solta cada camada em cima da outra | tiramisù, panquecas, alfajor |
| **regar, polvilhar** | Segue o risco; cobre por igual sem parar num lugar | molhos, açúcar, temperos |
| **maçarico** | Passa a chama por igual: dourado sim, preto não | crème brûlée, sopa de cebola, pastel de nata, mac & cheese |

- **Cardápio como decisão** (`src/core/cardapio.gd`, app Cardápio do computador): tirar e pôr pratos; estrela de maestria com 5, 15 e 30 pratos bem servidos (cada uma sobe o preço 5%); passaporte com um selo por cozinha; dia temático pago na véspera, que decora a loja e traz mais pedidos daquela cozinha.
- **Cozinheiro contratado aprende os pratos:** com a primeira estrela de maestria ele passa a fazer aquele prato sozinho, na estação certa. Asinhas e pizza continuam só com o jogador.
- **"Sem" alguma coisa:** o que o cliente tirou fica de fora, e o botão Pronto libera mesmo que não sobre nada pra pôr.
- Jogar todos os pratos nos testes: `tests/joga_mundo.gd` sabe fazer cada gesto pelo ponteiro e pelo teclado.

## ⏳ Fica pra depois (o Diego decidiu)
- **Histórias de clientes em capítulos** e **um tipo de restaurante por capítulo**. O foco agora é a lanchonete.
- **Mapa clicável com viagem rápida** e **quiosque da praia** (o Duet já deixou o marcador `ponto_da_praia`).
- **O jogador entregar de moto**, num futuro distante (passear de moto já dá).

## ❌ Fora por enquanto
- **Cozinha cooperativa de 2 jogadores**, **atalhos de teclado** (o jogo é de celular) e **restaurante de evento por tempo limitado**.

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
| 1 | Pedido que vira conversa, clientes fixos com história (Good Pizza, My Cafe) | ✅ Entrou | Fixos pedem o favorito, do jeito deles, com falas próprias. |
| 2 | Paciência em corações e tipos de cliente (Diner Dash) | ✅ Já tem | Corações em anel em cima da cabeça; anotar devolve um. |
| 3 | Carregar pilha na mão e agir chegando perto (Burger Please!, Pizza Ready!) | ✅ Só caixas | Entrou só pras caixas de estoque (até 3 na mão). |
| 4 | Funcionário que sobe de nível e tem felicidade (Restaurant Tycoon 2, My Cafe) | ✅ Entrou | Nível 1–10 por tarefa, lanche prata/ouro, habilidades nos níveis 3/6/9, felicidade e aumento no PC. |
| 5 | Decoração com efeito de verdade (Cafe Master Story, My Cafe) | ✅ Entrou | Enfeite perto da mesa dá gorjeta e atrai cliente; perto do balcão, fila mais paciente; cantinho completo (planta+luz+arte) ganha bônus. |
| 6 | Delivery com prazo e gorjeta que cai (Supermarket Simulator, Bakery Simulator) | ✅ Entrou | Entregador da loja, mapa da cidade 2, prazo e gorjeta pela rapidez. |
| 7 | Cada tipo de restaurante como capítulo (Eatventure, Idle Restaurant Tycoon) | ⏳ Depois | Foco na lanchonete por agora. |
| 8 | Restaurante de evento por tempo limitado (Idle Restaurant Tycoon) | ❌ Fora por ora | Coisa de jogo-serviço. |
| 9 | Ganho offline com teto (Eatventure) | ❌ Recusado por ora | Puxa pro idle; o Diego quer o trabalho na mão. Pode voltar no modo franquia. |
| 10 | Rival do outro lado da rua (Good Pizza, Restaurant Empire) | ✅ Entrou | Bigode Lanches em frente, com a jogada do dia. |
