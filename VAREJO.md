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

**Pra abrir:** nível 5, um terreno, e em "O que construir?" escolher Artigos esportivos. Portes: Loja de bairro (R$ 3.800),
Loja de avenida (7.800), Megaloja (14.500) e Arena do Esporte (24.000), que também dá pra financiar. O prédio vem com a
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
5. Textos `ramo_`, `porte_`, `setor_`, `vtipo_`, `vdesc_` nos três idiomas (`fontes_dados/conferir_idiomas.py` confere).

Não precisa de código novo, a não ser que o ramo tenha uma mecânica só dele (o medidor de pé e a Liga são as dos esportes).
Ramo que não é prateleira nem cozinha (academia, cinema) precisa de um terceiro motor: outra classe filha de `Negocio`.

## Desempenho

Medido com `tests/medir_desempenho.tscn` no perfil Desempenho (o do celular), com 7 fregueses e 8 funcionários, sem a cidade:

| Loja | Chamadas de desenho | Mil triângulos |
|---|---|---|
| Bairro | 233 a 287 | 121 a 150 |
| Avenida | 250 a 338 | 131 a 168 |
| Arena, 3 andares | 299 a 402 | 152 a 202 |
| Restaurante, 7 clientes, sem equipe, com a cidade (comparação) | 138 a 249 | 71 a 135 |

Quem mais gasta é gente (cerca de 6 malhas por pessoa, mais a sombra), não mercadoria: cada móvel cheio é uma malha só. O
código de uma loja cheia custa de 2,3 a 3,3 ms por quadro neste computador, sem desenhar. **Falta medir num celular.**

## Testes

`godot --headless --fixed-fps 60 res://tests/teste_varejo.tscn` roda tudo; `-- _computador _save` roda só esses;
`-- prints <pasta> [porte]` e `-- telas <pasta> [salao]` tiram fotos.

## Conhecido e pendente

- Ninguém jogou com as mãos nem num celular; preço, movimento e lucro foram ajustados por simulação.
- Os 7 sons novos (cabide, cortina, bipe do caixa e outros) não foram ouvidos por ninguém.
- Modelos abaixo do ideal: top fitness, bola de futebol americano e nadadeira. A mochila de trilha passa da altura da
  prateleira da gôndola, e nadadeira e cachecol são mais compridos que a fileira de ganchos.
