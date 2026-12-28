# Negócios: a empresa com mais de um ramo

O jogo deixou de ser só restaurante. Cada unidade da rede tem um **ramo**; hoje existem dois, `lanchonete` (cozinha) e
`esportes` (loja de artigos esportivos). Este arquivo diz o que é de todos, o que é de cada um e como pôr o próximo.

## O que é da empresa e o que é do ramo

| Da empresa toda (serve pra qualquer ramo) | De quem cozinha | De quem vende na prateleira |
|---|---|---|
| Terreno, obra, viagem, andares, elevador, reforma | Cardápio, estações, preparo | Mercadoria por cor e tamanho, exposição |
| Banco, projetos, níveis, relatórios, gerente | Feira de ingredientes | Fornecedores com prazo, mínimo e pechincha |
| Funcionário: ficha, habilidades, cursos, folha, turnos | Cozinheiro, atendente, garçom, entregador | Vendedor, especialista, caixa, repositor, estoquista, supervisor |
| Computador: Minha Rede, Casa Nova, Banco, Vagas & Cia, Casa Aconchego | Cardápio, Feira Express | Mercadoria, Fornecedores, Vendas, A Liga |
| Porta, dia, clientes chegando, limpeza, charme, câmeras | Mesas, delivery, louça | Provador, medidor de pé, zona de teste, caixa expresso |

- **`Negocio`** (`src/negocios/`) é quem responde "que loja montar, que cargos, que móveis, que porte, como simular um dia sem o
  jogador". `NegocioRestaurante` e `NegocioVarejo` são os dois motores; os ramos vêm de `data/negocios.json`.
- **`LojaVarejo`** herda de `Loja`: paredes, obra, dia e câmera são as mesmas. `ClienteVarejo` herda de `Cliente`;
  `EquipeVarejo`, de `Ajudante`.
- **`Mercadoria`** (estado em `Jogo.mercadoria`, um por unidade) é a única que mexe em estoque. A regra que o teste cobra:
  peças que saíram = peças vendidas, mesmo fechando o jogo com produto na mão.
- Os aplicativos de mercadoria aparecem no computador de qualquer unidade se a empresa tem uma loja de prateleira, e
  administram de longe com o caixa **daquela** loja. Os da cozinha só aparecem na cozinha.

## A loja de artigos esportivos

**Pra abrir:** nível 5, um terreno, e em "O que construir?" escolher Artigos esportivos. Portes: Loja de bairro (R$ 6.400),
Loja de avenida (12.800), Megaloja (22.000) e Arena do Esporte (33.000), que também dá pra financiar. O prédio vem com a
primeira leva de mercadoria.

**Uma venda, do começo ao fim:** o freguês entra com perfil, verba, gosto e tamanhos dele → olha a mercadoria exposta → pega
sozinho ou levanta a mão → você conversa (qual argumento pesa pra esse perfil?), mede o pé se ele não sabe o número, vai
buscar no estoque → ele prova no banco, no provador ou na zona de teste → decide → fila → caixa, com leitor e a oferta de
última hora → sacola. Sem o tamanho, você oferece um parecido ou perde a venda, e a falta fica anotada pra próxima compra.
A equipe faz cada um desses passos sozinha.

**Catálogo:** 127 produtos de 97 tipos (254 produto-cor, 748 combinações com o tamanho), 12 marcas inventadas, 12 setores
(futebol, corrida, academia, torcida, quadra, moda, raquetes, natação, lutas, ciclismo, aventura, skate). Tamanho e cor são
variação de um produto só. Cada setor se abre com nível e dinheiro.

**A Liga:** 12 dos 23 times inventados jogam uma rodada por dia. Time ganhando vende mais camisa, e o campeão dobra a procura
por uns dias. Quem lê a tabela compra antes.

**Compra:** 7 fornecedores com catálogo, prazo, frete, mínimo e desconto por volume próprios. A parceria cresce com o que se
compra, e dá pra pechinchar uma vez por dia. O pedido chega em caixa na calçada: alguém tem que guardar.
Compra-se por **lote fechado** (camisa e roupa de 5 em 5, calçado de 4 em 4, bola de 3 em 3, bicicleta uma a uma; o tamanho
sai do tipo de móvel, em `LOTES`, e peça de custo acima de R$ 250 vem sozinha). A mercadoria custa de 58% a 72% do preço de venda.

**Preço:** por produto, no móvel ou no computador. Caro espanta, barato gira; a margem do calçado é menor que a do acessório.
Encalhou? Ponha em oferta.

**Equipe:** até 8 vendedores, 4 especialistas, um operador por caixa montado, 6 repositores, 4 estoquistas, 3 zeladores, 2
supervisores e um gerente, conforme área, móveis, estantes e caixas. Dois nunca atendem o mesmo freguês nem repõem o mesmo
móvel. Turnos, posto fixo e comparação são os mesmos do restaurante.

## Um ramo novo de prateleira (roupa, brinquedo, pet, eletrônico...)

