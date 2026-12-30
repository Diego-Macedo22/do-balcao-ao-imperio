# Bebidas

Tudo que se bebe sai de `data/bebidas.json` (`src/bebidas/bebidas.gd`): refrigerante, água, suco, quente e batida. Os drinks do quiosque são receitas de `data/quiosque.json` com `"drink": true`, feitas na mesma `EstacaoChef` dos pratos (`src/bebidas/drinks.gd` desenha copo e líquido).

## Os seis drinks do quiosque (todos sem álcool)

Água de coco, limonada com hortelã, refresco de maracujá, abacaxi com hortelã, Pôr do Sol e Brisa de Maravela. As combinações seguem o que se serve de verdade em praia brasileira (abacaxi com hortelã, maracujá com fruta cítrica, leite de coco com abacaxi). Os nomes "Pôr do Sol" e "Brisa de Maravela" são do jogo.

## Pôr um drink novo

Em `fontes_dados/quiosque.py`, uma chamada `drink(ingredientes, preço, peso, passos, cor, cor2, cfg, enfeites, copo, nivel)`. Passos disponíveis: `macerar`, `bater`, `camadas_copo`, `decorar`, `coco`. Depois os textos nos três idiomas e o ícone. Sem código.

## Coquetéis com álcool no futuro

**Hoje não existe nenhum no jogo**, e nenhum dado pessoal é pedido ou guardado. O que já está pronto pra não reescrever nada:

- Cada receita tem `alcool` (sempre `false`) e cada bebida tem `alcool` (`"sem"`).
- `data/bebidas.json` tem `alcool_liberado: false`. `Bebidas.alcool_liberado()` é a **única** pergunta que o jogo faz: `Jogo` tira do cardápio, dos pedidos e do estoque o que tiver álcool enquanto ela responder não.

Se um dia a decisão for incluir:

1. Reler as regras em `FUTURO.md`, que mudam, e refazer o questionário de classificação da loja **antes** de publicar.
2. Acrescentar os drinks com `alcool=True` no gerador.
3. Fazer `alcool_liberado()` responder conforme a versão do jogo (por exemplo, uma edição adulta separada), não por um botão "tenho 18 anos".
4. Decidir como os personagens se comportam: freguês menor de idade nunca pede, o jogo não premia beber, nada de prêmio ou meta ligada a álcool.
