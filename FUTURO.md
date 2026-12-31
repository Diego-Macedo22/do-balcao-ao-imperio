# O que foi só pesquisado e previsto

Pesquisa feita em dezembro de 2026. Nada daqui está no jogo, fora os drinks com álcool do quiosque (ligados só porque o jogo está em desenvolvimento). Leis e regras de loja mudam: confira a fonte antes de decidir. Isto não é parecer jurídico.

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

**Decisão do Diego (31/12/2026):** os drinks com álcool entram no quiosque enquanto o jogo está em desenvolvimento. Sem coleta de documento, sem data de nascimento, sem verificação de idade improvisada. O que existe é o apropriado pra agora: uma pergunta única no código, uma opção de liga e desliga e um par sem álcool pra cada drink (`BEBIDAS.md`).

### Antes de distribuir pro público

Situação em 31/12/2026. As páginas do Google e do governo foram conferidas pela busca, com os trechos que ela mostra: daqui não deu pra abrir o texto inteiro. **Abra cada link e releia antes de publicar.**

**Google Play**

1. Não retratar nem incentivar uso ou venda de álcool a menores ([conteúdo impróprio](https://support.google.com/googleplay/android-developer/answer/9878810)). No jogo: criança só pede bebida sem álcool, quem joga serve e não bebe, e não há prêmio, meta ou aula ligada a álcool. Tem que continuar assim.
2. Público-alvo sem crianças, se o álcool for junto. App dirigido a crianças não pode glamorizar álcool ([política de famílias](https://support.google.com/googleplay/android-developer/answer/9893335)). O visual do jogo é fofo: a loja pode achar que ele atrai criança mesmo com outra declaração.
3. Responder ao questionário de classificação (IARC) contando a verdade sobre álcool, e **refazer quando o conteúdo mudar**. Sem ele, ou com resposta falsa, o app pode sair da loja ([como responder](https://support.google.com/googleplay/android-developer/answer/9859655), [requisitos](https://support.google.com/googleplay/android-developer/answer/9898843), [perguntas](https://support.google.com/googleplay/android-developer/answer/188189)).
4. O selo sai por país. No Brasil é o da ClassInd, que participa do IARC ([faixas](https://support.google.com/googleplay/answer/6209544?hl=pt)). Não achei a pergunta exata sobre álcool simulado, então **o selo final só se sabe respondendo**.
5. Compra no aplicativo, sozinha, **não** leva a 18+. No Brasil, um jogo de beisebol ficou em 14 anos com compras; os que subiram a 18 tinham caixa de recompensa paga e sorteada ([Agência Gov](https://agenciagov.ebc.com.br/noticias/202604/classificacao-indicativa-principais-mudancas-no-primeiro-mes-do-eca-digital), [Secom](https://www.gov.br/secom/pt-br/acompanhe-a-secom/noticias/2026/04/eca-digital-classificacao-indicativa-de-16-redes-sociais-e-jogos-eletronicos-e-atualizada)).

**Brasil**

- Existe a [5ª edição do guia da ClassInd, de 2025](https://www.gov.br/mj/pt-br/assuntos/seus-direitos/classificacao-1/classind-audio-visual-2025-vs-10-nova-faixa.pdf), com faixa nova. A tabela acima é da 4ª: conferir se as linhas de álcool mudaram.
- ECA Digital: se o jogo for de acesso provável por menores, ver com um advogado o que vale pra conteúdo com álcool. Um botão "sou maior" não resolve.

**Os dois caminhos**

| Caminho | O que fazer |
|---|---|
| Sem álcool (o mais simples) | Exportar com o recurso `sem_alcool` (Exportar → Recursos → personalizados). `Bebidas.versao_com_alcool()` responde não, a opção some e os pares sem álcool ficam no lugar. Save antigo abre igual |
| Com álcool | Os cinco passos do Google acima, público-alvo sem crianças e a avaliação do ECA Digital. Decidir se a opção nasce desligada |

**Atenção:** o site de testes é aberto a quem tiver o endereço, e hoje sai com o álcool ligado. Se ele for divulgado, exportar com `sem_alcool`.

## Pratos flambados

Pesquisados, não implementados. Como se faz de verdade, pra guiar a versão do jogo: [America's Test Kitchen](https://www.americastestkitchen.com/articles/how-to-flambe-safely), [Tasting Table](https://www.tastingtable.com/1493250/turn-off-burner-before-flambe/).

- Tirar a panela do fogo antes de pôr a bebida; nunca despejar da garrafa.
- Fósforo longo, tampa por perto, ninguém debruçado. A chama dura de 15 a 30 segundos e apaga sozinha.

**Como entraria:** passo novo `flambar` (`src/minijogos/mini_flambar.gd`), em quatro gestos: tirar do fogo, regar com a medida, acender de longe, esperar apagar ou tampar. Errar suja e queima o prato, sem machucar ninguém. Chama estilizada, com a opção "menos movimento" valendo.

**Atenção:** flambar usa bebida alcoólica. Vale a mesma regra acima: some quando `Bebidas.alcool_liberado()` responde não, ou usa um líquido fictício ("essência de fogo") que não a imite.

## Pesca em rio, cozinha fechada no quiosque

Ver `QUIOSQUE.md`.
