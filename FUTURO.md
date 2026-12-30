# O que foi só pesquisado e previsto

Pesquisa feita em dezembro de 2026. Nada daqui está no jogo. Leis e regras de loja mudam: confira a fonte antes de decidir. Isto não é parecer jurídico.

## Álcool, classificação etária e Google Play

**Três coisas diferentes, que não se substituem:**

| | O que é | Quem decide |
|---|---|---|
| Classificação etária | Selo do conteúdo (Livre, 10, 12, 14, 16, 18) | Questionário respondido pelo desenvolvedor na loja, que gera o selo de cada país |
| Público-alvo | Pra quem o jogo se dirige; se inclui crianças, vale a política de famílias | Declaração na Play Console |
| Verificação de idade | Conferir de fato a idade de quem usa | Lei de cada país, conforme o conteúdo |

**O que as fontes dizem:**

- O Google Play não aceita apps que retratem ou incentivem o consumo de álcool por menores. [Política de conteúdo](https://support.google.com/googleplay/android-developer/answer/9878810)
- Todo app precisa do questionário de classificação, com respostas verdadeiras; resposta errada pode tirar o app da loja. [Classificação de conteúdo](https://support.google.com/googleplay/android-developer/answer/9859655)
- Se o público-alvo incluir crianças, entra a [política de famílias](https://support.google.com/googleplay/android-developer/answer/9893335).
- **Compra no aplicativo não leva, por si, a 18+.** Não achei regra que diga isso. Ela é declarada como elemento interativo. O que muda é outra coisa: caixas de recompensa paga e sorteada.
- **ECA Digital** (Lei 15.211/2025, em vigor desde 17/03/2026, com o Decreto 12.880/2026): alcança jogos e lojas de aplicativos com acesso provável de menores. Proíbe caixa de recompensa paga pra esse público, e a autodeclaração não basta pra liberar conteúdo impróprio. [Agência Gov](https://agenciagov.ebc.com.br/noticias/202608/eca-digital-conheca-as-regras-de-protecao-de-criancas-e-adolescentes-no-ambiente-online), [Aos Fatos](https://www.aosfatos.org/noticias/fato-falso-novas-regras-eca-digital/), [Olhar Digital](https://olhardigital.com.br/2026/03/16/internet-e-redes-sociais/eca-digital-comeca-a-valer-na-terca-feira-17-saiba-o-que-muda-nas-redes/)

**O que o guia da ClassInd diz sobre álcool** ("droga lícita"; [4ª edição, 2021](https://www.gov.br/mj/pt-br/assuntos/seus-direitos/classificacao-1/classind-audio-visual-4-edicao-2021.pdf), páginas 37 a 43; a que estava citada aqui era a 3ª):

| Selo | O que leva a ele |
|---|---|
| Livre | Consumo moderado ou só insinuado, sem efeito visível. Garrafas à mostra sem ninguém beber também ficam aqui |
| 10 | Descrever em fala ou texto o consumo |
| 12 | Mostrar alguém bebendo ou bêbado; personagem que incentiva outro a beber |
| 14, 16 e 18 | Só tratam de droga ilícita |

- Não há critério pra **vender** ou preparar bebida alcoólica, e a seção não fala de jogos em separado.
- O agravante "Interação" (página 50) pode subir o selo quando é o jogador quem comete o ato.
- **Leitura minha, não regra:** servir coquetel com fregueses bebendo na tela tenderia a 12 anos, podendo subir pela interação. Quem decide é o questionário da loja (IARC); não achei documento público dele sobre álcool simulado.
- "Compras online" e "itens aleatórios pagos" entram como elementos interativos (página 66), à parte da idade.

**Decisão tomada:** o jogo fica sem álcool. Uma classificação mais alta não dispensaria a verificação de idade onde a lei pede, e um botão "sou maior" não serve. O caminho técnico, se mudar de ideia, está em `BEBIDAS.md`.

## Pratos flambados

Pesquisados, não implementados. Como se faz de verdade, pra guiar a versão do jogo: [America's Test Kitchen](https://www.americastestkitchen.com/articles/how-to-flambe-safely), [Tasting Table](https://www.tastingtable.com/1493250/turn-off-burner-before-flambe/).

- Tirar a panela do fogo antes de pôr a bebida; nunca despejar da garrafa.
- Fósforo longo, tampa por perto, ninguém debruçado. A chama dura de 15 a 30 segundos e apaga sozinha.

**Como entraria:** passo novo `flambar` (`src/minijogos/mini_flambar.gd`), em quatro gestos: tirar do fogo, regar com a medida, acender de longe, esperar apagar ou tampar. Errar suja e queima o prato, sem machucar ninguém. Chama estilizada, com a opção "menos movimento" valendo.

**Atenção:** flambar usa bebida alcoólica. Depende da mesma decisão acima, ou de um líquido fictício ("essência de fogo") que não a imite.

## Pesca em rio, cozinha fechada no quiosque

Ver `QUIOSQUE.md`.
