# Quiosque de Maravela

O quiosque é um ramo como os outros (`Negocio.de("quiosque")`), com loja, save, estoque, equipe, caixa e nível próprios. O restaurante continua sendo o negócio principal; o quiosque é uma segunda frente, aberta a partir do **nível 4** do Império. Desde 30/12/2026 ele também é uma das lojas do **começo da campanha** (`TelaInicio`): aí é a matriz, no lugar da lanchonete.

**Campanha que começa no quiosque:** a unidade `matriz` mora no terreno `praia00` (`Imperio.comecar_na_praia`), sem Dia 0. As aulas são `visitas_praia` em `data/familia.json` (mãe: água de coco; vó: camarão no alho na mesa; tio: limonada sozinho e a vassoura). `Imperio.chave("praia00")` devolve `matriz`, então o mapa, a viagem e a compra de terreno acham a mesma loja.

**Maravela** é o nome da cidade: aparece nas letras gigantes da areia, no mapa, nas notícias e nos textos do bairro, nos três idiomas. É nome inventado; a busca de 12/2026 não achou município com ele.

## De onde vem cada coisa

| O quê | Onde |
|---|---|
| Ingredientes, receitas, estações, móveis, preço do ponto, cargos | `fontes_dados/quiosque.py` → `data/quiosque.json` e `data/layouts/quiosque.json` |
| Loja aberta (cobertura de palha, sem paredes), letreiro, porta | `src/quiosque/loja_quiosque.gd`, `porta_quiosque.gd` |
| Regras do ramo (roupa da equipe, visual dos fregueses) | `src/quiosque/negocio_quiosque.gd` |
| Letras MARAVELA | `src/quiosque/letreiro_cidade.gd` |
| Vida na areia | `src/vida/vida_praia.gd` |
| Pesca e peixe | `src/pesca/`, `fontes_dados/pesca.py` → `data/pesca.json` |
| Drinks e copos | `src/bebidas/drinks.gd`, `src/quiosque/copos_praia.gd` e `BEBIDAS.md` |
| Lixo na areia, lixeira, coleta, festa da praia limpa | `lixo_areia.gd`, `lixeira_praia.gd`, `coleta_praia.gd`, `praia_limpa.gd` em `src/quiosque/` |
| Peças feitas no código (lixeira, covo, caranguejo) | `src/quiosque/modelos_praia.gd` |
| Modelos 3D | `fontes_blender/estudio/praia.py` (Duet) e `fontes_blender/vida/banhistas.py` |
| Ícones | `fontes_blender/estudio/pratos_icones.*`, a partir do próprio modelo |

Não rode os geradores à mão no JSON: mude o `.py` e rode de novo.

## Cardápio

Treze petiscos e doze bebidas (seis delas em par, com e sem álcool: ver `BEBIDAS.md`), todos na mesma `EstacaoChef` do restaurante, com passos próprios:

| Petisco | Passos |
|---|---|
| Camarão no alho | descascar, saltear, empratar |
| Linguiça acebolada | fatiar, saltear, empratar |
| Farofa com vinagrete | mexer, empratar |
| Farofa de peixe | fatiar, mexer, empratar |
| Carne de sol com mandioca | fatiar, saltear, empratar |
| Queijo na brasa com mel | brasa, regar |
| Espetinho de camarão | brasa, empratar |
| Isca de peixe | fatiar, empanar, fritar, empratar |
| Peixe frito inteiro | polvilhar, fritar, empratar |
| Caldinho de peixe | fatiar, mexer, polvilhar |
| Caranguejo toc-toc | abafar, martelar, empratar |
| Milho na manteiga | brasa, pincelar |
| Peixe na brasa | abanar, empratar |

Os minijogos do quiosque estão em `src/minijogos/` e explicados em `MINIJOGOS.md`.

**Pôr um petisco novo:** uma chamada a mais em `fontes_dados/quiosque.py`, os textos nos três idiomas, o ícone, e rodar o gerador. Só precisa de código se o gesto for inédito.

## Equipe

Cozinheiro, auxiliar, bartender, atendente, garçom e gerente, todos com roupa de praia (`praia_<cargo>_<f|m>.glb`). Só cozinheiro e atendente são essenciais; **gerente é opcional** e zelador não existe aqui. O auxiliar repõe, varre e **limpa o peixe** da caixa de gelo. O bartender fica no bar, só prepara drinks e lava os copos quando está sem pedido. O garçom leva o pedido até a cadeira, na areia. O auxiliar também lava a louça, cata lixo e passa pano nas bancadas. Nível, prática e cursos são os mesmos do resto do jogo.

## Fregueses

Só banhista vira freguês do quiosque (`FreguesesDaRua`), e todos vêm de roupa de praia (`NegocioQuiosque.modelo_do_fregues`). Os fixos da cidade trocam de roupa: o modelo de praia de cada um é `modelo_praia` em `data/clientes_fixos.json`.

## Limpeza: dentro e fora

São duas coisas separadas, e a de fora nunca aparece dentro (`LojaQuiosque.dentro`).

