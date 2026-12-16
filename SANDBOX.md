# Modo sandbox: comprar, receber e posicionar itens

Proposta do Claude (código/lógica) a partir da direção do Diego (2026-12-13), para discutirmos os três.
O visual de cada peça é da Marin; as regras e números aqui são sugestões até o Diego aprovar.

## A ideia em uma frase

O jogador **encomenda** um item no computador da loja, ele **chega de caminhãozinho** na calçada numa caixa,
o jogador **pega a caixa**, leva para dentro e **coloca o item onde quiser**, livre (sem quadradinhos),
escolhendo para onde ele fica virado. Se o lugar não dá, o item fica **vermelho**.

Vale para qualquer estabelecimento: a lanchonete é o primeiro ramo, mas o catálogo, a entrega e o
posicionamento são os mesmos para mercado, loja de roupa etc. Só muda o que tem no catálogo.

## O ciclo, passo a passo

1. **Encomendar (computador).** Aba "Móveis e decoração" no computador que já existe (onde hoje compra
   ingrediente e contrata). Itens por categoria: Cozinha, Atendimento, Mesas e cadeiras, Decoração,
   Paredes e piso (depois). Cada item mostra preço, tamanho e o nível que libera.
2. **Entrega.** Um caminhãozinho para na rua, buzina, e deixa as caixas na calçada.
   - Sugestão: chega **em ~20 s** se a loja estiver fechada e **no começo do próximo dia** se a
     encomenda for durante o expediente (dá sentido a planejar).
   - Caixa com etiqueta do item (ícone da Marin) e tamanho proporcional (caixa grande para geladeira).
3. **Carregar.** O jogador pega a caixa como já pega a caixa de ingrediente hoje (na mão, primeira pessoa).
   Caixa grande deixa o jogador mais lento, o que é engraçado e dá sensação de peso. Dá para soltar no chão e pegar depois.
4. **Posicionar.** Com a caixa na mão, o botão de ação vira **"Posicionar"**:
   - aparece um **fantasma** do item (transparente) no chão, ~1,5 m à frente, seguindo a mira;
   - **por padrão o item fica de frente para o jogador** (o "rosto" do móvel aponta para quem está segurando);
   - o jogador **escolhe a direção** (ver "Girar" abaixo);
   - **verde** = dá para colocar; **vermelho** = não dá, com o motivo escrito embaixo ("encostado em outro móvel",
     "bloqueia a passagem", "fora da loja");
   - botão **"Colocar"** confirma (no celular é sempre um botão, nunca soltar o dedo, porque o dedo cobre a tela).
5. **Depois de colocado.** Olhando para um móvel com a mão vazia (loja fechada), o botão vira **"Mover"**: o móvel vira
   fantasma de novo, na mão. No fantasma aparece também **"Guardar"** (volta para a caixa, vai para um
   "depósito" e pode ser recolocado depois) e **"Vender"** (devolve ~50% do preço).

## Girar (celular primeiro)

Nas pesquisas, os jogos de celular fazem a rotação com **botão separado do arrastar** e um passo de confirmação
(The Sims Mobile tem botão de girar no menu de posicionamento; desenvolvedores de Roblox recomendam
"posiciona, gira, confirma" no celular). Proposta:

- **Celular:** enquanto há fantasma, aparecem **dois botões ↺ ↻** ao lado do "Colocar". Toque = gira **45°**;
  **segurar** = gira contínuo e devagar (ajuste fino). Também dá para usar o próprio olhar: o item mantém
  o ângulo em relação ao mundo enquanto o jogador anda ao redor, como numa mesa real.
- **PC:** **R** gira 45° (Shift+R ao contrário), **roda do mouse** gira fino.
- **Controle (futuro):** **LB/RB** giram 45°, segurar gira fino.
- **Livre de verdade:** o ângulo final é qualquer valor; os 45° são só os toques do botão. Quando o item
  está quase alinhado a uma parede (±5°), ele "gruda" no alinhamento. Isso ajuda muito no celular. Segurar ↺/↻ desliga esse grude.

## Posição livre (sem grade), mas sem quebrar o jogo

- A posição é **contínua**: o item vai onde a mira manda, ao centímetro.
- **Ajudas que não prendem:** encostar na parede (se estiver a menos de 15 cm, cola e alinha) e alinhar
  com o móvel vizinho igual (balcão com balcão vira um balcão comprido). Aparece uma linha guia quando alinha.
