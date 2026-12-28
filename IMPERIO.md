# Império: filiais, banco, andares e a cidade à venda

Operação World Domination (25/12/2026). Protótipo jogável: dá pra comprar um terreno, erguer uma filial, contratar quem
toca, ir até lá, voltar e ver o que aconteceu. Este arquivo diz o que existe, como as peças se ligam, o que foi testado e
o que falta.

**Pra testar rápido:** no menu, **Demo: o império** (nível 25, tudo liberado, dinheiro na conta, uma filial aberta
com gerente, quatro andares e uma loja de esportes cheia no terreno do Centro mais perto da matriz).

## Como se joga

1. **Terreno.** No computador, **Casa Nova** mostra o mapa da cidade com um pino por lote, filtro por bairro, área, preço,
   movimento e quanto a freguesia gasta. Na rua, cada lote tem uma placa com o mesmo preço: chegando perto, o botão de
   ação abre a mesma ficha. À vista ou financiado (30% de entrada). "Traçar rota" põe a seta na tela até lá.
2. **Obra.** Cinco portes: lanchonete (nível 5, 1 dia), restaurante (nível 8, 2 dias), casarão (nível 11, 3 dias, já com
   o andar de cima), palacete (nível 15, 4 dias, três andares) e imperial (nível 25, 5 dias, quatro andares). Prédio maior chama mais gente e custa mais por dia; casarão
   e palacete pedem duas pessoas na cozinha e duas no salão. O lote vira canteiro e, no dia certo, a filial abre com a fachada dela na rua.
3. **Viagem.** Pela porta da filial ou por **Minha Rede → Ir pra lá**, **a qualquer hora do dia** e com as mãos vazias. Você chega
   com a loja funcionando: gente na fila e nas mesas, equipe trabalhando, o caixa e o estoque do dia até ali. A loja que
   você deixou continua com a equipe. Só não dá pra sair com o fiscal dentro ou com a loja fechando. Cada unidade é uma
   loja de verdade: planta, móveis, equipe, estoque, reputação e obras só dela; o dinheiro é um só.
4. **Gerente.** As unidades sem o jogador trabalham sozinhas o dia todo; Minha Rede mostra o "Hoje" de cada uma. O gerente repõe só o que falta, até o
   limite que você der, contrata, demite e manda consertar **se você deixar** (Minha Rede → Ordens). Quem não tem gerente
   abre no improviso e perde freguês.
5. **Banco Ameixa.** Um cofre só pra todas as lojas (`Jogo.dinheiro`), um empréstimo simples com o total escrito antes de
   assinar, quitação antecipada e uma lista do que entrou e saiu. Sem transferência, multa, nome sujo nem investimento.
6. **Projetos** (Minha Rede → Projetos): investimentos da empresa inteira, do nível 9 em diante.
7. **Caminho** (Minha Rede → Caminho): a evolução da loja em que você está, com metas, recompensas do 1 ao 25, especialidades e
   histórico. Regras em `PROGRESSAO_XP.md`.

## Níveis

| Nível | Abre |
|---|---|
| 2 | Crédito (capital de giro), zelador |
| 3 | Cursos pra equipe, garçom, cozinheiro, laje do 2º andar |
| 4 | Aplicação que rende, crédito de expansão, atendente, entregador |
| 5 | Terrenos, 1ª filial, financiamento de imóvel, gerente, lanchonete |
| 6 | 2 filiais, restaurante, elevador |
| 7 | 3 filiais, terraço (3º andar) |
| 8 | 4 filiais, casarão |
| 9 | **Central de Compras**: ingrediente 25% mais barato em toda loja; 6 filiais |
| 10 | **Campanha de propaganda**: 50% mais movimento por 3 dias na unidade escolhida; 8 filiais |
| 11 | **Cobertura** (4º andar, missão da Dona Neide) e fonte de salão |
| 12 | **Academia da rede**: curso 30% mais barato, 40% mais forte, intensivo um dia mais curto; 12 filiais |
| 13 | **Palacete**: porte novo, três andares, 80% mais movimento |
| 14 | **Sociedade com o Seu Bigode**: acabam promoção e boato, R$ 300 por dia na conta |
| 15 | **Sede do império**: gerentes com 20 pontos a mais e 20% mais gente em toda loja; coroa, estátua de ouro, 30 filiais |
| 16 | **Energia solar**: conta de luz pela metade em toda loja |
| 18 | **Torre Tech, Torre Geek e Magazine**: lojas de três andares |
| 19 | **Transportadora própria**: toda compra 8% mais barata |
| 20 | **Imperial**: restaurante de quatro andares |
| 22 | **Clube de fidelidade**: 10% mais paciência e 15% mais gorjeta em toda loja |