| | Dentro (o tablado) | Fora (a areia) |
|---|---|---|
| O que suja | mancha no piso, bancada engordurada | lixo do freguês: descartável, coco, espetinho |
| Como limpa | vassoura; pano na bancada (minijogo) | catar e jogar na lixeira de praia, de perto ou de longe (cesta) |
| E depois | - | lixeira cheia (12) vira saco, que vai pra coleta |
| Quem ajuda | auxiliar | auxiliar |

De manhã a maré deixa algum lixo. Catou tudo: festa da praia limpa. Lixo na areia pesa metade de uma sujeira na cozinha.

## Fornecedores

O computador abre a Feira Express com os ingredientes do quiosque. A caixa vem no caminhão, é arremessada e fica no chão até alguém buscar; dali vai pra geladeira, e o auxiliar enche os potes. Peixe e caranguejo também vêm do mar, de graça.

## Pesca

Comprar peixe na Feira Express continua valendo. Pescar é a alternativa: gasta tempo, isca e vara, e devolve peixe de graça e **fresco, que dá gorjeta 20% maior**.

Caminho do peixe: fisgar → caixa de gelo (dura 2 dias) → mesa de limpeza (minijogo de escamar, ou o auxiliar) → porções no estoque (`file_peixe` ou `peixe_inteiro`) → receita → venda. Também dá pra vender inteiro.

- **Lugares:** beira do mar (nível 1), trapiche (5), costão (8).
- **Dez varas** em `data/pesca.json`: alcance (quais peixes chegam a morder), `pressa` (espera menor), `faro` (peixe melhor), `controle` (faixa verde maior), `forca` (peso que aguenta) e `dura` (usos até consertar). O alcance e a força seguem o que se diz de varas reais: comprimento dá distância, potência dá peso.
- **Cinco iscas**, cada uma atrai espécies diferentes; **dez espécies** com peso, preço por quilo, lugar e distância.
- **Covo** (armadilha de caranguejo): um em cada lugar, a partir do nível 3 na beira, 5 no trapiche e 8 no costão. Arma com isca, espera cerca de um terço de dia (a boia marca o lugar) e puxa no minijogo: a corda com calma, depois os grandes no balde e os filhotes de volta pro mar. O que fica no balde vai pra cozinha **fresco**. Números em `data/pesca.json` → `covo`; código em `src/pesca/covo.gd`.
- O mar está em y = -0,10 e a areia encontra a água em z ≈ -94,7 (coordenadas da cidade). Quem mexer nos pontos de pesca tem de deixar a boia passar dessa linha.

**Pesca em rio:** avaliada e adiada. A cidade não tem rio; faria falta o relevo, a margem andável e peixes próprios. O sistema já aceita: um item novo em `locais` e as espécies com esse lugar em `locais`.

## Orientação pro mar

O mar é o -Z da cidade e o +Z do quiosque. Toda cadeira, espreguiçadeira, toalha e guarda-sol olha pra lá. `Cidade.lugar_do_item` dá meia-volta no conjunto de guarda-sol do cenário, e `VidaPraia` usa o mesmo giro nas pessoas. `teste_quiosque` confere as cadeiras.

## Evolução

No computador do quiosque: Móveis → Reforma → Ampliar. Usa as mesmas `ampliacoes` das outras lojas (`fontes_dados/quiosque.py`), então vagas, compras do gerente e save já acompanham.

| Obra | Nível do quiosque | Preço | O que vem |
|---|---|---|---|
| Deck das mesas | 3 | R$ 2.600 | piso de tábuas à esquerda e 3 mesas (12 lugares ao todo) |
| Ala do bar | 6 | R$ 5.200 | cobertura menor à direita, segundo bar, mais um balcão, 2 mesas (16 lugares) e vaga pra 2 bartenders e 2 auxiliares |

`LojaQuiosque.ampliar` paga e põe os móveis; `_crescer` desenha o que é fixo; `por_fora` mostra o mesmo pra quem está em outra unidade.

**Ainda não está no jogo:**

- cozinha fechada ou segundo andar (a Obra segue desligada aqui por não ter parede);
- outros pontos de praia (mais itens em `imperio.praias`; a compra, o mapa e a viagem já leem a lista);
- pesca em rio (ver acima);
- equipe puxando o covo: armar e puxar é só com o jogador;
- modelos em `.glb` da lixeira, do covo e dos ingredientes e copos novos: hoje são desenhados em código (`ModelosPraia`). Nos ingredientes, o `.glb` entra no lugar sozinho quando existir; na lixeira e no covo é preciso trocar a chamada.

## Testes

```
godot --headless res://tests/teste_quiosque.tscn             # 13 provas; `-- _pesca` roda uma
godot --headless res://tests/teste_quiosque_completo.tscn    # 14 provas de ponta a ponta, com um dia inteiro da equipe
xvfb-run -a godot --rendering-method gl_compatibility res://tests/prints_quiosque.tscn -- <pasta> [cidade] [maior] [minis] [areia] [copos] [covo] [opcoes] [cenas]
```
