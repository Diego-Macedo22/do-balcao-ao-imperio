# Obra: o que pegamos do The Sims e do House Flipper

O jogador monta e edita a loja do jeito que quiser. Esta é a lista das mecânicas de construção dos dois jogos, convertidas pro nosso (celular, primeira pessoa) e o estado de cada uma.

| Mecânica | De onde vem | No nosso jogo | Estado |
|---|---|---|---|
| Comprar, mover, girar e vender móveis livremente | The Sims (modo compra), House Flipper | Casa Aconchego no PC + mover (F) e vender (V) na loja | ✅ |
| Encaixe em grade e encostar na parede | The Sims | Grade de 30 cm nos tampos; móvel gruda na parede e no vizinho | ✅ |
| Paredes módulo a módulo (pôr, tirar, mudar de lugar) | The Sims (ferramenta de parede), House Flipper (marreta e construir parede) | Aba **Obra** da Casa Aconchego: parede de 1 m e dez portas. As paredes de dentro (inclusive a da cozinha) são móveis e vendáveis; giram de 90 em 90° e se alinham sozinhas | ✅ |
| Empurrar a parede inteira de um cômodo | The Sims 4 (puxar a parede com as setas) | PC → Reforma → Parede da cozinha: **Cozinha maior / menor** (0,5 m por vez), com a janela e a porta indo junto | ✅ |
| Ampliar o terreno | The Sims (tamanho do lote), Gas Station Simulator | Ampliação no PC: a loja cresce pros lados **e pra trás** (cozinha 1 m mais funda a cada uma), tudo da cozinha vai junto | ✅ |
| Pintura e piso | The Sims (pintar parede/cômodo), House Flipper (rolo e azulejo) | PC → Reforma: pintura e piso da loja toda | ✅ (por cômodo: depois) |
| Decoração que vale onde fica | The Sims (ambiente do cômodo) | Charme da loja + enfeite perto da mesa/balcão vale mais (cantinho completo) | ✅ |
| Limpeza como parte da obra | House Flipper | Dia 0 com a loja abandonada (pó, teias, mofo) | ✅ |
| Desfazer e refazer | The Sims | Botões Desfazer (Ctrl+Z) e Refazer (Ctrl+Y) no modo Obra: até 30 mudanças de parede, porta e móvel, com o dinheiro | ✅ |
| Conta-gotas (copiar o móvel) | The Sims | — | depois |
| Pintura por parede/cômodo | The Sims, House Flipper | — | depois |
| Segundo andar e área externa | The Sims, Restaurant Tycoon 2 | — | depois |

## Modo Obra visto de cima (dez/2026, estilo The Sims FreePlay)
Botão **Obra** (a qualquer hora: com a loja aberta, os clientes seguem a vida e o que está em uso não sai do lugar, ver `src/loja/regras_obra.gd`) → câmera de cima, sem teto, paredes baixas, grade de 0,5 m.
Um dedo arrasta a vista/peça, pinça = zoom, dois dedos giram: o chão que estava embaixo de cada dedo continua embaixo dele, e a vista só gira depois de uma torcida de uns 12° (quem só quer aproximar sempre torce um pouco). (PC: roda, botão direito, Q/E, R gira a peça).
O botão **Câmera** (ou **C**) alterna a vista inclinada e a de cima. **Ver tudo** (ou **Home**) enquadra a loja inteira no pedaço da tela
que a interface deixa livre (`area_livre` e `enquadrar`); é assim que a Obra abre e que a aula leva a vista até onde a mão vai mostrar.

**Pegar direto:** com o mouse, clicar numa peça e arrastar já leva; com o dedo, segurar 0,28 s (na ferramenta Portas a porta vem na hora). Parede
não entra nisso, pra ninguém arrancar uma sem querer. O toque vale pelo que se **vê**: o raio bate na altura baixa em que a parede está desenhada,
e quem erra por pouco (26 px no dedo, 8 no mouse) pega a peça mais perto. As bolinhas de esticar também são comparadas na tela.
Ferramentas: Mover, Comprar (catálogo), Parede (arrasta, R$ 60/m), Cômodo (retângulo, liberado na 1ª missão), Portas,
Demolir, Tinta (cada lado da parede com sua cor, ou a parede toda), Piso (retângulo, R$/m²) e Missões da **Dona Neide**.
Código: `src/loja/modo_obra.gd` (gestos e tela), `src/loja/obra.gd` (missões). Peças que faltam: `PESQUISA_CONSTRUCAO.md`.