O que é da empresa abre pelo melhor nível entre as unidades. Cada unidade tem o próprio XP e nível (`PROGRESSAO_XP.md`).

### Quanto rende por dia (simulado)

Média de 5 sortes × 30 dias, filial no terreno mais barato, gerente e equipe com nota 60. Casarão e palacete com 2 + 2.

| Porte | Sem projeto | Campanha | Central | Sede |
|---|---|---|---|---|
| Lanchonete | R$ 127 | R$ 143 | R$ 164 | R$ 150 |
| Restaurante | R$ 174 | R$ 184 | R$ 220 | R$ 221 |
| Casarão | R$ 232 | R$ 423 | R$ 299 | R$ 378 |
| Palacete | R$ 295 | R$ 460 | R$ 376 | R$ 444 |

A campanha (R$ 250) quase não ajuda loja pequena com equipe no limite: a decisão é onde anunciar. Antes desta medição o
casarão lucrava menos que a lanchonete, porque o porte só aumentava as contas; agora ele também atrai (`atrai`).

Números em `data/imperio.json` (sistemas, bairros, portes, simulação, banco) e `data/progressao.json` e `data/evolucao.json` (XP e níveis, até o 25).

## Arquitetura

- **`Imperio`** (`src/core/imperio.gd`, estático, estado em `Jogo.imperio`): terrenos, obras, unidades. O jogador está
  sempre em UMA unidade: os campos de `Imperio.CAMPOS` no `Jogo` (dinheiro, estoque, equipe, layout, obra...) são os dela.
  As outras ficam guardadas em `unidades[id].estado`. Por isso o resto do jogo não precisou saber que existe filial.
  Nível, XP e histórico são de cada unidade; receitas e conquistas, da empresa.
- **`Imperio.trocar(id)`** guarda uma e abre a outra; **`Viagem`** (`src/ui/viagem.gd`) refaz a `Loja` por trás da cortina.
- **A loja nunca sai da origem do mundo.** É a cidade que se encaixa em volta do terreno dela (`Cidade.definir_origem`).
  Coisa medida a partir da matriz passa por `Cidade.da_matriz()` (o prédio do Bigode, o mapa).
- **`DiaUnidade`** (`src/core/dia_da_unidade.gd`): o dia de uma unidade anda em pedaços, guardados em `unidades[id].hoje`.
  `atualizar_rede()` traz todas até a hora de agora (abrir Minha Rede), `deixar` põe a equipe no comando quando o jogador
  sai, `entregar` passa pro `Jogo.registro` o que ela fez quando ele chega, e `fechar` termina na virada. O dia num pedaço
  só dá **exatamente** o relatório de antes; em pedaços, a mesma média.
- **Chegar no meio do dia:** `Imperio.trocar(id, ficou, caminho)` deixa em `Jogo.retomar` a hora, se está aberta, quantos
  esperam e a sujeira; `Loja._retomar_dia` põe os fregueses nos lugares. `Loja.passar_pra_equipe` faz o contrário: recolhe
  o dinheiro do balcão, entrega os pratos prontos e diz quantos ficaram na fila. O save no meio do dia (`andamento`) volta na mesma hora.
