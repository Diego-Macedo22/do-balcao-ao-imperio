# Desempenho, gráficos e carregamento

O aparelho de referência é o **iPhone 15 do Diego, na versão web** (Safari, WebGL 2, renderizador `gl_compatibility`, sem
threads). Aqui não há iPhone: tudo abaixo foi medido no Chromium com placa de vídeo por software. Isso mostra o que ficou mais
leve e quanto; **não diz quantos FPS o iPhone faz.** Esse número só ele dá.

## O que pesava e o que mudou (31/12/2026)

| Problema | Causa | O que mudou |
|---|---|---|
| Máxima não ficava mais bonita, só mais lenta | o perfil do computador valia no celular: 3 milhões de pixels com MSAA 8× (que o Safari nem tem) | tabela `CELULAR` em `graficos.gd`: cada qualidade tem um orçamento de pixels pro 3D e gasta a sobra no que se vê |
| Engasgos | o reflexo do céu era refeito a cada quadro por causa do `TIME` no shader | relógio global próprio (`Ceu`); o reflexo só é refeito quando a hora muda |
| Engasgos ao abrir e ao aparecer coisa nova | malhas juntadas em tempo de execução, lendo de volta da placa | `ModelosProntos`: `tests/assar_modelos.tscn` junta na exportação (410 arquivos, 15,5 MB) |
| Sombras tremendo | o sol andava um pouquinho por minuto e redesenhava a borda inteira | ele anda em passos que ninguém vê (`Ceu._mirar_sol`) |
| Chão piscando perto do deck | sombra de contato e poça de luz no mesmo plano do piso | as duas são puxadas pra câmera no shader |
| Página baixava tudo de novo | um `.pck` de quase 300 MB sem cache | `web/pedacos.py` e `web/carga.js`: pedaços comprimidos, guardados no aparelho |

## Medidas

| O quê | Antes | Depois |
|---|---|---|
| Montar a lanchonete no navegador | 12,2 s | 2,1 a 2,5 s |
| Leituras de volta da placa ao abrir | 2678 | 862 a 1098 (quiosque), 1582 (lanchonete) |
| Primeira visita (dados baixados) | 296,7 MB | 193,6 MB |
| Segunda visita, mesma versão | tudo de novo | 0,5 MB |
| Motor pronto, com rede limitada | 25,7 s | 7,0 s |
| Pixels que piscam no quiosque com a câmera parada | 0,73 % | 0,43 % |

Última medida da carga no navegador, com o código final (Chromium, placa por software): quiosque 12,3 s, salão 17,3 s (tem mais
materiais diferentes).

O que sobra na abertura é quase tudo **compilar shader** (uns 10 dos 12 s do quiosque aqui). O navegador não deixa guardar o
resultado, e a placa de verdade do iPhone compila bem mais rápido que esta por software.

## 0.19.0: matéria, luz e CPU (01/01/2027)

Medido aqui, com placa de vídeo por software e um núcleo por processo, sempre a 0.18.0 e a 0.19.0 lado a lado. **Nada disto foi
medido num iPhone.** O tempo por quadro com placa por software só serve pra comparar uma versão com a outra.

**CPU por quadro** (`tests/medir_engasgos.tscn`, 2399 quadros, loja cheia, perfil Máxima; 4 rodadas de cada versão, intercaladas, com
o código final; média das 4, e o pior quadro é a mediana):

| Cena | | Média | p95 | p99 | Pior quadro |
|---|---|---|---|---|---|
| Lanchonete | antes | 2,36 ms | 2,76 | 3,81 | 18,9 |
| | depois | **2,17 ms (−8 %)** | 2,55 | 3,42 | 9,8 (uma das 4 deu 24,8) |
| Quiosque | antes | 2,41 ms | 2,98 | 3,62 | 14,2 |
| | depois | **1,92 ms (−21 %)** | 2,55 | 3,07 | 11,6 |

Uma rodada só engana: a mesma versão varia uns 10 % de uma pra outra. Meça sempre em pares.

**Desenho, perfis de celular** (`tests/comparar.tscn`, ms com placa por software):