### Uma regra pra tudo: nada muda antes do Confirmar
Parede, cômodo e porta ficam na **prévia** até Confirmar (Enter) ou Cancelar (Esc). A faixa de cima diz o estado, sempre com cor
e desenho: escolhido, cabe, não cabe (e quem está no caminho, pelo nome), pronto, cancelado. Na prévia:
verde = novo, branco = já tem parede ali e fica como está, vermelho = não dá, laranja = parede que cede lugar pra porta.
Tocar fora com uma porta ou parede mexida e não confirmada devolve tudo ao lugar.

### Paredes (`src/loja/paredes.gd`)
Toda a conta de parede mora ali, e o modo Obra, o móvel na mão e as reformas do PC perguntam pra ela. Três regras:
1. A grade é de 1 m a partir do canto da loja, **mas a linha de uma parede que já está ali manda na da grade** (a da cozinha fica em -1,8).
2. Parede encosta em parede (quina, T, cruz). Não fica em cima de outra, nem colada, nem chega no meio de uma porta.
3. O que existe não é mexido: o plano aproveita o trecho pronto e constrói só o que falta, **tudo ou nada**.

O comprimento vai no save (`"comp"`, em metros; sem ele, 1 m). `Paredes.ajustar_pontas` fecha as quinas no desenho, portas e janelas
inclusive: numa quina só uma das duas peças cobre o canto (a parede lisa, se a outra é porta). Quem cresce a
loja ou anda com a parede da cozinha usa `encostadas` + `seguir`, senão abre vão. Na navegação, parede entra por
`Navegacao.bloquear_peca`: pela espessura de verdade ela caía na divisa das células e todo mundo passava por dentro.

### Portas (`src/loja/porta_parede.gd`)
A porta é **uma peça só**: parede com vão, moldura e folhas. Ocupa um pedaço da parede e anda de 50 em 50 cm por ela.
Pôr abre a parede; mover fecha o lugar antigo e abre o novo; girar vira o lado; **Modelo** troca no lugar (paga a nova menos metade da
velha); tirar fecha a parede na cor em que ela estava. Abre sozinha pra jogador, equipe e cliente.
Com as paredes baixas da Obra, o pedaço de parede em cima do vão some (`sem_verga`), senão atravessaria a folha; ao sair, volta.

| Peça | Nível | Preço | Largura | Como abre |
|---|---|---|---|---|
| `porta_madeira` | 1 | 150 | 1 m | gira |
| `parede_porta` (vai-e-vem) | 1 | 180 | 1 m | balança |
| `porta_arco` | 1 | 220 | 2 m | sempre aberta |
| `porta_saloon` | 2 | 200 | 1 m | balança |
| `porta_vidro` | 2 | 280 | 1 m | balança |
| `porta_moderna` | 3 | 320 | 1 m | gira |
| `porta_correr` (celeiro) | 3 | 380 | 2 m | corre por fora |
| `porta_dupla` | 4 | 540 | 2 m | duas folhas |
| `porta_automatica` | 5 | 820 | 2 m | corre pros lados |
| `porta_gala` | 6 | 960 | 2 m | duas folhas |

Porta nova: modelos em `fontes_blender/portas/portas.py` (folha com a dobradiça na origem, crescendo pra +X; moldura centrada) e uma linha
em `data/construcao.json` com `"script": "porta_parede"` e a ficha `"porta"`: `vao` [largura, altura], `centro`, `livre` [de, até] (o que
não é passagem fica sólido), `moldura`, `tipo` (gira, balanca, corre, aberta), `folhas` [[modelo, x da dobradiça, lado]]. O nome vai em `peca_<id>`.

### Aulas de obra (`src/loja/tutorial_obra.gd`)
Doze aulas de 1 a 4 passos: olhar, ferramentas, parede, cômodo quadrado, retangular, ligar numa parede, pôr porta, mudar porta, mover móvel, girar,
tirar e desfazer, corrigir e cancelar. Cada uma aparece na primeira vez que a pessoa usa aquilo. A mão (`src/ui/mao_guia.gd`) faz o gesto
num lugar que serve naquela loja, e o passo só anda com a ação de verdade (sinal `ModoObra.aconteceu`). Errou, ou parou 11 s: uma dica curta.
Dá pra pular, desligar e rever no botão do capacete ou em **Como jogar → Obra**. O material da aula é grátis uma vez (e por isso não rende na
demolição). No fim, o que foi construído só pra treinar pode sair: "Quer deixar na loja?" com **Tirar** e **Deixar** (sem resposta, fica). O progresso vai no save: `Jogo.aulas_obra`. Texto com tecla tem a versão `_toque` pro celular (`ModoObra._dica`).