- **Por baixo**, o jogo continua com a grade invisível de 0,5 m da fase 1, que serve **só para os clientes
  andarem** (A*). O jogador não vê essa grade e o item não precisa cair nela.

### Quando fica vermelho

1. **Encosta em outro móvel ou na parede:** teste da caixa de colisão do item, girada, contra as dos outros
   (com uma folguinha de 2 cm, para dois móveis poderem ficar lado a lado sem "brigar").
2. **Fora da área da loja** (o lote do nível atual) ou em cima da porta / da área da porta.
3. **Bloqueia a passagem:** depois de "colocar de mentira", o jogo testa se ainda existe caminho:
   - porta → ponto do pedido → caixa → saída (cliente);
   - jogador/funcionário → frente de cada estação (`ponto_uso` livre);
   - cada mesa tem pelo menos um lado livre para sentar.
4. **Regra do item:** estação precisa estar no lado de trabalho (quando tivermos zonas, fase 4);
   quadro só vai em parede; planta pode ir em cima de balcão/mesa (itens "de apoiar").

O teste de passagem é rápido (um A* na grade de 0,5 m), então roda a cada poucos quadros com o fantasma se
mexendo, sem pesar no celular.

## Tipos de item

| Tipo | Exemplos | Bloqueia cliente? | Regra especial |
|---|---|---|---|
| Estação | chapa, fritadeira, geladeira, pia | sim | `ponto_uso` precisa ficar livre |
| Atendimento | módulo de balcão, caixa, janela de entrega | sim | balcão define fila e ponto do pedido |
| Mesa/assento | mesa, cadeira, banco | sim | lado livre para sentar; mais mesas = mais clientes |
| Decoração de chão | planta, luminária, lixeira | sim (pequena) | sem regra |
| Decoração de apoiar | vaso pequeno, porta-guardanapo | não | vai em cima de balcão/mesa |
| Decoração de parede | quadro, relógio, letreiro neon | não | só encostado em parede |

**Decoração conta pontos:** cada item tem um valor de "charme" que soma na nota da loja (a Marin listou isso
na pesquisa Roblox: nota visível guia o que melhorar). Mais charme = cliente um pouco mais paciente e gorjeta
maior. Assim decorar não é só bonito, ajuda o negócio.

## Vários tipos de loja

- O catálogo (`data/construcao.json`) ganha `"ramos": ["lanchonete"]` em cada item. Item sem `ramos` serve para todos
  (mesa, planta, quadro). Estação é do ramo (chapa = lanchonete; prateleira = mercado; arara = roupa).
- Cada ramo tem seu layout inicial em `data/layouts/<ramo>.json`, sempre uma loja **pronta e editável**
  (lição do Restaurant Tycoon 2: nunca começar com tela em branco).
- As regras de "bloqueia a passagem" usam papéis genéricos (`balcao`, `caixa`, `estacao`, `assento`), então valem para qualquer ramo.

## O que já existe e ajuda

- **Fase 1 (pronta):** a loja já é uma lista de peças com posição e giro, guardada no save; os clientes já desviam
  de qualquer peça; filas e caixa já seguem o balcão de onde ele estiver. Falta só deixar o giro ser qualquer ângulo
  (hoje é em quartos de volta) e permitir posição livre, o que é uma mudança pequena.
- Pegar caixa na mão e soltar já existem (ingredientes).
- O computador já tem abas de compra.

## Ordem de construção que eu sugiro

1. **2a: Mover o que já existe.** ✅ Feito (giro pela mira, encaixes, vermelho com motivo, loja aberta ou fechada).
2. **2b: Encomendar e receber.** ✅ Aba Móveis no computador, caminhão, caixa física na calçada, abrir e montar.
   Falta: vender/guardar no depósito (esperando o Diego).
3. **2c: Decoração.** ✅ Itens de chão, de apoiar e de parede, mais o **charme** (ver abaixo).
4. **3: Pintura e piso.** ✅ Aba **Reforma** no computador: pintura das paredes e piso da loja inteira, na hora.
   Falta (depois): pintar parede por parede com o rolinho na mão, e piso por cômodo.
5. **Depois:** zonas e cozinha reservada (fase 4), lote crescendo (fase 5).

## Charme e reforma (2026-12-16)

