# Minijogos: matriz de decisão

Feita na expansão "Simulator Universe" (26/12/2026). Serve pra decidir o próximo minijogo sem inventar motor novo: quase tudo
sai de vinte e uma interações reaproveitáveis (doze no começo, nove na 0.18.0; o salão tem mais quatro dele), com dados em `data/servicos/<ramo>.json`.

## O que cada referência ensina (inspiração, sem copiar tela, marca ou personagem)

| Referência | O que faz funcionar | Como entrou aqui |
|---|---|---|
| Overcooked | etapas curtas, erro engraçado, pressão que dá pra ler | serviço de 1 a 4 passos, 5 a 25 s cada, sem tela de derrota |
| Cooking Simulator | física da comida na mão | molho e queijo aparecem onde a mão passa; pizza escorrega na pá |
| Good Pizza, Great Pizza | abrir, espalhar, assar, cortar, entregar num gesto cada | a pizza inteira virou gestos (ver abaixo) |
| Supermarket Simulator | arrumar é satisfatório porque muda a loja | dobrar, etiquetar e repor ficam na vitrine |
| Gas Station Simulator | começar com pouco e ruim | loja começa vazia; o jogador compra os primeiros móveis |
| PC Building Simulator | peça certa no lugar certo | `pecas` + `parafusos` + `defeito` |
| Car Mechanic Simulator | diagnóstico antes do conserto | `defeito` acha a peça ruim, `pecas` troca |
| PowerWash Simulator | limpar é o prazer | `esfregar` (escova, pano, ferro) |
| Game Dev Tycoon | um clique, um número que sobe | só no resultado: estrelas de prática, XP e pagamento |

## Os motores (src/oficina/mini e src/minijogos)

| Motor | Interação | Duração | Dificuldade sobe com | Pode virar |
|---|---|---|---|---|
| encher | segurar e soltar na pressão | 5 s | faixa boa menor, bola que vaza | pneu, balão, colchão de ar |
| dobra | puxar cada ponta na ordem da peça | 4 a 10 s | mais dobras, tecido que escorrega | toalha, bandeira, papel de presente |
| esfregar | passar a ferramenta na sujeira | 5 a 10 s | mancha teimosa, ferro que queima | vidro, tênis, placa, móvel antigo |
| pecas | arrastar e encaixar (pôr, tirar, trocar) | 6 a 15 s | mais peças, encaixe menor | móvel, bicicleta, brinquedo |
| parafusos | segurar girando até firmar | 4 a 8 s | ponto exato, parafuso espanado | roda, dobradiça |
| defeito | testar pontos até achar o ruim | 5 a 12 s | mais pontos, sinais parecidos | cano, motor, instrumento |
| traco | seguir a linha | 5 a 10 s | linha longa, ritmo | solda, costura, encordoar, laço |
| separar | jogar na caixa certa | 8 a 15 s | mais tipos, esteira rápida | cartas, tamanhos, reciclagem |
| ordenar | pôr na ordem | 8 s | mais volumes | mangá, tamanhos, fichas |
| lupa | procurar marcas de uso | 6 a 12 s | marcas menores, falsas | figura, bolsa, celular, skate |
| conferir | bater o que veio com o que devia vir | 6 s | diferença discreta | tabuleiro, caixa de jogo |
| teste | ligar e ver se roda | 6 s | sintomas novos | console, som, luminária |
| pintar | cobrir a área com a tinta escolhida, sem borrar | 8 a 14 s | área menor, mais cores | unha, bolo, placa |
| escolher | entender o pedido e escolher entre cartões | 5 a 12 s | opções mais parecidas | presente, tratamento, combinação |
| ponto | parar no ponto certo (cursor, temperatura, pressão) | 4 a 8 s | faixa menor, mais rápida | forno, prensa, laser |
| ritmo | tocar na hora certa (roda, linha, costas, tambor) | 6 a 12 s | mais batidas, andamento muda | massagem, dança, música |
| cabos | ligar cada ponta no par | 6 a 12 s | mais cabos, cruzados | rede, som, painel |
| memoria | achar os pares virados | 10 a 18 s | mais cartas | meias, luvas, fotos |
| equilibrio | segurar no meio enquanto puxa pros lados | 6 a 10 s | puxões maiores | bandeja, película, prancha |
| sequencia | repetir a ordem mostrada | 6 a 12 s | mais passos | BIOS, coreografia, receita |
| posicionar | pôr no lugar, no tamanho e no ângulo | 5 a 10 s | encaixe mais justo | estampa, adesivo, quadro |