- **A equipe se cobre:** sem atendente, garçom ou gerente anotam; sem garçom, atendente ou gerente servem. O jogador tem a
  preferência: esperam `cobrir_colega_segundos` se ele estiver na loja. Pedido sem ingrediente volta pro quadro se houver
  outro que dá pra fazer. Prato que precisa de um fogo que a casa não tem não é vendido (`Proteina.fogos`).
- **`Imperio.simular`**: um dia sem o jogador (`DiaUnidade.fechar`), com o cardápio, o estoque e a equipe de verdade daquela loja. Demanda =
  movimento do bairro × reputação × preço × nível da unidade; capacidade = notas da equipe × liderança. Cada prato gasta
  as porções dele. Tudo vira relatório: `{clientes, perdidos, vendas, compras, salarios, fixo, lucro, fatos}`.
- **`Banco`** (`src/core/banco.gd`, estado em `Jogo.banco`): `lancar`, `pagar`, `contratar`, `quitar`. O empréstimo sai em
  parcelas diárias iguais, com o total escrito antes de assinar. Faltou dinheiro no dia: a parcela fica pra amanhã, sem multa.
  Save antigo com caixa por loja junta tudo no primeiro carregamento (`Banco.juntar_caixas`).
- **`Projetos`** (`src/core/projetos.gd`, estado em `Jogo.imperio.projetos` e `.campanhas`): cada projeto muda um sistema que
  já existia. `custo_caixa` é o preço de ingrediente do jogador e dos gerentes; `Imperio.atracao(id)` (porte × campanha ×
  sede) vale na filial simulada e na loja aberta; `Carreira` consulta a Academia; `DiaEspecial` consulta a sociedade.
- **`PainelImovel`** é a mesma ficha na placa (`TelaTerreno`) e no computador (`AppImoveis`): uma regra só pros dois.
- **`TerrenosCidade`**: placas, canteiros e fachadas. Uma malha por desenho, `visibility_range`; a cerca VENDE-SE da
  cidade some quando a obra começa (`Cidade.mostrar_lote_vazio`).
- **Andares** (`Loja.andares/andar_de/passagens/_celulas_vao(n)`): cada laje tem só o vão das escadas do andar de baixo e
  dos elevadores. Nas câmeras de cima aparece até o andar do jogador (`_mostrar_andares`); nos olhos, tudo.
- **`Elevador`** (`src/loja/elevador.gd`): cabine, uma porta por andar que só abre com a cabine nela, chamada por fora,
  painel por dentro (com dois andares vai direto). Tem uma lista de paradas e segue num sentido até acabar, como em
  prédio. `Loja.caminho` compara escada e elevador (distância, cansaço de subir, espera) e põe a cabine como ponto da
  rota; quem anda (`Cliente._andar`, `Funcionario._andar`) passa o passo pro `Elevador.conduzir`: esperar do lado da
  porta, entrar um de cada vez, ficar numa das 4 vagas e sair antes de quem entra. Dentro da cabine ninguém tem colisão,
  pra não trancar o jogador. `RegrasObra` não deixa tirar o elevador em uso nem a última descida de quem está em cima.

- **Ramos:** cada unidade tem um `ramo` e quem responde pelo que muda é o `Negocio` dele. Ver `VAREJO.md`.
- **`Operacao`** (`src/funcionario/operacao.gd`): as contas de gente e equipamento, iguais pra todo ramo.
  - **Vagas:** o limite de um cargo é o da tabela por tamanho (`config.json`, `vagas_cargo`) mais o que o layout tem além da
    loja de fábrica: chapa, segundo fogão, estação do chef, par de fritadeiras, caixa, balcão, oito lugares, andar em uso,
    estante, móvel de exposição. A área segura o exagero, e o painel diz o que abriria mais uma vaga.
  - **Várias peças iguais** (`PostosTrabalho`): cada um escolhe a sua pela distância, pelo que já está nela e pelo posto fixo,
    e reserva. Vendida ou quebrada no meio, ele escolhe outra.
  - **Turno** (`turno` na ficha: dia, manhã, tarde): fora dele a pessoa sai pela porta; meio turno paga 55% e cansa metade. Um
    de manhã e um de tarde dividem a mesma vaga.
  - **Quadro por cargo**: ocupação, cobertura, sobra ou falta de gente e de equipamento, com a dica do que fazer.
  - A filial simulada usa a mesma conta: sem fogo pra todos, os que sobram rendem 35%; geladeira a mais guarda mais.

