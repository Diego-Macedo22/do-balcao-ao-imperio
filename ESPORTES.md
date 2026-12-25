# Loja de artigos esportivos — contrato dos modelos

O ramo `esportes` é o primeiro **varejo** do jogo (motor em `src/varejo/`, dados em `data/varejo/esportes.json`).
Como a loja funciona e como fazer outro ramo: `VAREJO.md`. Este arquivo diz o que cada modelo 3D precisa cumprir pra encaixar sozinho na prateleira, no cabide e na mão.
Vale tudo do `DIRECAO_ARTE.md` e do `CONTRATO.md`; aqui só o que é próprio do ramo.

## Regras de todos
- Feitos com `fontes_blender/estudio/base.py` (classe `Modelo`), em `fontes_blender/esportes/*.py`.
- Eixos do Godot: Y pra cima, **frente em +Z**, metros, mundo chibi (adulto = 1,40 m).
- **Nada de marca real**: nem logo, nem três listras, nem "swoosh", nem escudo de clube. Detalhe gráfico próprio e simples.
- Produto: `assets/modelos/produtos/esportes/<id>.glb`. Móvel: `assets/modelos/loja/esportes/<id>.glb`.
- Cor trocável (a mesma forma vira vários produtos): componente **`pintura`** = cor principal, **`detalhe`** = segunda cor,
  os dois com acabamento base **branco** `("#FFFFFF", 0, .6, None)`; o resto em **`atlas`** com `cor=` própria (sola, zíper, aço, borracha).
  Nenhum outro componente em produto. Desenho de duas cores é geometria (faixa, painel, listra), nunca textura.
- Triângulos: calçado e roupa até 700; acessório até 450; bola até 500; grande (bicicleta, barraca) até 2.200. Móvel até 3.000.

## Pivô dos produtos (campo `encaixe` no catálogo)
| encaixe | pivô | orientação |
|---|---|---|
| `calcado` | centro da base (sola no y=0) | bico do pé pra +Z; um pé só, 0,11 × 0,11 × 0,27 |
| `cabide` | y=0 no topo do colarinho/cós, x e z no centro; a peça desce pra **y negativo** | peito pra +Z, com volume (fundo 0,13 a 0,16): veste o manequim |
| `chao` / `mesa` | centro da base | frente em +Z |
| `gancho` | y=0 no topo (furo da cartela); desce pra y negativo | frente em +Z, fundo no máximo 0,06 |