1. `data/negocios.json`: uma entrada com `"motor": "varejo"`, cor, nível, cargos, portes, fachada e prédio.
2. `data/varejo/<ramo>.json`: tipos, produtos, marcas, setores, fornecedores e perfis. O de esportes sai de
   `fontes_dados/esportes.py`; copie o gerador, não o JSON.
3. `data/layouts/<ramo>.json` e os móveis: `fontes_dados/esportes_loja.py` é o modelo.
4. Modelos em `assets/modelos/produtos/<ramo>/` e `assets/modelos/loja/<ramo>/`, com as regras de pivô do `ESPORTES.md`.
5. `data/primeiros_passos.json` (mentor, visita, kit de móveis, primeira compra, metas do `Caminho`), textos `tut_<ramo>_...` em
   `data/textos/primeiros_*.json` e o canal de TV (`fontes_dados/canais_tv.py`).
6. Textos `ramo_`, `porte_`, `setor_`, `vtipo_`, `vdesc_` nos três idiomas (`fontes_dados/conferir_idiomas.py` confere).

Opcionais: `inicial.vitrine` (os produtos caros que a loja nova compra primeiro, pra abrir com o que chama gente), `setores` no
porte (setores a mais já abertos), `verba` no perfil (quanto mais que os outros ele traz) e `compartilha` nos móveis. A loja de
tecnologia (`fontes_dados/tecnologia*.py`, `fontes_blender/tecnologia/`, `tests/teste_tecnologia.tscn`) usa todos.

Não precisa de código novo, a não ser que o ramo tenha uma mecânica só dele (o medidor de pé e a Liga são as dos esportes).
Ramo que não é prateleira nem cozinha (academia, cinema) precisa de um terceiro motor: outra classe filha de `Negocio`.

## Equilíbrio com o restaurante

Lucro por dia com a equipe mínima, um gerente e as ordens de fábrica, média de 24 dias em 4 sorteios
(`godot --headless res://tests/medir_balanco.tscn`; o `_balanco` do `teste_varejo` cobra a faixa):

| Restaurante | Lucro por dia | Loja de esportes | Lucro por dia | Antes |
|---|---|---|---|---|
| Lanchonete | R$ 147 | Bairro | R$ 215 | R$ 1.131 |
| Casarão | R$ 524 | Avenida | R$ 480 | R$ 1.979 |
| Palacete | R$ 678 | Megaloja | R$ 777 | não medido assim |
| | | Arena | R$ 889 | não medido assim |

Loja de tecnologia, na mesma conta: Bairro R$ 226, Avenida R$ 536, Megaloja R$ 747.

O preço de venda não mudou. Mudou o que se gasta: mercadoria mais cara e em lote, conta de luz e manutenção maiores, e obra
mais cara. A prateleira paga a obra em 32 a 43 dias; a cozinha, em 19 a 32.

## Desempenho

Medido com `tests/medir_desempenho.tscn` no perfil Desempenho (o do celular), com 7 fregueses e 8 funcionários, sem a cidade:

| Loja | Chamadas de desenho | Mil triângulos |
|---|---|---|
| Bairro | 136 a 190 (antes 233 a 287) | 101 a 117 (antes 121 a 150) |
| Avenida | 155 a 193 (antes 238 a 328) | 116 a 137 (antes 133 a 176) |
| Arena, 3 andares | 180 a 225 (antes 299 a 402) | 135 a 163 (antes 152 a 202) |
| Restaurante, 7 clientes, sem equipe, com a cidade (comparação) | 90 a 148 (antes 134 a 229) | 72 a 135 (igual) |

Cada móvel é um desenho por textura (`MalhaLeve` junta as partes e a cor de cada uma vai pro vértice; pintar um lado desfaz e
junta de novo), a roupa do funcionário é uma malha só (`Avental.costurar`) e o nome em cima da cabeça some a 11 m. O
código de uma loja cheia custa de 2,3 a 3,3 ms por quadro neste computador, sem desenhar. **Falta medir num celular.**

## Testes

O que travava com a loja andando (25/12): o repositor recalculava a loja inteira a cada 12 s, e cada venda remontava o móvel na hora. Agora
`Mercadoria.organizar` só olha o que tem no estoque e não repete conta à toa, e a malha do móvel é feita em outro fio (`JuntaMalhas`).

`godot --headless --fixed-fps 60 res://tests/teste_varejo.tscn` roda tudo; `-- _computador _save` roda só esses;
`-- prints <pasta> [porte]` e `-- telas <pasta> [salao] [en|es] [grande]` tiram fotos. O `_telas_cabem` abre todas as abas do
computador nos três idiomas, com letra normal e muito grande, e falha se alguma vaza da janela.

## Conhecido e pendente

- Ninguém jogou com as mãos nem num celular; preço, movimento e lucro foram ajustados por simulação.
- Os 7 sons novos (cabide, cortina, bipe do caixa e outros) estão no mesmo volume dos outros 228 e não estouram nem cortam, pela
  medida. Falta alguém ouvir.