Dependências: `Imperio` usa `Carreira` (notas e XP da equipe), `Obra`, `Dados`, `Cidade`; `Banco` e `Imperio` se chamam nos
dois sentidos (financiar terreno, cobrar parcela). A virada do dia é uma só: `Jogo.fechar_dia → Imperio.virar_dia →
Banco.virar_dia`. Sinais: `Eventos.imperio_mudou`, `Eventos.unidade_mudou(id)`.

## Os outros sistemas da operação

- **Equipe** (`src/funcionario/`, `src/ui/app_equipe.gd`): 3 ou 4 habilidades por cargo, de 0 a 100, que mudam tempo, erro,
  gorjeta, desperdício e paciência do cliente. Sobem com a prática ou com curso (a pessoa fica fora 1 ou 3 dias e continua
  recebendo). 12 características, sem pares contraditórios. Três candidatos lado a lado, que mudam por dia. O gerente
  também trabalha na loja aberta: repõe as estações, acalma cliente e apressa a equipe.
- **Mais de um por cargo:** as vagas crescem com a loja (`config.json` → `vagas_cargo`, `Jogo.tem_vaga`,
  `Imperio.tem_vaga` nas transferências):

  | Cargo | Loja inicial | 1ª ampliação | 2ª ampliação |
  |---|---|---|---|
  | Cozinheiro | 2 | 3 | 4 |
  | Atendente | 1 | 2 | 2 |
  | Garçom | 2 | 3 | 4 |
  | Zelador | 1 | 2 | 2 |
  | Entregador | 1 | 2 | 3 |
  | Gerente | 1 | 1 | 1 |

  Cada um pega o seu pedido, prato, sujeira ou entrega. `Funcionario.posto_ao_lado` dá um posto pra cada colega e
  `_lugar_livre_em` para um passo pro lado quando a peça já tem alguém. Dois atendentes abrem o segundo guichê, na frente
  do caixa (`Loja.guiches`). Cada entregador é um `Motoboy` com a moto dele, e com mais motos chegam mais pedidos. Na
  filial simulada, a cozinha e o salão já somavam todo mundo; agora os zeladores também.
  Medido com gente igual e 6 pedidos: cozinha de 222 s para 111 s, garçons de 46 s para 21 s, fila do balcão de 13 s para 9 s.
- **Navegador** (`src/ui/app_navegador.gd`): guia de restaurantes, notícias e rede do bairro com os dados do jogo; a
  pesquisa acha ingrediente, receita e lote e abre o app certo.
- **Moto** (`src/loja/grau_moto.gd`, `src/jogador/maos_guidao.gd`): puxar pra trás andando empina; soltar desce, passar do
  ponto cai pra trás. Mãos novas no guidão.
- **Asfalto Neon** (`src/arcade/asfalto_neon.gd`): recriado a partir do repositório `neon-asfalt` do Diego e jogado no
  Fliperama. Vieram o visual, o nitro, o raspão e a polícia. Ficaram de fora a física de carro, a IA e a garagem do original.
- **Cidade** (`src/cidade/`, `src/core/graficos.gd`): perfis Baixa, Média, Alta e Máxima; orçamento de quadro que encolhe o
  detalhe quando o aparelho não dá conta; 834 peças de rua (placas de bairro, floreiras, lixeiras, hidrantes); auditoria
  de posição (`fontes_dados/auditar_cidade.py`) com 80 itens movidos, 12 bancos alinhados e 3 assentados.
