# Salão de beleza (ramo `salao`)

Abre no nível 7. Usa o motor `varejo` com as estações de serviço (`bancada_servico` com `"estacao": true`): o coração é o serviço, a prateleira
ajuda. A entrada do ramo em `data/negocios.json` tem `"chance_servico": 0.6`: seis em cada dez fregueses vêm por serviço.

| Estação | Nível no ramo | Serviços |
|---|---|---|
| Penteadeira de corte | 1 | corte, degradê, penteado, volume, tranças, babyliss, corte e escova, me surpreenda, penteado de festa, corte ousado, cabelão, transformação |
| Lavatório | 1 | lavar, hidratação |
| Mesa de manicure | 1 | manicure, francesinha, unhas decoradas, unha de gel, alongamento, unha de noiva |
| Estação de esterilização | 2 | esterilizar os kits (trabalho da casa, sem freguês) |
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
- **Manicure e pedicure**: também em `src/oficina/salao/` (seção abaixo). Esponja, algodão e toalha: `fontes_dados/salao_unhas_modelos.py`; o resto das peças é do Duet.
- Minijogo só daqui, em `src/oficina/mini/`: `joia` (achar e encaixar).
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

## Manicure e pedicure (`PalcoUnhas`)
A mão (ou os pés) do freguês, no tom de pele dele, vista de cima, e a câmera em cima de **uma unha por vez**. Passa de unha com os botões, as
miniaturas do alto, deslizando na mesa, a roda do mouse ou Q/E, na ordem que quiser. Ferramentas: esponja, cutícula (palito e alicate), lixa (cinco
formatos), alongar, esmalte (14 cores), francesinha, enfeites, gel, cabine de luz, removedor e, nos pés, lixa de pé. Os oito serviços usam o mesmo palco.
- **`unha_viva.gd`**: a unha é o contorno do Duet com a ponta em 17 colunas (a lixa gasta uma a uma) e uma grade de 32 × 40 com esmalte,
  francesinha, gel e sujeira. A nota é a diferença pro `alvo`, que é outra UnhaViva. `unha.gdshader` e `esmalte.gdshader` desenham.
- **`mao_viva.gd`**: veste as unhas no modelo `mao_chibi` ou `pes_chibi` e põe as manchas da pele. Os lugares vêm dos nós do modelo.
- **`pedido_unhas.gd`**: sorteia o pedido (chave `unhas` do serviço em `salao_servicos.py`), dá a nota por quesito e diz o que `falta`: é dele que
  saem o tutorial, a lâmpada de dica e o robô do teste. A ajuda some com 3, 8 e 18 atendimentos.
- **`palco_unhas.gd`**: a mesa, com mundo e luz próprios (a loja não é desenhada por baixo). Faltando um fiapo, a ferramenta termina sozinha.
- **`retrato_unhas.gd`**: a foto do pedido e o antes e depois. Desenha uns quadros e para.
- O gel só conta depois da cabine, que seca todas as unhas de uma vez. Serviço novo: uma linha `unhas(...)` em `salao_servicos.py`.
- **Material, técnica e luz** (`material_unha.gd`): alongar com gel construtor, polygel ou fibra, no molde ou com tip; cada um puxa, ondula e pede luz do
  seu jeito. A cabine (`cabine_luz.gd`) tem os botões 30, 60 e 99 s (2, 2,9 e 3,9 s de verdade): luz de menos deixa mole, demais amarela e o removedor
  conserta. Gel comum pede 30, polygel 60, construtor e fibra 99.
- **Lixadeira** (móvel `carrinho_lixadeira`, nível 6 do ramo): quatro brocas (cone alisa, bolinha cutícula, cilindro ponta, feltro brilho). Sem ela, lixa de mão.
  O `coletor_coluna` (nível 7) puxa o pó.
- **Escalda-pés** (`spa_pes.gd`, serviço `escalda_pes` e o começo da `pedicure`): misturar quente e fria até 35,5 a 39,5 graus, sais (lavanda, menta, camomila),
  mergulhar, hidromassagem, tirar antes de enrugar e enxugar. Pele de molho lixa até cinco vezes mais rápido; água pelando faz o freguês pular.
- **Não foi medido em celular.**

