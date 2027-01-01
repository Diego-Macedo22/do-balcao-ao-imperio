# Salão de beleza (ramo `salao`)

Abre no nível 7. Usa o motor `varejo` com as estações de serviço (`bancada_servico` com `"estacao": true`): o coração é o serviço, a prateleira
ajuda. A entrada do ramo em `data/negocios.json` tem `"chance_servico": 0.6`: seis em cada dez fregueses vêm por serviço.

| Estação | Nível no ramo | Serviços |
|---|---|---|
| Penteadeira de corte | 1 | corte, degradê, penteado, volume, tranças, babyliss, corte e escova, me surpreenda, penteado de festa, corte ousado, cabelão, transformação |
| Lavatório | 1 | lavar, hidratação |
| Mesa de manicure | 1 | manicure, francesinha, unhas decoradas, unha de gel, alongamento, unha de noiva |
| Secadores de capacete | 2 | cachos de capacete |
| Laboratório da cor | 3 | coloração, mechas de fantasia |
| Tronos de pedicure | 4 | pedicure, escalda-pés |
| Maca de massagem | 5 | massagem, pedras quentes |
| Cabine de estética | 6 | limpeza de pele, máscara de argila |
| Estúdio de tatuagem | 8 | tatuagem, tatuagem colorida |
| Balcão de piercing | 9 | piercing |
| Ofurô | 11 | dia de spa |

Cada serviço ainda pede uma quantidade de serviços já feitos (`precisa`). Sem a estação montada, ele não aparece.

## Regra do ramo
Tatuagem, piercing e estética são de brincadeira: caneta por cima do risco num braço de boneco, joia que gruda por ímã num molde de orelha,
argila e vapor. Sem agulha, sangue ou instrução real. Vale pra tudo que entrar depois.

## Onde fica
- `fontes_dados/salao.py`: catálogo, móveis, plantas e textos. `fontes_dados/salao_servicos.py`: os serviços. Níveis em `fontes_dados/niveis.py`.
- `fontes_dados/salao_modelos.py`: todos os modelos (estações, móveis, produtos e os `boneco_*` da bancada). `fontes_dados/salao_icones.py`: ícones.
- **Cabeleireiro**: `src/oficina/salao/` (seção abaixo). Os serviços dele ficam em `fontes_dados/salao_cabelo.py`.
- Minijogos só daqui, em `src/oficina/mini/`: `joia` (achar e encaixar), `francesinha`, `gel` e `alongar`.
- Dos outros usa `pintar` (com `base` e `macio`: zonas redondas em cima de um modelo), `ponto`, `ritmo`, `esfregar` e `traco` (com `tela`: "braco" ou
  "unha", e `cheio`: a cor que preenche o desenho no fim).

Depois de mexer: `python3 fontes_dados/salao_modelos.py; python3 fontes_dados/salao.py; godot --headless --import`.

## O cabeleireiro (`PalcoCabelo`)
O freguês de verdade senta, de capa, e o jogador faz o que quiser na ordem que quiser: pente, xampu, ducha, secador, tesoura, máquina, tônico,
spray, modelador, elástico e pomada. A cadeira gira (botões, arrastar fora do cabelo, roda do mouse, Q/E). O cartão mostra a foto do pedido.
- **`cabelo_vivo.gd`**: o cabelo é uma grade de 64 colunas × 21 linhas em volta da cabeça. Cada ponto tem altura, textura, cor, água, espuma,
  sujeira e nó; cada coluna, até onde desce. Ferramenta só muda número; a nota é a diferença pro `alvo`, que é outro CabeloVivo.
- **`penteado.gd`**: as receitas (`CORTES` × `TEXTURAS`). Corte novo = uma linha em `CORTES` e o texto `cab_estilo_<id>` em `salao_cabelo.py`.
- **`pedido_cabelo.gd`**: sorteia o pedido, dá a nota por quesito e diz o que falta (`falta`: é dele que saem o tutorial, a lâmpada de dica e o robô do teste).
- **Máquina**: pentes 0 a 4 (`PedidoCabelo.PENTES`), degradê baixo, médio e alto (`CabeloVivo.degrade_em`) e pezinho.
- **Tutorial**: some aos poucos com a prática (`PedidoCabelo.AJUDA`: 3, 8 e 18 atendimentos): linha pontilhada, contorno branco, mão mostrando o gesto.
- **Resultado**: satisfação vira nota, gorjeta e reputação em `ClienteServico.servico_pronto`.

### Duas versões do cabelo, pela opção de gráficos
| Gráficos | Cabelo |
|---|---|
| Baixa (`desempenho`) | só a superfície, com o desenho dos fios (`cabelo_base.gdshader`) |
| Média (`normal`) | volume + mechas, malha leve |
| Alta e Máxima | volume + mechas; no cabeleireiro e nos retratos, a malha cheia |

As mechas (`mechas.gd`, `fios.gdshader`) são uma malha só por textura, igual pra todo mundo. A grade vai pra placa em três texturas pequenas e o
shader põe cada mecha no lugar: cortar não refaz mecha nenhuma. Rabo, coque, maria-chiquinha e moicano são `cacho_preso.gd`. A troca vale na hora.
Medido sem placa de vídeo, 8 cabeças na tela: 56 ms (baixa), 111 ms (média), 242 ms (alta). **Não foi medido em celular.**

## Agenda
Todo dia chegam três pedidos de horário (até seis, conforme a casa cria fregueses fixos). Você marca os que dá conta na tela de qualquer
estação; a pessoa entra na hora, paga 35% a mais e, com nota boa, vira gente da casa. Marcou e não atendeu: nota ruim. O especialista contratado
também atende quem marcou. Tudo em `src/oficina/agenda_salao.gd`.

## Um serviço novo
Uma linha `servico(...)` em `salao_servicos.py`: id, estação, `precisa`, preço, passos `[minijogo, ajustes]` e os textos nos 3 idiomas. O que varia de
freguês pra freguês vai em `sorteia` e entra nos ajustes como `"$nome"`. Ícone `sv_<id>` em `salao_icones.py`. Desenho novo de tatuagem: um contorno
em `MiniTraco.DESENHOS` (uma linha só, sem voltar por cima).

## Testes e fotos
`teste_salao` (tudo do ramo), `teste_oficina -- salao`, `teste_ramos -- pronta salao`. Fotos: `tests/prints_salao.gd` (`planta 0-2`, `estacoes`, `minis`, `gente`).

## Pendências
- A unha feita não aparece no boneco (a mão dele não tem dedos).
- Na massagem, as costas são um boneco simples; a cabeça e as mãos têm mais acabamento.