- **Bigode Lanches por dentro** (`src/cidade/interior_rival.gd`): entrar, falar com o dono e espiar o quadro uma vez por dia.
  Quem espia sabe a jogada de amanhã e corta pela metade o efeito dela.

## Cidade: antes e depois (chamadas de desenho | mil triângulos, mesma câmera)

| Vista | Baixa | Média | Alta | Máxima (nova) |
|---|---|---|---|---|
| porta | 69→73 \| 163→160 | 74→77 \| 180→175 | 78→82 \| 207→184 | 148 \| 273 |
| centro | 252→125 \| 270→221 | 260→137 \| 304→249 | 261→138 \| 330→266 | 168 \| 316 |
| orla | 244→113 \| 294→242 | 263→135 \| 345→289 | 292→167 \| 449→363 | 215 \| 483 |
| estádio | 36→36 \| 63→61 | 36→36 \| 63→61 | 71→71 \| 114→104 | 105 \| 166 |
| europeu | 66→68 \| 157→114 | 66→70 \| 166→120 | 80→85 \| 239→162 | 109 \| 227 |
| do alto | 58→58 \| 143→137 | 64→66 \| 163→153 | 116→118 \| 263→243 | 155 \| 338 |

- Memória de vídeo **subiu** uns 15 MB (Baixa 147→162, Média 161→176, Alta 179→194).
- Carga da cidade: 195 e 306 ms antes, 283 a 435 ms depois; medida ruidosa, pode ter piorado um pouco.
- **FPS e engasgos: sem conclusão.** Aqui só há renderização por software, com outros processos no mesmo processador.
  Precisa medir num aparelho de verdade (`tests/medir_cidade.tscn`).

## O que está em que pé

"Testado" = tem teste automático que passou. "Conferido em tela" = print do jogo rodando, olhado. Ninguém jogou ainda com as
mãos, nem em celular: **nada aqui está validado por uma pessoa**.

| Sistema | Estado | Testado | Conferido em tela |
|---|---|---|---|
| Terrenos: comprar na rua e no computador, à vista e financiado, vender | Implementado | `teste_imperio` | sim |
| Filiais: obra, inauguração, viagem, estado próprio, save | Implementado | `teste_imperio` | sim |
| Filial ao vivo: chegar, sair e salvar no meio do dia, "Hoje" em Minha Rede | Implementado | `teste_filial_viva` | sim |
| Gerente: repor, contratar, demitir, consertar, relatório | Implementado | `teste_imperio`, `teste_equipe` | sim |
| Banco: cofre único, extrato, empréstimo, parcela adiada, quitação | Implementado | `teste_imperio` | sim |
| Níveis 1 a 15 e o app Caminho | Implementado | `teste_imperio`, `testes` | sim |
| Projetos (Central, campanha, Academia, sociedade, Sede) | Implementado | `teste_imperio` | sim |
| Assinar a sociedade no trono do Bigode | Implementado | `teste_cidade_lod` | sim |
| Palacete | Implementado | `teste_imperio` | sim, por fora e no térreo |
| Fonte, estátua e coroa | Implementado | `teste_imperio` (existem e destravam) | sim |
| Equipe: ficha, habilidades, cursos, características, candidatos | Implementado | `teste_equipe` | sim |
| Mais de uma pessoa por cargo | Implementado | `teste_colegas` | cozinha, balcão, motos e telas |
| Vagas pelo equipamento, turnos, posto fixo, troca de cargo, painel Operação | Implementado | `teste_operacao` | as telas |
| Loja de artigos esportivos (`VAREJO.md`) | Implementado | `teste_varejo` | sim |
| 2º, 3º e 4º andar, escada, elevador, câmeras | Implementado | `teste_andares` | sim |
| Clientes e garçom no andar de cima | Implementado | `teste_andar_clientes` | só os clientes |
| Clientes e equipe no elevador | Implementado | `teste_elevador_gente` | só os clientes e o jogador |
| Grau na moto e mãos novas | Implementado | `teste_grau` | sim |
| Fliperama com Asfalto Neon | Implementado | `teste_asfalto` | sim |
| Navegador com três sites | Implementado | `teste_navegador` | sim |
| Perfis gráficos e menos chamadas de desenho | Implementado | `teste_cidade_lod` | sim |
| Detalhe adaptativo | Parcial | só com tempos inventados, nunca numa placa de vídeo | não |
| Posição e colisão da cidade | Implementado | `testes_cidade`, auditoria | sim |
| Bigode por dentro | Implementado | `teste_cidade_lod` | sim |
| Interiores dos outros prédios da cidade | Pendente | | |