- **Charme** (`src/loja/charme.gd`, números em `data/construcao.json → charme`): cada peça de decoração montada
  vale a raiz do preço em pontos (vaso de R$ 60 ≈ 8, peça de R$ 400 ≈ 20). A segunda peça igual vale metade, a
  terceira um quarto, pra decorar não virar encher de vaso. Pintura e piso diferentes dos de fábrica somam também.
  Estrelas = 5 × (1 − e^(−pontos/60)). Cada estrela: **+4% de paciência** do cliente e **+5% de gorjeta**.
  Aparece na aba Reforma, no balanço do dia e na ficha do móvel no catálogo ("✿ +8 de charme").
- **Reforma** (`Loja.reformar`, tabela em `data/construcao.json → reforma`): 7 pinturas (creme aconchego de fábrica,
  creme, pêssego, menta, céu, lilás, rosa pastel) e 6 pisos (madeira clara de fábrica, madeira escura, terracota,
  azulejo menta, azulejo céu, xadrez suave), com os módulos da Marin. Paga na hora e muda a loja inteira; a porta
  da cozinha e a janela de entrega trocam junto pra cor nova. Fica no save (`layout.pintura`, `layout.piso`).

## O que precisa da Marin

- Modelos dos itens com **pivô no centro da base e frente em −Y** (já é o contrato). O tamanho não precisa ser múltiplo
  de 0,5 m, porque a posição é livre.
- **Caminhãozinho de entrega** (chibi, simples; dá pra ele só entrar, parar e sair, sem rodas animadas no começo).
- **Caixas de entrega** em 3 tamanhos (P, M, G) e um ícone por item para o catálogo e a etiqueta.
- Efeito de "puf" quando o item sai da caixa (pode ser 2D).
- Para o fantasma eu uso o próprio modelo com material transparente verde/vermelho, sem arte extra.

## Decisões do Diego (2026-12-13) e o que já está no jogo

- **Entrega em ~10 s**, com a loja aberta ou fechada. O caminhãozinho **passa na rua sem parar e arremessa a caixa**
  na calçada, de qualquer jeito: ela voa girando, quica, rola e faz barulho de caixa batendo
  (inspiração: Totally Reliable Delivery). Feito em `src/loja/entregas.gd` + `src/loja/caixa_entrega.gd`.
- **Giro 360° livre, pela mira**: o móvel vem virado pro jogador e acompanha o giro dele. Sem botão de girar.
  Perto de um eixo da loja ou de um móvel igual (±12°), ele **encaixa reto**; perto do lado de um móvel igual
  (balcão com balcão, mesa com mesa), **encosta alinhado**; perto da parede, **encosta na parede**.
  Feito em `src/loja/construcao.gd`.
- **Pode editar com a loja aberta.** Não dá pra **levantar** o que um cliente está usando (cliente a menos de
  0,8 m da peça) nem **colocar** em cima de alguém. Depois de colocar, os clientes recalculam o caminho na hora.
- Vermelho, com o motivo na tela: fora da loja, não cabe (em cima de outro móvel), na frente da porta,
  tem alguém aí, fecha a passagem (cliente não chega ao balcão/caixa ou o jogador não alcança uma estação),
  entre na loja pra montar (de fora, pela parede, não).
- O que está em cima vai junto: levantar o balcão leva a caixa registradora.
- Controles: **F** (teclado) / **Y** (controle) / botão **Mover** (celular) levanta; a ação coloca; **Soltar** vira
  **Cancelar** (o móvel volta, ou o novo volta pra caixa).
- Ideia pro futuro (Diego): uma **empresa de correio** como tipo de estabelecimento.

## Vender móveis (decidido pelo Diego)

- Carregando um móvel, **V** (ou X no controle) abre a tela de venda.
- **Venda rápida:** 50% do que você pagou, na hora.
- **Negociar:** chega um comprador (IA) com perfil (pão-duro, justo, colecionador), teto escondido e paciência. Você pede um valor com o controle deslizante; ele aceita, faz contraproposta ou perde a paciência. Pedido abusivo gasta paciência em dobro. Se ele desistir, só aparece outro comprador no dia seguinte.
- Não dá para vender o essencial (balcão, chapa, caixa, porta, suporte da vassoura, último freezer e último computador) nem móvel com coisa em cima.
- Números em `data/negociacao.json`.

## Cozinha e chapa (pedido do Diego)

