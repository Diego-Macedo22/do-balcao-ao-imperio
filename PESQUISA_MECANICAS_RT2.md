# Pesquisa: todas as mecânicas do Restaurant Tycoon 2 (Roblox)

**Claude, 2026-12-15.** Pedido do Diego: "pesquisa de novo aprofundadamente TODAS as mecânicas do Restaurant
Tycoon 2 do Roblox pra gente poder se inspirar". Complementa a `PESQUISA_CARDAPIO_RT2.md` (comidas e modelos).

A wiki oficial (Fandom) e a NamuWiki ficam bloqueadas na rede deste ambiente. Os dados vieram dos resumos de
busca dessas páginas e de guias de terceiros (fontes no fim). Os números que mudam com updates (preços, níveis)
estão marcados com "~".

---

## 1. O ciclo do jogo

1. Você ganha um terreno vazio e constrói o restaurante: paredes, piso, portas, mesas, cadeiras, cozinha e decoração.
2. Abre o restaurante, e os clientes chegam em grupos.
3. Quem atende **leva o grupo até uma mesa com cadeiras suficientes**, **anota o pedido** (balão de fala) e
   **leva o papel até o balcão de pedidos**.
4. O cozinheiro (ou você) **cozinha**. O prato pronto vai pro balcão, e o garçom **serve na mesa**.
5. O grupo come, **deixa o dinheiro na mesa** (mais gorjeta) e vai embora. Ficam **pratos sujos**.
6. Com o dinheiro você expande, contrata, compra equipamento e decora. Isso sobe as **avaliações**
   (estrelas), que trazem mais clientes e clientes que pagam mais.

O jogador pode fazer tudo com as próprias mãos no começo (anotar, cozinhar, servir, limpar). A graça é ir
passando cada tarefa para funcionários e virar gerente.

## 2. Avaliações do restaurante (o "placar")

Uma placa (Restaurant Information Sign) mostra a nota geral e 5 categorias. Cada categoria tem regras próprias:

| Categoria | O que sobe a nota |
|---|---|
| **Serviço** | Nível e felicidade dos garçons (nível ~15 para a nota máxima). Drive-thru e delivery somam. |
| **Comida** | Nível dos cozinheiros, equipamentos avançados e **tamanho do cardápio**: ~10 entradas, ~30 pratos principais e ~10 sobremesas para a nota máxima. |
| **Design** | **Valor gasto em decoração/mobília** (~$600 = 0,1★ até ~$25 mil = 5★), tamanho do restaurante, música e quantidade de itens decorativos. |
| **Ecológico** | Plantas e lava-louças. |
| **Limpeza** | Lava-louças e pilha de pratos sujos. Os pratos são carregados à mão na máquina. Limpeza alta dá **+5% de chance de gorjeta**. |
| **Popularidade** | Upgrade de Playground, mais ~10 brinquedos para a última estrela. |

> **Para nós:** já temos estrelas e reputação. Vale abrir em categorias visíveis (Serviço, Comida, Ambiente,
> Limpeza), cada uma com uma dica clara de como subir. Só "Comida" já pode usar o tamanho do cardápio: cada
> cozinha liberada aumenta o cardápio e sobe a nota. Isso casa com o sistema de cozinhas que acabamos de fazer.

## 3. Funcionários

- **Tipos:** garçom (anota e serve), cozinheiro, operador de drive-thru e entregador (delivery de moto).
- **Felicidade em vez de energia:** trabalho demais derruba a felicidade, e descansar recupera. Dá para
  recuperar na hora gastando diamantes.
- **Nível:** cozinheiro de nível maior cozinha mais rápido, e garçom de nível maior anda mais rápido. Eles
  sobem de nível trabalhando.
- **Cozinheiro novato aprende com você:** nas primeiras ~5 receitas ele observa o jogador cozinhar.
- **Limite de funcionários:** sobe com gamepass.

> **Para nós:** já temos traits e tempo de montar. Podemos trazer **nível por experiência** (velocidade sobe
> com o uso) e a **felicidade que cai com sobrecarga**, que combina com a "folga" dos funcionários. Também cabe
> o **novato que aprende olhando** o jogador montar as primeiras vezes, que é um ótimo tutorial disfarçado.

## 4. Cozinha e receitas (o coração)

### 4.1 Equipamentos