## Testes desta versão

| Teste | Resultado |
|---|---|
| `tests/testes.tscn` em 6 fatias (suíte inteira) | 2413/2413 |
| Dia 0 jogado inteiro, nas três câmeras | 74/74 em cada |
| `teste_imperio` (rede, banco, gerente, save, demo, projetos, palacete) | 199/199 |
| `teste_filial_viva` (dia em pedaços, viagem, save, equipe sozinha, telas em 3 idiomas) | 633/633 |
| `teste_clientes_presos` (ninguém fica preso na loja) | 91/91 |
| `teste_andares` | 39/39 |
| `teste_andar_clientes` | 40/40 |
| `teste_elevador_gente` | 71/71 (ver "Queda do motor" abaixo) |
| `teste_colegas` | 77/77 |
| `teste_equipe` | 70/70 |
| `teste_operacao` (vagas, postos, turnos, troca de cargo, painel, pizza da equipe) | 139/139 |
| `teste_varejo` (loja de esportes inteira, equilíbrio, telas em 3 idiomas) | 123/123 |
| `teste_navegador` | 64/64 |
| `teste_grau` / `teste_asfalto` | 24/24 / 25/25 |
| `testes_cidade` / `teste_cidade_lod` | 13/13 / 33/33 |
| `fontes_dados/conferir_idiomas.py` | tudo certo |

O teste da tabela de níveis mudou: o topo passou do nível 10 para o 15.

Prints: `tests/prints_imperio.tscn -- <pasta> apps|mundo|filial|andares|niveis`, e também `prints_equipe`, `prints_grau`,
`prints_asfalto` e `prints_rival`.

## Problemas conhecidos e o que falta

- **Restaurante com a equipe sozinha: a loja viva atende menos que a conta.** Num dia sem ninguém ajudar, 13 a 15 fregueses
  contra uns 18. O cozinheiro
  faz um prato por vez e a carne leva uns 30 s na chapa. Ficar parado olhando rende menos do que estar em outra loja; ajudando,
  não. Na loja de esportes as duas batem. Não mexi no ritmo pra não desfazer o equilíbrio do lucro sem alguém jogar.
- **Ao sair no meio do dia**, o que estava no fogo ou na mão da equipe se perde (o freguês fica e pede de novo), e o crítico vira
  um freguês comum. A hora do rush não pesa na conta da equipe sozinha.
- **Ritmo e dinheiro** (preço de terreno, demanda, juros) foram ajustados por simulação. Falta alguém jogar.
- **Projetos não têm prédio próprio na cidade:** a Central, a Academia e a Sede são investimentos no computador, com efeito
  nas lojas. Não dá pra visitar.
- **Só o Bigode do outro lado da rua vira sócio.** Os outros prédios dele na cidade continuam cenário.
- **Elevador:** clientes, garçom e gerente usam. Atendente, cozinheiro e zelador trabalham só no térreo (a sujeira só
  aparece lá), então não têm por que subir. Só o garçom tem teste; o gerente anda com o mesmo código. Garçom no 3º andar
  e bebida no andar de cima também não têm teste.
- **Mesma cara pra quem tem o mesmo cargo e sexo** (só há um modelo de cada). O que muda é a cor do boné, do lenço ou da
  gravata, e o nome em cima da cabeça.
- **Colegas se atravessam andando.** Parados, cada um tem o seu lugar; no caminho, a equipe passa por dentro uma da outra,
  como já acontecia entre cargos diferentes.
