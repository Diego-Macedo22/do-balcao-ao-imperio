# Cidade maior: ficha técnica para o Claude

Substitui a maquete atual (12 endereços). Traçado inspirado em Copacabana (Rio), a partir do OpenStreetMap
(© colaboradores do OpenStreetMap, licença ODbL). Os nomes de rua do jogo são genéricos.

## Arquivos
- `assets/modelos/cidade/cidade_maior.glb`: versão leve para a mesa (vista de cima). 36 mil triângulos no total, 2,4 MB.
  Cada prédio virou uma caixa texturizada; todas usam um único atlas de 1024 px.
  Chão (ruas, quadras, praça, calçadão, areia, mar, morros) com 8,7 mil triângulos.
- `assets/modelos/cidade/cidade_maior_detalhada.glb`: mesma cidade com os modelos completos, para câmera perto.
  São 1.928 nós que reaproveitam 30 malhas (instâncias). Somando tudo dá 4,7 milhões de triângulos,
  então não dá para mostrar inteira de uma vez: use por bloco, com distância de visibilidade.
- `assets/modelos/cidade/predios/*.glb`: os 13 modelos soltos (prédios, lojas, quiosque, banca, posto, terreno, árvore, palmeira).
- `fontes_blender/cidade_maior/cidade.blend` e `pecas.blend`: fontes editáveis.
- `fontes_blender/cidade_maior/layout.json`: posição e rotação de cada construção, ruas e quadras.
- `fontes_blender/cidade_maior/relatorio.json`: contagens, triângulos por bloco e a lista completa de endereços e terrenos.

## Escala e eixos
- 1 unidade = 1 metro. A cidade tem 770 m de largura; de 0 a 740 m de quadras e mais 260 m de praia e mar.
- No Godot (Y para cima) o mar fica para o lado de -Z. A avenida da orla corre no eixo X, em z = 0.
- Para caber na mesa como a maquete atual (cerca de 1,24 m), escala em torno de 0,0012.

## Blocos (chunks)
`bloco_norte_oeste`, `bloco_norte_leste`, `bloco_sul_oeste`, `bloco_sul_leste` (divisão em x = 0 e z = 370) e `orla`.
Na versão leve cada bloco é uma malha só (`mini_<bloco>`), com 2 materiais (atlas + árvores/palmeiras).
Sugestão: mesa usa só `cidade_maior.glb`; ao aproximar a câmera, liga os nós do bloco correspondente em `cidade_maior_detalhada.glb`
com `visibility_range` (por exemplo, até 150 m).

## Marcadores (nós vazios, com extras do glTF)
- `loja`: porta da loja do jogador, em (57,5; 0,2; 254,8). O prédio é o nó `predio_da_loja`.
- `endereco00` a `endereco23`: portas de entrega. Extras: `faixa` (perto, medio, longe),
  `dist_reta_m` e `dist_ruas_m` (distância pela rua até a loja).
  8 perto (até 170 m), 8 médios (170 a 360 m) e 8 longe (mais de 360 m, até cerca de 500 m).
  Serve para a chance de atraso ou adiantamento que cresce com a distância e cai com o nível do entregador.
- `terreno00` a `terreno07`: terrenos baldios à venda. Extras: `area_m2`, `dist_reta_m`, `largura_m`, `fundo_m`.
  Ficam a 46, 100, 239, 283, 287, 366, 376 e 389 m da loja.
  O modelo do terreno (cerca branca, chão de terra e placa VENDE-SE) é um nó separado em cada arquivo:
  `lote_terrenoNN_mini` na leve e `lote_terrenoNN` na detalhada. Ao comprar, esconda esse nó e
  coloque a filial ou a nova empresa na posição e rotação do marcador `terrenoNN` (frente virada para a rua).

## Casas
As 39 casas da praça são as 8 fofas de `assets/modelos/cidade/casas/` (nomes `casa_*`). Se o Diego escolher outras casas,
basta trocar a malha pelo mesmo nome; elas ocupam a mesma pegada.

## Números por tipo
predio_faixas (3 cores): 750; loja_toldo (2 cores): 231; predio_artdeco: 80; torre_orla: 9; casas: 39;
terreno_vende: 8; árvores: 718; bancas de jornal: 7; quiosques: 6; postos de salva-vidas: 3; palmeiras: 29.