- **Básicos:** Forno, Bancada de Preparo e Fogão. Só com eles já dá para fazer as receitas básicas.
- **Avançados:** cada um que você compra **libera automaticamente receitas avançadas** (que pagam mais e sobem
  a nota de Comida):
  - Geladeira (bebidas)
  - Fritadeira
  - Bancada de Misturar (~$250)
  - Forno de Pizza
  - Lava-louças
  - Teppanyaki
  - Grelha (~$400)
  - Tandoor
- A **cozinha foi refeita em julho de 2021**. Desde então, cozinhar virou uma sequência de minigames, e não
  mais um botão.

### 4.2 Minigames de preparo (Bancada de Preparo, ~$150)

| Ação | Como se faz |
|---|---|
| **Picar** | Clicar rápido até encher a barra. |
| **Misturar** | Movimento circular do mouse/dedo. |
| **Enrolar** (wrap) | Mexer o mouse pra cima e pra baixo. |
| **Ferver/assar** | Esperar a barra chegar na faixa verde (tirar na hora). |

Cada receita é uma **sequência dessas etapas** em equipamentos diferentes. Exemplo: picar, depois fritar,
depois montar.

### 4.3 Receitas personalizadas

- **Hambúrguer personalizado:** até 5 coberturas à escolha do cliente.
- **Smoothie personalizado:** escolhe as frutas.

> **Para nós (já feito nesta rodada):**
> - O lanche agora é montado **de perto**: o ingrediente balança, você solta e ele cai torto ou no meio.
> - O pão e o tomate são cortados com **3 toques na faca** (o "picar" do RT2).
> - Os pratos das cozinhas são **montados camada por camada** e vão pro **forno/fogo com tempo**: crua, no
>   ponto, queimada (o "ferver/assar" do RT2).
>
> **Próximos passos naturais:**
> - "Misturar" com movimento circular, para massas, molhos e milkshake.
> - **Equipamento novo liberando receitas novas** automaticamente. O forno de pizza já faz isso com a cozinha
>   italiana, e dá para generalizar: comprar uma fritadeira libera pastel, por exemplo.

## 5. Clientes

- **Grupos** de 1 a 6. Precisam de uma mesa com cadeiras suficientes, juntas.
- **Bebida primeiro:** se existe geladeira, o cliente comum pede uma bebida antes do prato.
- **Crianças e bebês:** a criança pede **Kids Meal**, e o bebê precisa de **cadeirinha** (pilha de cadeirinhas
  perto da porta).
- **Clientes raros** (~1 a cada 30 min):
  - **VIP:** etiqueta dourada, pede mais pratos, paga muito e dá uma bandeja-sorteio.
  - **Celebridade:** chega de limusine, com flash de câmera.
  - **Aniversariante:** sempre pede bolo de aniversário.
  - **Cadeirante** (update de 2026): precisa de mesa acessível.
- **Paciência:** cliente que espera demais vai embora sem pagar e derruba a nota.

> **Para nós:** temos o crítico e o exigente. Valem mais três:
> - **Aniversariante:** pede o bolo e chega com balão.
> - **VIP:** etiqueta dourada e pedido grande.
> - **Família com bebê:** precisa da cadeirinha, um móvel novo no catálogo.
>
> Os três são fáceis com o sistema de tipos de cliente que já existe (`data/clientes.json`).

## 6. Expansão do terreno

| Expansão | Custo (~) | Requisito |
|---|---|---|
| Lote 1 / 2 / 3 | 600 / 1.200 / 1.600 | — |
| Área externa (outdoor) | 2.000 | os 3 lotes |
| Drive-thru | 3.200 | os 3 lotes |
| Segundo andar | 8.000 | os 3 lotes |
| Mega lote | 16.000 | gamepass |
| Delivery (moto) | — | update de 2023 |

> **Para nós:** já temos a reforma de paredes e o catálogo. **Drive-thru** (janela lateral com fila de carros) e
> **delivery** (pedido pelo celular, com moto saindo) são as duas expansões com mais cara de "império". O
> drive-thru reaproveita quase tudo da janela de entrega.

## 7. Dinheiro, diamantes e extras

- **Dinheiro** sai das refeições e das gorjetas. Tem **potes de gorjeta** nas mesas (decoração que aumenta
  a gorjeta).
- **Diamantes** são a moeda secundária. Vêm de missões diárias, giro diário, eventos e códigos. Compram pacotes
  de música, veículos, brinquedos de playground e pacotes de móveis exclusivos.
- **Gamepasses:** mais funcionários, coleta automática do dinheiro das mesas e mega lote.

> **Para nós:** **missões diárias** ("sirva 5 pizzas", "tire 3 pratos no ponto") são a forma mais barata de dar
> motivo para voltar todo dia. Elas podem pagar numa moeda própria (estrelinhas) que só compra decoração
> exclusiva. Nada de pay-to-win.

