# Primeiro dia, aulas da família e curva de dificuldade

**Claude, 26/12/2026 (0.7.0).** Pedido do Diego: "quero sentir que o jogo está me ensinando a jogar". Este arquivo é o mapa do que existe, onde mexer e o que foi medido. A pesquisa que embasou está em `PESQUISA_APRENDIZADO.md`.

## O que estava errado

- O relógio andava enquanto o jogador lia: o dia 1 tinha 240 s, com o tutorial dentro.
- O primeiro cliente já era um estranho com pedido sorteado, que podia vir com batata, bebida ou "sem tomate".
- O tutorial era texto. Dentro da bancada, onde quase tudo acontece, não havia ajuda.
- A primeira carne queimava enquanto se lia o cartão, e lanche errado custava reputação.
- Limpeza nunca era ensinada. Rival, fiscal e contratação chegavam nos dias 2 e 3.

A paciência dos clientes já era longa (180 s). O aperto vinha de tudo acontecer junto num dia curto.

## O primeiro dia

O relógio espera durante as aulas: cada capítulo só anda até uma hora certa (`hora` em `data/familia.json`), e só entra quem o professor chama.

| Capítulo | O que se aprende |
|---|---|
| **Cozinha** | andar e olhar, a bancada, a chapa, o balcão, abrir a porta |
| **Mãe** (Burger) | anotar, pão, faca, chapa, virar, tirar no ponto, montar, embrulhar, entregar, receber, guardar na caixa |
| **Vó Cida** (X-Burger) | um ingrediente a mais, servir na mesa, recolher o prato, lavar a louça |
| **Tio Jorge** (Burger) | fazer sozinho (a ajuda volta se travar 13 s) e varrer as migalhas |
| **A cozinha é sua!** | o resto do dia, com no máximo dois clientes juntos |

No fim do dia a família deixa um bilhete, com uma dica do erro que mais apareceu.

## Os dias seguintes

No máximo uma lição nova por dia, e só depois de o jogador ter praticado (clientes servidos, não só calendário).

| Quem | A partir de | Ensina |
|---|---|---|
| **Primo Rafa** | dia 2 e 5 atendidos | X-Salada: mais ingredientes e o tomate na faca |
| **Prima Luna** | dia 3 e 9 atendidos | pedido "sem" |
| **Theo, o sobrinho** | dia 3, 13 atendidos e uma fritadeira | batata frita e pedido com acompanhamento |

Nenhum cliente pede o que ainda não foi ensinado. Bebida e extra entram uma novidade por vez. Rival, fiscal, dias especiais e eventos da rua (a excursão da escola entrava inteira no dia 2) esperam 16 atendidos e a aula do "sem". Do dia 4 em diante a família volta às vezes como freguesa. Receita nova, em qualquer carreira, ganha a mão que demonstra na bancada até ser servida bem uma vez.

## Como cada passo funciona

- **Cartão** com o rosto de quem ensina, título, uma frase, a animação do gesto com o controle certo (tecla ou botão da tela) e "Já sei, pular". Não tem botão de continuar: o passo acaba quando o jogador faz.
- **Na cena:** o objeto aceso, um anel no chão, a seta, e no celular uma mão em cima do botão.
- **Na bancada:** um balão e a mão mostrando de onde pra onde.
- O passo é lido do estado da cozinha, então dá pra fazer fora de ordem, errar e refazer.

## Erros que ensinam

| Erro | O que acontece |
|---|---|
| Ingrediente errado | volta pro pote: "Esse ingrediente não faz parte deste pedido." |
| Recheio antes do pão | "Experimente colocar o pão primeiro." |
| Embrulhar faltando algo | "Falta um ingrediente: carne!" ou "O pedido precisa de mais uma etapa: batata frita." |
| Mexer na carne cedo | "A carne ainda precisa cozinhar" |
| Lanche trocado | "Este lanche é do pedido #2." |

Numa aula o erro nunca entra no lanche, a comida não queima, e a família nunca dá nota menor que 4. Depois das aulas, quem está aprendendo é avisado na primeira vez e pode insistir. Com prática, o aviso some e o erro pesa o normal.

## Ritmo e dificuldade

`Ritmo` mede a experiência de 0 a 1: clientes servidos 45%, receitas dominadas 25%, dias 15%, nível 15%. Doze dias parado contam 0,15.

| | Antes | Começando | Com prática |
|---|---|---|---|
| Duração do dia | 240 s | 432 s | 360 s |
| Clientes ao mesmo tempo | o que a loja aguenta | 2 | o que a loja aguenta |
| Paciência | 1× | 1,5× | 1,15× |
| Comida pronta no fogo | 1× | 2× | 1× |
| Peso do erro na nota | 1× | 0,45× | 1× |