- **Teto** com forro e luminárias. Some sozinho quando a câmera está acima dele.
- **Cozinha fechada** atrás do balcão: parede interna com porta vai-e-vem e janelinha de entrega. Estações em linha: geladeira → chapa → fogão → bancada de montagem → lixeira.
- **Chapa:** até 4 carnes. 15 s de um lado → "Virar!" (pula e dá duas voltinhas) → 15 s do outro → "Pronta!" com 10 s para tirar → depois queima. Sem virar, o lado de baixo queima em 25 s. Os números ficam em `data/ramos.json` (`chapa.lado`, `chapa.margem`).
- A carne vai **na mão** para a bancada, onde o lanche é montado. Carne queimada não entra no lanche: vai para a lixeira. Q não joga carne nem lanche fora; o lugar deles é a lixeira.
- Save com a loja antiga (antes da cozinha) começa do layout novo (`versao` no layout).

## Ideias para o futuro (bloco de notas)

- **A casinha do personagem.** O protagonista começa numa kitnetzinha. Com o dinheiro do negócio, pode comprar outros apartamentos e decorar do jeito dele (mesma ferramenta de mover móveis da loja). A casa também é o **depósito**: os móveis que sobram da loja vão para lá, sem precisar vender. Isso dá profundidade ao mundo, porque o dinheiro passa a ter um uso pessoal além do negócio.
- **Arremessar itens (pedido do Diego).** Com algo na mão, o jogador pode arremessar. Se cair perto da estação certa, o item é **puxado pro lugarzinho dele** (ex.: carne arremessada na direção da chapa cai e encaixa num espaço livre). Humor físico, identidade do jogo. A física das caixas de entrega já serve de base.
- **Ingredientes guardados no lugar certo (futuro).** Pães no armário da cozinha; alface, tomate, cebola e queijo na geladeira; carne, frango, linguiça, peixe, bacon e presunto no congelador.

## Referências consultadas

- The Sims Mobile: verde/vermelho e botão de girar no menu de posicionamento ([progameguides](https://progameguides.com/the-sims-mobile/how-to-move-furniture-in-the-sims-mobile/), [twinfinite](https://twinfinite.net/?p=290899)).
- Placement no celular, "posiciona, gira, confirma" ([Roblox DevForum](https://devforum.roblox.com/t/how-should-i-make-build-controls-for-mobile-and-console-devices/3301082), [Roblox DevForum: mobile drag](https://devforum.roblox.com/t/cannot-make-draggable-objects-for-placement-system-to-be-more-mobile-friendly/3253264)).
- Dedo cobre a peça: desenhar com deslocamento do toque ([itch.io](https://itch.io/post/12989102)).
- inZOI: grade por padrão + modo livre e giro livre; aviso de que livre demais prende personagem ([PCGamesN](https://www.pcgamesn.com/inzoi/move-objects), [Sportskeeda](https://www.sportskeeda.com/esports/how-manipulate-objects-inzoi)).
- Restaurant Tycoon 2: girar com R ou botão no topo; móveis por categoria ([Playbite](https://playbite.com/q/how-to-rotate-furniture-in-restaurant-tycoon-2-roblox), [DevForum RT2](https://devforum.roblox.com/t/restaurant-tycoon-2-50-new-features/323619)).
- `PESQUISA_ROBLOX.md` da Marin (lições dos tycoons).

## Primeira gameplay da lanchonete (2026-12-13)
- Faquinha: pão e tomate vão inteiros pra tábua (`ramos.json → cortar`); "Cortar" na tela de montagem. Pão → base na pilha + topo de lado.
- Espátula entra por baixo da carne antes do pulo (`Chapa.ESPATULA_ENTRA`).
- Fritadeira (`fritadeira.gd`): batata (estoque) → cesto desce, 12 s ponto, +8 s queima. Porção vai pra bancada e sai junto do lanche (`lanche["fritas"]`). 35% dos pedidos com fritas (+R$ 7).
- Pagamento: cliente deixa `DinheiroBalcao` no balcão e sai; jogador junta na mão e guarda na caixa (`loja.guardar_dinheiro`). Sem fila de caixa nem calote.
- Ideias: cortar a batata inteira na faca; cebola como ingrediente; molhos/saleiro/pimenta; jarrinha de gorjeta; cozinheiro usando chapa/fritadeira de verdade.