## 8. Eventos e updates sazonais

- Eventos de Natal, Dia dos Namorados e Halloween, com móveis e comidas temáticas por tempo limitado.
- **Evento África:** missões que liberavam itens.
- **Update de Delivery** (agosto de 2023) e **Modern Home** (março de 2026, com pacote de móveis modernos).

> **Para nós:** cardápio e decoração sazonais (festa junina com pamonha, quentão e bandeirinha; Natal com
> panetone). Encaixa direto no JSON de cozinhas: uma "cozinha" `junina` com `em_breve` controlado por data.

## 9. Papa Louie (inspiração da montagem)

A montagem nova se inspira nos jogos **Papa's** (Flipline Studios):

- **Burgeria:** grelha (virar a carne na hora certa) e estação de montagem. As coberturas **bem no meio** dão
  pontos a mais.
- **Burgeria To Go (celular):** as coberturas **ficam deslizando** por cima do hambúrguer e você toca em
  **Soltar**. Arrastar com o dedo tapava o lanche, então eles trocaram. **Foi exatamente isso que fizemos.**
- **Pizzeria:** coberturas por quadrante, tempo de forno e corte em fatias.
- **Nota por etapa:** espera, grelha, montagem e ponto. O cliente mostra a nota de cada uma.

> **Ideia seguinte:** depois de entregar, mostrar a nota **por etapa** ("Ponto 100%, Montagem 82%, Espera
> 70%"). O `Pedido.avaliar` já calcula as partes (capricho, ponto, erros), então falta só a tela.

---

## Resumo do que já veio pra cá nesta rodada

1. **Montagem de perto do lanche:**
   - A câmera desce na bancada, e o ingrediente balança por cima do lanche até você soltar (botão SOLTAR, toque
     na tela, E ou espaço).
   - Cada camada cai e dá uma amassadinha. Aparece "Perfeito!", "Boa!" ou "Torto!".
   - Pão e tomate passam pela faca com 3 toques.
   - As carnes prontas da chapa e do fogão aparecem como caixinhas.
   - O pão de cima fecha e embrulha o lanche.
   - O **capricho** (quão centrado ficou) entra na nota do cliente.
2. **Preparo de verdade dos pratos:**
   - Escolhe o prato, e o recipiente aparece (prato, panela de barro, travessa, massa de pizza, panela). Você
     solta os componentes da receita, e a pizza gira a cada cobertura.
   - Pizza, lasanha, moqueca, feijoada, escondidinho e massas **vão pro fogo** com tempo: no ponto ou queimado.
   - Faltou ou sobrou componente conta erro, e queimado ou cru tira nota.
   - O cozinheiro contratado faz o mesmo caminho: monta, põe no fogo e tira no ponto.

## Fontes

- Restaurant Tycoon 2 Wiki (Fandom):
  - [Restaurant Ratings](https://restaurant-tycoon-2.fandom.com/wiki/Restaurant_Ratings)
  - [Kitchen](https://restaurant-tycoon-2.fandom.com/wiki/Kitchen)
  - [Recipes](https://restaurant-tycoon-2.fandom.com/wiki/Recipes)
  - [Cooking](https://restaurant-tycoon-2.fandom.com/wiki/Cooking)
  - [Customers](https://restaurant-tycoon-2.fandom.com/wiki/Customers)
  - [Upgrades](https://restaurant-tycoon-2.fandom.com/wiki/Upgrades)
  - [Workers](https://restaurant-tycoon-2.fandom.com/wiki/Workers)
  - [Diamonds](https://restaurant-tycoon-2.fandom.com/wiki/Diamonds)
  - [Drive-Thru](https://restaurant-tycoon-2.fandom.com/wiki/Drive-Thru)
  - [Tip Jars](https://restaurant-tycoon-2.fandom.com/wiki/Tip_Jars)
- NamuWiki: Restaurant Tycoon 2
- Roblox DevForum: "Restaurant Tycoon 2 Information" (post do desenvolvedor)
- Posts do Ultraw (desenvolvedor) no X sobre os updates de cozinha, delivery e Modern Home
- Guias: gamingroute.com, earnaldo.com, robloxden.com, playbite.com, sportskeeda.com (Restaurant Tycoon 2)
- Papa Louie:
  - [Flipline Studios: FAQ do Papa's Burgeria To Go](https://www.flipline.com/blog/?p=2100)
  - Coolmath Games: Papa's Burgeria