- Pedido comprido ganha 5% de paciência por etapa além da terceira. Receita nunca feita ganha 20%.
- O intervalo entre clientes, entregas e sujeira estica junto com o dia: dia maior não traz mais pedidos nem mais conta. Aluguel, luz e salário já eram por dia.
- **Dia ruim** (nota média abaixo de 3,4, ou um quarto dos clientes esperando além da paciência): o seguinte vem mais calmo. Dia bom devolve o movimento.
- **Relaxado, Normal, Desafiador:** na carreira nova e em Idioma e acessibilidade. Mexe em duração, movimento, paciência e folga do fogo.
- **Freguês apressado** (tipo que já existia) só aparece depois do primeiro dia. Perto de fechar, quem está começando termina quem já entrou antes de receber mais gente.
- Save antigo e "Já sei jogar" entram direto na coluna "Com prática".

## Rever e pular

- Carreira nova: **Quero aprender** ou **Já sei jogar**.
- **Já sei, pular** no cartão, a qualquer hora. O movimento continua de iniciante.
- Como jogar (H ou pausa) → **Aulas da família**: refaz qualquer aula. A visita entra quando a loja está aberta e vazia.

## Onde mexer

| Quero | Arquivo |
|---|---|
| Quem vem, quando, que receita | `data/familia.json` |
| Os números do ritmo | `data/config.json`, bloco `ritmo` |
| Falas, cartões, erros, bilhetes | `data/textos/familia_{ptbr,en,es}.json` |
| Matrícula, visitas, o que pode ser pedido | `src/core/escola.gd` |
| Duração, movimento, paciência | `src/core/ritmo.gd` |
| O próximo passo e o que está errado | `src/ui/guia_pedido.gd` |
| O cartão e os capítulos | `src/ui/professor.gd`, `demo_passo.gd`, `realce_objeto.gd` |
| A mão dentro da bancada | `src/ui/guia_bancada.gd` |

Os corpos da família são modelos que já existiam, repintados na hora pra bater com o retrato (`tinta` em `familia.json`).

## O que foi medido

`tests/teste_primeiro_dia.tscn` joga a carreira nova com um robô que nunca jogou: só faz o que o professor manda, erra de propósito e depois atende devagar, um lanche por vez. É mais lento que uma pessoa atenta, porque nunca adianta dois pedidos juntos.

| Dia | Atendidos | Juntos, no máximo | Menor paciência que sobrou | Nota média | Aula |
|---|---|---|---|---|---|
| 1 | 8 | 2 | 67% | 5,0 | mãe, vó, tio |
| 2 | 8 | 2 | passou 27% | 5,0 | Rafa |
| 3 | 9 | 3 | passou 23% | 5,0 | Luna |
| 4 | 9 | 4 | passou 166% | 4,9 | Theo |
| 5 | 8 | 4 | passou 70% | 4,7 | nenhuma |
| 6 | 9 | 4 | passou 100% | 4,7 | nenhuma |

Neste jogo quem espera demais não vai embora: fica zangado e a nota de espera cai. "Passou 27%" é o cliente que mais esperou no dia. Os números variam um pouco a cada rodada.

As aulas terminam com cerca de 40% do dia usado, então sobra mais de metade pra praticar.

Partes do teste: `-- contas`, `-- telas`, `-- novato`, `-- experiente`. Use `--fixed-fps 30` pra rodar rápido.

## Entrada na loja • 02/01/2027

O Dia 1 abre na câmera inclinada depois que o ramo posiciona o avatar, inclusive na transição da reforma. Na lanchonete, a câmera olha pelo corredor entre balcão e cozinha. X ou o botão dos olhos volta à primeira pessoa. C alterna entre inclinada e planta.

A opção de toque fica no topo da coluna de opções da pausa. O save mantém os valores anteriores de `controles_toque` (−1 automático, 0 teclado, 1 toque). No automático, Android e iOS usam toque. Na Web, o ponteiro principal distingue um computador com mouse de uma tela operada por toque. A marca `mobile` do preset Web continua destinada aos gráficos.

Professor e TutorialVarejo usam a mesma dica curta de movimento e interação. Depois dos primeiros passos, volta o texto de cada ramo. A família explica a anotação, a coleta do dinheiro e o depósito no caixa conforme o controle ativo. Na espera da carne, a chapa conserva a prioridade normal de mira para o aviso aparecer.

Para conferir, use `tests/teste_entrada.tscn` (preferência, save antigo, alternância e cartão), `tests/teste_inicio.tscn` (ramos e câmera) e `tests/teste_primeiro_dia.tscn -- novato dias=1` (aula e caixa). No navegador, teste uma carreira sem save e escolha **Já funcionando**. Confira se andar muda o cartão e se X ou o botão dos olhos muda a vista.