## Por ramo

Prática: cada serviço tem 0 a 4 estrelas (2, 5, 10 e 18 vezes). Estrela paga mais e deixa o minijogo mais esperto, nunca mais comprido.

| Ramo | Encomendas e consertos | Usados (com pechincha) |
|---|---|---|
| Esportes | encher bolas, dobrar uniformes, limpar tênis, montar skate, travas de chuteira, montar barra, encordoar raquete, separar camisas, kit do time | skate |
| Tecnologia | limpar PC, montar PC, testar jogos, console que não liga, tela e bateria de celular, notebook quente, soldar placa | jogo, console, celular |
| Geek | montar figura, ordenar mangá, separar cartas, conferir tabuleiro, restaurar figura, costurar cosplay, presente de fã | figura, coleção de cartas |
| Roupas e luxo | dobrar básicas, dobrar íntimas, separar tamanhos, passar camisa, barra de calça, vestido de festa, casacos, embrulho de luxo, engraxar sapato | bolsa |

As estações compradas trazem os serviços novos: tabela completa em `ESTACOES.md`.

## Pizza

abrir a massa (puxar a beirada até o anel) → espalhar o molho → jogar o queijo → coberturas (a faquinha pica sozinha) → pá → forno →
orégano → cortar em 4, 6, 8 ou 12 → levar na pá até o suporte. Cada gesto dá nota como a mira dos lanches. "Servir direto" pula o último.

## Quiosque

| Minijogo | Gesto | Onde aparece |
|---|---|---|
| descascar, brasa, regar, empanar | puxar, virar na hora, regar, passar na farinha | petiscos |
| coco, macerar, bater, camadas_copo, decorar | cortar, socar, sacudir, encher devagar, enfeitar | drinks |
| dosar | segurar pra virar a garrafa e soltar um pouco antes da linha | coquetéis e pares |
| chope | encher com o copo deitado e endireitar no fim, com dois dedos de espuma | chope e mate na pressão |
| pincelar | ir de ponta a ponta no milho que gira, sem parar no lugar | milho na manteiga |
| martelar | bater na hora em que a argola encosta na pata; o ritmo aperta | caranguejo toc-toc |
| abanar | vai e vem com o abanador, sem deixar esfriar nem virar labareda, e virar o peixe | peixe na brasa |
| escamar | raspar contra a escama | peixe da pesca |
| limpar_bancada | empurrar o farelo até a pazinha e esfregar o que grudou; na brasa, escovar no sentido da grelha | cozinha e bar |
| lavar_copos | escova, torneira e escorredor, um arrasto por copo | pia |
| covo | puxar a corda em braçadas, separar grande de filhote | armadilha de caranguejo |

Servem com dedo, mouse e teclado.

## Próximos bons candidatos

1. **Papelaria e presentes**: `traco` (laço), `dobra` (papel), `separar`. Custo baixo: só dados e modelos.
2. **Bicicletaria**: `encher`, `parafusos`, `pecas`, `defeito`. Reaproveita a loja de esportes.
3. **Pet shop**: `esfregar` (banho), `separar` (ração), mais um gesto novo de acalmar o bicho.
4. **Ótica ou joalheria**: `lupa`, `esfregar`, `conferir`. Reaproveita a linha de luxo.
