# Cidade 2: ficha para o Claude

Feita pelo Duet a pedido do Diego (2026-12-17). Substitui a `cidade_maior` (v1): menos prédios, bairros temáticos, ruas tortas com rotatórias e faixas, mais terrenos à venda, lojas do rival, praia e pedaços com nível de detalhe. Rode `python3 restaurar_assets.py` para ter os `.glb`.

## Arquivos

| Caminho | O que é |
|---|---|
| `assets/modelos/cidade/cidade2/cidade2_chao.glb` | Chão inteiro e os marcadores. Asfalto, calçadas, gramados, praças, parque com lago, muro do condomínio, linhas das ruas, 182 faixas de pedestre, calçadão, areia, mar e morros. 41,6 mil triângulos. |
| `assets/modelos/cidade/cidade2/cidade2_lojas.glb` | O que fica sempre carregado: `predio_da_loja` (loja do jogador), as 6 lojas do rival e `casa_do_jogador` (motel de kitnets). 25 mil triângulos. |
| `assets/modelos/cidade/cidade2/cidade2_longe.glb` | 30 malhas leves, uma por pedaço (`pedaco_c<coluna>_l<linha>_longe` e `pedaco_c<coluna>_praia_longe`). Caixas com telhado e um atlas de 2048 × 1024. 42 mil triângulos no total, no máximo 4.060 por pedaço. |
| `data/cidade2/pedacos_cidade2.json` | Onde fica cada coisa, pedaço por pedaço, para montar com MultiMesh. |
| `assets/modelos/cidade/pecas/*.glb` | 13 peças novas (lista abaixo). |
| `assets/modelos/cidade/casas/*.glb` e `predios/*.glb` | Os modelos que já estavam no main. A cidade 2 usa as 31 casas, mansões e o motel, mais os prédios da v1. |

Escala 1 unidade = 1 m. A cidade tem 920 × 830 m, sem contar a praia. O mar fica para o lado de −Z no Godot.

## Pedaços e nível de detalhe

- A cidade é dividida em pedaços de 200 × 200 m: 5 colunas (`c0` a `c4`, de −X para +X) por 5 linhas (`l0` perto da orla até `l4` no sul), mais a faixa da praia (`c<n>_praia`).
- **Perto:** monte cada pedaço com um `MultiMeshInstance3D` por tipo de modelo, a partir do JSON. Sugestão: detalhe até uns 250 m do centro do pedaço.
- **Longe:** além disso, mostre a malha `_longe` do pedaço e esconda o detalhe. `visibility_range_begin`/`visibility_range_end` com fade nos dois resolve a troca sem código extra.
- Bancos, guarda-sóis, parquinho, quadra de vôlei, guarita e fontes só existem no perto, porque somem de longe.
- `cidade2_lojas.glb` e `cidade2_chao.glb` ficam sempre carregados.
- Vale ligar o LOD automático na importação dos modelos (Mesh > Generate LODs).

## Formato do JSON

```
modelos: { "casa_americana": "res://assets/modelos/cidade/casas/casa_americana.glb", ... }
lojas:   [ { tipo, nome, x, y, z, rot } ]
pedacos: { "pedaco_c2_l1": { centro: [x, y], longe: "pedaco_c2_l1_longe", itens: [ { tipo, nome, x, y, z, rot, escala } ] } }
```

As coordenadas estão no eixo do Blender: posição no Godot = `Vector3(x, z, -y)`, giro = `rot` em torno do Y, em radianos. Os `.glb` já vêm no eixo do Godot.

## Marcadores (empties em `cidade2_chao.glb`, com extras do glTF)

- `loja`: porta do jogador.
- `casa_jogador`: porta do motel de kitnets onde o jogador mora, no centro-sul, a 163 m da loja.
- `endereco00` a `endereco23`: entregas, com `faixa` (perto, medio, longe), `dist_reta_m`, `dist_ruas_m` e `bairro`. São 8 por faixa, de 112 a 542 m.
- `terreno00` a `terreno30`: **31 terrenos à venda** para filial ou outra empresa, com `area_m2`, `largura_m`, `fundo_m`, `dist_reta_m` e `bairro`. Vão de 80 a 543 m da loja.
- `rival_restaurante_1`, `rival_restaurante_2`, `rival_restaurante_3`, `rival_farmacia`, `rival_supermercado` e `rival_shopping`: portas das lojas do magnata rival, com `tipo` e `bairro`. São provisórias, com letreiro simples, para trocar depois.
- `vaga_mansao00` a `vaga_mansao79`: as mansões do bairro nobre.
- `bairro_<nome>`: centro de cada bairro.
- `ponto_da_praia`: área livre na areia, guardada para o futuro quiosque do jogador.

## Bairros

- `orla_apartamentos`: torres e prédios coloridos de frente para a praia.
- `centro` e `centro_sul`: lojas e prédios, com a loja do jogador, a farmácia rival e o shopping.
- `latino`: casas brasileiras e latinas em volta de uma rotatória, com alguns prédios no meio.
- `eua`: casas americanas e canadenses, com becos sem saída.
- `europeu`: casas espanholas, portuguesas, italianas, francesas e alemãs, com a igreja barroca e uma praça.
- `asiatico`: casas japonesas, chinesas, tailandesas e indianas.
- `condominio`: casas iguais, com muro, portão e guarita.
- `misto`: casas com prédios no meio.
- `nobre`: só mansões.
- Parque com lago, caminhos, parquinho e quadras; estádio de futebol.

## Peças novas (`pecas/`)

Triângulos: rival_restaurante 4.010, rival_farmacia 1.310, rival_supermercado 2.248, shopping 2.672, estadio 2.910, igreja_barroca 4.070, guarda_sol 1.334, quadra_volei 284, parquinho 1.276, banco_praca 412, guarita 522, quadra_poli 694, fonte 1.356. Mesmo contrato das casas: origem no centro da base, frente para −Y do Blender (+Z do Godot), 1 material.

## Para depois (não agora)

- Mapa clicável com viagem rápida entre as lojas.
- Quiosque do jogador na praia, no `ponto_da_praia`.

O `.blend` editável e os scripts estão em `fontes_blender/cidade_v2/`. As versões finais da igreja, da fonte e das quadras estão nos arquivos `pecas2_ajustes_*.blend`; o resto das peças está em `pecas2.blend`. As peças novas foram modeladas do zero, sem fotos de referência.
