# Salão de beleza (ramo `salao`)

Abre no nível 7. Usa o motor `varejo` com as estações de serviço (`bancada_servico` com `"estacao": true`): o coração é o serviço, a prateleira
ajuda. A entrada do ramo em `data/negocios.json` tem `"chance_servico": 0.6`: seis em cada dez fregueses vêm por serviço.

| Estação | Nível no ramo | Serviços |
|---|---|---|
| Penteadeira de corte | 1 | corte, penteado, corte e escova |
| Lavatório | 1 | lavar, hidratação |
| Mesa de manicure | 1 | manicure, unhas decoradas |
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
- Minijogos só daqui, em `src/oficina/mini/`: `corte` (aparar na linha), `lavar` (espuma e enxágue), `modelar` (escova e secador no calor certo),
  `joia` (achar e encaixar). O boneco de cabeça é `src/oficina/salao/boneco_salao.gd`.
- Dos outros usa `pintar` (com `base` e `macio`: zonas redondas em cima de um modelo), `ponto`, `ritmo`, `esfregar` e `traco` (com `tela`: "braco" ou
  "unha", e `cheio`: a cor que preenche o desenho no fim).

Depois de mexer: `python3 fontes_dados/salao_modelos.py; python3 fontes_dados/salao.py; godot --headless --import`.

Coloração e mechas mudam o cabelo do freguês de verdade (`src/oficina/salao/cabelo_novo.gd`): repinta o quadrado do cabelo na paleta dele, até ele
ir embora. Corte e penteado não mudam a forma: os bonecos têm o cabelo colado na cabeça.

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
- Corte e penteado não aparecem no boneco (precisaria de cabelos soltos, ou de modelos novos).
- Na massagem, as costas são um boneco simples; a cabeça e as mãos têm mais acabamento.