- **Vagas por cargo e pedidos de delivery a mais** foram escolhidos por conta e teste automático. Falta alguém jogar e dizer
  se a folha de pagamento compensa.
- **Pizza da equipe:** o cozinheiro monta, assa e corta, e reserva a bancada e o forno. Quando erra,
  um corte sai torto e a nota cai. Pizza abandonada no forno é aproveitada no próximo pedido igual ou vai pro lixo.
- **Posto fixo** existe pra cozinheiro, atendente e operador de caixa. Os outros cargos escolhem sozinhos.
- **Fim de turno:** quem sai tem até 25 s pra terminar o que está fazendo; depois larga o pedido, que volta pro quadro.
- **Filial de esportes simulada** conta meio turno como meio dia, mas não percebe um turno descoberto como a do restaurante.
- **Lucro equilibrado por simulação** entre restaurante e loja de esportes (tabela no `VAREJO.md`). Falta alguém jogar pra dizer se
  o ritmo agrada.
- **Grau no toque:** não tem botão de freio separado. A sensação precisa ser provada num aparelho.
- **Bigode por dentro:** falta provar com a câmera de cima e com o dia acabando lá dentro.
- **Malhas leves da cidade** quase não simplificam mais. O próximo ganho de triângulos depende de refazer essas malhas.
- **Rede do bairro** guarda só os clientes de hoje; de ontem aparecem os fixos.
- **Celular:** os aplicativos foram conferidos na proporção de celular (20:9) e com letra muito grande, mas no computador, não num
  aparelho.
- **`_teste_clientes_nao_se_atravessam`** falhava de vez em quando desde antes (0,3% ou mais de sobreposição). Quem sai agora
  abre pra direita ao cruzar com quem chega, e os encontrões caíram de 8 a 10 por rodada para 3 ou 4. Ainda fica perto do limite.
- **`_teste_pizza`** ("põe molho_tomate") falhou uma vez na suíte e derrubou mais 4 checagens que dependem dela. Passou 5 em 5
  isolado e na suíte seguinte. Causa provável, não reproduzida: a animação da massa dura 1,06 s e o teste espera 1,2 s com o
  tempo 4× acelerado, então um quadro travado de uns 35 ms já basta.
- **`_teste_entrega`** ("caixa caiu na calçada") falhou uma vez: a caixa parou em z = 6,6 e o mínimo é 7,2. O lançamento é
  sorteado. Em 24 rodadas no código de antes e 24 no novo não se repetiu, e as distâncias foram parecidas.
- **`_teste_andar2`** ("o jogador sobe a escada andando") falhou nas duas rodadas com a suíte em 4 fatias e passou em 5 fatias e
  sozinho. Causa provável: o `_teste_bebidas_e_combo` deixava uma segunda loja viva, que mexia na vista e no tamanho das coisas
  dos testes seguintes (foi o que derrubou o `_teste_perspectiva` em 6 fatias). Corrigido, e a suíte agora acusa quem esquecer.
- **Queda do motor, rara e só nos testes sem tela:** `teste_elevador_gente` fechou com erro de memória numa rodada, com a máquina carregada. Pela
  pilha, foi na thread que mistura o áudio no modo sem tela, dentro do motor (o jogo não cria threads). Não se repetiu em
  32 rodadas do mesmo teste. Aconteceu de novo em 2 de umas 40 rodadas do `teste_clientes_presos` acelerado: é a thread do
  `AudioDriverDummy`, o áudio de mentira que só existe sem tela. A causa não foi achada; nunca foi vista com som de verdade.

## Próximos passos

1. Jogar no celular: FPS por perfil, toque nos aplicativos, grau e viagem.
2. Acertar o ritmo do cozinheiro sozinho com o da conta, depois de alguém jogar.
3. Mais interiores visitáveis na cidade, no molde de `InteriorRival`.
4. Refazer as malhas leves dos prédios.