| Cena | Perfil | Antes | Depois | Triângulos |
|---|---|---|---|---|
| Quiosque, deck | Alta | 2081 | 2140 (+3 %) | 359 mil → 353 mil |
| | Média | 1719 | 1740 (+1 %) | 315 mil → 313 mil |
| Lanchonete, salão | Alta | 2245 | 2061 (−8 %) | 359 mil → 310 mil |
| | Média | 1783 | 1647 (−8 %) | 303 mil → 277 mil |
| Cidade, fachada | Alta | 2315 | 2233 (−4 %) | 357 mil → 332 mil |
| | Média | 1822 | 1767 (−3 %) | 306 mil → 274 mil |

Os fregueses de cada foto não são os mesmos: diferença de poucos por cento é ruído. A leitura é: **muito mais matéria e luz pelo
mesmo preço de desenho, e menos CPU.** Memória de vídeo: 3 a 5 MB a mais (uma textura de detalhe).

O que engasgava ou pesava, e o que mudou:

| Causa | Mudança |
|---|---|
| o trilho da cozinha e as comandas do HUD eram refeitos inteiros a cada pedido | só a comanda que mudou; no máximo um ticket novo por quadro |
| ícones lidos do disco na hora do primeiro pedido | o `Aquecedor` também lê ingrediente cru, bebida, tamanho e utilitário |
| textos do topo do HUD refeitos 60× por segundo | 10× por segundo |
| funcionário parado procurando serviço em todo quadro | 10× por segundo; com fila, quem atende continua olhando sempre |
| expressão e respiração de freguês longe ou atrás da câmera | `Olho.ritmo`: 1, 2 ou 4 quadros, sem perder tempo de animação |

**Regras novas**
- Sombra de canto da loja é conta no shader (`casca.gdshader`), não leitura da tela: existe até na Baixa e não treme.
- SSAO no celular só na Máxima, e no nível mais leve.
- Material de cor lisa usa a paleta única (`Materia.paleta()`); não crie `StandardMaterial3D` por móvel.
- Vida da cidade que os testes medem passo a passo (trânsito, pátio) não pode andar em passos maiores perto do jogador.

## 0.20: perfil (01/01/2027)

O raio-x de cada cena (`tests/perfil.tscn`) e o que ele mandou mudar. Placa por software, máquina dividida com outros processos:
**desenhos, triângulos, chamadas e memória são contagem e valem; tempo em ms, aqui, quase não.** Nada foi medido num iPhone.

**Antes e depois, dentro do navegador** (quiosque, Alta, exportado, Chromium se dizendo iPhone; duas rodadas de cada, alternadas; por quadro):

| Olhando | | Desenhos | Triângulos | Chamadas à placa | Esqueletos refeitos |
|---|---|---|---|---|---|
| da areia pro quiosque | antes | 576 a 589 | 701 a 714 mil | 10.666 a 11.537 | 22 |
| | depois | **362 a 373** | **370 a 376 mil** | **7.720 a 8.036** | 17 a 19 |
| do balcão | antes | 265 a 266 | 156 mil | 4.711 a 4.769 | 16 |
| | depois | **189 a 196** | **100 a 102 mil** | **3.710 a 3.824** | 10 a 11 |

O tempo do quadro não provou nada: as rodadas variaram mais que a diferença. Numa conta à parte, só desligar o passe de
profundidade deixou o quadro **mais lento nesta placa por software** (areia, de uns 360 a 398 ms pra 408 a 459). Em placa Apple o
próprio Godot desliga esse passe quando reconhece o nome. Falta ver o FPS no iPhone: se piorar, apague as duas linhas do `project.godot`.

| O que pesava | Mudança |
|---|---|
| No Safari a cena era desenhada **duas vezes**: o Godot não faz o passe de profundidade em placa Apple, mas o Safari esconde o nome ("WebKit WebGL") e ele não reconhecia. O contador do motor não mostra isso | `disable_for_vendors.web_ios` e `.web_android` no `project.godot` |
| As 4 lâmpadas do quiosque entravam na conta de cada pixel da areia, do mar, do horizonte e da rua viva, sem chegar lá | `PortalCidade.so_na_loja` e a camada `LONGE_DA_LUZ`; a areia virou duas malhas, e a da frente fica sem lâmpada |
| Boneco longe ou atrás da câmera refazia o esqueleto em todo quadro | `Olho.boneco`: animação e pose no mesmo ritmo (1, 2 ou 4) do resto dele |
| O minimapa era repintado em todo quadro, mesmo parado | no celular, só quando o mapa anda, e no máximo 20 vezes por segundo |
| A vida da cidade fazia 8 tarefas no mesmo quadro a cada 0,4 s | uma por vez: o maior pedaço caiu de 0,71 pra 0,45 ms no quiosque e de 0,23 pra 0,05 na rua |

