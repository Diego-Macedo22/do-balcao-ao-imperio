# Bebidas

Tudo que se bebe sai de `data/bebidas.json` (`src/bebidas/bebidas.gd`): refrigerante, água, suco, quente e batida. Os drinks do quiosque são receitas de `data/quiosque.json` com `"drink": true`, feitas na mesma `EstacaoChef` dos pratos (`src/bebidas/drinks.gd` desenha copo e líquido).

## O bar do quiosque

Dezoito drinks no gerador; no cardápio aparecem doze de cada vez:

- **Seis sempre sem álcool:** coco gelado, limonada com hortelã, refresco de maracujá, abacaxi com hortelã, Pôr do sol e Brisa de Maravela.
- **Seis em par:** o drink com álcool e o irmão sem, com os mesmos passos.

| Com álcool | Sem álcool | Nível | Passos |
|---|---|---|---|
| Caipirinha de limão | Caipirinha sem álcool | 1 | macerar, dosar, decorar |
| Caipifruta de maracujá | Caipifruta sem álcool | 2 | macerar, dosar, decorar |
| Batida de coco | Batida de coco sem álcool | 2 | dosar, bater, decorar |
| Chope da casa | Mate na pressão | 2 | chope |
| Siri de Smoking | Siri de Sunga | 3 | dosar, bater, camadas, decorar |
| Chinelo Perdido | Chinelo no Pé | 4 | macerar, dosar, bater, decorar |

Marcas e nomes de drink da casa são inventados. As combinações seguem o que se serve de verdade em praia brasileira.

## Álcool: uma pergunta só

`Bebidas.alcool_liberado()` é a única pergunta que o jogo faz. Ela responde sim quando **a versão traz** (`alcool_liberado` em `data/bebidas.json` e exportação sem o recurso `sem_alcool`) **e a opção está ligada** (Opções → drinks com álcool, `Acesso.alcool`).

- Resposta "não": `Bebidas.aplicar()` tira drinks e ingredientes do cardápio, dos pedidos e da Feira, e o par sem álcool fica no lugar. Dá pra mudar no meio do dia.
- Freguês criança só pede sem álcool. Quem joga prepara e serve; não bebe.
- De vez em quando (45%) o bartender manda um copo d'água junto com o drink com álcool. Não custa e não rende nada.
- Nada de prêmio, meta, aula ou bônus por vender álcool.
- Nenhum dado pessoal é pedido ou guardado. O que falta pra uma distribuição pública está em `FUTURO.md`.

## Copos

O quiosque tem 8 copos de vidro, mais 4 por ampliação (`src/quiosque/copos_praia.gd`). A prateleira do bar mostra quantos estão limpos.

1. Drink servido usa um copo limpo. Sem copo limpo, ou pra viagem, sai no descartável (`copo`, comprado na Feira Express).
2. O freguês devolve o copo; ele vai sujo pra pia.
3. Lavar é o minijogo `lavar_copos`, e copo que saiu brilhando dá 4% a mais de gorjeta. O bartender lava quando está sem pedido.
4. Descartável e coco viram lixo na areia se ninguém recolher.

## Pôr um drink novo

Em `fontes_dados/quiosque.py`, uma chamada `drink(ingredientes, preço, peso, passos, cor, cor2, cfg, enfeites, copo, nivel)`, ou `par(...)` pra criar o com e o sem álcool juntos. Passos disponíveis: `macerar`, `dosar`, `bater`, `camadas_copo`, `decorar`, `coco`, `chope`. Depois os textos nos três idiomas e o ícone. Sem código.