### Desfazer e refazer (`src/loja/historico_obra.gd`)
Guarda a lista de peças antes e depois de cada mudança e devolve só a diferença. Com a loja aberta, recusa se alguém estiver no lugar.
Refazer é o passo contrário, guardado na hora de desfazer: cobra de novo, e qualquer mudança nova apaga o que havia pra refazer.

### Cômodo sem porta (`src/loja/comodos.gd`)
Olha só as paredes: o que não se alcança da entrada (ou da escada, nos andares de cima) e tem 1,5 m² ou mais é cômodo fechado. A loja avisa ao abrir o save e
ao sair da Obra, e a Obra já abre com a vista em cima dele.

### Testes
`tests/teste_obra.tscn` faz os gestos de verdade (dedo desce, arrasta, solta): cômodos de sete tamanhos, os quatro jeitos de arrastar, junções, quinas,
perto da parede da cozinha e de fora, portas, desfazer e refazer (parede, porta, tinta, piso, compra e venda), pinça, cômodo sem porta, loja aberta, save novo e antigo, 2º andar e as doze aulas, cada uma
completada só imitando a mão. Um pedaço: `-- _comodos _juncoes`.

`tests/teste_obra_sorte.tscn` faz gestos sorteados (parede, cômodo, porta, mover, trocar, demolir, desfazer, refazer) e confere depois de cada um
que nada se sobrepôs, que as quinas fecham e que prévia e desfazer não mexem na loja nem no dinheiro; no fim, salva e abre de novo: `-- <semente> <quantas> <gestos>`. Quando acha algo, a mesma semente repete.
`tests/prints_obra_aulas.tscn` fotografa cada passo de cada aula: `-- <pasta> toque 1600x720 es letra=2 so=porta`.

### Cores e materiais dos móveis (24/12)
Tocar num móvel → **Cores**: escolhe a parte (tampo, pés, assento, metal, puxador...) e toca numa bolinha: madeira (8, cada uma com
seu veio), metal (7), pintura (14), estofado (10) ou pedra e azulejo (7). Muda na hora, é de graça, "Todas iguais" veste as peças
repetidas e a bolinha "Original" volta ao de fábrica. Fica no save, na entrada da peça: `"acabamento": {"tampo": "madeira/nogueira"}`.
- Cores e quais materiais cada parte aceita: `data/acabamentos.json`. Código: `src/core/acabamentos.gd` e `src/ui/painel_acabamento.gd`.
- Um móvel entra sozinho no sistema quando os materiais do .glb se chamam `<id>_<parte>` (`DIRECAO_ARTE.md`, seção 2).
- Modelo com atlas próprio (Duet): só cor, metal e brilho mudam; a textura fica.

## 2º andar e escada (20/12)
Missão **Laje nova** da Dona Neide (nível 3, depois do Pátio) libera o 2º andar: o teto vira laje andável
(`Loja.ALTURA_ANDAR` = 3,18 m) com guarda-corpo em volta. A **Escada** (aba Obra, R$ 450) só vai no térreo,
encaixa na grade de 1 m e abre o vão na laje; o jogador sobe andando. No modo Obra, ▲/▼ troca de andar
(paredes, móveis e decoração funcionam lá em cima; piso por área só no térreo por enquanto).
Demo já vem com o 2º andar liberado.
Código: `src/loja/escada.gd` (degraus e rampa em código, até o Duet mandar o modelo), `Loja._montar_andar2`.

## 3º andar, elevador e gente subindo (25/12)
A missão **Terraço** (nível 7, depois da Laje nova) libera o 3º andar. A escada agora também vai no 2º, e o **Elevador**
(aba Obra, R$ 2.400, nível 6) atravessa todas as lajes: ocupa 2 × 2 m, pede 1 m livre na porta e o mesmo espaço livre em
cada andar. Cada laje só tem o vão do que passa por ela. Nas câmeras de cima some tudo acima do andar do jogador, inclusive
a caixa do elevador. Cliente reserva mesa de cima, sobe a escada, come e desce; sem escada, a mesa de cima não vale
como lugar (elevador ainda é só do jogador). Código: `Loja.andares/andar_de/chao_em/passagens/_celulas_vao(n)`,
`Loja.caminho` (junta as grades dos andares pela rampa), `src/loja/elevador.gd`.