Foto com e sem a máscara das lâmpadas, às 11 h e às 20 h: a mesma imagem, com diferença em 0,1 % dos pixels ou menos no deck e no balcão (nas vistas do mar, a água
anda entre uma foto e outra).
**CPU por quadro: não mudou** (`medir_engasgos`, 3 pares; a variação entre rodadas é maior que a diferença).

**As perguntas**

- **Que textura pesa mais?** Fora das telas e da sombra (54 dos 186 MB do quiosque), o atlas da cidade (2048², 2,7 MB), o detalhe dos
  materiais (1,3) e as **paletas dos personagens de praia, 1 MB cada, sem compressão**: 15 no quiosque, 15 MB.
- **Paletas de 512 × 512.** São 154 arquivos e 49 imagens diferentes; 28 delas estão sem compressão. Todas as diferentes juntas dariam 33 MB.
  Encolher não vale: em 256 já muda cor em até 9 % dos pixels (as estampas). **Comprimir vale**: `compress/mode=2` no `.import`, como as
  outras já têm, leva de 1 MB pra 0,17 cada, uns 12 MB a menos no quiosque. Ainda não foi feito.
- **Malha complexa demais?** As maiores são os blocos da cidade ao longe (19 mil triângulos, um desenho cada). Na cena, a cidade faz
  224 dos 359 mil triângulos do deck; os móveis, 102 mil.
- **Quem multiplica desenho?** Móveis (92) e cidade (88) no deck. Sol com sombra: 57 dos 256 no quiosque, 129 dos 347 no salão da lanchonete.
- **Cena mais cara?** Em desenhos, o salão da lanchonete (tabela abaixo); em triângulos, o quiosque.
- **Quantos NPCs por quadro?** 6 fregueses e 3 da equipe com corpo de verdade; na rua, 44 pedestres, 28 carros e 13 bichos são contas, e só 2
  a 12 desenhos no total. Cerca de 60 `_process` por quadro.
- **De onde vêm os picos?** Da **primeira vez** de cada modelo de freguês: 9 a 21 ms. Repetido, 1,6 ms. Medido rodando do projeto, sem os modelos
  assados da exportação. Por isso um estoque de bonecos prontos (pool) não resolve; preparar o modelo antes, no `Aquecedor`, sim.
- **O que fica guardado sem uso?** 34 MB no quiosque: ícones da interface (10), texturas e malhas de fregueses que já foram, pedaços da cidade.
- **Vazamento?** Não. Em 4 levas de fregueses os nós ficam em 2.893, nenhum órfão, e a memória para de subir na quarta (429 MB).
- **A roupa nova pesa?** Em memória, não: 186,1 MB antes, 186,0 depois. Desenhos do deck: 249 e 256, com outros fregueses na foto. O custo por
  pixel não foi medido.

| Cena (Alta, 1280 × 720, sem passe de profundidade) | Desenhos | dos quais sombra | Triângulos | Memória de vídeo |
|---|---|---|---|---|
| Lanchonete, salão | 347 | 129 | 321 mil | 175 MB |
| Cidade, fachada | 331 | 46 | 327 mil | 175 MB |
| Quiosque, deck | 256 | 57 | 356 mil | 186 MB |
| Salão de beleza | 243 | 109 | 202 mil | 101 MB (sem a cidade) |
| Roupas | 221 | 102 | 154 mil | 96 MB (sem a cidade) |

Qualidades no quiosque, trocadas com a loja aberta (a troca vale na hora e a volta pra Alta devolve os mesmos números; pixels numa tela de 2556 × 1179):