## Higiene: a estação de esterilização (`src/oficina/salao/higiene/`)

- `Higiene` guarda 6 kits por loja (`Jogo.extra("higiene")`: limpos e usados). Serviço que mexe em cutícula abre um lacrado: +0,25 na nota do freguês.
  Sem kit lacrado o serviço sai igual, com -0,7 na nota. Salão sem a estação usa descartável: nada muda (por isso save antigo abre como estava).
- Serviço `esterilizar` (`quem: "casa"`), quatro passos curtos: `hig_lavar` (separar o usado do lacrado e escovar na cuba), `hig_envelope` (pôr no papel
  grau cirúrgico e selar a aba devagar), `hig_autoclave` (bandeja sem sobrepor, ciclo de material embalado, segurar a válvula até zerar; abrir antes
  espirra vapor) e `hig_tira` (seta escura guarda, seta rosa ou envelope rasgado volta). Nota "torto": só metade dos usados fica pronta.
- Equipe: vendedor, especialista, supervisor ou repositor sem serviço põe a autoclave pra rodar quando há mais usado que limpo.
- Base real: a orientação sanitária brasileira prefere **autoclave** (vapor sob pressão, material lavado e embalado, indicador conferido); estufa é calor
  seco, de ciclo longo, e há vigilância municipal que nem aceita; **cabine UV/LED não esteriliza**, só endurece gel. A marca que o Diego citou
  ("Idealize") não apareceu na busca: os modelos do jogo são próprios e sem marca.
- Modelos: `fontes_dados/salao_higiene_modelos.py` (os da cabine, do spa e da lixadeira: `salao_cabine_spa_modelos.py`); móvel, serviço e textos: `fontes_dados/salao_higiene.py` (o `salao.py` chama). Teste: `teste_higiene`.
  Mod Menu: "Kits de instrumentos". Foto de modelo solto: `tests/prints_modelo.tscn`.

## Agenda
Todo dia chegam três pedidos de horário (até seis, conforme a casa cria fregueses fixos). Você marca os que dá conta na tela de qualquer
estação; a pessoa entra na hora, paga 35% a mais e, com nota boa, vira gente da casa. Marcou e não atendeu: nota ruim. O especialista contratado
também atende quem marcou. Tudo em `src/oficina/agenda_salao.gd`.

## Um serviço novo
Uma linha `servico(...)` em `salao_servicos.py`: id, estação, `precisa`, preço, passos `[minijogo, ajustes]` e os textos nos 3 idiomas. O que varia de
freguês pra freguês vai em `sorteia` e entra nos ajustes como `"$nome"`. Ícone `sv_<id>` em `salao_icones.py`. Desenho novo de tatuagem: um contorno
em `MiniTraco.DESENHOS` (uma linha só, sem voltar por cima).

## Testes e fotos
`teste_salao` (tudo do ramo), `teste_unhas` (manicure e pedicure com o ponteiro de verdade), `teste_oficina -- salao`, `teste_ramos -- pronta salao`. Fotos: `tests/prints_salao.gd` (`planta 0-2`, `estacoes`, `minis`, `gente`) e `tests/prints_unhas.gd` (uma foto por passo).

## Pendências
- A unha feita não aparece no boneco (a mão dele não tem dedos): só na mesa, na foto e no antes e depois.
- `boneco_mao` e `boneco_pes` não são mais usados por nenhum serviço.
- Na massagem, as costas são um boneco simples; a cabeça e as mãos têm mais acabamento.

### Pesquisa da referência visual em 02/01/2027

Uma possibilidade para o nome lembrado é a [Idealclave La Belle de 8 litros, da Stermax](https://stermax.com.br/images_idealine/manuais/novembro2025/FT-idealclave_LA%20BELLE%208L.pdf). A ficha identifica uma autoclave. A semelhança de nome não confirma que seja o aparelho visto pelo Diego. Manter o desenho original sem marca. Consultar a [orientação da Anvisa sobre serviços de embelezamento](https://www.gov.br/anvisa/pt-br/acessoainformacao/perguntasfrequentes/servicos-de-saude/servicos-de-embelezamento/) ao rever higiene. Os tempos de jogo são ilustrativos. A penalidade por falta de kit na simulação não representa uma alternativa segura de atendimento.
