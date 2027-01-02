# Provador de cosplay e camarim de moda

O cliente descreve quem quer ser (geek) ou aonde vai (roupas). Quem joga liga as pistas às peças e veste o **cliente de verdade**, em 3D. Não há combinação exata: a nota vem do quanto o conjunto conta a história do pedido.

## Como se joga
1. Provador de cosplay (`est_cosplay`, loja geek, nível 8) ou Camarim de looks (`est_looks`, loja de roupas, nível 10).
2. A ficha traz a fala, a dificuldade (1 a 3) e a raridade. 🔥 = está na febre da semana.
3. Dez lugares do corpo em abas; grade de peças com foto; os tons da peça embaixo. Tocar de novo tira. Arrastar gira o cliente.
4. **Perguntar** (3): uma dica, as cores, o que ainda falta. Quem chega à nota máxima sem perguntar ganha 10% a mais.
5. **Espelho** (3 a 6, conforme a prática): de 0 a 5 corações e a parte mais fraca, em palavras.
6. **Ficou pronto**: no cosplay é aqui que o nome do personagem aparece. O cliente paga e sai andando vestido.

## A nota (`src/estilo/estilo.gd`)
Ideia 34% · pistas 26% · conjunto (vestido por inteiro, silhueta, sem arco-íris) 16% · cores 14% · gosto 10%, mais até 6 pontos de criatividade. Perfeito a partir de 0,80; bom a partir de 0,56. Um pedido pode ter mais de um jeito certo (`alt`): vale o melhor.

## Conteúdo
- **219 peças** em 10 lugares, com 704 variações de cor, em 14 coleções (duas básicas de graça; as outras abrem por nível, prática e dinheiro).
- **60 pedidos de cosplay** com personagem e obra inventados para o jogo, e **60 ocasiões de moda**. 12 fregueses fixos têm gosto próprio por cima da ocasião.
- Com o acervo básico já dá pra atender 31 cosplays e 37 ocasiões antes dos filtros de raridade.

## Como varia sem repetir (`src/estilo/pedido_estilo.gd`)
Raridade × progresso × febre da semana × dia especial × novidade × assunto. Um pedido atendido descansa 20 clientes (ou 60% dos possíveis, o que for menor), e só sai pedido que o acervo consegue cumprir. Medido em 300 sorteios por `tests/teste_estilo` (parte `sorteio`).

O bônus por prática se estabiliza no atendimento 30. O sorteio só aceita pedidos com pelo menos uma leitura viável nas coleções disponíveis. Cada tom da peça gera uma máscara das pistas que satisfaz. O teste combina uma máscara por lugar e trata roupa inteira como alternativa a blusa e calça. Assim um único vestido pode cumprir duas pistas, mas dois casacos incompatíveis não servem juntos.

Há leituras alternativas explícitas em 19 pedidos geek e 15 de moda. Em 15 de cada categoria há também uma segunda dica escrita nos três idiomas. As respostas acompanham a leitura mais bem avaliada no espelho se ela couber no acervo. O novo conteúdo inclui a faroleira que guia sonhos, o arquivo de nomes perdidos, a narração de campeonato, a estreia no remo, um plantão fotográfico de madrugada e a interpretação de um concerto em língua de sinais.

## O que fica guardado
`Jogo.extra("estilo")`: coleções, prática, álbum (melhor conjunto de cada pedido), fregueses e histórico. Save antigo começa com o acervo básico. A cada 10 páginas do álbum vem um presente.

## Mexer no conteúdo
| O quê | Onde |
|---|---|
| Peças e coleções | `fontes_dados/estilo_pecas.py` |
| Pedidos de cosplay / moda e fregueses | `fontes_dados/estilo_cosplay.py`, `estilo_moda.py` |
| Falas da tela | `fontes_dados/estilo_textos.py` |
| Desenho das peças | `src/estilo/traje_pecas.gd` (uma função `_f_<feitio>` cada) |

Depois: `python3 fontes_dados/estilo.py` (acusa pista que nenhuma peça cumpre) e `python3 fontes_dados/estilo_textos.py`.

Testes: `tests/teste_estilo.tscn -- dados|nota|sorteio|guardar|cliente|palco`. Fotos: `tests/prints_estilo`, `tests/prints_provador`. Mod Menu → Minijogos → Escolher pedido do provador.

Só 15 dos 30 modelos de cliente vestem o acervo: os outros têm óculos, tapa-olho ou quepe modelados no rosto, ou corpo menor. Eles não vêm por este serviço.