| | Baixa | Média | Alta | Máxima |
|---|---|---|---|---|
| Desenhos | 178 | 220 | 242 | 257 |
| Triângulos | 285 mil | 333 mil | 359 mil | 387 mil |
| Pixels do 3D | 1,01 milhão | 1,52 | 1,98 | 2,61 |
| Memória de vídeo | 171 MB | 185 | 186 | 200 |

Na web o iPhone começava na **Alta**: `Graficos.padrao()` perguntava por "mobile", que só existe no aplicativo. Agora começa na **Média**; quem já escolheu uma qualidade fica com a dela.

Mapa da memória: `fontes_dados/perfil/quiosque.svg` (e `lanchonete.svg`), feito de `cenas_020.json`.

## As quatro qualidades no celular

| | Baixa | Média | Alta | Máxima |
|---|---|---|---|---|
| Pixels do 3D | 1,0 milhão | 1,5 | 2,0 | 2,6 |
| Antisserrilhado | não | 2× | 2× | 4× |
| Sombra do sol | não | 12 m | 16 m, macia | 22 m, mais macia |
| Lâmpadas de verdade | não | não | sim | sim |
| Brilho em volta das luzes | não | não | sim | sim |
| Areia | cor lisa | manchas, grão e beira molhada | mais ondinhas do vento e pegadas | igual à Alta |
| Mar | cor e espuma | reflexo e marolas | malha que ondula | luz dançando no raso |
| Matéria (veio, grão, uso) | cor e brilho | sim | sim | sim, com relevo e tecido aveludado |
| Sombra de canto | na planta da loja | na planta | na planta | na planta e SSAO leve |
| Chão da rua | cores novas, liso | asfalto, placas e grama | igual | igual |
| Folhas e areia no vento | não | não | sim | mais |
| FPS alvo | 30 | 60 | 60 | 60 |

Quando o quadro não cabe no tempo, o `DetalheAdaptativo` baixa **primeiro a resolução do 3D** (até `res_minima`) e só depois
encurta a cidade. A interface fica sempre nítida.

Areia e mar (`src/loja/praia.gd`, `areia.gdshader`, `mar.gdshader`) usam **uma** textura de 256 × 256 e nenhuma
transparência nem leitura da tela, que é o que custa caro no celular. O horizonte é o próprio mar até 1,3 km.

## Regras pra não piorar

- A tela de carga mostra a loja em levas escondendo **só o desenho** (`RenderingServer.instance_set_visible`). Não troque por `visible`: a
  loja já está viva nessa hora, e cadeira ou esteira escondida deixa de existir pra quem pergunta.
- Nada de `TIME` no shader do céu; nada de procurar nó por quadro; nada de `Label3D` solto em minijogo (`MiniJogo.letreiro`).
- Material ou efeito que aparece de repente ganha uma amostra em `Carregamento._olhar_em_volta`.
- Modelo novo que é juntado em tempo de execução entra sozinho no `assar_modelos`.
- Dois planos na mesma altura piscam: puxe um pra câmera no shader, não some 1 mm.

## Como medir

- `tests/comparar.tscn` (mesma câmera, mesma hora, qualquer perfil: foto e contas) e `tests/medir_engasgos.tscn` (CPU quadro a quadro; `quem` diz qual script pesou).
- `tests/perfil.tscn -- saida.json cena perfil [celular] [qualidades]`: o raio-x (desenhos, lâmpadas, memória, vazamento). O desenho: `python3
  fontes_dados/perfil_treemap.py saida.json cena saida.svg`. Cobre quase tudo do `medir_desempenho.tscn` (que ainda serve pra cozinha cheia).
- `tests/medir_quadro.tscn`, `medir_tremor.tscn` (pixels que piscam), `medir_carga.tscn`, `medir_vida.tscn`.
- `tests/medir_web.tscn`: exportada como cena principal, mede dentro do navegador.
- No iPhone: Opções → Gráficos em cada qualidade, parado no deck do quiosque e olhando pro mar, com o FPS ligado.

## Checkpoint de desempenho d514858f

[Diagnóstico, validações e pendências](PERF_OPERACAO.md) · [Comparação de sombras por vista](PERF_RENDER.md).
